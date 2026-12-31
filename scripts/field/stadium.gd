class_name Stadium
extends Node3D
## Everything round the field, built in code: a bowl of two decks with rounded
## corners, the crowd in it, boards, lights, goal posts, pylons and the men on
## the sidelines. It is made in eight sections, so that what is behind the
## camera is not drawn and the one the camera is inside can be put away.

const FRONT_X := FC.HALF_WIDTH + 12.0     # where the wall round the field is
const FRONT_Z := FC.GOAL_Z + FC.END_DEPTH + 12.0
const CORNER := 14.0
const WALL := 1.8

const LOWER_ROWS := 22
const UPPER_ROWS := 16
const ROW := 0.85                         # front to back
const LOWER_RISE := 0.50
const UPPER_RISE := 0.68
const UPPER_FROM := 16.0                  # how far back the upper deck starts
const UPPER_Y := 17.0
const FASCIA := 2.4                       # the front of the upper deck
const BACK := UPPER_FROM + UPPER_ROWS * ROW
const TOP := UPPER_Y + UPPER_ROWS * UPPER_RISE
const SPEAKER_Y := TOP + 14.2             # over the video boards
const AISLE_EVERY := 15.0
const AISLE_WIDE := 1.3
const SEAT := 0.80
const FULL := 0.84                        # how much of the house is sold

const FONT := "res://assets/fonts/IBMPlexSansCondensed-Bold.ttf"
const POST := Color(0.96, 0.78, 0.08)

const STAND := preload("res://scripts/field/stand.gdshader")
const CROWD := preload("res://scripts/field/crowd.gdshader")

static var _person: ArrayMesh

var _sections: Array[Node3D] = []
var _boards: Array[Label3D] = []
var _teams: Array[TeamData] = []
var _shown := ""
var _people := ShaderMaterial.new()       # all of the crowd is drawn with it


## `off` has the -X sideline and the +Z end, `def` the others.
func build(off: TeamData, def: TeamData) -> void:
	_teams = [off, def]
	var dice := RandomNumberGenerator.new()
	dice.seed = 7                         # not the game's: the crowd must not change a play
	var path := _path()
	for i in 8:
		var node := Node3D.new()
		add_child(node)
		_sections.append(node)
		# Sections 3 to 5 are round the -X side, and 1 and 2 the +Z end.
		var side: TeamData = off if i in [1, 2, 3, 4] else def
		_deck(node, path[i], side)
		_crowd(node, path[i], side, dice)
	_wall_names(off, def)
	_video_boards()
	_loudspeakers()
	_light_towers()
	_goal_posts()
	_pylons()
	_sideline(off, -1.0, dice)
	_sideline(def, 1.0, dice)


## Puts away the end the camera is standing in. `at` is in the stadium's space.
func clear_for(at: Vector3) -> void:
	_sections[2].visible = at.z < FRONT_Z - 2.0
	_sections[6].visible = at.z > -FRONT_Z + 2.0


## How wild the crowd is: 0 = sitting through it, 1 = everybody jumping.
func cheer(how: float) -> void:
	_people.set_shader_parameter("cheer", how)


## Where the loudspeakers hang, in the stadium's space: over the video boards.
static func speaker_spots() -> Array[Vector3]:
	return [Vector3(0, SPEAKER_Y, FRONT_Z + BACK + 1.5), Vector3(0, SPEAKER_Y, -FRONT_Z - BACK - 1.5)]


## The score on the boards at both ends. `rules` is null in practice.
func show_score(rules: GameState) -> void:
	var text := "%s  v  %s" % [_teams[0].abbr, _teams[1].abbr]
	if rules != null and rules.teams.size() == 2:
		text = "%s %d   %s %d\n%s   %s" % [rules.teams[0].abbr, rules.score[0], rules.teams[1].abbr, rules.score[1],
			rules.quarter_text(), rules.clock_text()]
	if text == _shown:
		return
	_shown = text
	for b in _boards:
		b.text = text


static func font() -> Font:
	return load(FONT) as Font if ResourceLoader.exists(FONT) else ThemeDB.fallback_font


# ------------------------------------------------------------ the bowl

## The line of the front wall in eight runs: the +X side, then round by way of
## +Z. Each is [points, outward directions, yards along], in x and z.
func _path() -> Array:
	var out := []
	var x := FRONT_X - CORNER
	var z := FRONT_Z - CORNER
	var middles := [Vector2(x, z), Vector2(-x, z), Vector2(-x, -z), Vector2(x, -z)]
	var along := 0.0
	for q in 4:
		var n := Vector2.from_angle(q * PI * 0.5).snapped(Vector2(0.001, 0.001))
		var a: Vector2 = middles[(q + 3) % 4] + n * CORNER
		var b: Vector2 = middles[q] + n * CORNER
		# Straights start and finish half way between two aisles.
		var length := a.distance_to(b)
		out.append([PackedVector2Array([a, b]), PackedVector2Array([n, n]), PackedFloat32Array([along, along + length])])
		along += length
		var p := PackedVector2Array()
		var d := PackedVector2Array()
		var s := PackedFloat32Array()
		for k in 9:
			var dir := Vector2.from_angle((q + k / 8.0) * PI * 0.5)
			p.append(middles[q] + dir * CORNER)
			d.append(dir)
			s.append(along + CORNER * PI * 0.5 * k / 8.0)
		out.append([p, d, s])
		along += CORNER * PI * 0.5
	return out


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Four corners in order round the face, wound to be seen from the side `n` is on.
static func _face(st: SurfaceTool, v: Array[Vector3], n: Array[Vector3], uv: Array[Vector2], c: Color) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	if (v[1] - v[0]).cross(v[2] - v[0]).dot(n[0]) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_normal(n[i])
		st.set_uv(uv[i])
		st.set_color(c)
		st.add_vertex(v[i])


## A strip along the run from one offset and height to another.
func _strip(st: SurfaceTool, run: Array, d0: float, y0: float, d1: float, y1: float, c: Color, flip := false) -> void:
	var p: PackedVector2Array = run[0]
	var n: PackedVector2Array = run[1]
	var s: PackedFloat32Array = run[2]
	# Square to the strip, on the side toward the field and the sky.
	var flat := Vector2(d1 - d0, y1 - y0).normalized()
	var sign_ := -1.0 if flip else 1.0
	for i in p.size() - 1:
		var v: Array[Vector3] = [
			_at(p[i] + n[i] * d0, y0), _at(p[i + 1] + n[i + 1] * d0, y0),
			_at(p[i + 1] + n[i + 1] * d1, y1), _at(p[i] + n[i] * d1, y1)]
		var na := (_at(n[i] * -flat.y, flat.x) * sign_).normalized()
		var nb := (_at(n[i + 1] * -flat.y, flat.x) * sign_).normalized()
		_face(st, v, [na, nb, nb, na],
			[Vector2(s[i], 0), Vector2(s[i + 1], 0), Vector2(s[i + 1], 1), Vector2(s[i], 1)], c)


func _deck(node: Node3D, run: Array, team: TeamData) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seats := Color(1, 1, 1, 1)
	var step := Color(1, 1, 1, 0.5)
	var pad := Color(team.primary.darkened(0.1), 0.0)
	var cap := Color(0.80, 0.81, 0.83, 0.0)
	var dark := Color(0.17, 0.18, 0.21, 0.0)
	var pale := Color(0.55, 0.57, 0.61, 0.0)
	# The padded wall, with a rail along the top.
	_strip(st, run, 0.0, 0.0, 0.0, WALL, pad)
	_strip(st, run, 0.0, WALL, 0.35, WALL, cap)
	var y := WALL - 0.6
	_strip(st, run, 0.35, WALL, 0.35, y, dark, true)
	var d := 0.35
	for i in LOWER_ROWS:
		_strip(st, run, d, y, d + ROW, y, step)
		d += ROW
		_strip(st, run, d, y, d, y + LOWER_RISE, seats)
		y += LOWER_RISE
	# The concourse behind, under the upper deck.
	_strip(st, run, d, y, d, UPPER_Y - FASCIA, dark)
	_strip(st, run, UPPER_FROM, UPPER_Y - FASCIA, d, UPPER_Y - FASCIA, dark, true)
	_strip(st, run, UPPER_FROM, UPPER_Y - FASCIA, UPPER_FROM, UPPER_Y - FASCIA + 0.5, pale)
	_strip(st, run, UPPER_FROM, UPPER_Y - 0.4, UPPER_FROM, UPPER_Y + 0.5, pale)
	_strip(st, run, UPPER_FROM, UPPER_Y + 0.5, UPPER_FROM + 0.2, UPPER_Y + 0.5, cap)
	d = UPPER_FROM + 0.2
	y = UPPER_Y
	for i in UPPER_ROWS:
		_strip(st, run, d, y, d + ROW, y, step)
		d += ROW
		_strip(st, run, d, y, d, y + UPPER_RISE, seats)
		y += UPPER_RISE
	_strip(st, run, d, y, d, y + 1.4, pale)
	_strip(st, run, d, y + 1.4, d + 0.6, y + 1.4, cap)
	_strip(st, run, d + 0.6, y + 1.4, d + 0.6, 0.0, pale)
	var mat := ShaderMaterial.new()
	mat.shader = STAND
	mat.set_shader_parameter("seat", team.primary.lerp(Color(0.20, 0.23, 0.30), 0.55).darkened(0.15))
	mat.set_shader_parameter("aisle_every", AISLE_EVERY)
	mat.set_shader_parameter("aisle_wide", AISLE_WIDE)
	_mesh(node, st, mat)

	# The ribbon of lights along the front of the upper deck.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(st, run, UPPER_FROM, UPPER_Y - FASCIA + 0.5, UPPER_FROM, UPPER_Y - 0.4, Color.WHITE)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color.BLACK
	glow.emission_enabled = true
	glow.emission = team.primary
	glow.emission_energy_multiplier = 1.1
	_mesh(node, st, glow)


func _mesh(node: Node3D, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	return mi


# ------------------------------------------------------------ the crowd

## One of them, a yard and a bit tall. UV.x is which part of him it is.
static func _person_mesh() -> ArrayMesh:
	if _person != null:
		return _person
	# Height, half-width, half-depth, and what the skin from here up is.
	var rings := [
		[0.0, 0.14, 0.12, 3], [0.46, 0.17, 0.14, 3],
		[0.46, 0.18, 0.14, 0], [0.80, 0.27, 0.13, 0], [0.90, 0.17, 0.09, 0], [0.94, 0.06, 0.06, 0],
		[0.94, 0.07, 0.07, 1], [1.02, 0.10, 0.11, 1], [1.08, 0.10, 0.11, 1],
		[1.08, 0.115, 0.125, 2], [1.17, 0.075, 0.08, 2], [1.19, 0.0, 0.0, 2],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		if a[3] != b[3]:
			continue
		for k in 6:
			var v: Array[Vector3] = []
			var n: Array[Vector3] = []
			for pair: Array in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var dir := Vector2.from_angle(TAU * pair[1] / 6.0)
				var ring: Array = pair[0]
				v.append(Vector3(dir.x * ring[1], ring[0], dir.y * ring[2]))
				n.append(Vector3(dir.x, 0.25 + (a[1] - b[1]) * 2.0, dir.y).normalized())
			var uv := Vector2(a[3], 0)
			_face(st, v, n, [uv, uv, uv, uv], Color.WHITE)
	st.index()
	_person = st.commit()
	return _person


func _crowd(node: Node3D, run: Array, team: TeamData, dice: RandomNumberGenerator) -> void:
	var data := PackedFloat32Array()
	for i in LOWER_ROWS:
		_row(data, run, team, 0.35 + (i + 0.45) * ROW, WALL - 0.6 + i * LOWER_RISE, dice)
	for i in UPPER_ROWS:
		_row(data, run, team, UPPER_FROM + 0.2 + (i + 0.45) * ROW, UPPER_Y + i * UPPER_RISE, dice)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _person_mesh()
	mm.instance_count = data.size() / 20
	mm.buffer = data
	_people.shader = CROWD
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _people
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


## One row of people at this distance back and this height, facing the field.
func _row(data: PackedFloat32Array, run: Array, team: TeamData, back: float, y: float, dice: RandomNumberGenerator) -> void:
	var p: PackedVector2Array = run[0]
	var n: PackedVector2Array = run[1]
	var s: PackedFloat32Array = run[2]
	for i in p.size() - 1:
		var a := p[i] + n[i] * back
		var b := p[i + 1] + n[i + 1] * back
		var seats := int(a.distance_to(b) / SEAT)
		for k in seats:
			var t := (k + 0.5) / seats
			var along := lerpf(s[i], s[i + 1], t)
			if absf(wrapf(along, -AISLE_EVERY * 0.5, AISLE_EVERY * 0.5)) < AISLE_WIDE * 0.5 + 0.2 or dice.randf() > FULL:
				continue
			var at := a.lerp(b, t)
			var inward := -n[i].lerp(n[i + 1], t)
			var tall := dice.randf_range(0.90, 1.08)
			# He faces along his own -Z. Most are sitting, so let into the step.
			var low := 0.0 if dice.randf() < 0.22 else 0.36
			var c: Color
			var pick := dice.randf()
			if pick < 0.46:
				c = team.primary
			elif pick < 0.62:
				c = team.secondary
			elif pick < 0.78:
				c = Color(0.88, 0.88, 0.86)
			else:
				c = Color.from_hsv(dice.randf(), dice.randf_range(0.1, 0.6), dice.randf_range(0.15, 0.75))
			c = c.darkened(dice.randf_range(0.0, 0.3))
			data.append_array(PackedFloat32Array([
				-inward.y * tall, 0.0, -inward.x * tall, at.x,
				0.0, tall, 0.0, y - low,
				inward.x * tall, 0.0, -inward.y * tall, at.y,
				c.r, c.g, c.b, 1.0,
				dice.randf(), dice.randf(), dice.randf(), dice.randf() * dice.randf()]))


# ------------------------------------------------------------ boards and lights

func _plain(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, at: Vector3, mat: Material, shadow := false) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _wall_names(off: TeamData, def: TeamData) -> void:
	for side: float in [-1.0, 1.0]:
		var by_side := off if side < 0.0 else def
		for z: float in [-36.0, 0.0, 36.0]:
			_wall_text(self, by_side, by_side.nickname if z == 0.0 else by_side.city, Vector3(side * (FRONT_X - 0.03), WALL * 0.5, z), -side * PI * 0.5)
		var by_end := def if side < 0.0 else off
		# These go with the end they are on, when it is put away.
		_wall_text(_sections[6 if side < 0.0 else 2], by_end, by_end.full_name(), Vector3(0, WALL * 0.5, side * (FRONT_Z - 0.03)), PI if side > 0.0 else 0.0)


func _wall_text(parent: Node3D, team: TeamData, words: String, at: Vector3, yaw: float) -> void:
	var tm := TextMesh.new()
	tm.text = words.to_upper()
	tm.font = font()
	tm.font_size = 48
	tm.pixel_size = 0.028
	tm.depth = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = _plain(Uniform.readable(team.secondary, team.primary.darkened(0.1), 2.0), 0.7)
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _video_boards() -> void:
	var frame := _plain(Color(0.10, 0.11, 0.13), 0.5)
	var screen := StandardMaterial3D.new()
	screen.albedo_color = Color.BLACK
	screen.emission_enabled = true
	screen.emission = Color(0.012, 0.02, 0.05)
	screen.roughness = 0.35
	for side: float in [-1.0, 1.0]:
		var z := side * (FRONT_Z + BACK + 2.5)
		var y := TOP + 6.5
		_box(Vector3(35.0, 11.5, 1.6), Vector3(0, y, z), frame)
		_box(Vector3(33.4, 9.9, 0.2), Vector3(0, y, z - side * 0.85), screen)
		for x: float in [-13.0, 13.0]:
			_box(Vector3(1.0, TOP + 1.0, 1.0), Vector3(x, (TOP + 1.0) * 0.5, z + side * 0.4), frame)
		var lab := Label3D.new()
		lab.font = font()
		lab.font_size = 160
		lab.pixel_size = 0.0235
		lab.outline_size = 0
		lab.shaded = false
		lab.modulate = Color(1.0, 0.93, 0.74)
		lab.line_spacing = -34.0
		lab.position = Vector3(0, y, z - side * 1.0)
		lab.rotation.y = PI if side > 0.0 else 0.0
		add_child(lab)
		_boards.append(lab)
	show_score(null)


## A row of horns and cabinets on top of each video board, tipped down at the
## stands.
func _loudspeakers() -> void:
	var case := _plain(Color(0.07, 0.075, 0.085), 0.8)
	var steel := _plain(Color(0.45, 0.47, 0.50), 0.4, 0.6)
	var cone := _plain(Color(0.20, 0.21, 0.23), 0.5)
	for at: Vector3 in speaker_spots():
		var side := signf(at.z)
		_box(Vector3(24.0, 0.35, 0.35), at + Vector3(0, 1.9, side * 0.6), steel)
		for i in 5:
			var x := (i - 2) * 5.0
			_box(Vector3(0.3, 4.0, 0.3), at + Vector3(x, 0.0, side * 1.0), steel)
			var hang := Node3D.new()
			hang.position = at + Vector3(x, 0, 0)
			hang.rotation = Vector3(0.35, PI if side > 0.0 else 0.0, 0)
			add_child(hang)
			# Their fronts look along +Z from here, toward the field.
			var box := _box(Vector3(3.6, 3.0, 1.6), Vector3.ZERO, case)
			box.reparent(hang, false)
			for side_x: float in [-0.85, 0.85]:
				var ring := CylinderMesh.new()
				ring.top_radius = 0.72
				ring.bottom_radius = 0.72
				ring.height = 0.12
				var mi := MeshInstance3D.new()
				mi.mesh = ring
				mi.material_override = cone
				mi.rotation.x = PI * 0.5
				mi.position = Vector3(side_x, -0.4, 0.82)
				hang.add_child(mi)
			var horn := _box(Vector3(3.0, 0.7, 0.15), Vector3(0, 0.95, 0.80), cone)
			horn.reparent(hang, false)


func _light_towers() -> void:
	var steel := _plain(Color(0.50, 0.52, 0.56), 0.5, 0.4)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1, 1, 1)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.98, 0.92)
	lamp.emission_energy_multiplier = 2.2
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	var disc := SphereMesh.new()
	disc.radius = 0.55
	disc.height = 0.5
	disc.radial_segments = 10
	disc.rings = 4
	lamps.mesh = disc
	lamps.instance_count = 4 * 24
	var k := 0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * (FRONT_X + BACK - 4.0), 0, sz * (FRONT_Z + BACK - 4.0))
			var high := 46.0
			var pole := CylinderMesh.new()
			pole.top_radius = 0.45
			pole.bottom_radius = 0.9
			pole.height = high
			pole.radial_segments = 10
			var mi := MeshInstance3D.new()
			mi.mesh = pole
			mi.material_override = steel
			mi.position = foot + Vector3(0, high * 0.5, 0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var head := Transform3D(Basis.looking_at(Vector3(-foot.x, -high, -foot.z)), foot + Vector3(0, high, 0))
			var rack := _box(Vector3(10.0, 6.6, 0.4), Vector3.ZERO, steel)
			rack.transform = head
			for row in 4:
				for col in 6:
					lamps.set_instance_transform(k, head * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((col - 2.5) * 1.55, (row - 1.5) * 1.5, -0.35)))
					k += 1
	var all := MultiMeshInstance3D.new()
	all.multimesh = lamps
	all.material_override = lamp
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(all)


# ------------------------------------------------------------ on the grass

## A pipe through these points.
static func _pipe(st: SurfaceTool, points: PackedVector3Array, radius: float) -> void:
	const AROUND := 10
	for i in points.size() - 1:
		var along := (points[i + 1] - points[i]).normalized()
		var u := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
		var w := along.cross(u)
		for k in AROUND:
			var a := u * cos(TAU * k / AROUND) + w * sin(TAU * k / AROUND)
			var b := u * cos(TAU * (k + 1) / AROUND) + w * sin(TAU * (k + 1) / AROUND)
			_face(st, [points[i] + a * radius, points[i] + b * radius, points[i + 1] + b * radius, points[i + 1] + a * radius],
				[a, b, b, a], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color.WHITE)


func _goal_posts() -> void:
	var paint := _plain(POST, 0.35)
	for side: float in [-1.0, 1.0]:
		var team := _teams[1] if side < 0.0 else _teams[0]
		var bar_z := side * (FC.GOAL_Z + FC.END_DEPTH + 0.3)
		var post_z := bar_z + side * 2.0
		var half := KickResolver.POST_HALF
		var high := KickResolver.BAR_HEIGHT
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var neck := PackedVector3Array([Vector3(0, 0, post_z)])
		for k in 9:
			var a := PI * 0.5 * k / 8.0
			neck.append(Vector3(0, high - 1.6 + 1.6 * sin(a), post_z - side * 1.6 * (1.0 - cos(a))))
		neck.append(Vector3(0, high, bar_z))
		_pipe(st, neck, 0.10)
		_pipe(st, PackedVector3Array([Vector3(-half - 0.06, high, bar_z), Vector3(half + 0.06, high, bar_z)]), 0.085)
		for x: float in [-half, half]:
			_pipe(st, PackedVector3Array([Vector3(x, high - 0.08, bar_z), Vector3(x, high + 10.0, bar_z)]), 0.062)
		var mi := _mesh(self, st, paint)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# The pad round the foot of it, and a ribbon on each upright.
		_box(Vector3(0.55, 2.0, 0.55), Vector3(0, 1.0, post_z), _plain(team.primary, 0.7), true)
		for x: float in [-half, half]:
			var ribbon := _box(Vector3(0.02, 0.9, 0.14), Vector3(x, high + 9.6, bar_z + side * 0.12), _plain(Color(0.95, 0.35, 0.08)))
			ribbon.rotation.x = side * 0.5


func _pylons() -> void:
	var orange := _plain(Color(1.0, 0.34, 0.04), 0.6)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-FC.GOAL_Z - FC.END_DEPTH, -FC.GOAL_Z, FC.GOAL_Z, FC.GOAL_Z + FC.END_DEPTH]:
			_box(Vector3(0.12, 0.5, 0.12), Vector3(sx * (FC.HALF_WIDTH + 0.07), 0.25, z), orange, true)


## The bench on this side, and the men not in the game standing before it.
func _sideline(team: TeamData, side: float, dice: RandomNumberGenerator) -> void:
	var x := side * (FC.HALF_WIDTH + 8.6)
	var metal := _plain(Color(0.72, 0.74, 0.77), 0.4, 0.5)
	var cloth := _plain(team.primary.darkened(0.15), 0.8)
	for z: float in [-14.0, 0.0, 14.0]:
		_box(Vector3(0.45, 0.06, 9.0), Vector3(x, 0.5, z), metal, true)
		_box(Vector3(0.06, 0.45, 9.0), Vector3(x + side * 0.28, 0.85, z), cloth, true)
		for dz: float in [-4.0, 0.0, 4.0]:
			_box(Vector3(0.4, 0.5, 0.08), Vector3(x, 0.25, z + dz), metal)
	for z: float in [-7.0, 7.0]:
		_box(Vector3(0.7, 0.75, 1.5), Vector3(x, 0.375, z), _plain(Color(0.95, 0.42, 0.06), 0.5), true)
		_box(Vector3(0.74, 0.08, 1.54), Vector3(x, 0.77, z), _plain(Color(0.93, 0.93, 0.93), 0.5))

	var kit := PlayerFigure.dress(team, 0, 0)
	for pose in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = PlayerFigure.statue(team, pose)
		mm.instance_count = 7
		for i in 7:
			var z := -21.0 + (i * 3 + pose) * 2.05 + dice.randf_range(-0.55, 0.55)
			var at := Vector3(side * (FC.HALF_WIDTH + dice.randf_range(5.4, 7.2)), 0.0, z)
			var yaw := side * PI * 0.5 + dice.randf_range(-0.5, 0.5)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), at))
			var skin: Color = PlayerFigure.SKIN[dice.randi() % PlayerFigure.SKIN.size()].srgb_to_linear()
			mm.set_instance_custom_data(i, Color(dice.randi_range(1, 99), skin.r, skin.g, skin.b))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = kit
		add_child(mi)
