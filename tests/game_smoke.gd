extends SceneTree
## Plays a full game through the real menu with simulated input: a keyboard
## player against a second player on gamepad number 2. It checks that each
## device only moves its own cursor and its own player, that each picks a
## formation and then a play from it on a panel that stays inside their half
## of the screen, that calls of one name in two fronts are each the right one,
## that a kick is called straight from the formations, that the person on
## defense can pick, move and switch defenders, that the game pauses when a
## player's controller goes away, and that a defensive play made in the
## designer can be saved and called. In the fourth quarter it holds the two
## buttons for a no-huddle and a spike after a play, and calls a timeout. It
## ends with a snap of one-player football against the computer.
##
## Saved plays go to a temporary file, never to the real playbook, and the
## franchise folder is a temporary one too.
## It cannot prove a physical controller works. A real controller plugged in
## while it runs is ignored.
##
##   godot --headless -s tests/game_smoke.gd
##
## Runs in real time (about a minute). Exits non-zero on failure.

const TIMEOUT := 180.0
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
var _kicked_off := false
var _received := false
var _metered := false
var sub := 0                   # how far through a stage that takes several presses
var off_pick: PlayData = null  # the cards the two players called
var def_pick: DefPlayData = null
var _walked := 0
var _cycled := false             # the next-formation button has been seen to work
var _confirms := 0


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
	var keys := {"right": KEY_D, "confirm": KEY_ENTER, "snap": KEY_SPACE, "cycle": KEY_E, "switch": KEY_L, "back": KEY_L, "designer": KEY_F}
	var pads := {"right": JOY_BUTTON_DPAD_RIGHT, "confirm": JOY_BUTTON_A, "snap": JOY_BUTTON_A,
		"cycle": JOY_BUTTON_RIGHT_SHOULDER, "switch": JOY_BUTTON_B, "back": JOY_BUTTON_B, "designer": JOY_BUTTON_Y}
	if player == 1:
		_tap(keys[what])
	else:
		_pad_tap(pads[what])


## Hold or let go of the button for a no-huddle or, with `spike`, a spike.
func _hold_tempo(player: int, on: bool, spike: bool = false) -> void:
	if player == 1:
		_key(KEY_L if spike else KEY_I, on)
	else:
		_pad(JOY_BUTTON_B if spike else JOY_BUTTON_Y, on)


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
	sub = 0


## On to the next part of a stage that takes several presses.
func _step() -> void:
	sub += 1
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


## What the card under a panel's cursor is called: a formation or a play.
func _on_card(p: PlayCallScreen) -> String:
	if p.selected >= p._items.size():
		return ""
	var it: Variant = p._items[p.selected]
	return String(it["label"]) if it is Dictionary else String(it.name)


## Moves a player's cursor to the card called `card`, one press of `how` at a
## time. True once it is there.
func _walk(player: int, card: String, how: String) -> bool:
	if _on_card(_panel(player)) == card:
		_walked = 0
		return true
	if stage_t < 0.2:
		return false
	stage_t = 0.0
	_walked += 1
	if _walked > maxi(24, _panel(player)._items.size() + 2):     # once round every card there is
		_fail("player %d never reached the card for %s; the cursor is on %s" % [player, card, _on_card(_panel(player))])
		_walked = 0
		return true
	_press(player, how)
	return false


## A player's panel shares the screen with the other's, so everything on it
## must be inside their own half: the panel, the row that leads back to the
## formations, and every card. The cards scroll up and down inside the panel,
## so one that is scrolled out of sight is only held to its sides.
func _inside_half(player: int, when: String) -> void:
	var p := _panel(player)
	var view := root.get_visible_rect()
	var half := Rect2(view.position, Vector2(view.size.x * 0.5, view.size.y))
	if p.where == PlayCallScreen.Where.RIGHT:
		half.position.x += view.size.x * 0.5
	var who := "player %d, %s" % [player, when]
	var frame := (p.get_child(0) as Control).get_global_rect()
	_expect(half.encloses(frame), "%s: the panel %s is outside their half %s" % [who, frame, half])
	_expect(p._crumb_row.is_visible_in_tree() and p._crumb.is_visible_in_tree(), "%s: the row that leads back to the formations is not showing" % who)
	for c: Control in [p._crumb_row, p._crumb, p._trail, p.title, p.blurb]:
		_expect(frame.encloses(c.get_global_rect()), "%s: %s %s is outside the panel %s" % [who, c.get_class(), c.get_global_rect(), frame])
	var window := p._scroll.get_global_rect()
	_expect(frame.encloses(window), "%s: the cards' window %s is outside the panel %s" % [who, window, frame])
	var whole := 0
	for c: PanelContainer in p.cards:
		var r := c.get_global_rect()
		_expect(r.position.x >= window.position.x - 0.5 and r.end.x <= window.end.x + 0.5, "%s: a card %s spills out of the sides of its window %s" % [who, r, window])
		if window.grow(0.5).encloses(r):
			whole += 1
	_expect(whole >= mini(p.cards.size(), p.cols() * 2), "%s: only %d of %d cards can be seen whole" % [who, whole, p.cards.size()])
	_expect(p.cols() == 2, "%s: half a screen should hold two cards across" % who)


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
		0:  # The menu: Play Now, then down to "2 Players", Enter.
			if menu != null and menu.is_visible_in_tree() and stage_t > 0.4:
				_expect(game == null, "a game started before the menu was used")
				steps = [KEY_ENTER, KEY_DOWN, KEY_ENTER]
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
			if game != null and not _kicked_off:
				_kick_off()
			elif game != null and _calling() and (game.drive.is_kickoff or game.drive.is_try):
				_first_and_ten()
			elif game != null and _calling():
				_expect(game.rules != null, "a two-player game has no clock or score")
				_expect(not menu.is_visible_in_tree(), "the menu is still showing over the game")
				var a := game.controllers[0] as HumanInput
				var b := game.controllers[1] as HumanInput
				_expect(a != null and b != null and a.prefix != b.prefix and a.prefix != "", "the two players do not have their own controls")
				_who_has_the_ball()
				_expect(_panel(1) != null and _panel(2) != null, "each player should have a play-call panel")
				for n: int in [1, 2]:
					_expect(_panel(n).level() == PlayCallScreen.Level.FORMATIONS and _panel(n).selected == 0, "player %d's panel should open on the formations" % n)
					_inside_half(n, "choosing a formation")
				_expect(_on_card(_panel(off)) == "Singleback" and _on_card(_panel(def)) == "4-3 Base", "the first cards should be the first formations, are %s and %s" % [_on_card(_panel(off)), _on_card(_panel(def))])
				_press(2, "right")
				_next("after the kickoff player %d has the ball. Gamepad pressed right" % off)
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
				_expect(_on_card(_panel(off)) == "Shotgun" and _on_card(_panel(def)) == "4-3 Pressure", "the cursors should be on formations, are on %s and %s" % [_on_card(_panel(off)), _on_card(_panel(def))])
				_press(off, "cycle")
				_next("both cursors are on their second formation; offense pressed the next-formation button")
		8:  # Formation first, then the play: the offense, and then the defense.
			var po := _panel(off)
			var pd := _panel(def)
			match sub:
				0:
					if stage_t > 0.3 and not _cycled:
						_cycled = true
						_expect(_on_card(po) == "Ace" and pd.selected == 1, "the next-formation button should step the offense's cursor on to Ace (on %s; the defense's at %d)" % [_on_card(po), pd.selected])
					elif _cycled and _walk(off, "Singleback", "cycle"):
						_expect(pd.selected == 1, "going round the formations moved the defense's cursor")
						_press(off, "confirm")
						_step()
				1:
					if stage_t > 0.4:
						_expect(po.level() == PlayCallScreen.Level.PLAYS and po.open_group() == "b:singleback", "confirm on a formation did not open it")
						_expect(game.pending_play == null, "opening a formation called a play")
						_expect(pd.level() == PlayCallScreen.Level.FORMATIONS and pd.selected == 1, "the offense opening a formation moved the defense's panel")
						_inside_half(off, "choosing a play")
						_press(off, "right")
						_step()
				2:
					if stage_t > 0.3:
						_expect(_on_card(po) == "Outside Toss", "the cursor should be on Outside Toss, is on %s" % _on_card(po))
						off_pick = po._items[po.selected]
						_press(off, "confirm")
						notes.append("%.1fs  offense opened Singleback and called %s" % [t, off_pick.name])
						_step()
				3:
					if stage_t > 0.4:
						_expect(game.state == FootballMatch.State.PLAY_CALL, "the teams lined up before the defense had called")
						_expect(game.pending_play == off_pick and game.pending_def == null, "the offense's call was not held for the defense")
						_step()
				4:
					if _walk(def, "4-3 Over", "cycle"):
						_press(def, "confirm")
						_step()
				5:
					if stage_t > 0.4:
						_expect(pd.level() == PlayCallScreen.Level.PLAYS and pd.open_group() == "b:4-3 over" and game.pending_def == null, "confirm on a front did not open it")
						_inside_half(def, "choosing a call")
						_press(def, "back")
						_step()
				6:
					if stage_t > 0.3:
						_expect(pd.level() == PlayCallScreen.Level.FORMATIONS and _on_card(pd) == "4-3 Over", "the back button did not go back to the fronts with the cursor on the one left (%s)" % _on_card(pd))
						_expect(game.pending_def == null, "going back called a play")
						_press(def, "confirm")
						_step()
				7:
					if stage_t > 0.4:
						_expect(pd.level() == PlayCallScreen.Level.PLAYS and _on_card(pd) == "Cover 3", "opened again, the cursor should be on Cover 3, is on %s" % _on_card(pd))
						def_pick = pd._items[pd.selected]
						_press(def, "confirm")
						_next("defense went to 4-3 Over, back, in again, and called %s" % def_pick.name)
		9:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.4:
				_expect(game.play.id == off_pick.id and game.play.name == "Outside Toss", "the offense got %s, not the play it picked" % game.play.name)
				_expect(game.def_called == def_pick and game.def_play.id == "4_3_over.cover_3" and game.def_play.formation == "4-3 Over", "the defense got %s (%s), not the Cover 3 of the front it picked" % [game.def_play.id, game.def_play.formation])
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
				_expect(game.play_log.size() == 2, "the kickoff and one play should be on the books, there are %d" % game.play_log.size())
				_expect(game.rules.clock < game.rules.quarter_len, "the clock did not run during the play")
				_next("play over: %s. Clock %s" % [game.last_result.summary(), game.rules.clock_text()])
			elif stage_t > 40.0:
				_fail("the play never ended")
				_next("gave up")
		15:  # A kick is on offer: it is called straight from the formations. The defense calls another front's Cover 3.
			match sub:
				0:
					if _calling():
						_who_has_the_ball()
						if not game.drive.is_try:
							game.drive.down = 4
						_step()
				1:
					if stage_t > 0.4:
						var po := _panel(off)
						var first: Variant = po._items[0] if not po._items.is_empty() else null
						_expect(po.level() == PlayCallScreen.Level.FORMATIONS and po.selected == 0 and first is PlayData and (first as PlayData).is_kick(), "with a kick on offer the offense's panel should open on it, among the formations (on %s)" % _on_card(po))
						_expect(po._items.any(func(it: Variant) -> bool: return it is Dictionary), "the formations are not offered beside the kicks")
						_inside_half(off, "with a kick on offer")
						off_pick = first as PlayData
						_plays_before = game.play_log.size()
						_press(off, "confirm")
						_step()
				2:
					if stage_t > 0.4:
						_expect(off_pick != null and game.pending_play == off_pick, "one press on the kick's card did not call it")
						# The defense's panel is where it last called from, unless the ball changed hands.
						if _panel(def).level() == PlayCallScreen.Level.PLAYS:
							_expect(_panel(def).open_group() == "b:4-3 over" and _on_card(_panel(def)) == "Cover 3", "the defense's panel should reopen on the call it last made, is on %s" % _on_card(_panel(def)))
							_press(def, "back")
						_step()
				3:
					if stage_t > 0.3 and _walk(def, "Nickel 4-2-5", "cycle"):
						_press(def, "confirm")
						_step()
				4:
					if stage_t > 0.4:
						_expect(_panel(def).open_group() == "b:nickel 4-2-5" and _on_card(_panel(def)) == "Cover 3", "the nickel's first card should be its Cover 3, is %s" % _on_card(_panel(def)))
						_press(def, "confirm")
						_step()
				5:
					if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
						_expect(game.play.is_kick(), "the kick was called but %s lined up" % game.play.name)
						_expect(game.def_called.id == "nickel_4_2_5.cover_3" and game.def_called.id != def_pick.id, "Cover 3 called from the nickel should be the nickel's, got %s" % game.def_called.id)
						_press(off, "snap")
						_next("%s against the nickel's %s; snapped" % [game.play.name, game.def_called.name])
					elif stage_t > 8.0:
						_fail("the kick and the defense's call never lined up")
						_next("gave up")
		16:
			_work_meter(off)
			if game.kicking != null and game.kicking.meter.done():
				_metered = true
			if stage_t > 1.0 and (_calling() or game.state == FootballMatch.State.GAME_OVER):
				_expect(game.play_log.size() > _plays_before, "the kick is not on the books")
				_expect(_metered, "the meter was never finished")
				_next("kick over: %s" % game.last_result.summary())
			elif stage_t > 60.0:
				_fail("the kick never ended")
				_next("gave up")
		17:  # A controller comes unplugged, then the defensive designer.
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
		18:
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
		19:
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
		20:
			if stage_t > 0.16:
				stage_t = 0.0
				if root.gui_get_focus_owner() == designer.save_button:
					_tap(KEY_ENTER)
					_next("on Save; pressed Enter")
				elif steps.size() > DefAssign.ids().size() / 2 + 4:     # a row of the list of jobs for each press, and a few more
					_fail("could not reach Save with the arrow keys")
					_next("gave up")
				else:
					steps.append(0)
					_tap(KEY_DOWN)
		21:
			if stage_t > 0.4:
				_expect(designer.book.def_plays.size() == 1, "the defensive play was not saved")
				made_up = designer.dplay_name
				_tap(KEY_ESCAPE)
				_next("saved %s; pressed Esc" % made_up)
		22:
			if stage_t > 0.5:
				_expect(not designer.visible and not paused, "Esc did not close the designer")
				var p := _panel(def)
				_expect(p.selected < p._items.size() and p._items[p.selected].name == made_up, "the new play is not selected on the defensive panel")
				_expect(p.level() == PlayCallScreen.Level.PLAYS, "the panel should be showing the plays of the new play's formation")
				_plays_before = game.play_log.size()
				_press(def, "confirm")
				_confirms = 0
				_next("defense tried to call its new play before the offense had called")
		23:  # The offense calls whatever its cursor leads to: a formation opens first.
			if stage_t > 0.4:
				if game.state != FootballMatch.State.PLAY_CALL:
					_next("both players confirmed")
				elif game.pending_play != null:
					_expect(_panel(def).look().contains("PERSONNEL"), "the defense is not told who the offense sent on (%s)" % _panel(def).look())
					_press(def, "confirm")
					_next("offense called; the defense sees %s and confirms" % _panel(def).look())
				elif _confirms >= 4:
					_fail("the offense could not call a play with the confirm button")
					_next("gave up")
				else:
					_expect(game.pending_def == null, "the defense called before the offense had")
					_confirms += 1
					stage_t = 0.0
					_press(off, "confirm")
		24:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
				_expect(game.def_play.name == made_up, "expected %s, got %s" % [made_up, game.def_play.name])
				# Late in the game with plenty of field, for what comes next.
				game.rules.quarter = GameState.LAST_QUARTER
				game.rules.clock = 200.0
				_mid_field()
				_press(off, "snap")
				_next("lined up against %s; snapped" % game.def_play.name)
			elif stage_t > 8.0:
				_fail("the custom defensive play was never called")
				_next("gave up")
		25:
			if game.play_log.size() > _plays_before and game.state != FootballMatch.State.LIVE:
				_who_has_the_ball()
				_next("play over: %s" % game.last_result.summary())
				if game.can_hurry():
					_hold_tempo(off, true)
				else:
					notes.append("       NOT CHECKED: no-huddle and spike, because the play left nothing to hurry for")
					stage += 1
			elif stage_t > 45.0:
				_fail("the play against the custom defense never ended")
				_next("gave up")
		26:
			_hurry_up()
		27:  # Back to the menu, then one player against the computer.
			if stage_t > 0.5:
				main.call("show_menu")
				_next("asked for the main menu")
		28:
			if stage_t > 0.5:
				_expect(main.get("game") == null, "going to the menu did not end the game")
				_expect(menu.is_visible_in_tree() and menu.page == MainMenu.Page.MODES, "the menu did not come back")
				main.call("start", {"mode": "1p", "team": 0, "quarter": 120.0})
				_next("menu is back; started 1 Player vs CPU")
		29:
			if game != null and not _received:
				_receive()
			elif game != null and _calling() and (game.drive.is_kickoff or game.drive.is_try):
				_first_and_ten()
			elif game != null and _calling():
				var mine := game.controllers[0] as HumanInput
				_expect(mine != null and mine.prefix == "", "the single player should use the shared controls")
				_expect(game.controllers[1] is BotInput, "the other team should be the computer")
				_expect(_find(main, "pcs").size() == 1, "one player should have one play-call panel")
				var only: PlayCallScreen = _find(main, "pcs")[0]
				_expect(only.where == PlayCallScreen.Where.CENTRE and only.level() == PlayCallScreen.Level.FORMATIONS and only.cols() == 3, "one player's panel should be the wide one, on the formations")
				_plays_before = game.play_log.size()
				_tap(KEY_ENTER)
				_next("the human is on %s; pressed Enter on the first formation" % ("offense" if game.input == mine else "defense"))
		30:
			if stage_t > 0.4:
				var only: PlayCallScreen = _find(main, "pcs")[0]
				_expect(only.level() == PlayCallScreen.Level.PLAYS and game.state == FootballMatch.State.PLAY_CALL, "Enter on a formation should open it and call nothing")
				var frame := (only.get_child(0) as Control).get_global_rect()
				_expect(root.get_visible_rect().encloses(frame) and frame.encloses(only._crumb_row.get_global_rect()), "the wide panel %s does not fit the screen" % frame)
				_tap(KEY_ENTER)
				_next("pressed Enter again to call %s" % _on_card(only))
		31:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
				if game.is_human(game.input):
					_tap(KEY_SPACE)
				_next("at the line: %s against %s" % [game.play.name, game.def_play.name])
			elif stage_t > 10.0:
				_fail("one-player: the teams never lined up")
				_next("gave up")
		32:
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


## Works the kicking meter for whoever has the ball, as somebody watching it
## would: start it, stop the power near the top and the marker in the middle.
func _work_meter(player: int) -> void:
	var k := game.kicking
	if k == null or game.state != FootballMatch.State.LIVE or k.stage != KickPlay.Stage.HELD:
		return
	if not _release_keys.is_empty() or not _release_pad.is_empty() or not (k.placed() or game.ball.state == Ball.S.HELD):
		return
	var due: bool = {KickMeter.Stage.WAIT: true, KickMeter.Stage.POWER: k.meter.at >= 0.8, KickMeter.Stage.ACCURACY: k.meter.at >= -0.06}.get(k.meter.stage, false)
	if due:
		stage_t = 0.0
		_press(player, "snap")


## The kickoff that opens a game, with both of them pressing buttons.
func _kick_off() -> void:
	match sub:
		0:
			if _calling():
				_who_has_the_ball()
				_expect(_on_card(_panel(off)) == "Kick Deep" and _on_card(_panel(def)) == "Kick Return", "a game should open on a kickoff, the panels are on %s and %s" % [_on_card(_panel(off)), _on_card(_panel(def))])
				_press(1, "confirm")
				_step()
		1:
			if stage_t > 0.3:
				_press(2, "confirm")
				_step()
		2:
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 0.7:
				_expect(KickView.showing(game), "the kicking meter is not on the screen")
				_expect(not game.turned(), "with two players the camera should stay where it is")
				_press(off, "snap")
				_step()
			elif stage_t > 8.0:
				_fail("the kickoff never lined up")
				_next("gave up")
		3:
			_work_meter(off)
			if game.state != FootballMatch.State.LIVE and not game.play_log.is_empty():
				var m := game.kicking.meter
				_expect(m.done() and m.power > 0.6 and m.verdict() in ["PERFECT", "GOOD"], "the presses did not set the meter: power %.2f, %s" % [m.power, m.verdict()])
				notes.append("%.1fs  player %d kicked off, power %.2f, %s: %s" % [t, off, m.power, m.verdict().to_lower(), game.last_result.ending])
				_kicked_off = true
				sub = 0
			elif game.time > 40.0:
				_fail("the kickoff never ended")
				_next("gave up")


## One player waiting for the computer's kickoff: the camera is behind the man
## who is to return it.
func _receive() -> void:
	match sub:
		0:
			if _calling() and game.is_human(game.input):
				# The toss went the other way.
				game.rules.poss = 1
				game._apply_step({"kind": "kickoff", "team": 1, "ball_on": GameState.KICK_FROM, "why": "kickoff"})
			elif _calling():
				_expect(not game.is_human(game.input) and _on_card(_find(main, "pcs")[0]) == "Kick Return", "the person's team should be receiving")
				_tap(KEY_ENTER)
				_step()
		1:
			if game.state == FootballMatch.State.LIVE:
				var cam: Node3D = main.get("camera")
				_expect(game.turned() and game.chaser == game.kicking.returner, "the person should be the returner")
				_expect(cam.position.z < game.kicking.returner.position.z, "and see it from behind him")
				_expect(not KickView.showing(game), "the computer's meter is not for the person to see")
				_step()
			elif stage_t > 15.0:
				_fail("the computer never kicked off")
				_next("gave up")
		2:
			if game.returning and not held_keys.has(KEY_W):
				_key(KEY_W, true)
			if game.state != FootballMatch.State.LIVE:
				_key(KEY_W, false)
				notes.append("%.1fs  the computer kicked off: %s, returned %.0f yards" % [t, game.last_result.ending, game.last_result.return_yards])
				_received = true
				sub = 0
			elif stage_t > 45.0:
				_fail("the return never ended")
				_next("gave up")


## Wherever the kickoff left things, first and ten for whoever is to have it.
func _first_and_ten() -> void:
	if game.drive.is_kickoff or game.drive.is_try:
		game.rules.poss = 0
		game._apply_step({"kind": "drive", "team": 0, "ball_on": 25.0, "ball_x": 0.0, "why": "kickoff"})


func _mid_field() -> void:
	game.drive.ball_on = 40.0
	game.drive.down = 1
	game.drive.line_to_gain = 50.0


## After a play, with the no-huddle button already down: the plays of the one
## formation, a snap, then the other button for a spike, then a timeout.
func _hurry_up() -> void:
	match sub:
		0:
			if game.tempo == "no_huddle":
				_hold_tempo(off, false)
				_expect(game.state == FootballMatch.State.PLAY_CALL, "a no-huddle should go to choosing a play")
				_mid_field()
				_step()
			elif stage_t > 2.0:
				_hold_tempo(off, false)
				_fail("holding the no-huddle button after a play did nothing")
				_next("gave up")
		1:
			if stage_t > 0.5:
				var p := _panel(off)
				_expect(p.level() == PlayCallScreen.Level.PLAYS, "in a no-huddle the panel should open on the plays")
				for it: Variant in p._items:
					_expect(it is PlayData and (it as PlayData).formation == game.last_play.formation, "a no-huddle offers something outside the formation on the field")
				_plays_before = game.play_log.size()
				_press(off, "confirm")
				_step()
		2:  # The defense is given a few seconds and then plays what it last played.
			if game.state == FootballMatch.State.PRE_SNAP and game.state_t > 1.5:
				notes.append("%.1fs  no huddle: %s against %s" % [t, game.play.name, game.def_play.name])
				_press(off, "snap")
				_step()
			elif stage_t > 10.0:
				_fail("the no-huddle play never lined up")
				_next("gave up")
		3:
			if game.play_log.size() > _plays_before and game.state == FootballMatch.State.POST_PLAY:
				notes.append("%.1fs  play over: %s" % [t, game.last_result.summary()])
				if game.can_spike():
					_hold_tempo(off, true, true)
					_step()
				else:
					notes.append("       NOT CHECKED: the spike, because the clock had stopped")
					_next("no spike to make")
			elif stage_t > 45.0:
				_fail("the no-huddle play never ended")
				_next("gave up")
		4:
			if game.tempo == "spike":
				_hold_tempo(off, false, true)
				_step()
			elif stage_t > 2.0:
				_hold_tempo(off, false, true)
				_fail("holding the spike button after a play did nothing")
				_next("gave up")
		5:
			if game.state == FootballMatch.State.PRE_SNAP and stage_t > 0.3:
				_expect(game.play.id == "special.spike", "the spike button lined up in %s" % game.play.name)
				if def == 1:
					_tap(KEY_BACKSPACE)
				else:
					_pad_tap(JOY_BUTTON_BACK)
				_step()
			elif stage_t > 4.0:
				_fail("the spike never lined up")
				_next("gave up")
		6:
			if stage_t > 0.4:
				_expect(game.rules.timeouts[1 - game.poss] == GameState.TIMEOUTS - 1, "the defense's timeout was not taken")
				_expect(game.state == FootballMatch.State.PLAY_CALL and not game.rules.running, "a timeout should send them back to the huddle with the clock stopped")
				_next("spike formation, then a timeout by the defense")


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
