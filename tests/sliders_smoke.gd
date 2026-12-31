extends SceneTree
## Goes through the creation center with simulated input: from the main menu to
## the custom sliders, moves some, resets one, saves the set, loads the defaults
## and the set again, resets all of them and goes back out. Once with the
## keyboard and once with a controller.
##
## The sets go to a temporary folder. A real controller plugged in while it
## runs is ignored.
##
##   godot --headless -s tests/sliders_smoke.gd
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
	Tuning.dir = OS.get_cache_dir().path_join("open_football_sliders_smoke_%d" % OS.get_process_id())
	await _round()
	by_pad = true
	await _round()
	for f in Tuning.sets():
		DirAccess.remove_absolute(Tuning.file_of(f))
	DirAccess.remove_absolute(Tuning.dir)
	for f in failures:
		print("FAIL  ", f)
	print("sliders smoke: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _round() -> void:
	var page: SlidersScreen = main.get("sliders")
	var menu: MainMenu = main.get("menu")
	_at("the way in")
	await _choose("Creation Center")
	var seen := root.get_visible_rect()
	await _choose("Custom Sliders")
	_expect(page.is_visible_in_tree() and not menu.is_visible_in_tree(), "the sliders should be up")
	_expect(page._on_file(), "the cursor should be in the list of files")
	await _press("confirm")
	var first := page._on_row()
	_expect(first != null, "the cursor should be on a slider")
	if first == null:
		return
	_expect(seen.encloses(first.get_global_rect()), "which should be on the screen")

	_at("moving one")
	var d := first.dial
	await _wait(0.3)
	_expect(Tuning.count_changed() == 0, "nothing should move by itself")
	await _press("right")
	_expect(Tuning.value(d) > d.standard, "right should turn it up")
	await _press("reset")
	_expect(Tuning.is_standard(d), "and it should reset")
	await _hold("left", 1.0)
	var low := Tuning.value(d)
	_expect(low < d.standard - 3.0 * d.step or low == d.low, "holding left should keep turning it down (%s)" % low)
	await _wait(0.4)
	_expect(Tuning.value(d) == low, "and stop when it is let go")
	if by_pad:
		await _press("confirm")
		_expect(not first.typing(), "there is no typing on a controller")
	else:
		await _press("confirm")
		_expect(first.typing(), "Enter should type a value")
		(root.gui_get_focus_owner() as LineEdit).text = d.show(d.standard + d.step).replace(".", ",")
		await _press("confirm")
		_expect(not first.typing() and page._on_row() == first and is_equal_approx(Tuning.value(d), d.standard + d.step), "and Enter again should take it")
		await _press("confirm")
		(root.gui_get_focus_owner() as LineEdit).text = "0"
		await _press("back")
		_expect(not first.typing() and is_equal_approx(Tuning.value(d), d.standard + d.step), "Escape should leave it")
	await _press("down")
	_expect(page._on_row() != null and page._on_row() != first, "down should go to the next one")
	var was := page.file
	await _press("next")
	_expect(page.file != was and page._on_row() != null, "the bumper should go to the next file")
	await _press("prev")
	_expect(page.file == was, "and back")

	_at("the list of files")
	await _press("down")
	var left_on := page._on_row()
	var before := Tuning.count_changed()
	await _press("back")
	_expect(page._on_file() and page.file == was, "back should go to the file in the list")
	await _hold("right", 0.8)
	await _wait(0.1)
	_expect(page._on_row() == left_on, "right should go to the slider that was left")
	_expect(Tuning.count_changed() == before, "and not move it, however long it is held")
	await _press("right")
	_expect(Tuning.value(left_on.dial) > left_on.dial.standard, "but the next press should")
	await _press("reset")
	await _press("back")
	await _press("down")
	_expect(page._on_file() and page.file != was, "down the list should show the next file")
	_expect(page._chosen.dial.file == page.file, "with its sliders")
	await _press("prev")
	_expect(page._on_file() and page.file == was, "the bumper should stay in the list")
	await _press("confirm")
	_expect(page._on_row() != null and page._on_row().dial.file == was, "and select should go in")
	if by_pad:
		await _press("back")
		for i in 6:
			_stick(0.6 + 0.08 * i)
			await _wait(0.1)
		_expect(page._on_row() != null and Tuning.count_changed() == before, "a stick pushed right should go in and no further")
		_stick(0.0)
		await _wait(0.1)
		_stick(1.0)
		await _wait(0.1)
		_expect(page._on_row() != null and not Tuning.is_standard(page._on_row().dial), "and move the slider the next time")
		_stick(0.0)
		await _press("reset")
		await _press("up")

	_at("saving")
	var kept := Tuning.value(d)
	await _press("save")
	_expect(page._ask != null, "the first save should ask for a name")
	if by_pad:
		await _press("down")
	await _press("confirm")
	_expect(page._ask == null and Tuning.in_use != "" and not Tuning.unsaved(), "it should be saved")
	var called := Tuning.in_use
	_expect(FileAccess.file_exists(Tuning.file_of(called)), "as a file")

	_at("loading")
	await _bar(page, "Load")
	await _choose("Default sliders")
	_expect(Tuning.in_use == "" and Tuning.is_standard(d), "the defaults should be loaded")
	await _bar(page, "Load")
	await _choose(called)
	_expect(Tuning.in_use == called and is_equal_approx(Tuning.value(d), kept), "and the set again")

	_at("resetting")
	await _bar(page, "Reset all")
	await _press("left")
	await _choose("Reset all")
	_expect(Tuning.count_changed() == 0 and Tuning.unsaved(), "everything should be at its default, and not saved")

	_at("the way out")
	for i in 3:
		if page._ask == null:
			await _press("back")
	_expect(page._ask != null, "leaving should ask about the changes")
	await _press("back")
	_expect(page._ask == null and page.visible, "and stay if told to")
	await _press("back")
	if page._ask == null:
		await _press("back")
	await _choose("Drop them", "right")
	_expect(menu.is_visible_in_tree() and not page.visible, "then it should be the menu")
	_expect(not Tuning.unsaved(), "without the changes")
	await _press("back")
	await _wait(0.3)
	Tuning.use("")


func _bar(page: SlidersScreen, text: String) -> void:
	for i in 2:
		if page._on_row() != null or page._on_file():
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


func _stick(x: float) -> void:
	var m := InputEventJoypadMotion.new()
	m.device = PAD
	m.axis = JOY_AXIS_LEFT_X
	m.axis_value = x
	Input.parse_input_event(m)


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
