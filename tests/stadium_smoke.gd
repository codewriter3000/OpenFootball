extends SceneTree
## What a game sounds like, and the team running in before it: the match stands
## still meanwhile and comes back whole, the song goes on until the first snap,
## the murmur never runs out, and the crowd goes up for a touchdown and an
## interception and for nothing else.
##
##   godot --headless -s tests/stadium_smoke.gd
##
## Runs in real time (about 40 seconds). Exits non-zero on failure.

var bad := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://main.tscn").instantiate()
	main.set("with_entrance", true)
	root.add_child(main)

	main.call("start", {"mode": "practice"})
	await _wait(0.3)
	_check(main.get("entrance") == null, "nobody runs in before practice")
	_check(_murmurs(main) > 0, "but the crowd is there")

	main.call("start", {"mode": "1p", "team": 1})
	await _wait(0.5)
	var game: FootballMatch = main.get("game")
	var hud: CanvasLayer = main.get("hud")
	var sound: StadiumSound = main.get("sound")
	var on: TeamEntrance = main.get("entrance")
	_check(on != null and on.team == game.teams[1], "the person's own team runs in")
	_check(not game.visible and not hud.visible, "the match is out of sight")
	_check(sound.song_playing() and sound.roars == 1, "to the song, and to cheers")
	var clock: float = game.rules.clock
	var play_clock: float = game.rules.play_clock
	await _wait(TeamEntrance.BURST + 1.0)
	_check(on.runners[0].position.z < TeamEntrance.MOUTH_Z, "the first men are out when the band comes in")
	_check(sound.wild > 0.5, "the stands jump")
	_check(game.rules.clock == clock and game.rules.play_clock == play_clock, "the match stands still")
	await _wait(TeamEntrance.LENGTH - on.t - TeamEntrance.FADE - 0.2)
	var there := 0
	for p in on.runners:
		there += int(p.celebrate)
	_check(there == on.runners.size() and there == 22, "all %d of them get there" % there)
	await _wait(1.2)
	_check(main.get("entrance") == null and game.visible and hud.visible, "then the match is back")
	_check((main.get("camera") as Camera3D).current, "through its own camera")
	_check(sound.song_playing(), "with the song still on")
	await _wait(0.3)
	_check(game.rules.play_clock != play_clock, "and it goes on")

	game.snapped.emit()
	await _wait(StadiumSound.SONG_FADE + 0.5)
	_check(not sound.song_playing(), "the song is gone after the snap")
	var least := 2
	for i in 80:
		await _wait(0.1)
		least = mini(least, _murmurs(main))
	_check(least > 0, "the murmur does not run out")

	# Plays that end as told to here, not as played.
	var roars := sound.roars
	game.last_result = PlayResult.new()
	game.last_result.how = "tackle"
	game.play_ended.emit("", "")
	_check(sound.roars == roars, "no roar for a tackle")
	game.snapped.emit()
	game.last_result.how = "td"
	game.play_ended.emit("", "")
	_check(sound.roars == roars + 1, "a roar for a touchdown")
	await _wait(StadiumSound.ROAR_GAP + 0.3)
	_check(_murmurs(main) > 0, "over the murmur")
	game.snapped.emit()
	game.last_result.how = "tackle"
	game.last_result.type = "interception"
	game.play_ended.emit("", "")
	_check(sound.roars == roars + 2, "a roar for an interception")

	main.call("start", {"mode": "1p"})
	await _wait(1.0)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(1.0)
	_check(main.get("entrance") == null and (main.get("game") as FootballMatch).visible, "a key cuts it short")
	main.call("start", {"mode": "1p"})
	await _wait(0.5)
	main.call("show_menu")
	await _wait(0.3)
	_check(main.get("entrance") == null, "leaving in the middle of it is fine")
	print("stadium smoke: %s" % ("ok" if bad == 0 else "%d FAILED" % bad))
	quit(mini(bad, 1))


## How many copies of the crowd's murmur can be heard now.
func _murmurs(main: Node) -> int:
	var n := 0
	for p: AudioStreamPlayer in (main.get("sound") as StadiumSound)._murmur:
		n += int(p.playing and p.volume_linear > 0.0)
	return n


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["  ok  " if ok else "FAILED", what])
	if not ok:
		bad += 1
