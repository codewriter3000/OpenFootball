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


## A full game with no window. Whoever is left out is the computer.
func _game(seed_value: int, a: InputProvider = null, b: InputProvider = null, quarter: float = 300.0) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.break_time = 0.0
	g.rng.seed = seed_value
	g.rules = GameState.new(quarter, 0)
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
	_after_a_play(g, 4, 290.0)
	_ok(g.can_hurry(), "and all through the fourth")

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


func test_kicks_late_in_a_half() -> void:
	var g := _game(4, Hand.new(), Hand.new())
	_spot(g, 70.0, 1)
	_ok(g.offered_specials().is_empty(), "no kicks on first down")
	g.rules.quarter = 2
	g.rules.clock = 110.0
	_ok(g.offered_specials().size() == 2, "but in the last two minutes of a half they are there on any down")
	g.rules.quarter = 3
	_ok(g.offered_specials().is_empty(), "not of the third quarter")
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
