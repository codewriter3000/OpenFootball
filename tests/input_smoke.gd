extends SceneTree
## Plays the real game scene through simulated input. First with the
## keyboard: pick a play on the play-call screen, snap, throw with a receiver
## key, run after the catch, pause and resume. Then a second play with
## simulated gamepad events. Proves both input paths work end to end without
## anyone at the controls. Last, it opens the play designer, makes a play with the
## keyboard and runs it, then makes a formation and a play with the gamepad.
## Saved plays go to a temporary file, never to the real playbook.
## It cannot prove a physical controller works. A real controller plugged in
## while it runs is ignored.
##
##   godot --headless -s tests/input_smoke.gd
##
## Runs in real time (about 45 seconds). Exits non-zero on failure.

const TIMEOUT := 120.0
const PAD := 6                 # the device id of the simulated controller

var main: Node
var game: FootballMatch
var t := 0.0
var stage := 0
var stage_t := 0.0
var held: Array[Key] = []
var failures: Array[String] = []
var notes: Array[String] = []
var threw := false
var saw_carrier := false
var was_paused := false
var forced_defense := false
var started_new_drive := false
var book_path := ""
var designer: PlayDesigner
var steps: Array = []          # presses still to make: a Key, or [JoyButton]
var made_up := ""


func _remove_book() -> void:
	if FileAccess.file_exists(book_path):
		DirAccess.remove_absolute(book_path)


## Makes the next press in `steps`, spaced out like a person's. True once done.
func _work_through_steps() -> bool:
	if stage_t < 0.16:
		return false
	if steps.is_empty():
		return true
	stage_t = 0.0
	var s: Variant = steps.pop_front()
	if s is Array:
		_pad_tap(s[0])
	else:
		_tap(s)
	return false


func _expect(cond: bool, what: String) -> void:
	if not cond:
		_fail(what)


## True when the play-call screen is ready; starts a new drive if one ended.
func _ready_to_call() -> bool:
	if game.state == FootballMatch.State.DRIVE_OVER and game.state_t > 1.3 and stage_t > 0.3:
		stage_t = 0.0
		_tap(KEY_ENTER)
	return game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.6


func _find_designer(n: Node) -> PlayDesigner:
	if n is PlayDesigner:
		return n
	for c: Node in n.get_children():
		var found := _find_designer(c)
		if found != null:
			return found
	return null


func _initialize() -> void:
	# A made-up gamepad id, so a real controller on this machine cannot join in.
	InputSetup.listen_to_one_pad(PAD)
	book_path = OS.get_cache_dir().path_join("open_football_smoke_%d.json" % OS.get_process_id())
	_remove_book()
	main = load("res://main.tscn").instantiate()
	main.set("book_path", book_path)
	main.set("start_mode", "practice")
	root.add_child(main)


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	if pressed and not held.has(code):
		held.append(code)
	elif not pressed:
		held.erase(code)


func _tap(code: Key) -> void:
	_key(code, true)
	# Released on the next stage tick.
	_pending_release.append(code)

var _pending_release: Array[Key] = []


func _pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = PAD
	e.button_index = button
	e.pressed = pressed
	e.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(e)


func _pad_tap(button: JoyButton) -> void:
	_pad(button, true)
	_pending_pad.append(button)

var _pending_pad: Array[JoyButton] = []


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = PAD
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _next(note: String) -> void:
	notes.append("%.1fs  %s" % [t, note])
	stage += 1
	stage_t = 0.0


func _fail(msg: String) -> void:
	failures.append(msg)


func _process(dt: float) -> bool:
	t += dt
	stage_t += dt
	if game == null:
		game = main.get("game")
		if game == null:
			return false
	if stage_t > 0.08:
		for code: Key in _pending_release:
			_key(code, false)
		_pending_release.clear()
		for button: JoyButton in _pending_pad:
			_pad(button, false)
		_pending_pad.clear()

	if game.phase == FootballMatch.Phase.CARRIER:
		saw_carrier = true
	if game.pass_thrown:
		threw = true

	match stage:
		0:  # Wait for the play-call screen, then move the selection right twice (to Slants).
			if game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.6:
				_tap(KEY_D)
				_next("play-call screen is up; pressed D")
		1:
			if stage_t > 0.25:
				_tap(KEY_RIGHT)
				_next("pressed Right arrow")
		2:
			if stage_t > 0.25:
				var pcs := _find_play_call(main)
				if pcs == null:
					_fail("play-call screen not found")
				elif pcs.selected != 2:
					_fail("selection should be on the third card, is on %d" % pcs.selected)
				_tap(KEY_ENTER)
				_next("pressed Enter to call the play")
		3:
			if game.state == FootballMatch.State.PRE_SNAP:
				if game.play.name != "Slants":
					_fail("expected Slants to be called, got %s" % game.play.name)
				if not forced_defense:
					# Pin the defense to a four-man rush so this checks the
					# keys, not whether a blitz happens to get home first.
					forced_defense = true
					_force_defense("Cover 2")
				if game.state_t > 0.9 and _calls_at_the_line([KEY_Q, KEY_A, KEY_R, KEY_E, KEY_J, KEY_K], "keyboard"):
					_tap(KEY_SPACE)
					_next("at the line with %s; pressed Space to snap" % game.play.name)
			elif stage_t > 5.0:
				_fail("never reached the line of scrimmage")
				_next("gave up waiting for pre-snap")
		4:
			if game.state == FootballMatch.State.LIVE and game.phase == FootballMatch.Phase.QB and game.time > 1.3:
				_key(KEY_J, true)      # hold for a bullet to the X receiver
				_next("quarterback has the ball; holding J")
			elif stage_t > 6.0:
				_fail("the snap did not happen")
				_next("gave up waiting for the snap")
		5:
			if threw or stage_t > 1.0:
				_key(KEY_J, false)
				var sacked := game.last_result != null and game.last_result.type == "sack" and game.drive.plays == 1
				if not threw and sacked:
					notes.append("%.1fs  (sacked before the throw; not an input failure)" % t)
				elif not threw:
					_fail("holding J did not throw the ball")
				_key(KEY_W, true)
				_key(KEY_SHIFT, true)
				_next("ball is away; holding W + Shift to run after the catch")
		6:
			if game.state == FootballMatch.State.POST_PLAY or game.state == FootballMatch.State.PLAY_CALL:
				_key(KEY_W, false)
				_key(KEY_SHIFT, false)
				var r := game.last_result
				_next("play over: %s" % (r.summary() if r != null else "?"))
			elif stage_t > 20.0:
				_fail("the play never ended")
				_next("gave up waiting for the whistle")
		7:  # Pause and resume.
			if stage_t > 0.5:
				_tap(KEY_ESCAPE)
				_next("pressed Esc")
		8:
			if stage_t > 0.4:
				was_paused = paused
				if not paused:
					_fail("Esc did not pause the game")
				_tap(KEY_ESCAPE)
				_next("paused = %s; pressed Esc again" % was_paused)
		9:
			if stage_t > 0.4:
				if paused:
					_fail("second Esc did not resume the game")
				_next("resumed")
		10:  # Second play, this time with gamepad events.
			if game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.6:
				_pad_tap(JOY_BUTTON_DPAD_DOWN)
				_next("gamepad: pressed D-pad down on the play-call screen")
			elif game.state == FootballMatch.State.DRIVE_OVER and game.state_t > 1.3 and not started_new_drive:
				# The first play ended the drive (a pick, say). Start another
				# from the summary screen, which checks that button too.
				started_new_drive = true
				_pad_tap(JOY_BUTTON_A)
				notes.append("%.1fs  gamepad: drive was over; pressed A on the summary for a new drive" % t)
		11:
			if stage_t > 0.25:
				var pcs := _find_play_call(main)
				if pcs.selected != 5:
					_fail("gamepad: selection should be on the sixth card, is on %d" % pcs.selected)
				var human := game.input as HumanInput
				if human == null or not human.using_gamepad:
					_fail("gamepad use was not detected")
				_pad_tap(JOY_BUTTON_A)
				_next("gamepad: pressed A to call the play")
		12:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.9:
				if game.play.name != "PA Post":
					_fail("gamepad: expected PA Post, got %s" % game.play.name)
				if not _calls_at_the_line([[JOY_BUTTON_LEFT_SHOULDER], [JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_RIGHT_STICK],
						[JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_X], [JOY_BUTTON_A]], "gamepad"):
					return false
				_force_defense("Cover 3")
				threw = false
				_pad_tap(JOY_BUTTON_A)
				_next("gamepad: at the line with %s; pressed A to snap" % game.play.name)
			elif stage_t > 6.0:
				_fail("gamepad: never reached the line")
				_next("gave up")
		13:
			if game.state == FootballMatch.State.LIVE and game.phase == FootballMatch.Phase.QB and game.time > 1.6:
				_pad_tap(JOY_BUTTON_Y)      # quick tap = lob to the tight end's drag
				_next("gamepad: tapped Y")
			elif stage_t > 8.0:
				_fail("gamepad: the snap did not happen")
				_next("gave up")
		14:
			if threw or stage_t > 1.0:
				var sacked := game.last_result != null and game.last_result.type == "sack" and game.state != FootballMatch.State.LIVE
				if not threw and sacked:
					notes.append("%.1fs  (sacked before the throw; not an input failure)" % t)
				elif not threw:
					_fail("gamepad: tapping Y did not throw the ball")
				_axis(JOY_AXIS_LEFT_Y, -1.0)
				_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
				_next("gamepad: ball is away; left stick up + right trigger")
		15:
			if game.state != FootballMatch.State.LIVE:
				_axis(JOY_AXIS_LEFT_Y, 0.0)
				_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
				var r := game.last_result
				_next("gamepad: play over: %s" % (r.summary() if r != null else "?"))
			elif stage_t > 20.0:
				_fail("gamepad: the play never ended")
				_next("gave up")
		16:  # Play designer with the keyboard.
			if _ready_to_call():
				designer = _find_designer(main)
				_tap(KEY_F)
				_next("pressed F for the play designer")
		17:
			if stage_t > 0.3:
				_expect(designer.visible and paused, "F did not open the designer")
				_expect(designer.save_button.disabled, "an unfinished play can be saved")
				# First route for X, then the route below it for the next three, then the back.
				steps = [KEY_ENTER, KEY_E, KEY_DOWN, KEY_ENTER, KEY_E, KEY_RIGHT, KEY_ENTER,
					KEY_E, KEY_ENTER, KEY_E, KEY_ENTER]
				_next("giving all five receivers a route")
		18:
			if _work_through_steps():
				_expect(designer.play_routes == {"X": "in_5", "H": "out_5", "Z": "in_10", "Y": "in_5", "RB": "swing_left"},
					"unexpected routes: %s" % designer.play_routes)
				_expect(not designer.save_button.disabled, "a finished play cannot be saved")
				for i in 8:
					steps.append(KEY_DOWN)
				steps.append(KEY_ENTER)
				_next("moving down to Save")
		19:
			if _work_through_steps():
				_expect(designer.book.plays.size() == 1, "the play was not saved")
				made_up = designer.play_name
				steps = [KEY_ESCAPE]
				_next("saved %s; pressing Esc" % made_up)
		20:
			if _work_through_steps() and stage_t > 0.4:
				_expect(not designer.visible and not paused, "Esc should close the designer without pausing")
				_expect(game.state == FootballMatch.State.PLAY_CALL, "closing the designer called a play")
				steps = [KEY_ENTER]
				_next("back on the play-call screen; pressing Enter on the new play")
		21:
			if _work_through_steps() and game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.9:
				_expect(game.play.name == made_up, "expected %s, got %s" % [made_up, game.play.name])
				_force_defense("Cover 2")
				threw = false
				_tap(KEY_SPACE)
				_next("at the line with %s; pressed Space" % game.play.name)
			elif stage_t > 6.0:
				_fail("the new play was never called")
				_next("gave up")
		22:
			if game.state == FootballMatch.State.LIVE and game.phase == FootballMatch.Phase.QB and game.time > 1.2:
				_tap(KEY_O)
				_next("threw to the back")
			elif stage_t > 8.0:
				_fail("the new play was not snapped")
				_next("gave up")
		23:
			if game.state != FootballMatch.State.LIVE and stage_t > 0.3:
				_expect(threw, "O did not throw to the back")
				_next("play over: %s" % game.last_result.summary())
		24:  # And with the gamepad: a formation first.
			if _ready_to_call():
				# Up from the routes to the tabs, across to Formations, press it.
				steps = [[JOY_BUTTON_Y]]
				for i in 9:
					steps.append([JOY_BUTTON_DPAD_UP])
				steps.append([JOY_BUTTON_DPAD_LEFT])
				_next("gamepad: opening the designer and going to the tabs")
		25:
			if _work_through_steps():
				var f := root.gui_get_focus_owner() as Button
				_expect(f != null and f.text == "Formations", "gamepad: focus should be on Formations, is on %s" % (f.text if f != null else "nothing"))
				# Select H, move him out and back, and save.
				steps = [[JOY_BUTTON_A], [JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_LEFT],
					[JOY_BUTTON_DPAD_DOWN], [JOY_BUTTON_B], [JOY_BUTTON_A]]
				_next("gamepad: on the Formations tab; moving H")
		26:
			if _work_through_steps():
				_expect(designer.visible, "gamepad: B in the diagram closed the designer")
				_expect(designer.book.formations.size() == 1, "gamepad: the formation was not saved")
				if designer.book.formations.size() == 1:
					var h: Vector2 = designer.book.formations[0]["positions"]["H"]
					_expect(h.is_equal_approx(Vector2(-10.0, -2.1)), "gamepad: H ended up at %s" % h)
				_axis(JOY_AXIS_LEFT_X, 0.0)
				steps = [[JOY_BUTTON_B]]
				_next("gamepad: formation saved; pressing B")
		27:
			if _work_through_steps() and stage_t > 0.4:
				_expect(not designer.visible and not paused, "gamepad: B did not close the designer")
				_expect(game.state == FootballMatch.State.PLAY_CALL, "gamepad: closing the designer called a play")
				return _finish()
	if t > TIMEOUT:
		_fail("timed out in stage %d" % stage)
		return _finish()
	return false


var _calls_started := false

## At the line: protection menu, slide left, joker, hot route menu, the X
## receiver, flat. The last press is also the snap button, and must not snap.
## True once they have all been pressed and checked.
func _calls_at_the_line(presses: Array, device: String) -> bool:
	if not _calls_started:
		_calls_started = true
		steps = presses
		return false
	if not _work_through_steps():
		return false
	_calls_started = false
	_expect(game.state == FootballMatch.State.PRE_SNAP, "%s: picking a flat snapped the ball" % device)
	_expect(game.protection.call_id == "slide_right", "%s: expected a slide flipped to the right, got %s" % [device, game.protection.call_id])
	_expect(game.play.assign["X"].get("route", "") == "flat", "%s: X was not sent to the flat" % device)
	notes.append("%.1fs  %s: %s and a hot route called at the line" % [t, device, game.protection.call_id])
	return true


func _force_defense(def_name: String) -> void:
	for dp: DefPlayData in game.def_plays:
		if dp.name == def_name:
			game.def_play = dp
	game._setup_play()


func _find_play_call(n: Node) -> PlayCallScreen:
	if n is PlayCallScreen:
		return n
	for c: Node in n.get_children():
		var found := _find_play_call(c)
		if found != null:
			return found
	return null


func _finish() -> bool:
	for code: Key in held.duplicate():
		_key(code, false)
	paused = false
	_remove_book()
	print("")
	for n: String in notes:
		print("  %s" % n)
	# Counted over the whole run: the last play may have ended its drive.
	if game.play_log.is_empty():
		_fail("no play was recorded")
	print("")
	for f: String in failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("FAIL" if not failures.is_empty() else "PASS"))
	quit(1 if not failures.is_empty() else 0)
	return true
