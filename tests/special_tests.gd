extends SceneTree
## Unit tests for the clock and for special teams. No window needed.
##
##   godot --headless -s tests/special_tests.gd
##   godot --headless -s tests/special_tests.gd -- --only=test_spike,test_timeouts
##
## The same as run_tests.gd in every other way; kept apart from it so that the
## two can be run side by side. Every method whose name starts with "test_" is
## run. Exits non-zero if anything fails.

const DT := 1.0 / 60.0

var _checks := 0
var _failures: Array[String] = []
var _current := ""


func _initialize() -> void:
	var only: Array[String] = []
	var times := OS.get_cmdline_user_args().has("--times")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			for n: String in arg.trim_prefix("--only=").split(",", false):
				only.append(n.strip_edges())
	var picking := not only.is_empty()
	var ran := 0
	for m: Dictionary in get_script().get_script_method_list():
		var t: String = m["name"]
		if not t.begins_with("test_") or (picking and t not in only):
			continue
		only.erase(t)
		ran += 1
		_current = t
		var began := Time.get_ticks_msec()
		call(t)
		if times:
			print("TIME %s %.2f" % [t, (Time.get_ticks_msec() - began) / 1000.0])
	for missing: String in only:
		_failures.append("%s: there is no test of that name" % missing)
	if ran < 1:
		_failures.append("no test was run")
	print("")
	print("%d checks, %d failed" % [_checks, _failures.size()])
	for f: String in _failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("FAIL" if not _failures.is_empty() else "PASS"))
	quit(1 if not _failures.is_empty() else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failures.append("%s: %s" % [_current, what])


func _near(a: float, b: float, what: String, tol: float = 0.01) -> void:
	_ok(absf(a - b) <= tol, "%s (got %.3f, wanted %.3f)" % [what, a, b])


func _result(type: String, end_yards: float, how: String = "tackle") -> PlayResult:
	var r := PlayResult.new()
	r.type = type
	r.end_yards = end_yards
	r.how = how
	return r


## A person, as far as the match can tell, who does what the test says.
class Hand extends InputProvider:
	var person := true
	var snap := false
	var mv := Vector2.ZERO
	var sprint := false
	var tempo := ""
	var timeout := false
	var play: PlayData = null
	var def: DefPlayData = null
	var aim := 0.0
	var kick := false
	var fake := ""
	var wave := false
	var knee := false

	func kick_aim(_g: FootballMatch) -> float:
		return aim

	func kick_pressed(_g: FootballMatch) -> bool:
		var was := kick
		kick = false
		return was

	func fake_pressed() -> String:
		var was := fake
		fake = ""
		return was

	func fair_catch_pressed() -> bool:
		return wave

	func knee_pressed() -> bool:
		return knee

	func manual_defense() -> bool:
		return person

	func snap_pressed() -> bool:
		return snap

	func move_vector() -> Vector2:
		return mv

	func sprint_held() -> bool:
		return sprint

	func tempo_held(_g: FootballMatch) -> String:
		return tempo

	func timeout_pressed(_g: FootballMatch) -> bool:
		var was := timeout
		timeout = false
		return was

	func pick_play(_g: FootballMatch) -> PlayData:
		var p := play
		play = null
		return p

	func pick_defense(_g: FootballMatch) -> DefPlayData:
		var d := def
		def = null
		return d


## A full game with no window. Whoever is left out is the computer. It opens
## with a drive at the 25 unless it is to have `kickoffs`.
func _game(seed_value: int, a: InputProvider = null, b: InputProvider = null, quarter: float = 300.0, kickoffs: bool = false) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.break_time = 0.0
	g.rng.seed = seed_value
	g.rules = GameState.new(quarter, 0)
	g.rules.live_kickoffs = kickoffs
	g.controllers[0] = a
	g.controllers[1] = b
	root.add_child(g)
	g.setup()
	return g


func _done(g: FootballMatch) -> void:
	root.remove_child(g)
	g.free()


## Steps until `until` says so; false if that takes more than `limit` seconds.
func _run(g: FootballMatch, limit: float, until: Callable) -> bool:
	for i in int(limit / DT):
		if until.call():
			return true
		g.step(DT)
	return until.call()


func _spot(g: FootballMatch, ball_on: float, down: int, to_go: float = 10.0) -> void:
	g.drive.ball_on = ball_on
	g.drive.down = down
	g.drive.line_to_gain = minf(ball_on + to_go, 100.0)


func _named(g: FootballMatch, id: String) -> PlayData:
	for p: PlayData in g.plays:
		if p.id == id:
			return p
	return null


## Puts the game right after an ordinary play that gained four yards, with
## the clock where it is asked to be.
func _after_a_play(g: FootballMatch, quarter: int, clock: float) -> void:
	g.rules.quarter = quarter
	g.rules.clock = clock
	g.rules.warned = clock <= 120.0 and quarter in [2, 4]
	g.call_play(_named(g, "singleback.inside_zone"))
	if g.pending_def == null and g.state == FootballMatch.State.PLAY_CALL:
		g.call_defense(DefensePlaybook.cover_3())
	g.rules.clock = clock
	g.snap()
	g._end_play("tackle", Vector3(0.0, 0.0, g.los_z - 4.0))


# ---------------------------------------------------------------- the clock

func _play_out(gs: GameState, dr: Drive, res: PlayResult, seconds: float = 0.0) -> String:
	gs.tick(seconds, dr)
	dr.apply(res)
	return gs.record(res, dr)


func test_what_stops_the_clock() -> void:
	# Incompletions always, the sideline only late in a half.
	for c: Array in [[1, 200.0, false], [2, 200.0, false], [2, 100.0, true], [3, 100.0, false], [4, 299.0, true], [5, 250.0, true]]:
		var gs := GameState.new(300.0, 0)
		gs.quarter = c[0]
		gs.clock = c[1]
		gs.warned = gs.ends_a_half() and gs.clock <= 120.0
		var what := "quarter %d with %d seconds left" % [c[0], int(c[1])]
		_play_out(gs, Drive.new(25.0), _result("run", 29.0))
		_ok(gs.running, "a tackle in bounds leaves it running, " + what)
		_play_out(gs, Drive.new(25.0), _result("incomplete", 25.0, "incomplete"))
		_ok(not gs.running, "an incompletion stops it, " + what)
		_play_out(gs, Drive.new(25.0), _result("run", 29.0, "oob"))
		_ok(gs.running != bool(c[2]), "out of bounds %s it, %s" % ["stops" if c[2] else "does not stop", what])
		_play_out(gs, Drive.new(25.0), _result("complete", 29.0, "oob"))
		_ok(gs.running != bool(c[2]), "and the same after a catch, " + what)
	var short := GameState.new(120.0, 0)
	short.quarter = 2
	_ok(short.in_hurry_window(), "a two-minute second quarter is after the warning all along")


func test_two_minute_warning() -> void:
	# During a play: at the end of it.
	var gs := GameState.new(300.0, 0)
	gs.quarter = 2
	gs.clock = 123.0
	_ok(not gs.in_hurry_window(), "before the warning the window is shut")
	_ok(_play_out(gs, Drive.new(25.0), _result("run", 29.0), 6.0) == "warning" and gs.clock == 117.0 and not gs.running, "a play that crosses two minutes ends with the warning")
	_ok(gs.in_hurry_window(), "and opens it")
	_ok(_play_out(gs, Drive.new(25.0), _result("run", 29.0), 6.0) == "" and gs.running, "it is given once")
	# Between plays: on the dot.
	gs = GameState.new(300.0, 0)
	gs.quarter = 4
	gs.clock = 124.0
	_play_out(gs, Drive.new(25.0), _result("run", 29.0))
	_ok(gs.idle(1.0) == "" and gs.clock == 123.0, "the clock runs in real time between plays")
	_ok(gs.break_huddle() == "warning" and gs.clock == 120.0 and not gs.running, "the huddle runs into it and it stops at 2:00")
	_ok(gs.idle(5.0) == "" and gs.clock == 120.0, "and stays there until the snap")
	# Not in the first or third, nor when the quarter is no longer than that.
	for c: Array in [[1, 300.0], [3, 300.0], [2, 120.0]]:
		gs = GameState.new(c[1], 0)
		gs.quarter = c[0]
		gs.clock = 119.0
		_ok(_play_out(gs, Drive.new(25.0), _result("run", 29.0), 1.0) == "", "no warning in quarter %d of %d seconds" % [c[0], int(c[1])])


func test_huddle_cost() -> void:
	var gs := GameState.new(300.0, 0)
	_play_out(gs, Drive.new(25.0), _result("run", 29.0), 5.0)
	gs.idle(4.0)
	_ok(gs.break_huddle() == "", "nothing special happens")
	_near(gs.clock, 295.0 - 15.0, "a huddle costs fifteen seconds in all, however quickly it is over")
	_near(gs.play_clock, 25.0, "off the play clock as well")
	gs = GameState.new(300.0, 0)
	_play_out(gs, Drive.new(25.0), _result("run", 29.0))
	for i in 20:
		gs.idle(1.0)
	gs.break_huddle()
	_near(gs.clock, 280.0, "and a slow one costs what it took")
	gs = GameState.new(300.0, 0)
	_play_out(gs, Drive.new(25.0), _result("incomplete", 25.0))
	gs.idle(10.0)
	gs.break_huddle()
	_near(gs.clock, 300.0, "with the clock stopped it costs nothing")
	gs.quarter = 1
	gs.clock = 6.0
	_play_out(gs, Drive.new(25.0), _result("run", 29.0))
	_ok(gs.break_huddle() == "period" and gs.next_step()["kind"] == "break" and gs.quarter == 2, "time can run out in the huddle")


func test_timeouts() -> void:
	var gs := GameState.new(300.0, 0)
	_ok(gs.timeouts == [3, 3], "three each")
	_play_out(gs, Drive.new(25.0), _result("run", 29.0))
	_ok(gs.take_timeout(1) and gs.timeouts == [3, 2] and not gs.running, "one stops the clock")
	_ok(not gs.take_timeout(0) and not gs.take_timeout(1), "only one between two plays")
	for i in 2:
		_play_out(gs, Drive.new(25.0), _result("run", 29.0))
		gs.take_timeout(1)
	_play_out(gs, Drive.new(25.0), _result("run", 29.0))
	_ok(gs.timeouts == [3, 0] and not gs.take_timeout(1) and gs.running, "and none when they are gone")
	gs.quarter = 1
	gs.clock = 0.5
	_play_out(gs, Drive.new(25.0), _result("run", 29.0), 1.0)
	gs.next_step()
	_ok(gs.quarter == 2 and gs.timeouts == [3, 0], "a new quarter does not bring them back")
	_play_out(gs, Drive.new(25.0), _result("run", 29.0), 400.0)
	gs.next_step()
	_ok(gs.quarter == 3 and gs.timeouts == [3, 3], "a new half does")
	gs.quarter = 4
	gs.next_step()
	_play_out(gs, Drive.new(25.0), _result("run", 29.0), 400.0)
	gs.next_step()
	_ok(gs.quarter == GameState.OVERTIME and gs.timeouts == [2, 2], "two in overtime")

	# In a game, from either side and at the line.
	var a := Hand.new()
	var b := Hand.new()
	var g := _game(4, a, b)
	_after_a_play(g, 1, 200.0)
	g.post_time = 5.0
	b.timeout = true
	g.step(DT)
	_ok(g.rules.timeouts == [3, 2] and not g.rules.running, "the defense can call one")
	_after_next_down(g)
	_after_a_play(g, 1, 200.0)
	g.post_time = 0.0
	_after_next_down(g)
	g.call_play(_named(g, "singleback.inside_zone"))
	g.call_defense(DefensePlaybook.cover_3())
	_ok(g.state == FootballMatch.State.PRE_SNAP and g.rules.running, "lined up with the clock running")
	a.timeout = true
	g.step(DT)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_play == null and g.rules.timeouts == [2, 2], "at the line it sends them back to the huddle")
	_done(g)


func _after_next_down(g: FootballMatch) -> void:
	_run(g, 12.0, func() -> bool: return g.state == FootballMatch.State.PLAY_CALL)


func test_play_clock() -> void:
	var a := Hand.new()
	var b := Hand.new()
	var g := _game(4, a, b)
	_after_a_play(g, 1, 200.0)
	_after_next_down(g)
	var was := g.drive.ball_on
	var down := g.drive.down
	var gain := g.drive.line_to_gain
	_ok(_run(g, 41.0, func() -> bool: return g.drive.ball_on != was), "it runs out if nobody calls a play")
	_near(g.drive.ball_on, was - 5.0, "delay of game: five yards")
	_ok(g.drive.down == down and g.drive.line_to_gain == gain and g.state == FootballMatch.State.PLAY_CALL, "the same down, with further to go")
	_near(g.rules.play_clock, 25.0, "and 25 seconds for the next one", 0.1)
	_ok(g.rules.running and g.rules.clock < 165.0, "the clock ran all the while (%.0f)" % g.rules.clock)
	var d := Drive.new(6.0)
	d.penalize()
	_near(d.ball_on, 3.0, "half the distance near his own goal line")

	# It is not the offense's fault when the defense has not called.
	g.call_play(_named(g, "singleback.inside_zone"))
	was = g.drive.ball_on
	_ok(_run(g, 30.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP), "a defense that does not call has a call made for it")
	_ok(g.def_called == g.last_def and g.drive.ball_on == was, "the one it made last, and no penalty")
	_done(g)


func test_no_huddle() -> void:
	var a := Hand.new()
	var b := Hand.new()
	var g := _game(4, a, b)
	g.post_time = 2.0
	_after_a_play(g, 1, 200.0)
	_ok(not g.can_hurry(), "not in the first quarter")
	a.tempo = "no_huddle"
	_run(g, 1.0, func() -> bool: return g.state != FootballMatch.State.POST_PLAY)
	_ok(g.tempo == "" and g.state == FootballMatch.State.POST_PLAY, "so holding the button does nothing")
	a.tempo = ""
	_after_next_down(g)
	_after_a_play(g, 2, 200.0)
	_ok(not g.can_hurry(), "nor in the second before the warning")
	_after_next_down(g)
	g.drive.down = 1
	_after_a_play(g, 3, 60.0)
	_ok(not g.can_hurry(), "nor late in the third")
	_after_next_down(g)
	g.drive.down = 1
	_after_a_play(g, 2, 100.0)
	_ok(g.can_hurry(), "after the warning it is allowed")
	_after_next_down(g)
	g.drive.down = 1
	_after_a_play(g, 4, 200.0)
	_ok(not g.can_hurry() and not g.can_spike(), "but not early in the fourth")
	g.rules.score[g.poss] = 0
	g.rules.score[1 - g.poss] = 16
	_ok(not g.can_hurry(), "nor 16 points behind")
	g.rules.score[1 - g.poss] = 17
	_ok(g.can_hurry() and g.can_spike(), "17 behind it is allowed at any time")
	g.rules.score = [0, 0]
	_after_next_down(g)
	g.drive.down = 1
	_after_a_play(g, 4, 110.0)
	_ok(g.can_hurry(), "and so it is at the end of the game")

	# A tap is not enough. Held, they go straight to the line.
	a.tempo = "no_huddle"
	for i in 12:
		g.step(DT)
	a.tempo = ""
	g.step(DT)
	_ok(g.state == FootballMatch.State.POST_PLAY, "a tap does nothing")
	var far: Player = g.offense[0]
	for p: Player in g.offense:
		p.position.z -= 6.0
	var was := g.rules.clock
	a.tempo = "no_huddle"
	_ok(_run(g, 0.6, func() -> bool: return g.state == FootballMatch.State.PLAY_CALL) and g.tempo == "no_huddle", "held, the call comes at once")
	a.tempo = ""
	_ok(g.offense.any(func(p: Player) -> bool: return g.pre.going.has(p)), "with the team still running up to the ball")
	var open := g.allowed_plays(g.plays)
	_ok(open.size() > 1 and open.size() < g.plays.size() and open.all(func(p: PlayData) -> bool: return p.formation == "Singleback"), "only the plays from the formation they are in are offered (%d of %d)" % [open.size(), g.plays.size()])
	_ok(g.allowed_calls(g.user_def_plays).all(func(d: DefPlayData) -> bool: return d.formation == g.last_def.formation), "and the same goes for the defense")
	_ok(g.offered_specials().is_empty(), "the kicker is not on the field")
	var gun: PlayData = null
	for p: PlayData in g.plays:
		if p.formation == "Shotgun":
			gun = p
	g.call_play(gun)
	_ok(g.pending_play == null, "a play from another formation cannot be called")
	var at := far.position
	g.call_play(_named(g, "singleback.outside_toss"))
	_ok(_run(g, 5.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP) and g.def_called == g.last_def, "the defense repeats its call if it is not ready")
	_ok(FieldGeo.hdist(at, far.position) > 0.1 and FieldGeo.hdist(at, far.position) < 40.0, "nobody is moved there by magic")
	a.snap = true
	_ok(_run(g, 12.0, func() -> bool: return g.state == FootballMatch.State.LIVE), "it can be snapped when they are set")
	for role: String in g.play.positions:
		var want := FieldGeo.play_to_world(g.play.positions[role], g.ball_x, g.los_z)
		_ok(FieldGeo.hdist((g.off_by_role[role] as Player).position, want) < 0.4, "%s is in his place at the snap" % role)
	_ok(was - g.rules.clock < 14.0, "for less than a huddle takes (%.1f seconds)" % (was - g.rules.clock))
	_done(g)


func test_no_huddle_panel() -> void:
	var a := HumanInput.new()
	var g := _game(4, a, Hand.new())
	g.post_time = 2.0
	var panel := PlayCallScreen.new()
	panel.game = g
	panel.who = a
	root.add_child(panel)
	panel.build()
	panel.rebuild()
	_ok(panel.level() == PlayCallScreen.Level.FORMATIONS and panel._groups.size() > 1, "after a huddle every formation is there")
	_after_a_play(g, 4, 200.0)
	g._muster("no_huddle")
	panel.rebuild()
	_ok(panel.level() == PlayCallScreen.Level.PLAYS and panel.open_group() == "b:singleback" and panel._groups.size() == 1, "without one the panel opens on the plays of the formation")
	root.remove_child(panel)
	panel.free()
	_done(g)


func test_spike() -> void:
	var a := Hand.new()
	var g := _game(4, a, Hand.new())
	g.post_time = 2.0
	_after_a_play(g, 4, 100.0)
	_ok(g.can_spike(), "with the clock running it can be spiked")
	var down := g.drive.down
	var spot := g.drive.ball_on
	a.tempo = "spike"
	a.snap = true
	_ok(_run(g, 0.6, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP) and g.play.id == "special.spike", "holding the button lines them up to do it, with nothing to choose")
	a.tempo = ""
	_ok(_run(g, 12.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY), "and the snap does it")
	var res := g.last_result
	_ok(res.spiked and res.type == "incomplete" and not res.is_dropback(), "it is an incomplete pass that nobody threw")
	_ok(g.drive.down == down + 1 and g.drive.ball_on == spot and not g.rules.running, "it costs a down and stops the clock")
	_ok(g.rules.clock > 88.0, "it does not take long (%.1f left of 100)" % g.rules.clock)
	_ok(not g.can_spike(), "there is no point in another")
	_after_next_down(g)
	g.drive.down = 3
	g.drive.line_to_gain = 99.0
	_after_a_play(g, 4, 60.0)
	_ok(g.drive.down == 4 and not g.can_spike(), "on fourth down it would give the ball away: not allowed")
	_done(g)


func test_kicks_on_any_down() -> void:
	var g := _game(4, Hand.new(), Hand.new())
	_spot(g, 70.0, 1)
	_ok(g.offered_specials().size() > 2 and g.offered_against().size() > 1, "the kicks can be called on any down")
	g.tempo = "no_huddle"
	_ok(g.offered_specials().is_empty() and not g.can_kneel(), "but not without a huddle")
	g.tempo = ""
	_done(g)


func test_kicks_on_the_panel() -> void:
	var a := HumanInput.new()
	var g := _game(4, a, Hand.new())
	_spot(g, 70.0, 1)
	var panel := PlayCallScreen.new()
	panel.game = g
	panel.who = a
	root.add_child(panel)
	panel.build()
	var ids := func() -> Array: return panel._items.map(func(it: Variant) -> String: return PlayCallScreen.card_id(it))
	_ok(panel._kicks.is_empty() and ids.call()[-1] == PlayCallScreen.SPECIAL_KEY and ids.call()[-2] == "special.kneel", "on first down the kicks are one formation at the bottom, under the knee")
	_ok(panel.selected == 0 and panel._items[0] is Dictionary, "and the cursor starts on a formation")
	_ok(panel.go_to("special.punt") and panel.open_group() == PlayCallScreen.SPECIAL_KEY and panel._items.size() == g.offered_specials().size(), "they are in it")
	panel._leave_kicks()
	_ok(panel.open_group() == PlayCallScreen.SPECIAL_KEY, "it stays open until one is called")
	a.choose_play(g, g.specials["punt"])
	panel._leave_kicks()
	_ok(panel.level() == PlayCallScreen.Level.FORMATIONS and panel._card[0] != PlayCallScreen.SPECIAL_KEY, "and then the next down starts elsewhere")
	g.pending_play = null
	_spot(g, 70.0, 4)
	panel.rebuild()
	_ok(panel._kicks.size() == g.offered_specials().size() and ids.call()[0] == "special.field_goal", "on fourth down they come first, the field goal before the rest in range of it")
	_ok(not PlayCallScreen.SPECIAL_KEY in ids.call(), "and not a second time at the bottom")
	_spot(g, 30.0, 4)
	panel.rebuild()
	_ok(ids.call()[0] == "special.punt", "and the punt out of range")
	root.remove_child(panel)
	panel.free()
	_done(g)


func test_kneel() -> void:
	var a := Hand.new()
	var g := _game(4, a, Hand.new())
	g.post_time = 2.0
	_spot(g, 50.0, 1)
	g.rules.quarter = 4
	g.rules.clock = 100.0
	g.rules.warned = true
	g.rules.running = true
	var side := g.poss
	_ok(g.can_kneel(), "he can take a knee on first down")
	a.snap = true
	g.call_play(g.specials["kneel"])
	g.call_defense(g.user_def_plays[0])
	_ok(_run(g, 40.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY), "it is snapped and over")
	var res := g.last_result
	_ok(res.kneeled and res.type == "run" and not res.is_carry() and not res.is_dropback(), "it is not a carry")
	_ok(g.drive.down == 2 and g.drive.ball_on < 50.0 and g.drive.ball_on > 45.0, "it costs a down and a yard or two (%.1f)" % (50.0 - g.drive.ball_on))
	_ok(g.rules.running, "the clock keeps running")
	var men: Dictionary = g.stats.men[side]
	for m: Variant in men.values():
		_ok(m.get("rush", 0) == 0 and m.get("rush_yards", 0) == 0, "nobody has a carry for it")
	_done(g)


func test_chew_clock() -> void:
	for on: bool in [false, true]:
		var a := HumanInput.new()
		var g := _game(4, a, Hand.new())
		_spot(g, 50.0, 1)
		g.rules.clock = 200.0
		g.rules.running = true
		g.rules.since_whistle = 3.0
		g.rules.play_clock = 37.0
		a.set_chew(on)
		g.call_play(_named(g, "singleback.inside_zone"))
		g.call_defense(g.user_def_plays[0])
		_run(g, 0.2, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP)
		if on:
			_ok(absf(g.rules.play_clock - GameState.CHEW_TO) < 0.5, "chewing the clock leaves 10 seconds to snap it (%.1f)" % g.rules.play_clock)
			_ok(absf(g.rules.clock - 173.0) < 0.5, "and takes the rest off the game clock (%.1f)" % g.rules.clock)
		else:
			_ok(g.rules.play_clock > 20.0, "an ordinary huddle does not (%.1f)" % g.rules.play_clock)
		_done(g)


func test_computer_and_the_clock() -> void:
	var gs := GameState.new(300.0, 0)
	var d := Drive.new(50.0)
	gs.quarter = 4
	gs.warned = true
	gs.running = true
	gs.clock = 100.0
	gs.score = [14, 20]
	_ok(PlayCaller.tempo(d, gs) == "no_huddle" and not PlayCaller.wants_timeout(d, gs, 0), "behind with 1:40 left it does not huddle")
	gs.clock = 60.0
	_ok(PlayCaller.wants_timeout(d, gs, 0), "and then uses its timeouts")
	gs.timeouts = [0, 3]
	gs.clock = 20.0
	_ok(PlayCaller.tempo(d, gs) == "spike", "with none left it spikes the ball")
	d.down = 4
	_ok(PlayCaller.tempo(d, gs) == "no_huddle", "but not on fourth down")
	gs.score = [20, 14]
	gs.clock = 100.0
	_ok(PlayCaller.tempo(d, gs) == "" and PlayCaller.huddle_time(gs) > 25.0, "ahead it takes its time")
	_ok(PlayCaller.wants_timeout(d, gs, 1), "and the side that is behind stops it on defense")
	gs.score = [14, 14]
	gs.clock = 5.0
	d = Drive.new(72.0)
	d.down = 1
	_ok(PlayCaller.last_kick(d, gs), "level with seconds left and in range it kicks, whatever the down")
	gs.score = [10, 14]
	_ok(not PlayCaller.last_kick(d, gs), "not when three points are no use")
	gs.quarter = 2
	_ok(PlayCaller.last_kick(d, gs), "before halftime they always are")
	gs.quarter = 3
	_ok(not PlayCaller.last_kick(d, gs) and PlayCaller.tempo(d, gs) == "", "and in the third quarter there is no hurry")


# ---------------------------------------------------------------- the meter

func test_kick_meter() -> void:
	var m := KickMeter.new(85)
	m.tick(1.0)
	_ok(m.stage == KickMeter.Stage.WAIT and m.at == 0.0, "nothing moves before the first press")
	m.press()
	for i in 18:
		m.tick(DT)
	_near(m.at, 0.5, "the power bar takes 0.6 seconds to fill", 0.01)
	m.press()
	_ok(m.stage == KickMeter.Stage.ACCURACY and absf(m.power - 0.5) < 0.01 and m.at == -1.0, "the second press sets the power and starts the marker")
	while m.at < 0.0:
		m.tick(DT)
	m.press()
	_ok(m.done() and m.verdict() == "PERFECT" and m.miss() == 0.0, "the third, in the middle, is a perfect kick")

	for side: float in [-1.0, 1.0]:
		m = KickMeter.new(85)
		m.stage = KickMeter.Stage.ACCURACY
		m.at = 0.7 * side
		m.press()
		_ok(m.verdict() == ("EARLY" if side < 0.0 else "LATE") and signf(m.miss()) == side, "one stopped too %s misses to that side" % ("early" if side < 0.0 else "late"))
	m = KickMeter.new(85)
	m.press()
	for i in 200:
		m.tick(DT)
	_ok(m.done() and m.power <= 0.3 and m.verdict() == "LATE", "left alone it takes itself, badly")

	var best := KickMeter.new(99)
	var worst := KickMeter.new(55)
	_ok(best.perfect > worst.perfect * 1.5 and best.sweep > worst.sweep, "a more accurate kicker has a wider band and a slower marker")
	_ok(KickMeter.new(85, 2.0).perfect < KickMeter.new(85).perfect, "and a harder kick a narrower one")
	m = KickMeter.new(85)
	var wide := m.perfect
	m.stage = KickMeter.Stage.POWER
	m.at = 0.98
	m.press()
	_ok(m.perfect < wide, "swinging too hard makes it narrower still")


func test_uprights() -> void:
	var bar := KickResolver.BAR_HEIGHT
	for c: Array in [[0.0, 5.0, "good"], [2.8, 5.0, "good"], [-2.8, 5.0, "good"], [3.4, 5.0, "wide"], [-3.4, 9.0, "wide"], [0.0, 2.0, "short"], [3.08, 6.0, "post"], [-3.0, 6.0, "post"], [0.5, bar, "bar"]]:
		_ok(KickResolver.at_the_posts(c[0], c[1]) == c[2], "%.2f across and %.2f up is %s" % [c[0], c[1], c[2]])


# ------------------------------------------------------------------- kicks

## Lines both teams up for a kick from `on`, ready for the snap.
func _kick(g: FootballMatch, off: String, def: String, on: float, down: int = 4) -> KickPlay:
	if g.specials[off].kind == "kickoff":
		g.drive = Drive.new_kickoff(on)
	else:
		_spot(g, on, down)
	g._huddle()
	g._set_state(FootballMatch.State.PLAY_CALL)
	g.call_play(g.specials[off])
	g.call_defense(g.def_specials[def])
	_run(g, 5.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP)
	return g.kicking


## Kicks it with the meter stopped where the test wants it, and stops as soon
## as the ball is in the air.
func _hit(g: FootballMatch, power: float, err: float = 0.0, aim: float = 0.0) -> bool:
	var k := g.kicking
	if g.state == FootballMatch.State.PRE_SNAP:
		g.snap()
	k.aim = aim
	k.meter.power = power
	k.meter.err = err
	k.meter.stage = KickMeter.Stage.DONE
	if k.placed():
		k._coming = true
		k.kicker.brain = KickBrains.RunUp.new()
	return _run(g, 5.0, func() -> bool: return k.stage != KickPlay.Stage.HELD)


func _whistle(g: FootballMatch) -> PlayResult:
	_run(g, 40.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	return g.last_result


## Everybody but these goes and stands where he is in nobody's way.
func _clear(g: FootballMatch, but: Array[Player]) -> void:
	var i := 0
	for p: Player in g.players:
		if p not in but:
			p.release_block()
			p.position = Vector3(-24.0 + (i % 11) * 1.5, 0.0, 44.0 + (i / 11) * 2.0)
			p.vel = Vector3.ZERO
			i += 1


func test_a_person_kicks_a_field_goal() -> void:
	var a := Hand.new()
	var g := _game(3, a, Hand.new())
	var k := _kick(g, "field_goal", "fg_safe", 75.0)
	_ok(g.offered_specials().has(g.specials["drop_kick"]) and k.at_goal() and k.shows_meter(), "a field goal is lined up, with its meter")
	_ok(k.kicker.data == g.off_team.roster[FC.KICKER] and g.qb.data == g.off_team.roster["QB"], "the kicker kicks and the quarterback holds")
	a.snap = true
	_run(g, 3.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	a.snap = false
	_ok(k.meter.stage == KickMeter.Stage.POWER, "the press that snaps it starts the meter")
	var need := k.power_needed()
	_run(g, 2.0, func() -> bool: return k.meter.at >= need + 0.04 or k.meter.stage != KickMeter.Stage.POWER)
	a.kick = true
	g.step(DT)
	_run(g, 2.0, func() -> bool: return k.meter.at >= -0.02)
	a.kick = true
	g.step(DT)
	_ok(k.meter.verdict() == "PERFECT", "stopped in the green")
	var res := _whistle(g)
	_ok(res.good and res.points == 3 and g.rules.score == [3, 0], "and it is good for three")
	_near(res.kick_dist, 42.0, "from 42 yards", 0.6)
	_done(g)


func test_misses() -> void:
	for c: Array in [[1.0, 0.0, 0.25, "wide"], [1.0, 0.5, 0.0, "wide"], [0.0, 0.0, 0.0, "short"]]:
		var g := _game(3, Hand.new(), Hand.new())
		var k := _kick(g, "field_goal", "fg_safe", 65.0)
		_hit(g, c[0], c[1], c[2])
		var res := _whistle(g)
		if res.blocked:
			_ok(false, "the kick in this test should not be blocked")
		_ok(not res.good and res.outcome == "missed_fg" and k.verdict == c[3], "power %.1f, off %.1f, aimed %.2f: %s (%s)" % [c[0], c[1], c[2], c[3], k.verdict])
		_ok(g.rules.next_step()["ball_on"] == 42.0, "and the other team has it where it was kicked")
		_done(g)


func test_off_the_upright() -> void:
	for c: Array in [[3.0, true], [3.2, false]]:
		var g := _game(3, Hand.new(), Hand.new())
		var k := _kick(g, "field_goal", "fg_safe", 75.0)
		_hit(g, 0.8)
		g.ball.kick(Vector3(c[0], 6.0, KickPlay.POSTS_Z + 0.4), Vector3(0.0, 0.0, -20.0))
		k._was = g.ball.position
		var res := _whistle(g)
		_ok(k.doink and res.good == c[1], "off the %s of the post is %s" % ["inside" if c[1] else "outside", "good" if c[1] else "no good"])
		_done(g)


func test_fakes_look_like_kicks() -> void:
	for c: Array in [["punt", "fake_punt_run", "punt_safe", 45.0], ["punt", "fake_punt_pass", "punt_safe", 45.0], ["field_goal", "fake_fg_run", "fg_safe", 72.0], ["field_goal", "fake_fg_pass", "fg_safe", 72.0]]:
		var g := _game(3, Hand.new(), Hand.new())
		var real := _kick(g, c[0], c[2], c[3])
		var spots := {}
		for role: String in g.off_by_role:
			spots[role] = (g.off_by_role[role] as Player).position
		var looks := [real.at_goal(), real.is_punt(), real.yaw(), real.power_needed(), real.meter.perfect, real.shows_meter(), g.user, g.chaser]
		var fake := _kick(g, c[1], c[2], c[3])
		_ok(fake.fake and looks == [fake.at_goal(), fake.is_punt(), fake.yaw(), fake.power_needed(), fake.meter.perfect, fake.shows_meter(), g.user, g.chaser], "%s: the meter says what it says for the kick" % c[1])
		var same := true
		for role: String in spots:
			same = same and FieldGeo.hdist(spots[role], (g.off_by_role[role] as Player).position) < 0.01
		_ok(same, "%s: and everybody stands where he would" % c[1])
		g.input.snap = true
		_run(g, 3.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		_run(g, 1.6, func() -> bool: return g.state != FootballMatch.State.LIVE)
		_ok(g.state != FootballMatch.State.LIVE or g.phase != FootballMatch.Phase.KICK, "%s: but nothing is kicked" % c[1])
		_done(g)


func test_fake_at_the_line() -> void:
	var a := Hand.new()
	var g := _game(3, a, Hand.new())
	for c: Array in [["punt", 40.0, "punt_return"], ["field_goal", 72.0, "fg_safe"]]:
		_kick(g, c[0], c[2], c[1])
		var where: Array = g.players.map(func(p: Player) -> Vector3: return p.position)
		for to: String in ["run", "pass"]:
			a.fake = to
			g.step(DT)
			_ok(g.play.id.ends_with("_" + to) and not g.play.is_kick() and g.kicking.fake, "%s: one button makes it a fake %s" % [c[0], to])
		a.fake = "pass"
		g.step(DT)
		_ok(g.play.id == g.specials[c[0]].id and not g.kicking.fake, "and the same one again puts it back")
		var still := true
		for i in g.players.size():
			still = still and FieldGeo.hdist(where[i], g.players[i].position) < 0.3
		_ok(still, "nobody moves for it")
	_done(g)


func test_blocked_kicks() -> void:
	# The chance of it goes by who is up against whom, and nothing else.
	var g0 := _game(20, Hand.new(), Hand.new())
	var kick := _kick(g0, "field_goal", "fg_safe", 72.0)
	kick.from = kick.spot()
	var line := ["LT", "LG", "RG", "RT", "C"]
	for p: Player in g0.players:
		p.act = Player.Act.FREE
	var rush: Array[Player] = []
	for role: String in g0.def_play.assign:
		if g0.def_play.assign[role].get("type", "") == "rush":
			rush.append(g0.def_by_role[role])
	for i in rush.size():
		var o: Player = g0.off_by_role[line[i]]
		rush[i].position = Vector3(o.position.x, 0.0, g0.los_z)
		rush[i].engaged_with = o
		o.engaged_with = rush[i]
		for key: String in ["pass_rush", "strength", "footwork", "power_move", "finesse_move", "agility", "speed", "accel", "block_shed"]:
			rush[i].data.set(key, 70)
		o.data.pass_block = 85
	var even := kick.block_chance(kick.mismatches())
	_ok(rush.size() == 5 and kick.mismatches().size() == 5 and even > 0.0 and even < 0.02, "with every blocker the better man it is a fluke (%.3f)" % even)
	(rush[0].engaged_with as Player).data.pass_block = 45
	(rush[0].engaged_with as Player).data.strength = 45
	var beaten := kick.block_chance(kick.mismatches())
	_ok(beaten > even * 1.5, "one blocker who is badly outmatched makes it likelier (%.3f)" % beaten)
	rush[1].engaged_with.engaged_with = null
	rush[1].engaged_with = null
	for o: Player in g0.offense:
		o.block_target = null
	var loose := kick.block_chance(kick.mismatches())
	_ok(loose > beaten * 1.3 and loose <= KickPlay.BLOCK_MOST, "and so does a man nobody has (%.3f)" % loose)
	# The dice, a few thousand times.
	var men := kick.mismatches()
	var hits := {}
	for i in 4000:
		var d := kick._who_blocks()
		if d != null:
			hits[d] = int(hits.get(d, 0)) + 1
	var all := 0
	for d: Player in hits:
		all += int(hits[d])
	_near(all / 4000.0, kick.block_chance(men), "it happens as often as that", 0.02)
	_ok(int(hits.get(rush[0], 0)) + int(hits.get(rush[1], 0)) > all * 0.7, "and it is mostly the two who had the better of it")
	_done(g0)

	# When it is, it goes into his hands and is anybody's.
	var g1 := _game(4, Hand.new(), Hand.new())
	var k1 := _kick(g1, "punt", "punt_block", 40.0)
	var end: Player = g1.def_by_role["DE1"]
	_hit(g1, 0.8)
	k1.stage = KickPlay.Stage.AWAY
	k1.away_t = 0.0
	k1._hand = end
	k1._into_his_hands(end)
	_run(g1, 1.0, func() -> bool: return k1.stage != KickPlay.Stage.AWAY)
	_ok(k1.blocked_by == end and k1.stage == KickPlay.Stage.LOOSE and FieldGeo.hdist(g1.ball.position, end.position) < 1.5, "off the foot, into his hands, and loose")
	_done(g1)

	# What becomes of it, by who gets it and where.
	for c: Array in [[true, 6.0, "dead_behind", false], [true, -8.0, "downed", true], [false, 6.0, "down", true]]:
		var g := _game(5, Hand.new(), Hand.new())
		var k := _kick(g, "punt", "punt_return", 40.0)
		_hit(g, 0.8)
		var by: Player = g.off_by_role["C"] if c[0] else g.def_by_role["DE1"]
		var foe: Player = g.def_by_role["DE1"] if c[0] else g.off_by_role["C"]
		_clear(g, [by, foe])
		k.blocked_by = g.def_by_role["DE1"]
		k.stage = KickPlay.Stage.LOOSE
		by.position = Vector3(0.0, 0.0, g.los_z + c[1])
		foe.position = by.position + Vector3(1.5, 0.0, 0.0)
		k._recover(by)
		_ok(k.ending == c[2] and g.last_result.blocked == true, "blocked, and the %s has it %d yards %s the line: %s" % ["offense" if c[0] else "defense", absi(int(c[1])), "behind" if c[1] > 0.0 else "past", k.ending])
		_ok((g.last_result.outcome == "blocked_kick") == c[3] and (c[3] or g.last_result.outcome == "turnover_downs"), "which gives it to the other team (%s)" % g.last_result.outcome)
		_done(g)

	# Picked up with nobody near, it is run in.
	var g := _game(5, Hand.new(), Hand.new())
	var k := _kick(g, "punt", "punt_return", 40.0)
	_hit(g, 0.8)
	var d: Player = g.def_by_role["DE1"]
	_clear(g, [d])
	k.blocked_by = d
	k.stage = KickPlay.Stage.LOOSE
	d.position = Vector3(20.0, 0.0, g.los_z + 5.0)
	k._recover(d)
	_ok(g.returning and g.carrier == d and k.stage == KickPlay.Stage.RUN, "with nobody near him he picks it up and runs")
	d.position.z = FC.GOAL_Z + 0.5
	var res := _whistle(g)
	_ok(res.outcome == "return_td" and res.points == 6 and g.rules.score == [0, 6], "all the way")
	_done(g)


func test_wind() -> void:
	# What it does to a ball in the air, and that everybody knows where it will come down.
	var b := Ball.new()
	b.setup(false)
	root.add_child(b)
	for w: Wind in [Wind.new(), Wind.make(15.0, PI * 0.5), Wind.make(15.0, 0.0), Wind.make(15.0, PI)]:
		b.kick(Vector3(0.0, 0.5, 20.0), Vector3(0.0, 20.0, -14.0), w.push())
		var land := b.land_point
		for i in 600:
			b.step(DT)
			if b.landed > 0:
				break
		_ok(FieldGeo.hdist(land, b.position) < 0.7, "%s: it comes down where it was going to (%.2f off)" % [w.says(), FieldGeo.hdist(land, b.position)])
		_ok(b.wind == Vector3.ZERO, "and the wind leaves it alone on the ground")
		match w.says():
			"15 mph to the right":
				_ok(land.x > 3.0, "blown to the right (%.1f)" % land.x)
			"15 mph behind you":
				_ok(land.z < 20.0 - 14.0 * 3.7 - 3.0, "carried further (%.1f)" % land.z)
			"15 mph in your face":
				_ok(land.z > 20.0 - 14.0 * 3.8 + 3.0, "held up (%.1f)" % land.z)
	root.remove_child(b)
	b.free()

	# A try at goal: what it needs, and where to aim it.
	var g := _game(3, Hand.new(), Hand.new())
	var k := _kick(g, "field_goal", "fg_safe", 72.0)
	g.wind = Wind.new()
	var calm := k.power_needed()
	g.wind = Wind.make(18.0, 0.0)
	var behind := k.power_needed()
	g.wind = Wind.make(18.0, PI)
	var against := k.power_needed()
	_ok(behind < calm - 0.02 and against > calm + 0.02, "the line on the meter moves with it: %.2f behind, %.2f calm, %.2f against" % [behind, calm, against])
	var from := k.spot()
	var who := k.kicker.data
	for toward: float in [PI * 0.5, -PI * 0.5, 2.2]:
		g.wind = Wind.make(18.0, toward)
		var push := g.wind.push()
		var power := k.power_needed() + 0.1
		var plain := KickResolver.crosses(from, KickResolver.place_kick(who, from, k.yaw(), power, 0.0), push)
		var off := KickResolver.allow_for(who, from, power, false, push)
		var allowed := KickResolver.crosses(from, KickResolver.place_kick(who, from, k.yaw() + off, power, 0.0), push)
		_ok(absf(plain.x) > 1.5 and absf(allowed.x) < 0.1 and allowed.y > KickResolver.BAR_HEIGHT, "aimed at the middle it is blown %.1f yards; allowing for it, %.2f" % [plain.x, allowed.x])
	_done(g)

	# The same seed has the same day, whatever else is going on.
	var one := _game(8)
	var two := _game(8, Hand.new())
	_ok(one.wind.mph == two.wind.mph and one.wind.toward == two.wind.toward and one.wind.mph <= Wind.MOST, "a game has its own wind (%s)" % one.wind.says())
	_done(one)
	_done(two)


func test_kickoff_opens_the_game() -> void:
	var g := _game(9, null, null, 300.0, true)
	_ok(g.drive.is_kickoff and g.poss == 1 and g.only_kicks() and g.drive.ball_on == 35.0, "the team that does not receive kicks off from its 35")
	_ok(g.offered_specials().size() == 3 and g.offered_against().size() == 2, "with three ways to do it, and two to be ready for it")
	_run(g, 40.0, func() -> bool: return g.play_log.size() == 1 and g.state == FootballMatch.State.PLAY_CALL)
	_ok(g.play_log[0].type == "kickoff" and g.players.size() == 22, "it is kicked")
	_ok(not g.drive.is_kickoff and (g.poss == 0 or g.play_log[0].outcome == "recovered"), "and the other team has the ball")
	_done(g)


func test_where_kickoffs_end() -> void:
	# Out of the back, and out of the side.
	for c: Array in [[1.0, 0.0, 95, "touchback", 25.0], [1.0, 0.45, 85, "oob", 40.0]]:
		var g := _game(4, Hand.new(), Hand.new(), 300.0, true)
		g.off_team.roster[FC.KICKER].kick_power = c[2]
		_kick(g, "kick_deep", "kick_return", 35.0)
		_hit(g, c[0], 0.0, c[1])
		if c[3] == "touchback":
			_clear(g, [])
		var res := _whistle(g)
		_ok(res.ending == c[3], "aimed %.2f: %s (%s)" % [c[1], c[3], res.ending])
		var step := g.rules.next_step()
		_ok(step["kind"] == "drive" and step["ball_on"] == c[4] and step["team"] == 1 - g.poss or step["ball_on"] == c[4], "and they start at the %d" % int(c[4]))
		_done(g)


func test_safety_is_followed_by_a_kick() -> void:
	var gs := GameState.new(300.0, 0)
	var d := Drive.new(3.0)
	var res := _result("run", -1.0)
	_ok(_play_out(gs, d, res) == "" and gs.score == [0, 2], "two points")
	var step := gs.next_step()
	_ok(step["kind"] == "kickoff" and step["team"] == 0 and step["ball_on"] == 20.0, "and the team that gave them up kicks from its 20")


func test_onside_kicks() -> void:
	for c: Array in [[5.0, false, false], [11.0, false, true], [5.0, true, true]]:
		var g := _game(4, Hand.new(), Hand.new(), 300.0, true)
		var k := _kick(g, "onside", "hands", 35.0)
		_hit(g, 0.6)
		k.touched = c[1]
		g.ball.position = Vector3(0.0, 0.3, k.from.z - c[0])
		_ok(k._may_recover() == c[2], "%d yards, %s: the kicking side %s have it" % [int(c[0]), "touched" if c[1] else "untouched", "may" if c[2] else "may not"])
		if c[2]:
			var p: Player = g.off_by_role["X"]
			_clear(g, [p])
			p.position = Vector3(0.0, 0.0, g.ball.position.z)
			k._recover(p)
			_ok(g.last_result.outcome == "recovered", "and keeps it")
			var step := g.rules.next_step()
			_ok(step["kind"] == "drive" and step["team"] == 1 and g.poss == 1 and absf(step["ball_on"] - (35.0 + c[0])) < 0.6, "first and ten where he fell on it")
		_done(g)


func test_muffed_punt() -> void:
	var g := _game(4, Hand.new(), Hand.new())
	var k := _kick(g, "punt", "punt_return", 40.0)
	_hit(g, 0.8)
	var p: Player = g.off_by_role["X"]
	p.release_block()
	_clear(g, [p])
	k.touched = true
	k.muffed = true
	k.stage = KickPlay.Stage.LOOSE
	p.position = Vector3(2.0, 0.0, -30.0)
	k._recover(p)
	_ok(g.last_result.outcome == "recovered" and g.last_result.muffed, "a dropped punt belongs to whoever falls on it")
	_near(g.rules.next_step()["ball_on"], 80.0, "where he does", 0.1)
	_done(g)


func test_punt_touchback_and_downed() -> void:
	var g := _game(4, Hand.new(), Hand.new())
	var k := _kick(g, "punt", "punt_return", 60.0)
	_hit(g, 1.0)
	_clear(g, [])
	var res := _whistle(g)
	_ok(res.ending == "touchback" and g.rules.next_step()["ball_on"] == 20.0, "over the goal line it comes out to the 20 (%s)" % res.ending)
	_done(g)
	g = _game(4, Hand.new(), Hand.new())
	k = _kick(g, "punt", "punt_return", 60.0)
	_hit(g, 0.5)
	var o: Player = g.off_by_role["X"]
	o.release_block()
	_clear(g, [o])
	g.ball.kick(Vector3(0.0, 0.3, -46.0), Vector3.ZERO)
	g.ball.landed = 1
	k._bounces = 1
	o.position = Vector3(0.5, 0.0, -46.0)
	res = _whistle(g)
	_ok(res.ending == "downed", "one of his own men downs it (%s)" % res.ending)
	_near(g.rules.next_step()["ball_on"], 4.0, "and they start there", 1.0)
	_done(g)


func test_fair_catch() -> void:
	var b := Hand.new()
	var g := _game(4, null, b)
	var k := _kick(g, "punt", "punt_return", 30.0)
	_hit(g, 0.7)
	b.wave = true
	g.step(DT)
	b.wave = false
	_ok(k.fair and k.returner == g.chaser, "the man under it waves")
	var res := _whistle(g)
	_ok(k.muffed or (res.fair and not res.returned and res.ending == "fair"), "and it is dead where he catches it (%s)" % res.ending)
	_run(g, 5.0, func() -> bool: return g.state == FootballMatch.State.PLAY_CALL)
	_ok(g.drive.after_fair and g.poss == 1, "his team has it")
	_ok(g.offered_specials().slice(0, 2) == [g.specials["free_place"], g.specials["free_drop"]], "and may kick for three from there, on first down")
	_spot(g, 70.0, 1)
	g.call_play(g.specials["free_place"])
	g.call_defense(g.def_specials["fg_safe"])
	_run(g, 5.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP)
	var near := INF
	for d: Player in g.defense:
		near = minf(near, g.los_z - d.position.z)
	_ok(near >= 9.5, "with everybody ten yards off (%.1f)" % near)
	_near(g.kicking.spot().z, g.los_z, "from the spot itself", 0.1)
	_hit(g, 0.9)
	res = _whistle(g)
	_ok(res.good and res.free_kick and res.points == 3, "it is good for three")
	_near(res.kick_dist, 40.0, "from forty yards", 0.6)
	_done(g)

	# He may not be hit, and he may not run.
	g = _game(4, null, Hand.new())
	k = _kick(g, "kick_deep", "kick_return", 35.0)
	_hit(g, 0.3)
	_ok(not k.fair, "nobody has waved")
	k.signal_fair()
	_ok(k.fair, "a kickoff may be fair caught as well")
	_done(g)


func test_fair_catch_with_no_time_left() -> void:
	for c: Array in [[2, 55.0, true], [4, 55.0, true], [2, 25.0, false], [1, 55.0, false]]:
		var gs := GameState.new(300.0, 0)
		gs.quarter = c[0]
		gs.clock = 3.0
		var d := Drive.new(20.0)
		d.down = 4
		var res := _result("punt", 100.0 - c[1], "kick")
		res.fair = true
		res.ending = "fair"
		_play_out(gs, d, res, 5.0)
		var step := gs.next_step()
		_ok(step.get("free_only", false) == c[2], "quarter %d, caught at the %d with no time left: %s" % [c[0], int(c[1]), "one kick" if c[2] else "that is all"])
		if c[2]:
			var kick := Drive.new(c[1])
			kick.free_only = true
			_play_out(gs, kick, _result("field_goal", c[1], "kick"))
			_ok(gs.next_step()["kind"] in ["break", "over"], "and then the period is over")


func test_returns() -> void:
	# A person's stick turns round with the camera, and he can take a knee.
	var b := Hand.new()
	var g := _game(4, b, null, 300.0, true)
	var k := _kick(g, "kick_deep", "kick_return", 35.0)
	_ok(g.turned(), "one person waiting for a kick sees it from behind his returner")
	b.mv = Vector2(1.0, 0.5)
	_ok(g._stick(b) == Vector2(-1.0, -0.5), "and his stick is turned round with it")
	b.mv = Vector2.ZERO
	_hit(g, 0.9)
	_ok(g.chaser == k.returner, "he has the man under it")
	k.returner.position = Vector3(0.0, 0.0, -FC.GOAL_Z - 5.0)
	k.fielded = 105.0
	g.ball.give(k.returner)
	k.stage = KickPlay.Stage.RUN
	k._came_out = false
	g.start_return(k.returner)
	_ok(g.user == k.returner and g.carrier == g.user, "and runs it back himself")
	b.knee = true
	g.step(DT)
	_ok(g.state != FootballMatch.State.LIVE and g.last_result.ending == "touchback", "down on a knee in the end zone: a touchback")
	_done(g)

	# Two people share one screen, so it stays as it is.
	g = _game(4, Hand.new(), Hand.new())
	_kick(g, "punt", "punt_return", 35.0)
	_ok(not g.turned(), "with two people it does not turn")
	_done(g)

	# Brought out and then carried back in, it is a safety.
	b = Hand.new()
	g = _game(4, b, null, 300.0, true)
	k = _kick(g, "kick_deep", "kick_return", 35.0)
	_hit(g, 0.9)
	k.fielded = 97.0
	k.returner.position = Vector3(0.0, 0.0, -FC.GOAL_Z + 2.0)
	g.ball.give(k.returner)
	k.stage = KickPlay.Stage.RUN
	g.start_return(k.returner)
	g.step(DT)
	k.returner.position.z = -FC.GOAL_Z - 3.0
	b.knee = true
	g.step(DT)
	_ok(g.state == FootballMatch.State.LIVE, "having come out he cannot take a knee")
	g._end_play("tackle", k.returner.position)
	_ok(g.last_result.outcome == "return_safety" and g.last_result.points == 2, "and going down in there is a safety")
	_done(g)


func test_rugby_punt() -> void:
	var a := Hand.new()
	var g := _game(4, a, Hand.new())
	var k := _kick(g, "rugby", "punt_return", 40.0)
	a.snap = true
	_run(g, 3.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.ball.state == Ball.S.HELD)
	a.snap = false
	_ok(g.user == g.qb and g.qb.data == g.off_team.roster[FC.KICKER], "the punter has it and can run")
	var x := g.qb.position.x
	a.mv = Vector2(1.0, 0.0)
	_run(g, 0.8, func() -> bool: return false)
	_ok(g.qb.position.x > x + 2.0 and k.stage == KickPlay.Stage.HELD, "along the line, with the ball still his to kick")
	k.meter.power = 0.7
	k.meter.stage = KickMeter.Stage.DONE
	_run(g, 1.0, func() -> bool: return k.stage != KickPlay.Stage.HELD)
	_ok(k.stage == KickPlay.Stage.AWAY and k.from.x > x + 2.0, "kicked on the run, from where he had got to")
	_done(g)

	a = Hand.new()
	g = _game(4, a, Hand.new())
	k = _kick(g, "rugby", "punt_return", 40.0)
	g.snap()
	_run(g, 3.0, func() -> bool: return g.ball.state == Ball.S.HELD)
	_clear(g, [g.qb])
	a.mv = Vector2(0.0, 1.0)
	_ok(_run(g, 6.0, func() -> bool: return g.phase == FootballMatch.Phase.CARRIER) and g.carrier == g.qb, "or he keeps it and runs over the line")
	a.kick = true
	g.step(DT)
	_ok(k.stage == KickPlay.Stage.DONE, "after which he cannot kick it")
	g.qb.position = Vector3(0.0, 0.0, g.los_z - 14.0)
	g._end_play("tackle", g.qb.position)
	_ok(g.last_result.type == "run" and g.last_result.outcome == "first_down", "and it is a run like any other")
	_done(g)


func test_drop_kick() -> void:
	var g := _game(4, Hand.new(), Hand.new())
	var k := _kick(g, "drop_kick", "fg_safe", 78.0)
	_ok(k.how == "drop" and k.kicker == g.qb and k.at_goal(), "the kicker takes the snap himself")
	_hit(g, clampf(k.power_needed() + 0.15, 0.0, 1.0))
	var res := _whistle(g)
	_ok(res.good and res.type == "field_goal" and res.points == 3, "a drop kick is worth three (%s)" % k.verdict)
	_done(g)


func test_who_is_on_the_field() -> void:
	var g := _game(4, Hand.new(), Hand.new(), 300.0, true)
	for c: Array in [["kick_deep", "kick_return", 35.0], ["onside", "hands", 35.0], ["punt", "punt_return", 40.0], ["field_goal", "fg_block", 70.0]]:
		_kick(g, c[0], c[1], c[2])
		for side: Array[Player] in [g.offense, g.defense]:
			var who := {}
			for p: Player in side:
				who[p.data] = true
			_ok(who.size() == 11, "%s against %s: nobody is on the field twice" % [c[0], c[1]])
	var best := SpecialTeams.returner(g.def_team)
	_kick(g, "punt", "punt_return", 40.0)
	_ok(g.kicking.returner.data == g.def_team.roster[best], "the best returner is back for it")
	_spot(g, 40.0, 1)
	g._huddle()
	g._set_state(FootballMatch.State.PLAY_CALL)
	g.call_play(_named(g, "singleback.inside_zone"))
	g.call_defense(DefensePlaybook.cover_3())
	var home := true
	for role: String in g.off_by_role:
		home = home and (g.off_by_role[role] as Player).data == g.off_team.roster[role]
	for role: String in g.def_by_role:
		home = home and (g.def_by_role[role] as Player).data == g.def_team.roster[role]
	_ok(home, "and afterwards everybody is back in his own place")
	_done(g)


func test_kicks_belong_to_the_person() -> void:
	# In a franchise he may play only one side of the ball.
	var me := Hand.new()
	var g := _game(4)
	g.def_controllers[0] = me
	_spot(g, 40.0, 4)
	g._huddle()
	g._set_state(FootballMatch.State.PLAY_CALL)
	g._take_sides(true)
	_ok(g.input == me and not g.is_human(g.def_input), "a defender's team has its kicks run by him")
	g._take_sides(false)
	_ok(g.input != me, "and nothing else on offense")
	_done(g)


func _drill(id: String, variant: int, level: int) -> DrillMatch:
	var g := DrillMatch.new()
	g.visual = false
	g.manual_step = true
	g.rng.seed = 5
	g.teams = DrillMatch.squads()
	g.drill = DrillCatalog.make(id, variant, level)
	g.you = Hand.new()
	root.add_child(g)
	g.setup()
	return g


func test_coffin_corner_scoring() -> void:
	for level in 3:
		var need: int = [10, 7, 5][level]
		var g := _drill("coffin_corner", 0, level)
		var d := g.drill as CoffinCornerDrill
		_ok(g.drive.ball_on >= 36.0 and g.drive.ball_on <= 56.0 and absf(g.ball_x) > 1.0, "it is punted from around midfield, on a hash (%.0f)" % g.drive.ball_on)
		var at := func(line: float) -> Vector3: return Vector3(0.0, 0.0, FieldGeo.z_from_yards(100.0 - line))
		var pinned := d._judge(g, "oob", at.call(need - 1.0))
		_ok(pinned.points >= 60.0, "out of bounds inside the %d wins it" % need)
		_ok(d._judge(g, "downed", at.call(1.0)).points > pinned.points, "and nearer is worth more")
		var near := d._judge(g, "downed", at.call(need + 5.0))
		_ok(near.points > 0.0 and near.points < pinned.points, "between that and the 20 is worth something")
		_ok(d._judge(g, "downed", at.call(30.0)).points == 0.0, "the 30 nothing")
		_ok(d._judge(g, "touchback", at.call(-2.0)).points == 0.0, "and nor is a touchback")
		_done(g)


func test_wacky_kicks() -> void:
	for variant in 2:
		for level in 3:
			var g := _drill("wacky_kicks", variant, level)
			var d := g.drill as WackyKicksDrill
			var kinds := {}
			var made := 0
			var steady := true
			var sharp := 0.0
			var windy := true
			var far := []
			for i in 40:
				var last := d.what
				g._line_up()
				kinds[d.what] = true
				far.append(d.yards)
				steady = steady and d.what != last
				var gale: Array = WackyKicksDrill.GALE[level]
				windy = windy and g.wind.mph >= float(gale[0]) - 0.01 and g.wind.mph <= float(gale[1]) + 0.01
				var k := g.kicking
				var drop := variant == 1
				var push := g.wind.push()
				var power := minf(k.power_needed() + KickCaller.LEG_ROOM, 1.0)
				var off := KickResolver.allow_for(k.kicker.data, k.spot(), power, drop, push)
				var at := KickResolver.crosses(k.spot(), KickResolver.place_kick(k.kicker.data, k.spot(), k.yaw() + off, power, 0.0, drop), push)
				made += int(KickResolver.at_the_posts(at.x, at.y) == "good" and absf(off) < float(KickPlay.AIM_MOST[k.how]))
				sharp = maxf(sharp, absf(float(d.view(g)["turn"])))
				_ok(absf(g.ball_x) < FC.HALF_WIDTH - 2.0, "it is on the field")
			_ok(made == 40, "%s, level %d: every one can be made by somebody who aims for the wind (%d of 40)" % [d.key(), level, made])
			if level == 2:
				far.sort()
				_ok(far[0] < 62 - variant * 10 and far[-1] > 78 - variant * 13 and far[-1] - far[0] >= 20, "from anywhere a long way out (%d to %d yards)" % [far[0], far[-1]])
				var lots := {}
				for y: int in far:
					lots[y] = true
				_ok(lots.size() >= 15, "a different distance nearly every time (%d of them)" % lots.size())
			else:
				_ok(kinds.size() == WackyKicksDrill.SPOTS.size() and steady, "from every kind of place, and never the same kind twice running")
			_ok(windy, "in a wind as strong as the level says")
			_ok(sharp > (0.6 if level < 2 else 0.25), "some of them at a sharp angle, with the camera turned to the posts (%.2f)" % sharp)
			_ok(g.defense.is_empty(), "and nobody rushes it")
			_done(g)


func test_field_goal_drill_scoring() -> void:
	for variant in 2:
		var seen := {}
		var g := _drill("field_goals", variant, 1)
		var d := g.drill as FieldGoalDrill
		for i in 20:
			g._line_up()
			seen[d.yards] = true
			_near(KickResolver.kick_length(g.drive.ball_on), d.yards, "the kick is as long as it says")
			_ok(g.defense.is_empty() and g.offense.size() == (3 if variant == 0 else 2) and g.off_by_role.has("C") and g.kicking.block_chance(g.kicking.mismatches()) == 0.0, "there is only the snapper, whoever holds it and the kicker, and nobody to block it")
		_ok(seen.size() >= 5, "from all sorts of places (%d in 20)" % seen.size())
		_ok(g.kicking.how == ["place", "drop"][variant] and g.kicking.at_goal(), "%s" % d.variants[variant]["name"])
		g.kicking.crossed = Vector2(0.1, 6.0)
		var middle := d._judge(g, "good", Vector3.ZERO).points
		g.kicking.crossed = Vector2(2.8, 6.0)
		var edge := d._judge(g, "good", Vector3.ZERO).points
		_ok(middle > 95.0 and edge >= 60.0 and edge < 70.0, "down the middle is worth more than just inside (%.0f and %.0f)" % [middle, edge])
		g.kicking.verdict = "wide"
		_ok(d._judge(g, "no_good", Vector3.ZERO).points == 0.0, "and a miss nothing")
		_done(g)


# ------------------------------------------------- the stats and the pause menu

func test_box_score() -> void:
	var s := GameStats.new()
	var qb := PlayerData.new()
	var wr := PlayerData.new()
	var lb := PlayerData.new()
	var k := PlayerData.new()
	for i in 3:
		var r := _result("complete", 0.0)
		r.gain = 5.4
		r.down = 3
		r.outcome = "first_down" if i == 0 else "touchdown" if i == 1 else "next_down"
		s.record(r, 0, qb, wr, lb, null)
	var his := s.line(0, qb)
	_near(his["pass_yards"], 15.0, "each play counts in whole yards")
	_near(s.line(0, wr)["rec_yards"], 15.0, "the catches add up to the passes")
	_near(s.total_yards(0), 15.0, "and to the team's yards")
	_ok(his["comp"] == 3 and his["att"] == 3 and his["pass_td"] == 1, "three of three with a touchdown")
	_ok(s.team[0]["first_downs"] == 2 and s.team[0]["thirds"] == 3 and s.team[0]["thirds_made"] == 2, "a touchdown is a first down too")
	_ok(s.line(1, lb)["tackles"] == 3, "the tackles go to the other team")
	var sack := _result("sack", 0.0)
	sack.gain = -7.0
	s.record(sack, 0, qb, qb, lb, null)
	_near(s.total_yards(0), 8.0, "a sack comes off the passing")
	_near(s.line(0, qb)["pass_yards"], 15.0, "but not off the passer")
	var pick := _result("interception", 0.0)
	pick.return_yards = 12.0
	s.record(pick, 0, qb, lb, null, null)
	_ok(s.team[0]["turnovers"] == 1 and s.line(1, lb)["int"] == 1 and his["pass_int"] == 1, "an interception counts for both")
	var fg := _result("field_goal", 0.0)
	fg.good = true
	fg.kick_dist = 43.0
	s.record(fg, 1, null, null, null, k)
	_ok(s.line(1, k)["fg"] == 1 and s.line(1, k)["fg_long"] == 43.0, "a field goal and how long it was")
	s.record(_result("incomplete", 0.0), 0, null, null, null, null)
	_ok(s.leaders(0, "rec", "rec_yards") == ([wr] as Array[PlayerData]), "only men with a catch lead in catches")


func test_time_of_possession() -> void:
	var g := GameState.new(300.0, 0)
	var d := Drive.new()
	for i in 120:
		g.tick(DT, d, 1)
	_near(g.held[1], 2.0, "two seconds with the ball")
	_near(g.held[0], 0.0, "and none for the other team")
	g.clock = 0.01
	g.tick(DT, d, 0)
	_near(g.held[0] + g.held[1], 2.01, "nobody has the ball after the clock runs out", 0.001)
