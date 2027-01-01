extends SceneTree
## Works out what each face dial does to what the face finder sees, and writes
## `scripts/face/face_measures.gd`. Run it again whenever the head is redrawn.
##
## It wants a screen, and the face detector already fetched by the game.
##
##   godot --path . -s tools/face_calibrate.gd -- shoot <folder> <how many> <seed>
##   godot --headless --path . -s tools/face_calibrate.gd -- work <folder>
##
## `shoot` makes up heads and keeps where the detector put its points. It can be
## run several times at once with different seeds. `work` turns all of them into
## the table.

const Studio := preload("res://tools/face_studio.gd")
const OUT := "res://scripts/face/face_measures.gd"

## Every dial that moves the shape. Which can be told from a picture is settled
## by trying.
const TRY := ["head_width", "head_length", "forehead_height", "forehead_slope", "face_width", "temples",
	"cheekbone_height", "cheekbone_width", "cheek_fullness", "jaw_width", "jaw_square", "jaw_height",
	"chin_width", "chin_length", "chin_forward", "crook",
	"eye_size", "eye_width", "eye_height", "eye_spacing", "eye_depth", "eye_tilt", "eye_open", "iris_size",
	"brow_ridge", "brow_height", "brow_tilt", "brow_thickness", "brow_spacing", "brow_length",
	"nose_length", "nose_width", "nose_bridge_width", "nose_bridge_height", "nose_forward", "nose_hump",
	"nose_tip_size", "nose_tip_lift", "nose_crooked", "nostril_size",
	"mouth_width", "mouth_height", "upper_lip", "lower_lip", "lip_forward", "cupids_bow", "mouth_corners", "philtrum"]
## How much of a dial has to come through for it to be worth setting.
const WORTH := 0.2
## How far people's dials are taken to stray from the usual, as a share.
const SPREAD := 0.35
## What a real camera adds to every measure, in centimetres.
const BLUR := 0.03

var _shots: Array = []
var _solved: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 4 and args[0] == "shoot":
		_shoot(args[1], args[2].to_int(), args[3].to_int())
	elif args.size() == 2 and args[0] == "work":
		_work(args[1])
	else:
		print("shoot <folder> <how many> <seed>, or work <folder>")
		quit(1)


func _shoot(folder: String, many: int, start: int) -> void:
	var why := FaceParts.load_up()
	if why != "":
		print(why)
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	var studio := Studio.new(self)
	var finder := FaceFinder.new()
	var all := []
	for i in many:
		var look := PlayerLook.new()
		if i > 0:
			look = PlayerLook.random(rng, "WR", 80)
			for id: String in TRY:
				look.put(id, roundi(rng.randf_range(-85, 85)))
			look.put("beard_style", ["none", "none", "stubble", "moustache", "short beard"][rng.randi() % 5])
			look.put("face_ink", "none")
			look.put("eye_black", "none")
			look.put("headband", "none")
		studio.sit(look)
		var off := rng.randf_range(50.0, 130.0) if i > 0 else 90.0
		var shot := {"dials": {}, "off": off, "views": []}
		for id: String in TRY:
			shot.dials[id] = look.part(id)
		var ways: Array[Vector3] = [Vector3.ZERO, Vector3(28, 0, 0), Vector3(-28, 0, 0), Vector3(0, 17, 0), Vector3(0, -17, 0), Vector3.ZERO]
		for k in ways.size():
			var way := ways[k]
			if i > 0:
				way += Vector3(rng.randfn(0.0, 4.0), rng.randfn(0.0, 3.0), rng.randfn(0.0, 3.0))
				if k == 5:
					way = Vector3(rng.randfn(0.0, 7.0), rng.randfn(0.0, 5.0), rng.randfn(0.0, 4.0))
			var sight: FaceFinder.Sight = await finder.look(await studio.snap(way, off))
			if sight.faces.size() == 1:
				shot.views.append({"kind": k, "way": sight.faces[0].way, "points": sight.faces[0].points})
		all.append(shot)
		if i % 50 == 0:
			print(i)
	var f := FileAccess.open("%s/shots_%d.bin" % [folder, start], FileAccess.WRITE)
	f.store_var(all)
	f.close()
	quit()


# ---- the table ----

func _work(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("shots_"):
			_shots.append_array(FileAccess.open(folder.path_join(file), FileAccess.READ).get_var())
	var usual: Dictionary
	for s: Dictionary in _shots:
		if s.off == 90.0:
			usual = s
	# The usual head first, in real centimetres, since the rest are laid on it.
	var raw := PackedVector3Array()
	for id in FaceShape.used:
		var p: Vector3 = usual.views[0].points[id]
		raw.append(Vector3(p.x, -p.y, -p.z) * 90.0 / Studio.lens(90.0))
	FaceMeasures.points = _centred(raw)
	for again in 3:
		FaceMeasures.points = _centred(_shape(usual, false).points)
	_solved.resize(_shots.size())
	var id := WorkerThreadPool.add_group_task(_solve_one, _shots.size())
	WorkerThreadPool.wait_for_group_task_completion(id)
	var rows: Array = _solved.filter(func(r: Variant) -> bool: return r != null)
	print(rows.size(), " heads out of ", _shots.size())
	var names: Array = rows[0][0].keys()
	var tables := []
	var kept := []
	for mode in 2:
		var t := _table(rows, names, mode)
		tables.append(t)
	for d in TRY.size():
		print("%-20s one %.2f  many %.2f" % [TRY[d], tables[0].worth[d], tables[1].worth[d]])
		if tables[1].worth[d] >= WORTH:
			kept.append(d)
	_write(names, kept, tables)
	quit()


func _centred(p: PackedVector3Array) -> PackedVector3Array:
	var middle := FaceShape._middle(p)
	for j in p.size():
		p[j] -= middle
	return p


## What the average person measures, from the plain face that comes inside the
## detector's own file. It has no irises, so those are taken from the usual head.
func _person() -> Array:
	var zip := ZIPReader.new()
	if zip.open(FaceParts.dir.path_join(FaceParts.POINTS.name)) != OK:
		return []
	var raw := zip.read_file("geometry_pipeline_metadata_landmarks.binarypb")
	zip.close()
	var corners := _mesh(raw)
	var usual := FaceMeasures.usual_points()
	var s := FaceShape.new()
	for id in FaceShape.used:
		s.points.append(corners[id] if id < corners.size() else Vector3.ZERO)
	for eye: Array in [[33, 133, 468, 469, 471], [263, 362, 473, 474, 476]]:
		var a := FaceShape.used.find(eye[0])
		var b := FaceShape.used.find(eye[1])
		for id: int in eye.slice(2):
			var j := FaceShape.used.find(id)
			s.points[j] = usual[j] + (s.points[a] + s.points[b] - usual[a] - usual[b]) * 0.5
	s._settle_on(usual)
	return s.measures().values()


## The corners of the mesh in a protobuf: the one long run of floats, five for
## each corner, of which the first three say where it is.
func _mesh(raw: PackedByteArray) -> PackedVector3Array:
	var all := PackedVector3Array()
	var i := 0
	while i < raw.size():
		var tag := raw[i]
		i += 1
		var kind := tag & 7
		if kind == 5:
			i += 4
			continue
		var n := 0
		var by := 0
		while true:
			n |= (raw[i] & 127) << by
			by += 7
			i += 1
			if raw[i - 1] < 128:
				break
		if kind != 2:
			continue
		var part := raw.slice(i, i + n)
		i += n
		if n > 5000:
			var some := PackedFloat32Array()
			var at := 0
			while at < part.size() and some.size() < 2340:
				if part[at] & 7 == 5:
					some.append(part.decode_float(at + 1))
					at += 5
				else:
					at += 2
			for c in range(0, some.size(), 5):
				all.append(Vector3(some[c], some[c + 1], some[c + 2]))
	return all


func _shape(shot: Dictionary, one: bool) -> FaceShape:
	var views: Array[FaceFinder.Seen] = []
	for v: Dictionary in shot.views:
		if v.kind == 5 if one else v.kind < 5:
			var s := FaceFinder.Seen.new()
			s.points = v.points
			s.way = v.way
			views.append(s)
	if views.size() < (1 if one else 4):
		return null
	return FaceShape.from(views, 0.0 if one else Studio.lens(shot.off))


func _solve_one(i: int) -> void:
	var one := _shape(_shots[i], true)
	var many := _shape(_shots[i], false)
	if one != null and many != null:
		_solved[i] = [one.measures(), many.measures(), _shots[i].dials]


## Least squares both ways: what the dials do to the measures, and what the
## measures say about the dials.
func _table(rows: Array, names: Array, mode: int) -> Dictionary:
	var n := names.size()
	var k := TRY.size()
	var taught := rows.size()
	var usual := PackedFloat64Array()
	usual.resize(n)
	var level := PackedFloat64Array()
	level.resize(k)
	for r in taught:
		for a in n:
			usual[a] += rows[r][mode][names[a]] / taught
		for d in k:
			level[d] += rows[r][2][TRY[d]] / taught
	var mm := _square(n)
	var md: Array[PackedFloat64Array] = []
	var dd := _square(k)
	var dm: Array[PackedFloat64Array] = []
	for a in n:
		md.append(PackedFloat64Array())
		md[a].resize(k)
	for d in k:
		dm.append(PackedFloat64Array())
		dm[d].resize(n)
	for r in taught:
		var m := PackedFloat64Array()
		var v := PackedFloat64Array()
		for a in n:
			m.append(rows[r][mode][names[a]] - usual[a])
		for d in k:
			v.append(rows[r][2][TRY[d]] - level[d])
		for a in n:
			for b in n:
				mm[a][b] += m[a] * m[b]
			for d in k:
				md[a][d] += m[a] * v[d]
				dm[d][a] += m[a] * v[d]
		for d in k:
			for e in k:
				dd[d][e] += v[d] * v[e]
	for d in k:
		dd[d][d] += 0.01
	var does := _solved_for(dd, dm.duplicate(true))
	# What the dials leave unsaid is the detector's own wobble, and hair and beards
	# getting in the way. The made-up heads stray much further than people do, so
	# the wobble has to be weighed against how little people stray, or it is taken
	# for a feature.
	var spread := SPREAD * SPREAD
	var both := _square(n)
	var cross: Array[PackedFloat64Array] = []
	for a in n:
		cross.append(PackedFloat64Array())
		for d in k:
			cross[a].append(spread * does[d][a])
		for b in n:
			var told := 0.0
			var strays := 0.0
			for d in k:
				told += does[d][a] * dm[d][b]
				strays += does[d][a] * does[d][b]
			both[a][b] = (mm[a][b] - told) / taught + spread * strays
		both[a][a] += BLUR * BLUR
	var says := _solved_for(both, cross)
	# How much of what makes people differ comes through.
	var worth := PackedFloat64Array()
	for d in k:
		var through := 0.0
		for a in n:
			through += does[d][a] * says[a][d]
		worth.append(through)
	# From the average made-up head back to the usual one.
	for a in n:
		for d in k:
			usual[a] -= does[d][a] * level[d]
	return {"usual": usual, "does": does, "says": says, "worth": worth}


func _square(n: int) -> Array[PackedFloat64Array]:
	var all: Array[PackedFloat64Array] = []
	for i in n:
		all.append(PackedFloat64Array())
		all[i].resize(n)
	return all


## x in a x = b, for a well-behaved a and several columns of b.
func _solved_for(a: Array[PackedFloat64Array], b: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var n := a.size()
	var w := b[0].size()
	for i in n:
		a[i].append_array(b[i])
	for i in n:
		var best := i
		for r in range(i, n):
			if absf(a[r][i]) > absf(a[best][i]):
				best = r
		var row := a[best]
		a[best] = a[i]
		var by := row[i]
		for c in range(i, n + w):
			row[c] /= by
		a[i] = row
		for r in n:
			var f := a[r][i]
			if r == i or f == 0.0:
				continue
			var other := a[r]
			for c in range(i, n + w):
				other[c] -= f * row[c]
			a[r] = other
	var x: Array[PackedFloat64Array] = []
	for i in n:
		x.append(a[i].slice(n))
	return x


func _write(names: Array, kept: Array, tables: Array) -> void:
	var t := "class_name FaceMeasures\n## Made by tools/face_calibrate.gd. Do not edit it by hand.\n##\n"
	t += "## What each face dial does to what is measured on a face, and what those\n## measures say about the dials, learnt from heads the game drew itself.\n\n"
	t += "const DIALS := %s\n" % _words(kept.map(func(d: int) -> String: return TRY[d]))
	t += "const MEASURES := %s\n\n" % _words(names)
	for mode in 2:
		var id: String = ["ONE", "MANY"][mode]
		var it: Dictionary = tables[mode]
		t += "## %s\n" % ["Going by one picture.", "Going by a head that turned."][mode]
		t += "## How far each dial can be believed, 0 to 1.\nconst %s_WORTH := %s\n" % [id, _numbers(kept.map(func(d: int) -> float: return maxf(it.worth[d], 0.0)))]
		t += "const %s_USUAL := %s\n" % [id, _numbers(it.usual)]
		t += "## A row for each dial: what turning it right up adds to each measure.\nconst %s_DOES := [\n" % id
		for d: int in kept:
			t += "\t%s,\n" % _numbers(it.does[d])
		t += "]\n## A row for each dial: how much of it each centimetre is worth.\nconst %s_SAYS := [\n" % id
		for d: int in kept:
			t += "\t%s,\n" % _numbers(range(names.size()).map(func(a: int) -> float: return it.says[a][d]))
		t += "]\n\n"
	t += "## What the average person measures.\nconst PERSON := %s\n\n" % _numbers(_person())
	t += "## The usual head, as `FaceShape.used` finds it.\nconst POINTS := %s\n\n" % _numbers(Array(FaceMeasures.usual_points()).reduce(func(sum: Array, p: Vector3) -> Array: return sum + [p.x, p.y, p.z], []))
	t += "static var points := PackedVector3Array()\n\n\nstatic func usual_points() -> PackedVector3Array:\n\tif points.is_empty():\n\t\tvar all := PackedVector3Array()\n\t\tfor i in range(0, POINTS.size(), 3):\n\t\t\tall.append(Vector3(POINTS[i], POINTS[i + 1], POINTS[i + 2]))\n\t\tpoints = all\n\treturn points\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(t)
	f.close()


func _words(some: Array) -> String:
	return "[\n\t%s,\n]" % ", ".join(some.map(func(w: String) -> String: return "\"%s\"" % w))


func _numbers(some: Variant) -> String:
	return "[%s]" % ", ".join(Array(some).map(func(v: float) -> String: return "%.4f" % v))
