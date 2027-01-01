extends SceneTree
## Plays the real game scene through simulated input. First with the
## keyboard and the mouse: pick a formation and then a play on the play-call
## screen, snap, throw with a receiver key, run after the catch, pause and
## resume. Then a second play with simulated gamepad events: back to the
## formations, into another one, and a play from it. Proves both input paths work end to end without
## anyone at the controls. Last, it opens the play designer, makes a play with the
## keyboard and runs it, then makes a formation and a play with the gamepad.
## Then an option play is flipped and kept, and a run and an option play are made,
## one with each device.
## Saved plays go to a temporary file, never to the real playbook, and the
## franchise folder is a temporary one too.
## It cannot prove a physical controller works. A real controller plugged in
## while it runs is ignored.
##
##   godot --headless -s tests/input_smoke.gd
##
## Runs in real time (about 80 seconds). Exits non-zero on failure.

const TIMEOUT := 180.0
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
var league_dir := ""
var designer: PlayDesigner
var steps: Array = []          # presses still to make: a Key, or [JoyButton]
var made_up := ""
var sub := 0                   # how far through a stage that takes several presses
var went := false              # the play-call screen has been sent to the play wanted


func _remove_book() -> void:
	if FileAccess.file_exists(book_path):
		DirAccess.remove_absolute(book_path)


## The folder franchises would be saved to, were this ever to save one: empty
## and removed, so that nothing of the kind is left behind.
func _remove_leagues() -> void:
	var d := DirAccess.open(league_dir)
	if d != null:
		for f: String in d.get_files():
			d.remove(f)
		DirAccess.remove_absolute(league_dir)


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
	league_dir = OS.get_cache_dir().path_join("open_football_smoke_leagues_%d" % OS.get_process_id())
	main = load("res://main.tscn").instantiate()
	main.set("book_path", book_path)
	main.set("franchise_dir", league_dir)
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
	sub = 0
	went = false


## On to the next part of a stage that takes several presses.
func _step() -> void:
	sub += 1
	stage_t = 0.0


## What the card under the play-call screen's cursor is called: a formation
## or a play.
func _on_card(p: PlayCallScreen) -> String:
	if p == null or p.selected >= p._items.size():
		return ""
	var it: Variant = p._items[p.selected]
	return String(it["label"]) if it is Dictionary else String(it.name)


## Moves the mouse onto the middle of something on the screen.
func _hover(c: Control) -> void:
	var at := root.get_final_transform() * c.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	move.relative = Vector2(3.0, 2.0)
	Input.parse_input_event(move)


## Clicks the middle of something on the screen, without moving onto it first.
func _click(c: Control) -> void:
	_wheel(c, MOUSE_BUTTON_LEFT)


## The same with any button of the mouse; turning the wheel is one.
func _wheel(c: Control, button: MouseButton) -> void:
	var at := root.get_final_transform() * c.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)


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
		0:  # Wait for the play-call screen. It asks for a formation first: D moves to Shotgun.
			if game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.6:
				var pcs := _find_play_call(main)
				if pcs == null:
					_fail("play-call screen not found")
				else:
					_expect(pcs.level() == PlayCallScreen.Level.FORMATIONS and _on_card(pcs) == "Singleback", "the play-call screen should open on the formations, the cursor on the first (%s)" % _on_card(pcs))
				_tap(KEY_D)
				_next("play-call screen is up, showing the formations; pressed D")
		1:
			if stage_t > 0.25:
				var pcs := _find_play_call(main)
				_expect(pcs.level() == PlayCallScreen.Level.FORMATIONS and _on_card(pcs) == "Shotgun", "D should move the cursor to Shotgun, it is on %s" % _on_card(pcs))
				_tap(KEY_ENTER)
				_next("pressed Enter to open Shotgun")
		2:  # In the formation: back out with the mouse, in again with it, then the keys to Slants.
			if stage_t > 0.3:
				var pcs := _find_play_call(main)
				match sub:
					0:
						_expect(pcs.level() == PlayCallScreen.Level.PLAYS and pcs.open_group() == "b:shotgun", "Enter on a formation did not open it")
						_expect(game.state == FootballMatch.State.PLAY_CALL and game.pending_play == null, "opening a formation called a play")
						_expect(not pcs._crumb.disabled and pcs._crumb.is_visible_in_tree(), "there is no button back to the formations")
						_click(pcs._crumb)
						_step()
					1:
						_expect(pcs.level() == PlayCallScreen.Level.FORMATIONS and _on_card(pcs) == "Shotgun", "a click on the button over the cards did not go back to the formations (on %s)" % _on_card(pcs))
						_hover(pcs.cards[0])
						_step()
					2:
						_expect(_on_card(pcs) == "Singleback", "the mouse moving onto a card did not put the cursor on it (on %s)" % _on_card(pcs))
						_click(pcs.cards[0])
						_step()
					3:
						_expect(pcs.level() == PlayCallScreen.Level.PLAYS and pcs.open_group() == "b:singleback" and game.pending_play == null, "a click on a formation's card did not open it (%s)" % pcs.open_group())
						notes.append("%.1fs  mouse: back to the formations, and into Singleback" % t)
						_tap(KEY_E)
						_step()
					4:
						_expect(pcs.open_group() == "b:shotgun" and _on_card(pcs) == "Slants", "E should turn to the next formation's plays (%s, on %s)" % [pcs.open_group(), _on_card(pcs)])
						_expect(pcs._scroll.scroll_vertical == 0 and pcs.cards.size() > pcs.cols() * 2, "Shotgun should have more plays than fit, shown from the top")
						_wheel(pcs.cards[1], MOUSE_BUTTON_WHEEL_DOWN)
						_step()
					5:
						_expect(pcs._scroll.scroll_vertical > 0, "the mouse wheel over a card did not scroll the cards")
						_expect(_on_card(pcs) == "Slants", "scrolling moved the cursor to %s" % _on_card(pcs))
						_tap(KEY_RIGHT)
						_step()
					6:
						_expect(_on_card(pcs) == "Four Verticals", "Right should move the cursor on, it is on %s" % _on_card(pcs))
						_expect(pcs._scroll.scroll_vertical == 0, "the cards did not scroll back to the one the cursor is on")
						_tap(KEY_LEFT)
						_step()
					7:
						_expect(_on_card(pcs) == "Slants", "the cursor should be on Slants, is on %s" % _on_card(pcs))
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
				_walk_the_pause()
				_tap(KEY_ESCAPE)
				_next("paused = %s; pressed Esc again" % was_paused)
		9:
			if stage_t > 0.4:
				if paused:
					_fail("second Esc did not resume the game")
				_next("resumed")
		10:  # Second play, this time with gamepad events. The screen is where the last play was called from.
			if game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.6:
				var pcs := _find_play_call(main)
				_expect(pcs.level() == PlayCallScreen.Level.PLAYS and pcs.open_group() == "b:shotgun" and _on_card(pcs) == "Slants", "the next down should open on the play last called (%s, on %s)" % [pcs.open_group(), _on_card(pcs)])
				_pad_tap(JOY_BUTTON_B)
				_next("gamepad: the screen opened on Slants again; pressed B")
			elif game.state == FootballMatch.State.DRIVE_OVER and game.state_t > 1.3 and not started_new_drive:
				# The first play ended the drive (a pick, say). Start another
				# from the summary screen, which checks that button too.
				started_new_drive = true
				_pad_tap(JOY_BUTTON_A)
				notes.append("%.1fs  gamepad: drive was over; pressed A on the summary for a new drive" % t)
		11:  # Back at the formations: in again, across to Singleback, down to PA Post.
			if stage_t > 0.3:
				var pcs := _find_play_call(main)
				match sub:
					0:
						_expect(pcs.level() == PlayCallScreen.Level.FORMATIONS and _on_card(pcs) == "Shotgun", "gamepad: B did not go back to the formations with the cursor on Shotgun (on %s)" % _on_card(pcs))
						_expect(game.state == FootballMatch.State.PLAY_CALL and game.pending_play == null, "gamepad: going back called a play")
						var human := game.input as HumanInput
						if human == null or not human.using_gamepad:
							_fail("gamepad use was not detected")
						_pad_tap(JOY_BUTTON_A)
						_step()
					1:
						_expect(pcs.level() == PlayCallScreen.Level.PLAYS and pcs.open_group() == "b:shotgun" and _on_card(pcs) == "Slants", "gamepad: A on a formation should open it on the play the cursor was on (%s)" % _on_card(pcs))
						_expect(game.pending_play == null, "gamepad: opening a formation called a play")
						_expect(pcs._keys.text == PlayCallScreen.hints(PlayCallScreen.Level.PLAYS, (game.input as HumanInput).style()) and "Back: " in pcs._keys.text, "gamepad: the buttons named are not the pad's (%s)" % pcs._keys.text)
						_pad_tap(JOY_BUTTON_LEFT_SHOULDER)
						_step()
					2:
						_expect(pcs.open_group() == "b:singleback" and pcs.selected == 0, "gamepad: LB should turn to the formation before (%s)" % pcs.open_group())
						_pad_tap(JOY_BUTTON_DPAD_DOWN)
						_step()
					3:
						_expect(pcs.selected == 3 and _on_card(pcs) == "PA Post", "gamepad: D-pad down should reach PA Post on the second row, the cursor is on %s" % _on_card(pcs))
						_pad_tap(JOY_BUTTON_A)
						_next("gamepad: back, in, LB to Singleback, down to PA Post; pressed A to call it")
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
				_next("moving down to Save")
		19:
			if _go_to_save(false):
				_expect(designer.book.plays.size() == 1, "the play was not saved")
				made_up = designer.play_name
				steps = [KEY_ESCAPE]
				_next("saved %s; pressing Esc" % made_up)
		20:
			if _work_through_steps() and stage_t > 0.4:
				_expect(not designer.visible and not paused, "Esc should close the designer without pausing")
				_expect(game.state == FootballMatch.State.PLAY_CALL, "closing the designer called a play")
				var pcs := _find_play_call(main)
				_expect(pcs.level() == PlayCallScreen.Level.PLAYS and _on_card(pcs) == made_up, "the play-call screen should open on the new play in its formation, is on %s" % _on_card(pcs))
				_expect(pcs._scroll.get_global_rect().grow(0.5).encloses(pcs.cards[pcs.selected].get_global_rect()), "the new play's card (%d of %d) is scrolled out of sight" % [pcs.selected + 1, pcs.cards.size()])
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
				for i in 5:          # from Close, past Play action, Option, Run and Pass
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
					_expect(h.is_equal_approx(Vector2(-11.0, -2.1)), "gamepad: H ended up at %s" % h)
				_axis(JOY_AXIS_LEFT_X, 0.0)
				steps = [[JOY_BUTTON_B]]
				_next("gamepad: formation saved; pressing B")
		27:
			if _work_through_steps() and stage_t > 0.4:
				_expect(not designer.visible and not paused, "gamepad: B did not close the designer")
				_expect(game.state == FootballMatch.State.PLAY_CALL, "gamepad: closing the designer called a play")
				_next("on to flipping and options, with the keyboard")
		28, 36:
			if not _work_through_steps() or stage_t < 0.5:
				return false
			if _ready_to_call():
				_expect(not designer.visible, "the designer is still open")
				var with_pad := stage == 36
				var screen := _find_play_call(main)
				_expect(not screen.flipped, "the plays start out flipped")
				_press_either(with_pad, KEY_T, JOY_BUTTON_X)
				_next("%s: flipping the plays" % ("gamepad" if with_pad else "keyboard"))
		29, 37:
			if stage_t > 0.3:
				var with_pad := stage == 37
				var screen := _find_play_call(main)
				if not went:
					went = true
					stage_t = 0.0
					_expect(screen.flipped, "the flip button did nothing on the play-call screen")
					var wanted := "Zone Read" if not with_pad else option_made
					_expect(screen.go_to(_play_called(wanted)), "the play-call screen could not go to %s" % wanted)
					_expect(screen.flipped and screen.level() == PlayCallScreen.Level.PLAYS and _on_card(screen) == wanted, "the screen should be on %s, still flipped (on %s)" % [wanted, _on_card(screen)])
					return false
				_expect(screen._scroll.get_global_rect().grow(0.5).encloses(screen.cards[screen.selected].get_global_rect()), "the card the cursor is on (%d of %d) is scrolled out of sight" % [screen.selected + 1, screen.cards.size()])
				_press_either(with_pad, KEY_ENTER, JOY_BUTTON_A)
				_next("calling %s the other way round" % _on_card(screen))
		30, 38:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.8:
				_expect(game.play.flipped and not game.play.option.is_empty(), "a flipped option should be called, got %s" % game.play.name)
				_press_either(stage == 38, KEY_T, JOY_BUTTON_X)
				_next("at the line; flipping it back")
			elif stage_t > 6.0:
				_fail("the option play was never called")
				_next("gave up")
		31, 39:
			if stage_t > 0.3 and not game.pre.busy():
				_expect(not game.play.flipped, "the flip button did nothing at the line")
				_expect(game.state == FootballMatch.State.PRE_SNAP, "flipping snapped the ball")
				if stage == 39:
					_pad(JOY_BUTTON_A, true)        # and holds it on past the snap
				else:
					_tap(KEY_SPACE)
				_next("snapped it")
		32, 40:
			if game.state == FootballMatch.State.LIVE:
				# The press that snapped it must not count as asking to keep it.
				if keep_step == 0 and game.time > 0.15:
					_expect(not game.input.keep_called(), "the snap itself kept the ball")
					if stage == 40:
						_pad(JOY_BUTTON_A, false)
					keep_step = 1
				elif keep_step == 1 and game.time > 0.25:
					_press_either(stage == 40, KEY_F, JOY_BUTTON_A)
					keep_step = 2
				kept = kept or game.kept
			if (stage_t > 0.5 and game.state != FootballMatch.State.LIVE and game.state != FootballMatch.State.PRE_SNAP) or stage_t > 25.0:
				_expect(kept, "pressing the keep button did not keep the ball (step %d, asked %s): %s" % [keep_step, game.input.keep_called(), ", ".join(game.events)])
				kept = false
				keep_step = 0
				if stage == 40:
					_next("play over: %s" % game.last_result.summary())
					return _finish()
				_next("play over: %s" % game.last_result.summary())
		33:  # A run with the keyboard.
			if _ready_to_call():
				steps = [KEY_F]
				for i in 9:
					steps.append(KEY_UP)
				steps.append_array([KEY_LEFT, KEY_LEFT, KEY_LEFT])      # from Close, past Play action and Option
				_next("opening the designer and going to Run")
		34:
			if _work_through_steps() and not saving:
				var f := root.gui_get_focus_owner() as Button
				if not picked_kind:
					_expect(f != null and f.text == "Run", "focus should be on Run, is on %s" % (f.text if f != null else "nothing"))
					picked_kind = true
					# Another block for the left tackle; the next man goes left.
					steps = [KEY_ENTER, KEY_RIGHT, KEY_E, KEY_DOWN, KEY_LEFT]
				else:
					_expect(designer.play_kind == "run" and designer._on_run(), "Enter on Run did not make it a run")
					_expect(designer.play_spec["blocks"]["LT"]["block"] == "reach", "Right did not change the block: %s" % designer.play_spec["blocks"]["LT"])
					_expect(designer.play_spec["blocks"]["LG"]["way"] == -1, "Left did not change the direction: %s" % designer.play_spec["blocks"]["LG"])
					_expect(not designer.save_button.disabled, "the run cannot be saved")
					saving = true
			if saving and _go_to_save(false):
				_expect(designer.book.plays.size() == 2 and designer.book.plays[-1].has("spec"), "the run was not saved")
				saving = false
				picked_kind = false
				steps = [KEY_ESCAPE]
				_next("saved %s" % designer.play_name)
		35:  # An option play with the gamepad.
			if not _work_through_steps() or stage_t < 0.4:
				return false
			if not opened:
				_expect(not designer.visible, "Esc did not close the designer")
				opened = true
				steps = [[JOY_BUTTON_Y]]
				for i in 9:
					steps.append([JOY_BUTTON_DPAD_UP])
				# From Close past Play action to Option. Then the next man, and a different block for him.
				steps.append_array([[JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_A], [JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_DPAD_RIGHT]])
			elif not saving and not designer.save_button.has_focus() and designer.visible and designer.book.plays.size() == 2:
				_expect(designer.play_kind == "option", "gamepad: A on Option did not make it an option play")
				_expect(designer.play_role == "LG" and designer.play_spec["blocks"]["LG"]["block"] == "reach", "gamepad: the block was not changed: %s" % designer.play_spec["blocks"]["LG"])
				saving = true
			elif saving and _go_to_save(true):
				_expect(designer.book.plays.size() == 3, "gamepad: the option play was not saved")
				option_made = designer.play_name
				saving = false
				steps = [[JOY_BUTTON_B]]
				_next("gamepad: saved %s" % option_made)
	if t > TIMEOUT:
		_fail("timed out in stage %d" % stage)
		return _finish()
	return false


var _calls_started := false

## At the line: protection menu, slide left, joker, hot route menu, the X
## receiver, flat. The last press is also the snap button, and must not snap.
## True once they have all been pressed and checked.
func _calls_at_the_line(presses: Array, device: String) -> bool:
	if not _ratings_at_the_line(device):
		return false
	if not _calls_started:
		_calls_started = true
		steps = presses
		return false
	if not _work_through_steps():
		return false
	_calls_started = false
	_ratings_step = 0
	_expect(game.state == FootballMatch.State.PRE_SNAP, "%s: picking a flat snapped the ball" % device)
	_expect(game.protection.call_id == "slide_right", "%s: expected a slide flipped to the right, got %s" % [device, game.protection.call_id])
	_expect(game.play.assign["X"].get("route", "") == "flat", "%s: X was not sent to the flat" % device)
	notes.append("%.1fs  %s: %s and a hot route called at the line" % [t, device, game.protection.call_id])
	return true


var _ratings_step := 0

## Holds the ratings button, lets go of it, and checks that the ratings come
## and go with it. True once that has been done.
func _ratings_at_the_line(device: String) -> bool:
	if _ratings_step == 3:
		return true
	if stage_t < 0.4 and _ratings_step > 0:
		return false
	match _ratings_step:
		0:
			_expect(not game.showing_ratings(), "%s: the ratings are up before the button is held" % device)
			_hold_ratings(device, true)
		1:
			_expect(game.showing_ratings(), "%s: holding the ratings button shows nothing" % device)
			_hold_ratings(device, false)
		2:
			_expect(not game.showing_ratings(), "%s: the ratings stay up after the button is let go" % device)
			notes.append("%.1fs  %s: held the ratings button" % [t, device])
	_ratings_step += 1
	stage_t = 0.0
	return false


func _hold_ratings(device: String, down: bool) -> void:
	if device == "gamepad":
		_pad(JOY_BUTTON_Y, down)
	else:
		_key(KEY_V, down)


## The first call of that name: several fronts have a call of one name, and
## the first is the one from the front there has always been.
func _force_defense(def_name: String) -> void:
	for dp: DefPlayData in game.def_plays:
		if dp.name == def_name:
			game.def_play = dp
			break
	game._setup_play()


var kept := false
var keep_step := 0
var saving := false
var picked_kind := false
var opened := false
var option_made := "Zone Read"
var _presses := 0


func _press_either(with_pad: bool, key: Key, button: JoyButton) -> void:
	if with_pad:
		_pad_tap(button)
	else:
		_tap(key)


## The id of the play of that name: the first, where formations share it.
func _play_called(play_name: String) -> String:
	for p: PlayData in game.plays:
		if p.name == play_name:
			return p.id
	_fail("there is no play called %s" % play_name)
	return ""


## Down the right-hand side of the designer to Save, then presses it. True once
## that is done.
func _go_to_save(with_pad: bool) -> bool:
	if stage_t < 0.12:
		return false
	stage_t = 0.0
	if _presses == -1:
		_presses = 0
		return true
	if designer.save_button.has_focus():
		_press_either(with_pad, KEY_ENTER, JOY_BUTTON_A)
		_presses = -1
		return false
	_presses += 1
	if _presses > 40:
		_fail("Down never reached Save; it is on %s" % root.gui_get_focus_owner())
		_presses = 0
		return true
	_press_either(with_pad, KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	return false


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
	_remove_leagues()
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


## Every page of the pause menu opens, with a row in focus, and leads back.
func _walk_the_pause() -> void:
	var pause: PauseMenu = (main.get("hud") as Hud)._pause
	var rows := pause._shell.find_children("*", "MenuRow", true, false).map(func(r: Button) -> String: return r.text)
	if rows != ["Resume", "Stats", "Depth Chart", "Controls", "Options", "Quit Game"]:
		_fail("the pause menu has these rows: %s" % [rows])
	for page: int in [PauseMenu.Page.STATS, PauseMenu.Page.DEPTH, PauseMenu.Page.CONTROLS, PauseMenu.Page.OPTIONS, PauseMenu.Page.QUIT]:
		pause.show_page(page)
		var tabs := pause._shell.find_children("*", "MenuRow", true, false)
		if tabs.size() < 3 or (tabs[-1] as Button).text != "Back":
			_fail("page %d of the pause menu has no way back" % page)
		for tab: Button in tabs:
			tab.focus_entered.emit()
		if pause._sheet.visible and pause._sheet.get_child_count() == 0:
			_fail("page %d of the pause menu is empty" % page)
		pause._back()
		if pause.page != PauseMenu.Page.MAIN:
			_fail("back from page %d did not lead to the first page" % page)
