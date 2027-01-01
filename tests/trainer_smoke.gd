extends SceneTree
## Goes through the skills trainer with simulated input: from the main menu to
## the list of drills, into one, through its reps to the summary, on to the
## next level, and back out to the main menu. Once with the keyboard and once
## with a controller. It checks that a set can be started again in the middle,
## that the pause menu stops the drill, that every drill can be put on the
## field with its screens, and that a finished set leaves a personal best.
##
## Bests, saved plays and franchises go to temporary files, never to the real
## ones. A real controller plugged in while it runs is ignored.
##
##   godot --headless -s tests/trainer_smoke.gd
##
## Takes about half a minute. Exits non-zero on failure.

const TIMEOUT := 160.0
const KICKS := ["field_goals", "coffin_corner", "wacky_kicks"]
const PAD := 6

var main: Node
var t := 0.0
var stage := 0
var stage_t := 0.0
var failures: Array[String] = []
var notes: Array[String] = []
var bests := ""
var by_pad := false              # the second time round
var each := 0                    # which drill, when they are all tried
var _let_go: Array = []
var _metered := false


func _initialize() -> void:
	InputSetup.listen_to_one_pad(PAD)
	var at := OS.get_cache_dir().path_join("open_football_trainer_smoke_%d" % OS.get_process_id())
	bests = at + ".json"
	main = load("res://main.tscn").instantiate()
	main.set("trainer_path", bests)
	main.set("book_path", at + "_book.json")
	main.set("franchise_dir", at + "_leagues")
	main.set("_seed", 11)
	root.add_child(main)


# ------------------------------------------------------------------ input

func _send(what: Variant, pressed: bool) -> void:
	if what is Array:
		var b := InputEventJoypadButton.new()
		b.device = PAD
		b.button_index = what[0]
		b.pressed = pressed
		b.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(b)
		return
	var k := InputEventKey.new()
	k.physical_keycode = what
	k.keycode = what
	k.pressed = pressed
	Input.parse_input_event(k)


## One press of a control on whichever device it is this time.
func _press(what: String) -> void:
	var keys := {"confirm": KEY_ENTER, "down": KEY_DOWN, "back": KEY_ESCAPE, "snap": KEY_SPACE, "retry": KEY_BACKSPACE, "pause": KEY_ESCAPE}
	var pads := {"confirm": JOY_BUTTON_A, "down": JOY_BUTTON_DPAD_DOWN, "back": JOY_BUTTON_B, "snap": JOY_BUTTON_A, "retry": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START}
	var code: Variant = [pads[what]] if by_pad else keys[what]
	_send(code, true)
	_let_go.append(code)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append("stage %d (%s): %s" % [stage, "controller" if by_pad else "keyboard", what])


func _next(note: String) -> void:
	notes.append("%5.1fs  %s" % [t, note])
	stage += 1
	stage_t = 0.0


func _focus() -> String:
	var b := root.gui_get_focus_owner() as Button
	return b.text if b != null else ""


## Moves down until the button that starts with `text` has the focus, then
## chooses it. True once it has.
func _choose(text: String) -> bool:
	if stage_t < 0.2 or fmod(stage_t, 0.12) > 0.03 or not _let_go.is_empty():
		return false
	if _focus().begins_with(text):
		_press("confirm")
		return true
	_press("down")
	_expect(stage_t < 6.0, "never reached the button '%s', stuck on '%s'" % [text, _focus()])
	return stage_t >= 6.0


func _find_buttons(n: Node) -> Array:
	var out: Array = []
	for c: Node in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree():
			out.append(c)
		out.append_array(_find_buttons(c))
	return out


func _drill() -> DrillMatch:
	return main.get("game") as DrillMatch


func _process(dt: float) -> bool:
	t += dt
	stage_t += dt
	var up := _let_go.duplicate()
	_let_go.clear()
	for code: Variant in up:
		_send(code, false)
	var menu: MainMenu = main.get("menu")
	var trainer: TrainerScreen = main.get("trainer")
	var hud: DrillHud = main.get("drill_hud")
	var g := _drill()
	match stage:
		0:
			if _choose("Skills Trainer"):
				_next("chose Skills Trainer from the main menu")
		1:
			if stage_t > 0.3:
				_expect(trainer.is_visible_in_tree() and trainer.page == TrainerScreen.Page.LIST and not menu.visible, "the list of drills should be up")
				var seen := root.get_visible_rect()
				var shown := _find_buttons(trainer).filter(func(b: Button) -> bool: return seen.encloses(b.get_global_rect()))
				_expect(shown.size() == DrillCatalog.all().size() + 1, "every drill and the way out should fit on the screen (%d do)" % shown.size())
				_expect(by_pad or _focus() == DrillCatalog.all()[0].title, "the cursor should be on the first drill, not '%s'" % _focus())
				var first := root.gui_get_focus_owner()
				_expect(by_pad or first != null and (first.find_valid_focus_neighbor(SIDE_RIGHT) as Button).text == DrillCatalog.all()[1].title, "and right of it should be the second")
				_press("back")
				_next("went back")
		2:
			if stage_t > 0.3:
				_expect(menu.is_visible_in_tree() and not trainer.visible, "back should lead to the main menu")
				_next("the main menu is back")
		3:
			if _choose("Skills Trainer"):
				_next("in again")
		4:
			if _choose("Pass Protection"):
				_next("picked a drill")
		5:
			if _choose("Level"):
				_expect(trainer.page == TrainerScreen.Page.SETUP, "the drill's own page should be up")
				_next("changed the level")
		6:
			if stage_t > 0.3:
				_expect(trainer.level == (1 if not by_pad else 2), "the level should have gone up, it is %d" % trainer.level)
				_expect(_focus().begins_with("Level"), "and the cursor should still be on it")
				main.get("trainer").level = 0
				trainer.show_page(TrainerScreen.Page.SETUP)
				_next("and put it back")
		7:
			if _choose("Start"):
				_next("started it")
		8:
			if stage_t > 0.5:
				_expect(g != null and g.drill.id == "pass_protection" and not trainer.is_visible_in_tree(), "the drill should be on the field")
				if g == null:
					return _finish()
				_expect(hud._card != null and not g.begun, "it should wait, and say how to play it")
				_expect((g.you as HumanInput).style() == (Glyphs.Style.XBOX if by_pad else Glyphs.Style.KEYBOARD), "with the names of the buttons on this device")
				g.drill.reps = 2
				_press("snap")
				_next("the drill is up; pressed the button to start")
		9:
			if g.state == FootballMatch.State.LIVE:
				_expect(hud._card == null, "the explanation should be out of the way")
				_press("pause")
				_next("a rep is on; paused")
			elif stage_t > 5.0:
				_expect(false, "the rep never started")
				return _finish()
		10:
			if stage_t > 0.4:
				_expect(paused and hud._pause != null, "it should be paused")
				_press("confirm")
				_next("chose Resume")
		11:
			if stage_t > 0.2:
				_expect(not paused and hud._pause == null, "it should be going again")
				_press("retry")
				_next("asked to start the set again")
		12:
			if stage_t > 0.2:
				_expect(g.state == FootballMatch.State.PRE_SNAP and g.reps.is_empty() and not g.begun, "the set should be back at its first rep")
				_press("snap")
				_next("and started it")
		13:
			if g.state == FootballMatch.State.POST_PLAY and not hud._banner.visible:
				_expect(false, "the result should be up")
			if g.state == FootballMatch.State.GAME_OVER:
				_expect(hud._title.text == g.reps[-1].title and hud._why.text == g.reps[-1].why, "the result of the last rep should have been shown")
				_next("the set is over: %d points" % g.score())
			elif stage_t > 25.0:
				_expect(false, "the set never ended")
				return _finish()
		14:
			if _choose("Next level"):
				_next("chose the next level")
		15:
			if stage_t > 0.5:
				_expect(g != null and g.drill.level == 1 and g.reps.is_empty(), "the next level should be on the field")
				_press("pause")
				_next("there it is; paused")
		16:
			if _choose("Back to the drills"):
				_next("chose the drill list")
		17:
			if stage_t > 0.4:
				_expect(_drill() == null and not paused, "the drill should be over")
				_expect(trainer.is_visible_in_tree() and trainer.page == TrainerScreen.Page.LIST and _focus().begins_with("Pass Protection"), "the list should be back, on the drill that was played, not on '%s'" % _focus())
				_press("back")
				_next("back at the list")
		18:
			if stage_t > 0.4:
				_expect(menu.is_visible_in_tree(), "and from there to the main menu")
				if not by_pad:
					by_pad = true
					notes.append("        now with a controller")
					stage = 0
					stage_t = 0.0
				else:
					# A set to keep: played by the bot, handed in like a person's.
					main.call("start_drill", "oklahoma", 0, 0)
					var bot := DrillBot.new()
					g = _drill()
					g.you = bot
					g.input = bot
					g.drill.reps = 1
					_next("at the main menu; a set for the records")
		19:
			if g.state == FootballMatch.State.GAME_OVER:
				_expect(hud.new_best and FileAccess.file_exists(bests), "a first set with points should be saved as a best (%d)" % g.score())
				_next("saved")
			elif stage_t > 20.0:
				_expect(false, "the set never ended")
				return _finish()
		20:
			var all := DrillCatalog.all()
			if each > 0 and stage_t < 0.25:
				return false
			var every := []          # each drill at each of the levels it has
			for d: Drill in all:
				for l: int in d.levels():
					every.append([d, l])
			if each >= every.size():
				_next("every drill came up at every level")
				each = 0
				_start_kicks()
				return false
			var next: Drill = every[each][0]
			main.call("start_drill", next.id, next.variants.size() - 1, every[each][1])
			_expect(_drill().drill.level == every[each][1], "%s should be at level %d" % [next.id, every[each][1]])
			_drill().begun = true
			_drill()._start_rep()
			each += 1
			stage_t = 0.0
		21:  # A kick in each of the kicking drills, on the keyboard and then on the controller.
			var k := g.kicking
			if g.reps.size() > 0:
				_expect(_metered, "%s: the presses never finished the meter" % g.drill.title)
				notes.append("%5.1fs  %s, %s: %s" % [t, g.drill.title, "controller" if by_pad else "keyboard", g.reps[0].title])
				each += 1
				if each >= KICKS.size() * 2:
					return _finish()
				_start_kicks()
			elif stage_t > 20.0:
				_expect(false, "%s: the kick never ended" % g.drill.title)
				return _finish()
			elif stage_t > 0.4 and k != null and up.is_empty():
				_metered = _metered or k.meter.done()
				var ready := k.stage == KickPlay.Stage.HELD and (k.placed() or g.ball.state == Ball.S.HELD)
				var due: bool = {KickMeter.Stage.WAIT: ready, KickMeter.Stage.POWER: k.meter.at >= 0.8, KickMeter.Stage.ACCURACY: k.meter.at >= -0.06}.get(k.meter.stage, false)
				if g.state == FootballMatch.State.PRE_SNAP and fmod(stage_t, 0.3) < 0.03:
					_expect(KickView.showing(g) == g.begun, "%s: the meter is not showing" % g.drill.title)
					_press("snap")
				elif g.state == FootballMatch.State.LIVE and due:
					_press("snap")
	if t > TIMEOUT:
		_expect(false, "timed out")
		return _finish()
	return false


func _start_kicks() -> void:
	by_pad = each >= KICKS.size()
	_metered = false
	main.call("start_drill", KICKS[each % KICKS.size()], 0, 0)
	stage_t = 0.0


func _finish() -> bool:
	paused = false
	if FileAccess.file_exists(bests):
		DirAccess.remove_absolute(bests)
	print("")
	for n: String in notes:
		print("  %s" % n)
	print("")
	for f: String in failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("FAIL" if not failures.is_empty() else "PASS"))
	quit(1 if not failures.is_empty() else 0)
	return true
