extends SceneTree
## The splash screen: it plays the fanfare, gives way to the menu by itself,
## and can be cut short by a key, a controller or a click without that press
## also choosing something in the menu.
##
##   godot --headless -s tests/splash_smoke.gd
##
## Runs in real time (about 10 seconds). Exits non-zero on failure.

var bad := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	await _once("left alone", null)
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	await _once("Enter", key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	await _once("controller", pad)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(200, 360)
	await _once("click", click)
	print("splash_smoke: ", "ok" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad > 0 else 0)


func _once(name: String, press: InputEvent) -> void:
	var main: Node = load("res://main.tscn").instantiate()
	main.set("with_splash", true)
	root.add_child(main)
	var splash: SplashScreen = main.get("splash")
	var menu: MainMenu = main.get("menu")
	_check(splash != null and not menu.is_visible_in_tree(), name + ": opens on the splash screen")
	_check(splash.sound.volume_linear < 0.01, name + ": the fanfare starts from silence")
	await _wait(0.5)
	var part := splash.sound.volume_linear
	_check(part > 0.2 and part < 0.95, name + ": and is coming up")
	_check(splash.sound.playing and splash.sound.get_playback_position() > 0.0, name + ": the fanfare plays")
	# Neither of these is a press.
	var alt := InputEventKey.new()
	alt.keycode = KEY_ALT
	alt.pressed = true
	Input.parse_input_event(alt)
	Input.parse_input_event(InputEventMouseMotion.new())
	await _wait(0.1)
	_check(not splash.leaving, name + ": still there")
	if press == null:
		await _wait(0.6)
		_check(is_equal_approx(splash.sound.volume_linear, 1.0), name + ": up to full")
		await _wait(SplashScreen.LENGTH - 0.9)
	else:
		for down: bool in [true, false]:
			var e := press.duplicate()
			e.set("pressed", down)
			Input.parse_input_event(e)
			await _wait(0.1)
	_check(menu.is_visible_in_tree(), name + ": the menu is there")
	await _wait(SplashScreen.FADE + 0.2)
	_check(not is_instance_valid(splash) and main.get_node_or_null("Splash") == null, name + ": the splash screen is gone")
	_check(menu.is_visible_in_tree() and menu.page == MainMenu.Page.MODES, name + ": still on the first page")
	_check(root.gui_get_focus_owner() != null, name + ": something is chosen")
	if press is InputEventJoypadButton:
		_check(main.get("_pad") == 0, name + ": the menu knows about the controller")
	main.queue_free()
	await process_frame
	await process_frame


## By the clock, as the splash screen goes, whatever --fixed-fps says.
func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		bad += 1
