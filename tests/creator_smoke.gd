extends SceneTree
## Goes through the player creator with simulated input: makes a man from the
## creation center, changes him, saves, opens, exports and imports him and goes
## back out, then changes a player on a franchise's roster. Once with the
## keyboard and once with a controller.
##
## The players go to a temporary folder. A real controller plugged in while it
## runs is ignored.
##
##   godot --headless -s tests/creator_smoke.gd [-- keyboard | controller]
##
## Each of the two takes about a minute, and they can be run side by side. Exits
## non-zero on failure.

const StandIn := preload("res://tests/face_stand_in.gd")
const PAD := 6
const KEYS := {"confirm": KEY_ENTER, "down": KEY_DOWN, "up": KEY_UP, "left": KEY_LEFT, "right": KEY_RIGHT, "back": KEY_ESCAPE, "save": KEY_I, "reset": KEY_J, "next": KEY_E, "prev": KEY_Q}
const PADS := {"confirm": JOY_BUTTON_A, "down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "back": JOY_BUTTON_B, "save": JOY_BUTTON_Y, "reset": JOY_BUTTON_X, "next": JOY_BUTTON_RIGHT_SHOULDER, "prev": JOY_BUTTON_LEFT_SHOULDER}

var main: Node
var by_pad := false
var where := ""
var failures: Array[String] = []


func _initialize() -> void:
	InputSetup.listen_to_one_pad(PAD)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	create_timer(300.0).timeout.connect(func() -> void:
		print("FAIL  took too long, at: ", where)
		quit(1))
	_run()


func _run() -> void:
	await _wait(0.4)
	PlayerFile.dir = OS.get_cache_dir().path_join("open_football_creator_smoke_%d" % OS.get_process_id())
	var only := OS.get_cmdline_user_args()
	for with: String in ["keyboard", "controller"]:
		if only.is_empty() or with in only:
			by_pad = with == "controller"
			await _round()
	await _franchise()
	_wipe()
	DirAccess.remove_absolute(PlayerFile.dir)
	print("creator smoke: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _wipe() -> void:
	for f in PlayerFile.files():
		DirAccess.remove_absolute(PlayerFile.path_of(f))


func _round() -> void:
	_wipe()
	var page: PlayerCreator = main.get("creator")
	var menu: MainMenu = main.get("menu")
	_at("the way in")
	await _choose("Creation Center")
	await _choose("Player Creator")
	_expect(page.is_visible_in_tree() and not menu.is_visible_in_tree(), "the creator should be up")
	_expect(page._on_row() != null and page._on_row().id == "name", "the cursor should be on his name")

	_at("his name")
	var p := page.entry.player
	var was := p.full_name
	await _press("right")
	_expect(p.full_name != was, "right should draw another name")
	if not by_pad:
		await _press("confirm")
		_expect(page._on_row().typing(), "Enter should type")
		(root.gui_get_focus_owner() as LineEdit).text = "Test Person"
		await _press("confirm")
		_expect(p.full_name == "Test Person", "and Enter again should take it (%s)" % p.full_name)

	_at("every section")
	for i in page._sections.size():
		var here := page.page
		_expect(not page.rows.is_empty(), "%s should have rows" % here)
		for r in page.rows:
			_expect(r.size.y > 0.0 and r.says != "", "%s has no words" % r.id)
		await _press("next")
		_expect(page.page != here and page._on_row() != null, "the bumper should go on from %s" % here)
	_expect(page.page == "who", "and round to the start")

	_at("his body")
	await _press("next")
	var fast := p.speed
	await _press("right")
	_expect(p.speed == mini(fast + 1, 99), "right should make him faster")
	await _press("next")
	_expect(page.page == "body", "the body comes after the ratings")
	page.entry.player.look.put("height", 72)
	page._touched()
	await _press("right")
	_expect(p.look.dial("height") == 73, "right should make him taller")
	await _press("down")
	await _press("down")
	_expect(page._on_row().id == "bmi", "BMI is under his weight")
	p.look.set_bmi(28.0)
	page._touched()
	var heavy := p.look.dial("weight")
	for i in 3:
		await _press("right")
	_expect(p.look.dial("weight") > heavy and absf(p.look.bmi() - 29.5) < 0.3, "BMI should move his weight (%d, %.1f)" % [p.look.dial("weight"), p.look.bmi()])
	await _press("down")
	await _press("right")
	await _press("reset")
	_expect(p.look.dial("muscle") == PlayerLook.usual("muscle"), "a row should reset")

	_at("saving")
	await _press("save")
	_expect(PlayerFile.files().size() == 1 and not page.changed(), "he should be on file: %s" % [PlayerFile.files()])
	var saved := PlayerFile.to_yaml(page.entry)
	await _press("save")
	_expect(PlayerFile.files().size() == 1, "saving again should not make another")

	_at("randomise")
	await _bar(page, "Randomise")
	await _choose("Everything", "right")
	_expect(PlayerFile.to_yaml(page.entry) != saved, "he should be somebody else")
	await _bar(page, "Open")
	_expect(page._ask != null, "it should ask about what is not saved")
	await _choose("Don't save", "right")
	await _press("confirm")
	await _wait(0.2)
	_expect(page._ask == null and PlayerFile.to_yaml(page.entry) == saved, "he should be back from his file")

	_at("out and in again")
	var out := PlayerFile.dir + "_out.yaml"
	page.send_out(out)
	page.bring_in(PackedStringArray([out]))
	await _wait(0.2)
	_expect(PlayerFile.to_yaml(page.entry) == saved, "he should come in as he went out")
	_expect(page.changed(), "and be new here")
	page._save()
	_expect(PlayerFile.files().size() == 2, "with a file of his own: %s" % [PlayerFile.files()])
	page.bring_in(PackedStringArray([out, out, out + ".missing"]))
	_expect(PlayerFile.files().size() == 4 and page._ask != null, "two of three should come in, and it should say so")
	DirAccess.remove_absolute(out)
	await _press("back")
	_expect(page._ask == null, "Back should close it")

	await _faces(page)

	_at("the way out")
	page._go_in("eyes")
	await _wait(0.2)
	for i in 3:
		await _press("back")
	await _wait(0.2)
	_expect(menu.is_visible_in_tree() and not page.visible, "Back should lead to the creation center")
	menu.show_page(MainMenu.Page.MODES)
	await _wait(0.2)


## Makes his face from a camera and from a picture, with stand-ins for both the
## camera and the face detector.
func _faces(page: PlayerCreator) -> void:
	FaceScan.make_finder = func() -> FaceFinder: return StandIn.Finder.new()
	FaceScan.make_camera = func() -> FaceCamera: return StandIn.Camera.new()
	FaceScan.make_voice = func() -> FaceVoice: return StandIn.Voice.new()
	StandIn.Camera.shot = StandIn.picture()
	var picture := PlayerFile.dir + "_face.png"
	StandIn.Camera.shot.save_png(picture)
	var p := page.entry.player
	page._save()

	if FaceScan.can_scan():
		_at("a scan called off")
		var before := PlayerFile.to_yaml(page.entry)
		await _to_faces(page)
		await _choose("Scan a face", "left")
		await _until(page, "scan")
		await _press("back")
		await _wait(0.3)
		_expect(page._face == null and PlayerFile.to_yaml(page.entry) == before, "Back should leave him as he was")
		_expect(StandIn.Camera.running == 0, "and the camera off")
		var on := root.gui_get_focus_owner() as Button
		_expect(on != null and on.text == "Scan a face", "with the cursor back on the button")

		_at("a scan")
		p.look.put("jaw_width", 0)
		page._touched()
		var body := [p.full_name, p.number, p.look.dial("height"), p.look.dial("weight"), p.look.dial("muscle"), p.look.dial("ear_size")]
		StandIn.Voice.said.clear()
		await _press("confirm")
		await _until(page, "scan")
		var since := Time.get_ticks_msec()
		while page._face != null and page._face.stage == "scan" and Time.get_ticks_msec() - since < 15000:
			StandIn.Finder.step = mini(page._face._step, 4)
			await process_frame
		StandIn.Finder.step = 0
		await _until(page, "result")
		_expect(StandIn.Camera.running == 0, "the camera should be off once it has what it wants")
		var asked := StandIn.Voice.said.filter(func(what: String) -> bool: return FaceScan.STEPS.any(func(s: Dictionary) -> bool: return s.says == what))
		_expect(asked == FaceScan.STEPS.map(func(s: Dictionary) -> String: return s.says), "the voice should ask for every step in turn, not %s" % [StandIn.Voice.said])
		_expect(StandIn.Voice.said[-1] == FaceVoice.DONE, "and say when it is over")
		_expect(p.look.dial("jaw_width") == 0, "nothing should change until it is used")
		await _choose("Use this face", "down")
		await _wait(0.2)
		_expect(page._face == null and p.look.dial("jaw_width") > 5, "his jaw should be wide now (%d)" % p.look.dial("jaw_width"))
		_expect(body == [p.full_name, p.number, p.look.dial("height"), p.look.dial("weight"), p.look.dial("muscle"), p.look.dial("ear_size")], "and nothing but his face should be new")
		_expect(page.changed(), "and not saved yet")
		page._save()
		var kept := PlayerFile.to_yaml(page.entry)
		_expect(PlayerFile.files().any(func(f: String) -> bool: return FileAccess.get_file_as_string(PlayerFile.path_of(f)) == kept), "his face should be on file")

		_at("a camera that stops")
		await _to_faces(page)
		await _choose("Scan a face", "left")
		await _until(page, "scan")
		StandIn.Camera.silent = true
		await _until(page, "trouble")
		_expect(StandIn.Camera.running == 0, "it should be let go of")
		StandIn.Camera.silent = false
		await _press("back")
		await _wait(0.2)
		_expect(page._face == null, "Back should close it")

		_at("the voice off")
		StandIn.Voice.said.clear()
		await _choose("Scan a face", "left")
		await _until(page, "scan")
		await _choose("Voice: on", "right")
		StandIn.Voice.said.clear()
		await _wait(0.8)
		var switch := root.gui_get_focus_owner() as Button
		_expect(switch != null and switch.text == "Voice: off", "the button should say it is off")
		_expect(StandIn.Voice.said.is_empty(), "and it should say nothing")
		await _press("confirm")
		_expect(StandIn.Voice.said.has(FaceScan.STEPS[page._face._step].says), "switched on again, it should say what to do, not %s" % [StandIn.Voice.said])
		_expect(GameSettings.scan_voice, "and stay on")
		await _press("back")
		await _wait(0.2)

		_at("no camera")
		StandIn.Camera.names = []
		await _choose("Scan a face", "left")
		await _until(page, "trouble")
		StandIn.Camera.names = ["Stand-in"]
		await _press("back")
		await _wait(0.2)

	_at("a face from a picture")
	var was := PlayerFile.to_yaml(page.entry)
	await _to_faces(page)
	await _choose("Face from a picture", "right")
	await _until(page, "pick")
	page._dropped(PackedStringArray([picture]))
	await _until(page, "result")
	await _press("back")
	await _wait(0.3)
	_expect(page._face == null and PlayerFile.to_yaml(page.entry) == was, "Back should leave him as he was")
	page._dropped(PackedStringArray([picture]))
	await _until(page, "result")
	await _choose("Use this face", "down")
	await _wait(0.2)
	_expect(page._face == null and PlayerFile.to_yaml(page.entry) != was, "a dropped picture should give him a face")

	_at("nobody in the picture")
	StandIn.Finder.faces = 0
	page._dropped(PackedStringArray([picture]))
	await _until(page, "trouble")
	StandIn.Finder.faces = 1
	await _press("back")
	await _wait(0.2)
	_expect(page._face == null, "Back should close it")
	DirAccess.remove_absolute(picture)
	page._save()


## From wherever the cursor is, to the face buttons above the settings.
func _to_faces(page: PlayerCreator) -> void:
	page._go_in("eyes")
	await _wait(0.1)
	await _press("up")
	var on := root.gui_get_focus_owner()
	_expect(on != null and on.get_parent() == page._from_life, "up from the first setting should get to the face buttons, not %s" % on)


func _until(page: PlayerCreator, stage: String) -> void:
	var since := Time.get_ticks_msec()
	while page._face == null or page._face.stage != stage:
		if Time.get_ticks_msec() - since > 8000:
			_expect(false, "it should get to '%s', not '%s'" % [stage, page._face.stage if page._face != null else "nothing"])
			return
		await process_frame
	await _wait(0.1)


func _franchise() -> void:
	_at("a franchise player")
	var page: PlayerCreator = main.get("creator")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var p := Teams.make_player("QB", rng)
	p.pos = "QB"
	p.id = 77
	p.number = 9
	var team: TeamData = Teams.both(rng)[0]
	main.call("edit_player", p, team, [12])
	var before := p.full_name
	page.entry.player.full_name = "Changed Man"
	page.entry.player.look.put("nose_width", 60)
	page.entry.player.number = 12
	_expect(not page._save() and p.full_name == before, "a teammate's number should not be taken")
	page.entry.player.number = 13
	if FaceScan.can_read():
		page.entry.player.look.put("jaw_width", 0)
		StandIn.picture().save_png(PlayerFile.dir + "_face.png")
		page._dropped(PackedStringArray([PlayerFile.dir + "_face.png"]))
		await _until(page, "result")
		await _choose("Use this face", "down")
		await _wait(0.2)
		DirAccess.remove_absolute(PlayerFile.dir + "_face.png")
		_expect(page.entry.player.look.dial("jaw_width") > 5 and p.look == null, "his new face should wait to be kept")
		page.entry.player.look.put("nose_width", 60)
	_expect(page._save(), "he should be kept")
	_expect(not FaceScan.can_read() or p.look.dial("jaw_width") > 5, "with his new face")
	_expect(p.full_name == "Changed Man" and p.id == 77 and p.number == 13 and p.look.dial("nose_width") == 60, "as the same man, changed")
	_expect((main.get("franchise") as Control).visible and not page.visible, "and it should go back to the franchise")


func _bar(page: PlayerCreator, text: String) -> void:
	for i in 2:
		if page._on_row() != null or page._on_section():
			await _press("back")
	await _choose(text, "right")


func _at(what: String) -> void:
	where = "%s (%s)" % [what, "controller" if by_pad else "keyboard"]
	print("%4d s  %s" % [Time.get_ticks_msec() / 1000, where])


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append("%s: %s" % [where, what])
		print("FAIL  ", failures[-1])


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _send(what: String, pressed: bool) -> void:
	if by_pad:
		var b := InputEventJoypadButton.new()
		b.device = PAD
		b.button_index = PADS[what]
		b.pressed = pressed
		Input.parse_input_event(b)
	else:
		var k := InputEventKey.new()
		k.physical_keycode = KEYS[what]
		k.keycode = KEYS[what]
		k.pressed = pressed
		Input.parse_input_event(k)


func _press(what: String) -> void:
	await _hold(what, 0.05)
	await _wait(0.1)


func _hold(what: String, s: float) -> void:
	_send(what, true)
	await _wait(s)
	_send(what, false)


## Goes along until the button that starts with `text` has the focus, and
## presses it.
func _choose(text: String, way: String = "down") -> void:
	await _wait(0.15)
	for i in 20:
		var b := root.gui_get_focus_owner() as Button
		if b != null and b.text.begins_with(text):
			await _press("confirm")
			await _wait(0.1)
			return
		await _press(way)
	_expect(false, "never reached the button '%s'" % text)
