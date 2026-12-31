extends SceneTree
## The song in the menus: silent under the splash screen, there with the menu,
## not started again from one menu screen to the next, gone in a drill and in a
## game, and back with the menu.
##
##   godot --headless -s tests/music_smoke.gd
##
## Runs in real time (about 15 seconds). Exits non-zero on failure.

var bad := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	main.set("with_splash", true)
	root.add_child(main)
	var music: MenuMusic = main.get("music")
	await _wait(0.5)
	_check(not music.playing, "silent under the splash screen")
	(main.get("splash") as SplashScreen).leave()
	await _wait(0.3)
	_check(music.playing and music.volume_linear < MenuMusic.LEVEL * 0.7, "comes up with the menu")
	await _wait(MenuMusic.FADE_IN + 0.3)
	_check(is_equal_approx(music.volume_linear, MenuMusic.LEVEL), "up to its level")
	_check((music.stream as AudioStreamMP3).loop, "goes round")

	var at := music.get_playback_position()
	for screen: String in ["show_franchise", "show_trainer", "show_online", "show_sliders", "show_menu"]:
		main.call(screen)
		await _wait(0.2)
		var now := music.get_playback_position()
		_check(music.playing and now > at and is_equal_approx(music.volume_linear, MenuMusic.LEVEL), screen + ": plays on")
		at = now

	main.call("start_drill", "oklahoma")
	await _wait(MenuMusic.FADE_OUT + 0.5)
	_check(not music.playing, "gone in a drill")
	main.call("show_menu")
	await _wait(0.5)
	_check(music.playing and music.get_playback_position() < 2.0, "back with the menu, from the top")
	main.call("start", {"mode": "practice"})
	paused = true
	await _wait(MenuMusic.FADE_OUT + 0.5)
	_check(not music.playing, "gone in a game, paused or not")
	main.call("show_menu")
	await _wait(0.5)
	_check(music.playing, "and back again")

	# Round the end of the song.
	music.seek(music.stream.get_length() - 0.5)
	await _wait(1.5)
	_check(music.playing and music.get_playback_position() < 5.0, "starts over at its end")

	main.queue_free()
	await process_frame
	await process_frame
	print("music_smoke: ", "ok" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad > 0 else 0)


## By the clock, as the sound goes.
func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		bad += 1
