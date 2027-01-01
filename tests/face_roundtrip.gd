extends SceneTree
## Makes up players, photographs them, makes their faces again from the pictures
## and sees how near they come, from one picture and from a whole scan.
##
## It wants a screen, and the face detector already fetched by the game.
##
##   godot --path . -s tests/face_roundtrip.gd [-- <how many>]

const Studio := preload("res://tools/face_studio.gd")
const WAYS := [Vector3(0, 0, 0), Vector3(30, 0, 0), Vector3(-30, 0, 0), Vector3(0, 18, 0), Vector3(0, -18, 0)]
const OFF := 60.0
const COLOURS := ["skin_colour", "eye_colour", "brow_colour", "lip_colour"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var why := FaceParts.load_up()
	if why != "":
		print(why)
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args := OS.get_cmdline_user_args()
	var many := args[0].to_int() if not args.is_empty() else 40
	var studio := Studio.new(self)
	var finder := FaceFinder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	seed(91)
	var missed := 0
	var off := {false: {}, true: {}}
	var lean := {false: {}, true: {}}
	var usual := {}
	var colour := {}
	for n in many:
		var him := PlayerLook.random(rng)
		studio.sit(him)
		var views: Array[FaceFinder.Seen] = []
		var front: Image
		var mask: Image
		for held: Vector3 in WAYS:
			var picture := await studio.snap(held, OFF)
			var sight := await finder.look(picture, views.is_empty())
			if sight.faces.is_empty():
				break
			if views.is_empty():
				front = picture
				mask = sight.mask
			views.append(sight.faces[0])
		if views.size() < WAYS.size():
			missed += 1
			continue
		for solid: bool in [false, true]:
			var some: Array[FaceFinder.Seen] = views if solid else views.slice(0, 1)
			var shape := FaceShape.from(some, Studio.lens(OFF) if solid else 0.0)
			var got := FaceFit.dials(shape.measures(), shape.solid, false)
			for id: String in got:
				_add(off[solid], id, absf(got[id] * 100.0 - him.dial(id)))
				_add(lean[solid], id, got[id] * 100.0 - him.dial(id))
		for id: String in FaceMeasures.DIALS:
			_add(usual, id, absf(him.dial(id) - PlayerLook.usual(id)))
		var read := FaceColours.read(front, views[0], mask)
		for id: String in COLOURS:
			if read.has(id):
				var is_: Color = him.colour(id)
				var c: Color = read[id]
				_add(colour, id, (absf(c.r - is_.r) + absf(c.g - is_.g) + absf(c.b - is_.b)) / 3.0)
	studio.close()
	var good := missed <= many / 10
	print("%d faces, %d not found" % [many, missed])
	for solid: bool in [false, true]:
		var a := 0.0
		var b := 0.0
		print("--- %s: how far off each dial is, how far off the usual face is, and which way it leans" % ["a whole scan" if solid else "one picture"])
		for id: String in off[solid]:
			a += _mean(off[solid][id])
			b += _mean(usual[id])
			print("  %-20s %5.1f  %5.1f  %+5.1f" % [id, _mean(off[solid][id]), _mean(usual[id]), _mean(lean[solid][id])])
		print("  %-20s %5.1f  %5.1f" % ["all", a / off[solid].size(), b / off[solid].size()])
		good = good and a < b * 0.9
	print("--- colours, 0 to 1")
	for id: String in colour:
		print("  %-20s %.3f" % [id, _mean(colour[id])])
		good = good and _mean(colour[id]) < 0.12
	print("RESULT: ", "PASS" if good else "FAIL")
	quit(0 if good else 1)


func _add(to: Dictionary, id: String, much: float) -> void:
	if not to.has(id):
		to[id] = []
	to[id].append(much)


func _mean(some: Array) -> float:
	return some.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / some.size()
