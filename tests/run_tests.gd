extends SceneTree
## Unit tests for the rules and maths. No window needed.
##
##   godot --headless -s tests/run_tests.gd
##
## Exits non-zero if anything fails.

var _checks := 0
var _failures: Array[String] = []
var _current := ""


func _initialize() -> void:
	for t: String in [
		"test_field_geometry", "test_drive_first_down", "test_drive_turnover_on_downs",
		"test_drive_touchdown_and_goal_to_go", "test_drive_safety_and_interception",
		"test_drive_incomplete_and_hash", "test_playbooks_are_legal", "test_defense_alignment",
		"test_intercept_math", "test_pass_solver_hits_moving_target", "test_ball_lands_on_target",
		"test_tackle_odds", "test_catch_resolver", "test_snap_and_handoff", "test_pass_play_completes",
		"test_scramble_is_a_run", "test_throw_away_is_incomplete", "test_dive_ends_the_play",
		"test_running_out_of_bounds", "test_cannot_throw_past_the_line",
		"test_route_lists", "test_routes_build_both_ways", "test_formation_rules",
		"test_defense_handles_any_formation", "test_goal_line_fades", "test_bump_and_release",
		"test_every_route_can_be_played", "test_playbook_round_trip", "test_damaged_playbook",
		"test_play_card_navigation",
		"test_kick_odds", "test_try", "test_game_clock", "test_periods_and_overtime",
		"test_scores_and_takeovers", "test_fourth_down_choice", "test_punt_changes_possession",
		"test_field_goals_and_extra_point", "test_interception_return", "test_no_return_on_a_try",
		"test_defender_control", "test_person_runs_it_back", "test_both_sides_must_call",
		"test_defense_designer_rules", "test_defense_round_trip", "test_old_playbook_still_loads",
		"test_every_defensive_call_can_be_played", "test_button_names", "test_teams_are_complete",
	]:
		_current = t
		call(t)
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


func _result(type: String, end_yards: float, end_x: float = 0.0) -> PlayResult:
	var r := PlayResult.new()
	r.type = type
	r.end_yards = end_yards
	r.end_x = end_x
	return r


func _match(seed_value: int) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.rng.seed = seed_value
	var bot := BotInput.new()
	bot.rng.seed = seed_value
	g.input = bot
	root.add_child(g)
	g.setup()
	return g


## An input provider that does exactly what a test tells it to.
class Scripted extends InputProvider:
	var mv := Vector2.ZERO
	var sprint := false
	var throw := {}
	var away := false
	var move := Player.Move.NONE

	func move_vector() -> Vector2:
		return mv

	func sprint_held() -> bool:
		return sprint

	# Defense, and the calls in a full game.
	var manual := false
	var confirm := false
	var cycle := 0
	var switch := false
	var dive := false
	var shed := false
	var hawk := false
	var call_off: PlayData = null
	var call_def: DefPlayData = null

	func snap_pressed() -> bool:
		return true

	func confirm_pressed() -> bool:
		return confirm

	func pick_play(_g: FootballMatch) -> PlayData:
		return call_off

	func pick_defense(_g: FootballMatch) -> DefPlayData:
		return call_def

	func manual_defense() -> bool:
		return manual

	func cycle_defender() -> int:
		var out := cycle
		cycle = 0
		return out

	func switch_pressed() -> bool:
		var out := switch
		switch = false
		return out

	func dive_pressed() -> bool:
		var out := dive
		dive = false
		return out

	func shed_pressed() -> bool:
		return shed

	func ball_hawk_held() -> bool:
		return hawk

	func throw_request(_g: FootballMatch) -> Dictionary:
		var out := throw
		throw = {}
		return out

	func throw_away_pressed() -> bool:
		var out := away
		away = false
		return out

	func carrier_move() -> int:
		var out := move
		move = Player.Move.NONE
		return out


## A match driven by a Scripted provider, lined up for `play_name` against a
## defense that is frozen in place so the test controls what happens.
func _scripted(seed_value: int, play_name: String) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.rng.seed = seed_value
	g.input = Scripted.new()
	root.add_child(g)
	g.setup()
	g.call_play(_play_named(g, play_name))
	return g


func _freeze_defense(g: FootballMatch) -> void:
	for d: Player in g.defense:
		d.brain = Brain.new()
		d.position = Vector3(d.position.x, 0, -40.0)


func _run(g: FootballMatch, seconds: float, until: Callable = Callable()) -> void:
	var n := int(seconds * 60.0)
	for i in n:
		g.step(1.0 / 60.0)
		if until.is_valid() and until.call():
			return


func _play_named(g: FootballMatch, n: String) -> PlayData:
	for p: PlayData in g.plays:
		if p.name == n:
			return p
	return null


# ------------------------------------------------------------------ tests

func test_field_geometry() -> void:
	_near(FieldGeo.z_from_yards(25.0), 25.0, "own 25 sits at z = 25")
	_near(FieldGeo.z_from_yards(100.0), -50.0, "opponent goal line at z = -50")
	_near(FieldGeo.yards_from_z(FieldGeo.z_from_yards(63.5)), 63.5, "round trip")
	var w := FieldGeo.play_to_world(Vector2(3.0, 10.0), 1.0, 25.0)
	_near(w.x, 4.0, "play x is relative to the ball")
	_near(w.z, 15.0, "upfield is toward -z")
	_ok(FieldGeo.yard_line_text(25.0) == "OWN 25", "own 25 label")
	_ok(FieldGeo.yard_line_text(50.0) == "50", "midfield label")
	_ok(FieldGeo.yard_line_text(72.0) == "OPP 28", "opponent 28 label")
	_ok(FieldGeo.in_bounds(Vector3(26.0, 0, 0)), "26 yards wide is in bounds")
	_ok(not FieldGeo.in_bounds(Vector3(27.0, 0, 0)), "27 yards wide is out")


func test_drive_first_down() -> void:
	var d := Drive.new(25.0)
	_ok(d.down_text() == "1st & 10", "starts 1st and 10")
	_ok(d.apply(_result("run", 29.0)) == "", "4-yard gain is not a first down")
	_ok(d.down == 2 and d.down_text() == "2nd & 6", "2nd and 6 (got %s)" % d.down_text())
	_ok(d.apply(_result("complete", 36.0)) == "first_down", "reaching the 36 moves the chains")
	_ok(d.down == 1, "back to first down")
	_near(d.line_to_gain, 46.0, "new line to gain")
	_near(d.yards_gained(), 11.0, "drive yards")


func test_drive_turnover_on_downs() -> void:
	var d := Drive.new(25.0)
	for i in 3:
		_ok(d.apply(_result("incomplete", 25.0)) == "", "incompletion %d" % (i + 1))
	_ok(d.down == 4 and not d.over, "4th down, drive alive")
	_ok(d.apply(_result("run", 30.0)) == "turnover_downs", "short on 4th ends the drive")
	_ok(d.over and d.outcome == "turnover_downs", "drive is over")
	_ok(d.apply(_result("run", 99.0)) == "turnover_downs", "nothing counts after the drive ends")
	_ok(d.plays == 4, "play count stops")


func test_drive_touchdown_and_goal_to_go() -> void:
	var d := Drive.new(25.0)
	d.apply(_result("complete", 94.0))
	_ok(d.goal_to_go(), "inside the 10 is goal to go")
	_ok(d.down_text() == "1st & Goal", "goal-to-go label (got %s)" % d.down_text())
	_near(d.line_to_gain, 100.0, "line to gain is the goal line")
	var r := _result("run", 103.0)
	_ok(d.apply(r) == "touchdown", "crossing the goal line scores")
	_near(r.gain, 6.0, "touchdown gain is capped at the goal line")
	_ok(d.over and d.outcome == "touchdown", "drive ends on the score")


func test_drive_safety_and_interception() -> void:
	var d := Drive.new(2.0)
	_ok(d.apply(_result("sack", -1.0)) == "safety", "tackled in own end zone is a safety")
	var d2 := Drive.new(25.0)
	_ok(d2.apply(_result("interception", 25.0)) == "interception", "interception ends the drive")
	_ok(d2.over, "drive over after the pick")


func test_drive_incomplete_and_hash() -> void:
	var d := Drive.new(25.0)
	d.apply(_result("run", 31.0, 20.0))
	_near(d.ball_x, FC.HASH_X, "ball is brought in to the near hash")
	d.apply(_result("incomplete", 31.0))
	_near(d.ball_on, 31.0, "incompletion does not move the ball")
	_near(d.ball_x, FC.HASH_X, "or change the hash")
	var d2 := Drive.new(25.0)
	d2.apply(_result("run", 34.6))
	_ok(d2.down_text() == "2nd & Inches", "under a yard to go reads as inches (got %s)" % d2.down_text())


func test_playbooks_are_legal() -> void:
	var off := OffensePlaybook.all()
	_ok(off.size() == 6, "six offensive plays")
	for p: PlayData in off:
		var errs := p.validate()
		_ok(errs.is_empty(), "%s is legal %s" % [p.name, errs])
	var def := DefensePlaybook.all()
	_ok(def.size() == 4, "four defensive calls")
	for d: DefPlayData in def:
		var errs := d.validate()
		_ok(errs.is_empty(), "%s is valid %s" % [d.name, errs])
	# The validator itself must catch a bad formation.
	var bad := OffensePlaybook.slants()
	bad.positions["H"] = Vector2(-9.0, -0.7)
	_ok(not bad.validate().is_empty(), "eight men on the line is rejected")


func test_defense_alignment() -> void:
	for off: PlayData in OffensePlaybook.all():
		for def: DefPlayData in DefensePlaybook.all():
			var pos := def.resolve(off)
			_ok(pos.size() == 11, "%s vs %s places 11 defenders" % [def.name, off.name])
			for role: String in pos:
				var v: Vector2 = pos[role]
				_ok(v.y >= 0.5, "%s %s is onside vs %s" % [def.name, role, off.name])
	var c1 := DefensePlaybook.cover_1().resolve(OffensePlaybook.slants())
	var cb: Vector2 = c1["CB1"]
	var x_pos: Vector2 = OffensePlaybook.slants().positions["X"]
	_ok(absf(cb.x - x_pos.x) < 1.5, "man corner lines up across from his receiver")


func test_intercept_math() -> void:
	# Target crossing in front of the chaser.
	var pt := Steering.intercept(Vector3.ZERO, 10.0, Vector3(10, 0, -10), Vector3(-5, 0, 0), 5.0)
	var t_chaser := pt.length() / 10.0
	var t_target := (pt.x - 10.0) / -5.0
	_near(t_chaser, t_target, "chaser and target reach the point together", 0.02)
	# A faster target running straight away cannot be caught: lead it instead.
	var pt2 := Steering.intercept(Vector3.ZERO, 5.0, Vector3(0, 0, -5), Vector3(0, 0, -10), 2.0)
	_near(pt2.z, -25.0, "falls back to a fixed lead", 0.05)


func test_pass_solver_hits_moving_target() -> void:
	var from := Vector3(0, PassSolver.RELEASE_HEIGHT, 30)
	var start := Vector3(12, 0, 20)
	var vel := Vector3(-3, 0, -9)
	for style: int in [FC.LOB, FC.TOUCH, FC.BULLET]:
		var sp := PassSolver.speed(style, 90)
		var sol := PassSolver.solve(from, sp, func(t: float) -> Vector3: return start + vel * t)
		var pt: Vector3 = sol["point"]
		var t: float = sol["time"]
		var want := start + vel * t
		_near(pt.x, want.x, "style %d leads the receiver in x" % style, 0.05)
		_near(pt.z, want.z, "style %d leads the receiver in z" % style, 0.05)
		_near(Vector2(pt.x - from.x, pt.z - from.z).length() / sp, t, "style %d flight time matches" % style, 0.03)
	_ok(PassSolver.speed(FC.LOB, 90) < PassSolver.speed(FC.TOUCH, 90), "lob is slower than touch")
	_ok(PassSolver.speed(FC.TOUCH, 90) < PassSolver.speed(FC.BULLET, 90), "touch is slower than bullet")
	_ok(PassSolver.error_sigma(20.0, 70, false, 0.0) > PassSolver.error_sigma(20.0, 95, false, 0.0), "accuracy rating matters")
	_ok(PassSolver.error_sigma(20.0, 85, true, 0.0) > PassSolver.error_sigma(20.0, 85, false, 0.0), "pressure hurts accuracy")


func test_ball_lands_on_target() -> void:
	var b := Ball.new()
	b.setup(false)
	var from := Vector3(0, 2.0, 20)
	var to := Vector3(8, 1.45, -5)
	b.throw_pass(from, to, 1.6, null, null)
	var dt := 1.0 / 240.0
	var peak := 0.0
	while b.t < b.T:
		b.step(dt)
		peak = maxf(peak, b.position.y)
	_near(b.position.x, to.x, "lands on target x", 0.1)
	_near(b.position.z, to.z, "lands on target z", 0.1)
	_near(b.position.y, to.y, "arrives at catch height", 0.15)
	_ok(peak > 3.5, "a 1.6 second pass has a real arc (peak %.1f)" % peak)
	b.free()


func test_tackle_odds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var team := Teams.offense_team(rng)
	var dteam := Teams.defense_team(rng)
	var c := Player.new()
	c.setup(team.roster["RB"], "RB", true, team, false)
	var d := Player.new()
	d.setup(dteam.roster["MLB"], "MLB", false, dteam, false)
	c.position = Vector3.ZERO
	c.vel = Vector3(0, 0, -9)
	d.position = Vector3(0.3, 0, -1.0)
	var base := TackleResolver.chance(c, d, false, false)
	_ok(base > 0.6 and base < 0.98, "open-field tackle is likely but not certain (%.2f)" % base)
	c.move = Player.Move.JUKE_L
	c.move_t = 0.3
	_ok(TackleResolver.chance(c, d, false, false) < base, "a juke away from the tackler helps")
	c.move = Player.Move.JUKE_R
	_ok(TackleResolver.chance(c, d, false, false) >= base, "a juke into the tackler does not")
	c.move = Player.Move.SPIN
	_ok(TackleResolver.chance(c, d, false, false) < base, "a spin helps")
	c.move = Player.Move.DIVE
	_near(TackleResolver.chance(c, d, false, false), 1.0, "a diving runner is down on contact")
	c.move = Player.Move.NONE
	_ok(TackleResolver.chance(c, d, false, true) > base, "an off-balance runner is easier to bring down")
	_ok(TackleResolver.chance(c, d, true, false) > 0.9, "a quarterback in the pocket rarely escapes")
	var blocker := Player.new()
	blocker.setup(team.roster["C"], "C", true, team, false)
	d.engaged_with = blocker
	_ok(TackleResolver.chance(c, d, false, false) < base * 0.6, "a blocked defender only gets an arm on him")
	c.free()
	d.free()
	blocker.free()


func test_catch_resolver() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var team := Teams.offense_team(rng)
	var dteam := Teams.defense_team(rng)
	var r := Player.new()
	r.setup(team.roster["X"], "X", true, team, false)
	r.act = Player.Act.FREE
	var cb := Player.new()
	cb.setup(dteam.roster["CB1"], "CB1", false, dteam, false)
	cb.act = Player.Act.FREE
	var spot := Vector3(0, 1.45, 0)
	var none: Array[Player] = []
	var covered: Array[Player] = [cb]
	var n := 2000

	r.position = Vector3(0.2, 0, 0)
	cb.position = Vector3(30, 0, 0)
	var open_catches := 0
	for i in n:
		if CatchResolver.at_arrival(r, spot, none, rng)["result"] == "catch":
			open_catches += 1
	_ok(open_catches > n * 0.85, "a wide-open receiver nearly always catches it (%d of %d)" % [open_catches, n])

	cb.position = Vector3(0.4, 0, 0.3)
	var tight_catches := 0
	var picks := 0
	for i in n:
		var res: String = CatchResolver.at_arrival(r, spot, covered, rng)["result"]
		if res == "catch":
			tight_catches += 1
		elif res == "interception":
			picks += 1
	_ok(tight_catches < open_catches * 0.85, "tight coverage costs completions (%d vs %d)" % [tight_catches, open_catches])
	_ok(picks > 0 and picks < n * 0.2, "and produces some interceptions, not a flood (%d)" % picks)

	r.position = Vector3(6, 0, 0)
	var far := 0
	for i in 200:
		if CatchResolver.at_arrival(r, spot, none, rng)["result"] == "catch":
			far += 1
	_ok(far == 0, "a ball six yards away cannot be caught")

	r.position = Vector3(FC.HALF_WIDTH + 1.0, 0, 0)
	var oob: String = CatchResolver.at_arrival(r, Vector3(FC.HALF_WIDTH + 1.0, 1.45, 0), none, rng)["result"]
	_ok(oob == "incomplete", "a ball that lands out of bounds is incomplete")
	r.free()
	cb.free()


func test_snap_and_handoff() -> void:
	var g := _match(3)
	g.call_play(_play_named(g, "Inside Zone"))
	_ok(g.state == FootballMatch.State.PRE_SNAP, "calling a play goes to the line")
	_ok(g.offense.size() == 11 and g.defense.size() == 11, "22 players on the field")
	for p: Player in g.offense:
		_ok(p.position.z > g.los_z, "%s lines up behind the ball" % p.role)
	for p: Player in g.defense:
		_ok(p.position.z < g.los_z, "%s lines up across the ball" % p.role)
	var guard := 0
	while g.state == FootballMatch.State.PRE_SNAP and guard < 600:
		g.step(1.0 / 60.0)
		guard += 1
	_ok(g.state == FootballMatch.State.LIVE, "the ball is snapped")
	var got_handoff := false
	guard = 0
	while g.state == FootballMatch.State.LIVE and guard < 1800:
		g.step(1.0 / 60.0)
		guard += 1
		if g.carrier == g.rb:
			got_handoff = true
	_ok(got_handoff, "the back gets the handoff")
	_ok(g.state != FootballMatch.State.LIVE, "the play ends")
	_ok(g.last_result != null and g.last_result.type == "run", "it is recorded as a run")
	_ok(g.drive.plays == 1, "the drive counts the play")
	g.queue_free()


func test_pass_play_completes() -> void:
	# Across a batch of seeds the bot should be able to complete this pass.
	var completions := 0
	var passes := 0
	for s in 12:
		var g := _match(100 + s)
		g.call_play(_play_named(g, "Curl Flat"))
		var guard := 0
		while g.state != FootballMatch.State.POST_PLAY and guard < 2400:
			g.step(1.0 / 60.0)
			guard += 1
		_ok(g.state == FootballMatch.State.POST_PLAY, "seed %d: play finishes" % s)
		if g.pass_thrown:
			passes += 1
		if g.last_result != null and g.last_result.type == "complete":
			completions += 1
		g.queue_free()
	_ok(passes >= 8, "the quarterback gets most throws away (%d of 12)" % passes)
	_ok(completions >= 4, "and completes a fair share (%d of 12)" % completions)


func test_scramble_is_a_run() -> void:
	var g := _scripted(21, "Slants")
	var inp := g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_ok(g.phase == FootballMatch.Phase.QB and g.user == g.qb, "user has the quarterback after the snap")
	inp.mv = Vector2(0.6, 1.0)
	inp.sprint = true
	_run(g, 4.0, func() -> bool: return g.phase == FootballMatch.Phase.CARRIER)
	_ok(g.phase == FootballMatch.Phase.CARRIER and g.carrier == g.qb, "crossing the line makes him a runner")
	_ok(g.qb.position.z < g.los_z, "he is past the line of scrimmage")
	inp.throw = {"index": 0, "power": 1.0}
	_run(g, 0.2)
	_ok(not g.pass_thrown, "he can no longer throw")
	inp.move = Player.Move.DIVE
	_run(g, 2.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	_ok(g.last_result != null and g.last_result.type == "run", "a scramble is recorded as a run")
	_ok(g.last_result.gain > 0.0, "and gains yards (%.1f)" % g.last_result.gain)
	g.queue_free()


func test_throw_away_is_incomplete() -> void:
	var g := _scripted(22, "Curl Flat")
	var inp := g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	inp.away = true
	_run(g, 6.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	_ok(g.pass_thrown, "the ball is thrown")
	_ok(g.last_result != null and g.last_result.type == "incomplete", "throwing it away is an incompletion")
	_near(g.drive.ball_on, 25.0, "the ball stays at the previous spot")
	_ok(g.drive.down == 2, "and it costs a down")
	g.queue_free()


func test_dive_ends_the_play() -> void:
	var g := _scripted(23, "Inside Zone")
	var inp := g.input as Scripted
	_freeze_defense(g)
	inp.mv = Vector2(0, 1)
	inp.sprint = true
	_run(g, 4.0, func() -> bool: return g.carrier == g.rb and g.rb.position.z < g.los_z - 3.0)
	_ok(g.carrier == g.rb, "the back has the ball past the line")
	var before := FieldGeo.yards_from_z(g.rb.position.z)
	inp.move = Player.Move.DIVE
	_run(g, 2.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	_ok(g.state != FootballMatch.State.LIVE, "diving ends the play")
	_ok(g.last_result.how == "tackle" and g.last_result.type == "run", "he is down by his own dive")
	_ok(g.last_result.end_yards > before, "the dive carries him forward (%.1f -> %.1f)" % [before, g.last_result.end_yards])
	g.queue_free()


func test_running_out_of_bounds() -> void:
	var g := _scripted(24, "Outside Toss")
	var inp := g.input as Scripted
	_freeze_defense(g)
	inp.mv = Vector2(1, 0.25).normalized()
	inp.sprint = true
	_run(g, 2.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_run(g, 8.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	_ok(g.last_result != null and g.last_result.how == "oob", "running to the sideline ends the play out of bounds")
	_ok(absf(g.last_result.end_x) >= FC.HALF_WIDTH - 0.5, "at the sideline")
	_near(absf(g.drive.ball_x), FC.HASH_X, "next snap is from the near hash")
	g.queue_free()


func test_cannot_throw_past_the_line() -> void:
	var g := _scripted(25, "Four Verticals")
	var inp := g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	inp.throw = {"index": 0, "power": 0.1}
	_run(g, 0.1)
	_ok(g.pass_thrown and g.ball.state == Ball.S.PASS, "behind the line, a tap throws a lob")
	_ok(g.ball.target == g.receivers[0], "to the receiver on that button")
	_ok(g.phase == FootballMatch.Phase.AIR and g.user == null, "control waits for the catch")
	_run(g, 8.0, func() -> bool: return g.state != FootballMatch.State.LIVE or g.phase == FootballMatch.Phase.CARRIER)
	_ok(g.pass_caught, "an uncovered receiver catches the lob")
	_ok(g.user == g.receivers[0], "and the user takes over the receiver")
	g.queue_free()


# ------------------------------------------------------------------ designer

const COMMON_ROUTES := [
	"in_5", "in_10", "out_5", "out_10", "slant", "curl", "go", "crosser", "drag",
	"corner", "skinny_post", "fat_post", "spot_curl",
]
const BACK_ROUTES := [
	"swing_left", "swing_right", "flat_left", "flat_right", "go", "corner",
	"angle", "bump", "curl", "wheel",
]


func _moved(base: Dictionary, moves: Dictionary) -> Dictionary:
	var f := base.duplicate()
	for role: String in moves:
		f[role] = moves[role]
	return f


func _trips() -> Dictionary:
	return _moved(Formations.shotgun(), {
		"H": Vector2(13, -1.6), "Z": Vector2(18, -1.6), "Y": Vector2(4.3, -0.7)})


func _bunch() -> Dictionary:
	return _moved(Formations.shotgun(), {
		"H": Vector2(7.5, -1.8), "Z": Vector2(9.5, -1.8), "Y": Vector2(8.5, -0.7)})


func _empty_set() -> Dictionary:
	return _moved(Formations.shotgun(), {"RB": Vector2(13.5, -1.6)})


func _same_set(a: Array, b: Array) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.sort()
	y.sort()
	return x == y


func _routes(over: Dictionary = {}) -> Dictionary:
	var r := {"X": "slant", "H": "drag", "Z": "curl", "Y": "in_5", "RB": "flat_right"}
	r.merge(over, true)
	return r


func test_route_lists() -> void:
	var gun := Formations.shotgun()
	var wide := COMMON_ROUTES + ["comeback", "fade"]
	var inside := COMMON_ROUTES + ["wheel", "flat"]
	_ok(_same_set(RouteLibrary.allowed("X", gun), wide), "a wideout's routes")
	_ok(_same_set(RouteLibrary.allowed("Z", gun), wide), "the other wideout's routes")
	_ok(_same_set(RouteLibrary.allowed("H", gun), inside), "a slot receiver's routes")
	_ok(_same_set(RouteLibrary.allowed("RB", gun), BACK_ROUTES + ["pass_block"]), "a back's routes, plus blocking")
	_ok(_same_set(RouteLibrary.allowed("Y", Formations.singleback()), inside + ["pass_block"]), "an attached tight end's routes, plus blocking")
	var swapped := _moved(gun, {"X": Vector2(-9, -0.7), "H": Vector2(-18, -1.6)})
	_ok(_same_set(RouteLibrary.allowed("H", swapped), wide), "H split outside X becomes the wideout")
	_ok(_same_set(RouteLibrary.allowed("X", swapped), inside), "and X inside him becomes the slot")
	var alone := _moved(_trips(), {"Y": Vector2(-4.3, -0.7), "X": Vector2(18, -0.7), "Z": Vector2(9, -1.6)})
	_ok(RouteLibrary.receiver_kind("Y", alone) == RouteLibrary.Kind.INSIDE, "a tight end alone on his side is still a tight end")
	_ok(_same_set(RouteLibrary.allowed("RB", _empty_set()), BACK_ROUTES), "a back split wide keeps the back's routes but cannot block")


func test_routes_build_both_ways() -> void:
	var gun := Formations.shotgun()
	var flipped := {}
	for role: String in gun:
		flipped[role] = (gun[role] as Vector2) * Vector2(-1, 1)
	for role: String in Formations.ELIGIBLE:
		for id: String in RouteLibrary.allowed(role, gun):
			if id == "pass_block":
				continue
			var a := RouteLibrary.build(id, role, gun, 0)
			var pts: Array = a["points"]
			_ok(pts.size() >= 1 and a["route"] == id, "%s %s builds" % [role, id])
			var other := id
			if id.ends_with("_left"):
				other = id.replace("_left", "_right")
			elif id.ends_with("_right"):
				other = id.replace("_right", "_left")
			var m: Array = RouteLibrary.build(other, role, flipped, 0)["points"]
			var same := m.size() == pts.size()
			for i in pts.size():
				same = same and ((m[i] as Vector2) * Vector2(-1, 1)).is_equal_approx(pts[i])
			_ok(same, "%s %s mirrors when the formation is flipped" % [role, id])
	var x: float = (gun["X"] as Vector2).x
	var in5: Array = RouteLibrary.build("in_5", "X", gun, 0)["points"]
	_ok(absf(in5[0].y - 5.0) < 0.01 and in5[1].x > x, "a 5-yard in breaks inside at 5")
	var out10: Array = RouteLibrary.build("out_10", "X", gun, 0)["points"]
	_ok(absf(out10[0].y - 10.0) < 0.01 and out10[1].x < x, "a 10-yard out breaks outside at 10")
	var fat: Array = RouteLibrary.build("fat_post", "X", gun, 0)["points"]
	var skinny: Array = RouteLibrary.build("skinny_post", "X", gun, 0)["points"]
	_ok((fat[1] - fat[0]).normalized().x > (skinny[1] - skinny[0]).normalized().x + 0.2, "a fat post breaks flatter than a skinny post")
	for base: Dictionary in [gun, Formations.singleback()]:
		_ok((RouteLibrary.build("swing_left", "RB", base, 4)["points"] as Array)[-1].x < -5.0, "swing left goes left")
		_ok((RouteLibrary.build("flat_right", "RB", base, 4)["points"] as Array)[-1].x > 5.0, "flat right goes right")


func test_formation_rules() -> void:
	for f: Dictionary in [Formations.singleback(), Formations.shotgun(), _trips(), _bunch(), _empty_set()]:
		_ok(Formations.validate(f).is_empty(), "legal formation accepted %s" % [Formations.validate(f)])
	var gun := Formations.shotgun()
	var bad := {
		"eight on the line": {"H": Vector2(-9, -0.7)},
		"six on the line": {"X": Vector2(-18, -1.6)},
		"a covered receiver": {"X": Vector2(-18, -1.6), "H": Vector2(9, -0.7), "Y": Vector2(6, -1.6)},
		"offside": {"H": Vector2(-9, 0.5)},
		"two players on one spot": {"H": Vector2(9, -1.8)},
		"too wide": {"X": Vector2(-24, -0.7)},
		"a receiver inside the line": {"X": Vector2(-0.7, -0.7)},
		"a lineman out of place": {"LT": Vector2(-6, -0.7)},
		"a quarterback off center": {"QB": Vector2(3, -5)},
	}
	for what: String in bad:
		_ok(not Formations.validate(_moved(gun, bad[what])).is_empty(), "%s is rejected" % what)
	_ok(Formations.on_line(Formations.snap("H", Vector2(-9, 3))), "dragging past the line snaps to it")
	_near(Formations.snap("X", Vector2(-40, -3)).x, -22.0, "dragging is held inside the sideline")
	_ok(Formations.snap("QB", Vector2(6, -20)) == Vector2(0, -7), "the QB only moves straight back")
	_ok(Formations.snap("C", Vector2(6, -5)) == gun["C"], "the line does not move")


func test_defense_handles_any_formation() -> void:
	var sets := {"trips": _trips(), "bunch": _bunch(), "empty": _empty_set(), "singleback": Formations.singleback()}
	for n: String in sets:
		var off := OffensePlaybook.custom_pass("t", n, sets[n], _routes())
		for def: DefPlayData in DefensePlaybook.all():
			var pos := def.resolve(off)
			_ok(pos.size() == 11, "%s vs %s places 11 defenders" % [def.name, n])
			var roles := pos.keys()
			for i in roles.size():
				_ok(pos[roles[i]].y >= 0.5, "%s is onside, %s vs %s" % [roles[i], def.name, n])
				for j in range(i + 1, roles.size()):
					_ok(pos[roles[i]].distance_to(pos[roles[j]]) > 0.95, "%s and %s do not overlap, %s vs %s" % [roles[i], roles[j], def.name, n])
	var empty := OffensePlaybook.custom_pass("t", "empty", _empty_set(), _routes())
	_near(DefensePlaybook.cover_1().resolve(empty)["MLB"].x, 13.0, "man coverage goes out with a back split wide")
	# The built-in match-ups must not have moved.
	for off: PlayData in OffensePlaybook.all():
		for def: DefPlayData in DefensePlaybook.all():
			var pos := def.resolve(off)
			for role: String in def.positions:
				var want: Vector2 = def.positions[role]
				if def.align.has(role):
					var a: Dictionary = def.align[role]
					var op: Vector2 = off.positions[a["over"]]
					want = Vector2(op.x - signf(op.x) * float(a["shade"]), a["depth"])
				_ok(want.is_equal_approx(pos[role]), "%s stays put, %s vs %s" % [role, def.name, off.name])


func test_goal_line_fades() -> void:
	var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(),
		{"X": "go", "H": "go", "Z": "go", "Y": "slant", "RB": "go"})
	_ok(GoalLine.adapt(p, 94.0, 0.0) == p, "nothing changes at the 6")
	for spot: float in [95.0, 99.0]:
		for hash_x: float in [-FC.HASH_X, 0.0, FC.HASH_X]:
			var q := GoalLine.adapt(p, spot, hash_x)
			_ok(q.assign["X"]["route"] == "fade" and q.assign["Z"]["route"] == "fade", "both wideouts run fades")
			_ok(q.assign["H"]["route"] == "go" and q.assign["RB"]["route"] == "go", "the slot and the back still run go routes")
			for role: String in ["X", "Z"]:
				var tip: Vector2 = q.assign[role]["points"][-1]
				_ok(tip.y > 100.0 - spot and tip.y < 110.0 - spot, "%s ends in the end zone" % role)
				_ok(absf(tip.x + hash_x) < FC.HALF_WIDTH - 1.0, "%s stays in bounds" % role)
				_ok(absf(tip.x) >= absf(q.positions[role].x), "%s fades outside" % role)
	_ok(p.assign["X"]["route"] == "go", "the playbook copy is untouched")
	var verts := GoalLine.adapt(OffensePlaybook.four_verticals(), 97.0, 0.0)
	_ok(verts.assign["X"]["route"] == "fade" and not verts.assign["H"].has("route"), "Four Verticals converts its wideouts too")
	var slants := OffensePlaybook.slants()
	_ok(GoalLine.adapt(slants, 97.0, 0.0) == slants, "plays without go routes are unchanged")
	# And in a real game.
	var g := _scripted(31, "Slants")
	g.start_drive()
	g.drive.ball_on = 96.0
	g.call_play(_play_named(g, "Four Verticals"))
	_ok(g.play.assign["X"]["route"] == "fade", "the called play uses the fade")
	_freeze_defense(g)
	for d: Player in g.defense:
		d.position.z = 20.0       # well out of the way; -40 is in this backfield
	g.trace = true
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	(g.input as Scripted).throw = {"index": 0, "power": 0.1}
	_run(g, 8.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
	_ok(g.last_outcome == "touchdown", "an uncovered fade is a touchdown (got %s, %s, %s)" % [g.last_result.how, g.last_outcome, g.events])
	g.queue_free()


func _custom_match(seed_value: int, p: PlayData) -> FootballMatch:
	var g := _scripted(seed_value, "Slants")
	g.start_drive()
	g.call_play(p)
	return g


func test_bump_and_release() -> void:
	var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"RB": "bump"}))
	var g := _custom_match(41, p)
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.3)
	_ok(g.rb.brain is ChipRelease and g.rb.position.z > g.los_z, "the back blocks first")
	_ok(g.receivers[4] == g.rb, "and is on his throw button")
	_run(g, 2.5)
	_ok(g.rb.brain is RouteRunner and g.rb.position.z < g.los_z, "then releases past the line")
	(g.input as Scripted).throw = {"index": 4, "power": 1.0}
	_run(g, 3.0, func() -> bool: return g.pass_caught or g.state != FootballMatch.State.LIVE)
	_ok(g.pass_caught, "and can catch a pass")
	g.queue_free()

	var early := _custom_match(42, p)
	_freeze_defense(early)
	_run(early, 3.0, func() -> bool: return early.phase == FootballMatch.Phase.QB)
	(early.input as Scripted).throw = {"index": 4, "power": 1.0}
	_run(early, 0.1)
	_ok(early.rb.brain is RouteRunner, "throwing to him early ends the block")
	early.queue_free()

	# Against a live rush he must let go of whoever he is blocking.
	for s in 6:
		var live := _custom_match(50 + s, p)
		_run(live, 8.0, func() -> bool: return live.rb.brain is RouteRunner or live.state == FootballMatch.State.POST_PLAY)
		if live.rb.brain is RouteRunner:
			_ok(live.rb.engaged_with == null and live.rb.block_target == null, "seed %d: he releases cleanly" % s)
		live.queue_free()


func test_every_route_can_be_played() -> void:
	for f: Dictionary in [Formations.singleback(), Formations.shotgun(), _bunch(), _empty_set()]:
		for role: String in Formations.ELIGIBLE:
			for id: String in RouteLibrary.allowed(role, f):
				var p := OffensePlaybook.custom_pass("t", "t", f, _routes({role: id}))
				_ok(p.validate().is_empty(), "%s %s is a legal play %s" % [role, id, p.validate()])
				var g := _match(60)
				g.call_play(p)
				_run(g, 40.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY)
				_ok(g.state == FootballMatch.State.POST_PLAY and g.stuck_plays == 0, "%s %s plays out" % [role, id])
				g.free()


func _temp_playbook() -> String:
	var path := OS.get_cache_dir().path_join("open_football_test_%d.json" % OS.get_process_id())
	_remove_playbook(path)
	return path


func _remove_playbook(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".bak2", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_playbook_round_trip() -> void:
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	book.load_file()
	_ok(book.plays.is_empty() and book.problems.is_empty(), "no file yet is not an error")
	_ok(book.save_formation("Trips", _trips()) == "", "saves a formation")
	_ok(book.save_formation("trips", _trips()) != "", "a second one with the same name is refused")
	_ok(book.save_formation("Shotgun", _trips()) != "", "built-in names are refused")
	_ok(book.save_formation("  ", _trips()) != "", "a blank name is refused")
	_ok(book.save_play("My Pass", "Trips", _trips(), _routes({"X": "comeback"})) == "", "saves a play")
	_ok(book.save_play("Bad", "Trips", _trips(), _routes({"H": "comeback"})) != "", "a slot cannot be saved with a comeback")
	_ok(book.save_play("Bad", "Trips", _trips(), {"X": "go"}) != "", "every receiver needs a route")
	_ok(book.save_play("Slants", "Trips", _trips(), _routes()) != "", "built-in play names are refused")

	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty(), "loads without complaint %s" % [again.problems])
	_ok(again.formations.size() == 1 and again.plays.size() == 1, "everything comes back")
	var p := again.play_data()[0]
	_ok(p.name == "My Pass" and p.formation == "Trips" and p.validate().is_empty(), "as a legal play")
	_ok(p.assign["X"]["route"] == "comeback" and p.positions["H"].is_equal_approx(_trips()["H"]), "with its routes and formation")
	_ok(again.remove(again.formations, "Trips") == "" and again.play_data().size() == 1, "deleting a formation keeps its plays")
	_ok(again.save_play("Renamed", "Trips", _trips(), _routes(), "My Pass") == "", "a play can be renamed")
	_ok(again.plays.size() == 1 and again.plays[0]["name"] == "Renamed", "without leaving a copy behind")
	_remove_playbook(path)


func test_damaged_playbook() -> void:
	var path := _temp_playbook()
	for text: String in ["not json {", "[]", "{\"version\": 99}", "{\"version\": 1, \"formations\": 3, \"plays\": [4, {}, {\"name\": \"a\", \"formation\": \"b\", \"routes\": {}, \"positions\": {\"X\": [1]}}]}"]:
		_remove_playbook(path)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		var book := CustomPlaybook.new(path)
		book.load_file()
		_ok(not book.problems.is_empty() and book.plays.is_empty(), "problems are reported for %s" % text)
		_ok(FileAccess.get_file_as_string(path) == text, "loading does not touch the file")
		_ok(book.save_formation("Trips", _trips()) == "", "saving still works")
		_ok(FileAccess.get_file_as_string(path + ".bak") == text, "and the old file is kept")
	_remove_playbook(path)


func test_play_card_navigation() -> void:
	_ok(PlayCallScreen.step(2, 0, 1, 6) == 5, "down one row")
	_ok(PlayCallScreen.step(5, 0, 1, 6) == 2, "down wraps to the top")
	_ok(PlayCallScreen.step(5, 0, 1, 7) == 6, "down into a part-filled row takes its last card")
	_ok(PlayCallScreen.step(1, 0, -1, 7) == 6, "up wraps to the last row")
	_ok(PlayCallScreen.step(6, 0, 1, 7) == 0, "and down from it wraps to the top")
	_ok(PlayCallScreen.step(6, 1, 0, 7) == 0 and PlayCallScreen.step(0, -1, 0, 7) == 6, "left and right wrap")

	_ok(PlayCallScreen.step(0, 0, 1, 5, 2) == 2 and PlayCallScreen.step(4, 0, 1, 5, 2) == 0, "two columns: down, and down off the end")
	_ok(PlayCallScreen.step(3, 0, 1, 5, 2) == 4, "two columns: down into a part-filled row")
	_ok(PlayCallScreen.step(1, 1, 0, 5, 2) == 2 and PlayCallScreen.step(0, 0, -1, 5, 2) == 4, "two columns: right, and up off the top")


# ------------------------------------------------------------------ full game

## A full game with the given controllers (null = a bot), waiting for the
## opening play call. Team 0 has the ball at its own 25.
func _game(seed_value: int, a: InputProvider = null, b: InputProvider = null) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.break_time = 0.0
	g.rng.seed = seed_value
	g.rules = GameState.new(300.0, 0)
	g.controllers[0] = a
	g.controllers[1] = b
	root.add_child(g)
	g.setup()
	return g


## Puts the ball on `ball_on` for the down given, as if the drive had got there.
func _spot(g: FootballMatch, ball_on: float, down: int, to_go: float = 10.0) -> void:
	g.drive.ball_on = ball_on
	g.drive.down = down
	g.drive.line_to_gain = minf(ball_on + to_go, 100.0)


func _until_next_call(g: FootballMatch, plays: int) -> void:
	_run(g, 40.0, func() -> bool: return g.play_log.size() >= plays and g.state != FootballMatch.State.LIVE and g.state != FootballMatch.State.POST_PLAY)


func _kicker(power: int, acc: int) -> PlayerData:
	var k := PlayerData.new()
	k.kick_power = power
	k.kick_acc = acc
	return k


func test_kick_odds() -> void:
	var k := _kicker(85, 85)
	_near(KickResolver.kick_length(75.0), 42.0, "a kick from the 25 is a 42-yarder")
	_ok(KickResolver.chance(k, 22.0) > 0.97, "a chip shot is close to automatic")
	_ok(KickResolver.chance(k, 30.0) > KickResolver.chance(k, 40.0) and KickResolver.chance(k, 40.0) > KickResolver.chance(k, 50.0), "longer is harder")
	_ok(KickResolver.chance(k, 50.0) > 0.4 and KickResolver.chance(k, 50.0) < 0.8, "fifty yards is makeable, not safe (%.2f)" % KickResolver.chance(k, 50.0))
	_ok(KickResolver.chance(k, KickResolver.max_range(k) + 1.0) == 0.0, "out of range cannot be made")
	_ok(KickResolver.max_range(_kicker(95, 85)) > KickResolver.max_range(k), "a stronger leg reaches further")
	_ok(KickResolver.chance(_kicker(85, 95), 45.0) > KickResolver.chance(_kicker(85, 70), 45.0), "a more accurate kicker makes more")

	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var from := Vector3(0, 0.3, 0)
	var made := 0
	var sane := true
	for i in 300:
		var r := KickResolver.place_kick(k, 70.0, from, rng)       # 47 yards
		var t: Vector3 = r["target"]
		var through := absf(t.x) < KickResolver.POST_HALF and t.y > KickResolver.BAR_HEIGHT and t.z <= -(FC.GOAL_Z + FC.END_DEPTH) + 0.01
		if r["good"]:
			made += 1
		if through != r["good"]:
			sane = false
	_ok(sane, "the ball goes through the posts exactly when the kick is good")
	_ok(made > 150 and made < 280, "a 47-yarder is made most of the time (%d of 300)" % made)
	var none := true
	for i in 50:
		if KickResolver.place_kick(k, 30.0, from, rng)["good"]:
			none = false
	_ok(none, "an 87-yard try is never good")

	var total := 0.0
	var in_play := true
	for i in 300:
		var pn := KickResolver.punt(k, 20.0, 0.0, rng)
		total += pn["dist"]
		var t: Vector3 = pn["target"]
		if pn["dist"] < 22.0 or pn["dist"] > 62.0 or absf(t.x) > FC.HALF_WIDTH or t.z < -(FC.GOAL_Z + FC.END_DEPTH):
			in_play = false
	_ok(in_play, "punts come down inside the stadium")
	_ok(total / 300.0 > 38.0 and total / 300.0 < 50.0, "and average about 45 yards (%.1f)" % (total / 300.0))


func test_try() -> void:
	var d := Drive.new_try()
	_ok(d.is_try and d.ball_on == FC.TRY_SPOT and d.down_text() == "Try", "a try is one play from the 2")
	_ok(d.apply(_result("run", 100.0)) == "try_good" and d.over, "crossing the line is good")
	_ok(Drive.new_try().apply(_result("complete", 99.5)) == "try_failed", "stopped short fails")
	_ok(Drive.new_try().apply(_result("incomplete", 98.0)) == "try_failed", "an incompletion fails")
	_ok(Drive.new_try().apply(_result("interception", 98.0)) == "try_failed", "an interception fails")
	var kick := _result("pat", 85.0)
	kick.good = true
	_ok(Drive.new_try().apply(kick) == "try_good", "a kick through the posts is good")
	_ok(Drive.new_try().apply(_result("pat", 85.0)) == "try_failed", "a missed kick fails")

	# Touchdown, kick, kickoff.
	var gs := GameState.new(300.0, 0)
	_ok(gs.start() == {"kind": "drive", "team": 0, "ball_on": 25.0, "ball_x": 0.0, "why": "kickoff"}, "the game opens with a kickoff to the 25")
	var dr := Drive.new(25.0)
	var td := _result("complete", 100.0)
	dr.apply(td)
	gs.record(td, dr)
	_ok(gs.score == [6, 0] and td.points == 6, "six for the touchdown")
	var step := gs.next_step()
	_ok(step["kind"] == "try" and step["team"] == 0, "then the scoring team tries for more")
	var t := Drive.new_try()
	var before := gs.clock
	gs.tick(4.0, t)
	_near(gs.clock, before, "a try takes no time off the clock")
	var pat := _result("pat", 85.0)
	pat.good = true
	t.apply(pat)
	gs.record(pat, t)
	_ok(gs.score == [7, 0], "one for the kick")
	step = gs.next_step()
	_ok(step["kind"] == "drive" and step["team"] == 1 and step["ball_on"] == 25.0 and gs.poss == 1, "then the other team gets a kickoff")
	_ok(gs.scoring.size() == 2, "both scores are written down")

	gs = GameState.new(300.0, 0)
	t = Drive.new_try()
	var two := _result("run", 100.0)
	t.apply(two)
	gs.record(two, t)
	_ok(gs.score == [2, 0], "two for running it in")


## Runs one play of `type` through a drive and the game, and returns the step.
func _play_out(gs: GameState, dr: Drive, res: PlayResult, seconds: float = 0.0) -> Dictionary:
	gs.tick(seconds, dr)
	dr.apply(res)
	gs.record(res, dr)
	return gs.next_step()


func test_game_clock() -> void:
	var gs := GameState.new(300.0, 1)
	gs.start()
	_ok(gs.poss == 1 and gs.clock_text() == "5:00" and gs.quarter_text() == "1st", "starts at 5:00 of the 1st with the receiver on offense")
	var dr := Drive.new(25.0)
	var step := _play_out(gs, dr, _result("run", 29.0), 5.0)
	_ok(step["kind"] == "down", "an ordinary play leads to the next down")
	_near(gs.clock, 300.0 - 5.0 - GameState.RUNOFF, "the clock runs during the play and on to the next snap")
	var was := gs.clock
	_play_out(gs, dr, _result("incomplete", 29.0), 4.0)
	_near(gs.clock, was - 4.0, "an incompletion stops it")
	was = gs.clock
	var out := _result("run", 33.0)
	out.how = "oob"
	_play_out(gs, dr, out, 6.0)
	_near(gs.clock, was - 6.0, "so does going out of bounds")
	_ok(gs.clock_text() == "4:30", "shown as minutes and seconds (%s)" % gs.clock_text())

	gs.quarter = 2
	gs.clock = 60.0
	_play_out(gs, dr, _result("run", 45.0))
	_near(gs.clock, 60.0 - GameState.HURRY_RUNOFF, "inside two minutes of a half the offense hurries")
	gs.quarter = 3
	gs.clock = 60.0
	_play_out(gs, dr, _result("run", 47.0))
	_near(gs.clock, 60.0 - GameState.RUNOFF, "but not in the third quarter")

	# A change of possession stops the clock.
	gs.clock = 200.0
	var pick := _result("interception", 47.0)
	pick.return_end = 60.0
	_play_out(gs, dr, pick)
	_near(gs.clock, 200.0, "a turnover stops it")


func test_periods_and_overtime() -> void:
	var gs := GameState.new(120.0, 0)
	gs.start()
	var dr := Drive.new(25.0)
	gs.clock = 3.0
	var step := _play_out(gs, dr, _result("run", 31.0), 5.0)
	_ok(step["kind"] == "break" and step["title"] == "END OF THE 1ST QUARTER", "a play that starts in time finishes, then the quarter ends")
	_ok(gs.quarter == 2 and gs.clock == 120.0 and not gs.over, "the second quarter starts with a full clock")
	step = gs.next_step()
	_ok(step["kind"] == "down" and gs.poss == 0, "and the drive carries on")

	# The run-off between plays can end a quarter too.
	gs.quarter = 1
	gs.clock = 10.0
	step = _play_out(gs, dr, _result("run", 33.0), 2.0)
	_ok(step["kind"] == "break" and gs.quarter == 2, "time running out between plays ends the quarter")
	gs.next_step()

	gs.clock = 1.0
	step = _play_out(gs, dr, _result("incomplete", 33.0), 3.0)
	_ok(step["kind"] == "break" and step["title"] == "HALFTIME" and gs.quarter == 3, "halftime after two")
	step = gs.next_step()
	_ok(step["kind"] == "drive" and step["team"] == 1 and step["why"] == "kickoff" and gs.poss == 1, "the team that kicked off receives the second half")

	# A touchdown as time runs out in the fourth: the try is still played.
	gs.quarter = 4
	gs.clock = 2.0
	dr = Drive.new(90.0)
	step = _play_out(gs, dr, _result("run", 100.0), 4.0)
	_ok(step["kind"] == "try" and not gs.over, "a try is played with no time left")
	var t := Drive.new_try()
	var pat := _result("pat", 85.0)
	pat.good = true
	step = _play_out(gs, t, pat)
	_ok(step["kind"] == "over" and gs.over and gs.score == [0, 7] and gs.winner() == 1, "then the game ends")
	_ok(gs.next_step()["kind"] == "over", "and stays ended")

	# Level after four: overtime, first score wins.
	gs = GameState.new(120.0, 1)
	gs.start()
	gs.quarter = 4
	gs.clock = 1.0
	dr = Drive.new(40.0)
	step = _play_out(gs, dr, _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "break" and step["title"] == "OVERTIME" and gs.quarter == GameState.OVERTIME and gs.quarter_text() == "OT", "level after four goes to overtime")
	step = gs.next_step()
	_ok(step["kind"] == "drive" and step["team"] == 1, "which starts with a kickoff")
	dr = Drive.new(70.0)
	dr.down = 4
	var fg := _result("field_goal", 70.0)
	fg.good = true
	fg.kick_dist = 47.0
	step = _play_out(gs, dr, fg, 5.0)
	_ok(step["kind"] == "over" and gs.score == [0, 3] and gs.winner() == 1, "any score ends it")

	gs = GameState.new(120.0, 0)
	gs.quarter = GameState.OVERTIME
	gs.clock = 1.0
	step = _play_out(gs, Drive.new(40.0), _result("run", 44.0), 3.0)
	_ok(step["kind"] == "over" and gs.winner() == -1, "nobody scoring in overtime is a tie")

	# A touchdown in overtime ends it without a try.
	gs = GameState.new(120.0, 0)
	gs.quarter = GameState.OVERTIME
	step = _play_out(gs, Drive.new(80.0), _result("run", 100.0), 3.0)
	_ok(step["kind"] == "over" and gs.score == [6, 0], "an overtime touchdown ends the game there")


func test_scores_and_takeovers() -> void:
	var gs := GameState.new(300.0, 0)
	gs.start()

	# Punt from the 30 that comes down at the other 30.
	var dr := Drive.new(30.0)
	dr.down = 4
	var punt := _result("punt", 70.0, 5.0)
	var step := _play_out(gs, dr, punt)
	_ok(step["kind"] == "drive" and step["team"] == 1 and step["why"] == "punt", "a punt hands the ball over")
	_near(step["ball_on"], 30.0, "where it came down, seen from the other end")
	_near(step["ball_x"], -FC.HASH_X, "on the mirrored hash")
	_ok(gs.poss == 1, "and possession changes")

	dr = Drive.new(60.0)
	dr.down = 4
	step = _play_out(gs, dr, _result("punt", 104.0))
	_ok(step["team"] == 0 and step["ball_on"] == GameState.TOUCHBACK and step["why"] == "touchback", "a punt into the end zone comes out to the 20")

	# Fourth down fails at the 40.
	dr = Drive.new(31.0)
	dr.ball_on = 40.0
	dr.ball_x = 2.0
	dr.down = 4
	step = _play_out(gs, dr, _result("incomplete", 40.0))
	_ok(step["team"] == 1 and step["why"] == "downs", "failing on fourth down is a turnover")
	_near(step["ball_on"], 60.0, "at the same spot")
	_near(step["ball_x"], -2.0, "mirrored")

	# Field goals.
	dr = Drive.new(70.0)
	dr.down = 4
	var miss := _result("field_goal", 70.0)
	step = _play_out(gs, dr, miss)
	_ok(step["team"] == 0 and step["why"] == "missed_fg" and gs.score == [0, 0], "a miss gives the ball away")
	_near(step["ball_on"], 37.0, "at the spot of the kick")
	dr = Drive.new(95.0)
	dr.down = 4
	step = _play_out(gs, dr, _result("field_goal", 95.0))
	_near(step["ball_on"], GameState.TOUCHBACK, "or the 20 if it was closer than that")
	_ok(gs.poss == 1, "team 1 has it now")
	dr = Drive.new(80.0)
	dr.down = 4
	var good := _result("field_goal", 80.0)
	good.good = true
	good.kick_dist = 37.0
	step = _play_out(gs, dr, good)
	_ok(gs.score == [0, 3] and step["team"] == 0 and step["why"] == "kickoff", "three points, then a kickoff")

	# Safety: two to the defense, who also get the ball.
	dr = Drive.new(3.0)
	step = _play_out(gs, dr, _result("sack", -1.0))
	_ok(gs.score == [0, 5] and step["team"] == 1 and step["ball_on"] == GameState.FREE_KICK_SPOT, "a safety is two points and the ball")

	# Interceptions.
	dr = Drive.new(40.0)
	var pick := _result("interception", 40.0, 4.0)
	pick.how = "tackle"
	pick.returned = true
	pick.return_end = 62.0
	step = _play_out(gs, dr, pick)
	_ok(step["team"] == 0 and step["why"] == "interception", "an interception hands the ball over")
	_near(step["ball_on"], 38.0, "where the return ended")
	dr = Drive.new(80.0)
	pick = _result("interception", 80.0)
	pick.how = "oob"
	pick.return_end = 104.0
	step = _play_out(gs, dr, pick)
	_ok(step["team"] == 1 and step["ball_on"] == GameState.TOUCHBACK, "downed in the end zone is a touchback")
	dr = Drive.new(50.0)
	pick = _result("interception", 50.0)
	pick.how = "td"
	pick.returned = true
	pick.return_end = 0.0
	step = _play_out(gs, dr, pick)
	_ok(gs.score == [6, 5] and step["kind"] == "try" and step["team"] == 0 and gs.poss == 0, "a pick-six scores for the defense, who then get the try")
	_ok(gs.margin(0) == 1 and gs.margin(1) == -1 and gs.winner() == 0, "margins and the leader")


func test_fourth_down_choice() -> void:
	var gs := GameState.new(300.0, 0)
	var d := Drive.new(20.0)
	d.down = 4
	_ok(PlayCaller.fourth_down(d, gs).kind == "punt", "deep in its own end the CPU punts")
	d = Drive.new(70.0)
	d.down = 4
	_ok(PlayCaller.fourth_down(d, gs).kind == "field_goal", "in range it kicks")
	d = Drive.new(85.0)
	d.down = 4
	d.ball_on = 94.5
	_ok(PlayCaller.fourth_down(d, gs) == null, "inches from a first down near the goal line it goes for it")
	d = Drive.new(41.0)
	d.down = 4
	d.ball_on = 50.0
	_ok(PlayCaller.fourth_down(d, gs) == null, "fourth and one at midfield it goes for it")
	d = Drive.new(60.0)
	d.down = 4
	d.ball_on = 62.0
	_ok(PlayCaller.fourth_down(d, gs).kind == "punt", "too far to kick and eight to go it punts")
	d.ball_on = 66.0
	_ok(PlayCaller.fourth_down(d, gs) == null, "four to go from there it goes for it")

	gs.quarter = 4
	gs.clock = 90.0
	gs.score = [10, 17]
	d = Drive.new(20.0)
	d.down = 4
	_ok(PlayCaller.fourth_down(d, gs) == null, "late and behind it does not give the ball back")
	gs.score = [14, 17]
	d = Drive.new(75.0)
	d.down = 4
	_ok(PlayCaller.fourth_down(d, gs).kind == "field_goal", "unless a field goal is enough")
	gs.quarter = GameState.OVERTIME
	gs.score = [17, 17]
	_ok(PlayCaller.fourth_down(d, gs).kind == "field_goal", "in overtime any kick in range is taken")

	# The try.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var plays := OffensePlaybook.all()
	var specials := OffensePlaybook.special_teams()
	gs = GameState.new(300.0, 0)
	_ok(PlayCaller.pick_offense(plays, specials, Drive.new_try(), gs, rng).kind == "pat", "normally it kicks the extra point")
	gs.quarter = 4
	gs.clock = 60.0
	gs.score = [12, 14]
	_ok(PlayCaller.pick_offense(plays, specials, Drive.new_try(), gs, rng).kind != "pat", "two down late it goes for two")
	d = Drive.new(20.0)
	d.down = 4
	gs = GameState.new(300.0, 0)
	_ok(PlayCaller.pick_offense(plays, specials, d, gs, rng) == specials["punt"], "and the punt it calls is the real play")
	d.down = 2
	var kicks := 0
	for i in 60:
		if PlayCaller.pick_offense(plays, specials, d, gs, rng).is_kick():
			kicks += 1
	_ok(kicks == 0, "it never kicks before fourth down")


func test_punt_changes_possession() -> void:
	var g := _game(3)
	var flips := [0]
	g.possession_changed.connect(func() -> void: flips[0] += 1)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.poss == 0 and g.drive.ball_on == 25.0 and g.arrival == "kickoff", "a game starts with team 0 at its 25")
	_ok(not g.flipped() and g.offered_specials().is_empty(), "no kicks are offered on first down")
	var home := g.teams[0]
	var away := g.teams[1]
	_spot(g, 30.0, 4)
	_ok(g.offered_specials() == [g.specials["punt"], g.specials["field_goal"]], "punt and field goal are offered on fourth down")
	g.call_play(g.specials["punt"])
	_run(g, 2.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP)
	_ok(g.state == FootballMatch.State.PRE_SNAP and g.qb.data == home.roster[FC.KICKER], "the kicker comes on to punt")
	_until_next_call(g, 1)
	var res := g.play_log[0]
	_ok(res.type == "punt" and res.outcome == "punt" and res.kick_dist >= 22.0 and res.kick_dist <= 62.0, "the punt travels a sensible distance (%.1f)" % res.kick_dist)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.poss == 1 and flips[0] == 1 and g.flipped(), "the other team has the ball")
	_ok(g.off_team == away and g.def_team == home, "the teams have swapped roles")
	_ok(g.players.size() == 22 and g.offense.size() == 11 and g.defense.size() == 11, "with 22 players on the field")
	_ok(g.qb.data == away.roster["QB"] and g.def_by_role["MLB"].data == home.roster["MLB"], "who are the right people")
	_ok(g.input == g.controllers[1] and g.def_input == g.controllers[0], "run by the right controllers")
	_near(g.drive.ball_on, maxf(100.0 - res.end_yards, 20.0), "starting where the punt came down", 0.6)
	_ok(g.drive.down == 1 and g.arrival in ["punt", "touchback"], "first and ten")
	_ok(g.get_child_count() == 22 + 1 + 2, "nothing from the old line-up is left behind (%d children)" % g.get_child_count())
	g.queue_free()


func test_field_goals_and_extra_point() -> void:
	var g := _game(5)
	g.off_team.roster[FC.KICKER].kick_acc = 99
	_spot(g, 90.0, 4)
	g.call_play(g.specials["field_goal"])
	_until_next_call(g, 1)
	var res := g.play_log[0]
	_ok(res.type == "field_goal" and res.good and res.points == 3, "a 27-yard field goal is good")
	_near(res.kick_dist, 27.0, "and measured from where it was kicked")
	_ok(g.rules.score == [3, 0] and g.poss == 1 and g.drive.ball_on == 25.0 and g.arrival == "kickoff", "three points, then a kickoff to the other team")
	_ok(g.qb.data == g.teams[1].roster["QB"], "with the quarterback back on")
	g.queue_free()

	g = _game(5)
	_spot(g, 30.0, 4)
	g.call_play(g.specials["field_goal"])
	_until_next_call(g, 1)
	res = g.play_log[0]
	_ok(res.type == "field_goal" and not res.good and res.outcome == "missed_fg", "an 87-yard try is no good")
	_ok(g.rules.score == [0, 0] and g.poss == 1, "and the ball goes over")
	_near(g.drive.ball_on, 77.0, "at the spot of the kick")
	g.queue_free()

	g = _game(6)
	g.off_team.roster[FC.KICKER].kick_acc = 99
	g._apply_step({"kind": "try", "team": 0})
	_ok(g.drive.is_try and g.offered_specials() == [g.specials["pat"]], "on a try the extra point is offered")
	g.call_play(g.specials["pat"])
	_run(g, 2.0, func() -> bool: return g.state == FootballMatch.State.PRE_SNAP)
	_near(g.drive.ball_on, FC.PAT_SPOT, "the kick is snapped from the 15")
	var clock := g.rules.clock
	_until_next_call(g, 1)
	res = g.play_log[0]
	_ok(res.type == "pat" and res.good and res.outcome == "try_good", "the extra point is good")
	_ok(g.rules.score == [1, 0] and g.poss == 1 and g.arrival == "kickoff", "one point, then a kickoff")
	_near(g.rules.clock, clock, "and no time came off")
	g.queue_free()


## A game with a pass play under way and the ball in the quarterback's hands.
func _live_pass(g: FootballMatch) -> void:
	g.call_play(_play_named(g, "Slants"))
	_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.QB)


func test_interception_return() -> void:
	# Nobody in the way: a pick-six.
	var g := _game(7)
	_live_pass(g)
	_ok(g.phase == FootballMatch.Phase.QB, "a pass play is live")
	var d: Player = g.def_by_role["FS"]
	var start_z := d.position.z
	g._intercept(d)
	_ok(g.returning and g.phase == FootballMatch.Phase.RETURN and g.state == FootballMatch.State.LIVE, "an interception keeps the play alive")
	_ok(g.ball.holder == d and g.carrier == d and g.tacklers() == g.offense, "the offense now has to make the tackle")
	_ok(d.brain is ReturnerBrain and g.user == null, "the computer runs it back for a CPU defense")
	_ok(g.off_by_role["LT"].brain is PursuitBrain and g.def_by_role["MLB"].brain is EscortBrain, "everyone else turns round")
	for o: Player in g.offense:
		o.brain = Brain.new()
		o.position = Vector3(o.position.x, 0.0, -45.0)
	_until_next_call(g, 1)
	var res := g.play_log[0]
	_ok(res.type == "interception" and res.returned and res.how == "td", "he scores (%s)" % res.how)
	_near(res.return_yards, FieldGeo.yards_from_z(start_z), "after a return of the whole way", 0.5)
	_ok(g.rules.score == [0, 6] and res.points == 6, "six for the defense")
	_ok(g.poss == 1 and g.drive.is_try and not g.returning, "who then line up for the try")
	_ok(g.stuck_plays == 0, "and the play ended by itself")
	g.queue_free()

	# Surrounded: brought down, and his team takes over there.
	g = _game(8)
	_live_pass(g)
	d = g.def_by_role["CB1"]
	d.position = g.off_by_role["C"].position + Vector3(1.2, 0.0, -1.5)
	g._intercept(d)
	_until_next_call(g, 1)
	res = g.play_log[0]
	_ok(res.type == "interception" and res.returned and res.how in ["tackle", "oob"], "a returner in traffic is stopped (%s)" % res.how)
	_ok(g.rules.score == [0, 0] and g.poss == 1 and not g.drive.is_try and g.drive.down == 1, "the defense takes over")
	_near(g.drive.ball_on, 100.0 - res.return_end, "where he went down", 0.01)
	_ok(g.arrival == "interception", "and the game knows how they got it")
	g.queue_free()

	# Caught in the end zone and stepped out of it: touchback.
	g = _game(9)
	_live_pass(g)
	d = g.def_by_role["SS"]
	d.position = Vector3(0.0, 0.0, -(FC.GOAL_Z + 4.0))
	g._intercept(d)
	d.brain = Brain.new()
	d.position = Vector3(0.0, 0.0, -(FC.GOAL_Z + FC.END_DEPTH + 0.5))
	_until_next_call(g, 1)
	res = g.play_log[0]
	_ok(res.how == "oob" and res.return_end >= 100.0, "out of the back of the end zone")
	_ok(g.poss == 1 and g.drive.ball_on == GameState.TOUCHBACK and g.arrival == "touchback" and g.rules.score == [0, 0], "is a touchback to the 20")
	g.queue_free()


func test_no_return_on_a_try() -> void:
	var g := _game(10)
	g._apply_step({"kind": "try", "team": 0})
	_live_pass(g)
	_ok(g.state == FootballMatch.State.LIVE, "a two-point try is live")
	g._intercept(g.def_by_role["FS"])
	_ok(g.state != FootballMatch.State.LIVE and not g.returning, "an interception ends a try at once")
	_until_next_call(g, 1)
	_ok(g.play_log[0].outcome == "try_failed" and g.rules.score == [0, 0], "the try fails and nobody scores")
	_ok(g.poss == 1 and g.arrival == "kickoff", "then the kickoff")
	g.queue_free()


func test_defender_control() -> void:
	var me := Scripted.new()
	me.manual = true
	var g := _game(11, null, me)
	_ok(g.def_input == me and g.is_human(me) and g.chase_provider() == me, "the person is on defense")
	g.call_play(_play_named(g, "Slants"))
	g.step(1.0 / 60.0)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_def == null, "the play waits for the defense to call")
	me.call_def = g.user_def_plays[0]
	g.step(1.0 / 60.0)
	me.call_def = null
	_ok(g.state == FootballMatch.State.PRE_SNAP and g.def_play == g.user_def_plays[0], "the teams line up with his call")
	_ok(g.chaser == g.def_by_role["MLB"], "he starts as the middle linebacker")

	# Stepping through the defenders goes left to right and wraps.
	var seen := {}
	var xs: Array[float] = []
	for i in 11:
		me.cycle = 1
		g.step(1.0 / 60.0)
		seen[g.chaser.role] = true
		xs.append(g.chaser.position.x)
	_ok(seen.size() == 11 and g.chaser == g.def_by_role["MLB"], "next-defender visits all eleven and comes back round")
	var rises := 0
	for i in range(1, xs.size()):
		if xs[i] >= xs[i - 1]:
			rises += 1
	_ok(rises == 10 or rises == 9, "in order across the field")
	me.cycle = -1
	g.step(1.0 / 60.0)
	var picked := g.chaser
	_ok(picked != g.def_by_role["MLB"] and g.chase_role == picked.role, "previous-defender goes the other way, and the choice is remembered")

	_run(g, 4.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.time > 0.2)
	_ok(g.state == FootballMatch.State.LIVE and g.chaser == picked and not g.chaser_manual, "at the snap he is still playing his assignment")
	# Take a free defender, so no blocker gets in the way of the check.
	g.chaser = g.def_by_role["FS"]
	var fs := g.chaser
	var from := fs.position
	me.mv = Vector2(1.0, 0.0)
	_run(g, 0.5)
	_ok(g.chaser_manual and fs.position.x > from.x + 1.0, "moving the stick takes him over (%.1f to %.1f)" % [from.x, fs.position.x])
	me.mv = Vector2.ZERO
	_run(g, 0.3)
	_ok(fs.vel.length() < 2.0, "letting go stops him rather than handing him back")
	me.dive = true
	g.step(1.0 / 60.0)
	_ok(fs.lunge_t > 0.0, "the dive button makes him leave his feet")

	me.switch = true
	g.step(1.0 / 60.0)
	if g.state == FootballMatch.State.LIVE:
		_ok(g.chaser != fs and g.chaser == g.nearest_to_ball(g.defense, fs) and not g.chaser_manual, "switch takes the defender nearest the ball, on his assignment")
	_until_next_call(g, 1)
	_ok(g.play_log.size() == 1 and g.stuck_plays == 0, "and the play finishes")
	g.queue_free()

	# A missed dive leaves him on the ground.
	var p := Player.new()
	p.setup(Teams.make_player("MLB", g.rng), "MLB", false, null, false)
	root.add_child(p)
	p.reset_for_play(Vector3.ZERO, 0.0, "idle")
	p.act = Player.Act.FREE
	p.start_lunge(Vector3(0, 0, 1))
	_ok(p.lunge_t > 0.0, "a lunge starts")
	for i in 90:
		p.integrate(1.0 / 60.0)
		if p.act == Player.Act.DOWN:
			break
	_ok(p.act == Player.Act.DOWN and p.position.z > 0.5, "and ends with him on the turf, further on")
	p.start_lunge(Vector3(0, 0, 1))
	_ok(p.lunge_t <= 0.0, "he cannot dive again from the ground")
	p.queue_free()


func test_person_runs_it_back() -> void:
	var me := Scripted.new()
	me.manual = true
	var g := _game(12, null, me)
	me.call_def = g.user_def_plays[0]
	_live_pass(g)
	me.call_def = null
	var d: Player = g.def_by_role["FS"]
	g._intercept(d)
	_ok(g.user == d and g.ball_provider() == me and g.chase_provider() == null, "the person on defense now has the ball carrier")
	_ok(not (d.brain is ReturnerBrain), "and the computer leaves him alone")
	for o: Player in g.offense:
		o.brain = Brain.new()
		o.position = Vector3(o.position.x, 0.0, -45.0)
	var z := d.position.z
	me.mv = Vector2(0.0, -1.0)          # back toward the camera: his way to the goal line
	me.sprint = true
	_run(g, 1.0)
	_ok(d.position.z > z + 4.0, "the stick drives the return (%.1f to %.1f)" % [z, d.position.z])
	_until_next_call(g, 1)
	_ok(g.play_log[0].how == "td" and g.rules.score == [0, 6], "all the way for the score")
	_ok(g.poss == 1 and g.input == me and g.drive.is_try, "and his team has the try")
	g.queue_free()


func test_both_sides_must_call() -> void:
	var a := Scripted.new()
	var b := Scripted.new()
	a.manual = true
	b.manual = true
	var g := _game(13, a, b)
	_run(g, 0.5)
	_ok(g.state == FootballMatch.State.PLAY_CALL, "nothing happens until somebody calls")
	g.call_defense(g.user_def_plays[2])
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_def != null, "the defense can call first")
	g.call_defense(g.user_def_plays[0])
	_ok(g.pending_def == g.user_def_plays[2], "and cannot change its mind")
	g.call_play(g.plays[0])
	_ok(g.state == FootballMatch.State.PRE_SNAP and g.def_play == g.user_def_plays[2] and g.play.name == g.plays[0].name, "once both have called the teams line up")
	_ok(g.user == null or g.user.is_offense, "the offense has its man")
	_ok(g.chaser != null and not g.chaser.is_offense, "and the defense has one too")
	g.queue_free()

	# Practice: no defensive player, so the CPU answers straight away.
	var solo := _scripted(3, "Slants")
	_ok(solo.state == FootballMatch.State.PRE_SNAP and solo.def_play != null and solo.chaser == null, "in practice the CPU defense calls for itself")
	solo.queue_free()


# ------------------------------------------------------------------ defensive designer

func _jobs(over: Dictionary = {}) -> Dictionary:
	var j := {}
	for role: String in FC.DEF_ROLES:
		j[role] = DefAssign.RUSH if role in FC.DL_ROLES else "hook_mid"
	j["CB1"] = "man_X"
	j["CB2"] = "man_Z"
	j["FS"] = "deep_half_left"
	j["SS"] = "deep_half_right"
	for k: String in over:
		j[k] = over[k]
	return j


func test_defense_designer_rules() -> void:
	for n: String in DefFormations.built_in():
		_ok(DefFormations.validate(DefFormations.built_in()[n]).is_empty(), "%s is legal %s" % [n, DefFormations.validate(DefFormations.built_in()[n])])
	var base := DefFormations.base()
	_ok(not DefFormations.validate(_moved(base, {"MLB": Vector2(0.0, 0.2)})).is_empty(), "a defender across the line is offside")
	_ok(not DefFormations.validate(_moved(base, {"FS": Vector2(0.0, 30.0)})).is_empty(), "too deep is refused")
	_ok(not DefFormations.validate(_moved(base, {"CB1": Vector2(-26.0, 5.0)})).is_empty(), "out by the sideline is refused")
	_ok(not DefFormations.validate(_moved(base, {"SS": base["FS"]})).is_empty(), "two men on one spot is refused")
	var short := base.duplicate()
	short.erase("WLB")
	_ok(not DefFormations.validate(short).is_empty(), "ten men is refused")
	var s := DefFormations.snap("FS", Vector2(40.0, -3.0))
	_ok(absf(s.x) <= DefFormations.MAX_X + 0.01 and s.y >= DefFormations.MIN_Y - 0.01 and DefFormations.validate(_moved(base, {"FS": s})).is_empty(), "dragging snaps back onto the field")

	_ok(DefAssign.ids().size() >= 16 and DefAssign.ids().has(DefAssign.RUSH), "there is a list of jobs to pick from")
	for id: String in DefAssign.ids():
		_ok(DefAssign.is_valid(id) and DefAssign.label(id) != "" and not DefAssign.build(id).is_empty(), "%s can be built" % id)
	_ok(DefAssign.man_target("man_RB") == "RB" and DefAssign.man_target("flat_left") == "", "man jobs name their man")
	_ok(not DefAssign.is_valid("spy_qb"), "unknown jobs are refused")

	_ok(CustomPlaybook.check_def_play(base, _jobs()).is_empty(), "a full set of jobs is legal")
	_ok(not CustomPlaybook.check_def_play(base, _jobs({"MLB": ""})).is_empty(), "every defender needs a job")
	_ok(not CustomPlaybook.check_def_play(base, _jobs({"MLB": "spy_qb"})).is_empty(), "and one this version knows")

	var p := DefensePlaybook.custom("Mine", "4-3 Base", base, _jobs())
	_ok(p.name == "Mine" and p.formation == "4-3 Base" and p.assign.size() == 11 and p.blurb != "", "a custom call is built with a summary (%s)" % p.blurb)
	_ok(p.align.has("CB1") and p.align["CB1"]["over"] == "X" and not p.align.has("MLB"), "man defenders line up over their man")
	# Against a formation the built-in calls have never seen.
	var off := OffensePlaybook.custom_pass("T", "Trips", _trips(), _routes())
	var where := p.resolve(off)
	_near((where["CB1"] as Vector2).x, (_trips()["X"] as Vector2).x, "wherever he lines up", 1.0)
	_ok(where.size() == 11, "and everyone has a spot")


func test_defense_round_trip() -> void:
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	book.load_file()
	var mine := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0), "SS": Vector2(6.0, 5.0)})
	_ok(book.save_def_formation("Big Nickel", mine) == "", "saves a defensive formation")
	_ok(book.save_def_formation("big nickel", mine) != "", "a second one with the same name is refused")
	_ok(book.save_def_formation("Prevent", mine) != "", "built-in formation names are refused")
	_ok(book.save_def_formation("Bad", _moved(mine, {"MLB": Vector2(0.0, 0.1)})) != "", "an illegal one is refused")
	_ok(book.save_def_play("Robber", "Big Nickel", mine, _jobs({"SS": "hook_mid"})) == "", "saves a defensive play")
	_ok(book.save_def_play("Cover 3", "Big Nickel", mine, _jobs()) != "", "built-in play names are refused")
	_ok(book.save_def_play("Half", "Big Nickel", mine, _jobs({"WLB": ""})) != "", "an unfinished one is refused")
	_ok(book.save_formation("Big Nickel", _trips()) == "", "offense and defense keep separate names")

	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty(), "loads without complaint %s" % [again.problems])
	_ok(again.def_formations.size() == 1 and again.def_plays.size() == 1 and again.formations.size() == 1, "everything comes back")
	var p := again.def_play_data()[0]
	_ok(p.name == "Robber" and p.formation == "Big Nickel", "as a play")
	_ok(p.assign["DE1"]["type"] == "rush" and p.assign["CB1"]["type"] == "man" and p.assign["SS"]["type"] == "zone", "with its jobs")
	_ok((p.positions["FS"] as Vector2).is_equal_approx(Vector2(0.0, 18.0)), "and its formation")
	_ok(again.save_def_play("Robber 2", "Big Nickel", mine, _jobs(), "Robber") == "", "it can be renamed")
	_ok(again.def_plays.size() == 1 and again.def_plays[0]["name"] == "Robber 2", "without leaving a copy")
	_ok(again.remove(again.def_formations, "Big Nickel") == "" and again.def_play_data().size() == 1, "deleting the formation keeps its plays")
	_ok(again.remove(again.def_plays, "Robber 2") == "" and again.def_play_data().is_empty(), "and a play can be deleted")
	_remove_playbook(path)


func test_old_playbook_still_loads() -> void:
	var path := _temp_playbook()
	var trips := {}
	for role: String in _trips():
		var v: Vector2 = _trips()[role]
		trips[role] = [v.x, v.y]
	var old := {"version": 1, "formations": [{"name": "Trips", "positions": trips}],
		"plays": [{"name": "Old Pass", "formation": "Trips", "positions": trips, "routes": _routes()}]}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var book := CustomPlaybook.new(path)
	book.load_file()
	_ok(book.problems.is_empty(), "a file from before defensive plays loads cleanly %s" % [book.problems])
	_ok(book.formations.size() == 1 and book.plays.size() == 1 and book.def_plays.is_empty(), "with its offense and no defense")
	_ok(book.save_def_play("Mine", "4-3 Base", DefFormations.base(), _jobs()) == "", "a defensive play can be added to it")
	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty() and again.plays.size() == 1 and again.def_plays.size() == 1, "and both kinds are there next time")
	_remove_playbook(path)


func test_every_defensive_call_can_be_played() -> void:
	var calls := DefensePlaybook.for_people()
	_ok(calls.size() >= 7, "a person has at least seven calls to choose from")
	var names := {}
	for c: DefPlayData in calls:
		names[c.name] = true
		_ok(c.assign.size() == 11 and DefFormations.validate(c.positions).is_empty(), "%s is a full, legal defense" % c.name)
	_ok(names.size() == calls.size(), "with no two named alike")
	# One of every job, in two custom calls, plus the extra built-ins.
	var ids := DefAssign.ids()
	var a := {}
	var b := {}
	for i in FC.DEF_ROLES.size():
		a[FC.DEF_ROLES[i]] = ids[i % ids.size()]
		b[FC.DEF_ROLES[i]] = ids[(i + 11) % ids.size()]
	calls.append(DefensePlaybook.custom("All A", "Prevent", DefFormations.prevent(), a))
	calls.append(DefensePlaybook.custom("All B", "4-3 Pressure", DefFormations.pressure(), b))
	var n := 0
	for c: DefPlayData in calls:
		if c.name in ["Cover 2", "Cover 3", "Cover 1 Man", "Man Blitz"]:
			continue        # the CPU's calls: every other test plays against them
		for play_name: String in ["Slants", "Outside Toss"]:
			var g := _game(20 + n)
			n += 1
			g.controllers[1].queue_free()
			var me := Scripted.new()
			me.call_def = c
			g.controllers[1] = me
			g.def_input = me
			g.add_child(me)
			g.call_play(_play_named(g, play_name))
			_until_next_call(g, 1)
			_ok(g.play_log.size() == 1 and g.stuck_plays == 0, "%s against %s plays to a finish" % [play_name, c.name])
			g.queue_free()


func test_button_names() -> void:
	_ok(Glyphs.is_sony("PS5 Controller") and Glyphs.is_sony("Sony DualSense Wireless Controller") and Glyphs.is_sony("PS4 Controller"), "PlayStation pads are recognised by name")
	_ok(Glyphs.is_sony("Some Pad", {"vendor_id": 0x054C}), "or by who made them")
	_ok(not Glyphs.is_sony("Xbox Series Controller") and not Glyphs.is_sony("Xbox 360 Controller", {"vendor_id": 0x045E}) and not Glyphs.is_sony(""), "Xbox pads and unknown pads are not")
	_ok(Glyphs.style_for(InputSetup.DEV_KEYBOARD) == Glyphs.Style.KEYBOARD, "the keyboard is the keyboard")
	for control: String in Glyphs.NAMES:
		for style: int in [Glyphs.Style.KEYBOARD, Glyphs.Style.XBOX, Glyphs.Style.PLAYSTATION]:
			_ok(Glyphs.label(control, style) != "", "%s has a name on %s" % [control, Glyphs.style_name(style)])
	_ok(Glyphs.label("south", Glyphs.Style.XBOX) != Glyphs.label("south", Glyphs.Style.PLAYSTATION), "the two pads name their buttons differently")
	var seen := {}
	for i in 5:
		seen[Glyphs.receiver(i, Glyphs.Style.PLAYSTATION)] = true
	_ok(seen.size() == 5, "five receivers get five different PlayStation buttons")

	# Each player's actions listen to that player's device only.
	InputSetup.ensure()
	_ok(InputSetup.bind_player(1, InputSetup.DEV_KEYBOARD) == "p1_", "player 1 gets his own set of controls")
	InputSetup.bind_player(2, 1)
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	press.device = 1
	_ok(press.is_action("p2_snap") and not press.is_action("p1_snap"), "pad 2's button belongs to player 2 only")
	press.device = 0
	_ok(not press.is_action("p2_snap") and not press.is_action("p1_snap"), "another pad's button belongs to neither")
	_ok(press.is_action("ui_accept"), "though any pad can work the menus")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	_ok(key.is_action("p1_snap") and not key.is_action("p2_snap"), "and the keyboard belongs to player 1 only")
	InputSetup.bind_player(1, InputSetup.DEV_ANY)
	press.device = 3
	_ok(press.is_action("p1_snap") and key.is_action("p1_snap"), "a single player can use anything")


func test_teams_are_complete() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var teams := Teams.both(rng)
	_ok(teams.size() == 2 and teams[0].abbr != teams[1].abbr, "two different teams")
	for t: TeamData in teams:
		for role: String in FC.OFF_ROLES + FC.DEF_ROLES + [FC.KICKER]:
			_ok(t.roster.has(role), "%s have a %s" % [t.abbr, role])
		var numbers := {}
		for role: String in t.roster:
			numbers[t.roster[role].number] = true
		_ok(numbers.size() == t.roster.size(), "%s have no shared shirt numbers" % t.abbr)
		_ok(t.roster[FC.KICKER].kick_power >= 60 and t.roster[FC.KICKER].kick_acc >= 60, "%s kicker can kick" % t.abbr)
	# The extra players must not disturb the seeded practice teams.
	var a := RandomNumberGenerator.new()
	a.seed = 9
	var one := Teams.offense_team(a)
	var after := a.randi()
	a.seed = 9
	var two := Teams.offense_team(a)
	_ok(one.roster["QB"].full_name == two.roster["QB"].full_name and one.roster[FC.KICKER].full_name == two.roster[FC.KICKER].full_name and after == a.randi(), "the same seed gives the same team")
