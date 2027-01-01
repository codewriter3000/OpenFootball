extends SceneTree
## Tries out everything between the face detector and the dials on made-up faces.
## Nothing is fetched and no screen is needed.
##
##   godot --headless -s tests/face_tests.gd

const StandIn := preload("res://tests/face_stand_in.gd")
## What a flat picture says next to nothing about.
const DEEP := ["nose_forward", "chin_forward", "brow_ridge", "forehead_slope", "eye_depth", "lip_forward"]

var checks := 0
var failures := 0
var dir := ""


func _initialize() -> void:
	dir = OS.get_cache_dir().path_join("open_football_face_tests_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	for t: Callable in [_angles, _solves, _one_view, _fits, _one_view_fits, _puts_on, _colours, _beards, _checksums, _unpacks, _pictures, _notes, _speaks, _voices, _distances]:
		t.call()
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	print("%d checks, %d failures" % [checks, failures])
	print("RESULT: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL  ", what)


# ---- shape ----

func _views(points: PackedVector3Array, some: Array) -> Array[FaceFinder.Seen]:
	var all: Array[FaceFinder.Seen] = []
	for held: Vector2 in some:
		all.append(StandIn.seen(points, StandIn.way(held.x, held.y)))
	return all


## A face unlike the usual one, in depth as well as across.
func _somebody() -> PackedVector3Array:
	var all := StandIn.points()
	for id: int in [1, 4, 5, 195]:
		all[FaceShape.used.find(id)].z += 0.8
	return all


## How far apart two faces are on average, wherever and however big they are.
func _apart(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var ma := FaceShape._middle(a)
	var mb := FaceShape._middle(b)
	var by := FaceShape._size(b) / FaceShape._size(a)
	var sum := 0.0
	for i in a.size():
		sum += ((a[i] - ma) * by).distance_to(b[i] - mb)
	return sum / a.size()


func _angles() -> void:
	var s := StandIn.seen(StandIn.points(), StandIn.way(25, 0))
	_check(absf(s.turn - 25.0) < 0.1 and absf(s.lift) < 0.1, "a turn to his left is plus")
	s = StandIn.seen(StandIn.points(), StandIn.way(0, 15))
	_check(absf(s.lift - 15.0) < 0.1 and absf(s.turn) < 0.1, "a lifted chin is plus")


func _solves() -> void:
	var him := _somebody()
	var shape := FaceShape.from(_views(him, StandIn.HELD), StandIn.lens())
	_check(shape.solid, "five views should be enough for depth")
	var off := _apart(shape.points, him)
	_check(off < 0.08, "the points should come back (%.3f cm off)" % off)
	var usual := _apart(FaceMeasures.usual_points(), him)
	_check(off < usual * 0.3, "and be much nearer than the usual face (%.3f against %.3f)" % [off, usual])


func _one_view() -> void:
	var shape := FaceShape.from(_views(_somebody(), [Vector2.ZERO]))
	_check(not shape.solid, "one view does not give depth")
	var again := FaceShape.from(_views(_somebody(), [Vector2.ZERO, Vector2(3, 0)]))
	_check(not again.solid, "nor do two that are nearly the same")
	for p in shape.points:
		if not p.is_finite():
			_check(false, "every point should be somewhere")
			return


# ---- dials ----

func _fits() -> void:
	for solid: bool in [false, true]:
		var worth: Array = FaceMeasures.MANY_WORTH if solid else FaceMeasures.ONE_WORTH
		var tried := 0
		for d in FaceMeasures.DIALS.size():
			var id: String = FaceMeasures.DIALS[d]
			if worth[d] < 0.4 or id in FaceFit.LOPSIDED:
				continue
			tried += 1
			for want: float in [-0.6, 0.6]:
				var got: float = FaceFit.dials(FaceFit.expected({id: want}, solid), solid, false).get(id, 0.0)
				# As much of it as the table says comes through.
				_check(got / want > worth[d] * 0.7 and got / want < 1.3, "%s should come back at about %.2f (%.2f, solid %s)" % [id, want * worth[d], got, solid])
		_check(tried >= 5, "there should be dials worth trying")
		var plain := FaceFit.dials(FaceFit.expected({}, solid), solid, false)
		for id: String in plain:
			_check(absf(plain[id]) < 0.02, "the usual face should leave %s alone (%.2f)" % [id, plain[id]])


func _one_view_fits() -> void:
	var set_to := {}
	for id: String in DEEP:
		set_to[id] = 0.8
	var got := FaceFit.dials(FaceFit.expected(set_to, false), false, false)
	for id: String in DEEP:
		_check(absf(got.get(id, 0.0)) < 0.5, "one picture should be careful with %s (%.2f)" % [id, got.get(id, 0.0)])


func _puts_on() -> void:
	var look := PlayerLook.new()
	look.put("ear_size", 33)
	look.put("weight", 260)
	FaceFit.put_on(look, FaceShape.from(_views(StandIn.points(), StandIn.HELD), StandIn.lens()), false)
	_check(look.dial("jaw_width") > 15, "a wide jaw should come out wide (%d)" % look.dial("jaw_width"))
	_check(look.dial("ear_size") == 33 and look.dial("weight") == 260, "what cannot be seen should be left alone")


# ---- colours ----

## A flat drawing of the stand-in face: skin all over, and whatever is painted.
func _drawing(skin: Color, paint: Dictionary) -> Array:
	var seen := StandIn.seen(StandIn.points(), Basis.IDENTITY)
	var picture := Image.create_empty(StandIn.SIZE.x, StandIn.SIZE.y, false, Image.FORMAT_RGBA8)
	picture.fill(skin)
	for c: Color in paint:
		for spot: Array in paint[c]:
			var at := (seen.points[spot[0]] + seen.points[spot[1]]) * 0.5
			var r: int = spot[2]
			picture.fill_rect(Rect2i(int(at.x) - r, int(at.y) - r, r * 2, r * 2), c)
	return [picture, seen]


func _near(a: Color, b: Color, by: float) -> bool:
	return absf(a.r - b.r) < by and absf(a.g - b.g) < by and absf(a.b - b.b) < by


func _colours() -> void:
	for skin: Color in [Color("f0c8a8"), Color("8d5a3b"), Color("4a2e20")]:
		var d := _drawing(skin, {})
		var got := FaceColours.read(d[0], d[1], null)
		_check(_near(got.skin_colour, skin, 0.13), "the skin should be %s (%s)" % [skin.to_html(false), got.skin_colour.to_html(false)])
		_check(not got.has("hair_style") and not got.has("hair_colour"), "with no mask, nothing should be said about hair")
		_check(got.beard_style == "none", "bare skin is no beard (%s)" % got.beard_style)


func _beards() -> void:
	var dark := Color("20160f")
	for skin: Color in [Color("f0c8a8"), Color("a5714d")]:
		var d := _drawing(skin, {dark: [[2, 0, 12], [98, 37, 12], [327, 267, 12]]})
		var got := FaceColours.read(d[0], d[1], null)
		_check(got.beard_style == "moustache", "dark over the lip is a moustache (%s)" % got.beard_style)
		d = _drawing(skin, {dark: [[199, 199, 14], [175, 175, 14], [17, 199, 14]]})
		got = FaceColours.read(d[0], d[1], null)
		_check(got.beard_style == "goatee", "dark on the chin is a goatee (%s)" % got.beard_style)


# ---- files ----

func _write(file: String, all: PackedByteArray) -> String:
	var path := dir.path_join(file)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(all)
	f.close()
	return path


func _checksums() -> void:
	var part := {"name": "part.bin", "sum": "hello".sha256_text(), "size": 5}
	_check(FaceParts.sound(_write("good", "hello".to_utf8_buffer()), part.sum), "the right file should pass")
	_check(not FaceParts.sound(_write("bad", "hellp".to_utf8_buffer()), part.sum), "a wrong one should not")
	_check(not FaceParts.sound(dir.path_join("nothing"), part.sum), "nor one that is not there")
	var was := FaceParts.dir
	FaceParts.dir = dir
	_check(FaceParts._settle(part, dir.path_join("bad")) != "", "a wrong download should be refused")
	_check(not FileAccess.file_exists(dir.path_join("part.bin")), "and not kept")
	_check(FaceParts._settle(part, dir.path_join("good")) == "" and FileAccess.file_exists(dir.path_join("part.bin")), "the right one should be")
	if FaceParts.platform() != "":
		_check(not FaceParts.here() and FaceParts.load_up() != "", "with nothing fetched there is no detector")
	FaceParts.dir = was


func _unpacks() -> void:
	if FaceParts.platform() == "":
		return
	var was := FaceParts.dir
	FaceParts.dir = dir
	var z := ZIPPacker.new()
	z.open(dir.path_join("a.zip"))
	z.start_file("../escaped.txt")
	z.write_file("out".to_utf8_buffer())
	z.close_file()
	z.close()
	_check(FaceParts.unpack(dir.path_join("a.zip"), FaceParts.LIBRARIES[FaceParts.platform()]) != "", "a zip without the library should be refused")
	_check(not FileAccess.file_exists(dir.get_base_dir().path_join("escaped.txt")), "and nothing in it should get out")
	FaceParts.dir = was


func _pictures() -> void:
	var picture := Image.create_empty(80, 60, false, Image.FORMAT_RGB8)
	picture.fill(Color.SEA_GREEN)
	for kind: String in ["png", "jpg", "webp"]:
		var all: PackedByteArray = picture.save_png_to_buffer() if kind == "png" else picture.save_jpg_to_buffer() if kind == "jpg" else picture.save_webp_to_buffer()
		var why: Array[String] = [""]
		var got := FaceScan.open_picture(_write("p." + kind, all), why)
		_check(got != null and got.get_size() == Vector2i(80, 60) and why[0] == "", "a %s should open (%s)" % [kind, why])
	var why: Array[String] = [""]
	_check(FaceScan.open_picture(_write("no.png", "not a picture".to_utf8_buffer()), why) == null and why[0] != "", "what is not a picture should be turned away with a reason")
	why[0] = ""
	_check(FaceScan.open_picture(dir.path_join("gone.png"), why) == null and why[0] != "", "and so should one that is not there")
	_check(FaceScan.is_picture("A.JPG") and FaceScan.is_picture("a.webp") and not FaceScan.is_picture("a.yaml"), "pictures should be told from players")
	_check(FaceScan.turned(picture, 1).get_size() == Vector2i(60, 80), "a quarter turn should swap the sides")
	var box := FaceScan.around(Rect2(5, 5, 10, 10), Vector2i(80, 60))
	_check(Rect2i(0, 0, 80, 60).encloses(box) and box.encloses(Rect2i(5, 5, 10, 10)), "the piece round a face should be in the picture")


## Cameras hold still and write down which way up they were.
func _notes() -> void:
	var picture := Image.create_empty(80, 60, false, Image.FORMAT_RGB8)
	var plain := picture.save_jpg_to_buffer()
	_check(FaceScan.quarters_noted(plain) == 0, "with no note it is the right way up")
	for c: Array in [[1, Vector2i(80, 60)], [3, Vector2i(80, 60)], [6, Vector2i(60, 80)], [8, Vector2i(60, 80)]]:
		var note := PackedByteArray([0xFF, 0xE1, 0, 34, 0x45, 0x78, 0x69, 0x66, 0, 0, 0x4D, 0x4D, 0, 42, 0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, c[0], 0, 0, 0, 0, 0, 0])
		var why: Array[String] = [""]
		var got := FaceScan.open_picture(_write("n.jpg", plain.slice(0, 2) + note + plain.slice(2)), why)
		_check(got != null and got.get_size() == c[1], "note %d should be heeded" % c[0])
	for n in range(1, 60):
		FaceScan.quarters_noted(plain.slice(0, n))
	_check(true, "a picture cut short should do no harm")


# ---- the voice ----

## Has it hear the same thing from one time to another, and gives back what it
## said meanwhile.
func _heard(v: FaceVoice, advice: String, far: String, from: int, to: int) -> Array[String]:
	StandIn.Voice.said.clear()
	StandIn.Voice.cut.clear()
	for t in range(from, to, 50):
		v.hear(advice, far, t)
	return StandIn.Voice.said.duplicate()


func _speaks() -> void:
	var v := StandIn.Voice.new()
	var good := FaceVoice.GOOD
	var near := FaceVoice.CLOSER
	_check(_heard(v, "Move closer", near, 0, 300) == [], "it should be sure before it speaks")
	_check(_heard(v, "Move closer", near, 300, 3000) == [near], "and then say it once")
	_check(_heard(v, "Move closer", near, 3000, 5000) == [near], "and again if he stays there")
	_check(_heard(v, "Face the camera", good, 5000, 6000) == [good, "Face the camera"], "a good distance comes before other advice")
	_check(_heard(v, "Move closer", near, 6000, 7000) == [near], "and he is told at once if he strays again")
	StandIn.Voice.said.clear()
	for t in range(7000, 9000, 50):
		v.hear("A little further" if t % 200 < 100 else "Not quite so far", near, t)
	_check(StandIn.Voice.said.is_empty(), "somebody on the edge should not hear both")
	_check(_heard(v, "Move back a little", FaceVoice.BACK, 9000, 10000) == [FaceVoice.BACK], "too close is said as such")
	_check(_heard(v, "Hold still...", good, 10000, 10800) == [good], "holding still is not worth saying at first")
	_check(_heard(v, "Hold still...", good, 10800, 12000) == [FaceVoice.STILL], "but is if he does not")

	v.ask("Turn", 12000)
	_check(StandIn.Voice.said[-1] == "Turn" and StandIn.Voice.cut[-1], "a new step is said over old advice")
	_check(_heard(v, "Turn", good, 12000, 15000) == [], "and not again straight away")
	StandIn.Voice.speaking = true
	_check(_heard(v, "A little further", good, 15000, 17000) == [], "advice waits for it to finish")
	StandIn.Voice.speaking = false
	_check(_heard(v, "A little further", good, 17000, 17100) == ["A little further"], "and comes right after")

	v.hush()
	_heard(v, "", good, 20000, 20500)
	StandIn.Voice.speaking = true
	v.ask("Lift", 20600)
	_check(not StandIn.Voice.cut[-1], "a new step lets him hear that the distance is good")
	v.ask("Lower", 20700)
	_check(StandIn.Voice.cut[-1], "but only that")
	StandIn.Voice.speaking = false


func _voices() -> void:
	var some: Array[Dictionary] = [
		{"id": "French", "language": "fr-FR_none"},
		{"id": "English (Caribbean)", "language": "en-029_none"},
		{"id": "English (America)+Adam", "language": "en-US_Adam"},
		{"id": "English (Great Britain)", "language": "en-GB_none"},
		{"id": "English (America)", "language": "en-US_none"},
	]
	_check(FaceVoice.best_of(some, "en_US.UTF-8") == "English (America)", "the plain American voice")
	_check(FaceVoice.best_of(some, "en_GB") == "English (Great Britain)", "the British one for the British")
	_check(FaceVoice.best_of(some, "fr_FR") == "English (America)", "and English for the French, as the words are")
	var macs: Array[Dictionary] = [
		{"id": "com.apple.speech.synthesis.voice.Albert", "language": "en-US"},
		{"id": "com.apple.voice.compact.en-US.Samantha", "language": "en-US"},
	]
	_check(FaceVoice.best_of(macs, "en_US").ends_with("Samantha"), "no joke voices")
	_check(FaceVoice.best_of([], "en_US") == "", "none when there are none")


func _distances() -> void:
	var scan := FaceScan.new()
	var picture := Image.create_empty(960, 720, false, Image.FORMAT_RGBA8)
	var sight := FaceFinder.Sight.new()
	_check(scan._distance(picture, sight) == "", "nothing to say about nobody")
	var tall := StandIn.seen(StandIn.points(), Basis.IDENTITY).box().size.y / 720.0
	for want: Array in [[0.15, FaceVoice.CLOSER], [0.5, FaceVoice.GOOD], [0.95, FaceVoice.BACK]]:
		var seen := StandIn.seen(StandIn.points(), Basis.IDENTITY)
		for i in seen.points.size():
			var from := Vector3(480, 360, 0)
			seen.points[i] = from + (seen.points[i] - from) * (float(want[0]) / tall)
		sight.faces.assign([seen])
		_check(scan._distance(picture, sight) == want[1], "a face %.2f of the picture tall: %s" % [want[0], scan._distance(picture, sight)])
	scan.free()
