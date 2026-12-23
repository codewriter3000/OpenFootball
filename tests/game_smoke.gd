extends SceneTree
## Plays a full game through the real menu with simulated input: a keyboard
## player against a second player on gamepad number 2. It checks that each
## device only moves its own cursor and its own player, that the person on
## defense can pick, move and switch defenders, that the game pauses when a
## player's controller goes away, and that a defensive play made in the
## designer can be saved and called. It ends with a snap of one-player
## football against the computer.
##
## Saved plays go to a temporary file, never to the real playbook, and the
## franchise folder is a temporary one too.
## It cannot prove a physical controller works. A real controller plugged in
## while it runs is ignored.
##
##   godot --headless -s tests/game_smoke.gd
##
## Runs in real time (about a minute). Exits non-zero on failure.

const TIMEOUT := 150.0
const PAD := 6                 # the device id of the simulated second controller

var main: Node
var game: FootballMatch
var menu: MainMenu
var designer: PlayDesigner
var t := 0.0
var stage := 0
var stage_t := 0.0
var failures: Array[String] = []
var notes: Array[String] = []
var book_path := ""
var league_dir := ""
var off := 1                   # which player (1 = keyboard, 2 = pad) has the ball
var def := 2
var first_chaser: Player = null
var chaser_start := Vector3.ZERO
var saw_manual := false
var saw_switch := false
var made_up := ""
var steps: Array = []          # presses still to make: a Key, or [JoyButton]
var held_keys: Array[Key] = []
var _release_keys: Array[Key] = []
var _release_pad: Array[JoyButton] = []
var _plays_before := 0
var unplug := 0                # 0 not yet, 1 signalled, 2 resuming, 3 done


func _initialize() -> void:
	# Only the made-up gamepad counts, so a real controller cannot join in.
	InputSetup.listen_to_one_pad(PAD)
	book_path = OS.get_cache_dir().path_join("open_football_game_smoke_%d.json" % OS.get_process_id())
	_remove_book()
	league_dir = OS.get_cache_dir().path_join("open_football_game_smoke_leagues_%d" % OS.get_process_id())
	main = load("res://main.tscn").instantiate()
	main.set("book_path", book_path)
	main.set("franchise_dir", league_dir)
	main.set("_seed", 11)
	root.add_child(main)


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


# ------------------------------------------------------------------ input

func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	if pressed and not held_keys.has(code):
		held_keys.append(code)
	elif not pressed:
		held_keys.erase(code)


func _tap(code: Key) -> void:
	_key(code, true)
	_release_keys.append(code)


func _pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = PAD
	e.button_index = button
	e.pressed = pressed
	e.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(e)


func _pad_tap(button: JoyButton) -> void:
	_pad(button, true)
	_release_pad.append(button)


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = PAD
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


## One press of a named control by player 1 (keyboard) or 2 (pad).
func _press(player: int, what: String) -> void:
	var keys := {"right": KEY_D, "confirm": KEY_ENTER, "snap": KEY_SPACE, "cycle": KEY_E, "switch": KEY_L, "designer": KEY_F}
	var pads := {"right": JOY_BUTTON_DPAD_RIGHT, "confirm": JOY_BUTTON_A, "snap": JOY_BUTTON_A,
		"cycle": JOY_BUTTON_RIGHT_SHOULDER, "switch": JOY_BUTTON_B, "designer": JOY_BUTTON_Y}
	if player == 1:
		_tap(keys[what])
	else:
		_pad_tap(pads[what])


## Hold or let go of "toward the offense" for a defender.
func _hold_down(player: int, on: bool) -> void:
	if player == 1:
		_key(KEY_S, on)
	else:
		_axis(JOY_AXIS_LEFT_Y, 1.0 if on else 0.0)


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


# ------------------------------------------------------------------ helpers

func _next(note: String) -> void:
	notes.append("%.1fs  %s" % [t, note])
	stage += 1
	stage_t = 0.0


func _fail(msg: String) -> void:
	failures.append(msg)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		_fail(what)


func _find(n: Node, kind: String) -> Array:
	var out: Array = []
	if (kind == "pcs" and n is PlayCallScreen) or (kind == "designer" and n is PlayDesigner):
		out.append(n)
	for c: Node in n.get_children():
		out.append_array(_find(c, kind))
	return out


## The play-call panel belonging to player 1 or 2.
func _panel(player: int) -> PlayCallScreen:
	for p: PlayCallScreen in _find(main, "pcs"):
		var h := p.who as HumanInput
		if h != null and h.label == "P%d" % player:
			return p
	return null


func _who_has_the_ball() -> void:
	var h := game.input as HumanInput
	off = 1 if h != null and h.label == "P1" else 2
	def = 3 - off


func _calling() -> bool:
	return game.state == FootballMatch.State.PLAY_CALL and game.state_t > 0.7


# ------------------------------------------------------------------ the run

func _process(dt: float) -> bool:
	t += dt
	stage_t += dt
	if stage_t > 0.08:
		for code: Key in _release_keys:
			_key(code, false)
		_release_keys.clear()
		for button: JoyButton in _release_pad:
			_pad(button, false)
		_release_pad.clear()
	menu = main.get("menu")
	game = main.get("game")
	if game != null and game.chaser_manual:
		saw_manual = true

	match stage:
		0:  # The menu: down to "2 Players", Enter.
			if menu != null and menu.is_visible_in_tree() and stage_t > 0.4:
				_expect(game == null, "a game started before the menu was used")
				steps = [KEY_DOWN, KEY_ENTER]
				_next("menu is up; choosing 2 Players")
		1:
			if _work_through_steps() and stage_t > 0.3:
				_expect(menu.page == MainMenu.Page.JOIN, "2 Players did not open the join page (page %d)" % menu.page)
				_tap(KEY_ENTER)
				_next("join page; pressed Enter on the keyboard")
		2:
			if stage_t > 0.3:
				_expect(menu.devices == [InputSetup.DEV_KEYBOARD], "the keyboard did not join as player 1: %s" % [menu.devices])
				_tap(KEY_ENTER)      # a second press from the same device must not take both seats
				_next("pressed Enter again")
		3:
			if stage_t > 0.3:
				_expect(menu.devices.size() == 1, "one keyboard joined twice")
				_pad_tap(JOY_BUTTON_A)
				_next("pressed A on the gamepad")
		4:
			if stage_t > 0.4:
				_expect(menu.devices == [InputSetup.DEV_KEYBOARD, PAD], "the gamepad did not join as player 2: %s" % [menu.devices])
				_expect(menu.page == MainMenu.Page.OPTIONS, "both joined but the options page did not open")
				var f := root.gui_get_focus_owner() as Button
				_expect(f != null and f.text == "Start game", "focus should be on Start game, is on %s" % (f.text if f != null else "nothing"))
				_tap(KEY_ENTER)
				_next("both players are in; pressed Enter on Start game")
		5:
			if game != null and _calling():
				_expect(game.rules != null, "a two-player game has no clock or score")
				_expect(not menu.is_visible_in_tree(), "the menu is still showing over the game")
				var a := game.controllers[0] as HumanInput
				var b := game.controllers[1] as HumanInput
				_expect(a != null and b != null and a.prefix != b.prefix and a.prefix != "", "the two players do not have their own controls")
				_who_has_the_ball()
				_expect(_panel(1) != null and _panel(2) != null, "each player should have a play-call panel")
				_press(2, "right")
				_next("kickoff; player %d has the ball. Gamepad pressed right" % off)
		6:
			if stage_t > 0.3:
				_expect(_panel(2).selected == 1, "the gamepad did not move its own cursor (at %d)" % _panel(2).selected)
				_expect(_panel(1).selected == 0, "the gamepad moved the keyboard player's cursor")
				_press(1, "right")
				_next("keyboard pressed right")
		7:
			if stage_t > 0.3:
				_expect(_panel(1).selected == 1, "the keyboard did not move its own cursor (at %d)" % _panel(1).selected)
				_expect(_panel(2).selected == 1, "the keyboard moved the gamepad player's cursor")
				_expect(_panel(def).on_defense() and not _panel(off).on_defense(), "the panels do not agree about who is on defense")
				_press(off, "confirm")
				_next("offense called its play")
		8:
			if stage_t > 0.4:
				_expect(game.state == FootballMatch.State.PLAY_CALL, "the teams lined up before the defense had called")
				_expect(game.pending_play != null and game.pending_def == null, "the offense's call was not held for the defense")
				_press(def, "confirm")
				_next("defense called its play")
		9:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.4:
				_expect(game.play.name == game.plays[1].name, "the offense got %s, not the play it picked" % game.play.name)
				_expect(game.def_play.name == game.user_def_plays[1].name, "the defense got %s, not the play it picked" % game.def_play.name)
				_expect(game.chaser != null and not game.chaser.is_offense, "the player on defense has no defender")
				first_chaser = game.chaser
				_press(def, "cycle")
				_next("at the line: %s against %s. Defense pressed the next-defender button" % [game.play.name, game.def_play.name])
			elif stage_t > 8.0:
				_fail("both players called a play but the teams never lined up")
				_next("gave up")
		10:
			if stage_t > 0.3:
				_expect(game.chaser != first_chaser, "the defense could not change its defender before the snap")
				first_chaser = game.chaser
				chaser_start = game.chaser.position
				_press(off, "snap")
				_next("defense is now %s; offense snapped" % game.chaser.role)
		11:
			if game.state == FootballMatch.State.LIVE and game.time > 0.3:
				_expect(not game.chaser_manual, "the defender was taken off his assignment before the stick moved")
				_hold_down(def, true)
				_next("ball is live; defense holding toward the offense")
			elif stage_t > 6.0:
				_fail("the snap did not happen")
				_next("gave up")
		12:
			if stage_t > 0.7 or game.state != FootballMatch.State.LIVE:
				_expect(saw_manual, "moving the stick did not give the player control of his defender")
				if game.state == FootballMatch.State.LIVE and first_chaser.act == Player.Act.FREE and first_chaser.engaged_with == null:
					_expect(first_chaser.position.z > chaser_start.z + 0.8, "the defender did not move toward the offense (%.1f to %.1f)" % [chaser_start.z, first_chaser.position.z])
				_hold_down(def, false)
				if game.state == FootballMatch.State.LIVE:
					var before := game.chaser
					_press(def, "switch")
					saw_switch = true
					first_chaser = before
				_next("let go; pressed switch")
		13:
			if stage_t > 0.25:
				if saw_switch and game.state == FootballMatch.State.LIVE:
					_expect(game.chaser != first_chaser, "switch did not change defender")
				_next("defender is %s" % (game.chaser.role if game.chaser != null else "nobody (the play is over)"))
		14:
			if game.state != FootballMatch.State.LIVE:
				_expect(game.play_log.size() == 1, "one play should be on the books, there are %d" % game.play_log.size())
				_expect(game.rules.clock < game.rules.quarter_len, "the clock did not run during the play")
				_next("play over: %s. Clock %s" % [game.last_result.summary(), game.rules.clock_text()])
			elif stage_t > 40.0:
				_fail("the play never ended")
				_next("gave up")
		15:  # A controller comes unplugged, then the defensive designer.
			if _calling() and unplug == 0:
				unplug = 1
				stage_t = 0.0
				Input.joy_connection_changed.emit(PAD, false)
			elif unplug == 1 and stage_t > 0.3:
				_expect(paused, "unplugging player 2's controller did not pause the game")
				unplug = 2
				stage_t = 0.0
				_tap(KEY_ESCAPE)
			elif unplug == 2 and stage_t > 0.4:
				_expect(not paused, "Esc did not resume after the controller notice")
				unplug = 3
				notes.append("%.1fs  unplugging the gamepad paused the game; Esc resumed it" % t)
				_who_has_the_ball()
				designer = _find(main, "designer")[0]
				_press(def, "designer")
				_next("player %d (on defense) pressed the designer button" % def)
		16:
			if stage_t > 0.4:
				_expect(designer.visible and paused, "the designer did not open")
				_expect(designer.side == PlayDesigner.Side.DEFENSE, "opened from the defensive panel, the designer should start on Defense")
				_expect(designer.save_button.disabled, "a defensive play with no jobs can be saved")
				# Rush for the first four, then the second job in the list for the rest.
				steps = []
				for i in 4:
					steps.append_array([KEY_ENTER, KEY_E])
				for i in 7:
					steps.append_array([KEY_RIGHT, KEY_ENTER, KEY_E])
				_next("giving all eleven defenders a job")
		17:
			if _work_through_steps():
				var jobs := designer.dplay_assigns
				_expect(jobs.size() == 11, "only %d of 11 defenders have a job" % jobs.size())
				var rushers := 0
				for role: String in jobs:
					if jobs[role] == DefAssign.RUSH:
						rushers += 1
				_expect(rushers == 4 and jobs.values().count("man_X") == 7, "expected 4 rushers and 7 on X, got %s" % [jobs])
				_expect(not designer.save_button.disabled, "a finished defensive play cannot be saved")
				_next("all assigned; walking down to Save")
		18:
			if stage_t > 0.16:
				stage_t = 0.0
				if root.gui_get_focus_owner() == designer.save_button:
					_tap(KEY_ENTER)
					_next("on Save; pressed Enter")
				elif steps.size() > 14:
					_fail("could not reach Save with the arrow keys")
					_next("gave up")
				else:
					steps.append(0)
					_tap(KEY_DOWN)
		19:
			if stage_t > 0.4:
				_expect(designer.book.def_plays.size() == 1, "the defensive play was not saved")
				made_up = designer.dplay_name
				_tap(KEY_ESCAPE)
				_next("saved %s; pressed Esc" % made_up)
		20:
			if stage_t > 0.5:
				_expect(not designer.visible and not paused, "Esc did not close the designer")
				var p := _panel(def)
				_expect(p.selected < p._items.size() and p._items[p.selected].name == made_up, "the new play is not selected on the defensive panel")
				_plays_before = game.play_log.size()
				_press(def, "confirm")
				_press(off, "confirm")
				_next("both players confirmed")
		21:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
				_expect(game.def_play.name == made_up, "expected %s, got %s" % [made_up, game.def_play.name])
				_press(off, "snap")
				_next("lined up against %s; snapped" % game.def_play.name)
			elif stage_t > 8.0:
				_fail("the custom defensive play was never called")
				_next("gave up")
		22:
			if game.play_log.size() > _plays_before and game.state != FootballMatch.State.LIVE:
				_next("play over: %s" % game.last_result.summary())
			elif stage_t > 45.0:
				_fail("the play against the custom defense never ended")
				_next("gave up")
		23:  # Back to the menu, then one player against the computer.
			if stage_t > 0.5:
				main.call("show_menu")
				_next("asked for the main menu")
		24:
			if stage_t > 0.5:
				_expect(main.get("game") == null, "going to the menu did not end the game")
				_expect(menu.is_visible_in_tree() and menu.page == MainMenu.Page.MODES, "the menu did not come back")
				main.call("start", {"mode": "1p", "team": 0, "quarter": 120.0})
				_next("menu is back; started 1 Player vs CPU")
		25:
			if game != null and _calling():
				var mine := game.controllers[0] as HumanInput
				_expect(mine != null and mine.prefix == "", "the single player should use the shared controls")
				_expect(game.controllers[1] is BotInput, "the other team should be the computer")
				_expect(_find(main, "pcs").size() == 1, "one player should have one play-call panel")
				_plays_before = game.play_log.size()
				_tap(KEY_ENTER)
				_next("the human is on %s; pressed Enter to call" % ("offense" if game.input == mine else "defense"))
		26:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
				if game.is_human(game.input):
					_tap(KEY_SPACE)
				_next("at the line: %s against %s" % [game.play.name, game.def_play.name])
			elif stage_t > 10.0:
				_fail("one-player: the teams never lined up")
				_next("gave up")
		27:
			if game.play_log.size() > _plays_before and game.state != FootballMatch.State.LIVE:
				_next("play over: %s" % game.last_result.summary())
				return _finish()
			elif stage_t > 45.0:
				_fail("one-player: the play never ended")
				return _finish()
	if t > TIMEOUT:
		_fail("timed out in stage %d" % stage)
		return _finish()
	return false


func _finish() -> bool:
	for code: Key in held_keys.duplicate():
		_key(code, false)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	paused = false
	_remove_book()
	_remove_leagues()
	print("")
	for n: String in notes:
		print("  %s" % n)
	print("")
	for f: String in failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("FAIL" if not failures.is_empty() else "PASS"))
	quit(1 if not failures.is_empty() else 0)
	return true
