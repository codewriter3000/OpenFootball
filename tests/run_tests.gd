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
		"test_first_contact", "test_catch_and_ball_play_odds", "test_contact_is_felt", "test_catch_types", "test_catch_plan", "test_catch_edges",
		"test_pocket_steps_and_sidestep", "test_tackle_styles", "test_strafe",
		"test_defender_plays_the_ball", "test_scramble_contain", "test_tampa_2",
		"test_hitch_and_snag", "test_pass_hold_and_flick",
		"test_deep_zone_breaks_on_the_ball",
		"test_defender_cuts_off_the_ball", "test_break_up_animation",
		"test_gaps_and_techniques", "test_only_the_furthest_rusher_is_free", "test_slides_and_fan",
		"test_line_calls", "test_hot_routes", "test_calls_are_refused", "test_tom_chips_the_edge",
		"test_naked_and_boot", "test_reading_quarterback", "test_line_menu", "test_saved_play_keeps_its_name",
		"test_uniform_pattern", "test_overtime_options", "test_schedules", "test_schedule_edits",
		"test_standings_and_tiebreakers", "test_seeding_rules", "test_brackets", "test_conference_playoffs",
		"test_snake_draft", "test_depth_chart", "test_quick_sim", "test_aging", "test_alignment_edits",
		"test_franchise_round_trip",
		"test_conference_schedules",
		"test_shared_brackets",
		"test_rescue",
		"test_repertoire", "test_vertical_hook", "test_speed_groups", "test_old_speeds_are_updated",
		"test_one_side_of_the_ball", "test_turn_delay", "test_footwork",
		"test_base_defenses", "test_scheme_fits_the_roster", "test_scheme_in_a_league", "test_old_skills_are_worked_out",
		"test_route_running_and_man_coverage", "test_zone_coverage", "test_ratings_shown", "test_rating_labels_fit",
		"test_flipping_plays", "test_flip_at_the_line", "test_every_block_finds_a_man", "test_every_scheme_is_legal",
		"test_double_teams", "test_pullers_arrive", "test_handoff_options", "test_pitch_options", "test_rpos",
		"test_reading_the_end", "test_keep_button", "test_motion_rules", "test_motion_at_the_line", "test_defense_answers_motion",
		"test_runs_round_trip", "test_version_two_playbook", "test_run_editor", "test_computer_calls_options",
		"test_v3_fixture_loads", "test_clash_fixture_loads_today", "test_legacy_resolve_is_unchanged",
		"test_v3_franchise_fixture_loads", "test_fixture_tests_need_their_files",
		"test_checker_sees_what_is_left_out", "test_fixtures_are_never_written_to_the_saves",
		"test_play_telemetry", "test_contact_and_the_box", "test_sim_report",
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

	func felt_contact(strength: float) -> void:
		felt.append(strength)

	# Defense, and the calls in a full game.
	var manual := false
	var confirm := false
	var cycle := 0
	var switch := false
	var tackle: int = FC.TACKLE_NONE
	var shed := false
	var on_ball: int = FC.PLAY_NONE
	var strafe := false
	var flicked := Vector2.ZERO
	var pocket := Vector2.ZERO
	var catch_as: int = FC.CATCH_NONE
	var felt: Array[float] = []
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

	func tackle_pressed() -> int:
		var out := tackle
		tackle = FC.TACKLE_NONE
		return out

	func shed_pressed() -> bool:
		return shed

	func ball_play_held() -> int:
		return on_ball

	func strafe_held() -> bool:
		return strafe

	func flick() -> Vector2:
		var out := flicked
		flicked = Vector2.ZERO
		return out

	func pocket_vector() -> Vector2:
		return pocket

	func catch_pressed() -> int:
		var out := catch_as
		catch_as = FC.CATCH_NONE
		return out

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
	_ok(off.size() == 23, "fifteen plays and eight options (%d)" % off.size())
	for p: PlayData in off:
		var errs := p.validate()
		_ok(errs.is_empty(), "%s is legal %s" % [p.name, errs])
	var def := DefensePlaybook.all()
	_ok(def.size() == 7 and def[0].name == "Cover 2", "seven defensive calls for the computer, Cover 2 first")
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
	"corner", "skinny_post", "fat_post", "hitch", "snag",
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
	var inside := COMMON_ROUTES + ["wheel", "flat", "bubble"]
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
	_ok(fs.vel.length() < 2.0, "letting go stops him rather than handing him back (%.2f)" % fs.vel.length())
	me.tackle = FC.TACKLE_AGGRESSIVE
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


# ------------------------------------------------------------------ catch point

func _pair(seed_value: int) -> Array[Player]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var team := Teams.offense_team(rng)
	var dteam := Teams.defense_team(rng)
	var r := Player.new()
	r.setup(team.roster["X"], "X", true, team, false)
	r.act = Player.Act.FREE
	var cb := Player.new()
	cb.setup(dteam.roster["CB1"], "CB1", false, dteam, false)
	cb.act = Player.Act.FREE
	var out: Array[Player] = [r, cb]
	return out


func test_first_contact() -> void:
	var pair := _pair(3)
	var r := pair[0]
	var cb := pair[1]
	var way := Vector3(0, 0, -1)         # the ball is flying toward -Z
	var h_r := CatchResolver.hands(r, true)
	var h_d := CatchResolver.hands(cb, false)
	_ok(h_d < h_r, "the man it was thrown to reaches further than a defender")

	# A defender standing in front of the receiver, on the ball's path.
	r.position = Vector3(0, 0, -0.5)
	cb.position = Vector3(0, 0, 0.5)
	var ball := Vector3(0, 1.6, 1.0)
	_ok(CatchResolver.can_touch(cb, ball, h_d) and not CatchResolver.can_touch(r, ball, h_r), "the ball reaches the man in front first")
	cb.position = Vector3(0, 0, -1.6)
	_ok(not CatchResolver.can_touch(cb, ball, h_d), "and a man behind the receiver cannot reach it yet")
	ball = Vector3(0, 1.6, 0.35)
	_ok(CatchResolver.can_touch(r, ball, h_r) and not CatchResolver.can_touch(cb, ball, h_d), "so the receiver gets to it before the man behind him")

	# Both within reach on the same tick: the one further up its path was first.
	r.position = Vector3(0, 0, -0.5)
	cb.position = Vector3(0, 0, -0.2)
	ball = Vector3(0, 1.6, 0.3)
	_ok(CatchResolver.can_touch(r, ball, h_r) and CatchResolver.can_touch(cb, ball, h_d), "both can reach it")
	_ok(CatchResolver.arrival_key(cb, ball, way, h_d) < CatchResolver.arrival_key(r, ball, way, h_r), "the nearer man up the path touched it first")
	# A receiver going up for it meets the ball before that same defender.
	var h_a := CatchResolver.hands(r, true, true)
	_ok(CatchResolver.arrival_key(r, ball, way, h_a) < CatchResolver.arrival_key(cb, ball, way, h_d), "unless the receiver attacks the ball")

	# Height: a ball over his head is out of reach until he jumps.
	cb.position = Vector3(0, 0, 0.5)
	ball = Vector3(0, 2.9, 0.6)
	_ok(not CatchResolver.can_touch(cb, ball, h_d), "a ball at 2.9 yards is over a standing man")
	cb.jump_t = 0.3
	_ok(CatchResolver.can_touch(cb, ball, CatchResolver.hands(cb, false)), "and within reach of one who has jumped")
	cb.jump_t = 0.0

	# Coming down untouched: whoever is clearly nearer plays it first.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var spot := Vector3(0, 1.45, 0)
	var covered: Array[Player] = [cb]
	r.position = Vector3(1.2, 0, 0)
	cb.position = Vector3(0.2, 0, 0)
	var n := 1500
	var first_def := 0
	var picks := 0
	var catches := 0
	for i in n:
		var out := CatchResolver.at_arrival(r, spot, covered, rng)
		if out["first"] == cb:
			first_def += 1
		if out["result"] == "interception":
			picks += 1
		elif out["result"] == "catch":
			catches += 1
	_ok(first_def == n, "a defender nearer the ball has the first play on it")
	_ok(picks > catches * 0.3, "and comes up with it often (%d picks, %d catches)" % [picks, catches])
	var swapped := 0
	var swapped_picks := 0
	r.position = Vector3(0.2, 0, 0)
	cb.position = Vector3(1.2, 0, 0)
	for i in n:
		var out := CatchResolver.at_arrival(r, spot, covered, rng)
		if out["first"] == r:
			swapped += 1
		if out["result"] == "interception":
			swapped_picks += 1
	_ok(swapped == n and swapped_picks < picks * 0.5, "the other way round the receiver plays it first, and is rarely picked (%d vs %d)" % [swapped_picks, picks])
	r.position = Vector3(1.2, 0, 0)
	cb.position = Vector3(0.2, 0, 0)
	_ok(CatchResolver.at_arrival(r, spot, covered, rng, FC.CATCH_NONE, {}, true)["first"] == r, "a receiver who got his hands to it first keeps the first play")
	var played := {cb: true}
	_ok(CatchResolver.at_arrival(r, spot, covered, rng, FC.CATCH_NONE, played)["first"] == r, "a defender who has had his go does not get another")
	r.free()
	cb.free()


func test_catch_and_ball_play_odds() -> void:
	var pair := _pair(6)
	var r := pair[0]
	var cb := pair[1]
	var none := CatchResolver.receiver_chance(r, 0.3, 0.0)
	var crowd := CatchResolver.receiver_chance(r, 0.3, 0.4)
	_ok(crowd < none, "a crowd makes any catch harder")
	_ok(CatchResolver.receiver_chance(r, 0.3, 0.4, FC.CATCH_AGGRESSIVE) > crowd, "going up for it is better in a crowd")
	_ok(CatchResolver.receiver_chance(r, 0.3, 0.0, FC.CATCH_AGGRESSIVE) < none, "and worse than a plain catch when open")
	_ok(CatchResolver.receiver_chance(r, 0.3, 0.4, FC.CATCH_RAC) < crowd, "catching on the run is worse in a crowd")
	_near(CatchResolver.receiver_chance(r, 0.3, 0.0, FC.CATCH_RAC), none, "and costs nothing in space")
	_ok(CatchResolver.receiver_chance(r, 0.3, 0.4, FC.CATCH_POSSESSION) > crowd, "a possession catch is the surest in a crowd")
	_ok(CatchResolver.receiver_chance(r, 1.5, 0.0, FC.CATCH_POSSESSION) > CatchResolver.receiver_chance(r, 1.5, 0.0), "and when he has to stretch")

	# What a defender does with a ball that reaches him.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var n := 3000
	var tally := func(style: int, contested: bool) -> Dictionary:
		cb.ball_play = style
		var t := {"interception": 0, "deflect": 0, "": 0}
		for i in n:
			t[CatchResolver.in_flight(cb, rng, contested)] += 1
		return t
	var plain: Dictionary = tally.call(FC.PLAY_NONE, false)
	var going: Dictionary = tally.call(FC.PLAY_INT, false)
	var swat: Dictionary = tally.call(FC.PLAY_SWAT, false)
	var man: Dictionary = tally.call(FC.PLAY_RECEIVER, false)
	var fought: Dictionary = tally.call(FC.PLAY_NONE, true)
	_ok(going["interception"] > plain["interception"] * 1.3, "going for the interception gets more of them (%d vs %d)" % [going["interception"], plain["interception"]])
	_ok(going["deflect"] < plain["deflect"], "and knocks fewer down")
	_ok(swat["interception"] == 0 and swat["deflect"] > plain["deflect"] * 1.4, "a swat never catches it but nearly always knocks it down (%d)" % swat["deflect"])
	_ok(man[""] == n, "playing the receiver leaves the ball alone")
	_ok(fought["interception"] < plain["interception"] and fought["deflect"] < plain["deflect"], "with the receiver fighting for it the defender makes fewer plays")

	# Pressure: a man waiting to hit the receiver is not contesting the catch.
	var spot := Vector3(0, 1.45, 0)
	var covered: Array[Player] = [cb]
	cb.position = Vector3(0.6, 0, 0)
	cb.ball_play = FC.PLAY_NONE
	var base := CatchResolver.pressure(spot, covered)
	cb.ball_play = FC.PLAY_SWAT
	_ok(CatchResolver.pressure(spot, covered) > base and base > 0.0, "a swat puts more in the receiver's way")
	cb.ball_play = FC.PLAY_INT
	_ok(CatchResolver.pressure(spot, covered) < base, "going for the ball puts less")
	cb.ball_play = FC.PLAY_RECEIVER
	_near(CatchResolver.pressure(spot, covered), 0.0, "and waiting for the hit puts none")
	r.free()
	cb.free()


## A pass on its way to an uncovered receiver, with the catch type called.
## Tries a few seeds, since even an open man drops one now and then.
func _thrown_and_caught(style: int, power: float, press_at: float = 0.3) -> FootballMatch:
	for s in 6:
		var g := _scripted(60 + s, "Four Verticals")
		var inp := g.input as Scripted
		_freeze_defense(g)
		_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
		_run(g, 1.2)
		inp.throw = {"index": 0, "power": power}
		_run(g, 0.2, func() -> bool: return g.phase == FootballMatch.Phase.AIR)
		g.set_meta("jumped", false)
		g.set_meta("speed_in", 0.0)
		g.set_meta("dived", false)
		_run(g, 8.0, func() -> bool:
			var r: Player = g.receivers[0]
			# Called on time: with the ball about a third of a second away.
			if g.phase == FootballMatch.Phase.AIR and g.catch_style == FC.CATCH_NONE and r.grab.eta <= press_at:
				inp.catch_as = style
			if r.jump_t > 0.0:
				g.set_meta("jumped", true)
			if r.dive_t > 0.0:
				g.set_meta("dived", true)
			if g.phase == FootballMatch.Phase.AIR:
				g.set_meta("speed_in", r.vel.length())
			return g.pass_caught or g.state != FootballMatch.State.LIVE)
		# A throw he had to lay out for is a different catch: try another.
		if g.pass_caught and not g.get_meta("dived"):
			return g
		g.queue_free()
	return null


## The person steering a player is told, once, when he meets somebody.
func test_contact_is_felt() -> void:
	var g := _scripted(61, "Four Verticals")
	var inp := g.input as Scripted
	inp.manual = true
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.2)
	var d: Player = g.def_by_role["FS"]
	d.position = g.qb.position + Vector3(3, 0, 0)
	d.act = Player.Act.FREE
	d.tackle_cd = 9.0                # so that this is a bump and not a tackle
	inp.felt.clear()
	g._feel_contact(g.user, inp)
	_ok(inp.felt.is_empty(), "nobody near him, nothing felt")
	d.position = g.qb.position + Vector3(0.6, 0, 0)
	d.vel = Vector3(-6, 0, 0)
	for i in 5:
		g._feel_contact(g.user, inp)
	_ok(inp.felt.size() == 1, "a man running into him is felt once, not every tick (%d)" % inp.felt.size())
	d.position = g.qb.position + Vector3(3, 0, 0)
	g._feel_contact(g.user, inp)
	g.time += 1.0
	d.position = g.qb.position + Vector3(0.6, 0, 0)
	d.vel = Vector3.ZERO
	g._feel_contact(g.user, inp)
	_ok(inp.felt.size() == 2 and inp.felt[1] < inp.felt[0], "and again when they meet again, softer at a walk")
	inp.felt.clear()
	d.tackle_cd = 0.0
	g._check_tackles()
	_ok(not inp.felt.is_empty() and inp.felt[0] > 0.5, "a tackle is felt harder than a bump")
	inp.felt.clear()
	inp.manual = false
	g._felt.clear()
	d.position = g.qb.position + Vector3(0.6, 0, 0)
	g._feel_contact(g.qb, inp)
	_ok(inp.felt.is_empty(), "the computer is not told")
	g.queue_free()


func test_catch_types() -> void:
	var g := _thrown_and_caught(FC.CATCH_NONE, 0.7)
	_ok(g != null, "an open receiver catches a touch pass")
	if g == null:
		return
	var r: Player = g.receivers[0]
	_ok(g.pass_style == FC.TOUCH and g.catch_style == FC.CATCH_NONE, "with no button it is a plain catch")
	_ok(g.phase == FootballMatch.Phase.CARRIER and g.user == r and r.securing(), "which he has to put away before he runs with it")
	# The step it costs him comes off as he gathers the ball in, not all at once.
	var inp := g.input as Scripted
	inp.mv = Vector2(0, 1)
	inp.sprint = true
	var slowest := 9.0
	for i in 18:
		g.step(1.0 / 60.0)
		slowest = minf(slowest, r.vel.length() / maxf(g.get_meta("speed_in"), 0.1))
	var plain_kept := slowest
	_ok(plain_kept < 0.85, "which costs him a step (kept %.2f of his speed)" % plain_kept)
	g.queue_free()

	g = _thrown_and_caught(FC.CATCH_RAC, 0.7)
	r = g.receivers[0]
	_ok(g.catch_style == FC.CATCH_RAC and g.catch_grade == CatchState.Grade.PERFECT, "a catch on the run, called on time")
	_ok(g.catch_grace <= 0.0 and g.phase == FootballMatch.Phase.CARRIER, "lets him make a move at once")
	inp = g.input as Scripted
	inp.mv = Vector2(0, 1)
	inp.sprint = true
	slowest = 9.0
	for i in 18:
		g.step(1.0 / 60.0)
		slowest = minf(slowest, r.vel.length() / maxf(g.get_meta("speed_in"), 0.1))
	var rac_kept := slowest
	_ok(rac_kept > 0.95 and rac_kept > plain_kept, "and keeps his speed (%.2f)" % rac_kept)
	g.queue_free()

	# The same catch called as soon as the ball is thrown is worth much less.
	g = _thrown_and_caught(FC.CATCH_RAC, 0.7, 9.0)
	if g != null:
		_ok(g.catch_grade == CatchState.Grade.EARLY and g.catch_grace > 0.1, "called far too early, it is nearly an ordinary catch")
		g.queue_free()

	g = _thrown_and_caught(FC.CATCH_AGGRESSIVE, 0.2)
	r = g.receivers[0]
	_ok(g.pass_style == FC.LOB and g.get_meta("jumped"), "an aggressive catch sends him up for the ball")
	_ok(g.catch_grace > 0.3 and g.state == FootballMatch.State.LIVE, "and he cannot make a move as he comes down")
	_run(g, Player.JUMP_TIME + 0.05, func() -> bool: return r.jump_t <= 0.0)
	_run(g, 0.03)
	var high_kept: float = r.vel.length() / maxf(g.get_meta("speed_in"), 0.1)
	_ok(high_kept < 0.5 and g.state == FootballMatch.State.LIVE, "he lands flat-footed, but still on his feet (%.2f)" % high_kept)
	g.queue_free()

	g = _thrown_and_caught(FC.CATCH_POSSESSION, 0.7)
	r = g.receivers[0]
	_ok(g.state != FootballMatch.State.LIVE and r.act == Player.Act.DOWN, "a possession catch puts him on the ground with it")
	_ok(g.last_result.type == "complete" and g.last_result.gain > 5.0, "for a completion where he caught it (%.1f)" % g.last_result.gain)
	g.queue_free()


## The catch model's own rules: timing, reach by bearing, which catch the
## ball's flight asks for, and what ratings change.
func test_catch_plan() -> void:
	_ok(CatchPlan.grade(0.75) == CatchState.Grade.EARLY and CatchPlan.grade(0.5) == CatchState.Grade.GOOD
		and CatchPlan.grade(0.3) == CatchState.Grade.PERFECT and CatchPlan.grade(0.15) == CatchState.Grade.GOOD
		and CatchPlan.grade(0.04) == CatchState.Grade.LATE, "a catch call is early, good, perfect, good, then late")
	var g := _scripted(61, "Four Verticals")
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	var r: Player = g.receivers[0]
	r.heading = 0.0
	r.vel = Vector3.ZERO
	var good := CatchResolver.receiver_chance(r, 0.6, 0.1, FC.CATCH_POSSESSION, CatchState.Grade.GOOD)
	var perfect := CatchResolver.receiver_chance(r, 0.6, 0.1, FC.CATCH_POSSESSION, CatchState.Grade.PERFECT)
	var early := CatchResolver.receiver_chance(r, 0.6, 0.1, FC.CATCH_POSSESSION, CatchState.Grade.EARLY)
	var plain := CatchResolver.receiver_chance(r, 0.6, 0.1)
	_ok(perfect > good and good > early and early > plain, "timing scales what a possession catch is worth (%.3f, %.3f, %.3f, plain %.3f)" % [perfect, good, early, plain])

	# Reach depends on where the ball is: all of it in front, little behind.
	var ahead := r.position + r.forward() * 0.8 + Vector3(0, 1.4, 0)
	var behind := r.position - r.forward() * 0.8 + Vector3(0, 1.4, 0)
	_ok(CatchResolver.hands(r, true, false, ahead) > CatchResolver.hands(r, true, false, behind) * 1.8, "he reaches further in front of him than behind")
	_ok(CatchResolver.touches(r.position, r.forward(), CatchResolver.HANDS, 2.6, ahead)
		and not CatchResolver.touches(r.position, r.forward(), CatchResolver.HANDS, 2.6, behind), "a ball a step behind his back is not in his hands")

	# The catch the flight asks for.
	var st := CatchState.new()
	var kinds := {}
	var cases := [
		["hands", Vector3(0, 1.4, -0.8), Vector3(0, 0, 20), Vector3.ZERO, false, 0.0],
		["high", Vector3(0, 2.3, -0.6), Vector3(0, 0, 20), Vector3.ZERO, false, 0.0],
		["low", Vector3(0, 0.5, -0.6), Vector3(0, 0, 20), Vector3.ZERO, false, 0.0],
		["side", Vector3(0.66, 1.4, -0.4), Vector3(0, 0, 20), Vector3.ZERO, false, 0.0],
		["one_hand", Vector3(1.15, 1.6, -0.3), Vector3(0, 0, 20), Vector3.ZERO, false, 0.0],
		["shoulder", Vector3(0.1, 1.7, 0.3), Vector3(0, -4, -15), Vector3(0, 0, -8), false, 0.0],
		["jump", Vector3(0, 2.8, -0.6), Vector3(0, -6, 12), Vector3.ZERO, true, 0.0],
		["dive", Vector3(0, 0.9, -1.5), Vector3(0, -6, 12), Vector3.ZERO, false, 1.7],
	]
	for c: Array in cases:
		st.clear()
		st.rel = c[1]
		st.at = r.position + (c[1] as Vector3)
		st.vel = c[2]
		st.miss = c[5]
		r.vel = c[3]
		st.kind = CatchPlan.kind_for(r, st, c[4])
		kinds[c[0]] = st.kind_name()
		_ok(st.kind_name() == c[0], "a ball like that is a %s catch (got %s)" % [c[0], st.kind_name()])
	r.vel = Vector3.ZERO

	# Hands: the better they are, the sooner the ball is put away, the less
	# often it is bobbled, and the harder it is to knock out.
	var d: Player = g.def_by_role["FS"]
	var was := r.data.catching
	r.data.catching = 60
	var poor := [CatchPlan.secure_for(CatchState.Kind.HANDS, 60, FC.CATCH_NONE, CatchState.Grade.NONE),
		CatchResolver.bobble_band(r, 0.1), CatchResolver.jar_chance(r, d, FC.CATCH_NONE, false), CatchResolver.receiver_chance(r, 0.6, 0.1)]
	r.data.catching = 96
	var sure := [CatchPlan.secure_for(CatchState.Kind.HANDS, 96, FC.CATCH_NONE, CatchState.Grade.NONE),
		CatchResolver.bobble_band(r, 0.1), CatchResolver.jar_chance(r, d, FC.CATCH_NONE, false), CatchResolver.receiver_chance(r, 0.6, 0.1)]
	r.data.catching = was
	_ok(poor[0] > sure[0] * 1.5, "good hands put it away sooner (%.2fs against %.2fs)" % [sure[0], poor[0]])
	_ok(poor[1] > sure[1], "bobble it less (%.3f against %.3f)" % [sure[1], poor[1]])
	_ok(poor[2] > sure[2], "are harder to jar it out of (%.3f against %.3f)" % [sure[2], poor[2]])
	_ok(sure[3] > poor[3], "and catch more (%.2f against %.2f)" % [sure[3], poor[3]])
	_ok(CatchPlan.secure_for(CatchState.Kind.HANDS, 80, FC.CATCH_NONE, CatchState.Grade.PERFECT)
		< CatchPlan.secure_for(CatchState.Kind.HANDS, 80, FC.CATCH_NONE, CatchState.Grade.EARLY), "a catch called on time is put away sooner too")
	_ok(CatchResolver.jar_chance(r, d, FC.CATCH_NONE, true) > CatchResolver.jar_chance(r, d, FC.CATCH_NONE, false), "a big hit jars more loose than a wrap")
	_ok(CatchResolver.jar_chance(r, d, FC.CATCH_POSSESSION, true) < CatchResolver.jar_chance(r, d, FC.CATCH_RAC, true), "and a possession catch is the hardest to knock out")
	g.queue_free()


## The edges of the catch model: the sideline, a ball he has to lay out for,
## the secure window, and the same seed giving the same play.
func test_catch_edges() -> void:
	var g := _scripted(61, "Four Verticals")
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	var r: Player = g.receivers[0]
	r.position = Vector3(0, 0, -20)
	r.vel = Vector3(8, 0, 0)
	var mid := CatchResolver.feet_in(r, FC.CATCH_NONE, CatchState.Grade.NONE)
	_ok(not mid["out"] and not mid["tap"], "in the middle of the field his feet are no question")
	r.position = Vector3(FC.HALF_WIDTH - 0.8, 0, -20)
	var poss := CatchResolver.feet_in(r, FC.CATCH_POSSESSION, CatchState.Grade.PERFECT)
	var rac := CatchResolver.feet_in(r, FC.CATCH_RAC, CatchState.Grade.EARLY)
	_ok(poss["tap"] and not poss["out"], "running out of bounds a step from the sideline, he has to get them down")
	_ok(float(poss["chance"]) > float(rac["chance"]) + 0.3, "a possession catch called on time does it far more often than a badly timed catch on the run (%.2f against %.2f)" % [poss["chance"], rac["chance"]])
	r.vel = Vector3(-8, 0, 0)
	_ok(not CatchResolver.feet_in(r, FC.CATCH_NONE, CatchState.Grade.NONE)["tap"], "coming back in from there he has no trouble")
	r.position = Vector3(FC.HALF_WIDTH + 0.3, 0, -20)
	_ok(CatchResolver.feet_in(r, FC.CATCH_NONE, CatchState.Grade.NONE)["out"], "and a man already out of bounds cannot catch it at all")
	g.queue_free()

	# A catch out of bounds is no catch.
	g = _scripted(61, "Four Verticals")
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	r = g.receivers[0]
	g.ball.throw_pass(g.qb.position + Vector3(0, 1.8, 0), r.position + Vector3(0, 1.4, 0), 0.4, r, g.qb)
	g.phase = FootballMatch.Phase.AIR
	g.pass_thrown = true
	g._pass_away()
	r.position = Vector3(FC.HALF_WIDTH + 0.5, 0, r.position.z)
	g._complete_catch(r)
	_ok(g.state != FootballMatch.State.LIVE and g.last_result.type == "incomplete" and not g.pass_caught, "caught with his feet out of bounds, it is incomplete")
	g.queue_free()

	# Laid out for it: the catch ends the play where he comes down.
	g = _scripted(61, "Four Verticals")
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	r = g.receivers[0]
	g.ball.throw_pass(g.qb.position + Vector3(0, 1.8, 0), r.position + Vector3(0, 0.9, -1.0), 0.4, r, g.qb)
	g.phase = FootballMatch.Phase.AIR
	g.pass_thrown = true
	g._pass_away()
	r.start_catch_dive(g.ball.land_point)
	_ok(r.dive_t > 0.0 and r.current_anim() == "lay_out", "a receiver can lay out for a ball")
	_ok(CatchResolver.hands(r, true) > CatchResolver.HANDS, "which lets him reach further")
	g._complete_catch(r)
	_ok(g.state != FootballMatch.State.LIVE and g.last_result.type == "complete" and r.act == Player.Act.DOWN and r.down_style == "catch_dive",
		"and a diving catch is down where he lands")
	g.queue_free()

	# Hit while he is still putting it away, the ball can come out.
	var lost := 0
	var held := 0
	for s in 40:
		g = _scripted(300 + s, "Four Verticals")
		_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
		r = g.receivers[0]
		var d: Player = g.def_by_role["FS"]
		for o: Player in g.defense:
			if o != d:
				o.brain = Brain.new()
				o.position = Vector3(o.position.x, 0, -45.0)
		g.ball.throw_pass(g.qb.position + Vector3(0, 1.8, 0), r.position + Vector3(0, 1.4, 0), 0.3, r, g.qb)
		g.phase = FootballMatch.Phase.AIR
		g.pass_thrown = true
		g._pass_away()
		r.data.catching = 55
		g._complete_catch(r)
		if not r.securing():
			g.queue_free()
			continue
		d.position = r.position + Vector3(0.5, 0, 0.3)
		d.act = Player.Act.FREE
		d.engaged_with = null
		d.start_lunge(Steering.flat(r.position - d.position))
		_run(g, 0.4, func() -> bool: return g.state != FootballMatch.State.LIVE or g.ball.state == Ball.S.LOOSE)
		if g.ball.state == Ball.S.LOOSE or (g.state != FootballMatch.State.LIVE and g.last_result.type == "incomplete"):
			lost += 1
		elif g.state != FootballMatch.State.LIVE:
			held += 1
		g.queue_free()
	_ok(lost > 0 and held > lost, "a hit in the secure window jars some loose, but most are held (%d lost, %d held)" % [lost, held])

	# Headless, the same seed plays out the same way.
	var ends: Array[String] = []
	for n in 2:
		g = _scripted(77, "Four Verticals")
		var inp := g.input as Scripted
		g.trace = true
		_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
		_run(g, 1.0)
		inp.throw = {"index": 0, "power": 0.7}
		_run(g, 8.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
		ends.append("%s|%s|%s" % [g.last_result.type if g.last_result != null else "none", g.ball.position, "\n".join(g.events)])
		g.queue_free()
	_ok(ends[0] == ends[1], "the same seed gives the same catch, with nothing drawn")


# ------------------------------------------------------------------ the pocket

func test_pocket_steps_and_sidestep() -> void:
	var g := _scripted(71, "Slants")
	var inp := g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.6)
	var qb := g.qb
	var from := qb.position
	inp.pocket = Vector2(1.0, 0.0)
	_run(g, 0.6)
	_ok(qb.position.x > from.x + 0.8 and g.qb_moved, "the right stick walks him across the pocket (%.1f yards)" % (qb.position.x - from.x))
	_ok(qb.vel.length() < qb.top_speed() * 0.5, "at a walk (%.1f of %.1f)" % [qb.vel.length(), qb.top_speed()])
	_ok(qb.forward().z < -0.9, "still facing downfield")
	inp.throw = {"index": 0, "power": 1.0}
	g.trace = true
	_run(g, 0.1)
	var walked_sigma := _sigma(g)
	_ok(g.pass_thrown, "he can throw from there")
	g.queue_free()

	# The same throw on the run with the left stick is wilder.
	g = _scripted(71, "Slants")
	inp = g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.6)
	inp.mv = Vector2(1.0, 0.0)
	_run(g, 0.6)
	inp.throw = {"index": 0, "power": 1.0}
	g.trace = true
	_run(g, 0.1)
	_ok(_sigma(g) > walked_sigma * 1.15, "a throw from pocket steps is truer than one on the run (%.2f vs %.2f)" % [walked_sigma, _sigma(g)])
	g.queue_free()

	g = _scripted(72, "Slants")
	inp = g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.6)
	qb = g.qb
	from = qb.position
	inp.flicked = Vector2(-1.0, 0.0)
	g.step(1.0 / 60.0)
	_ok(qb.move == Player.Move.SIDESTEP and qb.move_dir.x < -0.9, "a flick starts a sidestep that way")
	_run(g, 0.3)
	_ok(qb.position.x < from.x - 1.0 and qb.move == Player.Move.NONE, "a quick hop of a yard or more (%.1f)" % (from.x - qb.position.x))
	_ok(g.phase == FootballMatch.Phase.QB and g.ball.holder == qb, "and he still has the ball to throw")
	inp.flicked = Vector2(1.0, 0.0)
	g.step(1.0 / 60.0)
	_ok(qb.move == Player.Move.NONE, "he cannot do it again straight away")

	# What it does to a sack: only a sidestep away from the rusher helps.
	var de: Player = g.def_by_role["DE1"]
	de.position = qb.position + Vector3(-1.0, 0, 0)
	var sack := TackleResolver.chance(qb, de, true, false)
	qb.move = Player.Move.SIDESTEP
	qb.move_t = 0.2
	qb.move_dir = Vector3(1, 0, 0)
	var dodged := TackleResolver.chance(qb, de, true, false)
	qb.move_dir = Vector3(-1, 0, 0)
	var into := TackleResolver.chance(qb, de, true, false)
	_ok(dodged < sack * 0.8, "stepping away from the rusher makes him miss more (%.2f vs %.2f)" % [dodged, sack])
	_near(into, sack, "stepping into him does not")
	g.queue_free()


## The spread of the last throw, read back from the play's trace.
func _sigma(g: FootballMatch) -> float:
	for e: String in g.events:
		var at := e.find("sigma ")
		if at >= 0:
			return float(e.substr(at + 6))
	return -1.0


# ------------------------------------------------------------------ user defender

func test_tackle_styles() -> void:
	var pair := _pair(9)
	var c := pair[0]
	var d := pair[1]
	c.position = Vector3.ZERO
	c.vel = Vector3(0, 0, -9)
	d.position = Vector3(0.3, 0, -1.0)
	var plain := TackleResolver.chance(c, d, false, false)
	var big := TackleResolver.chance(c, d, false, false, FC.TACKLE_AGGRESSIVE)
	var wrap := TackleResolver.chance(c, d, false, false, FC.TACKLE_CONSERVATIVE)
	_ok(wrap > plain and plain > big, "wrapping up is surer than a plain tackle, a big hit less sure (%.2f, %.2f, %.2f)" % [wrap, plain, big])
	c.move = Player.Move.JUKE_L
	c.move_t = 0.3
	var j_plain := TackleResolver.chance(c, d, false, false)
	var j_big := TackleResolver.chance(c, d, false, false, FC.TACKLE_AGGRESSIVE)
	var j_wrap := TackleResolver.chance(c, d, false, false, FC.TACKLE_CONSERVATIVE)
	_ok(j_big < j_plain and j_plain < j_wrap, "a juke fools a man who has left his feet most, one breaking down least")
	_ok(plain - j_big > plain - j_wrap + 0.1, "by a wide margin")
	c.move = Player.Move.NONE

	# The states a tackler goes through.
	d.reset_for_play(Vector3.ZERO, 0.0, "idle")
	d.act = Player.Act.FREE
	d.start_wrap()
	_ok(d.wrap_t > 0.0 and d.lunge_t <= 0.0, "a wrap-up keeps him on his feet")
	for i in 60:
		d.integrate(1.0 / 60.0)
	_ok(d.wrap_t <= 0.0 and d.act == Player.Act.FREE, "it passes and he is still standing")
	d.start_wrap()
	_ok(d.wrap_t > 0.0, "he can do it again after a moment")
	d.start_lunge(Vector3(1, 0, 0))
	_ok(d.lunge_t > 0.0 and d.wrap_t <= 0.0, "and a dive takes over from it")
	c.free()
	d.free()

	# In a game: the buttons, the flick, and what a made tackle of each kind does.
	var spots := {}
	for style: int in [FC.TACKLE_CONSERVATIVE, FC.TACKLE_AGGRESSIVE]:
		for s in 12:
			var me := Scripted.new()
			me.manual = true
			var g := _game(80 + s, null, me)
			me.call_def = g.user_def_plays[0]
			g.call_play(_play_named(g, "Inside Zone"))
			_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.CARRIER)
			me.call_def = null
			if g.state != FootballMatch.State.LIVE:
				g.queue_free()
				continue
			# Clear everyone else out and put one free defender in front of the runner.
			var rb := g.carrier
			for x: Player in g.defense:
				x.release_block()
				x.brain = Brain.new()
				x.position = Vector3(x.position.x, 0, -45.0)
			var fs: Player = g.def_by_role["FS"]
			g.chaser = fs
			g.chaser_manual = true
			rb.vel = Vector3(0, 0, -7.0)
			fs.position = rb.position + Vector3(0, 0, -1.3)
			fs.vel = Vector3.ZERO
			g.trace = true
			me.tackle = style
			if style == FC.TACKLE_AGGRESSIVE:
				me.flicked = Vector2(0, -1)      # stick pulled back: toward the runner coming at him
			for i in 40:
				g.step(1.0 / 60.0)
				if i == 0 and s == 0 and style == FC.TACKLE_CONSERVATIVE:
					_ok(fs.wrap_t > 0.0 or g.state != FootballMatch.State.LIVE, "the conservative button starts a wrap-up")
				if g.state != FootballMatch.State.LIVE or fs.act != Player.Act.FREE:
					break
			var tried := false
			for e: String in g.events:
				if e.contains("FS tackle attempt") and e.contains("style %d" % style):
					tried = true
			if s == 0:
				_ok(tried, "and the attempt is made in that style %s" % [g.events])
			if g.state != FootballMatch.State.LIVE and g.last_result.how == "tackle" and not spots.has(style):
				spots[style] = g.last_result.end_yards - FieldGeo.yards_from_z(rb.position.z)
			elif g.state == FootballMatch.State.LIVE and tried and style == FC.TACKLE_CONSERVATIVE and not spots.has("missed") and rb.move != Player.Move.TRUCK:
				spots["missed"] = fs.act
			g.queue_free()
	_ok(spots.has(FC.TACKLE_CONSERVATIVE) and spots.has(FC.TACKLE_AGGRESSIVE), "both kinds bring him down some of the time")
	if spots.has(FC.TACKLE_CONSERVATIVE) and spots.has(FC.TACKLE_AGGRESSIVE):
		_ok(spots[FC.TACKLE_CONSERVATIVE] > 0.5, "a wrapped-up runner falls forward (%.1f)" % spots[FC.TACKLE_CONSERVATIVE])
		_ok(spots[FC.TACKLE_AGGRESSIVE] < -0.2, "a big hit drives him back (%.1f)" % spots[FC.TACKLE_AGGRESSIVE])
	if spots.has("missed"):
		_ok(spots["missed"] == Player.Act.STUNNED, "a missed wrap-up leaves him off balance, not on the ground")

	# The flick aims the dive, whichever way he was running.
	var me2 := Scripted.new()
	me2.manual = true
	var g2 := _game(95, null, me2)
	me2.call_def = g2.user_def_plays[0]
	_live_pass(g2)
	me2.call_def = null
	g2.chaser = g2.def_by_role["FS"]
	var fs2 := g2.chaser
	me2.tackle = FC.TACKLE_AGGRESSIVE
	me2.flicked = Vector2(1, 0)
	g2.step(1.0 / 60.0)
	_ok(fs2.lunge_t > 0.0 and fs2.vel.x > 3.0 and absf(fs2.vel.z) < 1.5, "a flick throws him the way it points (%.1f, %.1f)" % [fs2.vel.x, fs2.vel.z])
	g2.queue_free()


func test_strafe() -> void:
	# Two of the same man at full speed, told to go back the other way.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var data := Teams.make_player("MLB", rng)
	var men: Array[Player] = []
	for i in 2:
		var p := Player.new()
		p.setup(data, "MLB", false, null, false)
		root.add_child(p)
		p.reset_for_play(Vector3.ZERO, 0.0, "idle")
		p.act = Player.Act.FREE
		p.vel = Vector3(5.0, 0, 0)
		p.want_vel = Vector3(-5.0, 0, 0)
		men.append(p)
	men[1].strafing = true
	for i in 12:
		for p: Player in men:
			p.integrate(1.0 / 60.0)
	_ok(men[1].vel.x < men[0].vel.x - 1.5, "a strafing defender changes direction much sooner (%.1f vs %.1f)" % [men[1].vel.x, men[0].vel.x])
	_ok(men[1].current_anim() == "strafe" and men[0].current_anim() == "run", "and shuffles rather than runs")
	for p: Player in men:
		p.queue_free()

	var me := Scripted.new()
	me.manual = true
	var g := _game(13, null, me)
	me.call_def = g.user_def_plays[0]
	_live_pass(g)
	me.call_def = null
	g.chaser = g.def_by_role["FS"]
	var fs := g.chaser
	me.mv = Vector2(1.0, 0.0)
	me.strafe = true
	_run(g, 0.7)
	var slow := fs.vel.length()
	_ok(g.chaser_manual and fs.strafing, "holding strafe takes him over")
	_ok(slow < fs.top_speed() * (Player.STRAFE_SPEED + 0.03) and slow > 2.0, "at a shuffle (%.1f of %.1f)" % [slow, fs.top_speed()])
	var to_qb := Steering.flat(g.qb.position - fs.position).normalized()
	_ok(fs.forward().dot(to_qb) > 0.8, "square to the quarterback, not to where he is going")
	me.sprint = true
	_run(g, 0.5)
	_ok(fs.vel.length() > slow + 0.8 and fs.vel.length() < fs.top_speed() * (Player.STRAFE_SPRINT + 0.03), "sprint makes it a fast shuffle (%.1f)" % fs.vel.length())
	me.strafe = false
	_run(g, 0.1)
	_ok(not fs.strafing, "letting go turns him back into a runner")
	g.queue_free()


func test_defender_plays_the_ball() -> void:
	var me := Scripted.new()
	me.manual = true
	var g := _game(14, null, me)
	me.call_def = g.user_def_plays[0]
	_live_pass(g)
	me.call_def = null
	# Hold the rush off, so nothing ends the play first.
	for role: String in FC.DL_ROLES:
		g.def_by_role[role].brain = Brain.new()
	g.throw_to(0, 0.2)
	_ok(g.phase == FootballMatch.Phase.AIR, "a lob is in the air")
	g.chaser = g.def_by_role["FS"]
	var fs := g.chaser
	me.on_ball = FC.PLAY_SWAT
	g.step(1.0 / 60.0)
	_ok(g.chaser_manual and fs.ball_play == FC.PLAY_SWAT, "holding swat makes him a ball player")
	var to := Steering.flat(g.ball.land_point - fs.position).normalized()
	_ok(fs.want_vel.normalized().dot(to) > 0.95, "and sends him to where it is coming down")
	me.on_ball = FC.PLAY_RECEIVER
	g.step(1.0 / 60.0)
	var to_r := Steering.flat(g.ball.target.position - fs.position).normalized()
	_ok(fs.ball_play == FC.PLAY_RECEIVER and fs.want_vel.normalized().dot(to_r) > 0.9, "holding the other button sends him to the receiver instead")
	# The catch is made with him waiting: he is already wrapping up.
	var recv := g.ball.target
	fs.position = recv.position + Vector3(0, 0, -1.2)
	g._complete_catch(recv)
	_ok(fs.wrap_t > 0.0 and fs.hit_on_catch, "a man playing the receiver hits him as he catches it")
	me.on_ball = FC.PLAY_NONE
	g.step(1.0 / 60.0)
	_ok(fs.ball_play == FC.PLAY_NONE, "and it ends when the button is let go")
	g.queue_free()

	# Going up for it: the jump comes as the ball gets to him.
	me = Scripted.new()
	me.manual = true
	g = _game(15, null, me)
	me.call_def = g.user_def_plays[0]
	_live_pass(g)
	me.call_def = null
	for role: String in FC.DL_ROLES:
		g.def_by_role[role].brain = Brain.new()
	g.throw_to(0, 0.2)
	g.chaser = g.def_by_role["FS"]
	fs = g.chaser
	me.on_ball = FC.PLAY_INT
	g.step(1.0 / 60.0)
	_ok(fs.jump_t <= 0.0, "he does not jump while the ball is still a long way off")
	g.set_meta("jumped", false)
	_run(g, 6.0, func() -> bool:
		if g.ball.state == Ball.S.PASS:
			fs.position = g.ball.land_point + Vector3(0.3, 0, 0)
		if fs.jump_t > 0.0:
			g.set_meta("jumped", true)
		return g.ball.state != Ball.S.PASS)
	_ok(g.get_meta("jumped"), "but goes up as it arrives")
	g.queue_free()


func _force_def(g: FootballMatch, call_name: String) -> void:
	for dp: DefPlayData in g.def_plays:
		if dp.name == call_name:
			g.def_play = dp
	g._setup_play()
	# No pass rush: these tests are about the men in coverage.
	for role: String in FC.DL_ROLES:
		var d: Player = g.def_by_role[role]
		d.brain = Brain.new()
		d.position = Vector3(d.position.x, 0, -45.0)


func test_scramble_contain() -> void:
	var g := _scripted(91, "Four Verticals")
	var inp := g.input as Scripted
	_force_def(g, "Cover 2")
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 1.6)
	_ok(not g.qb_scrambling() and g.contain_spy == null, "a quarterback in the pocket is not scrambling")
	var before := {}
	for d: Player in g.defense:
		before[d] = d.position.z
	inp.mv = Vector2(1.0, 0.0)
	_run(g, 1.4)
	inp.mv = Vector2.ZERO
	_ok(g.qb_scrambling() and absf(g.qb.position.x - g.ball_x) > 5.0, "rolling out of the pocket is a scramble")
	_run(g, 1.2)
	_ok(g.phase == FootballMatch.Phase.QB, "he still has the ball behind the line")
	var spy := g.contain_spy
	_ok(spy != null, "one defender squares him up")
	if spy != null:
		var b := spy.brain as DefenderBrain
		_ok(b.kind == DefenderBrain.Kind.ZONE and not b.deep and b.zone_empty, "a short-zone man with nobody to cover (%s)" % spy.role)
		_ok(spy.position.z > g.los_z - 4.5 and spy.position.z > float(before[spy]) + 1.0, "who has come up to the line (%.1f yards off it)" % (g.los_z - spy.position.z))
		_ok(absf(spy.position.x - g.qb.position.x) < 4.0, "in front of him")
		_ok(spy.position.z < g.los_z, "without crossing it")
	for role: String in ["FS", "SS"]:
		var s: Player = g.def_by_role[role]
		_ok(s.position.z < g.los_z - 10.0, "the deep safety %s stays deep (%.1f)" % [role, g.los_z - s.position.z])
	# Back in the pocket, they go back to their zones.
	g.qb.position.x = g.ball_x
	g.qb.vel = Vector3.ZERO
	g.step(1.0 / 60.0)
	_ok(not g.qb_scrambling() and g.contain_spy == null, "and it ends when he is back in the pocket")
	g.queue_free()

	# Man coverage does not leave its men.
	g = _scripted(92, "Four Verticals")
	inp = g.input as Scripted
	_force_def(g, "Cover 1 Man")
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 1.0)
	inp.mv = Vector2(1.0, 0.0)
	_run(g, 1.4)
	inp.mv = Vector2.ZERO
	_run(g, 0.6)
	var cb: Player = g.def_by_role["CB1"]
	_ok(g.qb_scrambling() and FieldGeo.hdist(cb.position, g.off_by_role["X"].position) < 5.0, "a man-to-man corner stays with his receiver")
	g.queue_free()


func test_tampa_2() -> void:
	var depth := {}
	for call_name: String in ["Cover 2", "Tampa 2"]:
		var g := _scripted(93, "Four Verticals")
		_force_def(g, call_name)
		_ok(g.def_play.name == call_name, "%s is in the playbook" % call_name)
		var mike: Player = g.def_by_role["MLB"]
		var lined_up := g.los_z - mike.position.z
		_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
		_run(g, 2.2)
		depth[call_name] = [lined_up, g.los_z - mike.position.z]
		if call_name == "Tampa 2":
			_run(g, 2.0)
			_ok(g.los_z - mike.position.z <= 20.5, "the Tampa Mike stops at twenty yards (%.1f)" % (g.los_z - mike.position.z))
			_ok(g.los_z - g.def_by_role["FS"].position.z > g.los_z - mike.position.z, "underneath the safeties")
		g.queue_free()
	_ok(depth["Cover 2"][0] < depth["Tampa 2"][0], "the Cover 2 Mike lines up nearer the line (%.1f vs %.1f)" % [depth["Cover 2"][0], depth["Tampa 2"][0]])
	_ok(depth["Cover 2"][1] < 9.0, "and stays in the short middle (%.1f)" % depth["Cover 2"][1])
	_ok(depth["Tampa 2"][1] > depth["Cover 2"][1] + 5.0 and depth["Tampa 2"][1] > 12.0, "the Tampa Mike runs back down the middle (%.1f)" % depth["Tampa 2"][1])
	var hole := DefAssign.build("deep_mid_hole")
	_ok(hole["deep"] and float(hole.get("max_depth", 0.0)) > 0.0, "the deep middle hole is a deep zone with a floor")
	_ok(not DefAssign.build("hook_mid_short")["deep"] and not DefAssign.build("hook_mid").has("max_depth"), "the short middle is an ordinary short zone")
	_ok(DefAssign.label("deep_mid_hole") != "deep_mid_hole" and DefAssign.ids().has("hook_mid_short"), "both can be picked in the designer")


func test_hitch_and_snag() -> void:
	_ok(RouteLibrary.label("hitch") == "Hitch" and RouteLibrary.label("snag") == "Snag", "the hitch and the snag have names")
	var f := Formations.shotgun()
	var routes := RouteLibrary.allowed("X", f)
	_ok(routes.has("hitch") and routes.has("snag") and not routes.has("spot_curl"), "a receiver can run both, and there is no spot curl")
	_ok(RouteLibrary.current_id("spot_curl") == "hitch" and RouteLibrary.current_id("slant") == "slant", "the old name maps to the new one")
	var x: Vector2 = f["X"]
	var inside := 1.0 if x.x <= 0.0 else -1.0
	var hitch: Array[Vector2] = RouteLibrary.build("hitch", "X", f, 0)["points"]
	_ok(RouteLibrary.build("hitch", "X", f, 0)["settle"] and absf(hitch[hitch.size() - 1].x - x.x) < 1.5, "a hitch stops and turns round where he lined up")
	var a := RouteLibrary.build("snag", "X", f, 0)
	var snag: Array[Vector2] = a["points"]
	var last := snag[snag.size() - 1]
	_ok(a["settle"] and (last.x - x.x) * inside > 4.0 and last.y > 4.0 and last.y < 7.0, "a snag works inside and sits down about five yards deep %s" % [snag])

	# A playbook saved when it was still called a spot curl.
	var path := _temp_playbook()
	var trips := {}
	for role: String in _trips():
		var v: Vector2 = _trips()[role]
		trips[role] = [v.x, v.y]
	var saved := _routes()
	saved["X"] = "spot_curl"
	var old := {"version": 2, "formations": [], "def_formations": [], "def_plays": [],
		"plays": [{"name": "Old Spot", "formation": "Trips", "positions": trips, "routes": saved}]}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var book := CustomPlaybook.new(path)
	book.load_file()
	_ok(book.problems.is_empty() and book.plays.size() == 1, "an old playbook with a spot curl still loads %s" % [book.problems])
	if book.plays.size() == 1:
		_ok(book.plays[0]["routes"]["X"] == "hitch", "as a hitch")
		_ok(book.play_data()[0].assign["X"]["route"] == "hitch", "and is drawn up as one")
	_remove_playbook(path)


func test_pass_hold_and_flick() -> void:
	_ok(PassTuning.style_for_hold(0.05) == FC.LOB and PassTuning.style_for_hold(0.12) == FC.LOB, "a tap is a lob")
	_ok(PassTuning.style_for_hold(0.18) == FC.TOUCH and PassTuning.style_for_hold(0.28) == FC.TOUCH, "a short press is a touch pass")
	_ok(PassTuning.style_for_hold(PassTuning.bullet_from) == FC.BULLET, "a hold is a bullet")
	# The tuning file really drives the thresholds and the speeds.
	var saved_lob := PassTuning.lob_until
	var saved_bullet := PassTuning.bullet_from
	var saved_speed: float = PassTuning.speed_base[FC.TOUCH]
	PassTuning.lob_until = 0.4
	PassTuning.bullet_from = 0.6
	_ok(PassTuning.style_for_hold(0.3) == FC.LOB and PassTuning.style_for_hold(0.5) == FC.TOUCH and PassTuning.style_for_hold(0.6) == FC.BULLET, "the thresholds can be moved, and the hold meter follows")
	PassTuning.speed_base[FC.TOUCH] = 30.0
	_ok(is_equal_approx(PassSolver.speed(FC.TOUCH, 0), 30.0), "a pass style's speed can be changed")
	PassTuning.lob_until = saved_lob
	PassTuning.bullet_from = saved_bullet
	PassTuning.speed_base[FC.TOUCH] = saved_speed
	_ok(PassTuning.style_for_hold(PassTuning.bullet_from) == FC.BULLET and is_equal_approx(PassSolver.speed(FC.TOUCH, 0), saved_speed), "and put back")
	var h := HumanInput.new()
	_ok(h.hold_fraction(0) < 0.0, "nothing is held to begin with")
	var dt := 1.0 / 60.0
	# Centre, then thrown hard over: a flick.
	_ok(h._read_flick(Vector2.ZERO, dt) == Vector2.ZERO, "a stick at rest is not a flick")
	_ok(h._read_flick(Vector2(0.5, 0.0), dt) == Vector2.ZERO, "nor is one part of the way over")
	var got := h._read_flick(Vector2(-1.0, 0.0), dt)
	_ok(got.x < -0.9, "rest to full inside a few frames is a flick, in that direction")
	_ok(h._read_flick(Vector2(-1.0, 0.0), dt) == Vector2.ZERO, "held there it does not flick again")
	# Eased over slowly: a push, for walking.
	h._read_flick(Vector2.ZERO, dt)
	var any := false
	for i in 30:
		if h._read_flick(Vector2(0.3 + 0.7 * i / 29.0, 0.0), dt) != Vector2.ZERO:
			any = true
	_ok(not any, "a slow push is not a flick")
	h.free()


## Cover 3 with a pass just thrown to nobody, so only the coverage reacts.
## `who` starts at `depth` yards moving at `vel`; the ball lands `off` from him.
func _ball_thrown_near(who: String, depth: float, vel: Vector3, off: Vector3, flight: float) -> FootballMatch:
	var g := _scripted(94, "Four Verticals")
	_force_def(g, "Cover 3")
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	var d: Player = g.def_by_role[who]
	d.position = Vector3(g.ball_x, 0.0, g.los_z - depth)
	d.vel = vel
	var spot := d.position + off
	spot.y = PassSolver.CATCH_HEIGHT
	g.ball.throw_pass(g.qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0), spot, flight, null, g.qb)
	for x: Player in g.defense:
		g.ball.checked[x] = true        # nobody gets a hand to it on the way
	g.qb.brain = Brain.new()
	g.user = null
	g.phase = FootballMatch.Phase.AIR
	return g


func test_deep_zone_breaks_on_the_ball() -> void:
	var dt := 1.0 / 60.0
	# Too far to get there in time, in front of him and behind him.
	for off: Vector3 in [Vector3(9, 0, 6), Vector3(-12, 0, -9)]:
		var flight := 0.55 if off.z > 0.0 else 1.1
		var g := _ball_thrown_near("FS", 16.0, Vector3.ZERO, off, flight)
		var fs: Player = g.def_by_role["FS"]
		var gap := FieldGeo.hdist(fs.position, g.ball.land_point)
		_ok(gap > 3.0 + fs.top_speed() * flight, "the ball lands out of his reach")
		_run(g, flight - 2.0 * dt)
		_ok(g.ball.state == Ball.S.PASS, "the ball is still in the air")
		var left := FieldGeo.hdist(fs.position, g.ball.land_point)
		_ok(left < gap - 0.5, "the deep safety breaks on it anyway (%.1f to %.1f)" % [gap, left])
		g.queue_free()

	# Backpedalling when it is thrown in front of him: he keeps coming.
	var g := _ball_thrown_near("FS", 16.0, Vector3(0, 0, -8), Vector3(6, 0, 12), 0.9)
	var fs: Player = g.def_by_role["FS"]
	_run(g, 0.3)
	var steady := true
	while g.ball.state == Ball.S.PASS and g.ball.time_left() > 2.0 * dt:
		g.step(dt)
		var to := Steering.flat(g.ball.land_point - fs.position).normalized()
		steady = steady and fs.want_vel.normalized().dot(to) > 0.99
	_ok(steady, "once he has broken he does not go back to his zone")
	_ok(fs.vel.z > 3.0, "and he is driving downhill when it lands (%.1f)" % fs.vel.z)
	g.queue_free()

	# A quick throw to the far flat is somebody else's.
	g = _ball_thrown_near("FS", 16.0, Vector3.ZERO, Vector3(16, 0, 14), 0.4)
	fs = g.def_by_role["FS"]
	_run(g, 0.4 - 2.0 * dt)
	_ok(g.los_z - fs.position.z > 15.0, "he stays deep on a quick throw to the flat")
	g.queue_free()

	# The extra range is only for the deep zones.
	g = _ball_thrown_near("MLB", 8.0, Vector3.ZERO, Vector3(0, 0, -14), 0.5)
	var mike: Player = g.def_by_role["MLB"]
	_ok(not (mike.brain as DefenderBrain).deep, "the Cover 3 Mike has a short zone")
	_run(g, 0.5 - 2.0 * dt)
	_ok(not (mike.brain as DefenderBrain).breaking and g.los_z - mike.position.z < 10.0, "he does not chase a ball over his head")
	g.queue_free()


func test_defender_cuts_off_the_ball() -> void:
	var dt := 1.0 / 60.0
	var ball := Ball.new()
	var from := Vector3(0, PassSolver.RELEASE_HEIGHT, 5)
	var to := Vector3(0, PassSolver.CATCH_HEIGHT, -20)
	var pair := _pair(7)
	var cb := pair[1]
	cb.vel = Vector3.ZERO

	ball.throw_pass(from, to, 0.8, null, null)
	var ahead := ball.point_in(0.5)
	for i in 30:
		ball.step(dt)
	_ok(ahead.distance_to(ball.position) < 0.1, "the ball goes where it was expected to")

	# A yard and a half off a bullet's path, well short of where it lands.
	ball.throw_pass(from, to, 0.8, null, null)
	cb.position = Vector3(1.5, 0, -10)
	var cut := CatchResolver.cut_off(cb, ball)
	_ok(not cut.is_empty() and cut["point"].z > -18.0, "a defender near the path can get in front of it")
	ball.checked[cb] = true
	_ok(CatchResolver.cut_off(cb, ball).is_empty(), "but gets only one go at it")
	ball.checked.clear()
	cb.position = Vector3(12, 0, -10)
	_ok(CatchResolver.cut_off(cb, ball).is_empty(), "one a long way off it cannot")
	cb.position = Vector3(1.5, 0, -10)
	cb.vel = Vector3(8, 0, 0)
	_ok(CatchResolver.cut_off(cb, ball).is_empty(), "nor one running away from it who could have got there standing")
	cb.vel = Vector3.ZERO

	# A lob goes over his head until it comes down.
	ball.throw_pass(from, to, 1.8, null, null)
	cb.position = Vector3(0, 0, -8)
	cut = CatchResolver.cut_off(cb, ball)
	_ok(cut.is_empty() or cut["point"].z < -17.0, "a lob cannot be cut off on its way over him")
	ball.free()
	pair[0].free()
	cb.free()

	# In a game: he leaves his zone, gets to the path and gets a hand to it.
	var touched := 0
	var picked := 0
	for i in 20:
		var g := _ball_thrown_near("MLB", 8.0, Vector3.ZERO, Vector3(1.0, 0, -8.0), 0.75)
		var mike: Player = g.def_by_role["MLB"]
		g.rng.seed = 100 + i
		g.ball.checked.erase(mike)
		g.ball.from.x = g.ball_x + 1.0
		g.ball.throw_pass(g.ball.from, g.ball.land_point, 0.75, null, g.qb)
		for x: Player in g.defense:
			if x != mike:
				g.ball.checked[x] = true
		_run(g, 1.0, func() -> bool: return g.ball.state != Ball.S.PASS)
		if g.ball.checked.has(mike):
			touched += 1
		if g.ball.holder == mike:
			picked += 1
		g.queue_free()
	_ok(touched == 20, "a linebacker a yard off the throw gets to it every time (%d of 20)" % touched)
	_ok(picked >= 4, "and picks off a good share of them (%d of 20)" % picked)


func test_break_up_animation() -> void:
	var dt := 1.0 / 60.0
	for side: float in [-1.0, 1.0]:
		for high: bool in [false, true]:
			var g := _ball_thrown_near("FS", 16.0, Vector3.ZERO, Vector3.ZERO, 0.5)
			var fs: Player = g.def_by_role["FS"]
			fs.heading = PI         # square to the quarterback
			g.post_time = 2.0
			# His right is toward -x when he faces +z.
			g.ball.position = fs.position + Vector3(-0.5 * side, 2.3 if high else 1.2, 0.2)
			g.ball.vel = Vector3(0, 0, -25)
			g._break_up(fs)
			_ok(fs.current_anim() == "break_up", "he swats at it")
			_ok(fs.play_side == side and (fs.play_height > 0.9) == high, "with the hand it came to, high or low")
			_ok(g.ball.vel.x * side > 2.0, "and it comes off across his body")
			_ok(g.ball.state == Ball.S.LOOSE and g.state == FootballMatch.State.LIVE, "the ball is loose, and live until it is down")
			g.step(dt)
			_ok(fs.current_anim() == "break_up", "the swat carries on")
			_run(g, 1.2, func() -> bool: return g.state != FootballMatch.State.LIVE)
			_ok(g.state != FootballMatch.State.LIVE and g.last_result.type == "incomplete", "the pass is incomplete once it hits the ground")
			_run(g, 0.7)
			_ok(fs.current_anim() != "break_up", "and then the swat ends")
			g.queue_free()

	var g := _ball_thrown_near("FS", 16.0, Vector3.ZERO, Vector3.ZERO, 0.6)
	var fs: Player = g.def_by_role["FS"]
	g.ball.checked.erase(fs)
	g.step(dt)
	_ok(fs.current_anim() != "reach", "his hands are down while the ball is on its way")
	_run(g, 0.6, func() -> bool: return fs.current_anim() == "reach" or g.ball.state != Ball.S.PASS)
	_ok(fs.current_anim() == "reach" and g.ball.state == Ball.S.PASS, "and come up just before it gets there")
	g.queue_free()

	g = _ball_thrown_near("FS", 16.0, Vector3.ZERO, Vector3.ZERO, 0.5)
	fs = g.def_by_role["FS"]
	g._break_up()
	_ok(fs.current_anim() != "break_up", "a pass that is only dropped gets no swat")
	g.queue_free()


# ------------------------------------------------------------------ pass protection

## A defense that rushes exactly the men named, from where `spots` puts them.
func _rush_call(rushers: Array, spots: Dictionary = {}) -> DefPlayData:
	var p := DefensePlaybook.cover_3()
	p.name = "test rush"
	for role: String in FC.DEF_ROLES:
		if role in rushers:
			p.assign[role] = {"type": "rush"}
			p.align.erase(role)
		elif p.assign[role]["type"] == "rush":
			p.assign[role] = {"type": "zone", "at": Vector2(0, 8), "deep": false, "radius": 6.0}
	for role: String in spots:
		p.positions[role] = spots[role]
	return p


func _lined_up(seed_value: int, play_name: String, d: DefPlayData) -> FootballMatch:
	var g := _scripted(seed_value, play_name)
	g.def_play = d
	g._setup_play()
	return g


const UP := {"WLB": Vector2(-3.2, 2.2), "MLB": Vector2(0.0, 2.4), "SLB": Vector2(3.2, 2.2), "SS": Vector2(6.3, 2.0)}
const DL := ["DE1", "DT1", "DT2", "DE2"]


func test_gaps_and_techniques() -> void:
	var tight := Formations.singleback()
	for row: Array in [[0.0, "0"], [0.7, "1"], [1.1, "2i"], [1.4, "2"], [2.0, "3"], [2.5, "4i"], [3.3, "5"], [3.9, "7"], [4.3, "6"], [5.2, "9"]]:
		_ok(RushFront.technique(Vector2(row[0], 0.9), tight) == row[1], "%.1f yards out is a %s" % [row[0], row[1]])
	_ok(RushFront.technique(Vector2(0, 4.5), tight) == "", "a linebacker off the ball has no technique")
	for off: PlayData in OffensePlaybook.for_people():
		for def: DefPlayData in DefensePlaybook.for_people():
			var spots := def.resolve(off)
			var front := RushFront.assign(spots, def.assign, off.positions)
			var seen := {}
			for role: String in def.assign:
				_ok(front.has(role) == (def.assign[role]["type"] == "rush"), "%s: gaps are for rushers (%s)" % [def.name, role])
			for role: String in front:
				var gap: int = front[role]["gap"]
				_ok(gap != 0 and not seen.has(gap), "%s vs %s: %s has the %s to himself" % [def.name, off.name, role, RushFront.gap_name(gap)])
				seen[gap] = true
	# Nine men and eight gaps: somebody has to double up, nobody is left out.
	var jobs := {}
	var crowd := {}
	for i in 9:
		jobs[FC.DEF_ROLES[i]] = {"type": "rush"}
		crowd[FC.DEF_ROLES[i]] = Vector2(i - 4.0, 1.0)
	_ok(RushFront.assign(crowd, jobs, tight).size() == 9, "everybody gets a gap even when there are too few")
	jobs = {"DE1": {"type": "rush", "gap": 1}, "DT1": {"type": "rush"}}
	var named := RushFront.assign({"DE1": Vector2(-4, 1), "DT1": Vector2(0.7, 1)}, jobs, tight)
	_ok(named["DE1"]["gap"] == 1 and named["DT1"]["gap"] != 1, "a call can name a man's gap")


func test_only_the_furthest_rusher_is_free() -> void:
	var fronts := [
		DL, DL + ["MLB"], DL + ["MLB", "SLB"], DL + ["WLB", "MLB", "SLB"], DL + ["WLB", "MLB", "SLB", "SS"],
	]
	for play_name: String in ["Four Verticals", "Slants"]:
		for call: String in ["man", "slide_left", "slide_right", "half_left", "half_right", "fan", "big", "stay", "scan"]:
			for who: Array in fronts:
				for walked_up: bool in [true, false]:
					var g := _lined_up(11, play_name, _rush_call(who, UP if walked_up else {}))
					g.call_protection(call)
					g.snap()
					var what := "%s %s, %d rushers %s" % [play_name, call, who.size(), "at the line" if walked_up else "from depth"]
					var blockers := 5 + (1 if g.play.assign["RB"]["type"] == "pass_block" else 0)
					var checked := false
					for i in 40:
						g.step(1.0 / 60.0)
						if g.time < (0.05 if walked_up else 0.5) or g.phase == FootballMatch.Phase.AIR:
							continue
						if checked or g.pass_assign_t < 0.19:
							continue
						checked = true
						var beaten := 0
						for o: Player in g.offense:
							if o.block_cd > 0.0:
								beaten += 1
						var alone := g.protection.left_alone
						_ok(alone.size() == maxi(0, who.size() - blockers + beaten), "%s: %d left alone" % [what, alone.size()])
						for d: Player in g.defense:
							var b := d.brain as DefenderBrain
							if b.kind != DefenderBrain.Kind.RUSH or alone.has(d):
								continue
							var has_one := d.engaged_with != null
							for o: Player in g.offense:
								has_one = has_one or o.block_target == d
							_ok(has_one, "%s: somebody has %s" % [what, d.role])
							for x: Player in alone:
								_ok(PassProtection.width(x, g) >= PassProtection.width(d, g), "%s: %s is free and is further out than %s" % [what, x.role, d.role])
					_ok(checked, "%s was looked at" % what)
					g.free()


## Who each lineman has just after the snap.
func _pairs_after(call: String, d: DefPlayData, play_name: String = "Four Verticals") -> Dictionary:
	var g := _lined_up(5, play_name, d)
	_ok(g.call_protection(call), "%s can be called" % call)
	g.snap()
	g.step(1.0 / 60.0)
	var out := {}
	for o: Player in g.offense:
		if o.block_target != null:
			out[o.role] = o.block_target.role
	g.free()
	return out


func test_slides_and_fan() -> void:
	# One man in each inside gap: the direction of the slide says who takes him.
	var inside := _rush_call(["DT1", "DT2"], {"DT1": Vector2(-0.7, 0.9), "DT2": Vector2(0.7, 0.9)})
	var left := _pairs_after("slide_left", inside)
	var right := _pairs_after("slide_right", inside)
	_ok(left.get("C") == "DT1" and left.get("RG") == "DT2", "sliding left, the center takes the left A gap and the guard the right %s" % [left])
	_ok(right.get("LG") == "DT1" and right.get("C") == "DT2", "sliding right, the other way about %s" % [right])
	var three := _rush_call(["DT2"], {"DT2": Vector2(2.1, 0.9)})
	_ok(_pairs_after("half_left", three).keys() == ["RG"] or _pairs_after("half_left", three).keys() == ["RT"], "a half-slide left leaves the right side on its men")
	_ok(_pairs_after("slide_left", three).keys() == ["RT"], "a full slide left brings the right tackle down to the B gap")
	_ok(_pairs_after("fan", three).keys() == ["RG"], "a fan sends the guard out to him")
	# Big on big: the back has the linebacker, the line has the linemen.
	var five := _pairs_after("big", _rush_call(DL + ["MLB"], UP), "Slants")
	_ok(not five.values().is_empty() and five.values().has("MLB"), "five rushers are all picked up %s" % [five])

	# How well a man is held depends on which way the line is going.
	var g := _lined_up(5, "Four Verticals", _rush_call(DL))
	g.call_protection("slide_left")
	var de1: Player = g.def_by_role["DE1"]
	var de2: Player = g.def_by_role["DE2"]
	var lt: Player = g.off_by_role["LT"]
	_ok(g.protection.grip(lt, de1, g) > 1.0 and g.protection.grip(lt, de2, g) < 1.0, "a slide is strong the way it goes and weak behind it")
	_ok(g.joker() and g.protection.call_id == "slide_right" and g.protection.grip(lt, de2, g) > 1.0, "the joker turns it round")
	g.call_protection("half_right")
	_ok(g.joker() and g.protection.call_id == "half_left", "and a half-slide")
	g.call_protection("fan")
	_ok(not g.joker() and g.protection.call_id == "fan", "but there is nothing to flip in a fan")
	g.free()


func test_line_calls() -> void:
	var book := _play_named(_shared(), "Curl Flat")
	var g := _scripted(21, "Curl Flat")
	var before := book.assign.duplicate(true)
	_ok(g.call_protection("stay"), "stay can be called")
	_ok(g.rb.brain is Blocker and (g.off_by_role["Y"].brain as Blocker) != null, "stay keeps the back and the tight end in")
	_ok(g.receivers[3] == null and g.receivers[4] == null and g.eligible.size() == 3, "and takes them off the throw buttons")
	_ok(g.call_protection("free") and g.rb.brain is RouteRunner and g.receivers[4] == g.rb, "free release puts the back on his route again")
	_ok(g.off_by_role["Y"].brain is Blocker, "and leaves the tight end in")
	_ok(g.call_protection("scan") and g.rb.brain is Blocker and g.protection.scan, "scan brings him back to check both sides")
	_ok(g.hot_route(4, "go") and not g.protection.scan and g.rb.brain is RouteRunner, "a hot route sends him out, and the scan is off")
	_ok(g.call_protection("mike") and g.protection.mike != null, "the Mike can be pointed out")
	var first := g.protection.mike
	_ok(absf(first.position.x - g.ball_x) < 2.0, "starting with the linebacker over the ball (%s)" % first.role)
	g.call_protection("mike")
	_ok(g.protection.mike != first, "and moved along")
	_ok(g.called.assign == before and _play_named(g, "Curl Flat").assign == before, "the play in the book is not changed")
	g._huddle()
	g._set_state(FootballMatch.State.PLAY_CALL)
	g.call_play(_play_named(g, "Curl Flat"))
	_ok(g.protection.call_id == "man" and g.protection.mike == null and g.receivers[3] != null, "the next play starts fresh")
	g.free()

	# A deep blitzer is seen late unless he is the Mike.
	g = _lined_up(22, "Four Verticals", _rush_call(DL + ["MLB"], {"MLB": Vector2(0.0, 5.0)}))
	g.snap()
	g.step(1.0 / 60.0)
	var mlb: Player = g.def_by_role["MLB"]
	_ok(not g.protection.threats(g).has(mlb), "nobody has seen him coming yet")
	g.protection.mike = mlb
	_ok(g.protection.threats(g).has(mlb), "unless he was pointed out")
	g.free()


var _book_match: FootballMatch = null

## A match that is only used to look at the playbook.
func _shared() -> FootballMatch:
	if _book_match == null:
		_book_match = _match(1)
	return _book_match


func test_hot_routes() -> void:
	for p: PlayData in OffensePlaybook.for_people():
		if p.kind != "pass":
			continue
		for index in 5:
			for route: String in RouteLibrary.HOT:
				var g := _match(60 + index)
				(g.input as BotInput)._line_called = true
				g.call_play(p)
				var role: String = RouteLibrary.BUTTONS.find_key(index)
				_ok(g.hot_route(index, route), "%s: %s can be sent on a %s" % [p.name, role, route])
				_ok(g.receivers[index] == g.off_by_role[role] and g.play.validate().is_empty(), "%s: he is on his button, and the play is legal %s" % [p.name, g.play.validate()])
				_ok(g.play != p and g.play.assign[role]["route"] == route and p.assign[role].get("route", "") == p.copy().assign[role].get("route", ""), "only this snap is changed")
				_run(g, 40.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY)
				_ok(g.state == FootballMatch.State.POST_PLAY and g.stuck_plays == 0, "%s: %s on a %s plays out" % [p.name, role, route])
				g.free()
	# Where each one ends up, for a wideout and for a back.
	var g := _scripted(3, "Slants")
	for role: String in ["X", "RB"]:
		var ends := {}
		for route: String in RouteLibrary.HOT:
			g.hot_route(RouteLibrary.BUTTONS[role], route)
			var pts: Array = g.play.assign[role]["points"]
			ends[route] = pts[pts.size() - 1]
		_ok(ends["go"].y > 30.0 and ends["flat"].y < 4.0 and absf(ends["out_5"].y - 5.0) < 1.0 and absf(ends["hitch"].y - 5.0) < 1.0, "%s: depths are right %s" % [role, ends])
		_ok(absf(ends["slant"].x) < absf(ends["out_5"].x), "%s: a slant goes in and an out goes out" % role)
	_ok(not g.hot_route(0, "wheel"), "only the five hot routes are on offer")
	g.free()


func test_calls_are_refused() -> void:
	var g := _scripted(4, "Inside Zone")
	_ok(not g.call_protection("slide_left") and not g.hot_route(0, "go") and not g.joker(), "a run has no protection to change")
	g.free()
	g = _scripted(4, "Slants")
	_ok(not g.call_protection("naked") and not g.call_protection("boot") and g.protection.roll == 0.0, "naked and boot need a run fake")
	_ok(not g.call_protection("nonsense"), "an unknown call does nothing")
	g.snap()
	_ok(not g.call_protection("slide_left") and not g.hot_route(0, "go") and g.protection.call_id == "man", "nothing can be called after the snap")
	g.free()
	# Everybody spread out: there is nobody to keep in or to chip with.
	g = _custom_match(4, OffensePlaybook.custom_pass("t", "t", _empty_set(), _routes()))
	_ok(not g.call_protection("stay") and not g.call_protection("tom") and not g.call_protection("scan"), "an empty backfield has nobody to help")
	g.free()


func test_tom_chips_the_edge() -> void:
	var g := _lined_up(31, "Curl Flat", _rush_call(DL))
	_ok(g.call_protection("tom") and g.off_by_role["Y"].brain is EdgeChip, "the tight end chips when there is one")
	_ok(g.receivers[3] == g.off_by_role["Y"], "and is still a receiver")
	g.trace = true
	g.snap()
	_run(g, 1.5, func() -> bool: return g.off_by_role["Y"].brain is RouteRunner)
	_ok(g.off_by_role["Y"].brain is RouteRunner, "then he goes out on his route")
	_ok(g.events.any(func(e: String) -> bool: return e.contains("Y chips DE2")), "after a bump on the end %s" % [g.events])
	_ok(g.off_by_role["Y"].engaged_with == null, "without getting tied up")
	g.free()
	g = _lined_up(31, "Slants", _rush_call(DL))
	_ok(g.call_protection("tom") and g.rb.brain is EdgeChip and g.receivers[4] == g.rb, "with no tight end the back does it, and gets a route")
	g.free()
	g = _scripted(31, "PA Post")
	g.call_protection("tom")
	_ok(g.rb.brain is RouteRunner, "never the back on a run fake")
	g.free()


func test_naked_and_boot() -> void:
	for id: String in ["naked", "boot"]:
		var g := _lined_up(8, "PA Post", DefensePlaybook.cover_2())
		_ok(g.call_protection(id) and g.protection.roll == -1.0, "%s rolls away from the fake" % id)
		g.snap()
		g.step(1.0 / 60.0)
		var edge := PassProtection.edge(g, -1.0)
		_ok(edge != null and edge.role == "DE1", "the man he rolls at is the left end")
		if id == "naked":
			_ok(g.protection.left_alone == [edge], "a naked leaves exactly him alone")
		else:
			var rg: Player = g.off_by_role["RG"]
			_ok(g.protection.puller == rg and rg.block_target == edge and g.protection.left_alone.is_empty(), "a boot sends the far guard after him")
		g.free()
	# Hands off the stick, he gets outside and can still throw.
	var g := _scripted(8, "PA Naked")
	for d: Player in g.defense:
		d.brain = Brain.new()
	_run(g, 3.2)
	_ok(g.phase == FootballMatch.Phase.QB and g.qb.position.x < g.ball_x - 5.0 and g.qb.position.z > g.los_z, "he rolls out by himself (%.1f)" % (g.qb.position.x - g.ball_x))
	_ok(g.qb_scrambling() and not g.qb.reading, "the defense sees him leave, and he is not standing in to read")
	(g.input as Scripted).throw = {"index": 1, "power": 1.0}
	_run(g, 0.1)
	_ok(g.pass_thrown, "and he can throw on the move")
	g.free()


func test_reading_quarterback() -> void:
	var g := _scripted(71, "Four Verticals")
	var inp := g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	g.step(1.0 / 60.0)
	var qb := g.qb
	_ok(qb.reading and qb.current_anim() == "read", "he starts going through his reads when he has the ball")
	_run(g, 1.2)
	var looks := {}
	for i in 200:
		g.step(1.0 / 60.0)
		looks[snappedf(qb.look_yaw, 0.1)] = true
	_ok(looks.size() >= 3, "his head moves from one receiver to the next")
	inp.mv = Vector2(1.0, 0.0)
	_run(g, 0.4)
	var slow := qb.vel.length()
	_ok(qb.reading and slow < qb.top_speed() * 0.5, "he is slow to get moving (%.1f)" % slow)
	inp.mv = Vector2.ZERO
	inp.flicked = Vector2(-1.0, 0.0)
	g.step(1.0 / 60.0)
	_ok(qb.move == Player.Move.SIDESTEP and qb.reading, "a flick dodges without taking his eyes down")
	var de: Player = g.def_by_role["DE1"]
	de.position = qb.position + Vector3(1.0, 0, 0)
	var ready := TackleResolver.chance(qb, de, true, false)
	qb.reading = false
	_ok(ready < TackleResolver.chance(qb, de, true, false), "and he is harder to catch dodging from it")
	qb.reading = true
	de.position.z = -40.0
	# Sprinting gets him out of it once he is out of the pocket, not before.
	inp.mv = Vector2(1.0, 0.0)
	inp.sprint = true
	_run(g, 0.2)
	_ok(qb.reading and absf(qb.position.x - g.ball_x) < g.POCKET_HALF, "still in it inside the pocket")
	_run(g, 2.0, func() -> bool: return absf(qb.position.x - g.ball_x) > g.POCKET_HALF + 0.3)
	_ok(not qb.reading and qb.current_anim() == "run" and g.phase == FootballMatch.Phase.QB, "sprinting out of the pocket ends it")
	g.free()

	g = _scripted(71, "Four Verticals")
	inp = g.input as Scripted
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	inp.mv = Vector2(0.0, 1.0)
	_run(g, 0.5)
	_ok(g.qb.reading, "walking up in the pocket he is still reading")
	inp.mv = Vector2(0.7, 1.0)       # around his own line
	_run(g, 4.0, func() -> bool: return g.phase == FootballMatch.Phase.CARRIER)
	_ok(g.phase == FootballMatch.Phase.CARRIER and not g.qb.reading, "crossing the line makes him a runner")
	g.free()

	g = _scripted(71, "Four Verticals")
	_freeze_defense(g)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_run(g, 0.5)
	(g.input as Scripted).throw = {"index": 0, "power": 1.0}
	g.step(1.0 / 60.0)
	_ok(g.pass_thrown and not g.qb.reading, "and so does letting go of the ball")
	g.free()


func test_line_menu() -> void:
	var m := LineMenu.new()
	m.show_protection()
	_ok(m.press("left", false) == {"kind": "protection", "id": "slide_left"} and m.open == LineMenu.Open.NONE, "a call closes the menu")
	var found := {}
	for pa: bool in [false, true]:
		m.show_protection()
		for i in m.pages(pa):
			for way: String in ["left", "up", "right"]:
				var at := m.page
				var c := m.press(way, pa)
				if not c.is_empty():
					found[c["id"]] = true
				m.show_protection()
				m.page = at
			m.press("down", pa)
		_ok(m.page == 0, "the pages come round again")
		_ok(found.has("boot") == pa, "naked and boot are there only for play action")
	for id: String in PassProtection.LABELS:
		_ok(found.has(id), "%s is on the menu" % id)
	m.show_hot()
	_ok(m.press("left", false).is_empty(), "a hot route needs a receiver first")
	m.receiver = 2
	_ok(m.press("south", false) == {"kind": "hot", "index": 2, "route": "flat"}, "then a direction or the bottom button")


## "PA Boot" is a built-in play now. Somebody may already have saved one.
func test_saved_play_keeps_its_name() -> void:
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	_ok(book.save_play("PA Boot", "Shotgun", Formations.shotgun(), _routes()) != "", "a new play cannot take a built-in name")
	_ok(book.save_play("Mine", "Shotgun", Formations.shotgun(), _routes()) == "", "any other name is fine")
	var text := FileAccess.get_file_as_string(path).replace("Mine", "PA Boot")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty() and again.plays.size() == 1, "one saved before that is still loaded %s" % [again.problems])
	_remove_playbook(path)


# ---------------------------------------------------------------- franchise

func test_uniform_pattern() -> void:
	for e: Array in TeamNames.POOL:
		var t := TeamData.new()
		t.primary = Color.html(e[3])
		t.secondary = Color.html(e[4])
		_ok(Uniform.problems(t.primary, t.secondary).is_empty(), "%s: the two colours can be told apart" % e[1])
		Uniform.dress(t, Uniform.HOME)
		_ok(t.jersey == t.primary and t.helmet == t.primary and t.accent == t.secondary, "%s wear their primary at home" % e[1])
		_ok(Uniform.contrast(t.numbers, t.jersey) >= Uniform.MIN_CONTRAST, "%s home numbers can be read" % e[1])
		_ok(t.trim == t.secondary and t.pants == t.secondary and t.pants_stripe == t.primary, "%s home trim follows the pattern" % e[1])
		Uniform.dress(t, Uniform.AWAY)
		_ok(t.jersey == Uniform.WHITE and t.helmet == t.primary, "%s wear white away, same helmet" % e[1])
		_ok(Uniform.contrast(t.numbers, t.jersey) >= Uniform.MIN_CONTRAST, "%s away numbers can be read" % e[1])
		_ok(t.pants == t.primary and t.pants_stripe == t.secondary, "%s away pants follow the pattern" % e[1])
	_ok(not Uniform.problems(Color(0.1, 0.2, 0.6), Color(0.12, 0.22, 0.58)).is_empty(), "two near-identical colours are refused")
	# A home team in white: the visitors do not wear white too.
	var home := TeamData.new()
	home.primary = Color(0.96, 0.96, 0.96)
	home.secondary = Color(0.1, 0.1, 0.4)
	var away := TeamData.new()
	away.primary = Color(0.7, 0.1, 0.1)
	away.secondary = Color(0.9, 0.8, 0.2)
	Uniform.dress_game(home, away)
	_ok(not Uniform.alike(home.jersey, away.jersey), "two white jerseys never meet")
	_ok(away.jersey == away.primary, "the visitors wear their colours against a white home side")
	var usual := TeamData.new()
	usual.primary = Color(0.1, 0.3, 0.7)
	usual.secondary = Color(0.9, 0.9, 0.9)
	Uniform.dress_game(usual, away)
	_ok(away.jersey == Uniform.WHITE and usual.jersey == usual.primary, "otherwise home wears colour and away wears white")
	var both := Teams.both(RandomNumberGenerator.new())
	_ok(both[0].kit == Uniform.HOME and both[1].kit == Uniform.AWAY, "the exhibition teams wear the same pattern")


func test_overtime_options() -> void:
	# Overtime switched off: level after four is a tie.
	var gs := GameState.new(120.0, 0)
	gs.overtime = false
	gs.start()
	gs.quarter = 4
	gs.clock = 1.0
	var step := _play_out(gs, Drive.new(40.0), _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "over" and gs.over and gs.winner() == -1, "with overtime off a level game ends as a tie")

	# A playoff game goes to overtime even so, and keeps going.
	gs = GameState.new(120.0, 0)
	gs.overtime = false
	gs.must_have_winner = true
	gs.start()
	gs.quarter = 4
	gs.clock = 1.0
	step = _play_out(gs, Drive.new(40.0), _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "break" and gs.quarter == GameState.OVERTIME and not gs.over, "a game that must have a winner goes to overtime")
	step = gs.next_step()
	_ok(step["kind"] == "drive" and step["team"] == 0, "the opening receiver gets the ball first")
	gs.clock = 1.0
	step = _play_out(gs, Drive.new(40.0), _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "break" and not gs.over and gs.quarter == GameState.OVERTIME + 1, "level after overtime: another period")
	_ok(gs.quarter_text() == "OT" and gs.clock == 120.0, "with a fresh clock")
	step = gs.next_step()
	_ok(step["kind"] == "drive" and step["team"] == 1, "and the other team gets the ball first this time")
	var kick := _result("field_goal", 70.0)
	kick.good = true
	kick.kick_dist = 47.0
	step = _play_out(gs, Drive.new(70.0), kick)
	_ok(step["kind"] == "over" and gs.winner() == 1, "the first score still wins")

	# Without the flag one overtime period is all there is.
	gs = GameState.new(120.0, 0)
	gs.start()
	gs.quarter = GameState.OVERTIME
	gs.clock = 1.0
	step = _play_out(gs, Drive.new(40.0), _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "over" and gs.winner() == -1, "an ordinary game can still end level after overtime")


func _league(n: int) -> LeagueRules:
	var ids: Array[int] = []
	for i in n:
		ids.append(i)
	return LeagueRules.defaults(ids)


func _played(home: int, away: int, hs: int, as_: int) -> Dictionary:
	var g := ScheduleMaker.game(home, away)
	g["hs"] = hs
	g["as"] = as_
	g["done"] = true
	return g


func test_schedules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for n: int in [4, 5, 6, 8, 9, 12, 16, 17, 24, 32]:
		var rules := _league(n)
		var made := ScheduleMaker.build(rules, rng)
		var weeks: Array = made["weeks"]
		var notes: Array = made["notes"]
		_ok(ScheduleMaker.problems(weeks).is_empty(), "%d teams: nobody plays twice in a week" % n)
		var per := ScheduleMaker.games_per_team(weeks)
		var short := 0
		for id: int in rules.team_ids():
			if int(per.get(id, 0)) != rules.games:
				short += 1
		_ok(short == (1 if (n * rules.games) % 2 == 1 else 0), "%d teams: everybody plays %d games (%d do not)" % [n, rules.games, short])
		_ok(weeks.size() >= rules.games, "%d teams: at least as many weeks as games" % n)
		# Division rivals meet as often as asked, when there was room for it.
		var left_out := false
		for line: String in notes:
			if line.contains("left out"):
				left_out = true
		if not left_out:
			var meetings := {}
			for week: Array in weeks:
				for g: Dictionary in week:
					var key := "%d-%d" % [mini(g["h"], g["a"]), maxi(g["h"], g["a"])]
					meetings[key] = int(meetings.get(key, 0)) + 1
			var wrong := 0
			var ids := rules.team_ids()
			for i in ids.size():
				for j in range(i + 1, ids.size()):
					if rules.same_division(ids[i], ids[j]) and int(meetings.get("%d-%d" % [ids[i], ids[j]], 0)) < rules.division_games:
						wrong += 1
			_ok(wrong == 0, "%d teams: division rivals meet %d times (%d pairs do not)" % [n, rules.division_games, wrong])

	# Weeks off.
	var rules := _league(8)
	rules.byes = 1
	var made := ScheduleMaker.build(rules, rng)
	var weeks: Array = made["weeks"]
	_ok(weeks.size() == rules.games + 1, "one week off each makes the season a week longer (%d weeks)" % weeks.size())
	var off := {}
	for week: Array in weeks:
		var busy := {}
		for g: Dictionary in week:
			busy[g["h"]] = true
			busy[g["a"]] = true
		for id: int in rules.team_ids():
			if not busy.has(id):
				off[id] = int(off.get(id, 0)) + 1
	var each := true
	for id: int in rules.team_ids():
		if int(off.get(id, 0)) != 1:
			each = false
	_ok(each, "and every team has exactly one week off: %s" % [off])
	_ok((weeks[0] as Array).size() == 4 and (weeks.back() as Array).size() == 4, "nobody is off in the first or the last week")

	# More division and conference games than fit: said so, and still playable.
	rules = _league(12)
	rules.games = 6
	rules.division_games = 2
	rules.conference_games = 2
	made = ScheduleMaker.build(rules, rng)
	_ok(not (made["notes"] as Array).is_empty(), "games that cannot fit are reported")
	var per := ScheduleMaker.games_per_team(made["weeks"])
	var six := true
	for id: int in rules.team_ids():
		if int(per.get(id, 0)) != 6:
			six = false
	_ok(six, "and every team still plays six")

	# Home and away come out about even.
	rules = _league(10)
	made = ScheduleMaker.build(rules, rng)
	var homes := {}
	for week: Array in made["weeks"]:
		for g: Dictionary in week:
			homes[g["h"]] = int(homes.get(g["h"], 0)) + 1
	var fair := true
	for id: int in rules.team_ids():
		if absi(2 * int(homes.get(id, 0)) - rules.games) > 3:
			fair = false
	_ok(fair, "home games are shared out: %s of %d" % [homes, rules.games])


func test_schedule_edits() -> void:
	var weeks: Array = [[ScheduleMaker.game(0, 1), ScheduleMaker.game(2, 3)], [_played(1, 0, 7, 3)]]
	_ok(ScheduleMaker.flip(weeks, 0, 0) and weeks[0][0]["h"] == 1 and weeks[0][0]["a"] == 0, "flip swaps home and away")
	_ok(ScheduleMaker.swap(weeks, 0, 0, 1), "two games of a week can trade visitors")
	_ok(weeks[0][0]["h"] == 1 and weeks[0][0]["a"] == 3 and weeks[0][1]["h"] == 2 and weeks[0][1]["a"] == 0, "and they do: %s" % [weeks[0]])
	_ok(ScheduleMaker.problems(weeks).is_empty(), "the week is still playable")
	_ok(not ScheduleMaker.flip(weeks, 1, 0), "a game that has been played cannot be changed")
	_ok(not ScheduleMaker.swap(weeks, 0, 0, 0) and not ScheduleMaker.swap(weeks, 0, 0, 5) and not ScheduleMaker.flip(weeks, 9, 0), "nonsense is refused")
	_ok(not ScheduleMaker.problems([[ScheduleMaker.game(0, 1), ScheduleMaker.game(1, 2)]]).is_empty(), "a team twice in a week is a problem")


## Four teams, divisions [0, 1] and [2, 3]. Teams 0 and 1 finish 2-1: 1 beat 0,
## but 0 has much the better point difference.
func _table_rules() -> LeagueRules:
	var rules := LeagueRules.new()
	rules.conferences = [{"name": "League", "divisions": [{"name": "A", "teams": [0, 1]}, {"name": "B", "teams": [2, 3]}]}]
	return rules


func _table_games() -> Array:
	return [[
		_played(1, 0, 14, 13), _played(0, 2, 30, 0), _played(0, 3, 28, 0),
		_played(1, 2, 10, 7), _played(3, 1, 17, 3),
	]]


func test_standings_and_tiebreakers() -> void:
	var rules := _table_rules()
	var t := Standings.compute(rules, _table_games())
	_ok(t.record(0) == "2-1" and t.record(1) == "2-1" and t.record(2) == "0-2" and t.record(3) == "1-1", "records add up")
	_near(t.win_pct(0), 2.0 / 3.0, "win percentage")
	_ok(t.rows[0]["pf"] == 71 and t.rows[0]["pa"] == 14, "points for and against")
	_ok(t.rows[0]["dw"] == 0 and t.rows[0]["dl"] == 1 and t.rows[1]["dw"] == 1, "division records")
	_ok(t.streak(0) == "W2" and t.streak(1) == "L1", "streaks: %s %s" % [t.streak(0), t.streak(1)])
	_near(t.stat(0, "pd_pg"), 19.0, "point difference per game")
	_near(t.stat(0, "sos"), (2.0 / 3.0 + 0.0 + 0.5) / 3.0, "strength of schedule is the opponents' win percentage")
	_near(t.stat(0, "sov"), 0.25, "strength of victory is that of the teams beaten")
	_ok(t.rank([0, 1, 2, 3]) == [1, 0, 3, 2], "head-to-head comes first: %s" % [t.rank([0, 1, 2, 3])])

	# Take head-to-head and division record away and point difference decides.
	rules.tiebreakers[0]["on"] = false
	rules.tiebreakers[1]["on"] = false
	_ok(Standings.compute(rules, _table_games()).rank([0, 1, 2, 3]) == [0, 1, 3, 2], "then point difference")
	# The order of the list is the order they are tried in.
	rules = _table_rules()
	var diff: Dictionary = rules.tiebreakers[3]
	rules.tiebreakers.remove_at(3)
	rules.tiebreakers.insert(0, diff)
	_ok(diff["id"] == "diff" and Standings.compute(rules, _table_games()).rank([0, 1]) == [0, 1], "moving a tiebreaker up makes it count first")

	# Nothing left but the coin: the same answer every time.
	rules = _table_rules()
	for tb: Dictionary in rules.tiebreakers:
		tb["on"] = false
	var a := Standings.compute(rules, _table_games(), 7).rank([0, 1])
	_ok(a == Standings.compute(rules, _table_games(), 7).rank([0, 1]), "the coin flip is repeatable")

	# Table points: three for a win, one for a tie.
	rules = _table_rules()
	rules.points = [3.0, 1.0, 0.0]
	var games := _table_games()
	(games[0] as Array).append(_played(2, 3, 10, 10))
	t = Standings.compute(rules, games)
	_near(t.table_points(3), 4.0, "three for a win and one for a tie")
	_ok(t.record(3) == "1-1-1" and t.record(2) == "0-2-1", "ties are counted")
	_near(t.score(3), 4.0 / 3.0, "ranked on points per game")

	# A formula of one's own.
	rules = _table_rules()
	rules.seed_mode = "formula"
	for term: Dictionary in rules.formula:
		term["weight"] = 1.0 if term["stat"] == "pd_pg" else 0.0
	t = Standings.compute(rules, _table_games())
	_near(t.score(0), 19.0, "the formula score")
	_ok(t.rank([0, 1, 2, 3]) == [0, 1, 3, 2], "point difference alone: %s" % [t.rank([0, 1, 2, 3])])
	for term: Dictionary in rules.formula:
		term["weight"] = {"win_pct": 1.0, "pa_pg": -0.1}.get(term["stat"], 0.0)
	t = Standings.compute(rules, _table_games())
	_near(t.score(1), 2.0 / 3.0 - 0.1 * (37.0 / 3.0), "weights can be negative")
	for term: Dictionary in rules.formula:
		term["weight"] = 0.0
	_ok(not rules.problems([0, 1, 2, 3]).is_empty(), "a formula with no weights is a problem")


func test_seeding_rules() -> void:
	var rules := _table_rules()
	rules.playoff_teams = 2
	var t := Standings.compute(rules, _table_games())
	_ok(t.division_winners([0, 1, 2, 3]) == [1, 3], "division winners: %s" % [t.division_winners([0, 1, 2, 3])])
	_ok(Seeding.field(t, [0, 1, 2, 3]) == [1, 3], "division winners are in ahead of a better runner-up")
	rules.winners_qualify = false
	_ok(Seeding.field(t, [0, 1, 2, 3]) == [1, 0], "unless that is switched off")
	rules.winners_qualify = true
	rules.playoff_teams = 3
	_ok(Seeding.field(t, [0, 1, 2, 3]) == [1, 3, 0], "winners are seeded first")
	rules.winners_first = false
	_ok(Seeding.field(t, [0, 1, 2, 3]) == [1, 0, 3], "or where their record puts them")
	rules.playoff_teams = 9
	_ok(Seeding.field(t, [0, 1, 2, 3]).size() == 4, "a field cannot be bigger than the league")


func test_brackets() -> void:
	_ok(LeagueRules.standard_slots(2) == [1, 2] and LeagueRules.standard_slots(4) == [1, 4, 2, 3], "small brackets")
	_ok(LeagueRules.standard_slots(8) == [1, 8, 4, 5, 2, 7, 3, 6], "1 v 8, 4 v 5, 2 v 7, 3 v 6")
	_ok(LeagueRules.bracket_size(6) == 8 and LeagueRules.bracket_size(8) == 8 and LeagueRules.bracket_size(2) == 2, "bracket sizes")
	var rules := LeagueRules.new()
	var seeds := [10, 11, 12, 13, 14, 15]

	# Six teams, fixed: the top two have byes.
	var b := Bracket.make("Test", seeds, rules.layout(6), false, "seed", {})
	_ok(b.rounds[0].size() == 4 and b.pending() == [1, 3], "two games to play, two byes: %s" % [b.pending()])
	_ok(b.rounds[0][0]["win"] == 0 and b.rounds[0][2]["win"] == 1, "the top two seeds go through")
	_ok(not b.record(1, 14, 14), "a level playoff score is refused")
	_ok(b.record(1, 20, 10) and b.record(3, 3, 30), "results go in")
	_ok(b.rounds.size() == 2 and b.rounds[1][0]["a"] == 0 and b.rounds[1][0]["b"] == 3, "seed 1 meets the 4 v 5 winner")
	_ok(b.rounds[1][1]["a"] == 1 and b.rounds[1][1]["b"] == 5, "seed 2 meets the 3 v 6 winner, here the sixth seed")
	_ok(b.eliminated(14) and b.eliminated(12) and not b.eliminated(15) and not b.eliminated(10), "losers are out")
	b.record(0, 7, 10)
	b.record(1, 21, 20)
	_ok(b.rounds.size() == 3 and b.pending() == [0] and b.champion() == -1, "then the final")
	b.record(0, 6, 9)
	_ok(b.finished() and b.champion() == 11, "and a champion: %d" % b.champion())

	# The same results reseeded: the top seed gets the worst survivor.
	b = Bracket.make("Test", seeds, rules.layout(6), true, "seed", {})
	b.record(1, 20, 10)
	b.record(3, 3, 30)
	_ok(b.rounds[1][0]["a"] == 0 and b.rounds[1][0]["b"] == 5, "reseeded: 1 v 6")
	_ok(b.rounds[1][1]["a"] == 1 and b.rounds[1][1]["b"] == 3, "reseeded: 2 v 4")

	# A hand-made first round.
	rules.slots = [1, 2, 3, 4]
	b = Bracket.make("Test", [10, 11, 12, 13], rules.layout(4), false, "seed", {})
	_ok(b.rounds[0][0]["a"] == 0 and b.rounds[0][0]["b"] == 1 and b.rounds[0][1]["a"] == 2, "a layout made by hand is used")
	_ok(rules.layout(8) == LeagueRules.standard_slots(8), "but not for a bracket of another size")
	rules.slots = [1, 1, 2, 3]
	_ok(rules.layout(4) == [1, 4, 2, 3], "and not if it is not a proper layout")

	# Who is at home.
	b = Bracket.make("Test", [10, 11], [1, 2], false, "seed", {10: 5, 11: 2})
	_ok(b.sides(b.rounds[0][0]) == [0, 1], "the higher seed is at home")
	b = Bracket.make("Test", [10, 11], [1, 2], false, "record", {10: 5, 11: 2})
	_ok(b.sides(b.rounds[0][0]) == [1, 0], "or the team with the better record")

	# Saved and loaded half-way.
	b = Bracket.make("Test", seeds, LeagueRules.standard_slots(8), false, "seed", {})
	b.record(1, 20, 10)
	var again := Bracket.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	_ok(again.pending() == [3] and again.seeds == b.seeds and again.rounds[0][1]["win"] == 3, "a bracket survives being saved")
	_ok(Bracket.round_name(1) == "Final" and Bracket.round_name(2) == "Semifinals" and Bracket.round_name(8) == "Round of 16", "round names")


func test_conference_playoffs() -> void:
	var rules := _league(8)
	_ok(rules.conferences.size() == 2 and rules.scope == "conference", "eight teams: two conferences, a bracket each")
	rules.playoff_teams = 2
	var t := Standings.compute(rules, [])
	var po := Playoffs.start(t)
	_ok(po.brackets.size() == 2 and po.final == null and po.pending().size() == 2, "two conference finals to play")
	_ok(po.stage() == "Conference final", "called that: %s" % po.stage())
	for e: Dictionary in po.pending():
		_ok(rules.same_conference(e["home"], e["away"]), "between teams of the same conference")
		po.record(e, 24, 17)
	_ok(po.final != null and po.champion() == -1 and po.pending().size() == 1, "then the champions meet")
	_ok(po.stage() == "Championship", "in the championship")
	var last: Dictionary = po.pending()[0]
	_ok(not rules.same_conference(last["home"], last["away"]), "one from each conference")
	po.record(last, 10, 13)
	_ok(po.champion() == last["away"], "and the winner is the champion")
	_ok(po.made_it(last["home"]) and not po.alive(last["home"]) and po.alive(last["away"]), "the loser is out")
	var again := Playoffs.from_dict(JSON.parse_string(JSON.stringify(po.to_dict())))
	_ok(again.champion() == po.champion() and again.brackets.size() == 2, "the playoffs survive being saved")

	rules.scope = "league"
	rules.playoff_teams = 6
	po = Playoffs.start(t)
	_ok(po.brackets.size() == 1 and po.brackets[0].seeds.size() == 6 and po.pending().size() == 2, "or one bracket for the whole league")


func _roster(rng: RandomNumberGenerator, first_id: int = 1) -> FranchiseTeam:
	var team := FranchiseTeam.new()
	var id := first_id
	for p: PlayerData in PlayerGen.pool(1, 1.0, false, rng):
		p.id = id
		id += 1
		team.add(p, rng)
	team.depth.auto(team.players)
	return team


func test_snake_draft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var players := PlayerGen.pool(3, 1.1, false, rng)
	for i in players.size():
		players[i].id = i + 1
	var d := SnakeDraft.make("fantasy", [7, 8, 9], Ratings.ROSTER_SIZE, players)
	var order: Array[int] = []
	for n in 9:
		order.append(d.team_at(n))
	_ok(order == [7, 8, 9, 9, 8, 7, 7, 8, 9], "the order turns round every round: %s" % [order])
	_ok(d.pool[0].ovr >= d.pool[1].ovr and d.pool[1].ovr >= d.pool[50].ovr, "the board is best first")
	var teams := {}
	for id: int in [7, 8, 9]:
		var t := FranchiseTeam.new()
		t.id = id
		teams[id] = t
	_ok(not d.pick(teams[8], d.pool[0], rng), "nobody picks out of turn")
	_ok(d.pick(teams[7], d.pool[0], rng) and d.on_clock() == 8 and d.picks_until(7) == 4 and d.picks_until(8) == 0, "a pick moves the draft on")
	while not d.done():
		var t: FranchiseTeam = teams[d.on_clock()]
		d.pick(t, d.choice(t, rng), rng)
	for id: int in teams:
		var t: FranchiseTeam = teams[id]
		_ok(t.players.size() == Ratings.ROSTER_SIZE, "team %d drafted %d" % [id, t.players.size()])
		_ok(t.counts() == Ratings.QUOTA, "team %d filled every position: %s" % [id, t.counts()])
	_ok(Ratings.QUOTA.values().reduce(func(a: int, b: int) -> int: return a + b) == Ratings.ROSTER_SIZE, "the quota adds up to 53")

	# With only as many picks as jobs to fill, each pick must fill one.
	players = PlayerGen.pool(1, 1.5, false, rng)
	for i in players.size():
		players[i].id = i + 1
	var total := 0
	for pos: String in Ratings.MINIMUM:
		total += int(Ratings.MINIMUM[pos])
	d = SnakeDraft.make("fantasy", [1], total, players)
	var solo := FranchiseTeam.new()
	solo.id = 1
	var qbs: Array[PlayerData] = []
	for p: PlayerData in d.pool:
		if p.pos == "QB":
			qbs.append(p)
	_ok(d.can_pick(solo, qbs[0]) and d.pick(solo, qbs[0], rng), "the first quarterback is fine")
	_ok(not d.can_pick(solo, qbs[1]) and not d.pick(solo, qbs[1], rng), "a second is not, with no pick to spare")
	while not d.done():
		d.pick(solo, d.choice(solo, rng), rng)
	solo.depth.auto(solo.players)
	_ok(solo.depth.problems(solo.players).is_empty(), "23 picks are enough to field a team: %s" % [solo.depth.problems(solo.players)])

	# Rookies: anyone can be taken, and it survives a save.
	d = SnakeDraft.make("rookie", [1, 2], 3, PlayerGen.pool(1, 0.3, true, rng))
	_ok(d.total() == 6 and d.can_pick(solo, d.pool[0]), "a rookie draft has no such rule")
	var by_id := {}
	for i in d.pool.size():
		d.pool[i].id = 900 + i
		by_id[900 + i] = d.pool[i]
	var again := SnakeDraft.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())), by_id)
	_ok(again.kind == "rookie" and again.order == d.order and again.pool.size() == d.pool.size() and again.rounds == 3, "a draft survives being saved")


func test_depth_chart() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var team := _roster(rng)
	_ok(team.players.size() == Ratings.ROSTER_SIZE and team.problems().is_empty(), "a full roster can play: %s" % [team.problems()])
	var line := team.lineup()
	_ok(line.size() == 23, "23 starters")
	var seen := {}
	for role: String in line:
		var p: PlayerData = line[role]
		_ok(DepthChart.allowed(role, p), "%s can play %s" % [p.pos, role])
		_ok(not seen.has(p.id), "nobody starts twice")
		seen[p.id] = true
	var numbers := {}
	for p: PlayerData in team.players:
		numbers[p.number] = true
	_ok(numbers.size() == Ratings.ROSTER_SIZE, "53 different shirt numbers")
	_ok(team.overall() > 50 and team.overall() < 99, "the starters have an overall: %d" % team.overall())

	# The best quarterback starts; promoting the backup swaps them.
	var qbs: Array = team.depth.slots["QB"]
	_ok(qbs.size() == 3, "three quarterbacks on the chart")
	var first := team.find(qbs[0])
	var second := team.find(qbs[1])
	_ok(first.ovr >= second.ovr, "the better one starts")
	_ok(team.depth.place("QB", second.id, 0, team.players) and team.depth.starter("QB") == second.id, "a backup can be made the starter")
	_ok(team.depth.slots["QB"][1] == first.id, "and the old starter is next up")
	team.depth.move("QB", 1, -1, team.players)
	_ok(team.depth.starter("QB") == first.id, "moving a man up works too")
	var wr := team.find(team.depth.starter("X"))
	_ok(not team.depth.place("QB", wr.id, 0, team.players), "a receiver cannot play quarterback")

	# Starting the X receiver in the slot takes him out of X.
	_ok(team.depth.place("H", wr.id, 0, team.players) and team.depth.starter("H") == wr.id, "a starter can be moved to another place")
	_ok(team.depth.starter("X") != wr.id and team.depth.starter("X") >= 0, "and somebody else takes his old one")
	_ok(team.depth.problems(team.players).is_empty(), "the chart is still whole")
	# A man playing his own position is preferred to a better one borrowed
	# from somewhere else, so no position is robbed to fill another.
	for role: String in DepthChart.ORDER:
		var starter := team.find(team.depth.starter(role))
		if role != "H":
			_ok(starter.pos == DepthChart.ALLOWED[role][0], "%s is played by a %s" % [role, DepthChart.ALLOWED[role][0]])

	# Losing the only kicker leaves a hole that is reported.
	var k := team.find(team.depth.starter("K"))
	team.remove(k.id)
	_ok(not team.problems().is_empty() and team.lineup().size() == 22, "no kicker, no game: %s" % [team.problems()])
	team.depth.auto(team.players)
	var again := DepthChart.from_dict(JSON.parse_string(JSON.stringify(team.depth.to_dict())))
	_ok(again.starter("QB") == team.depth.starter("QB") and again.slots["CB1"] == team.depth.slots["CB1"], "a chart survives being saved")


func test_quick_sim() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var good := {}
	var poor := {}
	for role: String in FC.OFF_ROLES + FC.DEF_ROLES + [FC.KICKER]:
		good[role] = PlayerGen.make(Ratings.ROLE_POS[role], 88, 27, 0, rng)
		poor[role] = PlayerGen.make(Ratings.ROLE_POS[role], 62, 27, 0, rng)
		_ok(absi((good[role] as PlayerData).ovr - 88) <= 2, "a player can be made to order (%s: %d)" % [role, (good[role] as PlayerData).ovr])
	var ug := Ratings.units(good)
	var up := Ratings.units(poor)
	_ok(ug["offense"] > up["offense"] + 10.0 and ug["defense"] > up["defense"] + 10.0, "better players make better units")
	var wins := 0
	var points := 0
	for i in 300:
		var r := QuickSim.play(good, poor, 300.0, true, true, rng)
		_ok(r["hs"] != r["as"], "a game that must have a winner has one")
		wins += int(r["hs"] > r["as"])
		points += int(r["hs"]) + int(r["as"])
	_ok(wins > 255, "the much better team nearly always wins (%d of 300)" % wins)
	var ties := 0
	var even := 0
	points = 0
	for i in 600:
		var r := QuickSim.play(good, good, 300.0, false, false, rng)
		ties += int(r["hs"] == r["as"])
		even += int(r["hs"] > r["as"])
		points += int(r["hs"]) + int(r["as"])
		_ok(not r["ot"], "no overtime when it is switched off")
	_ok(ties > 0 and ties < 60, "level games happen now and then without overtime (%d of 600)" % ties)
	_ok(even > 250 and even < 400, "even teams split their games, home a little ahead (%d of 600)" % even)
	_near(float(points) / 1200.0, 28.0, "even teams score like the real engine does", 7.0)
	var short := 0
	for i in 200:
		var r := QuickSim.play(good, good, 120.0, true, false, rng)
		short += int(r["hs"]) + int(r["as"])
	_ok(float(short) / 400.0 < float(points) / 1200.0 * 0.6, "shorter quarters mean fewer points")


func test_aging() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var young := 0
	var old := 0
	for i in 200:
		var kid := PlayerGen.make("WR", 65, 22, 12, rng)
		young += Offseason.age_player(kid, rng)
		_ok(kid.age == 23 and kid.ovr <= kid.potential, "a year older, and not past his ceiling")
		var vet := PlayerGen.make("WR", 80, 33, 0, rng)
		old += Offseason.age_player(vet, rng)
	_ok(young > 150, "young players with room improve (%+d over 200)" % young)
	_ok(old < -100, "old players decline (%+d over 200)" % old)
	var p := PlayerGen.make("RB", 75, 28, 0, rng)
	_ok(not Offseason.retires(p, rng), "nobody retires at 28")
	var years := 0
	while not Offseason.retires(p, rng) and years < 30:
		Offseason.age_player(p, rng)
		years += 1
	_ok(p.age >= 31 and p.age <= 40, "everybody retires in the end (at %d)" % p.age)
	var rookies := PlayerGen.pool(4, 0.2, true, rng)
	var room := 0
	for r: PlayerData in rookies:
		room += r.potential - r.ovr
		_ok(r.age >= 21 and r.age <= 23, "rookies are young")
	_ok(room > rookies.size() * 5, "and have room to grow")

	# The computer brings any roster back to the quota.
	var team := _roster(rng)
	var free: Array[PlayerData] = PlayerGen.pool(1, 0.5, false, rng)
	var next := [5000]
	for f: PlayerData in free:
		f.id = next[0]
		next[0] += 1
	for i in 6:
		team.remove(team.players[0].id)
	for extra: PlayerData in PlayerGen.pool(1, 0.2, true, rng):
		extra.id = next[0]
		next[0] += 1
		team.add(extra, rng)
	var made := Offseason.settle_roster(team, free, rng, func() -> int:
		next[0] += 1
		return next[0])
	_ok(team.players.size() == Ratings.ROSTER_SIZE and team.counts() == Ratings.QUOTA, "back to 53, right at every position")
	_ok(team.problems().is_empty() and not (made["signed"] as Array).is_empty(), "and able to play")


func test_alignment_edits() -> void:
	var rules := _league(12)
	_ok(rules.conferences.size() == 2 and rules.team_ids().size() == 12 and rules.problems(rules.team_ids()).is_empty(), "twelve teams line up")
	var ids := rules.team_ids()
	_ok(rules.same_division(0, 1) and not rules.same_conference(0, 11), "teams know their division and conference")
	rules.swap_teams(0, 11)
	_ok(rules.same_division(11, 1) and not rules.same_division(0, 1) and rules.team_ids().size() == 12, "two teams can swap places")
	rules.add_division(0)
	_ok(not rules.problems(ids).is_empty(), "an empty division is a problem")
	rules.move_team(5, 0, (rules.conferences[0]["divisions"] as Array).size() - 1)
	_ok(rules.problems(ids).is_empty() and rules.division_teams(5) == [5], "until a team is moved into it")
	rules.remove_division(0, (rules.conferences[0]["divisions"] as Array).size() - 1)
	_ok(rules.team_ids().size() == 12 and rules.problems(ids).is_empty(), "removing a division keeps its teams")
	rules.add_conference()
	rules.move_team(3, 2, 0)
	rules.move_team(4, 2, 0)
	_ok(rules.conferences.size() == 3 and rules.scopes().size() == 3 and rules.problems(ids).is_empty(), "a third conference gets its own bracket")
	rules.remove_conference(2)
	_ok(rules.conferences.size() == 2 and rules.team_ids().size() == 12, "removing a conference keeps its teams")
	rules.balance()
	var sizes: Array[int] = []
	for c: Dictionary in rules.conferences:
		for d: Dictionary in c["divisions"]:
			sizes.append((d["teams"] as Array).size())
	_ok(sizes.max() - sizes.min() <= 1, "evening out leaves divisions within one of each other: %s" % [sizes])
	rules.sync_teams([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 20, 21, 22])
	_ok(rules.team_ids().size() == 13 and rules.where(10)[0] == -1 and rules.where(22)[0] >= 0, "teams can come and go")
	var again := LeagueRules.from_dict(JSON.parse_string(JSON.stringify(rules.to_dict())))
	_ok(JSON.stringify(again.to_dict()) == JSON.stringify(rules.to_dict()), "the rules survive being saved")


func test_franchise_round_trip() -> void:
	var f := Franchise.create("Round Trip", 6, 99)
	_ok(f.phase == Franchise.Phase.SETUP and f.teams.size() == 6 and f.user().is_human, "a new league is in setup with a team for the person")
	_ok(f.setup_problems().is_empty(), "and has nothing wrong with it: %s" % [f.setup_problems()])
	f.teams[1].nickname = f.teams[0].nickname
	f.teams[1].city = f.teams[0].city
	_ok(not f.team_problems().is_empty() and not f.begin_fantasy_draft(), "two teams with one name cannot draft")
	TeamNames.apply(f.teams[1], TeamNames.unused(f.teams))
	f.teams[2].secondary = f.teams[2].primary
	_ok(not f.team_problems().is_empty(), "nor a team whose two colours are the same")
	f.teams[2].secondary = Color(0.95, 0.95, 0.2)
	f.set_team_count(5)
	f.set_team_count(6)
	_ok(f.teams.size() == 6 and f.setup_problems().is_empty(), "teams can be taken away and added")
	_ok(f.colour_clashes().is_empty(), "the ready-made teams are easy to tell apart: %s" % [f.colour_clashes()])
	var own_colour := f.teams[4].primary
	f.teams[4].primary = f.teams[3].primary.lightened(0.04)
	_ok(f.colour_clashes().size() == 1 and f.colour_clashes(f.teams[4].id).size() == 1 and f.colour_clashes(f.teams[0].id).is_empty(),
		"two teams in nearly the same colour are pointed out, to those two only")
	_ok(f.setup_problems().is_empty(), "but that does not stop the league")
	f.teams[4].primary = own_colour
	_ok(f.begin_fantasy_draft(), "then the draft starts")
	_ok(JSON.stringify(Franchise.from_dict(JSON.parse_string(JSON.stringify(f.to_dict()))).to_dict()) == JSON.stringify(f.to_dict()), "a draft in progress survives being saved")
	f.draft_finish()
	_ok(f.start_season(), "and the season")
	f.sim_week()
	f.sim_week()
	var text := JSON.stringify(f.to_dict())
	var again := Franchise.from_dict(JSON.parse_string(text))
	_ok(JSON.stringify(again.to_dict()) == text, "a season in progress survives being saved")
	_ok(again.standings().record(again.user_team) == f.standings().record(f.user_team), "with the same standings")
	f.sim_season()
	f.sim_playoffs()
	_ok(f.phase == Franchise.Phase.OFFSEASON and not (f.report.get("changes", []) as Array).is_empty(), "the offseason reports what changed")
	text = JSON.stringify(f.to_dict())
	_ok(JSON.stringify(Franchise.from_dict(JSON.parse_string(text)).to_dict()) == text, "an offseason survives being saved")
	_ok(not f.release_player(f.user().players[0].id), "players cannot be released in the offseason")
	var last_table := f.standings().rank(f.team_ids())
	var champs := f.champion
	f.begin_rookie_draft()
	var first_round: Array[int] = []
	for i in f.teams.size():
		first_round.append(f.draft.team_at(i))
	last_table.erase(champs)
	_ok(first_round[-1] == champs and first_round[0] == last_table[-1], "the rookie draft goes worst record first, champions last")
	_ok(f.draft.team_at(f.teams.size()) == champs, "and turns round for the second round")
	f.draft_finish()
	_ok(f.phase == Franchise.Phase.CUTS and f.user().players.size() > Ratings.ROSTER_SIZE, "after the rookie draft the roster is too big")
	var worst: PlayerData = f.user().players[0]
	for p: PlayerData in f.user().players:
		if p.pos == "LB" and (worst.pos != "LB" or p.ovr < worst.ovr):
			worst = p
	var free_before := f.free_agents.size()
	_ok(f.release_player(worst.id) and f.user().find(worst.id) == null and f.free_agents.size() == free_before + 1, "a released player becomes a free agent")
	_ok(f.sign_player(worst.id) and f.user().find(worst.id) != null and worst.number > 0, "and can be signed back")
	f.auto_manage()
	_ok(f.finish_cuts() and f.phase == Franchise.Phase.PRESEASON, "then on to the preseason")
	_ok(f.status().contains("Season 2"), "of season two: %s" % f.status())


## Three conferences of `per` teams, each one division.
func _three_conferences(per: int) -> LeagueRules:
	var rules := LeagueRules.new()
	rules.conferences = []
	for ci in 3:
		var teams: Array = []
		for k in per:
			teams.append(ci * per + k)
		rules.conferences.append({"name": ["East", "West", "North"][ci], "divisions": [{"name": "All", "teams": teams}]})
	return rules


## Per team id: [games in the division, other conference games, games outside].
func _mix(rules: LeagueRules, weeks: Array) -> Dictionary:
	var out := {}
	for id: int in rules.team_ids():
		out[id] = [0, 0, 0]
	for week: Array in weeks:
		for g: Dictionary in week:
			var kind := 0 if rules.same_division(g["h"], g["a"]) else (1 if rules.same_conference(g["h"], g["a"]) else 2)
			out[g["h"]][kind] += 1
			out[g["a"]][kind] += 1
	return out


func _meetings(weeks: Array, a: int, b: int) -> int:
	var count := 0
	for week: Array in weeks:
		for g: Dictionary in week:
			if (g["h"] == a and g["a"] == b) or (g["h"] == b and g["a"] == a):
				count += 1
	return count


func test_conference_schedules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Every conference keeps to itself: a double round robin and nothing else.
	for per: int in [6, 7, 9]:
		var rules := _three_conferences(per)
		rules.division_games = 2
		rules.outside_games = 0
		rules.games = 2 * (per - 1)
		var made := ScheduleMaker.build(rules, rng)
		var mix := _mix(rules, made["weeks"])
		var wrong := 0
		for id: int in mix:
			if mix[id] != [2 * (per - 1), 0, 0]:
				wrong += 1
		_ok(wrong == 0 and ScheduleMaker.problems(made["weeks"]).is_empty(), "three closed conferences of %d: only division games (%d teams wrong)" % [per, wrong])
		_ok(_meetings(made["weeks"], 0, 1) == 2 and _meetings(made["weeks"], per, 2 * per - 1) == 2, "and everybody meets twice")
		if per % 2 == 0:
			_ok((made["weeks"] as Array).size() == rules.games and (made["notes"] as Array).is_empty(), "in as many weeks as games: %s" % [made["notes"]])

	# More than four meetings, and a season that grows to hold them.
	var big := _three_conferences(8)
	big.games = 10
	big.division_games = 2
	big.outside_games = 0
	for k in 4:
		big.step_sched(-1, "division_games", 1)
	_ok(big.division_games == 6 and big.games == 40, "six meetings each makes it %d games" % big.games)
	for k in 10:
		big.step_sched(-1, "division_games", 1)
	_ok(big.division_games == LeagueRules.MAX_MEETINGS, "up to %d meetings" % LeagueRules.MAX_MEETINGS)
	big.step_sched(-1, "outside_games", -1)
	_ok(big.outside_games == -1, "games outside can go back to 'what is left over'")

	# A set number of games outside for everybody.
	var rules := _three_conferences(6)
	rules.games = 13
	rules.division_games = 2
	rules.outside_games = 3
	var made := ScheduleMaker.build(rules, rng)
	var mix := _mix(rules, made["weeks"])
	var wrong := 0
	for id: int in mix:
		if mix[id] != [10, 0, 3]:
			wrong += 1
	_ok(wrong == 0 and (made["notes"] as Array).is_empty(), "three games outside each: %d teams wrong, %s" % [wrong, made["notes"]])

	# Each conference with numbers of its own: the East keeps to itself, the
	# other two play each other twice more.
	rules.set_split_games(true)
	_ok(rules.sched(0) == rules.sched(-1), "a conference starts from the league's numbers")
	rules.step_sched(0, "outside_games", -3)
	rules.step_sched(0, "games", -3)
	rules.step_sched(1, "outside_games", -1)
	rules.step_sched(1, "games", -1)
	rules.step_sched(2, "outside_games", -1)
	rules.step_sched(2, "games", -1)
	_ok(rules.sched(0)["games"] == 10 and rules.sched(0)["outside_games"] == 0 and rules.sched(1)["games"] == 12 and rules.most_games() == 12, "each conference has its own")
	_ok(rules.games == 13, "and the league's numbers are left alone")
	made = ScheduleMaker.build(rules, rng)
	mix = _mix(rules, made["weeks"])
	wrong = 0
	for id: int in mix:
		var want: Array = [10, 0, 0] if rules.where(id)[0] == 0 else [10, 0, 2]
		if mix[id] != want:
			wrong += 1
	_ok(wrong == 0 and ScheduleMaker.problems(made["weeks"]).is_empty(), "the East plays ten at home, the others twelve: %d teams wrong, %s" % [wrong, made["notes"]])
	var again := LeagueRules.from_dict(JSON.parse_string(JSON.stringify(rules.to_dict())))
	_ok(JSON.stringify(again.to_dict()) == JSON.stringify(rules.to_dict()) and again.sched(0)["games"] == 10, "which survives being saved")

	# Games outside that nobody is free to play are played at home, and said so.
	rules.step_sched(1, "outside_games", -2)
	rules.step_sched(2, "outside_games", -2)
	rules.step_sched(0, "outside_games", 2)
	_ok(rules.sched(0)["games"] == 12, "asking for games outside makes room for them")
	made = ScheduleMaker.build(rules, rng)
	mix = _mix(rules, made["weeks"])
	wrong = 0
	for id: int in mix:
		if mix[id] != [12, 0, 0]:
			wrong += 1
	var said := false
	for note: String in made["notes"]:
		if note.begins_with("East"):
			said = true
	_ok(wrong == 0 and said, "nobody to play outside: twelve at home (%d wrong) and a note: %s" % [wrong, made["notes"]])

	# One conference with two divisions and one without.
	var two := LeagueRules.new()
	two.conferences = [
		{"name": "East", "divisions": [{"name": "A", "teams": [0, 1, 2]}, {"name": "B", "teams": [3, 4, 5]}]},
		{"name": "West", "divisions": [{"name": "All", "teams": [6, 7, 8, 9, 10, 11]}]},
	]
	two.division_games = 2
	two.conference_games = 1
	two.outside_games = 1
	two.games = 2
	two.step_sched(-1, "conference_games", 1)
	_ok(two.games == 11, "the biggest ask sets the season: %d" % two.games)
	two.games = 11
	made = ScheduleMaker.build(two, rng)
	mix = _mix(two, made["weeks"])
	_ok(mix[0] == [4, 6, 1] and mix[6] == [10, 0, 1], "divisions where there are some: %s and %s" % [mix[0], mix[6]])


## Twelve teams in three conferences. In each, the lower number beats the
## higher; every East team also beats its opposite numbers in the West and
## North, and every West team its opposite in the North.
func _three_way_table(rules: LeagueRules) -> Standings:
	var games: Array = []
	for ci in 3:
		for i in 4:
			for j in range(i + 1, 4):
				games.append(_played(ci * 4 + i, ci * 4 + j, 21, 10))
	for i in 4:
		games.append(_played(i, 4 + i, 21, 10))
		games.append(_played(i, 8 + i, 21, 10))
		games.append(_played(4 + i, 8 + i, 21, 10))
	return Standings.compute(rules, [games])


func test_shared_brackets() -> void:
	var rules := _three_conferences(4)
	rules.scope = "league"
	rules.playoff_teams = 4
	var t := _three_way_table(rules)
	_ok(t.record(0) == "5-0" and t.record(1) == "4-1" and t.record(8) == "3-2" and t.record(11) == "0-5", "the table: %s %s %s" % [t.record(0), t.record(1), t.record(8)])
	_ok(rules.scopes().size() == 1 and rules.shares_brackets(), "one bracket for three conferences")
	var seeded := Seeding.detail(t, rules.team_ids())
	var field: Array[int] = seeded["field"]
	_ok(field.size() == 4 and field.has(0) and field.has(4) and field.has(8) and field.has(1), "the three winners and the best of the rest: %s" % [field])
	_ok(seeded["why"][8] == Seeding.DIVISION and seeded["why"][1] == Seeding.WILD, "a wild card from any conference")
	_ok(field[3] == 1, "seeded behind the teams owed a place")

	rules.winners_qualify = false
	rules.playoff_teams = 3
	field = Seeding.field(t, rules.team_ids())
	_ok(field.has(0) and field.has(1) and field.has(4) and not field.has(8), "nothing owed: the North misses out: %s" % [field])
	rules.conference_berths = 1
	seeded = Seeding.detail(t, rules.team_ids())
	field = seeded["field"]
	_ok(field.has(0) and field.has(4) and field.has(8), "a place kept for each conference: %s" % [field])
	_ok(seeded["why"][8] == Seeding.CONFERENCE, "and called that")
	rules.playoff_teams = 5
	seeded = Seeding.detail(t, rules.team_ids())
	field = seeded["field"]
	_ok(field.size() == 5 and field.has(1) and seeded["why"][1] == Seeding.WILD, "the places left are open to all: %s" % [field])
	rules.conference_berths = 2
	_ok(not rules.problems(rules.team_ids()).is_empty(), "six places cannot be kept in a bracket of five")
	rules.playoff_teams = 6
	_ok(rules.problems(rules.team_ids()).is_empty(), "but they can in one of six")
	field = Seeding.field(t, rules.team_ids())
	_ok(field.has(9) and field.has(5) and not field.has(2), "two from each, whatever their records: %s" % [field])
	var po := Playoffs.start(t)
	var mixed := false
	for e: Dictionary in po.pending():
		if not rules.same_conference(e["home"], e["away"]):
			mixed = true
	_ok(po.brackets.size() == 1 and mixed, "and teams of different conferences meet from the first round")

	# Two conferences share a bracket and the third has its own.
	rules.scope = "groups"
	_ok(rules.scopes().size() == 3, "to begin with every conference is in its own bracket")
	rules.next_bracket(0)
	_ok(rules.bracket_of(0) == 1 and rules.scopes().size() == 2, "the East joins the West")
	var groups := rules.scopes()
	_ok(groups[0]["name"] == "East & West" and (groups[0]["teams"] as Array).size() == 8 and groups[1]["name"] == "North", "brackets: %s, %s" % [groups[0]["name"], groups[1]["name"]])
	rules.playoff_teams = 4
	rules.conference_berths = 1
	_ok(rules.problems(rules.team_ids()).is_empty(), "nothing wrong with that")
	po = Playoffs.start(t)
	_ok(po.brackets.size() == 2 and po.shared and po.stage() == "Bracket semifinals", "two brackets: %s" % po.stage())
	var east := 0
	var west := 0
	for id: int in po.brackets[0].seeds:
		if rules.where(id)[0] == 0:
			east += 1
		elif rules.where(id)[0] == 1:
			west += 1
	_ok(east + west == 4 and east >= 1 and west >= 1 and po.brackets[0].seeds.has(0) and po.brackets[0].seeds.has(4), "the shared one has both conferences in it: %s" % [po.brackets[0].seeds])
	var north := true
	for id: int in po.brackets[1].seeds:
		if rules.where(id)[0] != 2:
			north = false
	_ok(north and po.brackets[1].seeds.size() == 4, "the other is the North's alone")
	var again := LeagueRules.from_dict(JSON.parse_string(JSON.stringify(rules.to_dict())))
	_ok(again.scopes().size() == 2 and again.conference_berths == 1 and again.bracket_of(0) == 1, "the brackets survive being saved")
	rules.next_bracket(2)
	rules.next_bracket(2)
	_ok(rules.scopes().size() == 1 and rules.scopes()[0]["name"] == "League", "all three together is the whole league")
	rules.remove_conference(2)
	_ok(rules.scopes().size() == 1, "and with two conferences left there is nothing to share out")


func test_rescue() -> void:
	var rules := LeagueRules.new()
	_ok(rules.slots_for(6) == 8 and rules.rescue_rule() == "", "without the rescue, six teams need two byes")
	rules.rescue = true
	_ok(rules.slots_for(6) == 6 and rules.slots_for(5) == 6 and rules.slots_for(8) == 8, "with it only an odd field has one")
	_ok(rules.layout(6) == [1, 6, 2, 5, 3, 4], "1 v 6, 2 v 5, 3 v 4: %s" % [rules.layout(6)])
	_ok(LeagueRules.standard_slots(12) == [1, 12, 4, 9, 5, 8, 2, 11, 3, 10, 6, 7], "twelve: %s" % [LeagueRules.standard_slots(12)])
	var seeds := [10, 11, 12, 13, 14, 15]
	var b := Bracket.make("Test", seeds, rules.layout(6), false, "seed", {}, rules.rescue_rule())
	_ok(b.pending().size() == 3 and b.round_sizes() == [3, 2, 1], "three games, then two, then the final: %s" % [b.round_sizes()])
	b.record(1, 21, 20)              # 11 beat 14 by one
	_ok(b.waiting(14) and not b.eliminated(14), "a loser waits while the round goes on")
	b.record(0, 30, 10)              # 10 beat 15
	b.record(2, 14, 28)              # 13 beat 12
	_ok(b.rounds.size() == 2 and b.rounds[1].size() == 2, "four teams go on")
	_ok(not b.eliminated(14) and not b.waiting(14) and b.eliminated(15) and b.eliminated(12), "the one beaten by least is back")
	var first: Dictionary = b.rounds[1][0]
	_ok(b.team(first["a"]) == 10 and b.team(first["b"]) == 14 and b.came_back(first["b"], 1) and not b.came_back(first["b"], 0), "as the lowest seed, against the best")
	_ok(b.sides(first) == [0, 4], "away from home")
	_ok(b.team(b.rounds[1][1]["a"]) == 11 and b.team(b.rounds[1][1]["b"]) == 13, "and the rest in seed order")
	b.record(0, 7, 9)                # the rescued team wins
	b.record(1, 20, 10)
	_ok(b.eliminated(10) and b.rounds.size() == 3 and b.pending().size() == 1, "nobody is rescued when the numbers are even")
	_ok(b.team(b.sides(b.rounds[2][0])[1]) == 14, "it is still the away team in the final")
	b.record(0, 6, 3)                # side a is the winner of the first semifinal
	_ok(b.finished() and b.champion() == 14, "a rescued team can win it all")
	var again := Bracket.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	_ok(again.champion() == 14 and again.came_back(4, 1) and again.rescue == "margin", "and that survives being saved")

	# Not straight back to the team that beat it.
	b = Bracket.make("Test", seeds, rules.layout(6), false, "seed", {}, "margin")
	b.record(0, 21, 20)              # 10 beat 15 by one
	b.record(1, 30, 10)
	b.record(2, 30, 10)
	var rematch := false
	for g: Dictionary in b.rounds[1]:
		if (b.team(g["a"]) == 10 and b.team(g["b"]) == 15) or (b.team(g["a"]) == 15 and b.team(g["b"]) == 10):
			rematch = true
	_ok(not b.eliminated(15) and not rematch, "the rescued team is kept away from the one that beat it")

	# The other way to choose.
	b = Bracket.make("Test", seeds, rules.layout(6), false, "seed", {}, "points")
	b.record(0, 40, 35)
	b.record(1, 7, 6)
	b.record(2, 30, 10)
	_ok(not b.eliminated(15) and b.eliminated(14), "or the loser who scored the most")

	# An odd field: one bye, then a rescue.
	b = Bracket.make("Test", [10, 11, 12, 13, 14], rules.layout(5), false, "seed", {}, "margin")
	_ok(b.pending().size() == 2, "five teams: the top seed sits out the first round")
	b.record(b.pending()[0], 20, 10)
	b.record(b.pending()[0], 20, 17)
	_ok(b.rounds[1].size() == 2 and b.pending().size() == 2, "and four play the second")

	# Three conference winners and the best of the beaten finalists.
	rules = _three_conferences(4)
	rules.scope = "conference"
	rules.playoff_teams = 2
	var t := Standings.compute(rules, [])
	var po := Playoffs.start(t)
	_ok(po.brackets.size() == 3 and po.pending().size() == 3, "three conference finals")
	for e: Dictionary in po.pending():
		po.record(e, 24, 17)
	_ok(po.final != null and po.final.seeds.size() == 3 and po.pending().size() == 1, "without the rescue the best winner has a bye")

	rules.rescue = true
	po = Playoffs.start(t)
	# The closest final is the one the best-placed home team is in.
	var finals := po.pending()
	var top := 0
	for i in finals.size():
		if int(po.ranks[finals[i]["home"]]) < int(po.ranks[finals[top]["home"]]):
			top = i
	var unlucky: int = finals[top]["away"]
	var beat_it: int = finals[top]["home"]
	po.record(finals[top], 20, 19)
	_ok(po.waiting(unlucky) and po.alive(unlucky) and po.final == null, "a beaten finalist waits on the other finals")
	for i in finals.size():
		if i != top:
			po.record(finals[i], 30, 3)
			_ok(not po.waiting(finals[i]["away"]) or po.final == null, "the others wait too, until the last final")
	_ok(po.final != null and po.final.seeds.size() == 4 and po.final.seeds[3] == unlucky, "the one who lost by a point makes it four")
	_ok(po.final.came_back(3, 0) and po.pending().size() == 2 and po.stage() == "Championship semifinals", "two semifinals: %s" % po.stage())
	_ok(po.alive(unlucky) and not po.waiting(unlucky) and not po.alive(finals[(top + 1) % 3]["away"]), "the other finalists are out")
	rematch = false
	for e: Dictionary in po.pending():
		if (e["home"] == beat_it and e["away"] == unlucky) or (e["home"] == unlucky and e["away"] == beat_it):
			rematch = true
		if e["home"] == unlucky or e["away"] == unlucky:
			_ok(e["away"] == unlucky, "the rescued team is away")
	_ok(not rematch, "and does not meet the team that beat it straight away")
	var saved := Playoffs.from_dict(JSON.parse_string(JSON.stringify(po.to_dict())))
	_ok(saved.final != null and saved.final.came_back(3, 0) and saved.rescue == "margin" and saved.pending().size() == 2, "the playoffs survive being saved")
	for e: Dictionary in po.pending():
		po.record(e, 10, 13)
	_ok(po.pending().size() == 1 and po.champion() == -1, "then the final")
	var last: Dictionary = po.pending()[0]
	_ok(last["home"] == unlucky or last["away"] == unlucky, "with the rescued team in it")
	po.record(last, 27, 24)
	_ok(po.champion() == last["home"], "and a champion")


# ------------------------------------------- repertoire, hooks, speed, one side

func test_repertoire() -> void:
	var names: Array = OffensePlaybook.all().map(func(p: PlayData) -> String: return p.name)
	for n: String in OffensePlaybook.REPERTOIRE:
		_ok(names.has(n), "the CPU can call %s" % n)
		_ok(CustomPlaybook.check_play(Formations.shotgun(), OffensePlaybook.REPERTOIRE[n]).is_empty(), "%s could be drawn in the designer" % n)

	# The person those plays came from still has their own copies on file.
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	_ok(book.save_play("Mine", "Shotgun", Formations.shotgun(), _routes()) == "", "a new play is saved")
	_ok(book.save_play("Second", "Shotgun", Formations.shotgun(), _routes()) == "", "and another")
	_ok(book.save_play("Drive", "Shotgun", Formations.shotgun(), _routes()) != "", "a new one cannot be called Drive")
	var text := FileAccess.get_file_as_string(path).replace("Mine", "Drive")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty() and again.plays.size() == 2, "a play saved before the repertoire took its name still loads %s" % [again.problems])
	_ok(again.save_play("Drive", "Shotgun", Formations.shotgun(), _routes({"X": "slant"}), "Drive") == "", "and can be edited under that name")
	var offered := OffensePlaybook.with_saved(again.play_data())
	var drives := offered.filter(func(p: PlayData) -> bool: return p.name == "Drive")
	_ok(drives.size() == 1 and drives[0].assign["X"]["route"] == "slant", "they are offered it once, their version")
	var cpu: Array = OffensePlaybook.all().map(func(p: PlayData) -> String: return p.name)
	_ok(offered.any(func(p: PlayData) -> bool: return p.name == "Second") and not cpu.has("Second"), "a play they save does not reach the CPU")
	for p: PlayData in OffensePlaybook.all():
		if p.name == "Drive":
			_ok(p.assign["X"]["route"] == "comeback", "nor does an edit to one that was copied")
	_remove_playbook(path)


func test_vertical_hook() -> void:
	var tampa := DefensePlaybook.tampa_2()
	_ok(tampa.assign["WLB"].get("carry", false) and tampa.assign["SLB"].get("carry", false), "the outside linebackers play vertical hooks in Tampa 2")
	_ok(not DefensePlaybook.cover_2().assign["WLB"].has("carry"), "and ordinary ones in Cover 2")
	_ok(DefAssign.ids().has("vhook_left") and DefAssign.label("vhook_right") == "Vertical hook right", "it can be picked in the designer")

	# Both slots go deep: each linebacker runs with the one on his side.
	var depth := {}
	for call_name: String in ["Cover 2", "Tampa 2"]:
		var g := _scripted(93, "Four Verticals")
		_force_def(g, call_name)
		_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
		_run(g, 2.4)
		for pair: Array in [["WLB", "H"], ["SLB", "Y"]]:
			var lb: Player = g.def_by_role[pair[0]]
			var slot: Player = g.off_by_role[pair[1]]
			depth[call_name + pair[0]] = g.los_z - lb.position.z
			if call_name == "Tampa 2":
				_ok((lb.brain as DefenderBrain).carrying == slot, "%s runs with %s" % pair)
				_ok(FieldGeo.hdist(lb.position, slot.position) < 6.0, "and is still near him (%.1f)" % FieldGeo.hdist(lb.position, slot.position))
			else:
				_ok((lb.brain as DefenderBrain).carrying == null, "an ordinary hook does not")
		g.queue_free()
	for role: String in ["WLB", "SLB"]:
		_ok(depth["Tampa 2" + role] > depth["Cover 2" + role] + 4.0, "%s goes well past his hook (%.1f vs %.1f)" % [role, depth["Tampa 2" + role], depth["Cover 2" + role]])

	# A slot who breaks it off short, and one who never goes deep, are not followed.
	var short := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"H": "in_5", "Y": "drag"}))
	var g2 := _custom_match(94, short)
	_force_def(g2, "Tampa 2")
	_run(g2, 3.0, func() -> bool: return g2.phase == FootballMatch.Phase.QB)
	_run(g2, 2.6)
	for role: String in ["WLB", "SLB"]:
		var lb: Player = g2.def_by_role[role]
		_ok((lb.brain as DefenderBrain).carrying == null and g2.los_z - lb.position.z < 13.0, "%s stays home against a short route (%.1f)" % [role, g2.los_z - lb.position.z])
	g2.queue_free()


func test_speed_groups() -> void:
	var slow := ["OT", "OG", "C", "DE", "DT"]
	var middle := ["LB", "TE", "QB"]
	var fast := ["WR", "CB", "S"]
	var low := {}
	var high := {}
	var note := func(group: String, p: PlayerData) -> void:
		low[group] = mini(low.get(group, 99), p.speed)
		high[group] = maxi(high.get(group, 0), p.speed)
	var group_of := func(pos: String) -> String:
		return "slow" if pos in slow else ("middle" if pos in middle else ("fast" if pos in fast else ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for pos: String in slow + middle + fast:
		var group: String = group_of.call(pos)
		for i in 60:
			note.call(group, PlayerGen.veteran(pos, rng))
			var p := PlayerGen.rookie(pos, rng)
			for year in 14:
				note.call(group, p)
				Offseason.age_player(p, rng)
	for i in 30:
		for role: String in FC.OFF_ROLES + FC.DEF_ROLES:
			var group: String = group_of.call(Ratings.ROLE_POS[role])
			if group != "":
				note.call(group, Teams.make_player(role, rng))
	_ok(high["slow"] < low["middle"], "every lineman is slower than every linebacker, tight end and quarterback (%d, %d)" % [high["slow"], low["middle"]])
	_ok(high["middle"] < low["fast"], "and every one of those than every receiver and defensive back (%d, %d)" % [high["middle"], low["fast"]])

	# On the field: a linebacker in man coverage loses a receiver, not a tight end.
	var behind := {}
	for role: String in ["X", "Y"]:
		var pair := _pair(5)
		var run: Player = pair[0]
		var chase: Player = pair[1]
		run.data = Teams.make_player(role, rng)
		chase.data = Teams.make_player("MLB", rng)
		run.data.speed = Teams.ARCH[Teams.ROLE_ARCH[role]]["speed"]
		chase.data.speed = Teams.ARCH["LB"]["speed"]
		behind[role] = (run.top_speed() - chase.top_speed()) * 3.0
		for p: Player in pair:
			p.free()
	_ok(behind["X"] > 2.5, "a receiver gains yards on a linebacker over three seconds (%.1f)" % behind["X"])
	_ok(absf(behind["Y"]) < 0.5, "a tight end does not (%.1f)" % behind["Y"])


func test_old_speeds_are_updated() -> void:
	var f := Franchise.create("Old", 4, 31)
	_ok(f.begin_fantasy_draft(), "a league to age")
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.to_dict()))
	d["version"] = 1
	d.erase("sides")
	var at := PlayerData.RATINGS.find("speed")
	for pd: Dictionary in d["players"]:
		if pd["pos"] == "LB":
			pd["r"][at] = 88
		elif pd["pos"] == "WR":
			pd["r"][at] = 80
	var again := Franchise.from_dict(d)
	_ok(again.sides == "both", "an old league plays both sides of the ball")
	var wrong := 0
	for p: PlayerData in again.draft.pool:
		var band: Array = Ratings.SPEED_BAND.get(p.pos, [])
		if not band.is_empty() and (p.speed < band[0] or p.speed > band[1]):
			wrong += 1
		if p.pos == "LB" and p.speed <= Teams.ARCH["LB"]["speed"]:
			wrong += 1            # he was quick for a linebacker, and still is
	_ok(wrong == 0, "everybody's speed fits his position (%d do not)" % wrong)
	var twice := Franchise.from_dict(JSON.parse_string(JSON.stringify(again.to_dict())))
	_ok(JSON.stringify(twice.to_dict()) == JSON.stringify(again.to_dict()), "and it is only done once")


func test_one_side_of_the_ball() -> void:
	var f := Franchise.create("Sides", 4, 7)
	var seen: Array[String] = []
	for i in 3:
		seen.append(f.sides)
		f.next_sides()
	_ok(seen == (["both", "offense", "defense"] as Array[String]) and f.sides == "both", "the choice goes round")
	f.sides = "defense"
	_ok(Franchise.from_dict(JSON.parse_string(JSON.stringify(f.to_dict()))).sides == "defense", "and is saved with the league")

	for side: String in ["offense", "defense"]:
		var me := Scripted.new()
		me.manual = true
		var g := FootballMatch.new()
		g.visual = false
		g.manual_step = true
		g.post_time = 0.0
		g.break_time = 0.0
		g.replay = false
		g.rng.seed = 17
		g.rules = GameState.new(60.0, 0)
		if side == "offense":
			g.controllers[0] = me
			g.def_controllers[0] = BotInput.new()
			me.call_off = OffensePlaybook.inside_zone()
		else:
			g.def_controllers[0] = me
			me.call_def = DefensePlaybook.cover_3()
		root.add_child(g)
		g.setup()
		var ended := [0]
		g.finished.connect(func() -> void: ended[0] += 1)
		var wrong := 0
		var mine := 0
		var skipped := 0
		me.confirm = true
		for i in 60 * 60 * 30:
			if g.state == FootballMatch.State.GAME_OVER:
				break
			g.step(1.0 / 60.0)
			var on: bool = g.input == me if side == "offense" else g.def_input == me
			var should := g.poss == (0 if side == "offense" else 1)
			wrong += int(on != should or (g.state != FootballMatch.State.GAME_OVER and g.skipping() == should))
			mine += int(on)
			skipped += int(g.skipping())
		_ok(g.state == FootballMatch.State.GAME_OVER and g.stuck_plays == 0, "%s only: the game is played to the end" % side)
		_ok(wrong == 0 and mine > 0 and skipped > 0, "%s only: they are on the field for that and nothing else (%d wrong)" % [side, wrong])
		_ok(g.people().size() == 1, "one person is playing")
		me.confirm = false
		_run(g, 3.0)
		_ok(ended[0] == 0, "the final score waits for them")
		me.confirm = true
		_run(g, 0.5)
		_ok(ended[0] == 1, "and goes when they have seen it")
		g.queue_free()


## Ticks a man running straight takes to start going the other way asked for.
func _turn_ticks(rating: int, strafing: bool = false) -> int:
	var d := PlayerData.new()
	d.speed = 85
	d.accel = 85
	d.agility = rating
	d.awareness = rating
	var p := Player.new()
	p.setup(d, "X", true, null, false)
	p.reset_for_play(Vector3.ZERO, 0.0, "idle")
	p.act = Player.Act.FREE
	p.vel = Vector3(0, 0, -8.0)
	p.want_vel = Vector3(0, 0, -8.0)
	p.integrate(1.0 / 60.0)
	p.want_vel = Vector3(8.0, 0, 0)
	p.strafing = strafing
	var n := 0
	while p.vel.x < 0.01 and n < 60:
		p.integrate(1.0 / 60.0)
		n += 1
	p.free()
	return n


func test_turn_delay() -> void:
	var best := _turn_ticks(97)
	var fair := _turn_ticks(75)
	var poor := _turn_ticks(50)
	_ok(best < fair and fair < poor, "the better the player, the sooner he turns (%d, %d, %d ticks)" % [best, fair, poor])
	_ok(best >= 2 and poor <= 8, "but nobody turns at once, or takes much more than a tenth of a second")
	_ok(_turn_ticks(50, true) == 1, "a man strafing is square already and is not held up")


func test_footwork() -> void:
	var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"X": "in_10", "Z": "comeback"}))
	var g := _custom_match(95, p)
	_force_def(g, "Cover 3")
	var seen := {}
	var look := func() -> void:
		for m: Player in g.players:
			seen["%s %s" % [m.role, m.current_anim()]] = true
	for i in 60 * 3:
		g.step(1.0 / 60.0)
		look.call()
	_ok(seen.has("X cut") and seen.has("Z cut"), "receivers plant and cut")
	_ok(seen.has("MLB read_lb") and seen.has("SLB read_lb"), "linebackers take their read steps")
	_ok(seen.has("FS read_db") and seen.has("CB1 read_db"), "and defensive backs theirs")
	seen.clear()
	(g.input as Scripted).throw = {"index": 0, "power": 1.0}
	for i in 90:
		g.step(1.0 / 60.0)
		look.call()
		if g.state != FootballMatch.State.LIVE:
			break
	var backers := ["WLB", "MLB", "SLB"].any(func(r: String) -> bool: return seen.has(r + " break_lb"))
	var backs := ["CB1", "CB2", "FS", "SS"].any(func(r: String) -> bool: return seen.has(r + " break_db"))
	_ok(backers and backs, "both break on the ball %s" % [seen.keys().filter(func(k: String) -> bool: return "break" in k)])
	_ok(not seen.keys().any(func(k: String) -> bool: return "read_" in k), "and their read steps are long over")
	g.queue_free()

	var slow := Player.new()
	slow.data = PlayerData.new()
	slow.data.awareness = 50
	var sharp := Player.new()
	sharp.data = PlayerData.new()
	sharp.data.awareness = 95
	_ok(DefenderBrain.read_time(sharp) < DefenderBrain.read_time(slow), "a sharper man reads it in less time")
	slow.free()
	sharp.free()


## How often each call comes up for an identity: name -> share.
func _calls(scheme: String, down: int, to_go: float) -> Dictionary:
	var drive := Drive.new()
	drive.down = down
	drive.ball_on = 40.0
	drive.line_to_gain = 40.0 + to_go
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var plays := DefensePlaybook.all()
	var out := {}
	for p: DefPlayData in plays:
		out[p.name] = 0.0
	for i in 2000:
		out[PlayCaller.pick_defense(plays, scheme, drive, rng).name] += 1.0 / 2000.0
	return out


func test_base_defenses() -> void:
	for scheme: String in DefScheme.ALL:
		var name: String = DefScheme.NAMES[scheme]
		for down: Array in [[1, 10.0], [2, 5.0], [3, 12.0]]:
			var c := _calls(scheme, down[0], down[1])
			var base: float = c[DefScheme.BASE[scheme]]
			for call: String in c:
				if call != DefScheme.BASE[scheme] and call != "Cover 2":
					_ok(c[call] > 0.02, "%s mixes in %s on %s (%.2f)" % [name, call, down, c[call]])
					_ok(base > c[call], "%s is built on %s, not %s on %s" % [name, DefScheme.BASE[scheme], call, down])
			_ok(c["Cover 2"] == 0.0, "%s leaves regular Cover 2 alone with %d to go" % [name, down[1]])
		_ok(_calls(scheme, 1, 10.0)[DefScheme.BASE[scheme]] > 0.38, "%s plays its base the most by a distance" % name)
		var short := _calls(scheme, 3, 2.0)
		_ok(short["Cover 2"] > 0.08 and short["Cover 2"] < 0.25, "%s mixes in Cover 2 in short yardage (%.2f)" % [name, short["Cover 2"]])
		_ok(short["Man Blitz"] > _calls(scheme, 3, 12.0)["Man Blitz"], "%s blitzes more when it is short than when it is long" % name)
		_ok(_calls(scheme, 2, 3.5)["Cover 2"] == 0.0, "more than three yards is not short")
	var teams := Teams.both(RandomNumberGenerator.new())
	_ok(teams[0].scheme != teams[1].scheme, "the two exhibition teams have identities of their own")
	for p: DefPlayData in DefensePlaybook.all():
		_ok(DefScheme.BASE.values().has(p.name) or p.name in ["Cover 2", "Cover 2 Man", "Man Blitz"], "%s has a place in the mix" % p.name)


## A defense where everybody is ordinary, except the ratings in `better`
## ([places, rating, by how much]).
func _defense(better: Array = []) -> Dictionary:
	var out := {}
	for role: String in FC.DEF_ROLES:
		var p := PlayerData.new()
		for key: String in ["speed", "man_coverage", "zone_coverage", "pass_rush", "tackle"]:
			p.set(key, 75)
		out[role] = p
	for b: Array in better:
		for role: String in b[0]:
			out[role].set(b[1], 75 + int(b[2]))
	return out


func test_scheme_fits_the_roster() -> void:
	var backers := ["WLB", "MLB", "SLB"]
	var backs := ["CB1", "CB2", "FS", "SS"]
	var line := ["DE1", "DE2", "DT1", "DT2"]
	var lineups := [
		_defense([[backers, "zone_coverage", 15], [backers, "speed", 5], [line, "pass_rush", 6]]),
		_defense([[["CB1", "CB2", "FS"], "zone_coverage", 8], [["SS"], "tackle", 18]]),
		_defense([[backs, "zone_coverage", 9], [backs, "speed", 12]]),
		_defense([[backs, "man_coverage", 15]]),
	]
	var none := ["", "", "", ""]
	var got := DefScheme.choose(lineups, none)
	_ok(got == (["tampa_2", "cover_3", "cover_4", "man"] as Array[String]), "each roster gets the scheme it was built for %s" % [got])
	_ok(DefScheme.choose(lineups, got) == got, "and keeps it")
	# A team about as good at two things stays with what it plays now.
	var even := [_defense(), _defense([[backs, "man_coverage", 3], [backs, "zone_coverage", 3]]), _defense([[backers, "zone_coverage", 9]])]
	var first := DefScheme.choose(even, ["", "", ""])
	var other := "man" if first[1] != "man" else "cover_3"
	_ok(DefScheme.choose(even, ["", other, ""])[1] == other, "a close call does not change a team's base")
	_ok(DefScheme.choose([], []).is_empty(), "no teams, no schemes")


func test_scheme_in_a_league() -> void:
	var f := Franchise.create("Bases", 12, 41)
	_ok(f.begin_fantasy_draft(), "a league to draft")
	f.draft_finish()
	var count := {}
	for t: FranchiseTeam in f.teams:
		_ok(t.scheme in DefScheme.ALL and t.team_data().scheme == t.scheme, "%s has a base defense, and takes it on the field" % t.nickname)
		count[t.scheme] = int(count.get(t.scheme, 0)) + 1
	_ok(count.size() >= 3, "the teams are not all alike %s" % count)
	var saved := func(x: Franchise) -> Dictionary: return JSON.parse_string(JSON.stringify(x.to_dict()))
	var others := func(x: Franchise) -> Array: return x.teams.filter(func(t: FranchiseTeam) -> bool: return not t.is_human).map(func(t: FranchiseTeam) -> String: return t.scheme)

	var me := f.user()
	var best := me.scheme
	var before: Array = others.call(f)
	for id: String in DefScheme.ALL:
		f.next_scheme()
		_ok(me.scheme_pick == id and me.scheme == id, "the person can pick %s" % DefScheme.NAMES[id])
	f.pick_schemes()
	_ok(me.scheme == "man", "and keeps it when the others choose again")
	var again := Franchise.from_dict(saved.call(f))
	_ok(again.user().scheme == "man" and again.user().scheme_pick == "man" and others.call(again) == others.call(f), "it is all saved")
	f.next_scheme()
	_ok(me.scheme_pick == "" and me.scheme == best, "back round to the best fit")
	_ok(others.call(f) == before, "nobody else changed because the person did")

	# A league from before there were schemes gets them when it is opened.
	var old: Dictionary = saved.call(f)
	for td: Dictionary in old["teams"]:
		td.erase("scheme")
		td.erase("scheme_pick")
	var opened := Franchise.from_dict(old)
	_ok(opened.teams.all(func(t: FranchiseTeam) -> bool: return t.scheme in DefScheme.ALL), "an older league is given base defenses")
	_ok(others.call(Franchise.from_dict(old)) == others.call(opened), "the same ones each time")


func test_old_skills_are_worked_out() -> void:
	var f := Franchise.create("Skills", 4, 33)
	_ok(f.begin_fantasy_draft(), "a league to age")
	var was := {}
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.to_dict()))
	d["version"] = 2
	var man := PlayerData.RATINGS.find("man_coverage")
	for pd: Dictionary in d["players"]:
		pd["r"] = (pd["r"] as Array).slice(0, 16)
		was[int(pd["id"])] = pd["r"][man]
	var again := Franchise.from_dict(d)
	var wrong := 0
	var apart := 0
	var total := {}
	var n := {}
	for p: PlayerData in again.draft.pool:
		if p.pos in ["CB", "S", "LB"]:
			var old := int(was[p.id])
			if old < 92 and absi(p.man_coverage + p.zone_coverage - old * 2) > 1:
				wrong += 1
			apart += int(absi(p.man_coverage - p.zone_coverage) >= 6)
		if p.pos == "WR":
			wrong += int(absi(p.route_running - p.ovr) > 14)
		if p.pos in ["OT", "OG", "C", "DE", "DT"]:
			wrong += int(absi(p.footwork - p.ovr) > 18)
		total[p.pos] = float(total.get(p.pos, 0.0)) + p.ovr
		n[p.pos] = int(n.get(p.pos, 0)) + 1
	_ok(wrong == 0, "the new ratings follow from the old ones (%d do not)" % wrong)
	_ok(apart > 20, "some are man defenders and some zone defenders (%d)" % apart)
	var twice := Franchise.from_dict(d)
	_ok(JSON.stringify(twice.to_dict()) == JSON.stringify(again.to_dict()), "the same file always gives the same players")
	var kept := Franchise.from_dict(JSON.parse_string(JSON.stringify(again.to_dict())))
	_ok(JSON.stringify(kept.to_dict()) == JSON.stringify(again.to_dict()), "and it is only done once")


## The average room X has on the man covering him, from his break to the end
## of the route, over a few routes with a cut in them.
func _room(routes: int, man: int, zone: int, call_name: String, who: String = "CB1") -> float:
	var total := 0.0
	var n := 0
	for route: String in ["in_10", "out_5", "comeback", "post"]:
		var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"X": route}))
		var g := _custom_match(96, p)
		_force_def(g, call_name)
		var x: Player = g.off_by_role["X"]
		var d: Player = g.def_by_role[who]
		x.data.route_running = routes
		d.data.man_coverage = man
		d.data.zone_coverage = zone
		(d.brain as DefenderBrain).man = x if call_name == "Cover 1 Man" else null
		for i in 60 * 5:
			g.step(1.0 / 60.0)
			if x.cuts > 0 and x.vel.length() > 1.0:
				total += FieldGeo.hdist(x.position, d.position)
				n += 1
		g.queue_free()
	return total / maxf(n, 1.0)


func test_route_running_and_man_coverage() -> void:
	var fair := _room(80, 80, 80, "Cover 1 Man")
	var sharp := _room(97, 80, 80, "Cover 1 Man")
	var poor := _room(60, 80, 80, "Cover 1 Man")
	_ok(sharp > fair and fair > poor, "a better route runner gets more room out of his break (%.2f, %.2f, %.2f)" % [sharp, fair, poor])
	var glove := _room(80, 97, 80, "Cover 1 Man")
	var loose := _room(80, 60, 80, "Cover 1 Man")
	_ok(glove < fair and fair < loose, "a better man defender allows less (%.2f, %.2f, %.2f)" % [glove, fair, loose])
	_near(_room(80, 80, 40, "Cover 1 Man"), fair, "his zone coverage has nothing to do with it", 0.001)

	var a := Player.new()
	a.data = PlayerData.new()
	a.data.man_coverage = 60
	var b := Player.new()
	b.data = PlayerData.new()
	b.data.route_running = 95
	var long := DefenderBrain.fool_time(a, b)
	a.data.man_coverage = 95
	b.data.route_running = 60
	_ok(DefenderBrain.fool_time(a, b) == 0.0 and long > 0.15 and long <= DefenderBrain.CUT_FOOL_MAX, "a mismatch is worth a moment and no more (%.2f)" % long)
	a.free()
	b.free()

	# Coverage is not speed: a linebacker who is perfect at it is still outrun.
	var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"X": "go"}))
	var g := _custom_match(97, p)
	_force_def(g, "Cover 1 Man")
	var x: Player = g.off_by_role["X"]
	var lb: Player = g.def_by_role["MLB"]
	lb.data.man_coverage = 99
	lb.data.zone_coverage = 99
	lb.position = x.position + Vector3(0.0, 0.0, -3.0)
	(lb.brain as DefenderBrain).man = x
	_run(g, 6.0)
	_ok(lb.position.z - x.position.z > 1.5, "a 99 coverage linebacker is beaten deep by a receiver (%.1f)" % (lb.position.z - x.position.z))
	g.queue_free()


func test_zone_coverage() -> void:
	# How near the short defenders are to a man as his route comes into their
	# zones. (Once he has settled there they all get to him.)
	var near := {}
	for zone: int in [60, 95]:
		var total := 0.0
		var n := 0
		for route: String in ["hitch", "curl", "in_10"]:
			var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"H": route}))
			var g := _custom_match(98, p)
			_force_def(g, "Cover 3")
			for d: Player in g.defense:
				d.data.zone_coverage = zone
			_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
			for i in 90:
				g.step(1.0 / 60.0)
				if i > 45:
					var best := INF
					for d: Player in g.defense:
						best = minf(best, FieldGeo.hdist(d.position, g.off_by_role["H"].position))
					total += best
					n += 1
			g.queue_free()
		near[zone] = total / n
	_ok(near[95] < near[60] - 0.3, "good zone defenders are sooner on a route in their zones (%.2f, %.2f)" % [near[95], near[60]])

	var g2 := _scripted(99, "Four Verticals")
	_force_def(g2, "Cover 3")
	var fs: Player = g2.def_by_role["FS"]
	var brain := fs.brain as DefenderBrain
	fs.data.zone_coverage = 95
	fs.data.man_coverage = 40
	var soon := brain.break_time(fs)
	_ok(DefenderBrain.cover_skill(fs) == 95, "in a zone his zone coverage counts")
	fs.data.zone_coverage = 60
	_ok(soon < brain.break_time(fs) - 0.07, "and he breaks on a throw sooner the better it is")
	brain.kind = DefenderBrain.Kind.MAN
	_ok(DefenderBrain.cover_skill(fs) == 40, "in man coverage his man coverage counts")
	brain.kind = DefenderBrain.Kind.ZONE
	brain.carrying = g2.off_by_role["H"]
	_ok(DefenderBrain.cover_skill(fs) == 40, "and when he is running with a slot on a vertical hook")
	g2.queue_free()

	# Footwork is what a lineman's speed rush and swim are fought with.
	var o := Player.new()
	o.role = "LT"
	o.data = Teams.make_player("LT", RandomNumberGenerator.new())
	var de := Player.new()
	de.role = "DE1"
	de.data = Teams.make_player("DE1", RandomNumberGenerator.new())
	for move: int in [DefenderBrain.Rush.SPEED, DefenderBrain.Rush.SWIM]:
		o.data.footwork = 82
		var even := BlockSystem.move_factor(o, de, move)
		o.data.footwork = 70
		var slow := BlockSystem.move_factor(o, de, move)
		de.data.footwork -= 20
		_ok(slow < even and BlockSystem.move_factor(o, de, move) > slow, "footwork helps the blocker and the rusher (%s)" % DefenderBrain.RUSH_NAMES[move])
		de.data.footwork += 20
	o.free()
	de.free()


func test_ratings_shown() -> void:
	var g := _scripted(100, "Slants")
	var want := {
		"pass": {
			"X": ["SPD", "RTE", "CTH"], "Y": ["SPD", "RTE", "CTH"], "RB": ["SPD", "RTE", "CTH"],
			"LT": ["STR", "PBK", "FTW"], "C": ["STR", "PBK", "FTW"], "DE1": ["STR", "PRS", "FTW"], "DT2": ["STR", "PRS", "FTW"],
			"MLB": ["SPD", "MAN", "ZON"], "CB1": ["SPD", "MAN", "ZON"], "FS": ["SPD", "MAN", "ZON"],
		},
		"run": {
			"RB": ["SPD", "AGI", "BTK"], "X": ["SPD", "STR", "RBK"], "RG": ["STR", "RBK", "FTW"],
			"DT1": ["STR", "TCK", "FTW"], "WLB": ["SPD", "STR", "TCK"], "SS": ["SPD", "STR", "TCK"],
		},
	}
	for kind: String in want:
		var play := OffensePlaybook.slants() if kind == "pass" else OffensePlaybook.inside_zone()
		for role: String in want[kind]:
			var p: Player = g.off_by_role[role] if role in FC.OFF_ROLES else g.def_by_role[role]
			var c := RatingsOverlay.content(p, play)
			_ok(c["lines"].map(func(l: Array) -> String: return l[0]) == want[kind][role], "%s on a %s shows %s" % [role, kind, c["lines"]])
			_ok(c["ovr"] == Ratings.overall(p.data, Ratings.ROLE_POS[role]) and c["ovr"] > 50, "%s has an overall" % role)
	var x: Player = g.off_by_role["X"]
	_ok(RatingsOverlay.content(x, OffensePlaybook.slants())["lines"][1][1] == x.data.route_running, "and the number is his own")
	var punt := PlayData.new()
	punt.kind = "punt"
	_ok(RatingsOverlay.content(x, punt)["lines"].is_empty(), "a kick shows overalls only")

	# Only while a person on offense holds the button before the snap.
	var held := Holding.new()
	g.input = held
	g.state = FootballMatch.State.PRE_SNAP
	held.manual = true
	_ok(not g.showing_ratings(), "nothing shows until the button is held")
	held.down = true
	_ok(g.showing_ratings(), "holding it shows the ratings")
	g.state = FootballMatch.State.LIVE
	_ok(not g.showing_ratings(), "they go away at the snap")
	g.state = FootballMatch.State.PRE_SNAP
	held.manual = false
	_ok(not g.showing_ratings(), "and the computer never brings them up")
	g.queue_free()


class Holding extends Scripted:
	var down := false

	func ratings_held() -> bool:
		return down


## The labels for every formation against every call, on a 1280 x 720 screen.
func test_rating_labels_fit() -> void:
	var g := _match(101)
	var screen := Rect2(0, RatingsOverlay.TOP, 1280, 720 - RatingsOverlay.TOP - RatingsOverlay.BOTTOM)
	for play: PlayData in [OffensePlaybook.inside_zone(), OffensePlaybook.slants()]:
		for d: DefPlayData in DefensePlaybook.for_people():
			for x: float in [-3.1, 0.0, 3.1]:
				g.state = FootballMatch.State.PLAY_CALL
				g.ball_x = x
				g.pending_play = play
				g.pending_def = d
				g._line_up_if_ready()
				var f := Vector3(g.ball_x, 0.0, g.los_z)
				# The camera as it sits while the ratings are up, 55 degrees tall.
				var cam := Transform3D(Basis.IDENTITY, f + Vector3(0, GameCamera.RATINGS_HEIGHT, GameCamera.RATINGS_BACK)).looking_at(
					f + Vector3(0, 1, GameCamera.RATINGS_AHEAD), Vector3.UP).affine_inverse()
				var men := RatingsOverlay.plan(g, func(at: Vector3) -> Vector2:
					var v := cam * at
					var k := 360.0 / tan(deg_to_rad(27.5)) / -v.z
					return Vector2(640.0 + v.x * k, 360.0 - v.y * k), Vector2(1280, 720))
				var bad := 0
				var far := 0.0
				var rows := {"OL": [], "DL": []}
				for i in men.size():
					var r: Rect2 = men[i]["rect"]
					var from: Vector2 = men[i]["head"] if men[i]["up"] else men[i]["feet"]
					far = maxf(far, from.distance_to(from.clamp(r.position, r.end)))
					bad += int(not screen.encloses(r))
					for j in i:
						bad += int(r.intersects(men[j]["rect"]))
					if men[i]["row"] != "":
						rows[men[i]["row"]].append([men[i]["feet"].x, r.position.x])
				var what := "%s against %s" % [play.formation, d.name]
				_ok(men.size() == 22 and bad == 0, "%s: 22 labels, none overlapping or off the screen (%d are)" % [what, bad])
				_ok(far < 110.0, "%s: every label is near its man (%.0f)" % [what, far])
				for row: String in rows:
					rows[row].sort()
					for i in range(1, rows[row].size()):
						_ok(rows[row][i][1] > rows[row][i - 1][1], "%s: the %s labels are in the order the men stand" % [what, row])
	g.queue_free()


# ------------------------------------------- flipping, runs, motion, options

## A person at the controls of an option play, or of the flip button.
class Chooser extends Scripted:
	var hold := false
	var press := false
	var flip := false
	var menu := false
	var snap := true

	func snap_pressed() -> bool:
		return snap

	func keep_called() -> bool:
		return hold

	func pitch_pressed() -> bool:
		var out := press
		press = false
		return out

	func flip_pressed() -> bool:
		var out := flip
		flip = false
		return out

	func at_menu() -> bool:
		return menu


func _with_person(seed_value: int, p: PlayData, d: DefPlayData = null) -> FootballMatch:
	var g := _scripted(seed_value, "Slants")
	g.input = Chooser.new()
	_call(g, p, d)
	return g


## Lines the same match up again for another play.
func _call(g: FootballMatch, p: PlayData, d: DefPlayData = null) -> void:
	g.start_drive()
	g.pending_play = p
	g.pending_def = d if d != null else DefensePlaybook.cover_3()
	g._line_up_if_ready()


func _same_job(a: Variant, b: Variant) -> bool:
	if a is Dictionary:
		if not b is Dictionary or a.size() != b.size():
			return false
		for k: Variant in a:
			if not b.has(k) or not _same_job(a[k], b[k]):
				return false
		return true
	if a is Array:
		if not b is Array or a.size() != b.size():
			return false
		for i in a.size():
			if not _same_job(a[i], b[i]):
				return false
		return true
	if a is Vector2:
		return b is Vector2 and (a as Vector2).is_equal_approx(b)
	if a is float or a is int:
		return (b is float or b is int) and is_equal_approx(a, b)
	return a == b


func test_flipping_plays() -> void:
	for p: PlayData in OffensePlaybook.for_people():
		var m := p.mirrored()
		var errs := m.validate()
		_ok(errs.is_empty() and m.flipped, "%s is legal the other way %s" % [p.name, errs])
		var back := m.mirrored()
		_ok(not back.flipped and is_equal_approx(back.aim_x, p.aim_x) and back.protection == p.protection, "%s: flipping twice goes back" % p.name)
		_ok(_same_job(back.positions, p.positions) and _same_job(back.assign, p.assign), "%s: everybody is where he was" % p.name)
		_ok(_same_job(back.motion, p.motion) and _same_job(back.option, p.option), "%s: with his motion and his read" % p.name)
		for role: String in RouteLibrary.RECEIVERS:
			_ok(m.assign[role].get("button", -1) == p.assign[role].get("button", -1), "%s: %s keeps his button" % [p.name, role])
	for d: DefPlayData in DefensePlaybook.for_people():
		_ok(d.mirrored().validate().is_empty(), "%s is valid the other way" % d.name)
		var back := d.mirrored().mirrored()
		_ok(_same_job(back.assign, d.assign), "%s: flipping twice goes back" % d.name)


func test_flip_at_the_line() -> void:
	var p := OffensePlaybook.slants()
	var g := _with_person(501, p, DefensePlaybook.cover_1())
	var me := g.input as Chooser
	me.snap = false
	_run(g, 0.8)
	var x: Player = g.receivers[0]
	var x_side := signf(x.position.x - g.ball_x)
	me.flip = true
	_run(g, 0.05)
	_ok(g.play.flipped and g.def_play != null, "the flip button turns the play round")
	me.snap = true
	_run(g, 0.05)
	_ok(g.state == FootballMatch.State.PRE_SNAP, "the ball is not snapped while they are moving")
	_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_ok(g.state == FootballMatch.State.LIVE, "and is once they are set")
	var off := 0.0
	for role: String in g.play.positions:
		off = maxf(off, FieldGeo.hdist(g.off_by_role[role].position, FieldGeo.play_to_world(g.play.positions[role], g.ball_x, g.los_z)))
	_ok(off < 0.4, "with everybody in his new place (%.2f)" % off)
	_ok(g.receivers[0] == g.off_by_role["X"] and signf(g.receivers[0].position.x - g.ball_x) == -x_side, "X's button is over the man on X's new side")
	_ok(g.play.assign["X"]["button"] == 0, "who has X's route")
	g._huddle()
	_ok(g.off_by_role["X"].role == "X" and g.off_by_role["X"] == x, "after the play X is X again")
	_call(g, p)
	me.snap = false
	_run(g, 0.7)
	g.flip_play()
	_run(g, 5.0)
	g.flip_play()
	_run(g, 5.0)
	_ok(not g.play.flipped and _same_job(g.play.positions, p.positions), "flipping it back at the line")
	_ok(not g.pre.busy(), "and everybody gets set")
	g.queue_free()


## A plain run with one man given a certain block.
func _run_with(formation: String, role: String, a: Dictionary, gap: int = 2) -> PlayData:
	var f: Dictionary = Formations.built_in()[formation]
	var spec := RunPlays.empty_spec()
	spec["run"]["gap"] = gap
	spec["blocks"] = RunPlays.scheme("inside_zone", spec, f)
	spec["blocks"][role] = a
	return RunPlays.build("t", formation, f, spec)


func test_every_block_finds_a_man() -> void:
	var g := _match(502)
	var fakers := 0
	for id: String in RunBlocks.LABELS:
		var f := Formations.singleback()
		var form := "Singleback"
		var role := ""
		for r: String in ["RG", "Y", "H", "X"]:
			if role == "" and id in RunBlocks.allowed(r, f):
				role = r
		if role == "":
			# Only for a man in the backfield.
			f = Formations.shotgun().duplicate()
			f["H"] = Vector2(-2.0, -4.6)
			role = "H"
		_ok(id in RunBlocks.allowed(role, f), "somebody can be given %s" % id)
		for d: DefPlayData in DefensePlaybook.for_people():
			for gap: int in [2, -2]:
				var spec := RunPlays.empty_spec()
				spec["run"]["gap"] = gap
				spec["blocks"] = RunPlays.scheme("inside_zone", spec, f)
				spec["blocks"][role] = RunBlocks.job(id)
				var p := RunPlays.build("t", form, f, spec)
				g.state = FootballMatch.State.PLAY_CALL
				g.start_drive()
				g.pending_play = p
				g.pending_def = d
				g._line_up_if_ready()
				var seen := {"man": false}
				var o: Player = g.off_by_role[role]
				_run(g, 25.0, func() -> bool:
					seen["man"] = seen["man"] or o.block_target != null or o.engaged_with != null
					return g.state != FootballMatch.State.PRE_SNAP and g.state != FootballMatch.State.LIVE)
				_ok(g.last_result != null and g.state != FootballMatch.State.LIVE, "%s against %s ends" % [id, d.name])
				if id == "fake":
					fakers += int(seen["man"])      # not if the play is over while he is still faking
				elif id != "run_off":
					_ok(seen["man"], "%s against %s, gap %d: %s finds somebody" % [id, d.name, gap, role])
	_ok(fakers > DefensePlaybook.for_people().size(), "a man faking a run mostly gets to block somebody (%d)" % fakers)
	_ok(g.stuck_plays == 0, "and no play gets stuck")
	g.queue_free()


func test_every_scheme_is_legal() -> void:
	for n: String in Formations.built_in():
		var f: Dictionary = Formations.built_in()[n]
		for id: String in RunPlays.SCHEMES:
			var row: Array = RunPlays.SCHEMES[id]
			for side: int in [1, -1]:
				var spec := RunPlays.empty_spec()
				spec["run"] = {"type": row[1], "carrier": "QB" if id == "sneak" else "RB", "track": row[2], "gap": absi(row[3]) * side}
				spec["blocks"] = RunPlays.scheme(id, spec, f)
				var errs := RunPlays.check(f, spec)
				if id == "sneak" and (f["QB"] as Vector2).y < -3.0:
					_ok(errs.size() == 1, "a sneak from %s is refused, and only for that" % n)
					continue
				if not RunPlays._in_backfield("RB", f):
					_ok(id == "sneak" or not errs.is_empty(), "%s from %s has nobody to carry it" % [id, n])
					continue
				_ok(errs.is_empty(), "%s from %s, side %d: %s" % [id, n, side, errs])
				var p := RunPlays.build("t", n, f, spec)
				_ok(p.validate().is_empty(), "%s from %s is a legal play" % [id, n])


## How far one lineman has been moved off the ball a while after the snap.
func _moved_back(p: PlayData, who: String, n: int) -> float:
	var sum := 0.0
	var g := _match(503)
	for i in n:
		g.rng.seed = 900 + i
		_call(g, p)
		_run(g, 5.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.time > 1.3)
		sum += g.los_z - g.def_by_role[who].position.z
	g.queue_free()
	return sum / n


func test_double_teams() -> void:
	var alone := _run_with("Singleback", "RT", RunBlocks.job("climb"), 4)
	alone.assign["RG"] = RunBlocks.job("drive")
	alone.assign["C"] = RunBlocks.job("climb")
	var both := alone.copy()
	both.assign["RT"] = RunBlocks.job("double", -1)
	var one := _moved_back(alone, "DT2", 16)
	var two := _moved_back(both, "DT2", 16)
	_ok(two > one + 0.4, "two men move a lineman further than one does (%.2f against %.2f)" % [two, one])


## How often a man gets his hands on somebody in one of these positions.
func _reaches(id: String, role: String, wanted: Array, n: int) -> float:
	var row: Array = RunPlays.SCHEMES[id]
	var f := Formations.singleback()
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": row[1], "carrier": "RB", "track": row[2], "gap": absi(row[3])}
	spec["blocks"] = RunPlays.scheme(id, spec, f)
	var p := RunPlays.build(id, "Singleback", f, spec)
	var hits := 0
	var g := _match(504)
	for i in n:
		g.rng.seed = 700 + i
		_call(g, p)
		var seen := {"hit": false}
		_run(g, 8.0, func() -> bool:
			var on: Player = g.off_by_role[role].engaged_with
			seen["hit"] = seen["hit"] or (on != null and on.role in wanted)
			return g.state != FootballMatch.State.PRE_SNAP and g.state != FootballMatch.State.LIVE)
		hits += int(seen["hit"])
	g.queue_free()
	return hits / float(n)


func test_pullers_arrive() -> void:
	var kick := _reaches("counter", "LG", ["DE2", "SLB"], 16)
	_ok(kick >= 0.7, "the guard on Counter gets to the end (%.2f)" % kick)
	var trap := _reaches("trap", "LG", ["DT1", "DT2"], 16)
	_ok(trap >= 0.7, "the guard on Trap gets to the tackle left for him (%.2f)" % trap)
	var power := _reaches("power", "LG", ["MLB", "SLB", "WLB", "SS", "FS"], 16)
	_ok(power >= 0.4, "the guard on Power gets up to somebody (%.2f)" % power)


func _option_play(n: String) -> PlayData:
	for p: PlayData in RunPlays.options():
		if p.name == n:
			return p
	return null


func test_handoff_options() -> void:
	for n: String in ["Zone Read", "Power Read"]:
		for flip: bool in [false, true]:
			var p := _option_play(n)
			if flip:
				p = p.mirrored()
			var g := _with_person(505, p)
			var man: Player = null
			_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
			man = g.reader
			_ok(man != null and man.role in FC.DL_ROLES, "%s reads the end" % n)
			_ok((man.position.x - g.ball_x) * (-1.0 if flip else 1.0) > 0.0, "on the right side of the ball")
			var touched := {"it": false}
			_run(g, 4.0, func() -> bool:
				touched["it"] = touched["it"] or (man.engaged_with != null and g.option_open())
				return g.phase == FootballMatch.Phase.CARRIER)
			_ok(g.carrier == g.off_by_role[p.carrier], "%s: do nothing and he gives it" % n)
			_ok(not touched["it"], "%s: nobody blocks the man being read" % n)
			(g.input as Chooser).hold = true
			_call(g, p)
			_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.CARRIER)
			_ok(g.carrier == g.qb and g.kept and g.ball.holder == g.qb, "%s: press the button and he keeps it" % n)
			g.queue_free()


func test_pitch_options() -> void:
	for n: String in ["Speed Option", "Orbit Option"]:
		var forward := 0
		var caught := 0
		var g := _with_person(506, _option_play(n))
		var me := g.input as Chooser
		for i in 24:
			g.rng.seed = 40 + i
			_call(g, _option_play(n) if i % 2 == 0 else _option_play(n).mirrored())
			_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.CARRIER)
			_ok(g.carrier == g.qb, "%s: the quarterback starts out with it" % n)
			_run(g, 0.15 + 0.03 * i)
			if g.state != FootballMatch.State.LIVE or not g.can_pitch():
				continue
			var man: Player = g.off_by_role[g.play.option["pitch"]]
			me.press = true
			_run(g, 0.02)
			var from := g.qb.position.z
			_run(g, 2.0, func() -> bool:
				return g.ball.holder == man or g.state != FootballMatch.State.LIVE)
			caught += int(g.ball.holder == man and g.carrier == man)
			forward += int(man.position.z < from - 0.05)
		_ok(caught >= 12 and forward == 0, "%s: pitches are caught (%d) and never go forward (%d)" % [n, caught, forward])
		me.press = false
		_call(g, _option_play(n))
		_run(g, 25.0, func() -> bool: return g.state != FootballMatch.State.LIVE and g.state != FootballMatch.State.PRE_SNAP)
		_ok(g.last_result.type == "run", "%s: with no pitch it is a quarterback run" % n)
		g.queue_free()


func test_rpos() -> void:
	for n: String in ["RPO Slant", "RPO Bubble", "RPO Flat Keeper", "RPO Stick Keeper"]:
		var p := _option_play(n)
		var g := _with_person(507, p)
		var me := g.input as Chooser
		var far := {"most": 0.0}
		_run(g, 6.0, func() -> bool:
			if g.state == FootballMatch.State.LIVE and g.phase != FootballMatch.Phase.CARRIER:
				for role: String in FC.OL_ROLES:
					far["most"] = maxf(far["most"], g.los_z - g.off_by_role[role].position.z)
			return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.CARRIER)
		_ok(g.carrier == g.rb, "%s: do nothing and he gives it" % n)
		_ok(far["most"] <= 3.05, "%s: no lineman is more than 3 yards downfield before that (%.1f)" % [n, far["most"]])
		var index := -1
		for i in g.receivers.size():
			if g.receivers[i] != null:
				index = i
		_call(g, p)
		_run(g, 6.0, func() -> bool: return g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.OPTION)
		me.throw = {"index": index, "power": 1.0}
		_run(g, 0.1)
		_ok(g.phase == FootballMatch.Phase.AIR and g.ball.target == g.receivers[index], "%s: a receiver's button pulls it and throws" % n)
		me.throw = {}
		me.hold = true
		_call(g, p)
		_run(g, 6.0, func() -> bool:
			return g.state == FootballMatch.State.LIVE and g.time > 0.3 and (g.phase == FootballMatch.Phase.CARRIER or g.kept))
		if p.option["kind"] == "rpo_keep":
			_ok(g.kept and g.phase == FootballMatch.Phase.QB, "%s: press the button and he keeps it, still able to throw" % n)
			_run(g, 0.2)
			me.throw = {"index": index, "power": 1.0}
			_run(g, 0.05)
			_ok(g.phase == FootballMatch.Phase.AIR, "%s: and does" % n)
		else:
			_ok(g.carrier == g.rb and not g.kept, "%s: there is no keeping this one" % n)
		g.queue_free()


## A keeps it on a gamepad. The same button snaps the ball, throws to a
## receiver and lowers a runner's shoulder, so none of those may get mixed up.
func test_keep_button() -> void:
	InputSetup.ensure()
	_ok(InputMap.action_get_events("keep").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A), "A or Cross keeps it")
	_ok(InputMap.action_get_events("pitch").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER), "LB or L1 pitches it")
	_ok(Glyphs.label("keep", Glyphs.Style.XBOX) == "A" and Glyphs.label("keep", Glyphs.Style.PLAYSTATION) == "Cross", "and is called that")
	var f := Formations.shotgun()
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": "handoff", "carrier": "RB", "track": "zone", "gap": -1}
	spec["blocks"] = RunPlays.scheme("inside_zone", spec, f)
	spec["routes"] = {"H": "flat", "X": "slant", "Y": "hitch", "Z": "go"}
	for role: String in spec["routes"]:
		spec["blocks"].erase(role)
	for kind: String in ["rpo", "rpo_keep"]:
		spec["option"] = {"kind": kind, "read": "edge_right", "pitch": ""}
		var p := RunPlays.build("Buttons", "Shotgun", f, spec)
		_ok(p.validate().is_empty(), "%s with four routes is legal %s" % [kind, p.validate()])
		var used: Array = ["H", "X", "Y", "Z"].map(func(role: String) -> int: return p.assign[role]["button"])
		_ok((1 in used) == (kind == "rpo"), "%s: A is a receiver's only when it does not keep the ball %s" % [kind, used])


## The man being read is fooled for longer the less aware he is, and goes one
## way or the other.
func test_reading_the_end() -> void:
	var g := _with_person(508, _option_play("Zone Read"))
	var end: Player = g.def_by_role["DE1"]
	end.data.awareness = 95
	var sharp := DefenderBrain.fooled_for(end)
	end.data.awareness = 60
	_ok(DefenderBrain.fooled_for(end) > sharp + 0.2, "a dull end is fooled for longer")
	var went := {true: 0, false: 0}
	for i in 30:
		g.rng.seed = i
		_call(g, _option_play("Zone Read"))
		_run(g, 4.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		went[(g.reader.brain as DefenderBrain).plays_qb] += 1
	_ok(went[true] >= 6 and went[false] >= 6, "he takes the back sometimes and the quarterback sometimes %s" % went)
	_call(g, OffensePlaybook.slants())
	_ok(g.man_to_read() == null, "a pass has nobody to read")
	_call(g, _option_play("Speed Option"))
	_ok(g.man_to_read() != null, "an option shows him before the snap")
	g.queue_free()


func test_motion_rules() -> void:
	var gun := Formations.shotgun()
	_ok("X" not in Motions.movers(gun) and "H" in Motions.movers(gun), "a man on the line cannot go in motion")
	_ok(not RunPlays.check_motion({"role": "X", "kind": "short", "x": -10.0}, gun).is_empty(), "and is refused")
	for f: Dictionary in Formations.built_in().values():
		for role: String in Motions.movers(f):
			for kind: String in Motions.KINDS:
				var m := Motions.build(kind, role, f)
				var path: Array = m["path"]
				var end: Vector2 = path[path.size() - 1]
				_ok(end.y <= Formations.OFF_Y + 0.01, "%s %s ends off the line" % [role, kind])
				if Motions.check(m, f).is_empty():
					var before: Vector2 = f[role] if path.size() < 2 else path[path.size() - 2]
					_ok(not Motions.is_timed(kind) or end.y - before.y <= absf(end.x - before.x) * 0.5 + 0.01, "%s %s is not going upfield" % [role, kind])
	_ok(not RunPlays.check_motion({"role": "H", "kind": "across", "x": 9.0}, gun).is_empty(), "he cannot end on top of somebody")
	# A route is drawn from where he ends up.
	var p := OffensePlaybook.custom_pass("t", "Shotgun", gun, _routes({"H": "go"}), {"role": "H", "kind": "across", "x": 5.0})
	_ok(p.validate().is_empty() and (p.assign["H"]["points"][0] as Vector2).x > 3.0, "his route starts from the end of his motion")


func test_motion_at_the_line() -> void:
	var gun := Formations.shotgun()
	for kind: String in Motions.KINDS:
		var m := {"role": "H", "kind": kind}
		if kind == "across":
			m["x"] = 5.5
		if kind == "short":
			m["x"] = -6.0
		var p := OffensePlaybook.custom_pass("t", "Shotgun", gun, _routes(), m)
		var g := _with_person(509, p)
		var me := g.input as Chooser
		me.snap = false
		me.menu = true
		_run(g, 2.0)
		_ok(not g.pre.started, "%s: he waits while a menu is open" % kind)
		me.menu = false
		_run(g, 0.2)
		_ok(g.pre.started, "%s: then goes by himself" % kind)
		_ok(not g.flip_play(), "%s: and it is too late to flip it" % kind)
		me.snap = true
		var h: Player = g.off_by_role["H"]
		var moved := {"others": 0.0}
		_run(g, 8.0, func() -> bool:
			if g.state == FootballMatch.State.PRE_SNAP:
				for o: Player in g.offense:
					if o != h:
						moved["others"] = maxf(moved["others"], o.vel.length())
			return g.state == FootballMatch.State.LIVE)
		_ok(g.state == FootballMatch.State.LIVE, "%s: the ball is snapped" % kind)
		var spot: Vector2 = p.at_snap()["H"]
		_ok(FieldGeo.hdist(h.position, FieldGeo.play_to_world(spot, g.ball_x, g.los_z)) < 1.0, "%s: with him at his spot" % kind)
		_ok(h.vel.z > -1.0, "%s: not running upfield" % kind)
		_ok((h.vel.length() > 2.0) == Motions.is_timed(kind), "%s: moving only if he should be (%.1f)" % [kind, h.vel.length()])
		_ok(moved["others"] < 0.1, "%s: and nobody else moving" % kind)
		# Left too long, he pulls up there.
		me.snap = false
		_call(g, p)
		_run(g, 9.0)
		_ok(g.state == FootballMatch.State.PRE_SNAP and g.pre.stopped and h.vel.length() < 0.1, "%s: with no snap he stops and sets" % kind)
		g.queue_free()


func test_defense_answers_motion() -> void:
	var p := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes(), {"role": "H", "kind": "across", "x": 5.0})
	var went := {}
	for man: bool in [true, false]:
		var d := DefensePlaybook.cover_1() if man else DefensePlaybook.cover_3()
		var g := _with_person(510, p, d)
		(g.input as Chooser).snap = false
		_run(g, 0.5)
		var who: Player = null
		var before := {}
		for r: Player in g.defense:
			before[r] = r.position.x
			if d.assign[r.role]["type"] == "man" and d.assign[r.role]["target"] == "H":
				who = r
		_run(g, 7.0)
		var most := 0.0
		for r: Player in g.defense:
			most = maxf(most, absf(r.position.x - before[r]))
		went[man] = most
		if man:
			_ok(who != null and absf(who.position.x - g.off_by_role["H"].position.x) < 2.5, "in man, the man who has him goes with him")
		g.queue_free()
	_ok(went[true] > 7.0 and went[false] < 4.0, "in a zone nobody crosses the field (%.1f against %.1f)" % [went[false], went[true]])


func _counter_spec(f: Dictionary) -> Dictionary:
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": "handoff", "carrier": "RB", "track": "counter", "gap": -3}
	spec["blocks"] = RunPlays.scheme("counter", spec, f)
	spec["blocks"]["C"] = RunBlocks.job("cut", 1, -1, "first", "climb")
	return spec


func test_runs_round_trip() -> void:
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	book.load_file()
	var gun := Formations.shotgun()
	var counter := _counter_spec(gun)
	_ok(book.save_run("My Counter", "Shotgun", gun, counter) == "", "a run is saved")
	var rpo := RunPlays.empty_spec()
	rpo["option"] = {"kind": "rpo_keep", "read": "edge_right", "pitch": ""}
	rpo["routes"] = {"Z": "slant", "RB": "go"}
	rpo["motion"] = {"role": "H", "kind": "short", "x": -6.0}
	rpo["blocks"] = RunPlays.scheme("inside_zone", rpo, gun)
	_ok(book.save_run("My RPO", "Shotgun", gun, rpo) == "", "an option play is saved")
	_ok(book.save_play("My Motion", "Shotgun", gun, _routes(), "", {"role": "H", "kind": "across", "x": 5.0}) == "", "a pass with motion is saved")
	_ok(book.save_scheme("My Blocks", counter["blocks"], -1) == "", "a scheme is saved")
	_ok(book.save_scheme("Power", counter["blocks"], -1) != "", "built-in scheme names are refused")
	_ok(book.save_run("Zone Read", "Shotgun", gun, counter) != "", "and built-in play names")
	var broken := counter.duplicate(true)
	broken["blocks"].erase("LT")
	_ok(book.save_run("Bad", "Shotgun", gun, broken) != "", "everybody needs a block")
	broken["blocks"]["LT"] = RunBlocks.job("crack")
	_ok("LT" in book.save_run("Bad", "Shotgun", gun, broken), "and one he can do")

	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty() and again.plays.size() == 3 and again.schemes.size() == 1, "everything comes back %s" % [again.problems])
	var was := book.play_data()
	var now := again.play_data()
	for i in was.size():
		_ok(now[i].validate().is_empty() and now[i].name == was[i].name and now[i].kind == was[i].kind, "%s is a legal play" % was[i].name)
		_ok(_same_job(now[i].assign, was[i].assign) and _same_job(now[i].motion, was[i].motion) and _same_job(now[i].option, was[i].option), "%s is just the same" % was[i].name)
	_ok(_same_job(again.schemes[0]["blocks"], counter["blocks"]) and again.schemes[0]["toward"] == -1, "and so is the scheme")
	_ok(not again.plays[1]["spec"]["routes"].has("RB"), "a route the play has no use for is not kept")
	_ok(FileAccess.file_exists(path + ".bak") == false, "saving over a file this version wrote makes no backup")

	# The computer never gets any of it.
	var g := _match(511)
	g.queue_free()
	for p: PlayData in OffensePlaybook.all():
		_ok(not p.name.begins_with("My "), "%s is not one of theirs" % p.name)
	_remove_playbook(path)


func test_version_two_playbook() -> void:
	var path := _temp_playbook()
	var book := CustomPlaybook.new(path)
	_ok(book.save_play("Old One", "Shotgun", Formations.shotgun(), _routes()) == "", "a play to start from")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data["version"] = 2
	data.erase("schemes")
	data["plays"][0].erase("motion")
	var text := JSON.stringify(data)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var old := CustomPlaybook.new(path)
	old.load_file()
	_ok(old.problems.is_empty() and old.plays.size() == 1, "a version 2 file loads %s" % [old.problems])
	_ok(old.play_data()[0].motion.is_empty(), "its plays have no motion")
	_ok(FileAccess.get_file_as_string(path) == text, "loading does not touch it")
	_ok(old.save_formation("Trips", _trips()) == "", "saving works")
	_ok(FileAccess.get_file_as_string(path + ".bak") == text, "and the old file is kept the first time")
	_ok(old.save_formation("Bunch", _bunch()) == "" and not FileAccess.file_exists(path + ".bak2"), "but only the first time")
	_remove_playbook(path)


## Whatever is picked on the run editor, everybody ends up with a job he can do.
func test_run_editor() -> void:
	var book := CustomPlaybook.new(_temp_playbook())
	var ed := RunEditor.new()
	ed.book = book
	ed.build()
	root.add_child(ed)
	for n: String in ["Singleback", "Shotgun"]:
		var f: Dictionary = Formations.built_in()[n]
		var spec := RunPlays.empty_spec()
		ed.edit(spec, f, false)
		_ok(RunPlays.check(f, ed.finished()).is_empty(), "%s: a new run is ready to save" % n)
		for t: String in RunPlays.TYPES:
			ed._on_type(t)
			var errs := RunPlays.check(f, ed.finished())
			_ok(errs.is_empty() or (t == "sneak" and n == "Shotgun"), "%s: changing it to a %s leaves it legal %s" % [n, t, errs])
			ed._on_hole(-int(ed.spec["run"]["gap"]) if t != "jet" else int(ed.spec["run"]["gap"]))
			errs = RunPlays.check(f, ed.finished())
			_ok(errs.is_empty() or (t == "sneak" and n == "Shotgun"), "%s: and going the other way %s" % [n, errs])
		spec = RunPlays.empty_spec()
		ed.edit(spec, f, true)
		for k: String in RunPlays.OPTIONS:
			ed._on_option(k)
			var errs := RunPlays.check(f, ed.finished())
			_ok(errs.is_empty(), "%s: a %s option is legal as it comes %s" % [n, k, errs])
			_ok(RunPlays.build("t", n, f, ed.finished()).validate().is_empty(), "%s: and can be played" % n)
	# Schemes: a side at a time, and one of your own both ways.
	ed.edit(RunPlays.empty_spec(), Formations.singleback(), false)
	ed.apply("power")
	_ok(ed.spec["blocks"]["LG"]["block"] == "pull", "Power to the right pulls the left guard")
	ed._on_hole(-3)
	_ok(ed.spec["blocks"]["RG"]["block"] == "pull", "turned round, it pulls the right guard")
	ed.role = "C"
	ed.refresh()
	ed.block.step(1)
	var mine: String = ed.spec["blocks"]["C"]["block"]
	ed.scheme_name.text = "Mine"
	ed._keep_scheme()
	_ok(book.schemes.size() == 1, "your own scheme is saved")
	ed.apply("inside_zone")
	_ok(ed._side() == 1 and ed.spec["blocks"]["C"]["block"] == "zone", "another scheme replaces it")
	ed.apply("own:Mine")
	_ok(ed.spec["blocks"]["LG"]["block"] == "pull" and ed.spec["blocks"]["C"]["block"] == mine, "and yours comes back, turned to suit the run")
	ed.queue_free()
	_remove_playbook(book.path)


func test_computer_calls_options() -> void:
	var g := _game(512)
	var bot := g.input as BotInput
	var n := {"run": 0, "option": 0, "pass": 0, "rpo": 0, "flipped": 0, "all": 0}
	g.drive.down = 1
	for i in 1500:
		var p := bot.pick_play(g)
		if p == null or p.is_kick():
			continue
		n["all"] += 1
		n["flipped"] += int(p.flipped)
		n[("option" if not p.option.is_empty() and p.kind == "run" else p.kind)] += 1
	_near(n["flipped"] / float(n["all"]), 0.5, "half of its plays are flipped", 0.06)
	_ok(n["option"] > n["run"] * 0.15 and n["option"] < n["run"] * 0.6, "options are about a quarter of its runs %s" % n)
	_ok(n["rpo"] > n["pass"] * 0.06 and n["rpo"] < n["pass"] * 0.3, "RPOs are about an eighth of its passes %s" % n)
	g.queue_free()


# ------------------------------------------------------------------ saved files from older builds

const Maker := preload("res://tools/make_fixtures.gd")
const Checker := preload("res://tools/check_playbook.gd")
const SimReport := preload("res://tests/sim_report.gd")
const FIXTURE_TESTS := [
	"test_v3_fixture_loads", "test_clash_fixture_loads_today", "test_legacy_resolve_is_unchanged",
	"test_v3_franchise_fixture_loads",
]
const FIXTURE_FILES := [
	"playbook_v3_under.json", "playbook_v3_clash.json", "legacy_resolve.json",
	"franchise_v3.json", "franchise_v3_overalls.json",
]

## Where the saved files are kept. Only test_fixture_tests_need_their_files
## ever points this anywhere else.
var _fixtures := "res://tests/fixtures/"


## What is in a file kept in tests/fixtures. One that is not there, or has
## nothing in it, is a failure and comes back as "".
func _fixture_text(file: String) -> String:
	var text := FileAccess.get_file_as_string(_fixtures + file) if FileAccess.file_exists(_fixtures + file) else ""
	_ok(text != "", "%s is in tests/fixtures" % file)
	return text


## A file kept in tests/fixtures, read as JSON. One that is missing or cannot
## be read is a failure and comes back empty, so a test can stop there.
func _fixture_json(file: String) -> Dictionary:
	var text := _fixture_text(file)
	if text == "":
		return {}
	var json := JSON.new()
	var data: Variant = json.data if json.parse(text) == OK else null
	var good := data is Dictionary and not (data as Dictionary).is_empty()
	_ok(good, "%s can be read" % file)
	return data if good else {}


## A copy, in the cache folder, of a file kept in tests/fixtures. The files
## there were saved by an older build and are never opened for writing.
## Returns "", with a failure counted, when no copy could be made.
func _fixture_copy(file: String) -> String:
	var text := _fixture_text(file)
	if text == "":
		return ""
	var path := OS.get_cache_dir().path_join("%s%s" % [_fixture_copy_prefix(), file])
	_remove_playbook(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	_ok(f != null, "a copy of %s can be made to work on" % file)
	if f == null:
		return ""
	f.store_string(text)
	f.close()
	return path


func _fixture_copy_prefix() -> String:
	return "open_football_fixture_%d_" % OS.get_process_id()


## "name [formation]" for everything in one list of a playbook, in order.
func _book_names(list: Array) -> Array[String]:
	var out: Array[String] = []
	for e: Variant in list:
		if not e is Dictionary or not e.get("name") is String:
			out.append("(not an entry)")
		else:
			out.append("%s [%s]" % [e["name"], e["formation"]] if (e as Dictionary).has("formation") else String(e["name"]))
	return out


## Loads a copy of a saved playbook and checks that everything in it is there
## and usable, then saves something new to it and checks nothing was lost.
## `want` is what the file is known to hold: list -> its names. Returns false
## when the file is not there to be loaded or does not hold what it should,
## which has by then been counted as a failure.
func _book_fixture_loads(file: String, want: Dictionary) -> bool:
	var raw := _fixture_json(file)
	var path := _fixture_copy(file)
	if raw.is_empty() or path == "":
		_remove_playbook(path)
		return false
	var text := _fixture_text(file)
	_ok(raw.get("version") is float and int(raw["version"]) == 3, "%s is a version 3 file" % file)
	var book := CustomPlaybook.new(path)
	book.load_file()
	_ok(book.problems.is_empty(), "%s loads without complaint %s" % [file, book.problems])
	_ok(FileAccess.get_file_as_string(path) == text, "%s: loading does not touch the file" % file)
	var lists := func(b: CustomPlaybook) -> Dictionary:
		return {"formations": b.formations, "plays": b.plays, "schemes": b.schemes, "def_formations": b.def_formations, "def_plays": b.def_plays}
	var loaded: Dictionary = lists.call(book)
	var whole := true
	for key: String in want:
		var had: Array = raw[key] if raw.get(key) is Array else []
		var in_order := _book_names(loaded[key]) == _book_names(had)
		var as_saved := _same_set(_book_names(loaded[key]), want[key])
		whole = whole and in_order and as_saved
		_ok(in_order, "%s: every one of the %s in the file is loaded, in order %s" % [file, key, _book_names(loaded[key])])
		_ok(as_saved, "%s: and they are the %s it was saved with %s" % [file, key, _book_names(loaded[key])])
	# Not only by name: every spot, route, block and job in the file is in what loaded.
	var left_out := Checker.findings(raw, book)
	_ok(left_out.is_empty(), "%s: nothing in the file is left out of what loads %s" % [file, left_out])
	for p: PlayData in book.play_data():
		_ok(p.validate().is_empty(), "%s: %s is a legal play %s" % [file, p.name, p.validate()])
	for d: DefPlayData in book.def_play_data():
		_ok(d.validate().is_empty() and d.assign.size() == 11, "%s: %s is a legal call %s" % [file, d.name, d.validate()])
		_ok(d.resolve(OffensePlaybook.slants()).size() == 11, "%s: %s lines up against a play" % [file, d.name])

	# Saving to it keeps all of it, just as it was.
	var before := JSON.stringify(_book_parts(book))
	var spare := _moved(Formations.shotgun(), {"RB": Vector2(-1.8, -5.0)})
	_ok(book.save_formation("Spare Set", spare) == "", "%s: something new can be saved to it" % file)
	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty(), "%s: it loads again after that %s" % [file, again.problems])
	_ok(CustomPlaybook.find(again.formations, "Spare Set") >= 0, "%s: with the new formation" % file)
	_ok(again.remove(again.formations, "Spare Set") == "", "%s: which can be taken out again" % file)
	_ok(JSON.stringify(_book_parts(again)) == before, "%s: and everything else exactly as it was" % file)
	_remove_playbook(path)
	return whole


## What a playbook holds, reduced to what was saved: names, formations, spots,
## routes, runs, blocks and jobs.
func _book_parts(book: CustomPlaybook) -> Dictionary:
	var out := {}
	var lists := {"formations": book.formations, "plays": book.plays, "schemes": book.schemes, "def_formations": book.def_formations, "def_plays": book.def_plays}
	for key: String in lists:
		var rows: Array = []
		for e: Dictionary in lists[key]:
			var row := {}
			for field: String in ["name", "formation", "routes", "motion", "spec", "blocks", "toward", "assigns"]:
				if e.has(field):
					row[field] = e[field]
			if e.has("positions"):
				var roles: Array = e["positions"].keys()
				roles.sort()
				var spots: Array[String] = []
				for role: String in roles:
					spots.append("%s %.2f %.2f" % [role, e["positions"][role].x, e["positions"][role].y])
				row["positions"] = spots
			rows.append(row)
		out[key] = rows
	return out


func test_v3_fixture_loads() -> void:
	var file := "playbook_v3_under.json"
	var whole := _book_fixture_loads(file, {
		"formations": ["Trips Right"],
		"plays": [
			"Trips Flood [Trips Right]", "Trips Counter [Trips Right]", "Trips Read [Trips Right]", "Trips RPO [Trips Right]",
			"Gun Mesh [Shotgun]", "Gun Keeper [Shotgun]", "Single Iso [Singleback]", "Drive [Shotgun]",
		],
		"schemes": ["My Blocks"],
		"def_formations": ["4-3 Under", "Big Nickel"],
		"def_plays": [
			"4-3 Under Cover 2 [4-3 Under]", "4-3 Under Tampa 2 [4-3 Under]", "4-3 Under Cover 3 [4-3 Under]",
			"Big Nickel Fire [Big Nickel]",
		],
	})

	if not whole:
		return          # counted above: there is nothing here to look inside

	# And what was saved is what comes back.
	var path := _fixture_copy(file)
	if path == "":
		return
	var book := CustomPlaybook.new(path)
	book.load_file()
	var plays := {}
	for p: PlayData in book.play_data():
		plays[p.name] = p
	var calls := {}
	for d: DefPlayData in book.def_play_data():
		calls[d.name] = d
	var there := plays.has_all(["Trips Flood", "Trips Counter", "Trips Read", "Trips RPO", "Gun Keeper", "Drive", "Single Iso"]) \
		and calls.has_all(["4-3 Under Cover 2", "4-3 Under Cover 3", "4-3 Under Tampa 2", "Big Nickel Fire"]) \
		and book.schemes.size() == 1 and CustomPlaybook.find(book.def_formations, "4-3 Under") >= 0
	_ok(there, "every play, call, scheme and front it was saved with can be looked up %s %s" % [plays.keys(), calls.keys()])
	if not there:
		_remove_playbook(path)
		return
	var flood: PlayData = plays["Trips Flood"]
	_ok(flood.kind == "pass" and flood.motion.get("role", "") == "H" and flood.assign["X"]["route"] == "comeback", "the pass keeps its motion and its routes")
	_near((flood.at_snap()["H"] as Vector2).x, 9.0, "and where the motion ends")
	var counter: PlayData = plays["Trips Counter"]
	_ok(counter.kind == "run" and counter.guided and counter.option.is_empty() and counter.aim_x < 0.0, "the run is a drawn-up run to the left")
	var read: PlayData = plays["Trips Read"]
	_ok(read.kind == "run" and read.option.get("kind", "") == "handoff" and read.option.get("read", "") == "edge_right", "the option play still reads the right end")
	var rpo: PlayData = plays["Trips RPO"]
	_ok(rpo.kind == "rpo" and rpo.assign["Z"]["route"] == "slant" and rpo.assign["H"]["route"] == "bubble", "the RPO keeps its routes")
	var keeper: PlayData = plays["Gun Keeper"]
	_ok(keeper.kind == "rpo" and keeper.option.get("kind", "") == "rpo_keep" and keeper.motion.get("role", "") == "H", "the keeper is still one, with its motion")
	_ok((plays["Drive"] as PlayData).formation == "Shotgun" and (plays["Drive"] as PlayData).assign["X"]["route"] == "comeback", "their own Drive is still theirs")
	_ok((plays["Single Iso"] as PlayData).formation == "Singleback", "a run saved under a built-in formation stays there")
	_ok(book.schemes[0]["blocks"].size() >= 5 and int(book.schemes[0]["toward"]) == -1, "the blocking scheme has its blocks and its side")

	var under: Dictionary = book.def_formations[CustomPlaybook.find(book.def_formations, "4-3 Under")]["positions"]
	_ok((under["SLB"] as Vector2).is_equal_approx(Vector2(5.0, 1.0)) and (under["DT2"] as Vector2).is_equal_approx(Vector2(0.8, 0.9)), "the 4-3 Under is where it was drawn")
	var c2: DefPlayData = calls["4-3 Under Cover 2"]
	_ok(c2.formation == "4-3 Under" and c2.assign["SLB"] == {"type": "man", "target": "Y"} and c2.align["SLB"]["over"] == "Y", "a man job in it lines up over his man")
	_ok(c2.assign["WLB"]["type"] == "man" and not c2.align.has("WLB") and c2.assign["CB1"]["type"] == "zone", "beside a back's man and the zones")
	var c3: DefPlayData = calls["4-3 Under Cover 3"]
	_ok(c3.align.keys() == ["SS"] and (c3.positions["FS"] as Vector2).is_equal_approx(Vector2(0.0, 14.5)), "Cover 3 has its safeties where they were put")
	var spots := c3.resolve(OffensePlaybook.slants())
	_near((spots["SS"] as Vector2).x, (OffensePlaybook.slants().positions["Y"] as Vector2).x - 0.5, "and its strong safety goes out over the tight end")
	_near((spots["SLB"] as Vector2).x, 5.0, "while the Sam stays on the line")
	var tampa: DefPlayData = calls["4-3 Under Tampa 2"]
	_ok(tampa.align.is_empty() and tampa.assign["WLB"].get("carry", false) and tampa.assign["MLB"]["deep"], "Tampa 2 is all zone, with its vertical hooks")
	var fire: DefPlayData = calls["Big Nickel Fire"]
	_ok(fire.assign["MLB"]["type"] == "rush" and fire.align.size() == 4 and fire.formation == "Big Nickel", "the nickel blitz sends its linebacker")
	_ok(OffensePlaybook.with_saved(book.play_data()).filter(func(p: PlayData) -> bool: return p.name == "Drive").size() == 1, "and they are offered Drive once")
	_remove_playbook(path)


## A playbook whose names a later build may want for plays and formations of
## its own. Everything in it is the person's, and stays.
func test_clash_fixture_loads_today() -> void:
	_book_fixture_loads("playbook_v3_clash.json", {
		"formations": ["Heavy Wing"],
		"plays": ["Counter [Heavy Wing]", "Trap [Heavy Wing]", "Power [Singleback]", "Draw [Shotgun]", "RB Screen [Shotgun]"],
		"schemes": ["My Trap"],
		"def_formations": ["4-3 Over", "Nickel 4-2-5", "Bear 46", "Under Front"],
		"def_plays": [
			"Sam Fire Zone [4-3 Over]", "Nickel Fire [Nickel 4-2-5]", "Bear Zero [Bear 46]",
			"Tex Cover 1 [Under Front]", "Prevent Quarters [Prevent]",
		],
	})


## The built-in calls line up against the built-in plays exactly where they
## did when the table was written, as called and with both flipped. Exactly
## is to the last digit: a spot that is out by the least a spot can be is a
## failure.
func test_legacy_resolve_is_unchanged() -> void:
	var near := _table_spot("3.8000002,-17.4")
	_ok(near == Vector2(3.8000002, -17.4) and near != Vector2(3.8, -17.4) and _table_spot("3.8,4.6") == Vector2(3.8, 4.6), "a spot is read to the last digit: the next number along is another spot")
	_ok(_table_spot("3.8") == Vector2.INF and _table_spot(null) == Vector2.INF, "and what is not a spot is no spot on the field")

	var table := _fixture_json("legacy_resolve.json")
	_ok(table.size() == 400, "the table has every line-up it was written with (%d)" % table.size())
	var calls := {}
	for d: DefPlayData in DefensePlaybook.for_people():
		calls["%s/%s" % [d.formation, d.name]] = d
	var plays := {}
	for p: PlayData in OffensePlaybook.for_people():
		plays["%s/%s" % [p.formation, p.name]] = p
	var seen := {}
	var fine := 0
	for key: String in table:
		var parts := key.split("|")
		var row: Variant = table[key]
		var known := parts.size() == 3 and row is Dictionary and parts[2] in ["called", "mirrored"] and calls.has(parts[0]) and plays.has(parts[1])
		_ok(known, "%s is still in the playbooks" % key)
		if not known:
			continue
		var d: DefPlayData = calls[parts[0]]
		var p: PlayData = plays[parts[1]]
		seen[parts[0]] = true
		var spots := d.mirrored().resolve(p.mirrored()) if parts[2] == "mirrored" else d.resolve(p)
		var wrong := ""
		for role: String in FC.DEF_ROLES:
			var now: Vector2 = spots[role]
			var was: Variant = row.get(role)
			if now != _table_spot(was):
				wrong += " %s %s,%s (was %s)" % [role, var_to_str(now.x), var_to_str(now.y), was]
			if was is String:
				for number: String in (was as String).split(","):
					fine += int(number.get_slice(".", 1).length() > 4)
		_ok(wrong == "" and spots.size() == 11, "%s lines up as it did:%s" % [key, wrong])
	_ok(seen.size() == 8, "all eight calls are in it %s" % [seen.keys()])
	_ok(fine > 0, "and the table holds spots that four decimal places would not have told apart (%d)" % fine)


## The spot a line-up table means by "x,y". The numbers are written with every
## digit they have, so the spot comes back as the very one that was written
## down. Anything else is no spot at all.
func _table_spot(text: Variant) -> Vector2:
	if not text is String:
		return Vector2.INF
	var xy := (text as String).split(",")
	return Vector2(xy[0].to_float(), xy[1].to_float()) if xy.size() == 2 else Vector2.INF


func test_v3_franchise_fixture_loads() -> void:
	var raw := _fixture_json("franchise_v3.json")
	var table := _fixture_json("franchise_v3_overalls.json")
	var path := _fixture_copy("franchise_v3.json")
	if raw.is_empty() or table.is_empty() or path == "":
		_remove_playbook(path)
		return
	var text := _fixture_text("franchise_v3.json")
	_ok(raw.get("version") is float and int(raw["version"]) == 3, "the saved league is a version 3 file")
	var f := Franchise.load_file(path)
	_ok(f != null, "the saved league loads")
	if f == null:
		_remove_playbook(path)
		return
	_ok(FileAccess.get_file_as_string(path) == text, "loading does not touch the file")
	_ok(f.teams.size() == 4 and f.season == 2 and f.phase == Franchise.Phase.REGULAR_SEASON and f.week == 2, "four teams, two weeks into the second season")
	_ok(f.history.size() == 1 and f.user() != null and f.schedule.size() > 2, "with its history, its owner and its schedule")
	for t: FranchiseTeam in f.teams:
		_ok(t.players.size() == Ratings.ROSTER_SIZE and t.problems().is_empty(), "%s has a full roster %s" % [t.full_name(), t.problems()])
	var everybody: Array[PlayerData] = []
	for t: FranchiseTeam in f.teams:
		everybody.append_array(t.players)
	everybody.append_array(f.free_agents)
	_ok(everybody.size() == table.size() and table.size() == 263, "every player is there (%d of %d)" % [everybody.size(), table.size()])
	for p: PlayerData in everybody:
		var was: Variant = table.get(str(p.id))
		var same := was is Dictionary and was.get("ovr") is float and was.get("potential") is float and was.get("pos") is String and was.get("r") is Array
		if same:
			same = p.ovr == int(was["ovr"]) and p.potential == int(was["potential"]) and p.pos == String(was["pos"])
			var r: Array = was["r"]
			for i in 19:
				same = same and i < r.size() and r[i] is float and int(p.get(PlayerData.RATINGS[i])) == int(r[i])
		_ok(same, "%s (%s, id %d) is rated as he was: %d overall" % [p.full_name, p.pos, p.id, p.ovr])
	_remove_playbook(path)


## The four tests above are worth nothing if they pass when what they read is
## gone. Each is run here against a folder where its files are missing, are
## empty, are not saved files at all, or hold nothing of what they should,
## and every time it has to count a failure, run to its end and leave no
## copy behind in the cache folder.
func test_fixture_tests_need_their_files() -> void:
	var real := _fixtures
	var kept := _failures
	var counted := _checks
	var folder := OS.get_cache_dir().path_join("open_football_no_fixtures_%d" % OS.get_process_id()) + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	var caught := {}
	var left_behind: Array[String] = []
	# null: the file is not there at all.
	var stand_ins := {"missing": null, "empty": "", "not a saved file": "nothing a game ever wrote", "a list": "[]", "bare": "{\"version\": 3}"}
	for what: String in stand_ins:
		for file: String in FIXTURE_FILES:
			if FileAccess.file_exists(folder + file):
				DirAccess.remove_absolute(folder + file)
			if stand_ins[what] != null:
				var f := FileAccess.open(folder + file, FileAccess.WRITE)
				f.store_string(stand_ins[what])
				f.close()
		for t: String in FIXTURE_TESTS:
			var failed: Array[String] = []
			_failures = failed
			_fixtures = folder
			call(t)
			_fixtures = real
			_failures = kept
			caught["%s, its files %s" % [t, what]] = failed.size()
			for name: String in DirAccess.get_files_at(OS.get_cache_dir()):
				if name.begins_with(_fixture_copy_prefix()):
					left_behind.append("%s (%s, %s)" % [name, t, what])
					DirAccess.remove_absolute(OS.get_cache_dir().path_join(name))
	_checks = counted       # what those runs counted was about the stand-ins, not the game
	for file: String in FIXTURE_FILES:
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)
	_ok(caught.size() == FIXTURE_TESTS.size() * stand_ins.size(), "every test was run against every kind of bad file (%d)" % caught.size())
	for key: String in caught:
		_ok(caught[key] > 0, "%s: it fails" % key)
	_ok(left_behind.is_empty(), "and none of them leaves a copy behind %s" % [left_behind])
	# The same tests, pointed back at the real files, find them.
	_ok(_fixtures == real and _fixture_text(FIXTURE_FILES[0]) != "", "the real files are still where they were")


## The playbook checker has to say so when part of a play is left out of what
## loads, which the loader itself does without a word.
func test_checker_sees_what_is_left_out() -> void:
	var raw := _fixture_json("playbook_v3_under.json")
	if raw.is_empty():
		return
	var path := OS.get_cache_dir().path_join("open_football_checker_%d.json" % OS.get_process_id())
	# What is done to the file, the line the checker must print for it, and
	# whether the loader says anything about it itself.
	var cases := [
		["nothing", func(_d: Dictionary) -> void: pass, "", false],
		["a block the game does not know", func(d: Dictionary) -> void: d["schemes"][0]["blocks"]["C"]["block"] = "no_such_block",
			"LOADED WITHOUT: My Blocks   blocks.C", false],
		["a part of a call this build has no use for", func(d: Dictionary) -> void: d["def_plays"][0]["tech"] = {"DE1": "L5"},
			"LOADED WITHOUT: 4-3 Under Cover 2   [4-3 Under]   tech", false],
		["a job for a man who is not on the field", func(d: Dictionary) -> void: d["def_plays"][0]["assigns"]["NB"] = "man_H",
			"LOADED WITHOUT: 4-3 Under Cover 2   [4-3 Under]   assigns.NB", false],
		["a list this build does not read", func(d: Dictionary) -> void: d["stunts"] = [{"name": "Tex"}],
			"NOT READ: \"stunts\"", false],
		["a side that is not a side", func(d: Dictionary) -> void: d["schemes"][0]["toward"] = -3,
			"LOADED CHANGED: My Blocks   toward", false],
		["a front saved twice", func(d: Dictionary) -> void: d["def_formations"].append(d["def_formations"][0].duplicate(true)),
			"NOT LOADED: 4-3 Under", true],
		["a route under the name it used to have", func(d: Dictionary) -> void: d["plays"][0]["routes"]["X"] = "spot_curl", "", false],
	]
	for c: Array in cases:
		var damaged: Dictionary = raw.duplicate(true)
		(c[1] as Callable).call(damaged)
		_remove_playbook(path)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(damaged, "\t"))
		f.close()
		var book := CustomPlaybook.new(path)
		book.load_file()
		var found := Checker.findings(damaged, book)
		_ok(book.problems.is_empty() != c[3], "%s: the loader %s %s" % [c[0], "complains" if c[3] else "says nothing", book.problems])
		if c[2] == "":
			_ok(found.is_empty(), "%s: the checker has nothing to report %s" % [c[0], found])
		else:
			var said := found.filter(func(line: String) -> bool: return line.begins_with(c[2]))
			_ok(said.size() == 1 and found.size() == 1, "%s: the checker says so, and only that %s" % [c[0], found])
	_remove_playbook(path)


## The tool that wrote the saved files will not write into the folder the
## game keeps its saves in, however that folder is named.
func test_fixtures_are_never_written_to_the_saves() -> void:
	var saves := ProjectSettings.globalize_path("user://").simplify_path()
	for out: String in [
		"", "user://", "user://franchises", saves, saves + "/", saves.path_join("franchises"),
		saves.path_join("playbooks/../franchises"), saves.get_base_dir().path_join("nobody/..").path_join(saves.get_file()),
		"/home/somebody/.local/share/godot/app_userdata/Some Game/franchises",
	]:
		_ok(Maker.refusal(out) != "", "'%s' is refused" % out)
	for out: String in ["res://tests/fixtures_elsewhere", "/tmp/open_football_fixtures", "/tmp/app_userdata_copy/x", "fixtures_out"]:
		_ok(Maker.refusal(out) == "", "'%s' is somewhere it may write (%s)" % [out, Maker.refusal(out)])
	_ok(Maker.full_path("fixtures_out").is_absolute_path() and Maker.full_path("/a/b/../c/") == "/a/c", "a folder is known by its whole path (%s)" % Maker.full_path("fixtures_out"))


# ------------------------------------------------------------------ what is written down about a play

## One seeded snap of a built-in play against `d`, with the computer at the
## controls. With `record` false nothing is written down about the play.
func _snap_played(seed_value: int, play_name: String, d: DefPlayData, record: bool = true) -> FootballMatch:
	var g := _match(seed_value)
	_call(g, _play_named(g, play_name), d)
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	if not record:
		g._tally = null
	_run(g, 40.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY)
	return g


func test_play_telemetry() -> void:
	# Runs: who was in the box, who rushed, who made the tackle and where.
	var tackles := 0
	for s in 8:
		var g := _snap_played(1200 + s, "Inside Zone", DefensePlaybook.cover_3())
		var r := g.last_result
		_ok(g.state == FootballMatch.State.POST_PLAY and r.type == "run", "seed %d: the run is played out" % s)
		_ok(r.def_name == "Cover 3" and r.def_formation == "4-3 Base" and r.play_id == "" and r.def_id == "", "seed %d: the call is written down" % s)
		# It is aimed straight at the right guard: halfway between two gaps counts as the wider.
		_ok(r.run_type == "inside_zone" and r.run_gap == 2 and r.is_carry() and not r.is_dropback(), "seed %d: it is an inside zone carry (%s, gap %d)" % [s, r.run_type, r.run_gap])
		_ok(r.rushers == 4 and r.blitzers == 0 and r.droppers == 7, "seed %d: Cover 3 rushes its front four (%d, %d, %d)" % [s, r.rushers, r.blitzers, r.droppers])
		_ok(r.box >= 6 and r.box <= 7, "seed %d: the box holds the front and the linebackers behind it, and nobody deep (%d)" % [s, r.box])
		_ok(r.missed >= 0 and r.missed <= 11 and not r.pressure and r.throw_t < 0.0 and not r.sacked, "seed %d: no pass rush is written down for a run" % s)
		if r.how == "tackle":
			tackles += 1
			_ok(r.tackler in FC.DEF_ROLES, "seed %d: the tackler is named (%s)" % [s, r.tackler])
			_ok(r.tackler_pos in ["DL", "LB", "CB", "S"] and r.tackler_pos == PlayResult.group_of(g.def_by_role[r.tackler].home_role), "seed %d: with his position (%s)" % [s, r.tackler_pos])
			_ok(not (r.tackler_blocked and r.tackler_unblocked), "seed %d: he was not both blocked and never blocked" % s)
			_ok(is_finite(r.contact_depth) and r.contact_depth > -12.0 and r.contact_depth < 80.0, "seed %d: a tackle is never made without contact, and it is somewhere on the field (%.1f, gain %.1f)" % [s, r.contact_depth, r.gain])
			_near(r.yards_after_contact, r.gain - r.contact_depth, "seed %d: yards after contact", 0.001)
		else:
			_ok(r.tackler == "" and r.tackler_pos == "", "seed %d: nobody is given a tackle that was not made" % s)
		g.queue_free()
	_ok(tackles >= 5, "most of those runs ended in a tackle (%d of 8)" % tackles)

	# Passes: the rush, the throw and the pressure.
	var thrown := 0
	for s in 8:
		var blitz := s % 2 == 1
		var g := _snap_played(1300 + s, "Curl Flat", DefensePlaybook.man_blitz() if blitz else DefensePlaybook.cover_3())
		var r := g.last_result
		_ok(r.rushers == (6 if blitz else 4) and r.blitzers == (2 if blitz else 0) and r.rushers + r.droppers == 11, "seed %d: the rushers are counted (%d, %d)" % [s, r.rushers, r.blitzers])
		_ok(r.box >= r.rushers and r.box <= 9, "seed %d: and they are all in the box (%d)" % [s, r.box])
		_ok(r.def_formation == ("4-3 Pressure" if blitz else "4-3 Base") and r.run_type in ["", "scramble"] and r.run_gap == 0, "seed %d: a pass has no run written down" % s)
		_ok(r.is_dropback() and not r.is_carry(), "seed %d: it is a dropback" % s)
		_ok(r.sacked == (r.type == "sack") and r.pressure == (r.pressure_t >= 0.0), "seed %d: sack and pressure agree with themselves" % s)
		if r.type in ["complete", "incomplete", "interception"]:
			thrown += 1
			_ok(r.throw_t > 0.3 and r.throw_t < 12.0, "seed %d: the throw is timed (%.2f)" % [s, r.throw_t])
			_ok(not r.pressure or r.pressure_t <= r.throw_t, "seed %d: pressure comes before the throw" % s)
		else:
			_ok(r.throw_t < 0.0, "seed %d: no throw is timed when there was none" % s)
		if r.type == "complete" and r.how == "tackle":
			_ok(is_finite(r.contact_depth) and r.tackler in FC.DEF_ROLES, "seed %d: the catch is tackled by somebody, somewhere" % s)
		if r.type == "incomplete":
			_ok(r.tackler == "" and is_nan(r.contact_depth) and r.yards_after_contact == 0.0, "seed %d: an incompletion has no tackle" % s)
		g.queue_free()
	_ok(thrown >= 5, "most of those passes were thrown (%d of 8)" % thrown)

	# An RPO that is handed off is a carry, not a scramble.
	var give := _scripted(1400, "RPO Slant")
	_run(give, 12.0, func() -> bool: return give.state == FootballMatch.State.POST_PLAY)
	var gr := give.last_result
	_ok(gr.play_kind == "rpo" and gr.type == "run" and gr.run_type == "rpo_give" and gr.is_carry() and not gr.is_dropback(), "an RPO handed off is a carry (%s, %s)" % [gr.type, gr.run_type])
	give.queue_free()
	var scramble := _scripted(1401, "Slants")
	_freeze_defense(scramble)
	_run(scramble, 3.0, func() -> bool: return scramble.phase == FootballMatch.Phase.QB)
	(scramble.input as Scripted).mv = Vector2(0.6, 1.0)
	(scramble.input as Scripted).sprint = true
	_run(scramble, 4.0, func() -> bool: return scramble.phase == FootballMatch.Phase.CARRIER)
	(scramble.input as Scripted).move = Player.Move.DIVE
	_run(scramble, 3.0, func() -> bool: return scramble.state == FootballMatch.State.POST_PLAY)
	var sr := scramble.last_result
	_ok(sr.type == "run" and sr.run_type == "scramble" and sr.is_dropback() and not sr.is_carry(), "a quarterback running out of a pass is a scramble (%s, %s)" % [sr.type, sr.run_type])
	_ok(sr.tackler == "" and is_nan(sr.contact_depth) and sr.missed == 0, "and going down by himself is nobody's tackle")
	scramble.queue_free()

	# Writing it down rolls nothing and changes nothing: the same seed played
	# with nothing written down ends the same way, with the dice where they were.
	for pair: Array in [["Inside Zone", DefensePlaybook.cover_3(), 1200], ["Curl Flat", DefensePlaybook.man_blitz(), 1301], ["RPO Slant", DefensePlaybook.cover_1(), 1500], ["Speed Option", DefensePlaybook.cover_2(), 1501]]:
		var a := _snap_played(pair[2], pair[0], pair[1])
		var b := _snap_played(pair[2], pair[0], pair[1], false)
		_ok(a.rng.state == b.rng.state and (a.input as BotInput).rng.state == (b.input as BotInput).rng.state, "%s: writing the play down draws nothing" % pair[0])
		_ok(a.last_result.type == b.last_result.type and a.last_result.end_yards == b.last_result.end_yards and a.time == b.time, "%s: and changes nothing" % pair[0])
		_ok(b.last_result.rushers == 0 and b.last_result.def_name == "" and is_nan(b.last_result.contact_depth), "%s: (the second time nothing was written down)" % pair[0])
		a.queue_free()
		b.queue_free()
	# Nor does the note made as the ball is snapped, which both of those had.
	var lined := _match(1502)
	_call(lined, _play_named(lined, "PA Boot"), DefensePlaybook.man_blitz())
	var dice := lined.rng.state
	lined._start_tally()
	lined._watch_rush()
	_ok(lined.rng.state == dice and lined._tally.rushers == 6, "counting the defense at the snap draws nothing")
	lined.queue_free()


## An inside zone run stopped as the back takes the ball, with every defender
## cleared away but the free safety, who is put `far` yards in front of him
## and goes for him there and then: on his feet from within reach, leaving
## them from further off. Returns the game with that one try made.
func _one_try(seed_value: int, far: float, on_a_try: bool = false) -> FootballMatch:
	var g := _scripted(seed_value, "Inside Zone")
	_run(g, 6.0, func() -> bool: return g.phase == FootballMatch.Phase.CARRIER)
	if on_a_try:
		g.drive.is_try = true
		g.drive.line_to_gain = 100.0
	var rb := g.carrier
	for x: Player in g.defense:
		x.release_block()
		x.brain = Brain.new()
		x.position = Vector3(x.position.x, 0, -45.0)
	var fs: Player = g.def_by_role["FS"]
	rb.vel = Vector3(0, 0, -7.0)
	fs.position = rb.position + Vector3(0, 0, -far)
	fs.vel = Vector3.ZERO
	fs.act = Player.Act.FREE
	fs.tackle_cd = 0.0
	if far > 1.05:
		fs.start_lunge(Vector3(0, 0, 1))
	g._check_tackles()
	return g


func test_contact_and_the_box() -> void:
	# A dive from out of reach that brings him down is where he was met; one
	# that comes up empty is a miss and no contact.
	var dives := {"made": 0, "missed": 0}
	for s in 24:
		var g := _one_try(1600 + s, 1.8)
		var rb := g.carrier
		_ok(rb != null and rb == g.ball.holder, "seed %d: the back has the ball when the safety dives" % s)
		if g.state == FootballMatch.State.LIVE:
			dives["missed"] += 1
			_ok(is_nan(g._tally.contact_depth) and g._tally.missed == 1 and g._tally.tackler == "", "seed %d: a dive that misses is a miss, and no contact" % s)
		else:
			dives["made"] += 1
			var r := g.last_result
			_ok(r.how == "tackle" and r.tackler == "FS" and r.tackler_pos == "S" and r.missed == 0, "seed %d: the diving safety made the tackle" % s)
			_ok(is_finite(r.contact_depth), "seed %d: and that is contact, though he was never within arm's reach" % s)
			_near(r.contact_depth, FieldGeo.yards_from_z(rb.position.z) - r.start_yards, "seed %d: made where the back was" % s, 0.001)
			_near(r.yards_after_contact, r.gain - r.contact_depth, "seed %d: with the yards after it counted from there" % s, 0.001)
		g.queue_free()
	_ok(dives["made"] >= 3 and dives["missed"] >= 3, "some of those dives got him and some did not %s" % dives)

	# On a try the play counts for no yards, but the yards after contact are
	# still the ground he covered after it.
	var tries := 0
	for s in 12:
		var g := _one_try(1700 + s, 0.9, true)
		if g.state != FootballMatch.State.LIVE:
			tries += 1
			var r := g.last_result
			_ok(r.outcome == "try_failed" and r.gain == 0.0 and r.contact_depth < -1.0, "seed %d: he is stopped well short on the try, for no yards in the book (%.1f)" % [s, r.contact_depth])
			_near(r.yards_after_contact, (r.end_yards - r.start_yards) - r.contact_depth, "seed %d: yards after contact are what he really ran" % s, 0.001)
			_ok(absf(r.yards_after_contact) < 1.0, "seed %d: which is next to nothing for a man tackled where he was met (%.2f)" % [s, r.yards_after_contact])
		g.queue_free()
	_ok(tries >= 3, "the try was stopped by that tackle often enough to tell (%d of 12)" % tries)

	# The box: the men within six yards of the line and seven of the ball.
	var boxes := {}
	for d: DefPlayData in DefensePlaybook.for_people():
		for name: String in ["Inside Zone", "Slants"]:
			var g := _match(1800)
			_call(g, _play_named(g, name), d)
			g._start_tally()
			var inside: Array[String] = []
			for x: Player in g.defense:
				if g.los_z - x.position.z <= 6.0 and absf(x.position.x - g.ball_x) <= 7.0:
					inside.append(x.role)
			_ok(g._tally.box == inside.size(), "%s against %s: the box is counted (%d, %s)" % [d.name, name, g._tally.box, inside])
			var front := 0
			for role: String in FC.DL_ROLES:
				front += int(role in inside)
			_ok(front == 4 and not "CB1" in inside and not "CB2" in inside, "%s against %s: the linemen are in it and the corners are not %s" % [d.name, name, inside])
			boxes["%s|%s" % [d.name, name]] = inside
			g.queue_free()
	var seven: Array = boxes.get("Cover 3|Inside Zone", [])
	_ok(_same_set(seven, ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]), "a 4-3 with its linebackers at home has seven in the box %s" % [seven])
	var light: Array = boxes.get("Cover 2 Man|Slants", [])
	_ok(light.size() < 7 and light.size() >= 4, "a linebacker who walks out over a slot receiver is out of it %s" % [light])
	var sizes := {}
	for key: String in boxes:
		sizes[boxes[key].size()] = true
	_ok(sizes.size() >= 3, "so the count tells one look from another %s" % [sizes.keys()])


## A play as a simulation logs it.
func _logged(type: String, run_type: String, gain: float, more: Dictionary = {}) -> PlayResult:
	var r := PlayResult.new()
	r.type = type
	r.run_type = run_type
	r.gain = gain
	r.def_name = "Cover 3"
	r.def_formation = "4-3 Base"
	for key: String in more:
		r.set(key, more[key])
	return r


func test_sim_report() -> void:
	var carry := _logged("run", "inside_zone", 4.0, {"box": 7, "tackler": "MLB", "tackler_pos": "LB", "contact_depth": 1.0, "yards_after_contact": 3.0, "missed": 1})
	var keeper := _logged("run", "rpo_give", 12.0, {"box": 6, "play_kind": "rpo"})
	var thrown := _logged("complete", "", 8.0, {"play_kind": "pass", "rushers": 4, "throw_t": 1.5})
	var rpo_thrown := _logged("incomplete", "rpo", 0.0, {"play_kind": "rpo", "rushers": 6, "throw_t": 1.0})
	var log: Array[PlayResult] = [
		carry, keeper, thrown, rpo_thrown,
		_logged("run", "toss", -2.0, {"box": 7, "tackler": "DE1", "tackler_pos": "DL", "contact_depth": -2.5, "yards_after_contact": 0.5}),
		_logged("sack", "", -6.0, {"play_kind": "pass", "rushers": 6, "pressure": true, "free_rusher": "SS", "sacked": true}),
		_logged("run", "scramble", 3.0, {"play_kind": "rpo", "rushers": 4}),
		_logged("run", "inside_zone", 0.0, {"box": 8, "outcome": "try_good", "contact_depth": 1.0}),
	]
	_ok(carry.is_carry() and not carry.is_protected() and keeper.is_carry(), "a carry is not a dropback of any kind")
	_ok(thrown.is_dropback() and thrown.is_protected(), "a pass is a dropback the line protected")
	_ok(rpo_thrown.is_dropback() and not rpo_thrown.is_protected(), "an RPO thrown is a dropback the line run-blocked for")

	var report: Dictionary = SimReport.build(log)
	_ok(report["plays"] == 8 and report["tries_left_out"] == 1, "a try is left out of the tables")
	var runs: Dictionary = report["runs"]
	var all: Dictionary = runs["overall"]
	_ok(all["carries"] == 3 and all["contacted"] == 2, "three carries, two of them met by a tackler")
	_near(all["mean"], 14.0 / 3.0, "yards a carry")
	_near(all["median"], 4.0, "the middle carry")
	_near(all["contact_depth"], -0.75, "contact depth is averaged over the carries that had contact")
	_near(all["yards_after_contact"], 1.75, "as are the yards after it")
	_near(all["pct_zero_or_less"], 100.0 / 3.0, "one carry in three went nowhere")
	_near(all["missed_per_carry"], 1.0 / 3.0, "missed tackles a carry")
	_ok(_same_set(runs["by_type"].keys(), ["inside_zone", "rpo_give", "toss"]), "runs are split by the kind of run %s" % [runs["by_type"].keys()])
	_ok(runs["by_call"].keys() == ["Cover 3 [4-3 Base]"], "and by the call they were run against")
	_ok(_same_set(runs["by_box"].keys(), ["6", "7"]), "and by the men in the box %s" % [runs["by_box"].keys()])
	_ok(runs["by_box"]["7"]["carries"] == 2 and runs["by_box"]["6"]["carries"] == 1, "two against seven, one against six")
	_near(runs["by_box"]["7"]["mean"], 1.0, "yards a carry against seven")
	_ok(runs["tackles"]["made"] == 2 and runs["tackles"]["no_tackler"] == 1, "two tackles and a run nobody stopped")
	_near(runs["tackles"]["by_group"]["LB"]["share"], 50.0, "half the tackles were a linebacker's")

	var passes: Dictionary = report["passes"]
	var every: Dictionary = passes["overall"]
	_ok(every["dropbacks"] == 4 and every["sacks"] == 1 and every["scrambles"] == 1 and every["attempts"] == 2, "four dropbacks: two thrown, a sack and a scramble")
	_near(every["sack_pct"], 25.0, "one dropback in four was a sack")
	_near(every["pressure_pct"], 25.0, "and one was pressured")
	_near(every["time_to_throw"], 1.25, "time to throw is averaged over the two that were thrown")
	# The two RPO dropbacks had no protection to leave anybody free, so the
	# free rusher is one in two and not one in four.
	_ok(every["protected"] == 2 and every["free_rushers"] == 1, "two of them had a protection, and one of those left a man free")
	_near(every["free_rusher_pct"], 50.0, "the free-rusher rate is counted over those two")
	var six: Dictionary = passes["by_rushers"]["6+"]
	_ok(six["dropbacks"] == 2 and six["protected"] == 1, "against six rushers: a pass and an RPO")
	_near(six["free_rusher_pct"], 100.0, "and the one protection there was left a man free")
	var five: Dictionary = passes["by_rushers"]["5"]
	_ok(five["dropbacks"] == 0 and five["free_rusher_pct"] == null and five["time_to_throw"] == null, "a group with nothing in it has no rates to show")
