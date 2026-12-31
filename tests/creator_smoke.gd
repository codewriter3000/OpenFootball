extends SceneTree
## Goes through the player creator with simulated input: makes a man from the
## creation center, changes him, saves, opens, exports and imports him and goes
## back out, then changes a player on a franchise's roster. Once with the
## keyboard and once with a controller.
##
## The players go to a temporary folder. A real controller plugged in while it
## runs is ignored.
##
##   godot --headless -s tests/creator_smoke.gd
##
## Takes about half a minute. Exits non-zero on failure.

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
	create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL  took too long, at: ", where)
		quit(1))
	_run()


func _run() -> void:
	await _wait(0.4)
	PlayerFile.dir = OS.get_cache_dir().path_join("open_football_creator_smoke_%d" % OS.get_process_id())
	await _round()
	by_pad = true
	await _round()
	_franchise()
	_wipe()
	DirAccess.remove_absolute(PlayerFile.dir)
	for f in failures:
		print("FAIL  ", f)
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

	_at("the way out")
	page._go_in("eyes")
	await _wait(0.2)
	for i in 3:
		await _press("back")
	await _wait(0.2)
	_expect(menu.is_visible_in_tree() and not page.visible, "Back should lead to the creation center")
	menu.show_page(MainMenu.Page.MODES)
	await _wait(0.2)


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
	_expect(page._save(), "he should be kept")
	_expect(p.full_name == "Changed Man" and p.id == 77 and p.number == 13 and p.look.dial("nose_width") == 60, "as the same man, changed")
	_expect((main.get("franchise") as Control).visible and not page.visible, "and it should go back to the franchise")


func _bar(page: PlayerCreator, text: String) -> void:
	for i in 2:
		if page._on_row() != null or page._on_section():
			await _press("back")
	await _choose(text, "right")


func _at(what: String) -> void:
	where = "%s (%s)" % [what, "controller" if by_pad else "keyboard"]


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append("%s: %s" % [where, what])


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
