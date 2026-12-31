extends SceneTree
## Unit tests for the rules and maths. No window needed.
##
##   godot --headless -s tests/run_tests.gd
##   godot --headless -s tests/run_tests.gd -- --only=test_tackle_odds,test_try
##
## Exits non-zero if anything fails. `--only` runs just the named tests, which
## is quicker while working on one thing; a name that is not in the list fails.
## `--times` prints how many seconds each took.

var _checks := 0
var _failures: Array[String] = []
var _current := ""


func _initialize() -> void:
	var only: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			for n: String in arg.trim_prefix("--only=").split(",", false):
				only.append(n.strip_edges())
	var picking := not only.is_empty()
	var times := OS.get_cmdline_user_args().has("--times")
	var ran := 0
	for t: String in [
		"test_drills_are_won_and_lost", "test_drill_levels_matter", "test_drill_sets", "test_drill_leaves_ratings_alone",
		"test_break_drill_looks", "test_break_drill_going_early", "test_drill_pass_choice", "test_drill_controls_have_names", "test_drill_routes_before_the_snap", "test_defender_timing", "test_drill_after_the_catch", "test_drill_dummy_tackles", "test_drill_break_no_catch", "test_oklahoma_sizes", "test_pocket_holds_the_ball", "test_drill_catches_are_automatic",
		"test_drill_momentum", "test_seams_drill", "test_seams_shows_the_quarterback", "test_pursuit_drill", "test_pursuit_gives_nothing_away", "test_high_and_low_passes", "test_high_and_low_buttons", "test_passes_are_put_where_he_says", "test_jump_ball_drill", "test_pocket_has_no_scramble", "test_sidestep_works", "test_one_man_comes_open", "test_trainer_records",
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
		"test_field_goals_and_extra_point", "test_interception_return", "test_personnel", "test_defense_calls_second", "test_no_return_on_a_try",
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
		"test_uniform_pattern", "test_overtime_options", "test_schedules", "test_large_leagues", "test_schedule_edits",
		"test_standings_and_tiebreakers", "test_seeding_rules", "test_brackets", "test_conference_playoffs",
		"test_snake_draft", "test_depth_chart", "test_quick_sim", "test_aging", "test_alignment_edits", "test_single_conference",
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
		"test_copy_carries_every_field", "test_def_double_mirror", "test_place_and_rebox",
		"test_stunt_package_rules", "test_overlay_seam", "test_play_groups",
		"test_signature_sees_formation", "test_call_screen_levels",
		"test_weights_sum_to_one", "test_new_ratings_follow_the_old", "test_seeded_teams_unchanged",
		"test_shift_response_held", "test_newer_save_is_not_opened", "test_v3_franchise_overalls",
		"test_home_and_away_are_even", "test_deleting_a_league_takes_its_copies",
		"test_clash_keeps_mine", "test_same_name_two_formations", "test_rename_cascades_and_orphans",
		"test_resave_is_a_no_op", "test_unknown_values_survive", "test_every_spec_example_round_trips",
		"test_stunt_round_trip", "test_ids_are_frozen", "test_set_aside_keeps_the_rest",
		"test_a_v4_file_is_refused_by_nothing",
		"test_a_part_chosen_again_is_theirs", "test_stunt_gaps_in_a_file", "test_designer_keeps_up_with_a_formation",
		"test_snap_draws_are_fixed", "test_block_shed_matters", "test_power_move_matters", "test_finesse_move_matters",
		"test_tackling_matters", "test_hit_power_matters", "test_pursuit_matters", "test_play_recognition_matters",
		"test_press_matters", "test_ball_skills_matter",
		"test_technique_moves_the_man", "test_every_new_preset_has_technique_and_gap", "test_front_sets_to_strength",
		"test_new_fronts_define_their_box", "test_new_calls_are_not_cpu_calls_yet",
		"test_blocks_find_a_man_against_the_new_fronts",
		"test_reseated_presets_stay_close", "test_every_preset_has_technique_and_gap",
		"test_strength_at_the_line",
		"test_keys_are_observable", "test_hats", "test_pull_and_flow", "test_block_on", "test_keys_remember",
		"test_fit_tables", "test_fits_cover_every_gap", "test_fit_override_warns", "test_blitz_fits",
		"test_fits_follow_motion", "test_fits_are_pure",
		"test_recognition", "test_play_action_fools_hat_readers", "test_fits_do_not_know_the_play",
		"test_force_turns_it_back", "test_cutback_player", "test_bcr_holds_boot", "test_alley_fill",
		"test_gap_men_hold_their_gaps", "test_scrape_and_fill", "test_pullers_are_met", "test_pursuit_angle",
		"test_option_still_works", "test_fits_survive_flip_and_motion", "test_fit_telemetry",
		"test_a_person_plays_his_own_fit",
		"test_shed_side", "test_anchor", "test_unguided_runs_block_by_rule", "test_corner_can_tackle_on_the_edge",
		"test_lane_choice_reads_the_defense", "test_spill_and_box", "test_run_bands_hold",
	]:
		if picking and t not in only:
			continue
		only.erase(t)
		ran += 1
		_current = t
		var began := Time.get_ticks_msec()
		call(t)
		if times:
			print("TIME %s %.2f" % [t, (Time.get_ticks_msec() - began) / 1000.0])
	for missing: String in only:
		_failures.append("%s: no test of that name is in the list" % missing)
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


## The play a person may call that `n` means: its name, or "Formation/Name"
## where more than one formation has a play of that name.
func _play_named(g: FootballMatch, n: String) -> PlayData:
	return _picked(g.plays, n)


## The one play in `list` that `n` means (see PlayPick). A name that could be
## any of several plays, or none, is a failure: a test must never quietly run
## against a different play from the one it was written for.
func _picked(list: Array, n: String) -> Variant:
	var got: Dictionary = PlayPick.pick(list, n)
	if got["play"] == null:
		_ok(false, got["why"])
	return got["play"]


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


## The plays and calls the computer picks from, by id and in order. A play's
## id is never changed and never used again for another play: a saved game or
## a tendency table that names one must always mean the same play.
const CPU_PLAY_IDS := [
	"singleback.inside_zone", "singleback.outside_toss", "shotgun.slants", "singleback.curl_flat",
	"shotgun.four_verticals", "singleback.pa_post",
	"shotgun.shallow_cross", "shotgun.drive", "shotgun.post_wheel", "shotgun.strum", "shotgun.texas",
	"shotgun.smash", "shotgun.spot", "shotgun.y_cross", "shotgun.ohio",
	"shotgun.zone_read", "shotgun.power_read", "shotgun.speed_option", "shotgun.orbit_option",
	"shotgun.rpo_slant", "shotgun.rpo_bubble", "shotgun.rpo_flat_keeper", "shotgun.rpo_stick_keeper",
	"ace.duo", "ace.outside_zone", "ace.y_corner", "ace.pa_crossers",
	"i_form.iso", "i_form.power", "i_form.fullback_flat", "i_form.pa_seam",
	"spread.spread_zone", "spread.draw", "spread.slot_cross", "spread.levels",
]
## What a person is offered besides: the two bootlegs, and the kicks.
const PEOPLE_PLAY_IDS := ["singleback.pa_naked", "singleback.pa_boot"]
const KICK_IDS := ["special.punt", "special.field_goal", "special.extra_point"]
## The seven calls the computer has always had, and the calls from the fronts
## that line up by technique, which come after them.
const FIRST_CALL_IDS := [
	"4_3_base.cover_2", "4_3_base.tampa_2", "4_3_base.cover_3", "4_3_base.cover_1_man",
	"4_3_pressure.man_blitz", "4_3_base.cover_4", "4_3_base.cover_2_man",
]
const FRONT_CALL_IDS := [
	"4_3_over.cover_3", "4_3_over.cover_4", "4_3_over.cover_1_man", "4_3_over.sam_fire_zone",
	"under_front.cover_3", "under_front.tex_cover_1",
	"3_4_okie.cover_3", "3_4_okie.okie_fire_zone",
	"nickel_4_2_5.cover_3", "nickel_4_2_5.cover_2_man", "nickel_4_2_5.nickel_fire",
	"dime_4_1_6.cover_4", "dime_4_1_6.dime_sim",
	"bear_46.cover_1_man", "bear_46.bear_zero",
	"prevent.prevent_quarters",
]
const CPU_CALL_IDS := FIRST_CALL_IDS + FRONT_CALL_IDS
const PEOPLE_CALL_IDS := ["4_3_pressure.goal_line"]


func test_playbooks_are_legal() -> void:
	var off := OffensePlaybook.all()
	var off_ids: Array = off.map(func(p: PlayData) -> String: return p.id)
	_ok(off_ids == CPU_PLAY_IDS, "the computer's plays are the ones on the list, in order (%d of %d) %s" % [off.size(), CPU_PLAY_IDS.size(), off_ids])
	for p: PlayData in off:
		var errs := p.validate()
		_ok(errs.is_empty(), "%s is legal %s" % [p.name, errs])
	var def := DefensePlaybook.all()
	var def_ids: Array = def.map(func(d: DefPlayData) -> String: return d.id)
	_ok(def_ids.slice(0, 7) == CPU_CALL_IDS.slice(0, 7) and def[0].name == "Cover 2", "the first seven defensive calls for the computer are the seven there have always been, Cover 2 first %s" % [def_ids])
	_ok(def_ids == CPU_CALL_IDS, "and all of its calls are the ones on the list (%d of %d)" % [def.size(), CPU_CALL_IDS.size()])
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
	blocker.engaged_with = d
	# The blocker beside him, and the runner coming by on the open side.
	blocker.position = d.position + Vector3(0.9, 0, 0)
	var arm := TackleResolver.chance(c, d, false, false)
	_near(arm, base * lerpf(TackleResolver.ARM_WRONG, TackleResolver.ARM_RIGHT, 0.5), "a blocked defender only gets an arm on a runner who comes by on his side of the block")
	_near(TackleResolver.chance(c, d, false, false, FC.TACKLE_NONE, 1.0), base * TackleResolver.ARM_RIGHT, "more of one when he has won the side of the block his fit wanted")
	_near(TackleResolver.chance(c, d, false, false, FC.TACKLE_NONE, -1.0), base * TackleResolver.ARM_WRONG, "and less when he is on the side of it he did not want")
	_ok(TackleResolver.ARM_WRONG >= 0.2 - 0.001 and TackleResolver.ARM_RIGHT <= 0.45 + 0.001 and TackleResolver.ARM_WRONG < TackleResolver.ARM_RIGHT, "an arm tackle is worth between a fifth and under a half of a clean one")
	# The blocker between the two of them: hardly anything.
	blocker.position = d.position.lerp(c.position, 0.8)
	_near(TackleResolver.chance(c, d, false, false, FC.TACKLE_NONE, 1.0), base * TackleResolver.ARM_ACROSS, "and with the blocker between them he can hardly reach him, whatever side he has")
	_ok(TackleResolver.ARM_ACROSS <= 0.1 + 0.001, "which is a tenth at most")
	_near(TackleResolver.chance(c, d, true, false), 0.94 * TackleResolver.ARM_POCKET, "a blocked rusher reaching for a quarterback in the pocket is as he was")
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
	# The built-in match-ups must not have moved. A man with no technique
	# stands where he is drawn, or over his man. A man with one is in its
	# seat, which goes with the tight end: in the seven oldest calls that is
	# never much more than a yard along the line from where he is drawn, and
	# never nearer to or further from it. (Against two backs one behind the
	# other the linebackers make room for each other; that they do not
	# overlap is checked above.)
	for off: PlayData in OffensePlaybook.all().filter(func(p: PlayData) -> bool: return p.formation != "I-Form"):
		for def: DefPlayData in DefensePlaybook.all().slice(0, FIRST_CALL_IDS.size()):
			var pos := def.resolve(off)
			for role: String in def.positions:
				var want: Vector2 = def.positions[role]
				if def.align.has(role):
					var a: Dictionary = def.align[role]
					var op: Vector2 = off.positions[a["over"]]
					want = Vector2(op.x - signf(op.x) * float(a["shade"]), a["depth"])
				var at: Vector2 = pos[role]
				if def.tech.has(role):
					_ok(absf(at.x - want.x) <= RESEAT_MOST and is_equal_approx(at.y, want.y), "%s is in his technique near where he is drawn, %s vs %s %s" % [role, def.name, off.name, at])
				else:
					_ok(want.is_equal_approx(at), "%s stays put, %s vs %s" % [role, def.name, off.name])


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
	var g := _custom_match(43, p)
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
	_ok(book.save_play("Slants", "Shotgun", Formations.shotgun(), _routes()) != "", "a built-in play's name is refused in the formation that play is in")
	_ok(book.save_play("Slants", "Trips", _trips(), _routes()) == "" and book.plays.size() == 2, "and is free in any other")
	_ok(book.remove_play(book.plays, CustomPlaybook.key("own", "Trips", "Slants")) == "" and book.plays.size() == 1, "a play is taken out by its key")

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
	g.rules = _rules(300.0, 0)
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


## The rules without kickoffs to play: every drive starts at the 25. Kickoffs
## have tests of their own in special_tests.gd.
func _rules(quarter: float = 300.0, receiver: int = 0) -> GameState:
	var gs := GameState.new(quarter, receiver)
	gs.live_kickoffs = false
	return gs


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

	# Hit cleanly with the power it asks for, a place kick just clears the bar.
	for far: float in [25.0, 40.0, 52.0]:
		var from := Vector3(3.0, 0.13, KickPlay.POSTS_Z + far)
		var yaw := atan2(-from.x, far)
		var need := KickResolver.power_for(k, Vector2(from.x, far).length())
		_ok(need < 1.0 and _at_posts(KickResolver.place_kick(k, from, yaw, minf(need + 0.03, 1.0), 0.0), from) == "good", "%d yards is good with enough behind it (%.2f)" % [int(far), need])
		_ok(_at_posts(KickResolver.place_kick(k, from, yaw, need - 0.15, 0.0), from) == "short", "and short with too little")
		_ok(_at_posts(KickResolver.place_kick(k, from, yaw, minf(need + 0.03, 1.0), 0.9), from) in ["wide", "short"], "and no good hit badly")
	_ok(KickResolver.power_for(k, KickResolver.max_range(k) + 2.0) > 1.0, "past his range no power is enough")
	_ok(KickResolver.power_for(k, 45.0, true) > KickResolver.power_for(k, 45.0), "a drop kick needs more")

	for how: String in KickResolver.PUNTS:
		var from := Vector3(0, 0.6, 0)
		var full := KickResolver.long_kick(k, how, from, 0.0, 1.0, 0.0)
		var soft := KickResolver.long_kick(k, how, from, 0.0, 0.3, 0.0)
		var shank := KickResolver.long_kick(k, how, from, 0.0, 1.0, 1.0)
		_ok(full["land"].z < soft["land"].z and full["time"] > soft["time"], "%s: more power is further and higher" % how)
		_ok(shank["land"].z > full["land"].z + 5.0 and shank["land"].x > 5.0, "%s: a late shank is short and to the right" % how)
		_ok(absf(KickResolver.long_kick(k, how, from, 0.3, 1.0, 0.0)["land"].x) > 8.0, "%s: and it goes where it is aimed" % how)


## Where a kick crosses the line of the posts.
func _at_posts(v: Vector3, from: Vector3) -> String:
	var t := (KickPlay.POSTS_Z - from.z) / v.z
	return KickResolver.at_the_posts(from.x + v.x * t, from.y + v.y * t - 0.5 * FC.GRAVITY * t * t)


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
	var gs := _rules(300.0, 0)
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

	gs = _rules(300.0, 0)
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
	var gs := _rules(300.0, 1)
	gs.start()
	_ok(gs.poss == 1 and gs.clock_text() == "5:00" and gs.quarter_text() == "1st", "starts at 5:00 of the 1st with the receiver on offense")
	var dr := Drive.new(25.0)
	var step := _play_out(gs, dr, _result("run", 29.0), 5.0)
	_ok(step["kind"] == "down", "an ordinary play leads to the next down")
	gs.break_huddle()
	_near(gs.clock, 300.0 - 5.0 - GameState.HUDDLE, "the clock runs during the play and on to the next snap")
	var was := gs.clock
	_play_out(gs, dr, _result("incomplete", 29.0), 4.0)
	_near(gs.clock, was - 4.0, "an incompletion stops it")
	was = gs.clock
	var out := _result("run", 33.0)
	out.how = "oob"
	_play_out(gs, dr, out, 6.0)
	gs.break_huddle()
	_near(gs.clock, was - 6.0 - GameState.HUDDLE, "going out of bounds does not, this early")
	_ok(gs.clock_text() == "4:15", "shown as minutes and seconds (%s)" % gs.clock_text())

	gs.quarter = 2
	gs.warned = true
	gs.clock = 60.0
	out = _result("run", 45.0)
	out.how = "oob"
	_play_out(gs, dr, out)
	gs.break_huddle()
	_near(gs.clock, 60.0, "after the two-minute warning of the half it does")
	gs.quarter = 3
	gs.clock = 60.0
	_play_out(gs, dr, _result("run", 47.0))
	gs.break_huddle()
	_near(gs.clock, 60.0 - GameState.HUDDLE, "in the third quarter a huddle costs what it always does")

	# A change of possession stops the clock.
	gs.clock = 200.0
	var pick := _result("interception", 47.0)
	pick.return_end = 60.0
	_play_out(gs, dr, pick)
	_near(gs.clock, 200.0, "a turnover stops it")


func test_periods_and_overtime() -> void:
	var gs := _rules(120.0, 0)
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
	_play_out(gs, dr, _result("run", 33.0), 2.0)
	_ok(gs.break_huddle() == "period", "the clock runs out in the huddle")
	step = gs.next_step()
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
	gs = _rules(120.0, 1)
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

	gs = _rules(120.0, 0)
	gs.quarter = GameState.OVERTIME
	gs.clock = 1.0
	step = _play_out(gs, Drive.new(40.0), _result("run", 44.0), 3.0)
	_ok(step["kind"] == "over" and gs.winner() == -1, "nobody scoring in overtime is a tie")

	# A touchdown in overtime ends it without a try.
	gs = _rules(120.0, 0)
	gs.quarter = GameState.OVERTIME
	step = _play_out(gs, Drive.new(80.0), _result("run", 100.0), 3.0)
	_ok(step["kind"] == "over" and gs.score == [6, 0], "an overtime touchdown ends the game there")


func test_scores_and_takeovers() -> void:
	var gs := _rules(300.0, 0)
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
	var gs := _rules(300.0, 0)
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
	gs = _rules(300.0, 0)
	_ok(PlayCaller.pick_offense(plays, specials, Drive.new_try(), gs, rng).kind == "pat", "normally it kicks the extra point")
	gs.quarter = 4
	gs.clock = 60.0
	gs.score = [12, 14]
	_ok(PlayCaller.pick_offense(plays, specials, Drive.new_try(), gs, rng).kind != "pat", "two down late it goes for two")
	d = Drive.new(20.0)
	d.down = 4
	gs = _rules(300.0, 0)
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
	_ok(not g.flipped() and not g.only_kicks(), "and with any play to call")
	var home := g.teams[0]
	var away := g.teams[1]
	_spot(g, 30.0, 4)
	var offered := g.offered_specials()
	_ok(g.specials["punt"] in offered and offered.all(func(p: PlayData) -> bool: return p.unit in ["punt", "fg", "drop"]), "the kicks are offered on fourth down")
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
	_ok(g.drive.is_try and g.specials["pat"] in g.offered_specials() and not g.specials["punt"] in g.offered_specials(), "on a try the extra point is offered")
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


func test_personnel() -> void:
	# Each grouping puts its own men on, for that play only.
	var g := _game(21, Scripted.new(), Scripted.new())
	var home := {}
	for role: String in Formations.ELIGIBLE:
		home[role] = (g.off_by_role[role] as Player).data
	for c: Array in [["shotgun.slants", {}, "11 PERSONNEL:  1 RB, 1 TE, 3 WR"], ["ace.duo", {"H": "TE2"}, "12 PERSONNEL:  1 RB, 2 TE, 2 WR"],
			["i_form.iso", {"H": "RB2"}, "21 PERSONNEL:  2 RB, 1 TE, 2 WR"], ["spread.levels", {"Y": "WR4"}, "10 PERSONNEL:  1 RB, 4 WR"]]:
		var p: PlayData = g.plays.filter(func(x: PlayData) -> bool: return x.id == c[0])[0]
		for way: PlayData in [p, p.mirrored()]:
			g._huddle()
			g._set_state(FootballMatch.State.PLAY_CALL)
			g.call_play(way)
			_ok(g.offense_seen() == c[2], "%s is seen as %s" % [c[0], g.offense_seen()])
			g.call_defense(g.user_def_plays[0])
			var right := g.state == FootballMatch.State.PRE_SNAP
			for role: String in Formations.ELIGIBLE:
				var want: PlayerData = g.off_team.bench[c[1][role]] if (c[1] as Dictionary).has(role) else home[role]
				right = right and (g.off_by_role[role] as Player).data == want
			_ok(right, "and has the right men on for it")
		g._huddle()
		_ok(Formations.ELIGIBLE.all(func(role: String) -> bool: return (g.off_by_role[role] as Player).data == home[role]), "who go off again")

	# The bench is nobody's place on the roster, and does not change who is on it.
	_ok(g.off_team.roster.size() == 23 and g.off_team.bench.size() == Personnel.BENCH.size(), "three men on the bench besides the 23")
	for place: String in Personnel.BENCH:
		_ok(SpecialTeams.place_of(g.off_team, g.off_team.bench[place]) == place, "%s is known for who he is" % place)
	g.off_team.bench.erase("TE2")
	var duo: PlayData = g.plays.filter(func(x: PlayData) -> bool: return x.id == "ace.duo")[0]
	_ok(Personnel.seen(g.off_team, duo).begins_with("11 PERSONNEL"), "with nobody to send on it is the usual men, and that is what is seen")

	# Kicks: the team that comes on, and never that it is a fake.
	for c: Array in [["punt", "fake_punt_run"], ["punt", "fake_punt_pass"], ["punt", "pooch"], ["field_goal", "fake_fg_run"], ["field_goal", "fake_fg_pass"], ["kick_deep", "onside"]]:
		var a := Personnel.seen(g.off_team, g.specials[c[0]])
		var b := Personnel.seen(g.off_team, g.specials[c[1]])
		_ok(a == b and a.ends_with("TEAM"), "a %s and a %s look the same: %s" % [c[0], c[1], a])
	# A play of the person's own.
	var mine := PlayData.new()
	mine.src = "own"
	mine.formation = "Ace"
	_ok(Personnel.of(mine) == Personnel.USUAL, "a formation of their own has the usual men, whatever it is called")
	mine.src = "built"
	_ok(Personnel.of(mine) == "12", "and a play of their own in a built-in one has that formation's")
	g.queue_free()


func test_defense_calls_second() -> void:
	# The computer has called before a person on defense can look.
	var me := Scripted.new()
	me.manual = true
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.rng.seed = 5
	g.rules = GameState.new(300.0, 0)
	g.rules.live_kickoffs = false
	var bot := BotInput.new()
	bot.think = 1.6
	g.controllers[0] = bot
	g.controllers[1] = me
	root.add_child(g)
	g.setup()
	g.step(1.0 / 60.0)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_play != null and g.offense_seen().contains("PERSONNEL"), "the computer calls at once (%s)" % g.offense_seen())

	# Late in the play clock the defense still has time to answer, and nobody is flagged.
	g.rules.running = true
	g.rules.play_clock = 3.0
	_run(g, FootballMatch.DEFENSE_LEAST - 0.5)
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_def == null and g.rules.play_clock >= FootballMatch.DEFENSE_HOLD - 0.1, "the play clock waits for the defense")
	_run(g, 1.0)
	_ok(g.state == FootballMatch.State.PRE_SNAP and g.def_play != null, "which has a call made for it in the end")
	g.queue_free()

	# With a bot on both sides it still takes its time.
	var other := BotInput.new()
	other.think = 1.6
	var show := _game(6, other, null)
	show.step(1.0 / 60.0)
	_ok(show.pending_play == null, "with nobody waiting it thinks first")
	show.queue_free()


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
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.pending_def == null and g.offense_seen() == "", "the defense cannot call first")
	g.call_play(g.plays[0])
	_ok(g.state == FootballMatch.State.PLAY_CALL and g.offense_seen().begins_with("11 PERSONNEL"), "once the offense has, it can see who came on (%s)" % g.offense_seen())
	g.call_defense(g.user_def_plays[2])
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
	_ok(book.save_def_play("Cover 3", "4-3 Base", DefFormations.base(), _jobs()) != "", "a built-in call's name is refused in the formation that call is in")
	_ok(book.save_def_play("Cover 3", "Big Nickel", mine, _jobs()) == "" and book.def_plays.size() == 2, "and is free in any other")
	_ok(book.save_def_play("cover 3", "Big Nickel", mine, _jobs()) != "" and book.def_plays.size() == 2, "but not twice in one formation")
	_ok(book.remove_play(book.def_plays, CustomPlaybook.key("own", "Big Nickel", "Cover 3")) == "" and book.def_plays.size() == 1, "a call is taken out by its key")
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
	_ok(again.remove(again.def_plays, "Robber 2") != "" and again.def_plays.size() == 1, "a play cannot be deleted by its name alone: two formations may each have one")
	_ok(again.remove_play(again.def_plays, CustomPlaybook.key("lost", "Big Nickel", "Robber 2")) == "" and again.def_play_data().is_empty(), "and a play can be deleted")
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
	var known := {}
	for c: DefPlayData in calls:
		known[c.id] = true
		_ok(c.assign.size() == 11 and DefFormations.validate(c.positions).is_empty(), "%s is a full, legal defense" % c.name)
	_ok(known.size() == calls.size() and not known.has(""), "with no two known by the same id %s" % [known.keys()])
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
		if c.id in ["4_3_base.cover_2", "4_3_base.cover_3", "4_3_base.cover_1_man", "4_3_pressure.man_blitz"]:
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
	_ok(qb.vel.length() < qb.top_speed() * 0.65, "at less than a run (%.1f of %.1f)" % [qb.vel.length(), qb.top_speed()])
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
	_ok(_sigma(g) > walked_sigma * 1.1, "a throw from pocket steps is truer than one on the run (%.2f vs %.2f)" % [walked_sigma, _sigma(g)])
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
	var call: DefPlayData = _picked(g.def_plays, call_name)
	if call != null:
		g.def_play = call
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
		# A man the test puts somewhere stands there, not in a technique.
		p.positions[role] = spots[role]
		p.tech.erase(role)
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
	# The calls from the fronts that line up by technique are set to the
	# offense's strong side, so they are looked at again as they really line
	# up, against every play both ways round. In those, the gap a rusher has
	# is the one the call gave him.
	var fronts := 0
	for def: DefPlayData in DefensePlaybook.for_people():
		if def.id not in FRONT_CALL_IDS:
			continue
		fronts += 1
		for drawn: PlayData in OffensePlaybook.for_people():
			for off: PlayData in [drawn, drawn.mirrored()]:
				var call := def.set_for(off)
				var front := RushFront.assign(call.resolve(off), call.assign, off.positions)
				var seen := {}
				for role: String in call.assign:
					_ok(front.has(role) == (call.assign[role]["type"] == "rush"), "%s: gaps are for rushers (%s)" % [def.id, role])
				for role: String in front:
					var gap: int = front[role]["gap"]
					var what := "%s vs %s%s" % [def.id, off.id, " flipped" if off.flipped else ""]
					_ok(gap != 0 and not seen.has(gap), "%s: %s has the %s to himself" % [what, role, RushFront.gap_name(gap)])
					seen[gap] = true
					# With no tight end on his side there is no D gap: the man
					# sent through it comes round the tackle, and the man sent
					# there goes inside him.
					var given := int(call.assign[role].get("gap", 0))
					var closed: bool = front[role].get("closed", false)
					var no_te := not RushFront.has_tight_end(signf(given), off.positions)
					var in_one := absi(given) >= RushFront.EDGE_GAP and gap == given - signi(given)
					_ok(not front[role]["auto"] and (gap == given if not closed else no_te and in_one), "%s: %s has the gap the call gave him, or the next one in where there is no tight end (%s)" % [what, role, RushFront.gap_name(gap)])
					_ok(no_te or not closed, "%s: %s keeps his gap on a side with a tight end" % [what, role])
	_ok(fronts == FRONT_CALL_IDS.size(), "every one of those calls was looked at (%d)" % fronts)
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
	var single := Formations.singleback()
	_ok(book.save_play("PA Boot", "Singleback", single, _routes()) != "", "a new play cannot take a built-in name in the formation that play is in")
	_ok(book.save_play("Mine", "Singleback", single, _routes()) == "", "any other name is fine")
	var text := FileAccess.get_file_as_string(path).replace("Mine", "PA Boot")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var again := CustomPlaybook.new(path)
	again.load_file()
	_ok(again.problems.is_empty() and again.plays.size() == 1, "one saved before that is still loaded %s" % [again.problems])
	var theirs := again.play_data()[0]
	_ok(theirs.name == "PA Boot" and theirs.shown == "PA Boot (yours)" and theirs.own, "under its own name, and shown as theirs")
	var offered := OffensePlaybook.with_saved(again.play_data()).filter(func(p: PlayData) -> bool: return p.name == "PA Boot")
	_ok(offered.size() == 1 and offered[0].own, "they are offered it once, their version")
	_ok(again.save_play("PA Boot", "Singleback", single, _routes({"X": "slant"}), "PA Boot") == "" and again.plays.size() == 1, "and it keeps the name when it is edited")
	_ok(again.save_play("PA Boot", "Shotgun", Formations.shotgun(), _routes()) == "" and again.plays.size() == 2, "the name is free in any other formation")
	_ok(OffensePlaybook.with_saved(again.play_data()).filter(func(p: PlayData) -> bool: return p.name == "PA Boot").size() == 2, "where it is another play, offered beside the first")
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
	var gs := _rules(120.0, 0)
	gs.overtime = false
	gs.start()
	gs.quarter = 4
	gs.clock = 1.0
	var step := _play_out(gs, Drive.new(40.0), _result("incomplete", 40.0), 2.0)
	_ok(step["kind"] == "over" and gs.over and gs.winner() == -1, "with overtime off a level game ends as a tie")

	# A playoff game goes to overtime even so, and keeps going.
	gs = _rules(120.0, 0)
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
	gs = _rules(120.0, 0)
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


## Leagues past 32 teams have made-up towns and a scheduler of their own.
func test_large_leagues() -> void:
	var f := Franchise.create("Large", 8, 6)
	for n: int in [33, 100, 333, 1000, 5000]:
		f.set_team_count(n)
		var size := mini(n, LeagueRules.MAX_TEAMS)
		_ok(f.teams.size() == size and f.rules.team_ids().size() == size, "%d asked for: %d teams (%d)" % [n, size, f.teams.size()])
		_ok(f.setup_problems().is_empty(), "%d teams: ready to play: %s" % [n, f.setup_problems().slice(0, 3)])
		var ids := {}
		var names := {}
		var abbrs := {}
		for t: FranchiseTeam in f.teams:
			ids[t.id] = true
			names[TeamNames.name_key(t.city, t.nickname)] = true
			abbrs[t.abbr] = true
		_ok(ids.size() == size and names.size() == size and abbrs.size() == size, "%d teams: no id, name or abbreviation is used twice (%d, %d, %d)" % [n, ids.size(), names.size(), abbrs.size()])
		_ok(f.team(f.teams[size - 1].id) == f.teams[size - 1], "%d teams: the last one can be looked up" % n)
		_ok(ScheduleMaker.problems(f.schedule).is_empty(), "%d teams: nobody plays twice in a week" % n)
		var per := ScheduleMaker.games_per_team(f.schedule)
		var short := 0
		var over := 0
		for id: int in f.team_ids():
			short += int(int(per.get(id, 0)) < f.rules.games)
			over += int(int(per.get(id, 0)) > f.rules.games)
		_ok(over == 0 and short == (size * f.rules.games) % 2, "%d teams: everybody plays %d games (%d short, %d over)" % [n, f.rules.games, short, over])
	# An alignment made by hand outlives a change in the number of teams.
	f.set_team_count(8)
	f.rules.add_conference()
	f.rules.conferences[2]["name"] = "Mine"
	f.rules.move_team(f.teams[0].id, 2, 0)
	f.set_team_count(40)
	_ok(f.rules.conferences.size() == 3 and f.rules.conferences[2]["name"] == "Mine" and f.rules.where(f.teams[0].id) == [2, 0], "conferences made by hand are kept")
	_ok(f.setup_problems().is_empty() and ScheduleMaker.problems(f.schedule).is_empty(), "with every new team placed: %s" % [f.setup_problems()])
	while f.rules.conferences.size() > 1:
		f.rules.remove_conference(1)
	while (f.rules.conferences[0]["divisions"] as Array).size() > 1:
		f.rules.remove_division(0, 1)
	f.set_team_count(400)
	_ok(f.setup_problems().is_empty() and f.rules.division_teams(f.teams[0].id).size() == 400 and ScheduleMaker.problems(f.schedule).is_empty(), "400 teams in a single division can be scheduled")
	f.rules.align(f.team_ids())
	f.set_team_count(1)
	_ok(f.teams.size() == LeagueRules.MIN_TEAMS and f.setup_problems().is_empty(), "and back down to the smallest league")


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


func test_single_conference() -> void:
	var rules := _league(32)
	var ids := rules.team_ids()
	var before := rules.conferences.duplicate(true)
	rules.set_split_games(true)
	rules.step_sched(0, "games", 1)
	var own: int = rules.sched(0)["games"]
	rules.merge_conferences()
	var divs: Array = rules.conferences[0]["divisions"]
	_ok(rules.single() and divs.size() == 8 and rules.team_ids() == ids, "merging keeps the divisions and their teams")
	_ok(divs[0]["name"] == "Eastern North" and divs[4]["name"] == "Western North" and divs[4]["teams"] == before[1]["divisions"][0]["teams"], "and tells two divisions of one name apart: %s" % [divs[4]["name"]])
	_ok(not rules.split_games and rules.games == own, "one conference has no game numbers of its own")
	_ok(rules.scopes().size() == 1 and rules.problems(ids).is_empty(), "it plays for one bracket")
	rules.set_division_count(0, 40)
	var names := {}
	for d: Dictionary in divs:
		names[d["name"]] = true
	_ok(divs.size() == 40 and names.size() == 40, "a conference can have forty divisions, each with its own name")
	_ok(rules.problems(ids).size() == 32 and not rules.problems(ids)[0].contains("League"), "empty ones are reported without the conference: %s" % rules.problems(ids)[0])
	rules.set_division_count(0, 16)
	rules.balance()
	_ok(rules.problems(ids).is_empty() and rules.team_ids() == ids, "sixteen divisions of two")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var made := ScheduleMaker.build(rules, rng)
	_ok(not (made["weeks"] as Array).is_empty(), "have a schedule")
	var again := LeagueRules.from_dict(JSON.parse_string(JSON.stringify(rules.to_dict())))
	_ok((again.conferences[0]["divisions"] as Array).size() == 16, "and survive being saved")
	rules.set_division_count(0, 0)
	_ok(divs.size() == 1 and rules.team_ids() == ids, "one division is always left, with every team")
	rules.remove_division(0, 0)
	rules.set_division_count(0, 4)
	rules.remove_division(0, 1)
	rules.add_division(0)
	_ok(divs[2]["name"] != divs[3]["name"], "a new division does not repeat a name: %s" % divs[3]["name"])
	rules.add_conference()
	_ok(rules.conferences[0]["name"] == "Eastern" and rules.conferences[1]["name"] == "Western", "a second conference gives the first a name")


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
	var own_colour := f.teams[4].primary
	f.teams[4].primary = f.teams[3].primary.lightened(0.04)
	_ok(f.setup_problems().is_empty(), "two teams may wear nearly the same colour")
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
	# It stands in for the built-in play only when it is that very play: the
	# same name in another formation is a play of its own.
	_ok(again.save_formation("Trips", _trips()) == "" and again.save_play("Drive", "Trips", _trips(), _routes()) == "", "Drive can be saved again in a formation of their own")
	_ok(again.save_play("Slants", "Trips", _trips(), _routes()) == "", "and so can the name of a play that is not in the repertoire")
	offered = OffensePlaybook.with_saved(again.play_data())
	drives = offered.filter(func(p: PlayData) -> bool: return p.name == "Drive")
	_ok(drives.size() == 2 and drives.all(func(p: PlayData) -> bool: return p.own), "they are offered both of their Drives, and not the game's")
	var slants := offered.filter(func(p: PlayData) -> bool: return p.name == "Slants")
	_ok(slants.size() == 2 and slants.filter(func(p: PlayData) -> bool: return p.own).size() == 1, "and their Slants beside the game's, which is in another formation")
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
		g.rules = _rules(60.0, 0)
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
		var kicks := 0
		me.confirm = true
		for i in 60 * 60 * 30:
			if g.state == FootballMatch.State.GAME_OVER:
				break
			g.step(1.0 / 60.0)
			var on: bool = g.input == me if side == "offense" else g.def_input == me
			var should := g.poss == (0 if side == "offense" else 1)
			if g.kicking != null and g.state != FootballMatch.State.GAME_OVER:
				on = g.input == me or g.def_input == me      # his team's kicks are his, whichever side of them it is on
				should = true
				kicks += 1
			wrong += int(on != should or (g.state != FootballMatch.State.GAME_OVER and g.skipping() == should))
			mine += int(on)
			skipped += int(g.skipping())
		_ok(g.state == FootballMatch.State.GAME_OVER and g.stuck_plays == 0, "%s only: the game is played to the end" % side)
		_ok(wrong == 0 and mine > 0 and skipped > 0, "%s only: they are on the field for that and the kicks and nothing else (%d wrong)" % [side, wrong])
		_ok(kicks > 0, "and there were some")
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
	slow.data.play_recognition = 50
	var sharp := Player.new()
	sharp.data = PlayerData.new()
	sharp.data.play_recognition = 95
	_ok(DefenderBrain.read_time(sharp) < DefenderBrain.read_time(slow), "a man who reads plays better reads it in less time")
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
		out[p.id] = 0.0
	for i in 2000:
		out[PlayCaller.pick_defense(plays, scheme, drive, rng).id] += 1.0 / 2000.0
	return out


func test_base_defenses() -> void:
	for scheme: String in DefScheme.ALL:
		var name: String = DefScheme.NAMES[scheme]
		for down: Array in [[1, 10.0], [2, 5.0], [3, 12.0]]:
			var c := _calls(scheme, down[0], down[1])
			var base: float = c[DefScheme.BASE[scheme]]
			for call: String in FIRST_CALL_IDS:
				if call != DefScheme.BASE[scheme] and call != DefScheme.COVER_2_CALL:
					_ok(c[call] > 0.02, "%s mixes in %s on %s (%.2f)" % [name, call, down, c[call]])
					_ok(base > c[call], "%s is built on %s, not %s on %s" % [name, DefScheme.BASE[scheme], call, down])
			_ok(c[DefScheme.COVER_2_CALL] == 0.0, "%s leaves regular Cover 2 alone with %d to go" % [name, down[1]])
		_ok(_calls(scheme, 1, 10.0)[DefScheme.BASE[scheme]] > 0.38, "%s plays its base the most by a distance" % name)
		var short := _calls(scheme, 3, 2.0)
		_ok(short[DefScheme.COVER_2_CALL] > 0.08 and short[DefScheme.COVER_2_CALL] < 0.25, "%s mixes in Cover 2 in short yardage (%.2f)" % [name, short[DefScheme.COVER_2_CALL]])
		_ok(short[DefScheme.MAN_BLITZ_CALL] > _calls(scheme, 3, 12.0)[DefScheme.MAN_BLITZ_CALL], "%s blitzes more when it is short than when it is long" % name)
		_ok(_calls(scheme, 2, 3.5)[DefScheme.COVER_2_CALL] == 0.0, "more than three yards is not short")
	var teams := Teams.both(RandomNumberGenerator.new())
	_ok(teams[0].scheme != teams[1].scheme, "the two exhibition teams have identities of their own")
	for p: DefPlayData in DefensePlaybook.all().slice(0, FIRST_CALL_IDS.size()):
		_ok(DefScheme.BASE.values().has(p.id) or p.id in [DefScheme.COVER_2_CALL, DefScheme.COVER_2_MAN_CALL, DefScheme.MAN_BLITZ_CALL], "%s has a place in the mix" % p.name)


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

	# Footwork is what a lineman stops a speed rush and a swim with: slow feet
	# make him weak to both, whoever is rushing. How good the rusher is at
	# either is his finesse, and that counts in how long the block holds.
	var o := Player.new()
	o.role = "LT"
	o.data = Teams.make_player("LT", RandomNumberGenerator.new())
	var de := Player.new()
	de.role = "DE1"
	de.down = true
	de.data = Teams.make_player("DE1", RandomNumberGenerator.new())
	for move: int in [DefenderBrain.Rush.SPEED, DefenderBrain.Rush.SWIM]:
		o.data.footwork = 82
		var even := BlockSystem.move_factor(o, move)
		var held := BlockSystem.hold(o, de, move)
		o.data.footwork = 70
		var slow := BlockSystem.move_factor(o, move)
		var less := BlockSystem.hold(o, de, move)
		_ok(slow < even and less < held, "slow feet make a blocker weak to it (%s)" % DefenderBrain.RUSH_NAMES[move])
		de.data.finesse_move -= 20
		_near(BlockSystem.move_factor(o, move), slow, "which is about the blocker alone", 0.0001)
		_ok(BlockSystem.hold(o, de, move) > less + 0.1, "and a rusher with less finesse is held longer (%s)" % DefenderBrain.RUSH_NAMES[move])
		de.data.finesse_move += 20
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
	var punt := OffensePlaybook.punt()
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
	# The calls from the fronts that line up by technique have a test of
	# their own (test_blocks_find_a_man_against_the_new_fronts).
	var calls: Array[DefPlayData] = []
	for d: DefPlayData in DefensePlaybook.for_people():
		if d.id in FIRST_CALL_IDS or d.id in PEOPLE_CALL_IDS:
			calls.append(d)
	_ok(calls.size() == 8, "the eight calls there were before the newer fronts")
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
		for d: DefPlayData in calls:
			# The man who fakes is run at wider as well: an inside run is
			# usually down before his fake is over.
			for gap: int in ([2, -2, 4, -4] if id == "fake" else [2, -2]):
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
				var seen := {"man": false, "faked": -1.0, "over": 0.0}
				var o: Player = g.off_by_role[role]
				_run(g, 25.0, func() -> bool:
					seen["man"] = seen["man"] or o.block_target != null or o.engaged_with != null
					if g.state == FootballMatch.State.LIVE:
						seen["over"] = g.time
						var path := o.brain as PathBrain
						if seen["faked"] < 0.0 and path != null and path.then != null and path.idx >= path.points.size():
							seen["faked"] = g.time
					return g.state != FootballMatch.State.PRE_SNAP and g.state != FootballMatch.State.LIVE)
				_ok(g.last_result != null and g.state != FootballMatch.State.LIVE, "%s against %s ends" % [id, d.name])
				if id == "fake":
					# He blocks nobody until his fake is over, and an inside run
					# is often down before that. Whenever the play goes on for
					# FAKE_LEAD seconds after it, he has found somebody.
					if seen["faked"] >= 0.0 and seen["over"] - seen["faked"] >= FAKE_LEAD:
						fakers += 1
						_ok(seen["man"], "fake against %s, gap %d: the fake is over and the play is not, and %s finds somebody" % [d.name, gap, role])
				elif id != "run_off":
					_ok(seen["man"], "%s against %s, gap %d: %s finds somebody" % [id, d.name, gap, role])
	_ok(fakers > 0, "some plays go on long enough for a man faking a run to block somebody (%d of %d)" % [fakers, calls.size() * 4])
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


## How far one lineman has been moved off the ball a while after the snap, or
## by the time the play was over if that came first. `strength` is his
## strength for the test, when it is given.
func _moved_back(p: PlayData, who: String, n: int, strength: int = -1) -> float:
	var sum := 0.0
	var g := _match(503)
	for i in n:
		g.rng.seed = 900 + i
		_call(g, p)
		if strength >= 0:
			(g.def_by_role[who] as Player).data.strength = strength
		var at := {"depth": 0.0}
		_run(g, 5.0, func() -> bool:
			if g.state == FootballMatch.State.LIVE:
				at["depth"] = g.los_z - g.def_by_role[who].position.z
				return g.time > 1.3
			return g.state != FootballMatch.State.PRE_SNAP)
		sum += at["depth"]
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
	_ok(book.save_run("Zone Read", "Shotgun", gun, counter) != "", "and a built-in play's name in the formation that play is in")
	var single := Formations.singleback()
	_ok(book.save_run("Zone Read", "Singleback", single, _counter_spec(single)) == "" and book.plays.size() == 4, "which is free in any other formation")
	_ok(book.remove_play(book.plays, CustomPlaybook.key("built", "Singleback", "Zone Read")) == "" and book.plays.size() == 3, "where it is taken out again by its key")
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


# ---------------------------------------------------------------- the snap's numbers, and the defensive ratings on the field

## How many numbers a match's random stream has given out since it stood at
## `state`: 0 to `most`, or -1 when it is none of those.
func _drawn_since(g: FootballMatch, state: int, most: int = 200) -> int:
	var probe := RandomNumberGenerator.new()
	probe.seed = g.rng.seed
	probe.state = state
	for n in most + 1:
		if probe.state == g.rng.state:
			return n
		probe.randf()
	return -1


func test_snap_draws_are_fixed() -> void:
	var slants := OffensePlaybook.slants()
	var g := _with_person(1301, slants)
	var me := g.input as Chooser
	me.snap = false

	# Whatever the two sides call, and whichever way it is run, the snap takes
	# the same count of numbers and nothing before it takes any.
	var plays: Array[PlayData] = [slants, OffensePlaybook.inside_zone(), OffensePlaybook.pa_boot(), OffensePlaybook.pa_naked(), _option_play("Zone Read"), _option_play("Speed Option"), _option_play("RPO Slant")]
	var counts := {}
	var tried := 0
	for p: PlayData in plays:
		for d: DefPlayData in DefensePlaybook.for_people():
			for flipped: bool in [false, true]:
				_call(g, p.mirrored() if flipped else p, d)
				var state := g.rng.state
				g.snap()
				counts[_drawn_since(g, state)] = true
				tried += 1
	_ok(counts.keys() == [FootballMatch.SNAP_ROLLS] and FootballMatch.SNAP_ROLLS == 71, "every snap from scrimmage takes exactly 71 numbers, whatever is called (%d snaps: %s)" % [tried, counts.keys()])
	_ok(tried >= 7 * 20 * 2, "against every call there is, both ways round (%d)" % tried)

	# The numbers are the same ones whatever the defense is in, and each
	# defender has been handed his two for reading the play.
	g.rng.seed = 77
	_call(g, slants, DefensePlaybook.cover_3())
	g.snap()
	var base := g.snap_rolls.duplicate()
	var after := g.rng.state
	g.rng.seed = 77
	_call(g, slants, DefensePlaybook.man_blitz())
	g.snap()
	_ok(g.snap_rolls == base and g.rng.state == after and base.size() == 71, "the same numbers come out against another call, and the stream is left in the same place")
	var apart := {}
	var handed := true
	for i in g.defense.size():
		var b := g.defense[i].brain as DefenderBrain
		handed = handed and b.u_read == base[FootballMatch.ROLL_READS + i * 2] and b.u_err == base[FootballMatch.ROLL_READS + i * 2 + 1]
		apart[b.u_read] = true
		apart[b.u_err] = true
	_ok(handed and apart.size() == 22, "every defender has his own two numbers for his read (%d different)" % apart.size())
	var in_range := true
	for v: float in base:
		in_range = in_range and v >= 0.0 and v < 1.0
	_ok(in_range, "each of them from 0 to 1")

	# Before the snap nothing is rolled: not by a flip, by lining up twice, by
	# briefing the defense again or by a rusher choosing his move again.
	_call(g, slants, DefensePlaybook.cover_3())
	var lined := g.rng.state
	_run(g, 0.7)
	_ok(g.flip_play(), "the play is flipped at the line")
	_run(g, 5.0)
	g._setup_play()
	g._setup_play()
	g._brief_defense(g.def_play.resolve(g.play))
	var end: Player = g.def_by_role["DE1"]
	(end.brain as DefenderBrain).choose_rush(end, [0.1, 0.9, 0.4, 0.6], g.off_by_role["LT"])
	_ok(g.rng.state == lined, "a flip, lining up again, another briefing and another choice of move roll nothing")
	g.snap()
	_ok(_drawn_since(g, lined) == 71, "and the snap after all that takes its 71 (%d)" % _drawn_since(g, lined))

	# A package laid over the call at the line.
	_call(g, slants, DefensePlaybook.cover_3())
	lined = g.rng.state
	g.def_overlay.stunt = StuntPackage.package("fire_zone_strong")
	g.def_overlay.stunt_side = 1
	g._lay_defense()
	g._brief_defense(g.def_play.resolve(g.play))
	var sam := (g.def_by_role["SLB"] as Player).brain as DefenderBrain
	_ok(sam.kind == DefenderBrain.Kind.RUSH and g.rng.state == lined, "a package laid on at the line sends its men and rolls nothing")
	g.snap()
	_ok(_drawn_since(g, lined) == 71, "and the snap takes the same 71 (%d)" % _drawn_since(g, lined))

	# A man in motion, snapped by the player once he is on his way.
	var moving := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes(), {"role": "H", "kind": "across", "x": 5.0})
	_call(g, moving, DefensePlaybook.cover_1())
	lined = g.rng.state
	me.snap = true
	_run(g, 8.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	me.snap = false
	_ok(g.state == FootballMatch.State.LIVE and _drawn_since(g, lined) == 71, "motion and the defense's answer to it roll nothing either (%d)" % _drawn_since(g, lined))

	# The rusher's move comes out of those numbers: the same snap picks the
	# same moves however often the defense was briefed on the way.
	var moves: Array = []
	for again: int in [0, 3]:
		g.rng.seed = 78
		_call(g, slants, DefensePlaybook.cover_3())
		for i in again:
			g._brief_defense(g.def_play.resolve(g.play))
		g.snap()
		var picked: Array[int] = []
		for role: String in FC.DL_ROLES:
			picked.append(((g.def_by_role[role] as Player).brain as DefenderBrain).rush)
		moves.append(picked)
	_ok(moves[0] == moves[1], "the same snap gives the same pass-rush moves however often they were briefed %s" % [moves])

	# A kick is not a snap from scrimmage: its rolls come when the ball is kicked.
	_call(g, OffensePlaybook.punt(), DefensePlaybook.cover_3())
	lined = g.rng.state
	g.snap()
	_ok(g.rng.state == lined, "a punt snap rolls nothing")
	g.queue_free()


## Lines a match up again for `p` against `d`, with its random streams started
## from `seed_value`. Two snaps given the same seed meet the same luck for as
## long as they go alike, so what one changed rating does shows through.
func _again(g: FootballMatch, seed_value: int, p: PlayData, d: DefPlayData, ball_x: float = 0.0) -> void:
	g.rng.seed = seed_value
	if g.input is BotInput:
		(g.input as BotInput).rng.seed = seed_value + 1000
	g.start_drive()
	g.drive.ball_x = ball_x
	g._huddle()
	g.pending_play = p
	g.pending_def = d
	g._line_up_if_ready()


## Gives the defenders whose own positions are in `roles` one number for a rating.
func _rate(g: FootballMatch, key: String, v: int, roles: Array = FC.DEF_ROLES) -> void:
	for d: Player in g.defense:
		if d.home_role in roles:
			d.data.set(key, v)


## Carries by the computer's back against the computer's defense: inside and
## wide, to both sides, from both hashes and the middle, against two calls.
## Every snap is played once for each number in `values`, given to `roles` as
## their rating `key`, from the same seed. For each number it returns the
## gains, the tackles missed, the yards made after the first hit on carries
## that the first hit ended, how many of those there were, and the seconds
## defenders spent held by blockers.
func _carries(key: String, values: Array, roles: Array, snaps: int, seed_value: int) -> Dictionary:
	var g := _match(seed_value)
	var calls: Array[DefPlayData] = [DefensePlaybook.cover_3(), DefensePlaybook.cover_2()]
	var out := {}
	for v: int in values:
		out[v] = {"gains": [], "missed": 0, "after": 0.0, "clean": 0, "held": 0.0}
	for s in snaps:
		var p := _play_named(g, "Inside Zone" if s % 2 == 0 else "Outside Toss")
		if (s / 2) % 2 == 1:
			p = p.mirrored()
		var x: float = [-FC.HASH_X, 0.0, FC.HASH_X][(s / 4) % 3]
		for v: int in values:
			var t: Dictionary = out[v]
			_rate(g, key, v, roles)
			_again(g, seed_value + 1 + s, p, calls[(s / 12) % 2], x)
			_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
			_run(g, 40.0, func() -> bool:
				for d: Player in g.defense:
					if d.engaged_with != null:
						t["held"] += 1.0 / 60.0
				return g.state != FootballMatch.State.LIVE)
			var r := g.last_result
			t["gains"].append(r.gain)
			t["missed"] += r.missed
			if r.how == "tackle" and r.missed == 0:
				t["after"] += r.yards_after_contact
				t["clean"] += 1
	g.queue_free()
	return out


## The mean of `gains`, with no one carry counting for more than `most` yards.
func _mean_gain(gains: Array, most: float = 20.0) -> float:
	var total := 0.0
	for x: float in gains:
		total += minf(x, most)
	return total / maxf(gains.size(), 1)


## How many of `gains` were held to `most` yards or fewer.
func _stops(gains: Array, most: float = 1.0) -> int:
	var n := 0
	for x: float in gains:
		n += int(x <= most)
	return n


func test_block_shed_matters() -> void:
	# The front seven with poor hands and with good ones: nothing else differs.
	var front := FC.DL_ROLES + ["WLB", "MLB", "SLB"]
	var runs := _carries("block_shed", [50, 90], front, 30, 2100)
	var poor: Dictionary = runs[50]
	var good: Dictionary = runs[90]
	_ok(good["held"] < poor["held"] * 0.85, "a front that sheds blocks is tied up for a good deal less of a run (%.1f s against %.1f over 30 carries)" % [good["held"], poor["held"]])
	_ok(_stops(good["gains"], 4.0) >= _stops(poor["gains"], 4.0) + 5, "and makes more stops for four yards or less (%d against %d)" % [_stops(good["gains"], 4.0), _stops(poor["gains"], 4.0)])
	_ok(_mean_gain(good["gains"]) < _mean_gain(poor["gains"]) - 1.5, "for well under the yards a carry (%.2f against %.2f)" % [_mean_gain(good["gains"]), _mean_gain(poor["gains"])])

	# The rule itself: mostly the knack of it, and strength for the rest.
	var d := Player.new()
	d.data = PlayerData.new()
	d.data.block_shed = 90
	d.data.strength = 60
	_near(BlockSystem.shed_skill(d), 81.0, "block shedding is seven parts in ten of getting off a block, strength the rest")
	d.data.tackle = 99
	d.data.pass_rush = 99
	_near(BlockSystem.shed_skill(d), 81.0, "and tackling and pass rush are no part of it")
	d.free()


## Seconds after the snap until the rush gets home on a quarterback who stands
## where he took the snap and holds the ball: a rusher nobody is blocking is
## on top of him, or he is down. `most` when it never does.
func _rush_home(g: FootballMatch, most: float = 5.0) -> float:
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_run(g, most, func() -> bool:
		if g.state != FootballMatch.State.LIVE:
			return true
		for d: Player in g.defense:
			if d.act == Player.Act.FREE and d.engaged_with == null and FieldGeo.hdist(d.position, g.qb.position) < 2.0:
				return true
		return false)
	return minf(g.time, most)


## A four-man rush told which move each man starts with, snapped `snaps`
## times for each number in `values` given to the front four as their rating
## `key`, each snap from the same seed for every number. Returns for each
## number the seconds until the rush got home on each snap.
func _rushes(key: String, values: Array, moves: Dictionary, snaps: int, seed_value: int) -> Dictionary:
	var g := _scripted(seed_value, "Four Verticals")
	var call := DefensePlaybook.cover_3()
	for role: String in moves:
		call.assign[role] = (call.assign[role] as Dictionary).duplicate()
		call.assign[role]["move"] = moves[role]
	var p := _play_named(g, "Four Verticals")
	var out := {}
	for v: int in values:
		out[v] = []
	for s in snaps:
		for v: int in values:
			_rate(g, key, v, FC.DL_ROLES)
			_again(g, seed_value + 1 + s, p.mirrored() if s % 2 == 1 else p, call, [-FC.HASH_X, 0.0, FC.HASH_X][s % 3])
			out[v].append(_rush_home(g))
	g.queue_free()
	return out


## The mean of some numbers.
func _mean(values: Array) -> float:
	var total := 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1)


## On how many of the same snaps the first list's time beat the second's.
func _sooner(a: Array, b: Array) -> int:
	var n := 0
	for i in a.size():
		n += int(a[i] < b[i] - 0.001)
	return n


## How many of the front four start with a power move (a bull rush or a rip)
## over `snaps` snaps, with these two ratings.
func _power_starts(power: int, finesse: int, snaps: int, seed_value: int) -> int:
	var g := _scripted(seed_value, "Four Verticals")
	var p := _play_named(g, "Four Verticals")
	_rate(g, "power_move", power, FC.DL_ROLES)
	_rate(g, "finesse_move", finesse, FC.DL_ROLES)
	var n := 0
	for s in snaps:
		_again(g, seed_value + 1 + s, p, DefensePlaybook.cover_3())
		g.snap()
		for role: String in FC.DL_ROLES:
			var b := (g.def_by_role[role] as Player).brain as DefenderBrain
			n += int(b.rush == DefenderBrain.Rush.BULL or b.rush == DefenderBrain.Rush.RIP)
	g.queue_free()
	return n


func test_power_move_matters() -> void:
	# Tackles bull rushing and ends ripping under, with and without the power for it.
	var power := {"DT1": DefenderBrain.Rush.BULL, "DT2": DefenderBrain.Rush.BULL, "DE1": DefenderBrain.Rush.RIP, "DE2": DefenderBrain.Rush.RIP}
	var rush := _rushes("power_move", [55, 95], power, 24, 2200)
	_ok(_mean(rush[95]) < _mean(rush[55]) - 0.4, "a power rush with power behind it gets home sooner (%.2f s against %.2f)" % [_mean(rush[95]), _mean(rush[55])])
	_ok(_sooner(rush[95], rush[55]) >= 20 and _sooner(rush[55], rush[95]) <= 2, "on nearly every snap (%d of 24, and later on %d)" % [_sooner(rush[95], rush[55]), _sooner(rush[55], rush[95])])

	# Left to choose, a man with power and no finesse goes through his blocker.
	var strong := _power_starts(95, 55, 20, 2250)
	var slick := _power_starts(55, 95, 20, 2250)
	_ok(strong >= 60 and slick <= 30 and strong >= slick + 30, "a power rusher starts with a power move, a finesse rusher does not (%d and %d of 80)" % [strong, slick])

	# The rule: power moves go by power, and nothing else moves with it.
	var o := Player.new()
	o.role = "LT"
	o.data = Teams.make_player("LT", RandomNumberGenerator.new())
	var de := Player.new()
	de.role = "DE1"
	de.down = true
	de.data = Teams.make_player("DE1", RandomNumberGenerator.new())
	var held := {}
	for move: int in [DefenderBrain.Rush.BULL, DefenderBrain.Rush.RIP, DefenderBrain.Rush.SPEED, DefenderBrain.Rush.SWIM]:
		held[move] = BlockSystem.hold(o, de, move)
	de.data.power_move -= 20
	_ok(BlockSystem.hold(o, de, DefenderBrain.Rush.BULL) > held[DefenderBrain.Rush.BULL] + 0.4 and BlockSystem.hold(o, de, DefenderBrain.Rush.RIP) > held[DefenderBrain.Rush.RIP] + 0.4, "twenty points less power and a bull rush or a rip is held clearly longer")
	_near(BlockSystem.hold(o, de, DefenderBrain.Rush.SPEED), held[DefenderBrain.Rush.SPEED], "a speed rush is held just as long", 0.0001)
	_near(BlockSystem.hold(o, de, DefenderBrain.Rush.SWIM), held[DefenderBrain.Rush.SWIM], "and so is a swim", 0.0001)
	de.data.power_move += 20
	var skill := DefenderBrain.rush_skill(de, DefenderBrain.Rush.BULL)
	de.data.pass_rush -= 20
	_near(DefenderBrain.rush_skill(de, DefenderBrain.Rush.BULL), skill - 5.0, "plain pass rush is a quarter of any move")
	o.free()
	de.free()


func test_finesse_move_matters() -> void:
	# Ends coming round the corner and tackles swimming over, with and without the finesse for it.
	var finesse := {"DT1": DefenderBrain.Rush.SWIM, "DT2": DefenderBrain.Rush.SWIM, "DE1": DefenderBrain.Rush.SPEED, "DE2": DefenderBrain.Rush.SPEED}
	var rush := _rushes("finesse_move", [55, 95], finesse, 24, 2300)
	_ok(_mean(rush[95]) < _mean(rush[55]) - 0.2, "a finesse rush with finesse behind it gets home sooner (%.2f s against %.2f)" % [_mean(rush[95]), _mean(rush[55])])
	_ok(_sooner(rush[95], rush[55]) >= 18 and _sooner(rush[55], rush[95]) <= 3, "on most snaps (%d of 24, and later on %d)" % [_sooner(rush[95], rush[55]), _sooner(rush[55], rush[95])])

	var o := Player.new()
	o.role = "LT"
	o.data = Teams.make_player("LT", RandomNumberGenerator.new())
	var de := Player.new()
	de.role = "DE1"
	de.down = true
	de.data = Teams.make_player("DE1", RandomNumberGenerator.new())
	var held := {}
	for move: int in [DefenderBrain.Rush.BULL, DefenderBrain.Rush.RIP, DefenderBrain.Rush.SPEED, DefenderBrain.Rush.SWIM]:
		held[move] = BlockSystem.hold(o, de, move)
	de.data.finesse_move -= 20
	_ok(BlockSystem.hold(o, de, DefenderBrain.Rush.SPEED) > held[DefenderBrain.Rush.SPEED] + 0.3 and BlockSystem.hold(o, de, DefenderBrain.Rush.SWIM) > held[DefenderBrain.Rush.SWIM] + 0.4, "twenty points less finesse and a speed rush or a swim is held clearly longer")
	_near(BlockSystem.hold(o, de, DefenderBrain.Rush.BULL), held[DefenderBrain.Rush.BULL], "a bull rush is held just as long", 0.0001)
	_near(BlockSystem.hold(o, de, DefenderBrain.Rush.RIP), held[DefenderBrain.Rush.RIP], "and so is a rip", 0.0001)
	# A linebacker walked up onto the line rushes like a man with his hand
	# down; the same man from depth comes on quickness instead.
	var lb := Player.new()
	lb.role = "SLB"
	lb.data = Teams.make_player("SLB", RandomNumberGenerator.new())
	lb.data.footwork = 40
	lb.data.agility = 90
	lb.down = false
	var standing := DefenderBrain.rush_skill(lb, DefenderBrain.Rush.SWIM)
	lb.down = true
	_ok(DefenderBrain.rush_skill(lb, DefenderBrain.Rush.SWIM) < standing - 5.0, "down on the line it is his feet that count, not his agility")
	_ok(BlockSystem.slip_chance(o, lb) == 0.0, "and there he cannot slip a blocker who comes to him")
	lb.down = false
	_ok(BlockSystem.slip_chance(o, lb) > 0.0, "as he can from off the ball")
	o.free()
	de.free()
	lb.free()


func test_tackling_matters() -> void:
	var runs := _carries("tackle", [50, 90], FC.DEF_ROLES, 30, 2400)
	var poor: Dictionary = runs[50]
	var good: Dictionary = runs[90]
	_ok(good["missed"] * 4 <= poor["missed"] * 3 and poor["missed"] >= good["missed"] + 6, "good tacklers miss clearly fewer (%d against %d in 30 carries)" % [good["missed"], poor["missed"]])
	_ok(_mean_gain(good["gains"]) < _mean_gain(poor["gains"]) - 1.0, "and give up fewer yards for it (%.2f against %.2f)" % [_mean_gain(good["gains"]), _mean_gain(poor["gains"])])


func test_hit_power_matters() -> void:
	# Where a runner goes down once he is tackled: carries the first hit ended.
	var runs := _carries("hit_power", [45, 95], FC.DEF_ROLES, 30, 2500)
	var soft: Dictionary = runs[45]
	var hard: Dictionary = runs[95]
	var soft_after: float = soft["after"] / maxf(soft["clean"], 1)
	var hard_after: float = hard["after"] / maxf(hard["clean"], 1)
	_ok(soft["clean"] >= 12 and hard["clean"] >= 12, "most carries end on the first hit (%d and %d of 30)" % [soft["clean"], hard["clean"]])
	_ok(hard_after < soft_after - 1.0, "a runner makes less after a big hitter meets him (%.2f yds against %.2f)" % [hard_after, soft_after])
	_ok(absi(hard["missed"] - soft["missed"]) <= 6, "but hitting is not tackling: about as many are missed (%d and %d)" % [hard["missed"], soft["missed"]])

	# A receiver hit as he catches it, before the ball is put away.
	var g := _scripted(2550, "Four Verticals")
	var p := _play_named(g, "Four Verticals")
	var lost := {45: 0, 95: 0}
	var hits := 0
	for s in 40:
		for hit: int in [45, 95]:
			_again(g, 2551 + s, p, DefensePlaybook.cover_3())
			_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
			var r: Player = g.receivers[0]
			var d: Player = g.def_by_role["FS"]
			d.data.hit_power = hit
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
				continue
			d.position = r.position + Vector3(0.5, 0, 0.3)
			d.act = Player.Act.FREE
			d.engaged_with = null
			d.start_lunge(Steering.flat(r.position - d.position))
			_run(g, 0.4, func() -> bool: return g.state != FootballMatch.State.LIVE or g.ball.state == Ball.S.LOOSE)
			hits += 1
			if g.ball.state == Ball.S.LOOSE or (g.state != FootballMatch.State.LIVE and g.last_result.type == "incomplete"):
				lost[hit] += 1
	g.queue_free()
	_ok(hits >= 60 and lost[95] >= lost[45] + 5 and lost[95] >= lost[45] * 2, "a big hitter knocks more balls out at the catch (%d against %d of %d)" % [lost[95], lost[45], hits / 2])

	# The rules: the hit is mostly hitting, and a hitter rocks a blocker he meets at speed.
	var c := Player.new()
	c.data = PlayerData.new()
	c.data.strength = 70
	c.data.break_tackle = 70
	c.vel = Vector3(0, 0, -7.0)
	var t := Player.new()
	t.data = PlayerData.new()
	t.data.tackle = 70
	t.data.hit_power = 50
	var carried := TackleResolver.fall_forward(c, t)
	t.data.hit_power = 90
	var stopped := TackleResolver.fall_forward(c, t)
	_ok(carried > stopped + 1.2 and carried <= 3.0 and stopped >= -1.0, "forty points of hitting is more than a yard where he goes down (%.2f against %.2f)" % [stopped, carried])
	var ordinary := TackleResolver.chance(c, t, false, false)
	t.data.hit_power = 50
	_near(TackleResolver.chance(c, t, false, false), ordinary, "and nothing in whether he goes down", 0.0001)
	var o := Player.new()
	o.role = "RG"
	o.data = PlayerData.new()
	o.data.strength = 70
	o.position = Vector3.ZERO
	t.position = Vector3(0, 0, -1.0)
	t.vel = Vector3(0, 0, 6.0)
	t.data.hit_power = 95
	var rocked := BlockSystem.jolt(o, t)
	t.data.hit_power = 70
	_ok(rocked > 0.15 and BlockSystem.jolt(o, t) == 0.0, "a hitter coming downhill rocks a blocker back, a man who hits no harder than the blocker is strong does not (%.2f s)" % rocked)
	t.data.hit_power = 95
	t.vel = Vector3(0, 0, 2.0)
	_ok(BlockSystem.jolt(o, t) == 0.0, "nor does anybody who only leans into him")
	t.vel = Vector3(0, 0, 6.0)
	t.down = true
	_ok(BlockSystem.jolt(o, t) == 0.0, "nor a lineman who started with his hand on the ground")
	c.free()
	t.free()
	o.free()


## One back and one defender with the field to themselves, the two of them
## equally fast. The back has the ball a yard past the line; the defender
## starts `side` yards across from him and `back_from` yards further
## downfield. Returns the yards past the line the back has made when the
## defender first gets to him (60 if he never does). A back the computer is
## running dodges; one run by `g`'s scripted player goes straight upfield.
func _met_after(g: FootballMatch, pursuit: int, side: float, back_from: float) -> float:
	_again(g, 2600, _play_named(g, "Inside Zone"), DefensePlaybook.cover_3())
	_run(g, 4.0, func() -> bool: return g.phase == FootballMatch.Phase.CARRIER)
	var c := g.carrier
	for o: Player in g.players:
		if o != c:
			o.brain = Brain.new()
			o.position = Vector3(o.position.x, 0, -45.0 if not o.is_offense else 45.0)
	var d: Player = g.def_by_role["FS"]
	d.data.pursuit = pursuit
	d.data.speed = c.data.speed
	d.data.accel = c.data.accel
	var brain := DefenderBrain.new()
	brain.kind = DefenderBrain.Kind.ZONE
	brain.read_delay = 0.0
	d.brain = brain
	c.position = Vector3(g.ball_x, 0.0, g.los_z - 1.0)
	c.vel = Vector3(0, 0, -c.top_speed())
	d.position = c.position + Vector3(side, 0.0, -back_from)
	d.vel = Vector3.ZERO
	if g.input is Scripted:
		(g.input as Scripted).mv = Vector2(0, 1)
		(g.input as Scripted).sprint = true
	var out := {"yards": 60.0}
	_run(g, 7.0, func() -> bool:
		d.tackle_cd = 1.0            # this is about getting to him, not about bringing him down
		if FieldGeo.hdist(c.position, d.position) < 1.2 or g.state != FootballMatch.State.LIVE:
			out["yards"] = g.los_z - c.position.z
			return true
		return false)
	return out["yards"]


func test_pursuit_matters() -> void:
	# A back running straight for the goal line, and a defender with ground
	# to make up across the field: the angle is everything.
	var straight := _scripted(2600, "Inside Zone")
	for spot: Vector2 in [Vector2(-14, 6), Vector2(-14, 10), Vector2(8, 6)]:
		var poor := _met_after(straight, 40, spot.x, spot.y)
		var fair := _met_after(straight, 70, spot.x, spot.y)
		var good := _met_after(straight, 99, spot.x, spot.y)
		_ok(good < poor - 3.0 and fair <= poor and good <= fair, "from %d across and %d downfield a better angle runs a breakaway down sooner (after %.1f, %.1f and %.1f yds)" % [int(absf(spot.x)), int(spot.y), poor, fair, good])
	straight.queue_free()

	# The computer's back, who cuts away from a man coming at him: now it is
	# the angle and then coming to balance, so the cut does not beat him.
	var dodging := _match(2600)
	for spot: Vector2 in [Vector2(-8, 10), Vector2(-14, 15), Vector2(3, 6), Vector2(8, 15)]:
		var poor := _met_after(dodging, 40, spot.x, spot.y)
		var fair := _met_after(dodging, 70, spot.x, spot.y)
		var good := _met_after(dodging, 99, spot.x, spot.y)
		_ok(good < poor - 5.0 and fair < poor - 2.0 and good < fair, "from %d across and %d downfield a better pursuer gets to a back who dodges sooner (after %.1f, %.1f and %.1f yds)" % [int(absf(spot.x)), int(spot.y), poor, fair, good])
	dodging.queue_free()

	var p := Player.new()
	p.data = PlayerData.new()
	p.data.pursuit = 99
	var far_best := DefenderBrain.lead_share(p, 15.0)
	var near_best := DefenderBrain.lead_share(p, 1.0)
	p.data.pursuit = 40
	_ok(far_best == 1.0 and DefenderBrain.lead_share(p, 15.0) < 0.7, "the best take the whole angle from a distance, a poor pursuer too little of it")
	_ok(near_best < 0.4 and DefenderBrain.lead_share(p, 1.0) == 1.0, "and up close the best have come to balance where a poor one has not")
	p.free()


func test_play_recognition_matters() -> void:
	# A run: how soon the men behind the front see it for what it is. (When
	# each of them goes after it is his run fit's business: a deep man waits
	# for the ball to cross the line however soon he has seen it.)
	var g := _match(2700)
	var run := _play_named(g, "Inside Zone")
	var backers := ["WLB", "MLB", "SLB"]
	var backs := ["CB1", "CB2", "FS", "SS"]
	var went := {55: 0.0, 95: 0.0}
	var snaps := 16
	for s in snaps:
		for rec: int in [55, 95]:
			_rate(g, "play_recognition", rec)
			_again(g, 2701 + s, run.mirrored() if s % 2 == 1 else run, DefensePlaybook.cover_3(), [-FC.HASH_X, 0.0, FC.HASH_X][s % 3])
			var seen := {}
			_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
			_run(g, 40.0, func() -> bool:
				for role: String in backs:
					var d: Player = g.def_by_role[role]
					if not seen.has(role) and (d.brain as DefenderBrain).belief == DefenderBrain.Belief.RUN:
						seen[role] = g.time
				return g.state != FootballMatch.State.LIVE)
			for role: String in backs:
				went[rec] += float(seen.get(role, 2.0)) / (snaps * backs.size())
	_ok(went[95] < went[55] - 0.15, "defensive backs who read plays well see a run for what it is sooner (%.2f s after the snap against %.2f)" % [went[95], went[55]])

	# Play action: how long the fake holds them, and what is thrown behind them.
	var pa := _play_named(g, "PA Post")
	var depth := {55: 0.0, 95: 0.0}
	var yards := {55: [], 95: []}
	for s in snaps:
		for rec: int in [55, 95]:
			_rate(g, "play_recognition", rec)
			_again(g, 2751 + s, pa.mirrored() if s % 2 == 1 else pa, DefensePlaybook.cover_3(), [-FC.HASH_X, 0.0, FC.HASH_X][s % 3])
			var at := {}
			_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
			_run(g, 40.0, func() -> bool:
				for role: String in backers:
					var b := (g.def_by_role[role] as Player).brain as DefenderBrain
					if not at.has(role) and b.belief == DefenderBrain.Belief.PASS:
						at[role] = g.time
				return g.state != FootballMatch.State.LIVE)
			for role: String in backers:
				depth[rec] += float(at.get(role, 2.5)) / (snaps * backers.size())
			yards[rec].append(g.last_result.gain)
	_ok(depth[95] < depth[55] - 0.2, "the linebackers are onto a play fake sooner, where slower ones are still playing the run (%.2f s after the snap against %.2f)" % [depth[95], depth[55]])
	_ok(_mean_gain(yards[95], 40.0) < _mean_gain(yards[55], 40.0) - 2.0, "and play action gains less against them (%.2f a snap against %.2f)" % [_mean_gain(yards[95], 40.0), _mean_gain(yards[55], 40.0)])
	g.queue_free()

	var slow := Player.new()
	slow.data = PlayerData.new()
	slow.data.play_recognition = 55
	slow.data.awareness = 99
	var sharp := Player.new()
	sharp.data = PlayerData.new()
	sharp.data.play_recognition = 95
	sharp.data.awareness = 40
	_ok(DefenderBrain.read_lag(sharp, DefenderBrain.Eyes.BOX, 0.5) < DefenderBrain.read_lag(slow, DefenderBrain.Eyes.BOX, 0.5) - 0.15 and DefenderBrain.read_time(sharp) < DefenderBrain.read_time(slow) - 0.15, "it is reading plays that does it, not awareness")
	slow.free()
	sharp.free()


func test_press_matters() -> void:
	# A corner walked up onto his receiver, the two of them left to it, and
	# the slant thrown on time.
	var g := _scripted(2800, "Slants")
	g.trace = true
	var slants := _play_named(g, "Slants")
	var call := DefensePlaybook.cover_1()
	call.align["CB1"] = {"over": "X", "depth": 2.0, "shade": 0.3}
	var inp := g.input as Scripted
	var jams := {45: 0, 95: 0}
	var beaten := {45: 0, 95: 0}
	var caught := {45: 0, 95: 0}
	var upfield := {45: 0.0, 95: 0.0}
	var room := {45: 0.0, 95: 0.0}
	var odds := {45: 0.0, 95: 0.0}
	var thrown := {45: 0, 95: 0}
	var snaps := 24
	for s in snaps:
		for press: int in [45, 95]:
			_rate(g, "press", press, ["CB1", "CB2"])
			_again(g, 2801 + s, slants, call)
			var x: Player = g.off_by_role["X"]
			var corner: Player = g.def_by_role["CB1"]
			if s == 0:
				_ok(((corner.brain as DefenderBrain).man == x) and DefenderBrain.in_press(corner, x, g.los_z), "a corner two yards off his man is pressing him")
			for o: Player in g.defense:
				if o != corner:
					o.brain = Brain.new()
					o.position = Vector3(o.position.x, 0, -45.0)
			_run(g, 3.0, func() -> bool: return g.time >= 1.0)
			upfield[press] += (g.los_z - x.position.z) / snaps
			room[press] += FieldGeo.hdist(x.position, corner.position) / snaps
			inp.throw = {"index": 0, "power": 1.0}
			_run(g, 4.0, func() -> bool: return g.pass_caught or g.state != FootballMatch.State.LIVE)
			caught[press] += int(g.pass_caught)
			for e: String in g.events:
				jams[press] += int(e.contains("jams X at the line"))
				beaten[press] += int(e.contains("misses his jam on X"))
				if e.contains("ball arrives") and e.contains("catch chance "):
					odds[press] += e.get_slice("catch chance ", 1).to_float()
					thrown[press] += 1
	g.queue_free()
	var easy: float = odds[45] / maxf(thrown[45], 1)
	var hard: float = odds[95] / maxf(thrown[95], 1)
	_ok(jams[45] + beaten[45] == snaps and jams[95] + beaten[95] == snaps, "a pressed receiver is jammed at, one way or the other, every snap (%d and %d of %d)" % [jams[45] + beaten[45], jams[95] + beaten[95], snaps])
	_ok(jams[95] >= jams[45] + 6, "a good press corner lands far more of his jams (%d against %d of %d)" % [jams[95], jams[45], snaps])
	_ok(upfield[95] < upfield[45] - 0.5, "so the receiver is less far into his route a second after the snap (%.1f yds against %.1f)" % [upfield[95], upfield[45]])
	_ok(room[95] < room[45] - 0.3, "with the corner nearer to him (%.1f yds against %.1f)" % [room[95], room[45]])
	_ok(thrown[45] >= snaps - 4 and thrown[95] >= snaps - 4 and hard < easy - 0.04, "and a slant thrown on time is a harder catch (his chance %.2f against %.2f)" % [hard, easy])
	_ok(caught[95] >= snaps / 2, "though a jammed receiver still gets into his route and catches his share (%d and %d of %d)" % [caught[95], caught[45], snaps])

	# Beaten at the line: a corner who misses his jam is left a step behind
	# a receiver going deep.
	var go := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes({"X": "go"}))
	var behind := {45: 0.0, 95: 0.0}
	g = _scripted(2850, "Slants")
	for s in 12:
		for press: int in [45, 95]:
			_rate(g, "press", press, ["CB1", "CB2"])
			_again(g, 2851 + s, go, call)
			var x: Player = g.off_by_role["X"]
			var corner: Player = g.def_by_role["CB1"]
			for o: Player in g.defense:
				if o != corner:
					o.brain = Brain.new()
					o.position = Vector3(o.position.x, 0, -45.0)
			_run(g, 3.0, func() -> bool: return g.time >= 2.2)
			behind[press] += (corner.position.z - x.position.z) / 12.0
	g.queue_free()
	_ok(behind[45] > behind[95] + 1.0, "a corner who cannot press is further behind a receiver going deep (%.1f yds against %.1f)" % [behind[45], behind[95]])

	# The contest: press against route running, a little strength either way.
	var cb := Player.new()
	cb.data = PlayerData.new()
	cb.data.press = 80
	cb.data.strength = 60
	var wr := Player.new()
	wr.data = PlayerData.new()
	wr.data.route_running = 80
	wr.data.strength = 60
	_near(DefenderBrain.jam_chance(cb, wr), 0.5, "an even match lands half his jams")
	cb.data.press = 95
	var better := DefenderBrain.jam_chance(cb, wr)
	cb.data.press = 80
	wr.data.route_running = 95
	_ok(better > 0.65 and DefenderBrain.jam_chance(cb, wr) < 0.35, "fifteen points either way is felt (%.2f, %.2f)" % [better, DefenderBrain.jam_chance(cb, wr)])
	wr.data.route_running = 80
	cb.data.man_coverage = 99
	_near(DefenderBrain.jam_chance(cb, wr), 0.5, "and man coverage has nothing to do with the jam")
	cb.position = Vector3(0, 0, -3.5)
	wr.position = Vector3(0, 0, 1.0)
	_ok(not DefenderBrain.in_press(cb, wr, 0.0), "a man three and a half yards off is not pressing")
	cb.position = Vector3(0, 0, -2.0)
	_ok(DefenderBrain.in_press(cb, wr, 0.0), "at two yards he is")
	cb.free()
	wr.free()


func test_ball_skills_matter() -> void:
	# A defender standing in the path of a ball thrown to a man behind him.
	var g := _scripted(2900, "Four Verticals")
	g.trace = true
	var p := _play_named(g, "Four Verticals")
	var inp := g.input as Scripted
	var plays := {45: 0, 95: 0}
	var picks := {45: 0, 95: 0}
	var targets := 40
	for s in targets:
		for skill: int in [45, 95]:
			_again(g, 2901 + s, p, DefensePlaybook.cover_3())
			_freeze_defense(g)
			_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
			_run(g, 0.8)
			inp.throw = {"index": 1, "power": 1.0}
			_run(g, 0.5, func() -> bool: return g.phase == FootballMatch.Phase.AIR)
			var d: Player = g.def_by_role["MLB"]
			d.data.ball_skills = skill
			d.position = g.ball.land_point - Steering.flat(g.ball.vel).normalized() * 1.5
			d.position.y = 0.0
			_run(g, 4.0, func() -> bool: return g.state != FootballMatch.State.LIVE or g.pass_caught)
			var picked := g.state != FootballMatch.State.LIVE and g.last_result.type == "interception"
			var knocked := g.events.any(func(e: String) -> bool: return e.contains("MLB breaks it up") or e.ends_with(": deflect"))
			picks[skill] += int(picked)
			plays[skill] += int(picked or knocked)
	g.queue_free()
	_ok(plays[95] >= plays[45] + 5 and plays[95] * 2 >= plays[45] * 3, "a defender with ball skills knocks down or catches far more of what is thrown past him (%d against %d of %d)" % [plays[95], plays[45], targets])
	_ok(picks[95] >= picks[45] + 4 and picks[95] >= picks[45] * 2, "and holds on to more of them (%d interceptions against %d)" % [picks[95], picks[45]])

	# The odds themselves, and a person's play on the ball.
	var pair := _pair(9)
	var cb := pair[1]
	var rng := RandomNumberGenerator.new()
	var tally := func(skill: int, style: int) -> Dictionary:
		cb.data.ball_skills = skill
		cb.ball_play = style
		rng.seed = 12
		var t := {"interception": 0, "deflect": 0, "": 0}
		for i in 2000:
			t[CatchResolver.in_flight(cb, rng, false)] += 1
		return t
	var poor: Dictionary = tally.call(55, FC.PLAY_NONE)
	var good: Dictionary = tally.call(75, FC.PLAY_NONE)
	_ok(good["interception"] > poor["interception"] * 1.4 and good["deflect"] > poor["deflect"] * 1.15, "twenty points of ball skills is far more interceptions and more deflections (%d and %d against %d and %d in 2000)" % [good["interception"], good["deflect"], poor["interception"], poor["deflect"]])
	var swat_poor: Dictionary = tally.call(55, FC.PLAY_SWAT)
	var swat_good: Dictionary = tally.call(75, FC.PLAY_SWAT)
	var int_poor: Dictionary = tally.call(55, FC.PLAY_INT)
	var int_good: Dictionary = tally.call(75, FC.PLAY_INT)
	_ok(swat_good["deflect"] > swat_poor["deflect"] + 100 and int_good["interception"] > int_poor["interception"] * 1.3, "and it is his odds when a person swats at it or goes for the interception (%d against %d, %d against %d)" % [swat_good["deflect"], swat_poor["deflect"], int_good["interception"], int_poor["interception"]])
	cb.data.ball_skills = 75
	cb.ball_play = FC.PLAY_NONE
	var was: Dictionary = tally.call(75, FC.PLAY_NONE)
	cb.data.man_coverage = 40
	cb.data.zone_coverage = 40
	cb.data.tackle = 40
	cb.data.awareness = 40
	var now: Dictionary = tally.call(75, FC.PLAY_NONE)
	_ok(was == now, "coverage, tackling and awareness are no part of what he does with the ball")
	pair[0].free()
	cb.free()


# ------------------------------------------------------------------ saved files from older builds

const Maker := preload("res://tools/make_fixtures.gd")
const PlayPick := preload("res://tests/play_pick.gd")
const Checker := preload("res://tools/check_playbook.gd")
const SimReport := preload("res://tests/sim_report.gd")
const FIXTURE_TESTS := [
	"test_v3_fixture_loads", "test_clash_fixture_loads_today", "test_legacy_resolve_is_unchanged",
	"test_v3_franchise_fixture_loads", "test_v3_franchise_overalls",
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


## A play saved from one of the eight oldest calls before calls had
## techniques has none, and no gaps: it must line up against the built-in
## plays exactly where it did when the table was written, as called and with
## both flipped. Exactly is to the last digit: a spot that is out by the
## least a spot can be is a failure. (The calls themselves now line up by
## technique; how far that moves anybody is test_reseated_presets_stay_close.)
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
		var d: DefPlayData = _as_drawn(calls[parts[0]])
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


## A built-in call as a play saved from it by an older build reads: every man
## where he is drawn, nobody given a technique or a gap.
func _as_drawn(d: DefPlayData) -> DefPlayData:
	var plain := d.copy()
	plain.tech = {}
	for role: String in plain.assign:
		(plain.assign[role] as Dictionary).erase("gap")
	return plain


## How far along the line the technique of one of the eight oldest calls may
## put a man from where he always stood.
const RESEAT_MOST := 1.5
## What each of those calls is: how many rush, and the men in its box who
## cover a receiver man to man and so are given no technique.
const OLDEST_CALLS := {
	"4_3_base.cover_2": [4, []],
	"4_3_base.tampa_2": [4, []],
	"4_3_base.cover_3": [4, []],
	"4_3_base.cover_1_man": [4, ["WLB", "MLB"]],
	"4_3_base.cover_4": [4, []],
	"4_3_base.cover_2_man": [4, ["WLB", "MLB", "SLB"]],
	"4_3_pressure.man_blitz": [6, ["WLB", "SS"]],
	"4_3_pressure.goal_line": [6, ["WLB", "SS"]],
}


## The eight oldest calls now line up by technique. Against every built-in
## play, both ways round, that moves nobody far from where the table has him:
## never off his depth, never across the ball or past a teammate on the line,
## and a man with no technique not at all. Every rusher still has the gap and
## the technique he had when they were worked out from where he stood.
func test_reseated_presets_stay_close() -> void:
	var table := _fixture_json("legacy_resolve.json")
	var calls := {}
	for d: DefPlayData in DefensePlaybook.for_people():
		calls["%s/%s" % [d.formation, d.name]] = d
	var plays := {}
	for p: PlayData in OffensePlaybook.for_people():
		plays["%s/%s" % [p.formation, p.name]] = p
	var looked := 0
	var moved := 0
	var furthest := 0.0
	for key: String in table:
		var parts := key.split("|")
		if parts.size() != 3 or not calls.has(parts[0]) or not plays.has(parts[1]):
			continue
		looked += 1
		var turned := parts[2] == "mirrored"
		var d: DefPlayData = (calls[parts[0]] as DefPlayData).mirrored() if turned else calls[parts[0]]
		var off: PlayData = (plays[parts[1]] as PlayData).mirrored() if turned else plays[parts[1]]
		var spots := d.resolve(off)
		var wrong := ""
		for role: String in FC.DEF_ROLES:
			var now: Vector2 = spots[role]
			var was := _table_spot(table[key].get(role))
			if not d.tech.has(role):
				if now != was:
					wrong += " %s has no technique and moved %s -> %s;" % [role, was, now]
				continue
			moved += int(now != was)
			furthest = maxf(furthest, absf(now.x - was.x))
			if absf(now.x - was.x) > RESEAT_MOST or now.y != was.y:
				wrong += " %s %s -> %s;" % [role, was, now]
			if role in FC.DL_ROLES and signf(now.x) != signf(was.x):
				wrong += " %s crossed the ball;" % role
		var line: Array = FC.DL_ROLES.duplicate()
		var order := func(at: Dictionary) -> Array:
			var l := line.duplicate()
			l.sort_custom(func(a: String, b: String) -> bool: return (at[a] as Vector2).x < (at[b] as Vector2).x)
			return l
		var then := {}
		for role: String in FC.DL_ROLES:
			then[role] = _table_spot(table[key].get(role))
		if order.call(spots) != order.call(then):
			wrong += " the linemen changed places;"
		_ok(wrong == "", "%s: nobody is far from where he stood:%s" % [key, wrong])
		# The gaps and techniques the rush is played by are the ones it had.
		var plain := _as_drawn(d)
		var front := RushFront.assign(spots, d.assign, off.positions)
		var old := RushFront.assign(plain.resolve(off), plain.assign, off.positions)
		var differs := ""
		for role: String in old:
			if not front.has(role) or int(front[role]["gap"]) != int(old[role]["gap"]) or front[role]["tech"] != old[role]["tech"]:
				differs += " %s %s %s (was %s %s);" % [role, front.get(role, {}).get("tech", "?"), front.get(role, {}).get("gap", 0), old[role]["tech"], old[role]["gap"]]
		_ok(differs == "" and front.size() == old.size(), "%s: every rusher has the gap and technique he had:%s" % [key, differs])
	_ok(looked == 400, "every line-up in the table was looked at (%d)" % looked)
	_ok(moved > 0 and furthest > 0.5 and furthest <= RESEAT_MOST, "men are moved by their techniques, the furthest by %.2f yards" % furthest)


## Every built-in call says where its box stands and where its rush goes:
## each man in the box has a technique, unless he covers a receiver man to
## man and goes where that man goes; nobody outside it has one; and every
## rusher has a gap of his own, given by the call. The sixteen from the newer
## fronts are looked at more closely in
## test_every_new_preset_has_technique_and_gap.
func test_every_preset_has_technique_and_gap() -> void:
	var all := DefensePlaybook.for_people()
	_ok(all.size() == OLDEST_CALLS.size() + FRONT_CALL_IDS.size(), "every built-in call is looked at (%d)" % all.size())
	for d: DefPlayData in all:
		var f := DefFormations.built(d.formation)
		var given: Dictionary = f.get("tech", {})
		_ok(not d.box.is_empty() and FC.DL_ROLES.all(func(r: String) -> bool: return r in d.box), "%s names its box, with the four linemen in it %s" % [d.id, d.box])
		var loose: Array = []
		for role: String in d.box:
			if not d.tech.has(role):
				loose.append(role)
				_ok(d.assign[role]["type"] == "man", "%s: %s has no technique because he goes with his man" % [d.id, role])
				continue
			var t: String = d.tech[role]
			_ok(RushFront.is_technique(t) and (RushFront.named_side(t) != 0 or RushFront.bare(t) in ["0", "00"]), "%s: %s has a technique that says which side (%s)" % [d.id, role, t])
			_ok(not d.align.has(role), "%s: %s lines up in it and nowhere else" % [d.id, role])
		for role: String in d.tech:
			_ok(role in d.box, "%s: %s has a technique, so he is in the box" % [d.id, role])
		var rushers := 0
		var seen := {}
		for role: String in FC.DEF_ROLES:
			if d.assign[role]["type"] != "rush":
				continue
			rushers += 1
			var gap := int(d.assign[role].get("gap", 0))
			_ok(gap != 0 and absi(gap) <= 4 and not seen.has(gap), "%s: %s has a gap of his own from the call (%s)" % [d.id, role, RushFront.gap_name(gap)])
			seen[gap] = true
		if not OLDEST_CALLS.has(d.id):
			_ok(d.id in FRONT_CALL_IDS, "%s is one of the calls from the newer fronts" % d.id)
			continue
		var want: Array = OLDEST_CALLS[d.id]
		_ok(not d.to_strength, "%s turns with the offense's play" % d.id)
		_ok(rushers == want[0], "%s rushes %d (%d)" % [d.id, want[0], rushers])
		_ok(loose == want[1], "%s: the men in the box with no technique are %s (%s)" % [d.id, want[1], loose])
		for role: String in d.tech:
			_ok(given.get(role, "") == d.tech[role], "%s: %s has his formation's technique (%s, %s)" % [d.id, role, d.tech[role], given.get(role, "")])
		for role: String in d.box:
			_ok(role in DefFormations.box_of(f), "%s: %s is in his formation's box" % [d.id, role])
		# A down lineman's gap is one his technique plays against a tight end
		# on the right, as the front is drawn.
		for role: String in FC.DL_ROLES:
			var t: String = d.tech[role]
			_ok(int(d.assign[role]["gap"]) == RushFront.default_gap(t, RushFront.side_of(t, d.positions[role]), true), "%s: %s, a %s, rushes the gap that technique plays (%s)" % [d.id, role, t, RushFront.gap_name(int(d.assign[role]["gap"]))])


## The built-in call with this id.
func _call_by_id(id: String) -> DefPlayData:
	for d: DefPlayData in DefensePlaybook.for_people():
		if d.id == id:
			return d
	_ok(false, "there is a call %s" % id)
	return null


## The built-in play with this id.
func _play_by_id(id: String) -> PlayData:
	for p: PlayData in OffensePlaybook.for_people():
		if p.id == id:
			return p
	_ok(false, "there is a play %s" % id)
	return null


## Which side of the ball a man stands on, as the offense sees it: 1 for its
## right, -1 for its left.
func _side_of(g: FootballMatch, role: String) -> float:
	var all := g.def_by_role if g.def_by_role.has(role) else g.off_by_role
	var right := FieldGeo.play_to_world(Vector2(1.0, 0.0), g.ball_x, g.los_z).x - g.ball_x
	return signf(((all[role] as Player).position.x - g.ball_x) * right)


## Where the man in a technique is in the call as it is played: the side of
## the ball he stands on and the side his technique names, as the offense
## sees them (1 right, -1 left). When the front is turned round the technique
## passes to the man across from him, so it is looked for by technique.
func _in_technique(g: FootballMatch, bare: String) -> Array:
	for role: String in g.def_play.tech:
		var t: String = g.def_play.tech[role]
		if RushFront.bare(t) == bare:
			return [_side_of(g, role), float(RushFront.named_side(t))]
	return [0.0, 0.0]


## A call whose front goes to the strong side lines up to the tight end
## whichever way the offense runs its play, turns when the offense turns at
## the line, and is not laid again for a man in motion. The call that came
## from the playbook is never altered, and nothing is rolled to lay it.
func test_strength_at_the_line() -> void:
	var over := _call_by_id("4_3_over.cover_3")
	var base := _call_by_id("4_3_base.cover_3")
	var zone := _play_by_id("singleback.inside_zone")
	if over == null or base == null or zone == null:
		return
	_ok(over.to_strength and over.tech["DT2"] == "R3" and over.tech["DT1"] == "L1" and over.tech["SLB"] == "R50", "the Over front is drawn with its 3 technique and its Sam to a tight end on the right")
	_ok(DefPlayData.strength(zone.positions) == 1 and not zone.flipped and not base.to_strength and base.tech["DE2"] == "R9", "which is where this play has one; the base front is drawn with its 9 technique there and turns only with the play")
	for flipped: bool in [false, true]:
		var p := zone.mirrored() if flipped else zone
		var what := "flipped" if flipped else "as drawn"
		var g := _scripted(700, "Slants")
		_call(g, p, over)
		var te := _side_of(g, "Y")
		_ok(te == (-1.0 if flipped else 1.0), "%s: the tight end is on the %s" % [what, "left" if flipped else "right"])
		_ok(_in_technique(g, "3") == [te, te] and _in_technique(g, "50") == [te, te] and _in_technique(g, "1") == [-te, -te], "%s: the 3 technique and the Sam are on his side, the 1 technique away from it %s %s %s" % [what, _in_technique(g, "3"), _in_technique(g, "50"), _in_technique(g, "1")])
		_ok(g.def_called == over and (g.def_play == over) == (not flipped) and over.tech["DT2"] == "R3", "%s: the call from the playbook is the one that was called, untouched" % what)
		# Laying it again rolls nothing and changes nothing.
		var state := g.rng.state
		var laid := g.def_play.tech.duplicate()
		g._lay_defense()
		_ok(g.rng.state == state and g.def_play.tech == laid and g.def_called == over, "%s: laying the call again rolls nothing" % what)
		# The offense turns its play round at the line: so does the front.
		_ok(g.flip_play(), "%s: the offense can flip at the line" % what)
		_ok(DefPlayData.strength(g.play.positions) == int(-te) and _in_technique(g, "3")[1] == -te and _in_technique(g, "1")[1] == te, "%s: a flip at the line turns the front to the tight end's new side" % what)
		_ok(g.def_called == over and over.tech["DT2"] == "R3" and g.rng.state == state, "%s: and neither alters the call nor rolls anything" % what)
		g.free()
	# A formation drawn with its tight end on the left, not flipped at all: the
	# front that goes to strength turns, the one that turns with the play does not.
	var left := zone.mirrored()
	left.flipped = false
	for d: DefPlayData in [over, base]:
		var g := _scripted(701, "Slants")
		_call(g, left, d)
		_ok(_side_of(g, "Y") == -1.0 and not g.play.flipped, "the tight end is drawn on the left")
		if d.to_strength:
			_ok(g.def_play != d and _in_technique(g, "3") == [-1.0, -1.0] and _in_technique(g, "50") == [-1.0, -1.0], "%s goes to him" % d.id)
		else:
			_ok(g.def_play == d and _in_technique(g, "9")[1] == 1.0, "%s stays as drawn: it turns only with a flipped play" % d.id)
		g.free()
	# The older calls turn with a flipped play, as they always have.
	var g2 := _scripted(702, "Slants")
	_call(g2, zone.mirrored(), base)
	_ok(g2.def_play != base and _in_technique(g2, "9") == [-1.0, -1.0] and g2.def_called == base, "a call that does not go to strength turns with the offense's play %s" % [_in_technique(g2, "9")])
	g2.free()
	# A man in motion can change which side is strong. The front is set when
	# the offense lines up, and stays as set.
	var gun := Formations.shotgun()
	var mover := OffensePlaybook.custom_pass("t", "Shotgun", gun, _routes(), {"role": "H", "kind": "across", "x": 5.5})
	var g3 := _scripted(703, "Slants")
	_call(g3, mover, over)
	var set_as := g3.def_play
	var techs := set_as.tech.duplicate()
	_run(g3, 8.0, func() -> bool: return g3.state == FootballMatch.State.LIVE)
	_ok(g3.state == FootballMatch.State.LIVE and g3.pre.started, "the man goes in motion and the ball is snapped")
	_ok(g3.def_play == set_as and g3.def_play.tech == techs and g3.def_called == over, "the front is not laid again for a man in motion")
	g3.free()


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
			# His overall may be a point off what the older build made it, now
			# that the defensive skills count, and his potential goes with it
			# as far as a rating can go.
			var by := p.ovr - int(was["ovr"])
			same = absi(by) <= 1 and p.potential == mini(int(was["potential"]) + by, 99) and p.pos == String(was["pos"])
			var r: Array = was["r"]
			for i in 19:
				same = same and i < r.size() and r[i] is float and int(p.get(PlayerData.RATINGS[i])) == int(r[i])
		_ok(same, "%s (%s, id %d) is rated as he was, to the point: %d overall" % [p.full_name, p.pos, p.id, p.ovr])
	_remove_playbook(path)


## The tests of saved files are worth nothing if they pass when what they read
## is gone. Each is run here against a folder where its files are missing, are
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


# ------------------------------------------------------------------ the defensive skills

## The two exhibition teams seed 1 has always made: "team place" -> [name, skin,
## the ratings there were before the defensive skills], and the state the
## random stream was left in.
const SEED_ONE_STATE := "-1969772562019890467"
const SEED_ONE_TEAMS := {
	"0 C": ["Jalen Ashby", 1, [55, 67, 59, 90, 82, 30, 30, 40, 40, 40, 30, 88, 88, 30, 30, 30, 30, 40, 82]],
	"0 CB1": ["Nico Underhill", 0, [93, 91, 90, 57, 79, 30, 30, 67, 40, 68, 88, 30, 30, 43, 30, 30, 88, 40, 40]],
	"0 CB2": ["Sione Mbeki", 2, [89, 92, 87, 57, 78, 30, 30, 66, 40, 64, 83, 30, 30, 41, 30, 30, 84, 40, 40]],
	"0 DE1": ["Emeka Yarrow", 1, [66, 86, 73, 81, 76, 30, 30, 40, 40, 81, 36, 30, 30, 83, 30, 30, 35, 40, 88]],
	"0 DE2": ["Theo Radcliffe", 2, [65, 85, 73, 82, 75, 30, 30, 40, 40, 82, 37, 30, 30, 87, 30, 30, 32, 40, 86]],
	"0 DT1": ["Jonah Mbeki", 1, [57, 74, 57, 91, 75, 30, 30, 40, 40, 82, 24, 30, 30, 80, 30, 30, 26, 40, 79]],
	"0 DT2": ["Tariq Underhill", 1, [62, 79, 57, 89, 75, 30, 30, 40, 40, 84, 23, 30, 30, 79, 30, 30, 27, 40, 78]],
	"0 FS": ["Kai Yarrow", 3, [91, 88, 87, 67, 86, 30, 30, 64, 40, 78, 81, 30, 30, 45, 30, 30, 81, 40, 40]],
	"0 H": ["Wyatt Dunmore", 2, [89, 94, 91, 54, 79, 30, 30, 84, 69, 40, 30, 30, 47, 30, 30, 30, 30, 89, 40]],
	"0 K": ["Jonah Dunmore", 1, [63, 61, 59, 49, 77, 30, 30, 40, 40, 40, 30, 30, 30, 30, 88, 88, 30, 40, 40]],
	"0 LG": ["Elias Marlowe", 2, [57, 63, 54, 91, 79, 30, 30, 40, 40, 40, 30, 85, 82, 30, 30, 30, 30, 40, 81]],
	"0 LT": ["Russ Lindqvist", 1, [56, 65, 53, 87, 80, 30, 30, 40, 40, 40, 30, 85, 82, 30, 30, 30, 30, 40, 79]],
	"0 MLB": ["Dale Bellweather", 2, [76, 91, 75, 80, 79, 30, 30, 55, 40, 87, 63, 30, 30, 72, 30, 30, 69, 40, 40]],
	"0 QB": ["Darnell Quintero", 1, [74, 82, 75, 60, 83, 88, 90, 40, 49, 40, 30, 30, 30, 30, 30, 30, 30, 40, 40]],
	"0 RB": ["Felix Rourke", 3, [86, 95, 93, 76, 81, 30, 30, 75, 87, 40, 30, 57, 52, 30, 30, 30, 30, 78, 40]],
	"0 RG": ["Desmond Okafor", 3, [54, 63, 59, 90, 80, 30, 30, 40, 40, 40, 30, 82, 86, 30, 30, 30, 30, 40, 82]],
	"0 RT": ["Andre Lindqvist", 1, [56, 68, 56, 88, 77, 30, 30, 40, 40, 40, 30, 82, 88, 30, 30, 30, 30, 40, 79]],
	"0 SLB": ["Mateo Vandermeer", 0, [79, 89, 75, 80, 85, 30, 30, 56, 40, 88, 63, 30, 30, 70, 30, 30, 71, 40, 40]],
	"0 SS": ["Andre Oyelaran", 0, [88, 87, 87, 68, 82, 30, 30, 63, 40, 75, 80, 30, 30, 42, 30, 30, 85, 40, 40]],
	"0 WLB": ["Emeka Zielinski", 2, [79, 92, 80, 77, 81, 30, 30, 52, 40, 89, 66, 30, 30, 74, 30, 30, 72, 40, 40]],
	"0 X": ["Russ Greaves", 1, [93, 91, 88, 59, 80, 30, 30, 89, 63, 40, 30, 30, 51, 30, 30, 30, 30, 86, 40]],
	"0 Y": ["Elias Cardoza", 0, [77, 84, 78, 80, 77, 30, 30, 86, 75, 40, 30, 69, 71, 30, 30, 30, 30, 79, 40]],
	"0 Z": ["Luis Bellweather", 1, [90, 88, 90, 62, 84, 30, 30, 92, 69, 40, 30, 30, 48, 30, 30, 30, 30, 90, 40]],
	"1 C": ["Cody Brightwater", 2, [54, 66, 58, 89, 77, 30, 30, 40, 40, 40, 30, 86, 88, 30, 30, 30, 30, 40, 81]],
	"1 CB1": ["Pete Vasquez", 3, [89, 89, 88, 58, 82, 30, 30, 66, 40, 68, 84, 30, 30, 41, 30, 30, 83, 40, 40]],
	"1 CB2": ["Owen Mbeki", 2, [95, 92, 90, 57, 83, 30, 30, 66, 40, 63, 89, 30, 30, 37, 30, 30, 87, 40, 40]],
	"1 DE1": ["Tariq Lindqvist", 1, [63, 89, 75, 82, 76, 30, 30, 40, 40, 77, 35, 30, 30, 83, 30, 30, 32, 40, 84]],
	"1 DE2": ["Sione Dunmore", 0, [67, 83, 71, 84, 75, 30, 30, 40, 40, 82, 34, 30, 30, 83, 30, 30, 38, 40, 82]],
	"1 DT1": ["Felix Quintero", 1, [62, 76, 62, 91, 76, 30, 30, 40, 40, 81, 22, 30, 30, 83, 30, 30, 24, 40, 76]],
	"1 DT2": ["Jalen Marlowe", 3, [62, 76, 59, 95, 81, 30, 30, 40, 40, 84, 23, 30, 30, 80, 30, 30, 27, 40, 81]],
	"1 FS": ["Pete Radcliffe", 1, [88, 88, 81, 69, 83, 30, 30, 64, 40, 79, 83, 30, 30, 45, 30, 30, 80, 40, 40]],
	"1 H": ["Cody Fonoti", 1, [92, 90, 96, 57, 81, 30, 30, 88, 67, 40, 30, 30, 43, 30, 30, 30, 30, 88, 40]],
	"1 K": ["Marcus Whitlock", 0, [63, 62, 64, 50, 76, 30, 30, 40, 40, 40, 30, 30, 30, 30, 87, 88, 30, 40, 40]],
	"1 LG": ["Jonah Halloran", 0, [56, 69, 58, 92, 82, 30, 30, 40, 40, 40, 30, 88, 85, 30, 30, 30, 30, 40, 85]],
	"1 LT": ["Wyatt Oyelaran", 3, [53, 67, 55, 90, 82, 30, 30, 40, 40, 40, 30, 85, 83, 30, 30, 30, 30, 40, 80]],
	"1 MLB": ["Russ Okafor", 3, [80, 90, 74, 80, 85, 30, 30, 57, 40, 84, 65, 30, 30, 72, 30, 30, 73, 40, 40]],
	"1 QB": ["Theo Whitlock", 0, [73, 78, 76, 61, 89, 88, 89, 40, 55, 40, 30, 30, 30, 30, 30, 30, 30, 40, 40]],
	"1 RB": ["Hiro Ashby", 3, [87, 92, 90, 76, 82, 30, 30, 69, 87, 40, 30, 55, 50, 30, 30, 30, 30, 78, 40]],
	"1 RG": ["Jonah Quintero", 3, [55, 68, 57, 92, 83, 30, 30, 40, 40, 40, 30, 84, 83, 30, 30, 30, 30, 40, 80]],
	"1 RT": ["Pete Thackeray", 1, [53, 68, 53, 88, 78, 30, 30, 40, 40, 40, 30, 86, 82, 30, 30, 30, 30, 40, 85]],
	"1 SLB": ["Kai Castellan", 1, [80, 92, 79, 81, 83, 30, 30, 53, 40, 84, 64, 30, 30, 70, 30, 30, 69, 40, 40]],
	"1 SS": ["Kofi Brightwater", 1, [87, 87, 84, 67, 83, 30, 30, 67, 40, 77, 83, 30, 30, 45, 30, 30, 80, 40, 40]],
	"1 WLB": ["Elias Tanaka", 1, [74, 89, 76, 83, 84, 30, 30, 54, 40, 83, 65, 30, 30, 69, 30, 30, 72, 40, 40]],
	"1 X": ["Ravi Tanaka", 3, [90, 93, 90, 58, 79, 30, 30, 92, 66, 40, 30, 30, 53, 30, 30, 30, 30, 89, 40]],
	"1 Y": ["Felix Radcliffe", 0, [79, 83, 76, 83, 81, 30, 30, 82, 76, 40, 30, 68, 77, 30, 30, 30, 30, 82, 40]],
	"1 Z": ["Nico Mbeki", 1, [94, 90, 87, 59, 79, 30, 30, 90, 67, 40, 30, 30, 53, 30, 30, 30, 30, 87, 40]],
}
## Other seeds, as [the state the stream was left in, one number for everybody made].
const SEEDED_TEAMS := {
	2: ["-8871963567140809246", 165948964],
	3: ["2672589501447823591", 25616322],
	7: ["-6489430445326299909", 924104560],
	100: ["-214395995550867928", 969271289],
	20240911: ["8695933555535456035", 172634600],
}
## Franchise players: "seed rookies" -> [the state the stream was left in, one number for everybody made].
const SEEDED_POOLS := {
	"1 false": ["-6667538398568247156", 187633309, 477],
	"1 true": ["-744840873337607671", 911032853, 477],
	"33 false": ["2303220380162059880", 13564017, 477],
	"33 true": ["-617431394570839895", 146168365, 477],
	"5 false": ["6848502025057396993", 61485673, 477],
	"5 true": ["3882771329935626205", 287644098, 477],
}


## One number for a list of whole numbers and names, to compare two lists by.
func _tally(values: Array) -> int:
	var h := 7
	for v: Variant in values:
		if v is String:
			for i in (v as String).length():
				h = (h * 31 + (v as String).unicode_at(i)) % 1000000007
		else:
			h = (h * 31 + int(v)) % 1000000007
	return h


## The ratings of `p` from number `from` up to `to`, in the order they are saved.
func _rated(p: PlayerData, from: int = 0, to: int = PlayerData.RATINGS.size()) -> Array[int]:
	var out: Array[int] = []
	for i in range(from, to):
		out.append(int(p.get(PlayerData.RATINGS[i])))
	return out


## A player at `pos` with every rating older leagues had at `all`, but for
## those in `own`.
func _plain(pos: String, all: int, own: Dictionary = {}) -> PlayerData:
	var p := PlayerData.new()
	p.pos = pos
	for i in 19:
		p.set(PlayerData.RATINGS[i], all)
	for key: String in own:
		p.set(key, own[key])
	return p


## The lowest and highest `key` comes out for a man like `p`, over forty
## different streams.
func _span(p: PlayerData, key: String) -> Vector2i:
	var span := Vector2i(999, -999)
	for s in 40:
		var q := PlayerData.from_dict(p.to_dict())
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		Ratings.derive_defense(q, rng)
		span = Vector2i(mini(span.x, int(q.get(key))), maxi(span.y, int(q.get(key))))
	return span


## What the saved league in tests/fixtures is given for defensive skills: one
## number for all of them (see `_tally`).
const V3_FIXTURE_SKILLS := 323124942


## Takes away a league a test has saved, and every copy kept beside it.
func _remove_league(path: String) -> void:
	if path == "":
		return
	var dir := path.get_base_dir()
	for name: String in DirAccess.get_files_at(dir):
		if name == path.get_file() or name.begins_with(path.get_file() + "."):
			DirAccess.remove_absolute(dir.path_join(name))


## The league as a build from before the defensive skills would write it out
## after opening it: that build reads the ratings it knows and saves those,
## and lets nobody's potential be below the overall it works out for him.
func _as_version_3(f: Franchise) -> String:
	var d := f.to_dict()
	d["version"] = 3
	for pd: Dictionary in d["players"]:
		pd["r"] = (pd["r"] as Array).slice(0, 19)
		pd["pot"] = maxi(int(pd["pot"]), Ratings.overall_v3(PlayerData.from_dict(pd)))
	return JSON.stringify(d)


func _write_text(path: String, text: String) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()


## id -> [overall, potential] for everybody in a league.
func _ceilings(f: Franchise) -> Dictionary:
	var out := {}
	for p: PlayerData in Maker.everybody(f):
		out[p.id] = [p.ovr, p.potential]
	return out


func test_weights_sum_to_one() -> void:
	_ok(PlayerData.RATINGS.slice(0, 19) == [
		"speed", "accel", "agility", "strength", "awareness", "throw_power", "throw_acc",
		"catching", "break_tackle", "tackle", "man_coverage", "pass_block", "run_block", "pass_rush",
		"kick_power", "kick_acc", "zone_coverage", "route_running", "footwork",
	], "the first nineteen ratings are saved where they always were")
	_ok(PlayerData.RATINGS.slice(19) == ["block_shed", "power_move", "finesse_move", "hit_power", "pursuit", "play_recognition", "press", "ball_skills"]
		and PlayerData.RATINGS.slice(19) == Ratings.DEFENSE, "and the eight defensive skills after them, in their order")
	var fresh := PlayerData.new()
	var blank := {"block_shed": 40, "power_move": 30, "finesse_move": 30, "hit_power": 40, "pursuit": 50, "play_recognition": 50, "press": 30, "ball_skills": 40}
	for key: String in blank:
		_ok(int(fresh.get(key)) == int(blank[key]), "a man nobody has rated has %d for %s" % [blank[key], key])
	for pos: String in Ratings.POSITIONS:
		for w: Dictionary in [Ratings.WEIGHTS[pos], Ratings.weights_v3(pos)]:
			var total := 0.0
			for key: String in w:
				_ok(key in PlayerData.RATINGS and float(w[key]) > 0.0, "%s: %s is a rating that counts" % [pos, key])
				total += float(w[key])
			_near(total, 1.0, "%s: what counts adds up to 1" % pos, 1e-9)
		if not Ratings.WEIGHTS_V3.has(pos):
			_ok(Ratings.weights_v3(pos) == Ratings.WEIGHTS[pos] and not Ratings.DEF_FROM.has(pos), "%s is judged as it always was" % pos)
	_ok(Ratings.WEIGHTS_V3.keys() == ["DE", "DT", "LB", "CB", "S"] and Ratings.DEF_FROM.keys() == Ratings.WEIGHTS_V3.keys()
		and Ratings.DEF_SWING.keys() == Ratings.WEIGHTS_V3.keys() and Ratings.TRAILS.keys() == Ratings.WEIGHTS_V3.keys(), "the five defensive positions changed")
	# Each defensive position is what it was, with shares handed to the new skills.
	for pos: String in Ratings.WEIGHTS_V3:
		var now: Dictionary = Ratings.WEIGHTS[pos]
		var want: Dictionary = (Ratings.WEIGHTS_V3[pos] as Dictionary).duplicate()
		var from: Dictionary = Ratings.DEF_FROM[pos]
		for key: String in from:
			_ok(key in Ratings.DEFENSE and not want.has(key), "%s: %s is one of the new skills" % [pos, key])
			var gave := 0.0
			for old: String in from[key]:
				_ok(want.has(old), "%s: %s takes its share from a rating that counted (%s)" % [pos, key, old])
				want[old] = float(want.get(old, 0.0)) - float(from[key][old])
				gave += float(from[key][old])
			want[key] = gave
		var off := 0
		for key: String in want:
			off += int(absf(float(want[key]) - float(now.get(key, 0.0))) > 1e-9 or (float(want[key]) < 1e-9) == now.has(key))
		for key: String in now:
			off += int(not want.has(key))
		_ok(off == 0, "%s: what counts now is what counted before, less what each skill was given" % pos)
		for key: String in Ratings.DEFENSE:
			_ok(now.has(key) == from.has(key), "%s: %s counts only if something gave it a share" % [pos, key])
		for pair: Array in Ratings.DEF_SWING[pos]:
			_ok(from.has(pair[0]) and from.has(pair[1]) and absf(float(now[pair[0]]) - float(now[pair[1]])) < 1e-9 and int(pair[2]) > 0,
				"%s: %s and %s count the same, so pulling them apart leaves the overall alone" % [pos, pair[0], pair[1]])
		_ok((Ratings.DEF_SWING[pos] as Array).size() <= Ratings.SWINGS, "%s: no more pairs than anybody draws for" % pos)
		for key: String in Ratings.TRAILS[pos]:
			_ok(key in PlayerData.RATINGS and not now.has(key), "%s: %s trails along without counting" % [pos, key])
		# A skill can only follow ratings that still move.
		for key: String in from:
			for old: String in from[key]:
				_ok(now.has(old) or old in Ratings.TRAILS[pos], "%s: %s still gets better and worse, for %s to follow" % [pos, old, key])
	# Every rating can be named on a screen, and no two alike.
	var short := {}
	var long := {}
	for key: String in PlayerData.RATINGS:
		_ok(String(Ratings.SHORT.get(key, "")).length() == 3 and String(Ratings.NAMES.get(key, "")).length() > 3, "%s has a label and a name" % key)
		short[Ratings.SHORT.get(key, "")] = true
		long[Ratings.NAMES.get(key, "")] = true
	_ok(short.size() == PlayerData.RATINGS.size() and long.size() == PlayerData.RATINGS.size() and Ratings.SHORT.size() == short.size() and Ratings.NAMES.size() == long.size(), "and no two are alike")
	_ok(Ratings.DEFENSE.map(func(key: String) -> String: return Ratings.SHORT[key]) == ["SHD", "PWM", "FNM", "HIT", "PUR", "REC", "PRE", "BSK"], "the defensive skills are SHD, PWM, FNM, HIT, PUR, REC, PRE and BSK")
	for key: String in RatingsOverlay.SHORT:
		_ok(Ratings.SHORT.get(key) == RatingsOverlay.SHORT[key], "%s is called the same before the snap as anywhere else" % key)
	# A file from before the skills loads, and leaves them to be worked out.
	var old := PlayerData.new()
	for i in 19:
		old.set(PlayerData.RATINGS[i], 60 + i)
	var d := old.to_dict()
	_ok((d["r"] as Array).size() == 27, "a player is saved with all twenty-seven")
	for length: int in [19, 16, 0]:
		var cut := d.duplicate()
		cut["r"] = (d["r"] as Array).slice(0, length)
		var back := PlayerData.from_dict(cut)
		_ok(_rated(back, 0, length) == _rated(old, 0, length) and _rated(back, 19) == _rated(fresh, 19), "a player saved with %d ratings loads, the rest left as they come" % length)
	old.press = 77
	_ok(_rated(PlayerData.from_dict(old.to_dict())) == _rated(old), "and one saved with them all comes back with them all")


func test_new_ratings_follow_the_old() -> void:
	# [position, skill, what makes a man good at it, how far apart good and bad must be]
	var cases := [
		["DT", "block_shed", ["tackle", "strength"], 25], ["DE", "block_shed", ["strength", "tackle", "pass_rush"], 30],
		["LB", "block_shed", ["tackle", "strength"], 30], ["CB", "block_shed", ["tackle", "strength", "pass_rush"], 25],
		["DE", "power_move", ["strength", "pass_rush"], 25], ["DT", "power_move", ["strength", "pass_rush"], 30],
		["LB", "power_move", ["strength", "pass_rush"], 25],
		["DE", "finesse_move", ["footwork", "pass_rush"], 25], ["DT", "finesse_move", ["footwork", "pass_rush"], 30],
		["LB", "finesse_move", ["agility", "pass_rush"], 25],
		["LB", "hit_power", ["strength", "tackle"], 30], ["S", "hit_power", ["tackle"], 30], ["DE", "hit_power", ["tackle", "strength"], 25],
		["LB", "pursuit", ["tackle", "awareness", "speed"], 25], ["DE", "pursuit", ["accel", "awareness"], 25],
		["S", "pursuit", ["tackle", "speed"], 30], ["CB", "pursuit", ["accel", "awareness"], 25],
		["LB", "play_recognition", ["awareness"], 30], ["CB", "play_recognition", ["awareness"], 35], ["QB", "play_recognition", ["awareness"], 30],
		["CB", "press", ["man_coverage", "agility"], 30], ["S", "press", ["man_coverage", "strength"], 25],
		["CB", "ball_skills", ["catching", "zone_coverage"], 30], ["S", "ball_skills", ["catching", "zone_coverage"], 30],
		["LB", "ball_skills", ["catching", "man_coverage"], 25],
	]
	var seen := {}
	for c: Array in cases:
		var good := {}
		var poor := {}
		for key: String in c[2]:
			good[key] = 95
			poor[key] = 55
		var high := _span(_plain(c[0], 70, good), c[1])
		var low := _span(_plain(c[0], 70, poor), c[1])
		_ok(high.x >= low.y + int(c[3]), "%s: %s follows %s (%d-%d with them at 95, %d-%d at 55)" % [c[0], c[1], c[2], high.x, high.y, low.x, low.y])
		seen[c[1]] = true
	_ok(seen.size() == Ratings.DEFENSE.size(), "that is every one of the eight")
	# The kind of rusher he is shows in the two rush skills.
	var quick := _plain("DE", 70, {"footwork": 95, "pass_rush": 80, "strength": 60})
	var strong := _plain("DE", 70, {"footwork": 60, "pass_rush": 80, "strength": 95})
	var kinds := {}
	for s in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var a := PlayerData.from_dict(quick.to_dict())
		Ratings.derive_defense(a, rng)
		rng.seed = s
		var b := PlayerData.from_dict(strong.to_dict())
		Ratings.derive_defense(b, rng)
		_ok(a.finesse_move > a.power_move + 5 and b.power_move > b.finesse_move + 5, "a quick end rushes with finesse and a strong one with power (%d/%d, %d/%d)" % [a.finesse_move, a.power_move, b.power_move, b.finesse_move])
		var even := _plain("DE", 70)
		rng.seed = s
		Ratings.derive_defense(even, rng)
		_ok(even.power_move + even.finesse_move == 140 and even.play_recognition + even.pursuit == 140, "what one of a pair gains the other loses")
		_ok(absi(even.power_move - 70) <= 6 and absi(even.pursuit - 70) <= 4, "and never by more than the most they can be pulled apart")
		kinds[even.power_move] = true
	_ok(kinds.size() >= 7, "two ends with the same ratings are not the same rusher (%d kinds in 40)" % kinds.size())
	# Whoever he is, his overall is within a point of what it was, every skill
	# is a rating, and the stream is left where it would be for anybody else.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var worst := 0
	var moved := 0
	var out := 0
	var states := {}
	for i in 4000:
		var pos: String = ["DE", "DT", "LB", "CB", "S", "QB", "WR", "OT", "K"][i % 9]
		var p := PlayerData.new()
		p.pos = pos
		for k in 19:
			# One man in five is at the very top or bottom of something.
			var v := rng.randi_range(20, 99)
			if rng.randi() % 5 == 0:
				v = 99 if rng.randi() % 2 == 0 else 20
			p.set(PlayerData.RATINGS[k], v)
		var before := Ratings.overall_v3(p)
		var was := _rated(p, 0, 19)
		var own := RandomNumberGenerator.new()
		own.seed = i % 3
		Ratings.derive_defense(p, own)
		states["%d %d" % [i % 3, own.state]] = true
		worst = maxi(worst, absi(Ratings.overall(p) - before))
		moved += int(Ratings.overall(p) != before)
		out += int(_rated(p, 0, 19) != was)
		for v: int in _rated(p, 19):
			out += int(v < 20 or v > 99)
	_ok(worst == 1 and moved < 400, "nobody's overall moves by more than a point, and few move at all (%d of 4000, by %d at most)" % [moved, worst])
	_ok(out == 0, "every skill is from 20 to 99, and no older rating is touched (%d)" % out)
	_ok(states.size() == 3, "the same number of draws whatever he plays and however good he is (%d)" % states.size())
	# A place on the field is judged as its position.
	var by_role := _plain("DE1", 70, {"footwork": 95, "pass_rush": 95})
	var by_pos := _plain("DE", 70, {"footwork": 95, "pass_rush": 95})
	var elsewhere := _plain("WR", 70, {"footwork": 95, "pass_rush": 95})
	for p: PlayerData in [by_role, by_pos, elsewhere]:
		rng.seed = 3
		Ratings.derive_defense(p, rng, "LB" if p == elsewhere else "")
	_ok(_rated(by_role, 19) == _rated(by_pos, 19), "DE1 is worked out as an end")
	rng.seed = 3
	var as_backer := _plain("LB", 70, {"footwork": 95, "pass_rush": 95})
	Ratings.derive_defense(as_backer, rng)
	_ok(_rated(elsewhere, 19) == _rated(as_backer, 19) and _rated(elsewhere, 19) != _rated(by_pos, 19), "and anybody can be worked out as a linebacker")
	# A saved player's skills depend on who he is and nothing else.
	_ok(Ratings.stream_seed([12, "Jalen Ashby", "defense"]) == 1432879711 and Ratings.stream_seed([7, "Zoë Núñez", "defense"]) == 3698236035
		and Ratings.stream_seed([]) == 2166136261, "the stream a man's skills come from starts at the same place on every machine")
	var one := _plain("S", 64, {"tackle": 81, "speed": 90})
	one.id = 12
	one.full_name = "Jalen Ashby"
	var two := PlayerData.from_dict(one.to_dict())
	var other := PlayerData.from_dict(one.to_dict())
	other.id = 13
	Ratings.update_defense(one)
	Ratings.update_defense(two)
	Ratings.update_defense(two)
	Ratings.update_defense(other)
	_ok(_rated(one) == _rated(two), "working a man's skills out twice gives the same skills")
	_ok(_rated(one, 19) == [79, 62, 63, 81, 86, 66, 63, 62] and _rated(other, 19) != _rated(one, 19), "which are his own (%s)" % [_rated(one, 19)])
	# A league saved without them, whatever version it says it is, gets them.
	var f := Franchise.create("Short", 4, 71)
	_ok(f.begin_fantasy_draft(), "a league to cut short")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(f.to_dict()))
	_ok(int(saved["version"]) == 4, "a league is saved as version 4")
	var mine := {}
	for p: PlayerData in f.draft.pool:
		mine[p.id] = p
	var whole := Franchise.from_dict(saved)
	var lost := 0
	for p: PlayerData in whole.draft.pool:
		var was: PlayerData = mine[p.id]
		lost += int(_rated(p) != _rated(was) or p.potential != was.potential or p.ovr != was.ovr)
	_ok(lost == 0 and whole.draft.pool.size() == mine.size() and mine.size() > 200, "and comes back with the skills it was saved with (%d do not)" % lost)
	for pd: Dictionary in saved["players"]:
		pd["r"] = (pd["r"] as Array).slice(0, 19)
	var mended := Franchise.from_dict(saved)
	var wrong := 0
	for p: PlayerData in mended.draft.pool:
		var was: PlayerData = mine[p.id]
		var want := PlayerData.from_dict(was.to_dict())
		Ratings.update_defense(want)
		wrong += int(_rated(p) != _rated(want) or absi(p.ovr - was.ovr) > 2 or p.potential < p.ovr or absi(p.potential - p.ovr - (was.potential - was.ovr)) > 1)
	_ok(wrong == 0 and mended.draft.pool.size() == mine.size(), "one that has lost them has them worked out again, and keeps the room he had to grow (%d wrong)" % wrong)


func test_seeded_teams_unchanged() -> void:
	for seed_value: int in [1] + SEEDED_TEAMS.keys():
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var both := Teams.both(rng)
		var rows := {}
		for i in 2:
			for role: String in both[i].roster:
				rows["%d %s" % [i, role]] = both[i].roster[role]
		var keys := rows.keys()
		keys.sort()
		var all: Array = []
		var out := 0
		for key: String in keys:
			var d: PlayerData = rows[key]
			all.append_array([key, d.full_name, d.skin])
			all.append_array(_rated(d, 0, 19))
			for v: int in _rated(d, 19):
				out += int(v < 20 or v > 99)
			# A starter is as good as he was, to the point.
			var pos: String = Ratings.ROLE_POS[d.pos]
			out += int(absi(Ratings.overall(d, pos) - Ratings.overall_v3(d, pos)) > 1)
			if seed_value == 1:
				var was: Array = SEED_ONE_TEAMS.get(key, ["", -1, []])
				_ok(d.full_name == was[0] and d.skin == was[1] and _rated(d, 0, 19) == was[2], "seed 1, %s: %s is the man he always was" % [key, d.full_name])
		_ok(keys.size() == 46 and out == 0, "seed %d: 46 players, each with his defensive skills and within a point of his old overall (%d are not)" % [seed_value, out])
		if seed_value == 1:
			_ok(keys.size() == SEED_ONE_TEAMS.size() and str(rng.state) == SEED_ONE_STATE, "seed 1 leaves the stream where it always did")
		else:
			_ok(_tally(all) == int(SEEDED_TEAMS[seed_value][1]), "seed %d makes the players it always made (%d)" % [seed_value, _tally(all)])
			_ok(str(rng.state) == String(SEEDED_TEAMS[seed_value][0]), "seed %d leaves the stream where it always did" % seed_value)
	# The skills a seed gives are the same every time.
	var first := RandomNumberGenerator.new()
	first.seed = 1
	var second := RandomNumberGenerator.new()
	second.seed = 1
	var a := Teams.both(first)
	var b := Teams.both(second)
	var differ := 0
	var ends := {}
	for i in 2:
		for role: String in a[i].roster:
			differ += int(_rated(a[i].roster[role]) != _rated(b[i].roster[role]))
			if role in ["DE1", "DE2"]:
				ends[(a[i].roster[role] as PlayerData).power_move - (a[i].roster[role] as PlayerData).finesse_move] = true
	_ok(differ == 0, "a seed gives the same skills every time")
	_ok(ends.size() >= 3, "and its four ends are not all the same kind of rusher (%s)" % [ends.keys()])
	# Franchise players: the same men, with the same older ratings, from the
	# same number of draws; only the overall can be a point off.
	for key: String in SEEDED_POOLS:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(key.get_slice(" ", 0))
		var pool := PlayerGen.pool(8, 1.12, key.get_slice(" ", 1) == "true", rng)
		var all: Array = []
		var off := 0
		var moved := 0
		for d: PlayerData in pool:
			all.append_array([d.full_name, d.pos, d.age])
			all.append_array(_rated(d, 0, 19))
			off += int(absi(d.ovr - Ratings.overall_v3(d)) > 1 or d.ovr != Ratings.overall(d) or d.potential < d.ovr)
			moved += int(d.ovr != Ratings.overall_v3(d))
		_ok(pool.size() == int(SEEDED_POOLS[key][2]) and _tally(all) == int(SEEDED_POOLS[key][1]), "pool %s: the players it always made (%d)" % [key, _tally(all)])
		_ok(str(rng.state) == String(SEEDED_POOLS[key][0]), "pool %s leaves the stream where it always did" % key)
		_ok(off == 0 and moved < pool.size() / 20, "pool %s: every overall is within a point of what it was, and few moved (%d of %d)" % [key, moved, pool.size()])


func test_shift_response_held() -> void:
	# Every push the game gives a player: growing (1.25 a point), and the
	# small steps either way of his later years.
	var pushes := [1.25, 2.5, 3.75, 5.0, 6.25, 1.0, -1.0, -2.0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for pos: String in Ratings.POSITIONS:
		var same := 0
		var near := 0
		var far := 0
		var now := 0.0
		var then := 0.0
		var n := 240
		for i in n:
			var a := PlayerGen.make(pos, 50 + i % 30, 25, 0, rng)
			var b := PlayerData.from_dict(a.to_dict())
			var a0 := a.ovr
			var b0 := Ratings.overall_v3(b)
			var alike := true
			var close := true
			for year in 10:
				# Four years of growing, then six of small steps.
				var amount: float = pushes[rng.randi() % 5] if year < 4 else pushes[5 + rng.randi() % 3]
				Ratings.shift(a, amount)
				Ratings.shift_v3(b, amount)
				alike = alike and _rated(a, 0, 19) == _rated(b, 0, 19)
				close = close and absi(a.ovr - Ratings.overall_v3(b)) <= 1 and a.ovr == Ratings.overall(a)
				far += int(absi(a.ovr - Ratings.overall_v3(b)) > 2)
			same += int(alike)
			near += int(close)
			now += float(a.ovr - a0)
			then += float(Ratings.overall_v3(b) - b0)
		_ok(same == n, "%s: the ratings he always had move as they always did (%d of %d)" % [pos, same, n])
		_ok(near == n and far == 0, "%s: ten years on his overall is still within a point of what it would have been (%d of %d)" % [pos, near, n])
		_near(now / n, then / n, "%s: he gets better and worse as fast as he did" % pos, 0.05)
	# The years after 29, when his legs go as well: the skills that came
	# from them go with them, so he declines as fast as he always did.
	for pos: String in Ratings.DEF_FROM:
		var same := 0
		var near := 0
		var before := 0.0
		var after := 0.0
		var n := 240
		for i in n:
			var a := PlayerGen.make(pos, 60 + i % 30, 30, 0, rng)
			var b := PlayerData.from_dict(a.to_dict())
			var dice := RandomNumberGenerator.new()
			var twin := RandomNumberGenerator.new()
			dice.seed = 7000 + i
			twin.seed = 7000 + i
			var alike := true
			var close := true
			before += float(a.ovr - Ratings.overall_v3(b))
			for year in 8:
				Offseason.age_player(a, dice)
				_age_as_before(b, twin)
				alike = alike and a.age == b.age and _rated(a, 0, 19) == _rated(b, 0, 19) and dice.state == twin.state
				close = close and absi(a.ovr - Ratings.overall_v3(b)) <= 1 and a.ovr == Ratings.overall(a) and a.potential == a.ovr
			same += int(alike)
			near += int(close)
			after += float(a.ovr - Ratings.overall_v3(b))
		_ok(same == n, "%s: past 29 the ratings he always had go as they always went (%d of %d)" % [pos, same, n])
		_ok(near == n, "%s: and every year his overall is within a point of what it would have been (%d of %d)" % [pos, near, n])
		_near(after / n, before / n, "%s: eight years on he is no better off than he was for having the new skills" % pos, 0.1)
	# One man, by hand: a corner who presses six better than his man coverage
	# and agility say, in a year that costs him two points of agility or more.
	var years := RandomNumberGenerator.new()
	years.seed = 3
	var corner: PlayerData = null
	for attempt in 40:
		corner = _plain("CB", 80, {"press": 86, "ball_skills": 80, "play_recognition": 80})
		corner.age = 36
		Offseason.age_player(corner, years)
		if corner.agility <= 77:
			break
	var over: int = corner.press - (corner.man_coverage + corner.agility + 1) / 2
	_ok(corner.agility <= 77 and over == 6, "a corner who loses a step presses worse for it: he is still six above his man coverage and agility (%d over, pressing %d, covering %d, agility %d)" % [over, corner.press, corner.man_coverage, corner.agility])
	# The skills that do not count still follow him up and down.
	for pos: String in Ratings.TRAILS:
		var p := PlayerGen.make(pos, 70, 25, 0, rng)
		var was := {}
		for key: String in Ratings.TRAILS[pos]:
			was[key] = int(p.get(key))
		Ratings.shift(p, 5.0)
		for key: String in was:
			_ok(int(p.get(key)) == mini(int(was[key]) + 5, 99), "%s: %s goes up with him" % [pos, key])
		Ratings.shift(p, -8.0)
		for key: String in was:
			_ok(int(p.get(key)) == maxi(mini(int(was[key]) + 5, 99) - 8, 20), "%s: %s comes down with him" % [pos, key])
	# And the ones that count follow the ratings they came from.
	var end := _plain("DE", 70)
	end.power_move = 76
	end.finesse_move = 64
	end.block_shed = 70
	end.play_recognition = 70
	end.pursuit = 70
	Ratings.shift(end, 10.0)
	_ok(end.pass_rush == 80 and end.strength == 75 and end.footwork == 80, "a push of ten moves a skill ten and strength five")
	_ok(end.power_move == 84 and end.finesse_move == 74, "a power rusher is still one: six above his strength and pass rush, and six below on finesse (%d, %d)" % [end.power_move, end.finesse_move])
	_ok(end.block_shed == 78 and end.play_recognition == 80 and end.pursuit == 78, "and the rest follow theirs (%d, %d, %d)" % [end.block_shed, end.play_recognition, end.pursuit])


## A year past 29 as it went before a defender had his skills: his legs go,
## and then the ratings older leagues had. It draws what Offseason.age_player
## draws.
func _age_as_before(p: PlayerData, rng: RandomNumberGenerator) -> void:
	p.age += 1
	var years := p.age - 29
	for key: String in ["speed", "accel", "agility"]:
		p.set(key, clampi(int(p.get(key)) - rng.randi_range(0, mini(1 + years / 2, 3)), 20, 99))
	Ratings.hold_speed(p)
	Ratings.shift_v3(p, -float(rng.randi_range(0, 2)))


func test_newer_save_is_not_opened() -> void:
	var dir := OS.get_cache_dir().path_join("open_football_newer_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	var mine := Franchise.create("Mine", 4, 91)
	_ok(mine.begin_fantasy_draft(), "a league to save")
	mine.path = dir.path_join("mine.json")
	_ok(mine.save() and Franchise.saved_version(mine.path) == Franchise.VERSION, "it saves as this build's version")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mine.path))
	d["version"] = Franchise.VERSION + 1
	d["name"] = "Theirs"
	d["something_new"] = {"this build": "has never heard of it"}
	for pd: Dictionary in d["players"]:
		(pd["r"] as Array).append(50)
	var theirs := dir.path_join("theirs.json")
	var out := FileAccess.open(theirs, FileAccess.WRITE)
	out.store_string(JSON.stringify(d))
	out.close()
	var text := FileAccess.get_file_as_string(theirs)
	_ok(Franchise.saved_version(theirs) == Franchise.VERSION + 1 and Franchise.saved_version(dir.path_join("nobody.json")) == 0, "a file says which build saved it")
	_ok(Franchise.load_file(theirs) == null, "a league saved by a newer build is not opened")
	_ok(Franchise.load_file(mine.path) != null, "one saved by this build is")
	var saves := Franchise.list_saves(dir)
	_ok(saves.size() == 2, "both are in the list of saves (%d)" % saves.size())
	for s: Dictionary in saves:
		if String(s["path"]) == theirs:
			_ok(s["newer"] == true and s["status"] == "made by a newer version" and s["status"] == Franchise.NEWER and s["name"] == "Theirs",
				"the newer one says it was made by a newer version (%s)" % [s])
			_ok("%s     %s   ·   %s" % [s["name"], s["team"], s["status"]] == "Theirs        ·   made by a newer version", "and can be shown as a line like any other")
		else:
			_ok(s["newer"] == false and s["status"] != Franchise.NEWER and s["name"] == "Mine" and String(s["path"]) == mine.path, "the other is listed as it always was")
	_ok(FileAccess.get_file_as_string(theirs) == text, "listing and trying to open it leave the file alone")
	# Nothing this build has can be saved over it.
	var home := mine.path
	mine.path = theirs
	_ok(not mine.save() and not mine.save(), "a league is not saved over one from a newer build")
	_ok(FileAccess.get_file_as_string(theirs) == text, "which is left exactly as it was")
	mine.path = home
	_ok(mine.save(), "and it still saves where it belongs")
	var names := Array(DirAccess.get_files_at(dir))
	names.sort()
	_ok(names == ["mine.json", "theirs.json"], "no other file is left behind, and no copy is kept of a league this build saved %s" % [names])
	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)


## The saved league, opened by a build whose players have defensive skills:
## what each man is given, that it is always the same, and that the file the
## older build wrote is kept.
func test_v3_franchise_overalls() -> void:
	var raw := _fixture_json("franchise_v3.json")
	var table := _fixture_json("franchise_v3_overalls.json")
	var path := _fixture_copy("franchise_v3.json")
	if raw.is_empty() or table.is_empty() or path == "":
		_remove_league(path)
		return
	var kept := path + ".v3.bak"
	if FileAccess.file_exists(kept):
		DirAccess.remove_absolute(kept)
	var text := _fixture_text("franchise_v3.json")
	var bytes := FileAccess.get_file_as_bytes(_fixtures + "franchise_v3.json")
	var f := Franchise.load_file(path)
	_ok(f != null, "the saved league loads")
	if f == null:
		_remove_league(path)
		return
	var men := Maker.everybody(f)
	var first := _ceilings(f)
	var moved := {-1: 0, 0: 0, 1: 0}
	var far := 0
	var odd := 0
	var out := 0
	var changed := 0
	var topped := 0
	var skills: Array = []
	var by_id := {}
	for p: PlayerData in men:
		by_id[p.id] = p
		var was: Variant = table.get(str(p.id))
		if not (was is Dictionary and was.get("ovr") is float and was.get("potential") is float and was.get("r") is Array and (was["r"] as Array).size() == 19):
			far += 1
			continue
		var by := p.ovr - int(was["ovr"])
		if absi(by) > 1:
			far += 1
		else:
			moved[by] += 1
		odd += int(p.potential != mini(int(was["potential"]) + by, 99) or p.potential < p.ovr)
		topped += int(int(was["potential"]) == 99 and by > 0)
		for i in 19:
			changed += int(int(p.get(PlayerData.RATINGS[i])) != int(was["r"][i]))
		for v: int in _rated(p, 19):
			out += int(v < 1 or v > 99)
		skills.append(p.id)
		skills.append_array(_rated(p, 19))
	_ok(men.size() == 263 and men.size() == table.size(), "every player is there (%d of %d)" % [men.size(), table.size()])
	_ok(changed == 0, "none of the ratings they were saved with has changed (%d have)" % changed)
	_ok(far == 0 and moved[0] > 240, "no overall moves by more than a point, and most stay put %s" % moved)
	_ok(odd == 0, "a man's potential moves with his overall (%d do not)" % odd)
	_ok(topped > 0 and men.all(func(p: PlayerData) -> bool: return p.potential <= 99), "but not past 99: a man who could already be a 99 and is a point better still can (%d such)" % topped)
	_ok(out == 0, "every defensive skill is a rating from 1 to 99 (%d are not)" % out)
	# Before a league saved by an older build is opened by this one for good,
	# what its players are given is settled: this number never changes.
	_ok(_tally(skills) == V3_FIXTURE_SKILLS, "they are the skills this league has always been given (%d)" % _tally(skills))
	var again := Franchise.load_file(path)
	_ok(again != null and JSON.stringify(again.to_dict()) == JSON.stringify(f.to_dict()), "opening it twice gives the same league")
	var saved: Array = raw["players"] if raw.get("players") is Array else []
	saved = saved.duplicate()
	saved.reverse()
	var differ := 0
	for pd: Variant in saved:
		var q := PlayerData.from_dict(pd) if pd is Dictionary else PlayerData.new()
		Ratings.update_defense(q)
		differ += int(not by_id.has(q.id) or _rated(q) != _rated(by_id[q.id]))
	_ok(saved.size() == men.size() and differ == 0, "and so does working the players out last to first (%d differ)" % differ)
	_ok(FileAccess.get_file_as_bytes(path) == bytes and not FileAccess.file_exists(kept), "opening it writes nothing")
	# Saving keeps the older build's file to one side.
	var marked: PlayerData = men[0]
	marked.hit_power = 21 if marked.hit_power != 21 else 22
	_ok(f.save(), "it saves")
	_ok(FileAccess.file_exists(kept) and FileAccess.get_file_as_bytes(kept) == bytes, "the file the older build wrote is kept beside it, byte for byte")
	_ok(Franchise.saved_version(path) == 4 and Franchise.saved_version(kept) == 3, "and the league itself is now a version 4 file")
	var later := Franchise.load_file(path)
	_ok(later != null and JSON.stringify(later.to_dict()) == JSON.stringify(f.to_dict()), "it comes back as it was saved")
	if later != null:
		var back: PlayerData = Maker.everybody(later)[0]
		_ok(back.id == marked.id and back.hit_power == marked.hit_power, "with the skills in the file, not worked out again")
		later.name = "Renamed"
		_ok(later.save() and f.save(), "it saves again")
	_ok(FileAccess.get_file_as_bytes(kept) == bytes and not FileAccess.file_exists(kept + ".tmp") and not FileAccess.file_exists(path + ".tmp"), "the kept file is not written a second time")
	_ok(not FileAccess.file_exists(kept + "2"), "and no second copy is made of a league this build saved")
	# The older file put back is the league as it first was: it is opened as
	# it was the first time, and the copy of it already there will do.
	_write_text(path, text)
	var back_again := Franchise.load_file(path)
	_ok(back_again != null and _ceilings(back_again) == first and first.size() == men.size(), "put back, the older file opens as it did the first time")
	_ok(back_again != null and back_again.save() and FileAccess.get_file_as_bytes(kept) == bytes and not FileAccess.file_exists(kept + "2"), "and is not copied twice")
	# The league goes to the older build and comes back, twice. That build
	# writes down what this one made of every man and drops the skills it
	# has never heard of: nobody's overall or potential moves again for it,
	# but for a potential the older build itself lifted to its own overall.
	var settled := {}
	for p: PlayerData in men:
		settled[p.id] = [first[p.id][0], maxi(int(first[p.id][1]), Ratings.overall_v3(p))]
	var went := back_again
	var wrote := ""
	for trip in 2:
		if went == null:
			break
		wrote = _as_version_3(went)
		_write_text(path, wrote)
		_ok(Franchise.saved_version(path) == 3, "trip %d: the older build leaves a version 3 file" % (trip + 1))
		went = Franchise.load_file(path)
		_ok(went != null and _ceilings(went) == settled, "trip %d: every overall and potential is what it was when the league was first opened" % (trip + 1))
		var unlike := 0
		for p: PlayerData in (Maker.everybody(went) if went != null else []):
			unlike += int(not by_id.has(p.id) or _rated(p, 0, 19) != _rated(by_id[p.id], 0, 19) or (p.id != marked.id and _rated(p, 19) != _rated(by_id[p.id], 19)))
		_ok(unlike == 0, "trip %d: and every rating (%d differ)" % [trip + 1, unlike])
		_ok(went != null and went.save() and Franchise.saved_version(path) == 4, "trip %d: it is saved by this build again" % (trip + 1))
		_ok(FileAccess.get_file_as_bytes(kept) == bytes and FileAccess.get_file_as_string(kept + "2") == wrote and not FileAccess.file_exists(kept + "3"),
			"trip %d: the file the older build left is kept as well, the first copy is untouched, and the same file is never kept twice" % (trip + 1))
	# Even when what is at the copy's name is something else, it is left
	# alone, and the older file gets a copy of its own.
	_write_text(kept, "the first copy")
	_write_text(path, text)
	var third := Franchise.load_file(path)
	_ok(third != null and third.save() and Franchise.saved_version(path) == 4, "the older file can be opened and saved again")
	_ok(FileAccess.get_file_as_string(kept) == "the first copy" and FileAccess.get_file_as_string(kept + "2") == wrote, "and no copy that was kept before is written over")
	_ok(FileAccess.get_file_as_bytes(kept + "3") == bytes and not FileAccess.file_exists(kept + "4"), "the older file being kept beside them, byte for byte")
	_ok(third != null and third.save() and not FileAccess.file_exists(kept + "4"), "once")
	_remove_league(path)


## A league that is deleted takes the copies kept of it along, so that the
## next league saved under its name is not taken to have a copy already.
func test_deleting_a_league_takes_its_copies() -> void:
	var dir := OS.get_cache_dir().path_join("open_football_delete_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	var a := Franchise.create("League 1", 4, 91)
	_ok(a.begin_fantasy_draft(), "a league to save")
	var path := Franchise.free_path(dir, "League 1")
	var first := _as_version_3(a)
	_write_text(path, first)
	var opened := Franchise.load_file(path)
	_ok(path.get_file() == "league-1.json" and opened != null and opened.save(), "an older build's league is opened and saved by this one")
	var kept := path + ".v3.bak"
	_ok(FileAccess.get_file_as_string(kept) == first and Franchise.saved_version(path) == Franchise.VERSION, "which keeps a copy of it")
	# What else may be lying in the folder, of this league and of others.
	var others := ["league-1.json.txt", "league-1.jsonx.v3.bak", "league-10.json", "league-10.json.v3.bak", "league-1.json.v3.bakery", "league-1.json.vx.bak"]
	var its := ["league-1.json.tmp", "league-1.json.v3.bak2", "league-1.json.v2.bak", "league-1.json.v3.bak.tmp", "league-1.json.v3.bak2.tmp"]
	for name: String in others + its:
		_write_text(dir.path_join(name), "something")
	Franchise.remove_save(path)
	var left := Array(DirAccess.get_files_at(dir))
	left.sort()
	others.sort()
	_ok(left == others, "deleted, it is gone with every copy of it, and nothing else is %s" % [left])
	# Another older league that turns up under the same name is kept whole.
	a.name = "Another"
	var second := _as_version_3(a)
	_ok(Franchise.free_path(dir, "League 1") == path and second != first, "the name is free again")
	_write_text(path, second)
	opened = Franchise.load_file(path)
	_ok(opened != null and opened.name == "Another" and opened.save() and Franchise.saved_version(path) == Franchise.VERSION, "the next league there is opened and saved")
	_ok(FileAccess.get_file_as_string(kept) == second and not FileAccess.file_exists(kept + "2"), "and the copy beside it is a copy of that league")
	Franchise.remove_save(path)
	Franchise.remove_save(dir.path_join("nobody.json"))
	left = Array(DirAccess.get_files_at(dir))
	left.sort()
	_ok(left == others, "deleting it again leaves the folder as it was, as does deleting a league that is not there %s" % [left])
	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)


## Home and away come out even: nobody is at home more than a game more or
## less often than away, and two teams that meet twice each host once. Who
## plays whom, and when, is left as the dice had it.
func test_home_and_away_are_even() -> void:
	for n: int in [4, 7, 12, 21, 32]:
		var uneven := 0
		var turns := 0
		var unplayable := 0
		for s in 10:
			var f := Franchise.create("Even", n, s * 100 + n)
			f.make_schedule()
			unplayable += int(not ScheduleMaker.problems(f.schedule).is_empty())
			var lead := {}
			var games := {}
			var pairs := {}
			for week: Array in f.schedule:
				for g: Dictionary in week:
					var h := int(g["h"])
					var a := int(g["a"])
					lead[h] = int(lead.get(h, 0)) + 1
					lead[a] = int(lead.get(a, 0)) - 1
					games[h] = int(games.get(h, 0)) + 1
					games[a] = int(games.get(a, 0)) + 1
					var key := "%d %d" % [mini(h, a), maxi(h, a)]
					pairs[key] = int(pairs.get(key, 0)) + (1 if h < a else -1)
			for id: int in f.team_ids():
				uneven += int(absi(int(lead.get(id, 0))) > int(games.get(id, 0)) % 2 or int(games.get(id, 0)) < 2)
			for key: String in pairs:
				turns += int(absi(int(pairs[key])) > 1)
		_ok(uneven == 0 and unplayable == 0, "%d teams: everybody is at home as often as away, to the game (%d are not, in ten leagues)" % [n, uneven])
		_ok(turns == 0, "%d teams: teams that meet again take turns at home (%d pairs do not)" % [n, turns])
	# [teams, seed, where the dice were left, one number for who plays whom each week]
	for c: Array in [[32, 5, "-3623333180731738109", 925639063], [12, 5, "7638385090359926914", 786814625], [7, 5, "-8902623498689636758", 2108202]]:
		var f := Franchise.create("Even", c[0], c[1])
		f.make_schedule()
		var all: Array = []
		for week: Array in f.schedule:
			all.append(-1)
			for g: Dictionary in week:
				all.append_array([mini(g["h"], g["a"]), maxi(g["h"], g["a"])])
		_ok(str(f.rng.state) == c[2] and _tally(all) == c[3], "%d teams: the same games in the same weeks, from the same rolls of the dice (%d)" % [c[0], _tally(all)])
	# Four teams, two of them at home three times in four: 0 and 1 each host
	# 2 and 3, and the two pairs that meet twice take turns.
	var hosts := [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]], [[1, 0], [3, 2]]]
	ScheduleMaker._even_out(hosts, 4)
	var lead := [0, 0, 0, 0]
	var met := {}
	for week: Array in hosts:
		for p: Array in week:
			lead[p[0]] += 1
			lead[p[1]] -= 1
			var key := "%d %d" % [mini(p[0], p[1]), maxi(p[0], p[1])]
			met[key] = int(met.get(key, 0)) + (1 if p[0] < p[1] else -1)
	_ok(lead == [0, 0, 0, 0], "a lopsided list is evened out %s" % [hosts])
	_ok(met["0 1"] == 0 and met["2 3"] == 0 and met.size() == 6 and hosts.size() == 4, "with the pairs that meet twice still taking turns %s" % met)
	var same := 0
	for w in 4:
		for i in 2:
			var want: Array = [[[0, 1], [2, 3]], [[0, 2], [1, 3]], [[0, 3], [1, 2]], [[0, 1], [2, 3]]][w][i]
			same += int([mini(hosts[w][i][0], hosts[w][i][1]), maxi(hosts[w][i][0], hosts[w][i][1])] == want)
	_ok(same == 8, "and every game still in its week")
	# A list that is already even is left alone.
	var even := [[[0, 1], [2, 3]], [[1, 0], [3, 2]], [[2, 0], [3, 1]], [[0, 3], [1, 2]]]
	var before := even.duplicate(true)
	ScheduleMaker._even_out(even, 4)
	_ok(even == before, "an even list is left as it is")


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
		_ok(r.def_name == "Cover 3" and r.def_formation == "4-3 Base" and r.play_id == "singleback.inside_zone" and r.def_id == "4_3_base.cover_3", "seed %d: the call is written down" % s)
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
			# Tackled where he was met, that is only as far as the hit let
			# him fall: a back at that pace into a safety standing still.
			var rb: Player = g.off_by_role["RB"]
			var fs: Player = g.def_by_role["FS"]
			rb.vel = Vector3(0, 0, -7.0)
			fs.vel = Vector3.ZERO
			_near(r.yards_after_contact, TackleResolver.fall_forward(rb, fs), "seed %d: which is no more than he fell forward through the tackle (%.2f)" % [s, r.yards_after_contact], 0.01)
			_ok(r.yards_after_contact < 2.0, "seed %d: and that is not far" % s)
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
			boxes["%s|%s" % [d.id, name]] = inside
			g.queue_free()
	var seven: Array = boxes.get("4_3_base.cover_3|Inside Zone", [])
	_ok(_same_set(seven, ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]), "a 4-3 with its linebackers at home has seven in the box %s" % [seven])
	var light: Array = boxes.get("4_3_base.cover_2_man|Slants", [])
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


# ------------------------------------------------------------------ the shape of a call

## Everything a play holds, written out, to tell whether any of it changed.
func _all_of(play: Object) -> String:
	var out := ""
	for n: String in _fields(play):
		out += "%s=%s\n" % [n, var_to_str(play.get(n))]
	return out


## The names of everything a play keeps.
func _fields(play: Object) -> Array[String]:
	var out: Array[String] = []
	for prop: Dictionary in play.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append(prop["name"])
	return out


## Puts something other than what a new play starts with in every field:
## `fills` for the ones that hold more than a word or a number. A field the
## test does not know how to fill fails it, so a new one cannot be left out.
func _fill_in(play: Object, fills: Dictionary, what: String) -> void:
	var fresh: Object = (play.get_script() as GDScript).new()
	for n: String in _fields(play):
		var was: Variant = play.get(n)
		if fills.has(n):
			play.set(n, fills[n])
		elif was is String:
			play.set(n, "set_" + n)
		elif was is bool:
			play.set(n, not was)
		elif was is float:
			play.set(n, was + 1.5)
		elif was is int:
			play.set(n, was + 1)
		_ok(not _same_job(play.get(n), fresh.get(n)), "%s: the test fills in `%s`" % [what, n])


## Changes everything inside a value that can be changed in place.
func _scribble(v: Variant) -> void:
	if v is Dictionary:
		for k: Variant in v:
			_scribble(v[k])
		v["scribble"] = true
	elif v is Array:
		for item: Variant in v:
			_scribble(item)
		v.clear()


func _carries_every_field(play: Object, what: String) -> void:
	var names := _fields(play)
	var before := _all_of(play)
	var copy: Object = play.call("copy")
	for n: String in names:
		_ok(_same_job(copy.get(n), play.get(n)), "%s: a copy has its `%s`" % [what, n])
	var mirror: Object = play.call("mirrored")
	var back: Object = mirror.call("mirrored")
	for n: String in names:
		_ok(_same_job(back.get(n), play.get(n)), "%s: flipped twice, `%s` is as it was" % [what, n])
		if play.get(n) is String:
			_ok(mirror.get(n) == play.get(n), "%s: flipped once, it still has its `%s`" % [what, n])
	_ok(_all_of(play) == before, "%s: copying and flipping leave the play alone" % what)
	for other: Object in [copy, mirror, back]:
		var changed := 0
		for n: String in names:
			var held: Variant = other.get(n)
			if held is Dictionary or held is Array:
				var as_it_was := var_to_str(held)
				_scribble(held)
				changed += int(var_to_str(other.get(n)) != as_it_was)
		_ok(changed > 0, "%s: the test did change what the other play holds (%d)" % [what, changed])
		_ok(_all_of(play) == before, "%s: and nothing done to it reaches the play it came from" % what)


## A defensive call with something in every field a call can have.
func _full_call() -> DefPlayData:
	var d := DefensePlaybook.cover_1()
	d.id = "4_3_base.full"
	d.src = "own"
	d.own = true
	d.shown = "Full (yours)"
	d.to_strength = true
	var box: Array[String] = ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"]
	d.box = box
	# A down lineman with a man to cover, and so a place across from him.
	d.assign["DE2"] = {"type": "man", "target": "Y"}
	d.align["DE2"] = {"over": "Y", "depth": 2.0, "shade": 0.5}
	d.assign["SS"] = DefAssign.build("flat_right")
	d.align.erase("SS")
	d.assign["DT2"] = {"type": "rush", "gap": 3, "stunt": {"job": "penetrate", "delay": 0.0, "behind": "", "path": "straight"}}
	d.assign["DT1"] = {"type": "rush", "gap": 1, "stunt": {"job": "loop", "delay": 0.45, "behind": "DT2", "path": "loop"}}
	d.assign["DE1"] = DefAssign.build("vhook_left")
	d.assign["DE1"]["dropper"] = true
	d.assign["MLB"]["stunt"] = {"job": "green_dog", "gap": 1}
	d.tech = {"DE1": "L5", "DT2": "R3", "MLB": "00", "SLB": "9"}
	d.fits = {"DE1": {"kind": "gap", "gap": -3, "take": "dent"}, "SS": {"kind": "force", "gap": 1, "take": "box"}}
	d.place = {"DT1": "spot", "CB1": "spot", "SS": "man"}
	d.stunt = {"name": "Mixed", "toward": 1, "men": {
		"DT2": {"job": "penetrate", "gap": 3},
		"DT1": {"job": "loop", "gap": 1, "delay": 0.45, "behind": "DT2", "path": "loop"},
		"DE1": {"job": "drop", "to": "vhook_left"},
		"MLB": {"job": "green_dog", "gap": 1, "target": "RB"},
	}}
	return d


func test_copy_carries_every_field() -> void:
	var p := PlayData.new()
	var drawn := OffensePlaybook.slants()
	var path: Array[Vector2] = [Vector2(-9.0, -1.5), Vector2(5.5, -1.5)]
	_fill_in(p, {
		"positions": drawn.positions.duplicate(true), "assign": drawn.assign.duplicate(true),
		"motion": {"role": "H", "kind": "across", "path": path},
		"option": {"kind": "handoff", "read": "edge_right", "pitch": ""},
	}, "an offensive play")
	_ok(not p.is_kick(), "the play is one that can be flipped")
	_carries_every_field(p, "an offensive play")

	var full := _full_call()
	var d := DefPlayData.new()
	var fills := {}
	for n: String in ["positions", "align", "assign", "box", "tech", "fits", "place", "stunt"]:
		fills[n] = full.get(n)
	_fill_in(d, fills, "a defensive call")
	_carries_every_field(d, "a defensive call")
	for built: DefPlayData in DefensePlaybook.for_people():
		var copy := built.copy()
		_ok(copy != built and _all_of(copy) == _all_of(built), "%s: a copy is the same call" % built.name)


func test_def_double_mirror() -> void:
	var d := _full_call()
	var before := _all_of(d)
	var m := d.mirrored()
	_ok(_all_of(d) == before, "flipping a call leaves it alone")
	_ok(m.id == d.id and m.src == "own" and m.own and m.shown == d.shown and m.to_strength, "the flipped call is still the same call")
	_ok(m.name == d.name and m.formation == d.formation and m.blurb == d.blurb, "by the same name")
	for role: String in FC.DEF_ROLES:
		var from: String = DefPlayData.SWAP.get(role, role)
		var was: Vector2 = d.positions[from]
		_ok((m.positions[role] as Vector2).is_equal_approx(Vector2(-was.x, was.y)), "%s stands across the ball from where %s stood" % [role, from])
		_ok(m.assign[role]["type"] == d.assign[from]["type"], "%s has %s's job" % [role, from])
	_ok((m.assign["DE2"]["at"] as Vector2).is_equal_approx(Vector2(6.0, 7.5)) and m.assign["DE2"]["dropper"], "the end who drops, drops on the other side")
	_ok(m.assign["DT1"]["gap"] == -3 and m.assign["DT1"]["stunt"]["job"] == "penetrate", "the tackle who goes first goes through the other C gap")
	_ok(m.assign["DT2"]["gap"] == -1 and m.assign["DT2"]["stunt"]["behind"] == "DT1", "and the one who loops comes round behind him")
	_ok(m.assign["MLB"]["target"] == "RB" and m.assign["MLB"]["stunt"]["gap"] == -1, "a green dog keeps his man and comes through the gap across the ball")
	var box: Array[String] = ["DE2", "DT2", "DT1", "DE1", "WLB", "MLB"]
	_ok(m.box == box, "the box is the same men %s" % [m.box])
	_ok(_same_job(m.tech, {"DE2": "R5", "DT1": "L3", "MLB": "00", "SLB": "9"}), "a technique goes with the job, on the other side; one with no side keeps none %s" % [m.tech])
	_ok(_same_job(m.place, {"DT2": "spot", "CB1": "spot", "SS": "man"}), "a pinned lineman's place goes with his job %s" % [m.place])
	_ok(m.fits.has("DE2") and _same_job(m.fits["DE2"], {"kind": "gap", "gap": 3, "take": "dent"}) and m.fits["DE2"]["gap"] is int, "a chosen run fit is in the gap across the ball %s" % [m.fits])
	_ok(_same_job(m.fits["SS"], {"kind": "force", "gap": -1, "take": "box"}) and not m.fits.has("DE1"), "for a man who is not a lineman too")
	_ok(m.stunt["toward"] == -1 and _same_set(m.stunt["men"].keys(), ["DT1", "DT2", "DE2", "MLB"]), "the package is turned round with the call %s" % [m.stunt["men"].keys()])
	_ok(_same_job(m.stunt["men"]["DT2"], {"job": "loop", "gap": -1, "delay": 0.45, "behind": "DT1", "path": "loop"}), "with its looper behind his partner")
	_ok(m.stunt["men"]["DE2"]["to"] == "vhook_right" and m.stunt["men"]["MLB"]["target"] == "RB", "its zone on the other side, and the same man to watch")
	_ok(DefPlayData.mirror_tech("L2i") == "R2i" and DefPlayData.mirror_tech("R30") == "L30" and DefPlayData.mirror_tech("4i") == "4i", "a technique changes sides only if it names one")

	# The end who covers the tight end has to be the one who lines up over
	# him. The alignment used to stay with the man it was written for, so
	# after a flip the end who rushed stood out over the tight end and the
	# one covering him did not.
	_ok(_same_job(m.assign["DE1"], {"type": "man", "target": "Y"}) and m.assign["DE2"]["type"] == "zone", "flipped, the left end has the tight end")
	_ok(m.align.has("DE1") and not m.align.has("DE2"), "and his place over him came across with the job")
	_ok(_same_job(m.align["DE1"], d.align["DE2"]) and _same_job(m.align["CB1"], d.align["CB1"]) and m.align.size() == d.align.size(), "as it was written; nobody else's has moved")
	var plain := d.copy()
	plain.tech = {}
	plain.place = {}
	var off := OffensePlaybook.inside_zone().mirrored()
	var te: Vector2 = off.positions["Y"]
	var spots := plain.mirrored().resolve(off)
	_ok((spots["DE1"] as Vector2).is_equal_approx(Vector2(te.x - signf(te.x) * 0.5, 2.0)), "so he lines up over the tight end %s" % [spots["DE1"]])
	_ok(is_equal_approx((spots["DE2"] as Vector2).y, 0.9) and absf((spots["DE2"] as Vector2).x - te.x) > 3.0, "and the other end stays down on the line %s" % [spots["DE2"]])

	var back := m.mirrored()
	for n: String in _fields(d):
		_ok(_same_job(back.get(n), d.get(n)), "flipped twice, `%s` is as it was" % n)
	_ok(_all_of(d) == before, "and the call was never touched")


func test_place_and_rebox() -> void:
	var gun := OffensePlaybook.slants()
	var d := DefensePlaybook.cover_1()
	var usual := d.resolve(gun)
	var x: Vector2 = gun.positions["X"]
	_ok(absf((usual["CB1"] as Vector2).x - x.x) < 1.0, "a man corner lines up over his man")

	# Where the player put him.
	var pinned := d.copy()
	pinned.positions["CB1"] = Vector2(-12.0, 7.0)
	pinned.place["CB1"] = DefPlayData.PLACE_SPOT
	_ok(pinned.resolve(gun)["CB1"] == Vector2(-12.0, 7.0), "unless the play pins him to his spot")
	_ok(pinned.mirrored().resolve(gun.mirrored())["CB1"] == Vector2(12.0, 7.0), "which is across the field when the play is flipped")
	var wide := gun.copy()
	wide.positions["RB"] = Vector2(12.0, -1.5)
	_ok(d.resolve(wide)["MLB"] == Vector2(11.5, 5.0), "whoever has the back goes out wide with him")
	var home := d.copy()
	home.place["MLB"] = DefPlayData.PLACE_SPOT
	_ok(home.resolve(wide)["MLB"] == d.positions["MLB"], "but not a man pinned to his spot")

	# Two men on one spot: the one who is pinned is not the one backed off.
	var two := d.copy()
	two.positions["SS"] = two.positions["FS"]
	two.align.erase("SS")
	two.assign["SS"] = DefAssign.build("deep_half_right")
	var fs: Vector2 = two.positions["FS"]
	var loose := two.resolve(gun)
	_ok(loose["FS"] == fs and (loose["SS"] as Vector2).y > fs.y + 1.0, "two men on one spot: the later one backs off")
	two.place["SS"] = DefPlayData.PLACE_SPOT
	var held := two.resolve(gun)
	_ok(held["SS"] == fs and (held["FS"] as Vector2).y > fs.y + 1.0, "a pinned man keeps the spot and the other backs off %s %s" % [held["SS"], held["FS"]])

	# Over his man.
	var h: Vector2 = gun.positions["H"]
	var loose_man := d.copy()
	loose_man.align.erase("WLB")
	_ok(loose_man.resolve(gun)["WLB"] == Vector2(h.x - signf(h.x) * 0.5, 5.0), "a man with no place of his own goes out with a slot receiver, five yards off")
	var tight := OffensePlaybook.inside_zone()
	var y: Vector2 = tight.positions["Y"]
	var on_y := d.copy()
	on_y.align.erase("SS")
	_ok(on_y.resolve(tight)["SS"] == d.positions["SS"], "and stays put when his man is in tight")
	on_y.place["SS"] = DefPlayData.PLACE_MAN
	var over := DefPlayData.over_man("Y", d.positions["SS"])
	_ok(_same_job(over, {"over": "Y", "depth": 9.0, "shade": 0.5}), "over his man means across from him, at his own depth within reason %s" % [over])
	_ok(on_y.resolve(tight)["SS"] == Vector2(y.x - signf(y.x) * 0.5, 9.0), "a man told to line up over his man does, wherever that man is %s" % [on_y.resolve(tight)["SS"]])
	var zone := DefensePlaybook.cover_3()
	zone.place["MLB"] = DefPlayData.PLACE_MAN
	_ok(zone.resolve(gun)["MLB"] == zone.positions["MLB"], "a zone defender has no man to line up over")

	# A technique holds a man too: he lines up in it, and nothing is said
	# when there is nothing odd about it.
	var notes: Array[String] = []
	var teched := d.copy()
	teched.tech["WLB"] = "L30"
	var seat := Vector2(-RushFront.OFF_TECH_X["30"], (d.positions["WLB"] as Vector2).y)
	_ok(teched.resolve(gun, notes)["WLB"] == seat and usual["WLB"] != d.positions["WLB"], "a man with a technique does not go out over a receiver: he is in his technique %s" % [teched.resolve(gun)["WLB"]])
	_ok(not notes.any(func(n: String) -> bool: return "WLB" in n), "lining up says nothing about a man when there is nothing to say %s" % [notes])

	# The box.
	_ok(FootballMatch.BOX_DEPTH == DefFormations.BOX_DEPTH and FootballMatch.BOX_HALF == DefFormations.BOX_HALF, "the match counts the box the way a formation does")
	var seven: Array[String] = ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]
	var eight: Array[String] = ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"]
	var four: Array[String] = ["DE1", "DT1", "DT2", "DE2"]
	var named_box: Array[String] = ["DE1", "DT1", "DT2", "DE2", "MLB", "SS"]
	_ok(DefFormations.default_box(DefFormations.base()) == seven, "4-3 Base: the front seven are in the box")
	_ok(DefFormations.default_box(DefFormations.pressure()) == eight, "4-3 Pressure: and the strong safety")
	_ok(DefFormations.default_box(DefFormations.prevent()) == four, "Prevent: only the linemen")
	var shaped := DefFormations.shaped()
	_ok(shaped.size() == DefFormations.built_in().size() and shaped[0]["name"] == "4-3 Base" and shaped[0]["positions"] == DefFormations.base(), "the built-in formations come as formations")
	_ok(shaped[0]["box"] == seven and (shaped[0]["tech"] as Dictionary).keys() == seven and DefFormations.box_of(shaped[0]) == seven and DefFormations.default_box(shaped[0]["positions"]) == seven, "each names its box, which is the men who stand in it, and gives each of them a technique")
	var mine := DefFormations.make("Mine", DefFormations.base(), ["SS", "MLB"], {"DT1": "L1"})
	_ok(DefFormations.box_of(mine) == named_box, "a formation can name its box; the linemen are always in it %s" % [DefFormations.box_of(mine)])
	_ok(DefFormations.warnings(DefFormations.base()).is_empty() and DefFormations.warnings(DefFormations.prevent()).is_empty(), "four to nine in the box is nothing to remark on")
	_ok(DefFormations.warnings(DefFormations.base(), ["DE1", "DT1", "DE2"]).size() == 1, "three is")
	_ok(DefFormations.warnings(DefFormations.base(), FC.DEF_ROLES.slice(0, 10)).size() == 1, "and so is ten")
	_ok(DefFormations.validate(DefFormations.base()).is_empty(), "but neither makes a formation illegal")

	# Changing a play's formation: the box goes to the new spots, the rest stay.
	var call := DefensePlaybook.cover_3()
	var up := DefFormations.make("4-3 Pressure", DefFormations.pressure())
	var moved := DefFormations.rebox(call.positions, [], up)
	var to: Dictionary = moved["positions"]
	_ok(moved["box"] == eight and to.size() == 11, "onto 4-3 Pressure: its box")
	for role: String in moved["box"]:
		_ok(to[role] == DefFormations.pressure()[role], "%s goes to the new formation's spot" % role)
	for role: String in ["CB1", "CB2", "FS"]:
		_ok(to[role] == call.positions[role] and to[role] != DefFormations.pressure()[role], "%s stays where the play had him" % role)
	_ok("SS" in moved["unplace"] and "CB1" not in moved["unplace"] and "SS" in moved["taken"] and "FS" not in moved["taken"], "a man who joins the box loses a place of his own %s" % [moved["unplace"]])
	var deep := DefFormations.make("Prevent", DefFormations.prevent())
	var out := DefFormations.rebox(to, moved["box"], deep)
	for role: String in ["WLB", "MLB", "SLB", "SS"]:
		_ok(out["positions"][role] == DefFormations.prevent()[role], "%s leaves the box for the new formation's spot" % role)
	_ok(out["positions"]["FS"] == call.positions["FS"] and out["box"] == four and "SS" not in out["unplace"], "and those who were never in it still have not moved")
	var named := DefFormations.rebox(call.positions, [], mine)
	_ok(_same_job(named["tech"], {"DT1": "L1"}) and "DT1" in named["taken"] and named["positions"]["WLB"] == DefFormations.base()["WLB"], "a formation's techniques come with its spots %s" % [named["tech"]])
	_ok(named["positions"]["SS"] == DefFormations.base()["SS"] and named["positions"]["CB1"] == call.positions["CB1"], "for the box it names")

	# Jobs by side, and the nearest zone to a spot.
	for id: String in DefAssign.ids():
		var across := DefAssign.other_side(id)
		_ok(DefAssign.is_valid(across) and DefAssign.other_side(across) == id, "%s has an other side, and back" % id)
		_ok((across != id) == (id.ends_with("_left") or id.ends_with("_right")), "%s: only a job with a side changes" % id)
	_ok(DefAssign.other_side("hook_left") == "hook_right" and DefAssign.other_side("deep_half_right") == "deep_half_left", "left for right")
	_ok(DefAssign.other_side("robber_left") == "robber_left", "a job nobody knows is left as it is")
	_ok(DefAssign.nearest_zone(Vector2(-16.0, 4.0)) == "flat_left" and DefAssign.nearest_zone(Vector2(11.0, 15.0)) == "deep_half_right", "the nearest zone to a spot")
	_ok(DefAssign.nearest_zone(Vector2(0.0, 14.2)) == "deep_third_mid" and DefAssign.nearest_zone(Vector2(-6.0, 7.5)) == "hook_left", "is never one with rules of its own")


func test_stunt_package_rules() -> void:
	var off := OffensePlaybook.inside_zone()
	var c3 := DefensePlaybook.cover_3()
	var c1 := DefensePlaybook.cover_1()
	var at3 := c3.resolve(off)
	var at1 := c1.resolve(off)

	# What cannot be done.
	for job: String in ["penetrate", "slant", "loop"]:
		var up := StuntPackage.fit({"name": "t", "toward": 0, "men": {"MLB": {"job": job, "gap": 1, "behind": "DT2"}}}, c3, at3)
		_ok(not up["ok"] and "MLB is off the line" in up["why"][0], "a linebacker cannot %s: he is not on the line %s" % [job, up["why"]])
	var alone := StuntPackage.fit({"name": "t", "toward": -1, "men": {"DE1": {"job": "loop", "gap": -1}}}, c3, at3)
	_ok(not alone["ok"] and "DE1" in alone["why"][0], "a loop needs a man to come round %s" % [alone["why"]])
	var tex := StuntPackage.package("tex")
	_ok(StuntPackage.fit(tex, c3, at3)["ok"], "Tex fits the left side of the base front")
	var far := StuntPackage.fit(StuntPackage.mirror(tex), c3, at3)
	_ok(not far["ok"] and "DE2" in far["why"][0] and (at3["DE2"] as Vector2).distance_to(at3["DT2"]) > StuntPackage.BEHIND_REACH, "but the wide end on the right is too far from his tackle %s" % [far["why"]])
	var no_rush := StuntPackage.fit({"name": "t", "toward": 0, "men": {"MLB": {"job": "drop", "to": "hook_mid"}}}, c3, at3)
	_ok(not no_rush["ok"] and "MLB" in no_rush["why"][0], "only a rusher can drop out %s" % [no_rush["why"]])
	var few := StuntPackage.fit({"name": "t", "toward": 0, "men": {"DE1": {"job": "drop", "to": "flat_left"}, "DE2": {"job": "drop", "to": "flat_right"}}}, c3, at3)
	_ok(not few["ok"] and (few["why"] as Array).size() == 1, "two rushers are too few %s" % [few["why"]])
	var crowd := {}
	for role: String in ["WLB", "MLB", "SLB", "SS", "FS"]:
		crowd[role] = {"job": "blitz"}
	var many := StuntPackage.fit({"name": "t", "toward": 0, "men": crowd}, c3, at3)
	_ok(not many["ok"] and (many["why"] as Array).size() == 1, "and nine too many %s" % [many["why"]])
	crowd.erase("FS")
	_ok(StuntPackage.fit({"name": "t", "toward": 0, "men": crowd}, c3, at3)["ok"], "eight can still be played")
	var dog := {"name": "t", "toward": 0, "men": {"SLB": {"job": "green_dog"}}}
	var nobody := StuntPackage.fit(dog, c3, at3)
	_ok(not nobody["ok"] and "SLB" in nobody["why"][0], "a green dog needs a man %s" % [nobody["why"]])
	dog["men"]["SLB"]["target"] = "Y"
	_ok(StuntPackage.fit(dog, c3, at3)["ok"], "one the package gives him")
	_ok(StuntPackage.fit({"name": "t", "toward": 0, "men": {"MLB": {"job": "green_dog"}}}, c1, at1)["ok"], "or the one he has in the call")

	# A man is only ever sent to a gap there is a place for.
	var placed: Array[int] = []
	for g in range(-9, 10):
		var read := StuntPackage.clean({"name": "t", "toward": 0, "men": {"MLB": {"job": "blitz", "gap": g}, "DT1": {"job": "penetrate", "gap": float(g)}}})
		var taken: bool = read["ok"]["men"].get("MLB", {}).has("gap")
		_ok(taken == RushFront.GAP_X.has(absi(g)) and taken == StuntPackage.is_gap(g) and taken == read["ok"]["men"].get("DT1", {}).has("gap"), "gap %d is %s" % [g, "one a man can be sent to" if taken else "not understood"])
		if taken:
			placed.append(g)
			_ok(is_finite(RushFront.gap_x(g)) and signf(RushFront.gap_x(g)) == signf(g) and RushFront.gap_name(g) != "", "and there is a place for it along the line")
			_ok(read["ok"]["men"]["MLB"]["gap"] == g and typeof(read["ok"]["men"]["DT1"]["gap"]) == TYPE_INT and (read["rest"] as Dictionary).is_empty(), "it is read whole")
		else:
			_ok(read["ok"]["men"]["MLB"] == {"job": "blitz"} and read["rest"]["men"]["MLB"] == {"gap": g}, "the man still comes, by the gap he would pick himself, and what was written is kept %s" % [read["rest"]])
			_ok(StuntPackage.whole(read["ok"], read["rest"])["men"]["MLB"] == {"job": "blitz", "gap": g}, "to be written back as it was")
			var sent: Dictionary = StuntPackage.fit({"name": "t", "toward": 0, "men": {"MLB": {"job": "blitz", "gap": g}}}, c3, at3)
			_ok(not sent["ok"] and "MLB is sent to a gap that is not there." in sent["why"], "and a package put together by hand that sends him there cannot be played %s" % [sent["why"]])
	_ok(placed == [-4, -3, -2, -1, 1, 2, 3, 4], "which is the four gaps on each side %s" % [placed])
	for odd: Variant in [1.5, "2", null, [1], INF, NAN]:
		_ok(not StuntPackage.is_gap(odd), "%s is no gap" % [odd])
	for id: String in StuntPackage.BUILT_IN:
		for role: String in StuntPackage.package(id)["men"]:
			var man: Dictionary = StuntPackage.package(id)["men"][role]
			_ok(not man.has("gap") or StuntPackage.is_gap(man["gap"]), "%s: %s is sent to a gap there is" % [id, role])
	# What was understood of a man is never written over by what was kept.
	var put_back: Dictionary = StuntPackage.whole(
		{"name": "t", "toward": 1, "men": {"MLB": {"job": "blitz", "gap": 2}, "FS": {"job": "blitz", "gap": 1}}},
		{"colour": "red", "men": {"MLB": {"gap": 9, "speed": "fast"}, "FS": "teleport", "SS": {"job": "spy"}}})
	_ok(put_back["men"]["MLB"] == {"job": "blitz", "gap": 2, "speed": "fast"} and put_back["men"]["FS"] == {"job": "blitz", "gap": 1} and put_back["men"]["SS"] == {"job": "spy"} and put_back["colour"] == "red",
		"put back together, a package has the values that were understood, and the kept ones only where there were none %s" % [put_back])

	# What it costs: said, never refused.
	var same_gap := StuntPackage.fit({"name": "t", "toward": 0, "men": {"MLB": {"job": "blitz", "gap": -1}, "WLB": {"job": "blitz", "gap": -1}}}, c3, at3)
	_ok(same_gap["ok"] and _noted(same_gap, "both rush the left A gap"), "two men through one gap is allowed, and noted %s" % [same_gap["notes"]])
	var pinch := StuntPackage.fit(StuntPackage.package("pinch"), c3, at3)
	_ok(pinch["ok"] and _noted(pinch, "outside on the left") and _noted(pinch, "outside on the right"), "a pinch gives up both edges %s" % [pinch["notes"]])
	var fire := StuntPackage.package("fire_zone_strong")
	var zone_fire := StuntPackage.fit(fire, c3, at3)
	_ok(zone_fire["ok"] and _noted(zone_fire, "left B gap") and not _noted(zone_fire, "Nobody has"), "a tackle who drops leaves his gap %s" % [zone_fire["notes"]])
	var man_fire := StuntPackage.fit(fire, c1, at1)
	_ok(man_fire["ok"] and _noted(man_fire, "Nobody has RB"), "a blitzer leaves his man %s" % [man_fire["notes"]])
	var roof := StuntPackage.fit({"name": "t", "toward": 0, "men": {"FS": {"job": "blitz", "gap": 2}}}, c1, at1)
	_ok(roof["ok"] and _noted(roof, "deep"), "and the last deep man leaves the top open %s" % [roof["notes"]])
	_ok((StuntPackage.fit(StuntPackage.package("green_dog"), c1, at1)["notes"] as Array).is_empty(), "a package that takes nothing away has nothing to say")

	# The other side of the same call, and the same call the other way round.
	var mixed := {"name": "Mixed", "toward": -1, "men": {
		"DT1": {"job": "penetrate", "gap": -3},
		"DE1": {"job": "loop", "gap": -1, "delay": 0.45, "behind": "DT1", "path": "loop"},
		"WLB": {"job": "blitz", "gap": -2},
		"MLB": {"job": "green_dog", "gap": -1, "target": "RB"},
		"DE2": {"job": "drop", "to": "vhook_right"},
		"FS": {"job": "cover", "target": "H"},
	}}
	var written := var_to_str(mixed)
	var other := StuntPackage.mirror(mixed)
	_ok(var_to_str(mixed) == written, "mirroring a package leaves it alone")
	_ok(other["toward"] == 1 and other["name"] == "Mixed" and _same_set(other["men"].keys(), ["DT2", "DE2", "SLB", "MLB", "DE1", "SS"]), "the other side: everybody's opposite number %s" % [other["men"].keys()])
	_ok(_same_job(other["men"]["DE2"], {"job": "loop", "gap": 1, "delay": 0.45, "behind": "DT2", "path": "loop"}), "with the gaps across the ball and the same partner")
	_ok(other["men"]["SLB"]["gap"] == 2 and other["men"]["DE1"]["to"] == "vhook_left" and other["men"]["SS"]["target"] == "H", "the zone across the field, the same receiver")
	_ok(_same_job(StuntPackage.mirror(other), mixed), "and back again")
	var turned := StuntPackage.flipped(mixed)
	_ok(turned["toward"] == 1 and _same_set(turned["men"].keys(), ["DT2", "DE2", "WLB", "MLB", "DE1", "FS"]), "in a flipped call only the linemen trade %s" % [turned["men"].keys()])
	_ok(turned["men"]["WLB"]["gap"] == 2 and turned["men"]["DE2"]["behind"] == "DT2" and turned["men"]["DE1"]["to"] == "vhook_left", "though every gap and zone is across the ball")
	_ok(_same_job(StuntPackage.flipped(turned), mixed) and StuntPackage.flipped({}).is_empty(), "and back again; no package stays no package")

	# Laying one over a call.
	var before := _all_of(c1)
	var laid := StuntPackage.apply(c1, mixed, -1)
	_ok(laid != c1 and _all_of(c1) == before and c1.stunt.is_empty(), "laying a package over a call makes a new call")
	_ok(laid.name == c1.name and laid.formation == c1.formation and _same_job(laid.positions, c1.positions) and _same_job(laid.align, c1.align), "which is the same call otherwise")
	_ok(_same_job(laid.assign["DT1"], {"type": "rush", "gap": -3, "stunt": {"job": "penetrate", "delay": 0.0, "behind": "", "path": "straight"}}), "the man who goes first %s" % [laid.assign["DT1"]])
	_ok(_same_job(laid.assign["DE1"], {"type": "rush", "gap": -1, "stunt": {"job": "loop", "delay": 0.45, "behind": "DT1", "path": "loop"}}), "the looper %s" % [laid.assign["DE1"]])
	_ok(laid.assign["WLB"]["type"] == "rush" and laid.assign["WLB"]["gap"] == -2 and laid.assign["WLB"]["stunt"]["job"] == "blitz", "the blitzer")
	_ok(_same_job(laid.assign["MLB"], {"type": "man", "target": "RB", "stunt": {"job": "green_dog", "gap": -1}}), "the green dog keeps his man %s" % [laid.assign["MLB"]])
	var dropped: Dictionary = DefAssign.build("vhook_right")
	dropped["dropper"] = true
	_ok(_same_job(laid.assign["DE2"], dropped), "the dropper has his zone %s" % [laid.assign["DE2"]])
	_ok(_same_job(laid.assign["FS"], {"type": "man", "target": "H"}) and _same_job(laid.assign["CB1"], c1.assign["CB1"]), "the man who covers for him, and nobody else")
	_ok(_same_job(laid.stunt, mixed), "the call remembers what was laid over it")
	(laid.stunt["men"] as Dictionary).clear()
	_ok(var_to_str(mixed) == written, "as a copy of its own")
	_ok(laid.validate().is_empty() and StuntPackage.rushers(laid.assign) == 4, "and it is a call that can be played: three linemen and a linebacker come")
	var right := StuntPackage.apply(c1, mixed, 1)
	_ok(right.assign["DT2"]["gap"] == 3 and right.assign["SLB"]["gap"] == 2 and right.stunt["toward"] == 1, "wanted on the right, it is mirrored first")
	_ok(_same_job(StuntPackage.apply(c1, mixed, 0).assign, laid.assign), "with no side given it goes on as drawn")
	var both := StuntPackage.apply(c3, StuntPackage.package("pinch"), 1)
	_ok(both.assign["DE1"]["gap"] == -2 and both.stunt["toward"] == 0, "one that is the same both ways is never mirrored")
	var loose := StuntPackage.apply(c1, {"name": "t", "toward": 0, "men": {"SLB": {"job": "delay"}}}, 0)
	_ok(not loose.assign["SLB"].has("gap") and is_equal_approx(loose.assign["SLB"]["stunt"]["delay"], StuntPackage.LATE_DELAY), "a gap nobody chose is left to where he stands; a delay nobody chose is the usual one")
	var gaps := RushFront.assign(laid.resolve(off), laid.assign, off.positions)
	_ok(gaps["DT1"]["gap"] == -3 and gaps["DE1"]["gap"] == -1 and gaps["WLB"]["gap"] == -2 and not gaps.has("DE2") and not gaps.has("MLB"), "on the field the rushers have the package's gaps")

	# Reading one from a file.
	var raw := {"name": "Tex", "toward": 1.0, "colour": "red", "men": {
		"DT2": {"job": "penetrate", "gap": 3.0, "order": 1.0},
		"DE2": {"job": "loop", "gap": 1.0, "delay": 0.45, "behind": "DT2", "path": [[1.9, 0.6]]},
		"MLB": {"job": "spy", "on": "QB"},
		"DE1": {"job": "drop", "to": "robber_left"},
		"WLB": {"job": "delay", "gap": -9.0, "delay": 0.8},
		"SLB": {"job": "blitz", "gap": 2.0, "delay": 0.3},
		"K": {"job": "blitz", "gap": 1.0},
	}}
	var as_read := var_to_str(raw)
	var read := StuntPackage.clean(raw)
	var ok: Dictionary = read["ok"]
	var rest: Dictionary = read["rest"]
	_ok(var_to_str(raw) == as_read, "reading a package leaves what was read alone")
	_ok(ok["name"] == "Tex" and ok["toward"] == 1 and ok["toward"] is int and _same_set(ok["men"].keys(), ["DT2", "DE2", "WLB", "SLB"]), "what is understood: %s" % [ok["men"].keys()])
	_ok(_same_job(ok["men"]["DT2"], {"job": "penetrate", "gap": 3}) and ok["men"]["DT2"]["gap"] is int and ok["men"]["DT2"].size() == 2, "a man's job and his gap %s" % [ok["men"]["DT2"]])
	_ok(_same_job(ok["men"]["DE2"], {"job": "loop", "gap": 1, "delay": 0.45, "behind": "DT2"}), "without a path that is not one this version knows %s" % [ok["men"]["DE2"]])
	_ok(_same_job(ok["men"]["WLB"], {"job": "delay", "delay": 0.8}) and _same_job(ok["men"]["SLB"], {"job": "blitz", "gap": 2}), "or a gap there is no such thing as, or a wait his job has no use for")
	_ok(_same_set(rest.keys(), ["colour", "men"]) and _same_set(rest["men"].keys(), ["DT2", "DE2", "MLB", "DE1", "WLB", "SLB", "K"]), "everything else is kept %s" % [rest["men"].keys()])
	_ok(_same_job(rest["men"]["MLB"], {"job": "spy", "on": "QB"}) and _same_job(rest["men"]["DE1"], {"job": "drop", "to": "robber_left"}) and _same_job(rest["men"]["K"], raw["men"]["K"]), "a man whose job is not known, complete")
	_ok(_same_job(rest["men"]["DT2"], {"order": 1.0}) and _same_job(rest["men"]["WLB"], {"gap": -9.0}) and _same_job(rest["men"]["DE2"], {"path": [[1.9, 0.6]]}) and _same_job(rest["men"]["SLB"], {"delay": 0.3}), "and the one thing about a man that was not")
	_ok(_same_job(StuntPackage.whole(ok, rest), raw), "put back together it is what was read")
	_ok(StuntPackage.fit(ok, c3, at3)["ok"] == false and StuntPackage.fit(ok, c3, at3)["why"].size() == 1, "what was understood can be checked like any package: the wide end again")
	var junk := StuntPackage.clean("tex")
	_ok((junk["ok"] as Dictionary).is_empty() and junk["rest"] is String and StuntPackage.whole(junk["ok"], junk["rest"]) is String, "something that is no package at all is kept as it came")
	var bare := StuntPackage.clean({"men": []})
	_ok(_same_job(bare["ok"], {"name": "", "toward": 0, "men": {}}) and _same_job(bare["rest"], {"men": []}), "and a package with nothing in it has a name, a side and no men")

	# The ones that come with the game.
	var calls := DefensePlaybook.for_people()
	var labels := {}
	var built := StuntPackage.built_in()
	_ok(built.size() == StuntPackage.BUILT_IN.size() and StuntPackage.package("no_such").is_empty(), "the built-in packages")
	for id: String in ["tex", "tt", "fire_zone_strong", "green_dog"]:
		_ok(StuntPackage.BUILT_IN.has(id), "%s is one of them" % id)
	for id: String in StuntPackage.BUILT_IN:
		var pkg := StuntPackage.package(id)
		labels[String(pkg["name"]).to_lower()] = true
		var checked := StuntPackage.clean(pkg)
		_ok(_same_job(checked["ok"], pkg) and (checked["rest"] as Dictionary).is_empty(), "%s is written the way packages are" % id)
		var fits: Array[String] = []
		for d: DefPlayData in calls:
			for o: PlayData in [off, OffensePlaybook.slants()]:
				if StuntPackage.fit(pkg, d, d.resolve(o))["ok"] and d.name not in fits:
					fits.append(d.name)
					var made := StuntPackage.apply(d, pkg, 0)
					_ok(made.validate().is_empty() and _same_job(made.mirrored().mirrored().assign, made.assign), "%s over %s can be played either way round" % [id, d.name])
		var fronts := _formations_of(calls, fits)
		_ok(fronts.has("4-3 Base") and fronts.has("4-3 Pressure"), "%s fits calls from both fronts in the playbook %s" % [id, fits])
		(pkg["men"] as Dictionary).clear()
		_ok(not (StuntPackage.package(id)["men"] as Dictionary).is_empty(), "%s: what is handed out is a copy" % id)
	_ok(labels.size() == StuntPackage.BUILT_IN.size(), "no two share a name")
	var five := StuntPackage.apply(c3, fire, 0)
	_ok(StuntPackage.rushers(five.assign) == 5 and five.assign["DT1"]["dropper"] and five.assign["DT1"]["type"] == "zone", "the fire zone: five come and a tackle drops")


func _noted(fit: Dictionary, part: String) -> bool:
	for note: String in fit["notes"]:
		if part in note:
			return true
	return false


## The formations a list of call names is from.
func _formations_of(calls: Array[DefPlayData], names: Array[String]) -> Dictionary:
	var out := {}
	for d: DefPlayData in calls:
		if d.name in names:
			out[d.formation] = true
	return out


func test_overlay_seam() -> void:
	var p := OffensePlaybook.slants()
	var d := DefensePlaybook.cover_3()
	var before := _all_of(d)
	var g := _with_person(511, p, d)
	var me := g.input as Chooser
	me.snap = false
	_ok(g.def_packages.is_empty(), "a match is handed its packages; it has none of its own")
	_ok(g.def_overlay.is_plain() and DefOverlay.plain().is_plain(), "nothing has been chosen at the line")
	_ok(g.def_called == d and g.def_play == d, "so the defense plays the playbook's own call")

	# A package at the line.
	var fire := StuntPackage.package("fire_zone_strong")
	var state := g.rng.state
	g.def_overlay.stunt = fire
	g.def_overlay.stunt_side = 1
	_ok(not g.def_overlay.is_plain(), "a package is something chosen")
	g._lay_defense()
	_ok(g.def_called == d and _all_of(d) == before, "the call itself is not touched")
	_ok(g.def_play != d and _all_of(g.def_play) == _all_of(StuntPackage.apply(d, fire, 1)), "what is played has the package laid over it")
	_ok(g.def_play.assign["SLB"]["gap"] == 2 and g.def_play.assign["MLB"]["gap"] == -1 and g.def_play.assign["DT1"].get("dropper", false), "two linebackers come and a tackle drops")
	_ok(_same_job(g.def_play.stunt, fire), "and the call played knows its package")
	var laid := _all_of(g.def_play)

	# It goes over with the call when the offense flips, and comes back.
	_run(g, 0.7)
	_ok(g.flip_play(), "the offense flips")
	_ok(g.def_called == d and _all_of(d) == before and _same_job(g.def_overlay.stunt, fire), "the call and the choice are as they were")
	_ok(_all_of(g.def_play) == _all_of(StuntPackage.apply(d, fire, 1).mirrored()), "and the package is on the other side with the call")
	_ok(g.def_play.assign["SLB"]["gap"] == -2 and g.def_play.assign["DT2"].get("dropper", false) and g.def_play.assign["DT1"]["type"] == "rush", "the blitz from the new strong side, the other tackle dropping")
	var sam := (g.def_by_role["SLB"] as Player).brain as DefenderBrain
	var tackle := (g.def_by_role["DT2"] as Player).brain as DefenderBrain
	_ok(sam.kind == DefenderBrain.Kind.RUSH and sam.gap == -2 and tackle.kind == DefenderBrain.Kind.ZONE, "which is what they have been told to do")
	_run(g, 5.0)
	_ok(g.flip_play(), "and flips back")
	_ok(_all_of(g.def_play) == laid and g.def_called == d, "the defense is back as it was laid")
	_run(g, 5.0)

	# A guess is about the field in front of the player: no flip turns it.
	g.def_overlay.commit = DefOverlay.COMMIT_RUN
	g.def_overlay.commit_side = -1
	g.def_overlay.show_fits = true
	g.flip_play()
	_ok(g.def_overlay.commit == "run" and g.def_overlay.commit_side == -1 and g.def_overlay.show_fits, "a commit to the left is still to the left after a flip")
	_run(g, 5.0)

	# Laying the defense is not a roll of the dice.
	state = g.rng.state
	g._lay_defense()
	g.def_overlay.stunt_side = -1
	g._lay_defense()
	_ok(g.def_play.assign["WLB"]["gap"] == 2 and g.def_play.assign["SLB"]["type"] == "zone", "on the call's other side it is the weak-side linebacker, here across the field")
	g.def_overlay.clear()
	g._lay_defense()
	_ok(g.rng.state == state, "laying the defense draws nothing")
	_ok(g.def_overlay.is_plain() and g.def_play != d and _all_of(g.def_play) == _all_of(d.mirrored()), "with nothing chosen it is the call, flipped")

	# The next call starts clean.
	g.def_overlay.stunt = fire
	g.def_overlay.commit = DefOverlay.COMMIT_PASS
	g._lay_defense()
	_call(g, p, d)
	_ok(g.def_overlay.is_plain() and g.def_play == d and g.def_called == d, "the next play is called with nothing chosen")
	g.def_overlay.commit = DefOverlay.COMMIT_RUN
	g.def_overlay.commit_side = 1
	g._lay_defense()
	_ok(g.def_play == d, "a guess alone changes nobody's assignment")
	_run(g, 0.7)
	g.flip_play()
	_ok(g.def_play != d and g.def_called == d, "flipped, the defense plays a mirror of the call")
	_run(g, 5.0)
	g.flip_play()
	_ok(g.def_play == d, "and flipped back, the playbook's own call again")

	# Called against a play that is already flipped.
	_call(g, p.mirrored(), d)
	_ok(g.def_called == d and g.def_play != d and _all_of(g.def_play) == _all_of(d.mirrored()), "against a flipped play the call is set to its side from the start")
	_run(g, 0.7)
	g.flip_play()
	_ok(g.def_play == d, "and is the playbook's own once the offense flips back")

	# A call handed straight to the match is the call.
	var other := DefensePlaybook.cover_1()
	g.def_overlay.stunt = fire
	g.def_play = other
	g._setup_play()
	_ok(g.def_called == other and g.def_play == other and g.def_overlay.is_plain(), "a call handed straight to the match is taken as it stands")
	_run(g, 0.7)
	g.flip_play()
	_ok(g.def_called == other and _all_of(g.def_play) == _all_of(other.mirrored()), "and flips like any other")
	_run(g, 5.0)
	g.flip_play()
	_ok(g.def_play == other, "there and back")
	g.queue_free()

	# A man in motion: the defense answers it and the package is still on.
	var m := {"role": "H", "kind": "across", "x": 5.5}
	var moving := OffensePlaybook.custom_pass("t", "Shotgun", Formations.shotgun(), _routes(), m)
	var c1 := DefensePlaybook.cover_1()
	var was := _all_of(c1)
	var g2 := _with_person(512, moving, c1)
	var qb := g2.input as Chooser
	qb.snap = false
	g2.def_overlay.stunt = fire
	g2.def_overlay.stunt_side = 1
	g2._lay_defense()
	g2._brief_defense(g2.def_play.resolve(g2.play))
	var with_fire := _all_of(g2.def_play)
	_run(g2, 1.5)
	_ok(g2.pre.started and g2.state == FootballMatch.State.PRE_SNAP, "a man goes in motion")
	qb.snap = true
	_run(g2, 8.0, func() -> bool: return g2.state == FootballMatch.State.LIVE)
	_ok(g2.state == FootballMatch.State.LIVE, "and the ball is snapped")
	_ok(_all_of(g2.def_play) == with_fire and not g2.def_overlay.is_plain(), "the package is still laid over the call")
	_ok(g2.def_called == c1 and _all_of(c1) == was, "and the call is still the playbook's")
	g2.queue_free()


func test_play_groups() -> void:
	var trips := Formations.shotgun()
	trips["Y"] = Vector2(13.0, -1.5)
	var own := [
		{"name": "Trips", "positions": trips},
		{"name": "Empty", "positions": Formations.shotgun()},
		{"name": "shotgun", "positions": trips},
		{"name": "Bunch", "positions": trips, "shown": "Bunch (mine)"},
	]
	var plays: Array = []
	plays.append_array(OffensePlaybook.for_people())
	var made := {}
	for row: Array in [
		["Mesh", "Trips", "own"], ["Gun Power", "Shotgun", "built"], ["Mine", "Shotgun", "own"],
		["Old", "Gone", "lost"], ["Stale", "Vanished", "own"], ["Moved", "Trips", "built"],
		["Late", "TRIPS", "own"], ["Back", "Singleback", "lost"], ["Tight", "Bunch", "own"],
	]:
		var p := PlayData.new()
		p.name = row[0]
		p.formation = row[1]
		p.src = row[2]
		p.own = true
		p.positions = {"QB": Vector2(0.0, -5.0), "name": row[0]}
		made[row[0]] = p
		plays.append(p)
	var groups := PlayGroups.build(plays, own, Formations.built_in())
	var keys: Array = groups.map(func(grp: Dictionary) -> String: return grp["key"])
	_ok(keys == ["b:singleback", "b:shotgun", "b:ace", "b:i-form", "b:spread", "own:trips", "own:shotgun", "own:bunch", "lost:gone", "lost:vanished"], "the built-in formations, then mine as saved, then plays that have lost theirs %s" % [keys])
	var by := {}
	var total := 0
	for grp: Dictionary in groups:
		by[grp["key"]] = grp
		total += (grp["plays"] as Array).size()
		_ok(_same_set(grp.keys(), ["key", "label", "positions", "plays"]) and not (grp["plays"] as Array).is_empty(), "%s is a group with plays in it" % grp["key"])
	_ok(total == plays.size(), "every play is in one group and only one (%d of %d)" % [total, plays.size()])
	var gun: Array = by["b:shotgun"]["plays"]
	_ok(by["b:shotgun"]["label"] == "Shotgun" and by["b:shotgun"]["positions"] == Formations.shotgun(), "a built-in group is the built-in formation")
	_ok(made["Gun Power"] in gun and made["Mine"] not in gun, "a play of mine made on the built-in Shotgun is with it")
	_ok(gun.back() == made["Gun Power"] and gun[0] is PlayData and not (gun[0] as PlayData).own, "after the built-in plays, in the order they came")
	_ok(by["own:shotgun"]["plays"] == [made["Mine"]] and by["own:shotgun"]["label"] == "shotgun (yours)", "one made on my own formation of the same name is with that, marked as mine")
	_ok(by["own:trips"]["plays"] == [made["Mesh"], made["Moved"], made["Late"]], "my formation's plays, however its name was typed, or wherever they were first saved")
	_ok(by["own:trips"]["label"] == "Trips" and by["own:trips"]["positions"] == trips, "under its own name and in its own shape")
	_ok(by["own:bunch"]["label"] == "Bunch (mine)", "or the name it says it is to be shown by")
	_ok(made["Back"] in by["b:singleback"]["plays"], "a play that had lost its formation finds one that has turned up")
	_ok(by["lost:gone"]["label"] == "Gone" and by["lost:gone"]["positions"] == made["Old"].positions, "a lost play's group is drawn from the play")
	_ok(by["lost:vanished"]["plays"] == [made["Stale"]], "and a play whose formation was deleted is lost too")
	_ok(PlayGroups.build([], own, Formations.built_in()).is_empty(), "no plays, no groups")

	# The other side of the ball, and formations handed over as a list.
	var calls: Array = []
	calls.append_array(DefensePlaybook.for_people())
	var nickel := DefPlayData.new()
	nickel.name = "Cover 3"
	nickel.formation = "Big Nickel"
	nickel.src = "own"
	nickel.own = true
	nickel.positions = DefFormations.base()
	calls.append(nickel)
	var mine := [DefFormations.make("Big Nickel", DefFormations.prevent())]
	var offered: Array = []
	offered.append_array(DefFormations.shaped())
	offered.append(DefFormations.make("Wide Tackle Six", DefFormations.base()))
	var sets := PlayGroups.build(calls, mine, offered)
	var set_keys: Array = sets.map(func(grp: Dictionary) -> String: return grp["key"])
	var built_keys: Array = DefFormations.built_in().keys().map(func(n: String) -> String: return "b:" + n.to_lower())
	_ok(set_keys == built_keys + ["own:big nickel"] and set_keys.slice(0, 3) == ["b:4-3 base", "b:4-3 pressure", "b:prevent"], "defensive calls group the same way; a formation with no call is left out %s" % [set_keys])
	_ok((sets[0]["plays"] as Array).size() == 6 and (sets[1]["plays"] as Array).size() == 2 and sets[sets.size() - 1]["plays"] == [nickel], "six from the base front, two from the pressure front, one of mine")
	_ok(sets[2]["positions"] == DefFormations.prevent() and sets[0]["positions"] == DefFormations.base(), "each with its formation's spots")
	var kicks := OffensePlaybook.punt()
	var st := PlayGroups.build([kicks], [], Formations.built_in())
	_ok(st.size() == 1 and String(st[0]["key"]).begins_with("b:") and st[0]["positions"] == kicks.positions, "a built-in play from a formation that is not on the list still has a built-in group")

	# Calls of one name are each with their own front, so asking for the front
	# first tells them apart.
	var fronts := PlayGroups.build(DefensePlaybook.for_people(), [], DefFormations.built_in())
	var homes := {}
	var held := 0
	var at_home := true
	for grp: Dictionary in fronts:
		var names := {}
		for d: DefPlayData in grp["plays"]:
			held += 1
			at_home = at_home and grp["key"] == "b:" + d.formation.to_lower() and grp["label"] == d.formation
			names[d.name] = true
			if d.name not in homes:
				homes[d.name] = []
			(homes[d.name] as Array).append(grp["key"])
		_ok(names.size() == (grp["plays"] as Array).size(), "%s has no two calls of one name" % grp["label"])
	_ok(fronts.size() == DefFormations.built_in().size() and held == DefensePlaybook.for_people().size() and at_home, "every built-in call is under the front it lines up in (%d calls, %d fronts)" % [held, fronts.size()])
	_ok((homes["Cover 3"] as Array).size() >= 3 and (homes["Cover 1 Man"] as Array).size() >= 3, "the calls that share a name are in as many fronts %s" % [homes["Cover 3"]])

	# A front of the player's own says it is theirs only when the game has one
	# of that name.
	var theirs: Array = []
	for row: Array in [["Stack", "Under Front"], ["Stack", "4-3 Under"]]:
		var d := DefPlayData.new()
		d.name = row[0]
		d.formation = row[1]
		d.src = "own"
		d.own = true
		d.positions = DefFormations.base()
		theirs.append(d)
	var both := PlayGroups.build(DefensePlaybook.for_people() + theirs, [DefFormations.make("Under Front", DefFormations.base()), DefFormations.make("4-3 Under", DefFormations.base())], DefFormations.built_in())
	var labels := {}
	for grp: Dictionary in both:
		labels[grp["key"]] = grp["label"]
	_ok(labels.get("own:under front") == "Under Front (yours)" and labels.get("own:4-3 under") == "4-3 Under" and labels.get("b:under front") == "Under Front", "a front is marked as theirs only where the name is the game's too %s" % [labels])
	_ok(both[both.size() - 2]["plays"] == [theirs[0]] and both[both.size() - 1]["plays"] == [theirs[1]], "and two calls of one name in two of their fronts are two groups")


## A play-call panel for `who` in `g`, offering what is in `book`.
func _call_panel(g: FootballMatch, who: InputProvider, book: CustomPlaybook, where: int) -> PlayCallScreen:
	var scr := PlayCallScreen.new()
	scr.game = g
	scr.who = who
	scr.where = where
	scr.book = book
	root.add_child(scr)
	scr.build()
	return scr


## What a panel's cards are called, in order.
## The formations a list of plays is run from, in order, each once.
func _group_names(plays: Array) -> Array:
	var out: Array = []
	for p: PlayData in plays:
		if p.formation not in out:
			out.append(p.formation)
	return out


func _card_names(scr: PlayCallScreen) -> Array:
	return scr._items.map(func(it: Variant) -> String: return String(it["label"]) if it is Dictionary else String(it.name))


## One press on a panel, once its cards have settled.
func _tap_panel(scr: PlayCallScreen, action: String) -> void:
	scr._cool = 0.0
	scr.press(action)


## Puts a panel's cursor on the card of that name.
func _put_on(scr: PlayCallScreen, card: String) -> void:
	var at := _card_names(scr).find(card)
	_ok(at >= 0, "there is a card for %s among %s" % [card, _card_names(scr)])
	scr._select(maxi(at, 0))


## The cards are made again whenever what they show would be different: the
## side of the ball, formations or plays, the kicks on offer, and which play is
## in which formation. Names alone do not say that.
func test_signature_sees_formation() -> void:
	var made: Array[PlayData] = []
	for row: Array in [["x.slants", "Slants"], ["x.dive", "Dive"]]:
		var p := PlayData.new()
		p.id = row[0]
		p.name = row[1]
		p.formation = "Shotgun"
		made.append(p)
	var gun := [{"key": "b:shotgun", "label": "Shotgun", "positions": {}, "plays": [made[0], made[1]]}]
	var split := [
		{"key": "b:shotgun", "label": "Shotgun", "positions": {}, "plays": [made[0]]},
		{"key": "own:trips", "label": "Trips", "positions": {}, "plays": [made[1]]},
	]
	var turned := [{"key": "b:shotgun", "label": "Shotgun", "positions": {}, "plays": [made[1], made[0]]}]
	var plays_level: int = PlayCallScreen.Level.PLAYS
	var base := PlayCallScreen.sign_of(false, plays_level, "", gun)
	_ok(base == PlayCallScreen.sign_of(false, plays_level, "", gun.duplicate(true)), "the same cards sign the same")
	_ok(PlayCallScreen.sign_of(false, plays_level, "", split) != base, "a play that moves to another formation is seen, though no name or id has changed")
	_ok(PlayCallScreen.sign_of(false, plays_level, "", turned) != base, "and so is one that changes places")
	_ok(PlayCallScreen.sign_of(true, plays_level, "", gun) != base, "the other side of the ball is other cards")
	_ok(PlayCallScreen.sign_of(false, PlayCallScreen.Level.FORMATIONS, "", gun) != base, "so are the formations and the plays of one")
	_ok(PlayCallScreen.sign_of(false, plays_level, "special.punt,special.field_goal", gun) != base and PlayCallScreen.sign_of(false, plays_level, "try", gun) != base, "and a down with kicks on offer, or a try")

	# On a panel in a game.
	InputSetup.ensure()
	var a := HumanInput.new()
	var b := HumanInput.new()
	var g := _game(5, a, b)
	g.state_t = 1.0
	var path := _temp_playbook()
	var book := _book_at(path)
	var scr := _call_panel(g, a, book, PlayCallScreen.Where.CENTRE)
	var was := scr._signature
	_ok(scr._sign() == was and was.begins_with("O|%d|" % PlayCallScreen.Level.FORMATIONS), "a panel that has just been laid out is up to date (%s)" % was.left(40))
	_ok(book.save_formation("Trips", _trips()) == "" and book.save_play("Slants", "Trips", _trips(), _routes()) == "", "a second Slants, in a formation of their own")
	g.plays = OffensePlaybook.with_saved(book.play_data())
	_ok(scr._sign() != was, "a play of an old name in a new formation changes the cards")
	scr.rebuild()
	var with_trips := scr._signature
	_ok(scr._sign() == with_trips and "own:trips=own:own\ntrips\nslants" in with_trips and "shotgun.slants" in with_trips, "each formation is there with the ids of its plays")
	_ok(book.save_formation("Bunch", _bunch()) == "" and book.save_play("Slants", "Bunch", _bunch(), _routes(), CustomPlaybook.key("own", "Trips", "Slants")) == "", "the play is moved to another formation")
	g.plays = OffensePlaybook.with_saved(book.play_data())
	_ok(scr._sign() != with_trips and _named_in(g.plays, "Slants").size() == 2, "the cards change again, with the names as they were")
	scr.rebuild()
	var settled := scr._signature
	_spot(g, 60.0, 4)
	_ok(scr._sign() != settled, "fourth down, with a punt and a field goal on offer, changes them")
	_spot(g, 60.0, 1)
	_ok(scr._sign() == settled, "and first down changes them back")
	scr.press("move_right")
	_ok(scr._sign() == settled, "moving the cursor changes nothing")
	_tap_panel(scr, "confirm")
	_ok(scr.level() == PlayCallScreen.Level.PLAYS and scr._signature != settled and scr._sign() == scr._signature, "opening a formation does, and the panel knows it has")
	g.input = b
	g.def_input = a
	_ok(scr._sign() != scr._signature and scr._sign().begins_with("D|"), "and so does going over to defense")
	scr.free()
	g.queue_free()
	_remove_playbook(path)


## The panel asks for the formation, then the play: what each press does at
## each of the two, for both sides of the ball.
func test_call_screen_levels() -> void:
	InputSetup.ensure()
	var forms: int = PlayCallScreen.Level.FORMATIONS
	var plays_level: int = PlayCallScreen.Level.PLAYS
	var path := _temp_playbook()
	var book := _book_at(path)
	var nickel := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0), "SS": Vector2(6.0, 5.0)})
	_ok(book.save_formation("Trips", _trips()) == "" and book.save_play("Mesh", "Trips", _trips(), _routes()) == "" and book.save_play("Mesh", "Shotgun", Formations.shotgun(), _routes({"X": "curl"})) == "", "two plays called Mesh, in two formations")
	_ok(book.save_def_formation("Big Nickel", nickel) == "" and book.save_def_play("Cover 3", "Big Nickel", nickel, _jobs()) == "", "and a Cover 3 in a front of their own")
	var a := HumanInput.new()
	var b := HumanInput.new()
	var g := _game(9, a, b)
	g.plays = OffensePlaybook.with_saved(book.play_data())
	_ok(_group_names(g.plays) == Formations.built_in().keys() + ["Trips"], "the offense has every formation there is")
	g.plays = g.plays.filter(func(p: PlayData) -> bool: return p.formation not in Formations.LATER)      # three are enough to walk through
	g.user_def_plays = DefensePlaybook.with_saved(book.def_play_data())
	var off := _call_panel(g, a, book, PlayCallScreen.Where.LEFT)
	var def := _call_panel(g, b, book, PlayCallScreen.Where.RIGHT)
	_ok(not off.on_defense() and def.on_defense(), "one panel is the offense's and one the defense's")

	# Formations first.
	_ok(off.level() == forms and _card_names(off) == ["Singleback", "Shotgun", "Trips", "QB kneel", "Special teams"] and off.selected == 0, "the offense is offered its formations: the game's, then theirs, then the knee and the kicks %s" % [_card_names(off)])
	_ok(off.cards.size() == off._items.size() and off.arts.size() == off.cards.size(), "one card each, with a picture")
	_ok(off.arts[1].play != null and off.arts[1].play.positions == Formations.shotgun() and off.arts[1].play.assign.is_empty(), "a formation's picture is where it lines up, with no play drawn on it")
	var gun_plays := _named_in(g.plays, "Mesh").size() + OffensePlaybook.for_people().filter(func(p: PlayData) -> bool: return p.formation == "Shotgun").size() - 1
	_ok(off._tag(off._items[1]) == "%d plays" % gun_plays and off._tag(off._items[2]) == "1 play", "and each says how many plays it holds (%s, %s)" % [off._tag(off._items[1]), off._tag(off._items[2])])
	_ok(def.level() == forms and _card_names(def) == DefFormations.built_in().keys() + ["Big Nickel", "Special teams"], "the defense is offered its fronts the same way %s" % [_card_names(def)])
	_ok(def.arts[0].def_play != null and def.arts[0].shown_positions() == DefFormations.base(), "drawn as they stand")
	_ok("Inside Zone" in off.blurb.text and "Enter" in off.blurb.text, "under the cards: the plays in the formation the cursor is on, and the buttons (%s)" % off.blurb.text)

	# Nothing can be picked in the first moments, while the last play's presses die away.
	g.state_t = 0.1
	_tap_panel(off, "confirm")
	_tap_panel(off, "designer_next")
	_ok(off.level() == forms and off.selected == 0, "a press as the panel comes up picks nothing and steps nowhere")
	g.state_t = 1.0

	# Stepping, opening, and the press that opens not calling as well.
	off.press("move_right")
	_ok(off.selected == 1 and def.selected == 0, "moving one panel's cursor leaves the other's alone")
	_tap_panel(off, "designer_next")
	_ok(off.selected == 2 and off.level() == forms, "the next-formation button steps the cursor among the formations")
	_tap_panel(off, "designer_next")
	_tap_panel(off, "designer_prev")
	_ok(off.selected == 2, "round the end and back")
	_tap_panel(off, "designer_prev")
	_tap_panel(off, "btn_east")
	_ok(off.selected == 1 and off.level() == forms and not off.back(), "back does nothing where there is nowhere to go back to")
	_tap_panel(off, "confirm")
	_ok(off.level() == plays_level and off.open_group() == "b:shotgun" and g.pending_play == null, "confirm on a formation opens it and calls nothing")
	_ok(_card_names(off).size() == gun_plays and off._items.all(func(p: Variant) -> bool: return p is PlayData and p.formation == "Shotgun"), "its plays are the cards now")
	_ok(off.selected == 0 and off._cool > 0.0 and not off._crumb.disabled and off._crumb.text == PlayCallScreen.BACK and off._trail.text.begins_with("Shotgun"), "the way back is offered, and it says where they are (%s)" % off._trail.text)
	_ok(off._tag(off._items[0]) == PlayCallScreen.kind_label(off._items[0]), "a play's card does not say its formation again (%s)" % off._tag(off._items[0]))
	off.press("confirm")
	_ok(g.pending_play == null and off.level() == plays_level, "the press that opened it cannot call a play as well")
	off.press("btn_east")
	_ok(off.level() == plays_level, "nor go straight back")
	g.state_t = 0.1
	_tap_panel(off, "btn_east")
	_tap_panel(off, "designer_next")
	off._on_crumb()
	_ok(off.level() == plays_level and off.open_group() == "b:shotgun", "and a button still down from the last play does not leave the formation")
	g.state_t = 1.0
	off.press("move_right")
	_ok(off.selected == 1, "though the cursor moves at once")

	# Back, and from formation to formation.
	_tap_panel(off, "btn_east")
	_ok(off.level() == forms and off.selected == 1 and off._crumb.disabled, "back shows the formations again, with the cursor on the one that was open")
	_tap_panel(off, "confirm")
	_ok(off.level() == plays_level and off.selected == 1, "opened again, the cursor is where it was left")
	_put_on(off, "Mesh")
	var gun_mesh := off.selected
	_tap_panel(off, "designer_next")
	_ok(off.open_group() == "own:trips" and _card_names(off) == ["Mesh"] and off._trail.text.begins_with("Trips"), "the next-formation button turns to the next formation's plays %s" % [_card_names(off)])
	_tap_panel(off, "designer_next")
	_ok(off.open_group() == PlayCallScreen.SPECIAL_KEY, "past the last formation, the special teams")
	_tap_panel(off, "designer_next")
	_ok(off.open_group() == "b:singleback", "round the end to the first")
	_tap_panel(off, "designer_prev")
	_tap_panel(off, "designer_prev")
	_tap_panel(off, "designer_prev")
	_ok(off.open_group() == "b:shotgun" and off.selected == gun_mesh, "and back, to the play the cursor was on there")
	off._cool = 0.0
	off._on_crumb()
	_ok(off.level() == forms, "the button over the cards goes back for whoever has the mouse")
	var mouse := InputEventMouseMotion.new()
	off._on_card_input(mouse, 2)
	_ok(off.selected == 1, "a card that turns up under a mouse lying still does not take the cursor")
	mouse.relative = Vector2(2.0, 1.0)
	off._on_card_input(mouse, 2)
	_ok(off.selected == 2 and off.level() == forms, "the mouse moving over a card puts the cursor on it")
	off._select(1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	off._cool = 0.0
	off._on_card_input(click, 2)
	_ok(off.open_group() == "own:trips" and g.pending_play == null, "a click on a formation opens it")
	off._on_card_input(click, 0)
	_ok(g.pending_play == null, "and a second click straight after does not call a play")

	# Two plays of one name: each card calls its own.
	var trips_mesh: PlayData = PlayPick.pick(g.plays, "Trips/Mesh")["play"]
	var gun_mesh_play: PlayData = PlayPick.pick(g.plays, "Shotgun/Mesh")["play"]
	_tap_panel(off, "confirm")
	_ok(g.pending_play == trips_mesh and off._locked(), "Mesh called from Trips is the Trips play")
	off.press("move_right")
	_tap_panel(off, "btn_east")
	_ok(off.level() == plays_level, "once the call is in, the panel takes no more presses")
	g.pending_play = null
	_tap_panel(off, "designer_prev")
	_ok(off.open_group() == "b:shotgun" and off._items[off.selected] == gun_mesh_play, "the other Mesh is a card in the other formation")
	_tap_panel(off, "confirm")
	_ok(g.pending_play == gun_mesh_play and g.pending_play.id != trips_mesh.id, "and that card calls that play")
	g.pending_play = null

	# The defense may look through its calls, but not make one before the offense has.
	_ok(def.waiting() and def.look() == PlayCallScreen.NOT_YET, "the defense is told to wait")
	_ok(def.go_to("b:4-3 base"), "it can open a front")
	_tap_panel(def, "confirm")
	_ok(g.pending_def == null and not def._locked(), "but nothing is called with it")
	g.pending_play = gun_mesh_play
	_ok(not def.waiting() and def.look().begins_with("11 PERSONNEL") and not def.look().contains("Mesh") and not def.look().contains("Shotgun"), "then it sees who came on, and not what for (%s)" % def.look())

	# The same on defense, where the game itself has several calls of one name.
	var called := {}
	for grp: Dictionary in def._groups.duplicate():
		var want: Array = (grp["plays"] as Array).filter(func(d: DefPlayData) -> bool: return d.name == "Cover 3")
		if want.is_empty():
			continue
		_ok(def.go_to(grp["key"]) and def.level() == plays_level and def.open_group() == grp["key"], "%s can be opened" % grp["label"])
		_put_on(def, "Cover 3")
		_tap_panel(def, "confirm")
		_ok(g.pending_def == want[0] and g.pending_def.formation == (want[0] as DefPlayData).formation, "Cover 3 called from %s is that front's" % grp["label"])
		called[g.pending_def.id] = true
		g.pending_def = null
		g.state = FootballMatch.State.PLAY_CALL
		g.state_t = 1.0
	g.pending_play = null
	_ok(called.size() >= 4 and called.has("own:own\nbig nickel\ncover 3") and called.has("4_3_base.cover_3"), "every Cover 3 there is was called by its own card %s" % [called.keys()])
	_ok(def._flip_button != null and not def.flipped, "the defense has nothing to flip")
	def.flip()
	_ok(not def.flipped, "and its flip button does nothing")

	# Each side of the ball keeps its own place.
	_ok(off.level() == plays_level and off.open_group() == "b:shotgun" and def.open_group() == "own:big nickel", "the two panels are each where they were put")
	g.input = b
	g.def_input = a
	_ok(off._sign() != off._signature, "the ball changes hands: the cards are out of date")
	off.rebuild()
	def.rebuild()
	_ok(off.on_defense() and off.level() == forms and _card_names(off) == DefFormations.built_in().keys() + ["Big Nickel", "Special teams"], "a panel that goes over to defense starts on the fronts")
	_ok(not def.on_defense() and def.level() == forms and _card_names(def) == ["Singleback", "Shotgun", "Trips", "QB kneel", "Special teams"], "and the other on the offense's formations")
	_ok(off.go_to("b:nickel 4-2-5") and off.open_group() == "b:nickel 4-2-5", "it opens a front")
	off.press("move_down")
	var nickel_card := off.selected
	g.input = a
	g.def_input = b
	off.rebuild()
	def.rebuild()
	_ok(off.level() == plays_level and off.open_group() == "b:shotgun" and off._items[off.selected] == gun_mesh_play, "back on offense, the panel opens on the formation and the play it last called")
	_ok(def.open_group() == "own:big nickel" and def._items[def.selected].name == "Cover 3", "and the defense's on its own")
	g.input = b
	g.def_input = a
	off.rebuild()
	_ok(off.open_group() == "b:nickel 4-2-5" and off.selected == nickel_card and nickel_card > 0, "and on defense again, where it was on defense")
	g.input = a
	g.def_input = b
	off.rebuild()
	def.rebuild()

	# The kicks are called straight from the formations.
	_spot(g, 60.0, 4)
	_ok(off._sign() != off._signature and def._sign() != def._signature, "fourth down changes what both sides are offered")
	off.rebuild()
	_ok(off.level() == forms and _card_names(off).slice(0, 2) == ["Punt", "Field Goal"] and _card_names(off).slice(-4) == ["Singleback", "Shotgun", "Trips", "QB kneel"] and off.selected == 0, "fourth down goes back to the formations, with the kicks in front of them %s" % [_card_names(off)])
	_ok(off._items[0] is PlayData and off._tag(off._items[0]) == "Special teams" and off._tag(off._items[1]).ends_with("yards"), "as cards that say what they are")
	_tap_panel(off, "designer_next")
	_tap_panel(off, "confirm")
	_ok(g.pending_play != null and g.pending_play.kind == "field_goal" and off.level() == forms, "a kick is called with one press")
	g.pending_play = null
	_ok(off.go_to("special.punt") and off.selected == 0 and off.level() == forms, "and can be gone to by what it is known by")
	_spot(g, 60.0, 1)
	off.rebuild()
	_ok(off.level() == forms and _card_names(off)[off.selected] == "Shotgun" and off._items.size() == 5, "when the kicks go, the cursor is on the formation last used")
	_tap_panel(off, "confirm")
	_ok(off.open_group() == "b:shotgun" and off._items[off.selected] == gun_mesh_play, "and one press is back at the play")
	g.drive.is_try = true
	off.rebuild()
	def.rebuild()
	_ok(off.level() == forms and off._items[0] is PlayData and off._items[0].kind == "pat" and off.selected == 0 and off._tag(off._items[0]) == "1 point", "a try opens on the extra point")
	_ok(def.level() == forms and _card_names(def).slice(0, 2) == ["Kick Block", "Kick Safe"] and _card_names(def).has("Big Nickel"), "and the defense on its calls against a kick, in front of its fronts %s" % [_card_names(def)])
	_ok(off.go_to(trips_mesh) and off._tag(off._items[off.selected]) == "2 points", "any other play is for two")
	g.drive.is_try = false
	off.rebuild()

	# Opening on a play that has just been saved, or asked for.
	_ok(off.level() == forms, "the try over, the formations again")
	off.rebuild(trips_mesh.id)
	_ok(off.open_group() == "own:trips" and off._items[off.selected] == trips_mesh, "the panel opens on a play it is told to, in that play's formation")
	_ok(off.go_to(gun_mesh_play.id) and off._items[off.selected] == gun_mesh_play and off.go_to(trips_mesh) and off._items[off.selected] == trips_mesh, "by its id or the play itself")
	_ok(not off.go_to("4_3_base.cover_3") and not off.go_to("no such play") and off._items[off.selected] == trips_mesh, "one the other side calls, or nobody does, moves nothing")
	off.rebuild("no such play")
	_ok(off._items[off.selected] == trips_mesh, "nor does making the cards again for it")

	# A formation that goes takes the panel back to the ones there are.
	g.plays = OffensePlaybook.for_people()
	_ok(off._sign() != off._signature, "the playbook changes")
	off.rebuild()
	_ok(off.level() == forms and _card_names(off) == Formations.built_in().keys() + ["QB kneel", "Special teams"] and off.selected == 0, "the formation that was open is gone, so the formations are shown %s" % [_card_names(off)])

	# Flipping turns the formations round as well as the plays.
	g.plays = OffensePlaybook.with_saved(book.play_data())
	off.rebuild()
	_tap_panel(off, "flip")
	var trips_card := _card_names(off).find("Trips")
	_ok(off.flipped and is_equal_approx((off.arts[trips_card].play.positions["Z"] as Vector2).x, -(_trips()["Z"] as Vector2).x), "flipped, a formation's picture is the other way round")
	_ok(off.go_to(trips_mesh), "the play is found")
	_tap_panel(off, "confirm")
	_ok(g.pending_play != null and g.pending_play.flipped and g.pending_play.id == trips_mesh.id, "and the play called is the flipped one")

	# The buttons, in the names of whatever is in their hands.
	for style: int in [Glyphs.Style.KEYBOARD, Glyphs.Style.XBOX, Glyphs.Style.PLAYSTATION]:
		var first := PlayCallScreen.hints(forms, style)
		var second := PlayCallScreen.hints(plays_level, style)
		var names: Array = [Glyphs.label("confirm", style), Glyphs.label("east", style), Glyphs.label("bumpers", style)]
		_ok(names[0] in first and names[2] in first and Glyphs.label("move", style) in first, "%s: the formations say how to move, pick and step (%s)" % [Glyphs.style_name(style), first])
		_ok(names[0] in second and names[1] in second and names[2] in second, "%s: the plays say how to call, go back and change formation (%s)" % [Glyphs.style_name(style), second])
	_ok("Cross" in PlayCallScreen.hints(plays_level, Glyphs.Style.PLAYSTATION) and "Circle" in PlayCallScreen.hints(plays_level, Glyphs.Style.PLAYSTATION) and "B" in PlayCallScreen.hints(plays_level, Glyphs.Style.XBOX).split(" "), "a pad's buttons by their own names")
	off.free()
	def.free()
	g.queue_free()
	_remove_playbook(path)


# ------------------------------------------------------------------ a play is known by its formation and its name

## Writes a playbook file exactly as it is given, for the loader to read.
## Returns what was written.
func _write_book(path: String, data: Dictionary) -> String:
	_remove_playbook(path)
	var text := JSON.stringify(data, "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return text


## The playbook at `path`, loaded. `later` names what a later build of the
## game might come with, on top of what this one does: list -> names, and for
## the two lists of plays their keys.
func _book_at(path: String, later: Dictionary = {}) -> CustomPlaybook:
	var book := CustomPlaybook.new(path)
	for k: String in later:
		(book.built[k] as Array).append_array(later[k])
	book.load_file()
	return book


## What a file says, with its keys in order, so that two files can be told
## apart by what is in them and not by how they are laid out.
func _said(text: String) -> String:
	var json := JSON.new()
	return JSON.stringify(json.data, "", true) if json.parse(text) == OK else "(cannot be read)"


func _read_book(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		return json.data
	return {}


## Spots as a file has them.
func _spots_json(positions: Dictionary) -> Dictionary:
	var out := {}
	for role: String in positions:
		var at: Vector2 = positions[role]
		out[role] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]
	return out


## Where everybody in every saved play lines up, and what he does: id -> all of it.
func _line_ups(book: CustomPlaybook) -> Dictionary:
	var out := {}
	var trips := OffensePlaybook.custom_pass("T", "Trips", _trips(), _routes())
	for d: DefPlayData in book.def_play_data():
		var all := ""
		for n: String in _fields(d):
			if n not in ["shown"]:
				all += "%s=%s\n" % [n, var_to_str(d.get(n))]
		out[d.id] = all + var_to_str(d.resolve(OffensePlaybook.slants())) + var_to_str(d.resolve(trips))
	for p: PlayData in book.play_data():
		var all := ""
		for n: String in _fields(p):
			if n not in ["shown"]:
				all += "%s=%s\n" % [n, var_to_str(p.get(n))]
		out[p.id] = all + var_to_str(p.at_snap())
	return out


## "in name [formation]" for every play in a list: whose formation each is in.
func _whose(list: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in list:
		out.append("%s %s [%s]" % [e["in"], e["name"], e["formation"]])
	return out


func _named_in(list: Array, name: String) -> Array:
	return list.filter(func(p: Variant) -> bool: return p.name == name)


## A call the game might one day come with, under a name of its choosing.
func _built_call(name: String, formation: String, positions: Dictionary) -> DefPlayData:
	var d := DefensePlaybook.custom(name, formation, positions, _jobs())
	d.id = "later.%s" % name.to_lower().replace(" ", "_")
	return d


## Whatever is in a file when the game takes a name for something of its own
## was there first. It loads, it keeps its name, it is played as it was, and
## it says on screen whose it is.
func test_clash_keeps_mine() -> void:
	var path := _temp_playbook()
	var front := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0), "SS": Vector2(6.0, 5.0)})
	var curl := OffensePlaybook.curl_flat()
	var blocks: Dictionary = _counter_spec(Formations.shotgun())["blocks"]
	# Written by an older build, every name in it now one of the game's own.
	var text := _write_book(path, {
		"version": 3,
		"formations": [{"name": "Shotgun", "positions": _spots_json(_trips())}],
		"plays": [
			{"name": "Slants", "formation": "Shotgun", "positions": _spots_json(_trips()), "routes": _routes(), "motion": {}},
			{"name": curl.name, "formation": curl.formation, "positions": _spots_json(Formations.singleback()), "routes": _routes(), "motion": {}},
		],
		"schemes": [{"name": "Power", "blocks": blocks, "toward": -1}],
		"def_formations": [{"name": "Prevent", "positions": _spots_json(front)}],
		"def_plays": [
			{"name": "Deep", "formation": "Prevent", "positions": _spots_json(front), "assigns": _jobs()},
			{"name": "Cover 3", "formation": "4-3 Base", "positions": _spots_json(DefFormations.base()), "assigns": _jobs({"SS": "hook_mid"})},
		],
	})
	_ok(curl.formation == "Singleback" and curl.id == "singleback.curl_flat", "the built-in play the saved one shares a name with is where it always was")
	var book := _book_at(path)
	_ok(book.problems.is_empty(), "a file full of built-in names loads without complaint %s" % [book.problems])
	_ok(book.formations.size() == 1 and book.plays.size() == 2 and book.schemes.size() == 1 and book.def_formations.size() == 1 and book.def_plays.size() == 2, "and all of it is there")
	_ok(book.set_aside.is_empty() and Checker.findings(_read_book(path), book).is_empty(), "nothing in it is set aside or left out %s" % [Checker.findings(_read_book(path), book)])
	_ok(FileAccess.get_file_as_string(path) == text, "and loading does not touch the file")
	_ok(book.formations[0].get("shown") == "Shotgun (yours)" and book.def_formations[0].get("shown") == "Prevent (yours)" and book.schemes[0].get("shown") == "Power (yours)", "a formation and a scheme of theirs with a built-in name say whose they are")
	_ok(_whose(book.plays) == ["own Slants [Shotgun]", "built %s [Singleback]" % curl.name], "a play is in their own formation of that name before the game's %s" % [_whose(book.plays)])
	_ok(_whose(book.def_plays) == ["own Deep [Prevent]", "built Cover 3 [4-3 Base]"], "and so is a call %s" % [_whose(book.def_plays)])

	var plays := book.play_data()
	_ok(plays[0].name == "Slants" and plays[0].shown == "" and plays[0].own and plays[0].id == "own:own\nshotgun\nslants", "their Slants is in their own Shotgun: another play from the game's")
	_ok(CustomPlaybook.formation_shown(plays[0]) == "Shotgun (yours)", "and its formation is shown as theirs")
	_ok(plays[1].name == curl.name and plays[1].shown == curl.name + " (yours)" and plays[1].id != curl.id, "the one that is the very play the game has is shown as theirs (%s)" % plays[1].shown)
	var offered := OffensePlaybook.with_saved(plays)
	_ok(_named_in(offered, "Slants").size() == 2, "both Slants are offered")
	_ok(_named_in(offered, curl.name).size() == 1 and _named_in(offered, curl.name)[0].own, "and theirs stands in for the game's where it is the same play")
	_ok(offered.size() == OffensePlaybook.for_people().size() + 1, "nothing else is dropped (%d)" % offered.size())
	var calls := book.def_play_data()
	_ok(calls[1].name == "Cover 3" and calls[1].shown == "Cover 3 (yours)" and calls[1].own and calls[1].src == "built", "their Cover 3 keeps its name, and is shown as theirs")
	_ok(calls[1].assign["SS"]["type"] == "zone" and calls[0].formation == "Prevent" and (calls[0].positions["FS"] as Vector2).is_equal_approx(Vector2(0.0, 18.0)), "both calls are as they were drawn")
	var called := DefensePlaybook.with_saved(calls)
	var base_threes := _named_in(called, "Cover 3").filter(func(c: DefPlayData) -> bool: return c.formation == "4-3 Base")
	_ok(base_threes.size() == 1 and base_threes[0].own and called.size() == DefensePlaybook.for_people().size() + 1, "they are offered the base front's Cover 3 once, their version, and every other call (%d)" % called.size())
	var groups := PlayGroups.build(called, book.def_formations, DefFormations.built_in())
	var mine := groups.filter(func(g: Dictionary) -> bool: return g["key"] == "own:prevent")
	_ok(mine.size() == 1 and mine[0]["label"] == "Prevent (yours)" and mine[0]["plays"].size() == 1 and mine[0]["plays"][0].name == "Deep", "their Prevent is a formation of its own on the call screen")

	# What they have keeps its name when it is edited; nothing new may take one.
	_ok(book.save_def_formation("Prevent", _moved(front, {"FS": Vector2(0.0, 17.0)}), "Prevent") == "", "their Prevent can be edited under its name")
	_ok(book.save_def_play("Cover 3", "4-3 Base", DefFormations.base(), _jobs(), CustomPlaybook.key("built", "4-3 Base", "Cover 3")) == "" and book.def_plays.size() == 2, "and so can their Cover 3")
	_ok(book.save_play("Slants", "Shotgun", _trips(), _routes({"X": "curl"}), CustomPlaybook.key("own", "Shotgun", "Slants")) == "" and book.plays.size() == 2, "and their Slants")
	_ok(book.save_scheme("Power", blocks, 1) == "" and book.schemes.size() == 1, "and their scheme")
	_ok(book.save_def_formation("4-3 Pressure", front) != "" and book.save_formation("Singleback", _trips()) != "", "a new formation still cannot take a built-in name")
	_ok(book.save_def_play("Cover 2", "4-3 Base", DefFormations.base(), _jobs()) != "" and book.save_scheme("Counter", blocks, 1) != "", "nor a new call or scheme")
	_ok(FileAccess.get_file_as_string(path + ".bak") == text, "the file the older build wrote is kept, to the byte")
	var again := _book_at(path)
	_ok(again.problems.is_empty() and int(_read_book(path).get("version", 0)) == CustomPlaybook.VERSION, "what was saved is a file of this version that loads %s" % [again.problems])
	_ok(_whose(again.plays) == _whose(book.plays) and _whose(again.def_plays) == _whose(book.def_plays) and again.schemes.size() == 1 and again.def_formations.size() == 1, "with every play where it was")
	_ok(not FileAccess.file_exists(path + ".bak2") and not again.will_back_up(), "and it is not backed up a second time")
	_remove_playbook(path)

	# The same for names the game has not taken yet. Each saved file is loaded
	# as this build has it, and again as a later one would that came with a
	# formation, a call, a play and a scheme of every name in the file.
	var k := func(formation: String, name: String) -> String: return CustomPlaybook.key("built", formation, name)
	var cases := {
		"playbook_v3_under.json": {
			"def_formations": ["4-3 Under", "Big Nickel"], "formations": ["Trips Right"], "schemes": ["My Blocks"],
			"def_plays": [k.call("4-3 Under", "4-3 Under Cover 2"), k.call("4-3 Under", "4-3 Under Cover 3"), k.call("Big Nickel", "Big Nickel Fire")],
			"plays": [k.call("Trips Right", "Trips Flood"), k.call("Singleback", "Single Iso"), k.call("Shotgun", "Gun Mesh")],
		},
		"playbook_v3_clash.json": {
			"def_formations": ["4-3 Over", "Nickel 4-2-5", "Bear 46", "Under Front"], "formations": ["Heavy Wing"], "schemes": ["My Trap"],
			"def_plays": [k.call("4-3 Over", "Sam Fire Zone"), k.call("Prevent", "Prevent Quarters"), k.call("Bear 46", "Bear Zero")],
			"plays": [k.call("Singleback", "Power"), k.call("Shotgun", "Draw"), k.call("Shotgun", "RB Screen"), k.call("Heavy Wing", "Trap")],
		},
	}
	for file: String in cases:
		var raw := _fixture_json(file)
		var copy := _fixture_copy(file)
		if raw.is_empty() or copy == "":
			_remove_playbook(copy)
			continue
		var later: Dictionary = cases[file]
		var now := _book_at(copy)
		var then := _book_at(copy, later)
		_ok(then.problems.is_empty() and then.set_aside.is_empty(), "%s: a build that has taken its names still loads it without complaint %s" % [file, then.problems])
		_ok(JSON.stringify(_book_parts(then)) == JSON.stringify(_book_parts(now)), "%s: and loads all of it, exactly as this one does" % file)
		_ok(Checker.findings(raw, then).is_empty(), "%s: with nothing left out %s" % [file, Checker.findings(raw, then)])
		_ok(_whose(then.plays) == _whose(now.plays) and _whose(then.def_plays) == _whose(now.def_plays), "%s: every play is in the formation it was in: theirs, where they have one of that name" % file)
		_ok(_line_ups(then) == _line_ups(now) and _line_ups(now).size() == now.plays.size() + now.def_plays.size(), "%s: and everybody lines up and plays as before" % file)
		for name: String in later["def_formations"]:
			var at := CustomPlaybook.find(then.def_formations, name)
			_ok(at >= 0 and then.def_formations[at].get("shown") == name + " (yours)" and now.def_formations[at].has("shown") == DefFormations.built_in().has(name), "%s: their %s is shown as theirs, by a build that has one of its own" % [file, name])
		var theirs := then.def_play_data()
		for d: DefPlayData in theirs:
			var same_play: bool = k.call(d.formation, d.name) in later["def_plays"] and d.src == "built"
			_ok(d.own and d.shown == (d.name + " (yours)" if same_play else ""), "%s: %s is %s" % [file, d.name, "shown as theirs" if same_play else "shown plainly, being in a formation of their own"])
		# The later build's own calls of those names, in its own formations of those names.
		var shipped := DefensePlaybook.for_people()
		for key: String in later["def_plays"]:
			var e := now.def_plays[CustomPlaybook.find(now.def_plays, key.get_slice("\n", 2))]
			# Unless this build already comes with that very call.
			if not shipped.any(func(d: DefPlayData) -> bool: return CustomPlaybook.key("built", d.formation, d.name) == key):
				shipped.append(_built_call(e["name"], e["formation"], e["positions"]))
		var both := DefensePlaybook.merged(shipped, theirs)
		var stood_in := theirs.filter(func(d: DefPlayData) -> bool: return d.shown != "").size()
		_ok(both.size() == shipped.size() + theirs.size() - stood_in, "%s: every call of theirs is offered beside the game's, and only the very same play stands in for one (%d, %d standing in)" % [file, both.size(), stood_in])
		for d: DefPlayData in theirs:
			_ok(both.has(d), "%s: %s is still theirs to call" % [file, d.name])
		var fronts := DefFormations.built_in()
		for name: String in later["def_formations"]:
			fronts[name] = DefFormations.base()
		var sorted := PlayGroups.build(both, then.def_formations, fronts)
		for name: String in later["def_formations"]:
			var own_group := sorted.filter(func(g: Dictionary) -> bool: return g["key"] == "own:" + name.to_lower())
			var has: int = now.def_plays.filter(func(e: Dictionary) -> bool: return e["formation"] == name).size()
			_ok(own_group.size() == 1 and own_group[0]["label"] == name + " (yours)" and own_group[0]["plays"].size() == has and has > 0, "%s: their %s and its %d plays are a formation of their own beside the game's" % [file, name, has])
		# And it is all still there once that build has saved the file.
		_ok(then.save() == "" and FileAccess.get_file_as_string(copy + ".bak") == _fixture_text(file), "%s: saved by that build, the old file is kept to the byte" % file)
		var after := _book_at(copy, later)
		_ok(after.problems.is_empty() and JSON.stringify(_book_parts(after)) == JSON.stringify(_book_parts(now)) and _line_ups(after) == _line_ups(now), "%s: and nothing in the new one has changed %s" % [file, after.problems])
		_remove_playbook(copy)

	# The owner's own case, said plainly: a "4-3 Under" of theirs with plays
	# in it, and a game that now has a "4-3 Under".
	var under := _fixture_copy("playbook_v3_under.json")
	if under != "":
		var theirs := _book_at(under, {"def_formations": ["4-3 Under"]})
		var kept := theirs.def_play_data().filter(func(d: DefPlayData) -> bool: return d.formation == "4-3 Under")
		_ok(CustomPlaybook.find(theirs.def_formations, "4-3 Under") >= 0 and kept.size() == 3, "a built-in 4-3 Under drops neither their formation nor the three plays in it")
		_ok(kept.all(func(d: DefPlayData) -> bool: return d.src == "own" and d.validate().is_empty()), "and the plays are still in theirs")
	_remove_playbook(under)


## Two plays may have one name when they are in different formations, on
## either side of the ball. Each is saved, loaded, offered and called as itself.
func test_same_name_two_formations() -> void:
	var path := _temp_playbook()
	var book := _book_at(path)
	var nickel := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0), "SS": Vector2(6.0, 5.0)})
	var key := func(src: String, formation: String, name: String) -> String: return CustomPlaybook.key(src, formation, name)
	_ok(key.call("own", "Big Nickel", "Cover 3") == "own\nbig nickel\ncover 3" and key.call("own", "BIG nickel", "cover 3") == key.call("own", "Big Nickel", "Cover 3"), "a play is known by whose formation it is in, the formation and its name, whatever the capitals")
	_ok(key.call("own", "Big Nickel", "Cover 3") != key.call("built", "Big Nickel", "Cover 3"), "and the same label is another formation when it is somebody else's")
	_ok(book.save_def_formation("Big Nickel", nickel) == "", "a formation of their own")
	_ok(book.save_def_play("Cover 3", "Big Nickel", nickel, _jobs()) == "", "Cover 3 can be saved in it")
	_ok(book.save_def_play("Cover 3", "4-3 Pressure", DefFormations.pressure(), _jobs({"MLB": "rush"})) == "" and book.def_plays.size() == 2, "and again in a built-in formation the game has no Cover 3 in")
	var refused := book.save_def_play("Cover 3", "4-3 Base", DefFormations.base(), _jobs())
	_ok(refused == "Cover 3 is a built-in name in 4-3 Base. Pick another.", "where the game has one, it says so (%s)" % refused)
	refused = book.save_def_play("cover 3", "Big Nickel", nickel, _jobs())
	_ok(refused == "There is already a play called Cover 3 in Big Nickel." and book.def_plays.size() == 2, "and a second in one formation is refused by name (%s)" % refused)
	_ok(_whose(book.def_plays) == ["own Cover 3 [Big Nickel]", "built Cover 3 [4-3 Pressure]"], "the two are in different formations %s" % [_whose(book.def_plays)])
	_ok(CustomPlaybook.find_key(book.def_plays, key.call("built", "4-3 Pressure", "Cover 3")) == 1 and CustomPlaybook.find_key(book.def_plays, key.call("own", "4-3 Pressure", "Cover 3")) == -1, "and each is found by its key")

	# Editing one by its bare name means the one in that formation.
	_ok(book.save_def_play("Cover 3", "Big Nickel", nickel, _jobs({"SS": "hook_mid"}), "Cover 3") == "" and book.def_plays.size() == 2, "a bare name means the play of that name in the formation given")
	_ok(book.def_plays[0]["assigns"]["SS"] == "hook_mid" and book.def_plays[1]["assigns"]["SS"] == "deep_half_right" and book.def_plays[1]["assigns"]["MLB"] == "rush", "and only that one is changed")
	refused = book.save_def_play("Cover 3", "Prevent", DefFormations.prevent(), _jobs(), "Cover 3")
	_ok(refused == "Two plays are called Cover 3." and book.def_plays.size() == 2, "where there is none of that name it cannot tell which is meant (%s)" % refused)
	_ok(book.save_def_play("Cover 3", "Prevent", DefFormations.prevent(), _jobs(), key.call("built", "4-3 Pressure", "Cover 3")) == "" and _whose(book.def_plays) == ["own Cover 3 [Big Nickel]", "built Cover 3 [Prevent]"], "a key says which, and that play moves to the new formation %s" % [_whose(book.def_plays)])
	_ok(book.save_def_play("Robber", "Prevent", DefFormations.prevent(), _jobs(), "Robber") == "" and book.def_plays.size() == 3, "a name that is nobody's replaces nothing")
	_ok(book.save_def_play("Thief", "4-3 Base", DefFormations.base(), _jobs(), "Robber") == "" and book.def_plays.size() == 3 and _whose(book.def_plays)[2] == "built Thief [4-3 Base]", "and the only play of a name is found by it wherever it is %s" % [_whose(book.def_plays)])

	# The same on offense.
	_ok(book.save_formation("Trips", _trips()) == "" and book.save_play("Mesh", "Trips", _trips(), _routes()) == "" and book.save_play("Mesh", "Shotgun", Formations.shotgun(), _routes({"X": "curl"})) == "", "two passes called Mesh, in two formations")
	_ok(book.save_run("Mesh", "Singleback", Formations.singleback(), _counter_spec(Formations.singleback())) == "" and book.plays.size() == 3, "and a run")
	_ok(book.save_play("Mesh", "Shotgun", Formations.shotgun(), _routes()) != "" and book.save_run("mesh", "Trips", _trips(), _counter_spec(_trips())) != "" and book.plays.size() == 3, "but one to a formation, pass or run")
	_ok(book.remove(book.plays, "Mesh") != "" and book.plays.size() == 3, "none of them is taken out by its name alone")
	_ok(book.remove_play(book.plays, key.call("built", "Singleback", "Mesh")) == "" and _whose(book.plays) == ["own Mesh [Trips]", "built Mesh [Shotgun]"], "one is taken out by its key, and the others stay %s" % [_whose(book.plays)])

	var again := _book_at(path)
	_ok(again.problems.is_empty() and _whose(again.plays) == _whose(book.plays) and _whose(again.def_plays) == _whose(book.def_plays), "all of them come back from the file %s" % [again.problems])
	var plays := OffensePlaybook.with_saved(again.play_data())
	var calls := DefensePlaybook.with_saved(again.def_play_data())
	var ids := {}
	for p: PlayData in plays:
		ids[p.id] = true
	for d: DefPlayData in calls:
		ids[d.id] = true
	_ok(ids.size() == plays.size() + calls.size() and not ids.has(""), "everything a person may call has an id of its own")
	_ok(_named_in(plays, "Mesh").size() == 2 and _named_in(calls, "Cover 3").size() == _named_in(DefensePlaybook.for_people(), "Cover 3").size() + 2 and _named_in(calls, "Thief").size() == 1, "and every one of them is offered")
	_ok(_named_in(calls, "Cover 3").all(func(d: DefPlayData) -> bool: return d.shown == ""), "none is marked as standing in for the game's: they are other plays")

	# Asking for one by name.
	var mesh: Dictionary = PlayPick.pick(plays, "Mesh")
	_ok(mesh["play"] == null and "Trips/Mesh" in mesh["why"] and "Shotgun/Mesh" in mesh["why"], "a name two plays share picks neither, and says which there are (%s)" % mesh["why"])
	_ok(PlayPick.pick(plays, "Trips/Mesh")["play"] != null and PlayPick.pick(plays, "Trips/Mesh")["play"].formation == "Trips" and PlayPick.pick(plays, "Shotgun/Mesh")["play"].id == "own:built\nshotgun\nmesh", "said with its formation it is found")
	var first: DefPlayData = PlayPick.pick(calls, "Cover 3")["play"]
	_ok(first != null and first.id == "4_3_base.cover_3" and not first.own, "a name the game has always had still means the game's play")
	var theirs: DefPlayData = PlayPick.pick(calls, "Big Nickel/Cover 3")["play"]
	_ok(theirs != null and theirs.own and theirs.assign["SS"]["type"] == "zone", "and theirs is asked for with its formation")
	_ok(PlayPick.pick(calls, "4-3 Base/Cover 3")["play"] == first and PlayPick.pick(calls, "Dime/Cover 3")["play"] == null and PlayPick.pick(calls, "Cover 9")["play"] == null, "a formation or a name there is none of picks nothing")
	_ok(PlayPick.pick(plays, "Slants")["play"] != null and PlayPick.pick(plays, "Shotgun/Slants")["play"] == PlayPick.pick(plays, "Slants")["play"], "and a name only one play has needs no formation")

	# On the cards, two of one name say where each is from.
	_ok(PlayCallScreen.card_name(theirs, calls) == "Cover 3 · Big Nickel" and PlayCallScreen.card_name(first, calls) == "Cover 3 · 4-3 Base", "cards that share a name show their formation (%s)" % PlayCallScreen.card_name(theirs, calls))
	_ok(PlayCallScreen.card_name(PlayPick.pick(calls, "Tampa 2")["play"], calls) == "Tampa 2", "and no other card changes")

	# And on the field each is the play that was called.
	var g := _match(77)
	g.plays = plays
	_call(g, PlayPick.pick(plays, "Trips/Mesh")["play"], theirs)
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_ok(g.play.id == "own:own\ntrips\nmesh" and g.def_play.id == "own:own\nbig nickel\ncover 3", "the plays lined up are the two that were asked for")
	_near(g.off_by_role["Z"].position.x, 18.0, "from the formation that play is in", 0.3)
	_run(g, 40.0, func() -> bool: return g.state == FootballMatch.State.POST_PLAY)
	var r := g.last_result
	_ok(r != null and r.play_id == "own:own\ntrips\nmesh" and r.def_id == "own:own\nbig nickel\ncover 3" and r.def_name == "Cover 3" and r.def_formation == "Big Nickel", "and they are the two written down for it")
	g.queue_free()
	_remove_playbook(path)

	# A report counts each call under its own id, whatever names they share.
	var log: Array[PlayResult] = []
	var cases := [
		["4_3_base.cover_3", "4-3 Base", 2.0], ["own:own\nbig nickel\ncover 3", "Big Nickel", 6.0], ["4_3_base.cover_3", "4-3 Base", 4.0],
		["own:own\n4-3 base\ncover 3", "4-3 Base", 9.0], ["", "4-3 Base", 1.0],
	]
	for c: Array in cases:
		log.append(_logged("run", "inside_zone", c[2], {"def_id": c[0], "def_name": "Cover 3", "def_formation": c[1]}))
	var by_call: Dictionary = SimReport.build(log)["runs"]["by_call"]
	_ok(by_call.keys() == ["Cover 3 [4-3 Base] (4_3_base.cover_3)", "Cover 3 [Big Nickel]", "Cover 3 [4-3 Base] (own:own 4-3 base cover 3)", "Cover 3 [4-3 Base] (Cover 3 [4-3 Base])"], "a report keeps calls apart by id, and says which is which only where the names do not %s" % [by_call.keys()])
	_ok(by_call["Cover 3 [4-3 Base] (4_3_base.cover_3)"]["carries"] == 2 and by_call["Cover 3 [Big Nickel]"]["carries"] == 1, "with each call's own carries")
	_near(by_call["Cover 3 [4-3 Base] (4_3_base.cover_3)"]["mean"], 3.0, "and its own yards")


## A play made in one of the player's own formations goes where the formation
## goes: it follows a rename, it outlives the formation, and a new formation
## of the old name takes it in again.
func test_rename_cascades_and_orphans() -> void:
	var path := _temp_playbook()
	var book := _book_at(path)
	var front := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0), "SS": Vector2(6.0, 5.0)})
	_ok(book.save_def_formation("Nickel A", front) == "" and book.save_def_play("Fire", "Nickel A", front, _jobs({"MLB": "rush"})) == "" and book.save_def_play("Zone", "Nickel A", front, _jobs()) == "", "a formation with two plays in it")
	_ok(book.save_def_play("Fire", "4-3 Base", DefFormations.base(), _jobs()) == "", "and a play of the same name in a built-in one")
	_ok(book.save_def_formation("Nickel B", front, "Nickel A") == "", "the formation is renamed")
	_ok(_whose(book.def_plays) == ["own Fire [Nickel B]", "own Zone [Nickel B]", "built Fire [4-3 Base]"], "and its plays follow it, and no other %s" % [_whose(book.def_plays)])
	var again := _book_at(path)
	_ok(again.problems.is_empty() and _whose(again.def_plays) == _whose(book.def_plays) and again.def_formations.size() == 1, "which is how the file has them")
	_ok(again.def_play_data()[0].id == "own:own\nnickel b\nfire", "a play's id goes by where it is now")
	_ok(book.save_def_formation("Nickel B", _moved(front, {"FS": Vector2(0.0, 16.0)}), "Nickel B") == "" and _whose(book.def_plays) == _whose(again.def_plays), "redrawing a formation leaves its plays alone")
	_ok((book.def_plays[0]["positions"]["FS"] as Vector2).is_equal_approx(Vector2(0.0, 18.0)), "each keeps the copy of it that it was drawn on")

	# The formation is deleted: the plays stay, and say theirs is gone.
	var text := FileAccess.get_file_as_string(path)
	_ok(book.remove(book.def_formations, "Nickel B") == "" and book.def_formations.is_empty(), "the formation is deleted")
	_ok(_whose(book.def_plays) == ["lost Fire [Nickel B]", "lost Zone [Nickel B]", "built Fire [4-3 Base]"], "its plays are kept, as plays that have lost theirs %s" % [_whose(book.def_plays)])
	var lost := book.def_play_data()
	_ok(lost.size() == 3 and lost[0].src == "lost" and lost[0].id == "own:lost\nnickel b\nfire" and lost[0].validate().is_empty() and lost[0].resolve(OffensePlaybook.slants()).size() == 11, "and can still be called")
	var groups := PlayGroups.build(DefensePlaybook.with_saved(lost), book.def_formations, DefFormations.built_in())
	_ok(groups[groups.size() - 1]["key"] == "lost:nickel b" and groups[groups.size() - 1]["plays"].size() == 2, "from a formation of their own on the call screen, after all the others")
	_ok(_book_at(path).problems.is_empty() and _whose(_book_at(path).def_plays) == _whose(book.def_plays), "a file can hold plays like that")
	_ok(book.save_def_play("Fire", "Nickel B", front, _jobs()) != "", "a new play there cannot take the name of one that is")
	_ok(book.save_def_play("Blaze", "Nickel B", front, _jobs()) == "" and book.def_plays[3]["in"] == "lost", "a play saved to a formation that is not there is one that has lost its formation")
	_ok(book.remove_play(book.def_plays, CustomPlaybook.key("lost", "Nickel B", "Blaze")) == "" and book.def_plays.size() == 3, "and is taken out by that key")

	# A new formation of that name takes them in.
	_ok(book.save_def_formation("nickel b", front) == "", "a formation of that name is made again")
	_ok(_whose(book.def_plays) == ["own Fire [nickel b]", "own Zone [nickel b]", "built Fire [4-3 Base]"], "and the plays are its plays, under the name as it is now written %s" % [_whose(book.def_plays)])
	_ok(_book_at(path).problems.is_empty() and _whose(_book_at(path).def_plays) == _whose(book.def_plays), "in the file too")

	# Neither a rename nor taking plays in may leave two of one name together.
	_ok(book.save_def_formation("Dime", front) == "" and book.save_def_play("Fire", "Dime", front, _jobs()) == "", "a second formation with a play called Fire")
	_ok(book.remove(book.def_formations, "Dime") == "" and book.def_plays[3]["in"] == "lost", "is deleted, leaving its Fire behind")
	text = FileAccess.get_file_as_string(path)
	var before := _whose(book.def_plays)
	var refused := book.save_def_formation("Dime", front, "nickel b")
	_ok(refused == "There is already a play called Fire in Dime.", "renaming the first to that name would put two Fires in it, and is refused (%s)" % refused)
	_ok(_whose(book.def_plays) == before and CustomPlaybook.find(book.def_formations, "nickel b") == 0 and book.def_formations.size() == 1 and FileAccess.get_file_as_string(path) == text, "with nothing changed, in the playbook or the file")
	_ok(book.save_def_formation("Quarter", front, "nickel b") == "" and book.save_def_formation("Dime", front) == "", "under another name it goes through, and Dime can be made again")
	_ok(_whose(book.def_plays) == ["own Fire [Quarter]", "own Zone [Quarter]", "built Fire [4-3 Base]", "own Fire [Dime]"], "with every play in the right place %s" % [_whose(book.def_plays)])

	# A formation of theirs that has a built-in formation's name (from an older
	# file): its plays follow it, and the plays in the game's do not.
	_write_book(path, {
		"version": 3, "formations": [], "plays": [], "schemes": [],
		"def_formations": [{"name": "Prevent", "positions": _spots_json(front)}],
		"def_plays": [{"name": "Deep", "formation": "Prevent", "positions": _spots_json(front), "assigns": _jobs()}],
	})
	book = _book_at(path)
	_ok(book.save_def_play("Deeper", "Prevent", DefFormations.prevent(), _jobs(), "", {}, "built") == "" and _whose(book.def_plays) == ["own Deep [Prevent]", "built Deeper [Prevent]"], "one play in their Prevent and one in the game's %s" % [_whose(book.def_plays)])
	_ok(book.save_def_play("Deep", "Prevent", DefFormations.prevent(), _jobs(), "", {}, "built") == "" and book.def_plays.size() == 3, "which may each have a play of the same name")
	_ok(book.save_def_play("Deep", "Prevent", front, _jobs({"SS": "hook_mid"}), CustomPlaybook.key("own", "Prevent", "Deep")) == "" and _whose(book.def_plays)[0] == "own Deep [Prevent]", "a play edited where it is stays in the formation it was in")
	_ok(book.save_def_formation("My Prevent", front, "Prevent") == "", "theirs is renamed")
	_ok(_whose(book.def_plays) == ["own Deep [My Prevent]", "built Deeper [Prevent]", "built Deep [Prevent]"], "and only its own play goes with it %s" % [_whose(book.def_plays)])
	_ok(not book.def_formations[0].has("shown"), "and it no longer has to say whose it is")

	# Offense: the same rules.
	_ok(book.save_formation("Trips", _trips()) == "" and book.save_play("Flood", "Trips", _trips(), _routes()) == "" and book.save_run("Lead", "Trips", _trips(), _counter_spec(_trips())) == "" and book.save_play("Flood", "Shotgun", Formations.shotgun(), _routes()) == "", "a formation with a pass and a run, and a pass elsewhere")
	_ok(book.save_formation("Trips Wide", _trips(), "Trips") == "" and _whose(book.plays) == ["own Flood [Trips Wide]", "own Lead [Trips Wide]", "built Flood [Shotgun]"], "its plays follow a rename %s" % [_whose(book.plays)])
	_ok(book.remove(book.formations, "Trips Wide") == "" and _whose(book.plays) == ["lost Flood [Trips Wide]", "lost Lead [Trips Wide]", "built Flood [Shotgun]"], "and outlive it")
	_ok(book.play_data().size() == 3 and book.play_data()[1].validate().is_empty() and book.play_data()[1].src == "lost", "still plays that can be called")
	_ok(book.save_formation("Trips Wide", _trips()) == "" and _whose(book.plays)[0] == "own Flood [Trips Wide]" and _whose(book.plays)[1] == "own Lead [Trips Wide]", "and are taken in again")
	again = _book_at(path)
	_ok(again.problems.is_empty() and _whose(again.plays) == _whose(book.plays) and _whose(again.def_plays) == _whose(book.def_plays), "all of which the file has %s" % [again.problems])

	# A file may hold a play in a formation of theirs and one of the same name
	# that lost a formation so called. When theirs is deleted there are two
	# that have lost it, and the second cannot keep the name.
	_write_book(path, {
		"version": 4, "formations": [], "plays": [], "schemes": [], "stunts": [], "set_aside": {},
		"def_formations": [{"name": "Gone", "positions": _spots_json(front)}],
		"def_plays": [
			{"name": "Fire", "formation": "Gone", "in": "lost", "positions": _spots_json(front), "assigns": _jobs()},
			{"name": "Fire", "formation": "Gone", "in": "own", "positions": _spots_json(front), "assigns": _jobs({"MLB": "rush"})},
		],
	})
	book = _book_at(path)
	_ok(book.problems.is_empty() and _whose(book.def_plays) == ["lost Fire [Gone]", "own Fire [Gone]"], "a file says whose formation each play is in, and is believed %s" % [book.problems])
	_ok(book.remove(book.def_formations, "Gone") == "" and _whose(book.def_plays) == ["lost Fire [Gone]", "lost Fire (2) [Gone]"], "the second play to lose the formation is numbered %s" % [_whose(book.def_plays)])
	_ok(book.def_plays[1]["assigns"]["MLB"] == "rush" and _book_at(path).problems.is_empty() and _book_at(path).def_plays.size() == 2, "and neither is lost")
	_remove_playbook(path)


## Saves again, just as it is, everything in a playbook, the way the designer
## does when a play is opened and saved with nothing changed. Returns the
## first complaint, or "".
func _save_everything_again(book: CustomPlaybook) -> String:
	var said: Array[String] = []
	for e: Dictionary in book.formations.duplicate():
		said.append(book.save_formation(e["name"], e["positions"], e["name"]))
	for e: Dictionary in book.def_formations.duplicate():
		said.append(book.save_def_formation(e["name"], e["positions"], e["name"]))
	for e: Dictionary in book.schemes.duplicate():
		said.append(book.save_scheme(e["name"], e["blocks"], e["toward"]))
	for e: Dictionary in book.stunts.duplicate():
		said.append(book.save_stunt(e["name"], e["men"], e["toward"]))
	for e: Dictionary in book.plays.duplicate():
		if e.has("spec"):
			said.append(book.save_run(e["name"], e["formation"], e["positions"], e["spec"], CustomPlaybook.key_of(e), e["in"]))
		else:
			said.append(book.save_play(e["name"], e["formation"], e["positions"], e["routes"], CustomPlaybook.key_of(e), e["motion"], e["in"]))
	for e: Dictionary in book.def_plays.duplicate():
		said.append(book.save_def_play(e["name"], e["formation"], e["positions"], e["assigns"], CustomPlaybook.key_of(e), CustomPlaybook.extras(e), e["in"]))
	for line: String in said:
		if line != "":
			return line
	return ""


## Loading a playbook and saving it again changes nothing in it. A file from
## an older version comes out with nothing added to any play and nobody
## moved; a file of this version comes out byte for byte.
func test_resave_is_a_no_op() -> void:
	# What an entry of each list may hold once an older file has been saved by
	# this version. Only "in" is new: whose formation the play is in.
	var parts := {
		"formations": ["name", "positions"], "def_formations": ["name", "positions"],
		"plays": ["name", "formation", "in", "positions", "routes", "motion", "spec"],
		"schemes": ["name", "blocks", "toward"],
		"def_plays": ["name", "formation", "in", "positions", "assigns"],
	}
	for file: String in ["playbook_v3_under.json", "playbook_v3_clash.json"]:
		var raw := _fixture_json(file)
		var path := _fixture_copy(file)
		if raw.is_empty() or path == "":
			_remove_playbook(path)
			continue
		var old := _fixture_text(file)
		var book := _book_at(path)
		var before := _line_ups(book)
		var held := JSON.stringify(_book_parts(book))
		_ok(book.will_back_up(), "%s: a file from an older version is kept when it is first replaced" % file)
		_ok(book.save() == "", "%s: it is saved just as it stands" % file)
		var first := FileAccess.get_file_as_string(path)
		_ok(FileAccess.get_file_as_string(path + ".bak") == old and first != old, "%s: the old file is beside the new one, byte for byte" % file)
		var now := _read_book(path)
		_ok(int(now.get("version", 0)) == CustomPlaybook.VERSION and now.get("stunts") == [] and now.get("set_aside") == {}, "%s: the new one is a file of this version, with nothing set aside" % file)
		_ok(now.size() == parts.size() + 3, "%s: and nothing in it but the lists (%s)" % [file, now.keys()])
		for key: String in parts:
			var was: Array = raw[key]
			var are: Array = now.get(key, [])
			_ok(are.size() == was.size(), "%s: every one of the %s is in it (%d of %d)" % [file, key, are.size(), was.size()])
			for i in mini(are.size(), was.size()):
				var added: Array = (are[i] as Dictionary).keys().filter(func(k: String) -> bool: return not was[i].has(k) and k != "in")
				var odd: Array = (are[i] as Dictionary).keys().filter(func(k: String) -> bool: return k not in parts[key])
				_ok(added.is_empty() and odd.is_empty(), "%s: %s has gained nothing %s %s" % [file, was[i]["name"], added, odd])
				var changed: Array = (was[i] as Dictionary).keys().filter(func(k: String) -> bool: return JSON.stringify(was[i][k], "", true) != JSON.stringify(are[i].get(k), "", true))
				_ok(changed.is_empty(), "%s: and every part of %s is written as it was %s" % [file, was[i]["name"], changed])
		var again := _book_at(path)
		_ok(again.problems.is_empty() and not again.will_back_up(), "%s: the new file loads, and is not one to be backed up %s" % [file, again.problems])
		_ok(JSON.stringify(_book_parts(again)) == held, "%s: everything in it is as it was" % file)
		_ok(_line_ups(again) == before and before.size() == book.plays.size() + book.def_plays.size(), "%s: nobody lines up anywhere else or does anything else" % file)
		_ok(Checker.findings(raw, again).is_empty() and Checker.findings(now, again).is_empty(), "%s: held against the old file and the new, nothing is left out %s" % [file, Checker.findings(raw, again)])

		# From here on it is a file of this version, and saving changes no byte of it.
		_ok(again.save() == "" and FileAccess.get_file_as_string(path) == first, "%s: saved a second time it is the same file, byte for byte" % file)
		var said := _save_everything_again(again)
		_ok(said == "", "%s: every formation, play and scheme can be saved again from the designer as it is (%s)" % [file, said])
		_ok(FileAccess.get_file_as_string(path) == first, "%s: which leaves the same file, byte for byte" % file)
		_ok(_line_ups(again) == before, "%s: and the same plays" % file)
		_ok(not FileAccess.file_exists(path + ".bak2") and FileAccess.get_file_as_string(path + ".bak") == old, "%s: the old file is kept once, and never written over" % file)
		_remove_playbook(path)

	# A playbook made by this version, with a play of every kind in it.
	var path := _temp_playbook()
	var book := _book_at(path)
	var front := _moved(DefFormations.base(), {"DT2": Vector2(1.6, 0.9), "DE2": Vector2(4.2, 0.9)})
	var twist := {"DT2": {"job": "penetrate", "gap": 3}, "DE2": {"job": "loop", "gap": 1, "delay": 0.5, "behind": "DT2", "path": "loop"}}
	_ok(book.save_formation("Trips", _trips()) == "" and book.save_play("Flood", "Trips", _trips(), _routes(), "", {"role": "H", "kind": "across", "x": 5.0}) == "", "a pass with motion")
	_ok(book.save_run("Lead", "Shotgun", Formations.shotgun(), _counter_spec(Formations.shotgun())) == "" and book.save_scheme("My Blocks", _counter_spec(Formations.shotgun())["blocks"], -1) == "", "a run and a scheme")
	_ok(book.save_stunt("My Twist", twist, 1) == "", "a stunt")
	_ok(book.save_def_formation("Under", front, "", {"box": ["DE1", "DT1", "DT2", "DE2", "SLB"], "tech": {"DT1": "L1", "DT2": "R3"}}) == "", "a front with its box and its techniques")
	var extra := {
		"box": ["DE1", "DT1", "DT2", "DE2", "MLB"], "tech": {"DT1": "L1"}, "gaps": {"DT1": -1, "MLB": 1},
		"fits": {"SS": {"kind": "force", "gap": 1, "take": "box"}}, "place": {"CB1": "spot", "CB2": "man"},
		"stunt": {"name": "My Twist", "toward": 1, "men": twist},
	}
	_ok(book.save_def_play("Fire", "Under", front, _jobs(), "", extra) == "", "and a call with every part a call can have")
	_ok(not FileAccess.file_exists(path + ".bak"), "a playbook that was never an older file has no older file to keep")
	var first := FileAccess.get_file_as_string(path)
	var again := _book_at(path)
	var before := _line_ups(again)
	_ok(again.problems.is_empty() and not again.will_back_up() and Checker.findings(_read_book(path), again).is_empty(), "it loads whole %s %s" % [again.problems, Checker.findings(_read_book(path), again)])
	_ok(again.save() == "" and FileAccess.get_file_as_string(path) == first, "and saved, it is the same file, byte for byte")
	var said := _save_everything_again(again)
	_ok(said == "" and FileAccess.get_file_as_string(path) == first, "as it is when everything in it is saved again from the designer (%s)" % said)
	_ok(_line_ups(_book_at(path)) == before and before.size() == 3, "with the same plays in it")
	_ok(not FileAccess.file_exists(path + ".bak"), "still with no older file beside it")
	_remove_playbook(path)


## A file may say something this version does not understand: a job, a
## technique, a fit, a part of a stunt, a whole key. The play is still loaded
## and played, as if nobody had chosen that part, and every such value is
## written back exactly as it was.
func test_unknown_values_survive() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	var blocks: Dictionary = _counter_spec(Formations.shotgun())["blocks"]
	var stunt := {"name": "Mine", "toward": 1, "colour": "red", "men": {
		"DT2": {"job": "penetrate", "gap": 3},
		"DE2": {"job": "teleport", "gap": 1},
		"MLB": {"job": "blitz", "gap": 1, "speed": "fast"},
	}}
	var data := {
		"version": 4,
		"formations": [{"name": "Trips", "positions": _spots_json(_trips()), "hash": "left"}],
		"plays": [{"name": "Mesh", "formation": "Trips", "in": "own", "positions": _spots_json(_trips()), "routes": _routes(), "motion": {}, "tempo": "fast"}],
		"schemes": [{"name": "My Blocks", "blocks": blocks, "toward": -1, "note": "mine"}],
		"def_formations": [{"name": "Odd Front", "positions": _spots_json(base), "box": ["DE1", "DT1", "DT2", "DE2", "MLB"], "tech": {"DT1": "L1", "NT": "0"}, "shade": "over"}],
		"def_plays": [{
			"name": "Odd", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base),
			"assigns": _jobs({"MLB": "spy_qb"}),
			"box": ["DE1", "DT1", "DT2", "DE2", "NB"],
			"tech": {"DT1": "L1", "DE1": "Z9"},
			"gaps": {"DT1": -1, "DT2": 12, "WLB": 2},
			"fits": {"SS": {"kind": "force", "gap": 1, "take": "box"}, "FS": {"kind": "robber", "gap": 2}, "SLB": {"kind": "gap", "gap": 3, "take": "wrestle", "lean": 0.5}},
			"place": {"CB1": "spot", "CB2": "bail"},
			"stunt": stunt.duplicate(true),
			"tempo": "fast",
		}],
		"stunts": [stunt.duplicate(true)],
		"set_aside": {},
		"favourites": ["Odd"],
		"colours": {"cards": "blue"},
	}
	var text := _write_book(path, data)
	var book := _book_at(path)
	_ok(book.problems.size() == 1 and book.problems[0].begins_with("MLB in defensive play Odd has a job this version does not know (spy_qb). He plays "), "only the job has to be mentioned: somebody else is playing it %s" % [book.problems])
	_ok(book.set_aside.is_empty() and not book.will_back_up(), "nothing is set aside, and the file is not one to be backed up")
	_ok(book.formations.size() == 1 and book.plays.size() == 1 and book.schemes.size() == 1 and book.def_formations.size() == 1 and book.def_plays.size() == 1 and book.stunts.size() == 1, "everything in it loads")
	_ok(book.kept.has("favourites") and book.kept.has("colours"), "and what is not a list is kept beside it")
	var e := book.def_plays[0]
	_ok(e["assigns"]["MLB"] == "spy_qb" and e.get("unknown") == ["MLB"], "the job is kept as it was written, and noted as one this version does not know")
	_ok(not e.has("box"), "a box with somebody in it who is no defender is nobody's box")
	_ok(e.get("tech") == {"DT1": "L1"} and e.get("gaps") == {"DT1": -1, "WLB": 2} and e.get("place") == {"CB1": "spot"}, "a technique, a gap and a place are read where they make sense %s %s %s" % [e.get("tech"), e.get("gaps"), e.get("place")])
	_ok(e.get("fits") == {"SLB": {"kind": "gap", "gap": 3}, "SS": {"kind": "force", "gap": 1, "take": "box"}}, "and a fit, less whatever part of it does not %s" % [e.get("fits")])
	_ok(e["stunt"]["men"].keys() == ["DT2", "MLB"] and e["stunt"]["men"]["MLB"] == {"job": "blitz", "gap": 1} and not e["stunt"].has("colour"), "the stunt is the men whose jobs are known %s" % [e["stunt"]])
	var rest: Dictionary = e.get("_rest", {})
	_ok(_same_set(rest.keys(), ["box", "tech", "gaps", "fits", "place", "stunt", "tempo"]), "everything else is put by, part by part %s" % [rest.keys()])
	_ok(rest.get("tech") == {"DE1": "Z9"} and rest.get("place") == {"CB2": "bail"} and (rest.get("fits", {}) as Dictionary).has("FS") and rest["fits"].get("SLB") == {"take": "wrestle", "lean": 0.5}, "just as it was written %s" % [rest])
	_ok(book.def_formations[0].get("tech") == {"DT1": "L1"} and book.def_formations[0].get("box") == ["DE1", "DT1", "DT2", "DE2", "MLB"] and book.def_formations[0]["_rest"] == {"tech": {"NT": "0"}, "shade": "over"}, "a formation is read the same way %s" % [book.def_formations[0].get("_rest")])
	_ok(book.stunts[0]["men"].keys() == ["DT2", "MLB"] and book.packages()[book.packages().size() - 1]["men"].size() == 2, "and a stunt, which is offered with the men it can use")

	# On the field, a part nobody understood is a part nobody chose.
	var notes: Array[String] = []
	var p := book.def_play_data(notes)[0]
	_ok(notes.is_empty() and p.validate().is_empty() and p.resolve(OffensePlaybook.slants()).size() == 11, "the call can be played %s %s" % [notes, p.validate()])
	var plain := DefensePlaybook.custom("Odd", "4-3 Base", base, _jobs({"MLB": DefensePlaybook.stand_in(base["MLB"])}))
	_ok(DefensePlaybook.stand_in(base["MLB"]) == "hook_mid_short" and DefensePlaybook.stand_in(base["DE1"]) == "rush", "a man with no job he can do drops to the zone he stands in, or rushes if he is on the line")
	_ok(p.box.is_empty() and p.tech == {"DT1": "L1"} and p.place == {"CB1": "spot"}, "with the box worked out, one technique and one man pinned to his spot")
	_ok(p.assign["DT1"].get("gap") == -1 and p.fits == {"WLB": {"kind": "gap", "gap": 2}, "SLB": {"kind": "gap", "gap": 3}, "SS": {"kind": "force", "gap": 1, "take": "box"}}, "a rusher sent to his gap, and the fits that were understood %s" % [p.fits])
	_ok(p.stunt.get("name") == "Mine" and p.assign["DT2"].get("stunt", {}).get("job") == "penetrate" and p.assign["DT2"].get("gap") == 3 and p.assign["MLB"]["type"] == "rush", "the stunt is run by the men it can use")
	_ok(_same_job(p.assign["DE2"], plain.assign["DE2"]) and _same_job(p.assign["CB2"], plain.assign["CB2"]) and _same_job(p.assign["FS"], plain.assign["FS"]), "and everybody else does what the call has him do")
	var bare: Dictionary = e.duplicate(true)
	bare.erase("stunt")
	var without := DefensePlaybook.custom(bare["name"], bare["formation"], bare["positions"], CustomPlaybook.playable_jobs(bare), CustomPlaybook.extras(bare))
	_ok(_same_job(without.assign["MLB"], plain.assign["MLB"]) and without.assign["MLB"]["type"] == "zone", "without the stunt, the man whose job was not known plays the middle")

	# The checker lists each as something the game plays without, and as kept.
	var found := Checker.findings(_read_book(path), book)
	_ok(found.size() >= 12 and found.all(func(line: String) -> bool: return line.ends_with(Checker.STAYS)), "the checker lists every one of them, each as kept %s" % [found])
	for part: String in ["tempo", "box", "tech.DE1", "gaps.DT2", "fits.FS", "fits.SLB.take", "place.CB2", "stunt.men.DE2", "stunt.men.MLB.speed", "stunt.colour", "tech.NT", "shade", "hash", "note", "\"favourites\"", "\"colours\""]:
		_ok(found.any(func(line: String) -> bool: return part in line), "%s is on its list" % part)

	# Saved, all of it is still there.
	_ok(FileAccess.get_file_as_string(path) == text, "loading has not touched the file")
	_ok(book.save() == "" and _said(FileAccess.get_file_as_string(path)) == _said(text), "saved as it stands, the file says exactly what it said")
	_ok(not FileAccess.file_exists(path + ".bak"), "and no older file is kept, there being none")
	var first := FileAccess.get_file_as_string(path)
	var again := _book_at(path)
	_ok(again.problems.size() == 1 and again.save() == "" and FileAccess.get_file_as_string(path) == first, "loaded and saved again it is the same file, byte for byte")

	# In the designer, a play that is opened and saved keeps what it had.
	e = again.def_plays[0]
	var key := CustomPlaybook.key_of(e)
	var refused := again.save_def_play("Odd", "4-3 Base", base, e["assigns"], key, CustomPlaybook.extras(e))
	_ok(refused == "MLB has a job this version does not know. Pick another." and FileAccess.get_file_as_string(path) == first, "it cannot be saved with the job nobody knows (%s)" % refused)
	_ok(again.save_def_play("Odd", "4-3 Base", base, _jobs({"MLB": "hook_mid"}), key, CustomPlaybook.extras(e)) == "", "once a job is picked it can")
	var want: Dictionary = data.duplicate(true)
	want["def_plays"][0]["assigns"]["MLB"] = "hook_mid"
	_ok(_said(FileAccess.get_file_as_string(path)) == _said(JSON.stringify(want)), "and only the job has changed in the file")
	var said := _save_everything_again(again)
	_ok(said == "" and _said(FileAccess.get_file_as_string(path)) == _said(JSON.stringify(want)), "everything else saved again from the designer keeps what it had too (%s)" % said)
	_ok(_book_at(path).problems.is_empty() and not _book_at(path).def_plays[0].has("unknown"), "and the file now loads without a word")
	# A part that is chosen again is theirs as they chose it; the others stay.
	_ok(again.save_def_play("Odd", "4-3 Base", base, _jobs({"MLB": "hook_mid"}), key, {"tech": {"DT1": "R3"}}) == "", "a technique is picked for one man")
	var now: Dictionary = _read_book(path)["def_plays"][0]
	_ok(now["tech"] == {"DT1": "R3"} and now["box"].size() == 5 and "NB" in now["box"] and now["place"].get("CB2") == "bail" and now["stunt"]["men"].has("DE2") and now["tempo"] == "fast", "that part is as they chose it, and no other part has lost anything %s" % [now])
	_ok(again.save_def_play("Odd", "4-3 Base", base, _jobs({"MLB": "hook_mid"}), key, {"stunt": {}}) == "", "the stunt is taken off")
	now = _read_book(path)["def_plays"][0]
	_ok(not now.has("stunt") and now["tech"] == {"DT1": "R3"} and now["fits"].has("FS"), "and is gone, with nothing else %s" % [now.keys()])
	_ok(not FileAccess.file_exists(path + ".bak"), "none of which made an older file to keep")
	_remove_playbook(path)

	# In a file from an older version, which had no such parts, they are not
	# read at all, and are kept.
	var old := _write_book(path, {
		"version": 3, "formations": [], "plays": [], "schemes": [],
		"def_formations": [{"name": "Front", "positions": _spots_json(base), "box": ["DE1"]}],
		"def_plays": [{"name": "Old", "formation": "Front", "positions": _spots_json(base), "assigns": _jobs(), "tech": {"DT1": "L1"}, "in": "lost"}],
		"stunts": [{"name": "Later", "toward": 0, "men": {"MLB": {"job": "blitz"}}}],
	})
	book = _book_at(path)
	_ok(book.problems.is_empty() and book.def_plays.size() == 1 and not book.def_plays[0].has("tech") and book.def_plays[0]["in"] == "own" and book.stunts.is_empty(), "an older file is read as that version read it %s" % [book.problems])
	_ok(_line_ups(book).values()[0] == _line_ups_of(DefensePlaybook.custom("Old", "Front", base, _jobs()), "own:own\nfront\nold", "own"), "and its call is played as that version played it")
	_ok(book.save() == "" and FileAccess.get_file_as_string(path + ".bak") == old, "saved, with the old file kept")
	var saved := _read_book(path)
	_ok(saved["def_plays"][0].get("tech") == {"DT1": "L1"} and saved["def_formations"][0].get("box") == ["DE1"] and saved["set_aside"].get("stunts", []).size() == 1, "the new file still has every part of it")
	_remove_playbook(path)


## What _line_ups says of one call that was built by hand.
func _line_ups_of(d: DefPlayData, id: String, src: String) -> String:
	d.id = id
	d.src = src
	d.own = true
	var all := ""
	for n: String in _fields(d):
		if n not in ["shown"]:
			all += "%s=%s\n" % [n, var_to_str(d.get(n))]
	var trips := OffensePlaybook.custom_pass("T", "Trips", _trips(), _routes())
	return all + var_to_str(d.resolve(OffensePlaybook.slants())) + var_to_str(d.resolve(trips))


## The playbook file as it is written down for this version, with a play of
## every kind and every part a play can have: all of it loads, is played, and
## is written back.
func test_every_spec_example_round_trips() -> void:
	var path := _temp_playbook()
	var under := _moved(DefFormations.base(), {"DT2": Vector2(1.6, 0.9), "DE2": Vector2(4.2, 0.9), "SLB": Vector2(5.6, 1.0)})
	var single := Formations.singleback()
	var drawn := RunPlays.empty_spec()
	drawn["run"] = {"type": "handoff", "carrier": "RB", "track": "dive", "gap": 3}
	drawn["blocks"] = RunPlays.scheme("power", drawn, single)
	# The run as a playbook writes it down.
	var scratch := _book_at(path)
	_ok(scratch.save_run("Power", "Singleback", single, drawn) == "", "a power run can be drawn up from Singleback")
	var power: Dictionary = _read_book(path)["plays"][0]["spec"] if scratch.plays.size() == 1 else drawn
	var tex := {"name": "Tex", "toward": 1, "men": {
		"DT2": {"job": "penetrate", "gap": 3},
		"DE2": {"job": "loop", "gap": 1, "delay": 0.45, "behind": "DT2", "path": "loop"},
		"MLB": {"job": "green_dog", "gap": 1, "target": "RB"},
		"DE1": {"job": "drop", "to": "vhook_left"},
		"WLB": {"job": "delay", "gap": -2, "delay": 0.8},
		"FS": {"job": "cover", "target": "H"},
	}}
	var box := ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]
	var data := {
		"version": 4,
		"formations": [{"name": "Trips", "positions": _spots_json(_trips())}],
		"plays": [{"name": "Power", "formation": "Singleback", "in": "built", "positions": _spots_json(single), "spec": power}],
		"schemes": [{"name": "My Blocks", "blocks": power["blocks"], "toward": 1}],
		"def_formations": [{"name": "4-3 Under", "positions": _spots_json(under), "box": box, "tech": {"DT1": "L1", "DT2": "R3", "SLB": "R9"}}],
		"def_plays": [{
			"name": "Cover 3", "formation": "4-3 Under", "in": "own", "positions": _spots_json(under),
			"assigns": {
				"DE1": "rush", "DT1": "rush", "DT2": "rush", "DE2": "rush", "WLB": "hook_left", "MLB": "hook_mid",
				"SLB": "flat_right", "CB1": "deep_third_left", "CB2": "deep_third_right", "FS": "deep_third_mid", "SS": "man_Y",
			},
			"box": box,
			"tech": {"DT1": "L1"},
			"gaps": {"DT1": -1, "MLB": 1},
			"fits": {"SS": {"kind": "force", "gap": 1, "take": "box"}},
			"place": {"CB1": "spot", "SS": "man"},
			"stunt": tex.duplicate(true),
		}],
		"stunts": [tex.duplicate(true)],
		"set_aside": {"def_plays": []},
	}
	var text := _write_book(path, data)
	var book := _book_at(path)
	_ok(book.problems.is_empty() and not book.will_back_up(), "the file loads without complaint %s" % [book.problems])
	_ok(Checker.findings(_read_book(path), book).is_empty(), "and whole: nothing in it is left out or changed %s" % [Checker.findings(_read_book(path), book)])
	_ok(book.formations.size() == 1 and book.plays.size() == 1 and book.schemes.size() == 1 and book.def_formations.size() == 1 and book.def_plays.size() == 1 and book.stunts.size() == 1, "one of everything")
	for list: Array in [book.formations, book.plays, book.schemes, book.def_formations, book.def_plays, book.stunts]:
		_ok(not list[0].has("_rest"), "%s: every part of it is understood %s" % [list[0]["name"], list[0].get("_rest")])
	_ok(book.kept.is_empty() and book.set_aside == {"def_plays": []}, "and nothing is set aside")

	var run := book.play_data()[0]
	_ok(run.name == "Power" and run.formation == "Singleback" and run.src == "built" and run.kind == "run" and run.validate().is_empty() and run.id == "own:built\nsingleback\npower", "the run is a run from the built-in formation")
	var f := book.def_formations[0]
	_ok(f["box"] == box and f["tech"] == {"DT1": "L1", "DT2": "R3", "SLB": "R9"} and DefFormations.box_of(f) == box, "the front has its box and its techniques")
	var notes: Array[String] = []
	var d := book.def_play_data(notes)[0]
	_ok(notes.is_empty() and d.validate().is_empty(), "the call can be played as it is %s %s" % [notes, d.validate()])
	_ok(d.name == "Cover 3" and d.formation == "4-3 Under" and d.src == "own" and d.shown == "" and d.id == "own:own\n4-3 under\ncover 3", "it is their Cover 3, in their 4-3 Under")
	_ok(d.box == box and d.tech == {"DT1": "L1"} and d.place == {"CB1": "spot", "SS": "man"}, "with its box, its technique and its places")
	_ok(d.assign["DT1"].get("gap") == -1 and d.assign["DT1"]["type"] == "rush", "a gap given to a rusher is the gap he rushes")
	_ok(d.fits == {"MLB": {"kind": "gap", "gap": 1}, "SS": {"kind": "force", "gap": 1, "take": "box"}}, "and one given to anybody else is the gap he fits %s" % [d.fits])
	_ok(d.align.has("SS") and d.align["SS"]["over"] == "Y" and not d.align.has("CB1"), "the safety lines up over his man")
	# The stunt is laid over it: the tackle goes first, the end loops, the
	# other end drops out, the Will comes late, the Mike watches the back and
	# the free safety takes the slot.
	_ok(d.stunt.get("name") == "Tex" and _same_job(d.stunt["men"], tex["men"]), "the call has its own copy of the stunt")
	_ok(d.assign["DT2"]["stunt"]["job"] == "penetrate" and d.assign["DT2"]["gap"] == 3 and d.assign["DE2"]["stunt"]["behind"] == "DT2" and d.assign["DE2"]["gap"] == 1, "the tackle and the end cross")
	_near(d.assign["DE2"]["stunt"]["delay"], 0.45, "the end waiting as long as the stunt says")
	_ok(d.assign["DE1"]["type"] == "zone" and d.assign["DE1"].get("dropper", false) and d.assign["WLB"]["type"] == "rush" and d.assign["WLB"]["gap"] == -2, "one end drops and the Will comes in his place")
	_near(d.assign["WLB"]["stunt"]["delay"], 0.8, "late")
	_ok(d.assign["MLB"] == {"type": "man", "target": "RB", "stunt": {"job": "green_dog", "gap": 1}} and d.assign["FS"] == {"type": "man", "target": "H"}, "the Mike has the back and the safety the slot %s" % [d.assign["MLB"]])
	_ok(StuntPackage.rushers(d.assign) == 4 and d.resolve(OffensePlaybook.slants()).size() == 11, "four still rush, and everybody has a spot")
	var packs := book.packages()
	_ok(packs.size() == StuntPackage.built_in().size() + 1 and _same_job(packs[packs.size() - 1], tex), "their Tex is offered after the game's packages")
	_ok(book.stunts[0].get("shown") == "Tex (yours)" and StuntPackage.built_in().any(func(b: Dictionary) -> bool: return b["name"] == "Tex"), "marked as theirs, the game having a Tex of its own")

	# Written back, it says what it said.
	_ok(FileAccess.get_file_as_string(path) == text, "loading has not touched the file")
	_ok(book.save() == "" and _said(FileAccess.get_file_as_string(path)) == _said(text), "saved, it says exactly what it said")
	var first := FileAccess.get_file_as_string(path)
	var again := _book_at(path)
	_ok(again.problems.is_empty() and again.save() == "" and FileAccess.get_file_as_string(path) == first, "and from then on it is the same file byte for byte")
	var said := _save_everything_again(again)
	_ok(said == "" and FileAccess.get_file_as_string(path) == first, "also when every part is saved again from the designer (%s)" % said)
	_ok(not FileAccess.file_exists(path + ".bak"), "no older file is kept: there was none")

	# Every key a call may have is one the file had, so none can go unread.
	var written: Dictionary = _read_book(path)["def_plays"][0]
	for part: String in CustomPlaybook.DEF_EXTRAS:
		_ok(written.has(part) and JSON.stringify(written[part], "", true) == _said(JSON.stringify(data["def_plays"][0][part])), "%s is written back as it was" % part)
	_ok(CustomPlaybook.DEF_EXTRAS.size() == 6 and CustomPlaybook.FORMATION_EXTRAS == ["box", "tech"], "and those are all the parts there are")
	_remove_playbook(path)


## Stunts are saved like blocking schemes: by name, to lay over other calls.
## A call that uses one keeps its own copy.
func test_stunt_round_trip() -> void:
	var path := _temp_playbook()
	var book := _book_at(path)
	var front := _moved(DefFormations.base(), {"DT2": Vector2(1.6, 0.9), "DE2": Vector2(4.2, 0.9)})
	var twist := {"DT2": {"job": "penetrate", "gap": 3}, "DE2": {"job": "loop", "gap": 1, "delay": 0.5, "behind": "DT2", "path": "loop"}}
	_ok(book.save_stunt("My Twist", twist, 1) == "" and book.stunts.size() == 1, "a stunt is saved")
	_ok(book.save_stunt("Tex", twist, 1) != "" and book.save_stunt("tex", twist, 1) != "", "a built-in package's name is refused")
	_ok(book.save_stunt("", twist, 1) != "" and book.save_stunt("Nothing", {}, 0) != "" and book.stunts.size() == 1, "and one with no name or nobody in it")
	var refused := book.save_stunt("Odd", {"DT2": {"job": "teleport"}}, 0)
	_ok(refused == "Pick a job for DT2 that this version knows." and book.save_stunt("Odd", {"DT2": {"job": "drop"}}, 0) != "" and book.stunts.size() == 1, "and one with a job nobody can do (%s)" % refused)
	_ok(book.save_stunt("Mike Late", {"MLB": {"job": "delay", "gap": -1, "delay": 0.8}}, 0) == "" and book.stunts.size() == 2, "a second is saved")
	_ok(book.save_stunt("my twist", twist, -1) == "" and book.stunts.size() == 2 and book.stunts[0]["toward"] == -1 and book.stunts[0]["name"] == "my twist", "one with the same name is replaced")
	_ok(book.save_stunt("My Twist", twist, 5) == "" and book.stunts[0]["toward"] == 1, "a side is a side")

	var again := _book_at(path)
	_ok(again.problems.is_empty() and again.stunts.size() == 2, "they come back from the file %s" % [again.problems])
	_ok(again.stunts[0] == {"name": "My Twist", "toward": 1, "men": twist} and typeof(again.stunts[0]["men"]["DT2"]["gap"]) == TYPE_INT and typeof(again.stunts[0]["toward"]) == TYPE_INT, "as they were saved, a gap still a whole number %s" % [again.stunts[0]])
	_near(again.stunts[1]["men"]["MLB"]["delay"], 0.8, "and a wait still the wait it was")
	var packs := again.packages()
	_ok(packs.size() == StuntPackage.built_in().size() + 2 and packs[packs.size() - 2] == {"name": "My Twist", "toward": 1, "men": twist}, "they are offered after the built-in packages")
	(packs[packs.size() - 2]["men"] as Dictionary).clear()
	_ok(again.stunts[0]["men"].size() == 2, "as copies: what is done with one does not reach the playbook")
	_ok(Checker.findings(_read_book(path), again).is_empty(), "the file holds nothing that did not load")

	# A call takes a copy of the package it is saved with.
	var mine: Dictionary = again.packages()[again.packages().size() - 2]
	_ok(again.save_def_formation("Under", front) == "" and again.save_def_play("Fire", "Under", front, _jobs(), "", {"stunt": mine}) == "", "a call is saved with the stunt laid over it")
	_ok(again.save_def_play("Plain", "Under", front, _jobs()) == "" and not again.def_plays[1].has("stunt"), "and one without")
	var fire := again.def_play_data()[0]
	_ok(fire.stunt == mine and fire.assign["DT2"]["stunt"]["job"] == "penetrate" and fire.assign["DE2"]["stunt"]["job"] == "loop" and fire.assign["DE2"]["gap"] == 1, "the call is played with it")
	_near(fire.assign["DE2"]["stunt"]["delay"], 0.5, "to the wait it was saved with")
	var by_hand := StuntPackage.apply(DefensePlaybook.custom("Fire", "Under", front, _jobs()), mine)
	_ok(_same_job(fire.assign, by_hand.assign) and _same_job(again.def_play_data()[1].assign, DefensePlaybook.custom("Plain", "Under", front, _jobs()).assign), "exactly as if it had been laid over the call at the line, and the other call is untouched")
	_ok(again.save_stunt("My Twist", {"DE1": {"job": "slant", "gap": -2}}, -1) == "", "the package is then changed")
	_ok(again.def_plays[0]["stunt"]["men"].has("DT2") and not again.def_plays[0]["stunt"]["men"].has("DE1"), "and the call still has the one it was saved with")
	_ok(again.remove(again.stunts, "My Twist") == "" and again.stunts.size() == 1 and again.remove(again.stunts, "Tex") == "" and again.stunts.size() == 1, "the package is deleted")
	var third := _book_at(path)
	_ok(third.problems.is_empty() and third.stunts.size() == 1 and third.stunts[0]["name"] == "Mike Late", "and is gone from the file")
	_ok(third.def_play_data()[0].stunt == mine and _same_job(third.def_play_data()[0].assign, fire.assign), "but not from the call")
	_ok(third.save_def_play("Fire", "Under", front, _jobs({"SS": "hook_mid"}), "Fire") == "" and third.def_plays[0]["stunt"]["men"].size() == 2, "which keeps it when it is edited")
	_ok(third.save_def_play("Fire", "Under", front, _jobs(), "Fire", {"stunt": {}}) == "" and not third.def_plays[0].has("stunt") and third.def_play_data()[0].stunt.is_empty(), "until it is taken off")

	# A stunt the call can no longer run is left off, said, and kept.
	_ok(third.save_def_play("Wide", "4-3 Base", DefFormations.base(), _jobs(), "", {"stunt": mine}) == "", "a call is saved on a front too wide for its stunt")
	var notes: Array[String] = []
	var wide := third.def_play_data(notes)[2]
	_ok(notes.size() == 1 and notes[0].begins_with("Wide is called without My Twist: ") and "DE2" in notes[0], "the player is told why it is called without (%s)" % [notes])
	_ok(wide.stunt.is_empty() and _same_job(wide.assign, DefensePlaybook.custom("Wide", "4-3 Base", DefFormations.base(), _jobs()).assign), "and it is played as the plain call")
	_ok(_read_book(path)["def_plays"][2]["stunt"]["men"].size() == 2 and _book_at(path).def_plays[2]["stunt"]["men"].size() == 2, "with the stunt still in the file")
	var first := FileAccess.get_file_as_string(path)
	_ok(third.save() == "" and FileAccess.get_file_as_string(path) == first and not FileAccess.file_exists(path + ".bak"), "a save changes no byte of it")
	_remove_playbook(path)

	# A file may have a package with a built-in one's name, or a man in it
	# whose job is not known: both load.
	_write_book(path, {
		"version": 4, "formations": [], "plays": [], "schemes": [], "def_formations": [], "def_plays": [], "set_aside": {},
		"stunts": [
			{"name": "Tex", "toward": -1, "men": {"MLB": {"job": "blitz", "gap": -1}}},
			{"name": "Half", "toward": 0, "men": {"MLB": {"job": "blitz"}, "SS": {"job": "spy"}}},
			{"name": "None", "toward": 0, "men": {"SS": {"job": "spy"}}},
			{"name": "Tex", "toward": 1, "men": {"SLB": {"job": "blitz", "gap": 2}}},
		],
	})
	book = _book_at(path)
	_ok(book.stunts.size() == 3 and book.stunts[0]["name"] == "Tex" and book.stunts[0].get("shown") == "Tex (yours)", "a package of theirs called Tex is loaded, and shown as theirs")
	_ok(book.stunts[1]["men"].keys() == ["MLB"] and book.stunts[1]["_rest"] == {"men": {"SS": {"job": "spy"}}}, "one is loaded with the men it can use, and the other man kept")
	_ok(book.stunts[2]["name"] == "Tex (2)" and book.set_aside.get("stunts", []).size() == 1 and book.set_aside["stunts"][0]["name"] == "None", "a second of one name is numbered, and one with nobody it can use is set aside")
	_ok(book.problems.size() == 2, "both of which are said %s" % [book.problems])
	_ok(book.save() == "" and _read_book(path)["stunts"][1]["men"].has("SS") and _read_book(path)["set_aside"]["stunts"][0]["name"] == "None", "and all of it is written back")
	_remove_playbook(path)


## The id of a built-in play as it was first worked out from its formation
## and its name. An id, once given, is never worked out again.
func _slug(formation: String, name: String) -> String:
	var parts: Array[String] = []
	for text: String in [formation, name]:
		var out := ""
		for c: String in text.to_lower():
			out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
		while out.contains("__"):
			out = out.replace("__", "_")
		parts.append(out.trim_prefix("_").trim_suffix("_"))
	return "%s.%s" % parts


## Every play has an id that never changes. A saved game, a tendency table or
## a report that names a play by its id means the same play for ever.
func test_ids_are_frozen() -> void:
	var plays := OffensePlaybook.for_people()
	var kicks: Array[PlayData] = [OffensePlaybook.punt(), OffensePlaybook.field_goal(), OffensePlaybook.extra_point()]
	var calls := DefensePlaybook.for_people()
	var play_ids: Array = plays.map(func(p: PlayData) -> String: return p.id)
	var kick_ids: Array = kicks.map(func(p: PlayData) -> String: return p.id)
	var call_ids: Array = calls.map(func(d: DefPlayData) -> String: return d.id)
	_ok(play_ids == CPU_PLAY_IDS + PEOPLE_PLAY_IDS, "the plays a person may call are the ones on the list, in order %s" % [play_ids])
	_ok(kick_ids == KICK_IDS, "and the kicks %s" % [kick_ids])
	_ok(call_ids == CPU_CALL_IDS + PEOPLE_CALL_IDS, "and the defensive calls %s" % [call_ids])
	_ok(CPU_PLAY_IDS.size() == 35 and PEOPLE_PLAY_IDS.size() == 2 and KICK_IDS.size() == 3 and FIRST_CALL_IDS.size() == 7 and FRONT_CALL_IDS.size() == 16 and PEOPLE_CALL_IDS.size() == 1, "64 of them in all")
	var all_ids: Array = play_ids + kick_ids + call_ids
	var seen := {}
	for id: String in all_ids:
		_ok(id != "" and not seen.has(id) and not id.begins_with(CustomPlaybook.OWN_ID) and not id.contains("\n"), "'%s' is an id of its own, and cannot be taken for a saved play's" % id)
		seen[id] = true
	_ok(_same_set(PlayPick.ORIGINALS, play_ids.filter(func(id: String) -> bool: return id.get_slice(".", 0) not in ["ace", "i_form", "spread"]) + kick_ids + FIRST_CALL_IDS + PEOPLE_CALL_IDS) and PlayPick.ORIGINALS.size() == 36, "the plays a bare name means in a test are the ones there were before a name could be used twice")
	# Each was made from the formation and the name the play had on the day it
	# was given one. These names are written out here, not read from the
	# play: if a play is ever renamed, its id stays what this says.
	var first_names := {
		"singleback.inside_zone": ["Singleback", "Inside Zone"], "singleback.outside_toss": ["Singleback", "Outside Toss"],
		"shotgun.slants": ["Shotgun", "Slants"], "singleback.curl_flat": ["Singleback", "Curl Flat"],
		"shotgun.four_verticals": ["Shotgun", "Four Verticals"], "singleback.pa_post": ["Singleback", "PA Post"],
		"singleback.pa_naked": ["Singleback", "PA Naked"], "singleback.pa_boot": ["Singleback", "PA Boot"],
		"shotgun.shallow_cross": ["Shotgun", "Shallow Cross"], "shotgun.drive": ["Shotgun", "Drive"],
		"shotgun.post_wheel": ["Shotgun", "Post Wheel"], "shotgun.strum": ["Shotgun", "Strum"], "shotgun.texas": ["Shotgun", "Texas"],
		"shotgun.smash": ["Shotgun", "Smash"], "shotgun.spot": ["Shotgun", "Spot"], "shotgun.y_cross": ["Shotgun", "Y Cross"],
		"shotgun.ohio": ["Shotgun", "Ohio"],
		"shotgun.zone_read": ["Shotgun", "Zone Read"], "shotgun.power_read": ["Shotgun", "Power Read"],
		"shotgun.speed_option": ["Shotgun", "Speed Option"], "shotgun.orbit_option": ["Shotgun", "Orbit Option"],
		"shotgun.rpo_slant": ["Shotgun", "RPO Slant"], "shotgun.rpo_bubble": ["Shotgun", "RPO Bubble"],
		"shotgun.rpo_flat_keeper": ["Shotgun", "RPO Flat Keeper"], "shotgun.rpo_stick_keeper": ["Shotgun", "RPO Stick Keeper"],
		"ace.duo": ["Ace", "Duo"], "ace.outside_zone": ["Ace", "Outside Zone"], "ace.y_corner": ["Ace", "Y Corner"], "ace.pa_crossers": ["Ace", "PA Crossers"],
		"i_form.iso": ["I-Form", "Iso"], "i_form.power": ["I-Form", "Power"], "i_form.fullback_flat": ["I-Form", "Fullback Flat"], "i_form.pa_seam": ["I-Form", "PA Seam"],
		"spread.spread_zone": ["Spread", "Spread Zone"], "spread.draw": ["Spread", "Draw"], "spread.slot_cross": ["Spread", "Slot Cross"], "spread.levels": ["Spread", "Levels"],
		"special.punt": ["Special teams", "Punt"], "special.field_goal": ["Special teams", "Field Goal"], "special.extra_point": ["Special teams", "Extra Point"],
		"4_3_base.cover_2": ["4-3 Base", "Cover 2"], "4_3_base.tampa_2": ["4-3 Base", "Tampa 2"], "4_3_base.cover_3": ["4-3 Base", "Cover 3"],
		"4_3_base.cover_1_man": ["4-3 Base", "Cover 1 Man"], "4_3_pressure.man_blitz": ["4-3 Pressure", "Man Blitz"],
		"4_3_base.cover_4": ["4-3 Base", "Cover 4"], "4_3_base.cover_2_man": ["4-3 Base", "Cover 2 Man"],
		"4_3_pressure.goal_line": ["4-3 Pressure", "Goal Line"],
		"4_3_over.cover_3": ["4-3 Over", "Cover 3"], "4_3_over.cover_4": ["4-3 Over", "Cover 4"],
		"4_3_over.cover_1_man": ["4-3 Over", "Cover 1 Man"], "4_3_over.sam_fire_zone": ["4-3 Over", "Sam Fire Zone"],
		"under_front.cover_3": ["Under Front", "Cover 3"], "under_front.tex_cover_1": ["Under Front", "Tex Cover 1"],
		"3_4_okie.cover_3": ["3-4 Okie", "Cover 3"], "3_4_okie.okie_fire_zone": ["3-4 Okie", "Okie Fire Zone"],
		"nickel_4_2_5.cover_3": ["Nickel 4-2-5", "Cover 3"], "nickel_4_2_5.cover_2_man": ["Nickel 4-2-5", "Cover 2 Man"],
		"nickel_4_2_5.nickel_fire": ["Nickel 4-2-5", "Nickel Fire"],
		"dime_4_1_6.cover_4": ["Dime 4-1-6", "Cover 4"], "dime_4_1_6.dime_sim": ["Dime 4-1-6", "Dime Sim"],
		"bear_46.cover_1_man": ["Bear 46", "Cover 1 Man"], "bear_46.bear_zero": ["Bear 46", "Bear Zero"],
		"prevent.prevent_quarters": ["Prevent", "Prevent Quarters"],
	}
	_ok(_same_set(first_names.keys(), all_ids), "every one of them is accounted for")
	for id: String in first_names:
		# A kick's id says only that it is a special teams play.
		var made := _slug("Special" if id in KICK_IDS else first_names[id][0], first_names[id][1])
		_ok(made == id, "%s was made from %s and %s (%s)" % [id, first_names[id][0], first_names[id][1], made])
	# Today every play still has the name its id was made from.
	for p: Variant in plays + kicks:
		_ok(first_names.has(p.id) and first_names[p.id] == [p.formation, p.name], "%s is %s in %s" % [p.id, p.name, p.formation])
	for d: DefPlayData in calls:
		_ok(first_names.has(d.id) and first_names[d.id] == [d.formation, d.name], "%s is %s in %s" % [d.id, d.name, d.formation])

	# The id is the play's whatever is done to the play.
	for p: PlayData in plays + kicks:
		_ok(p.copy().id == p.id and p.mirrored().id == p.id and p.mirrored().mirrored().id == p.id, "%s keeps its id when it is copied or flipped" % p.id)
		_ok(not p.own and p.src == "built" and p.shown == "", "%s: and is the game's own" % p.id)
		_ok(GoalLine.adapt(p, 97.0, 0.0).id == p.id, "%s keeps it at the goal line" % p.id)
	for d: DefPlayData in calls:
		_ok(d.copy().id == d.id and d.mirrored().id == d.id and not d.own and d.src == "built" and d.shown == "", "%s keeps its id when it is copied or flipped" % d.id)
		var laid := StuntPackage.apply(d, StuntPackage.package("mike_a"))
		_ok(laid.id == d.id, "%s keeps it with a stunt laid over it" % d.id)
	var renamed := OffensePlaybook.slants()
	renamed.name = "Quick Slants"
	renamed.formation = "Gun"
	_ok(renamed.copy().id == "shotgun.slants", "a name is only a name: the id does not follow it")
	_ok(OffensePlaybook.slants().id == OffensePlaybook.slants().id and DefensePlaybook.cover_3().id == "4_3_base.cover_3", "and a play made twice is the same play")

	# The computer's defense goes by them.
	for scheme: String in DefScheme.ALL:
		_ok(DefScheme.BASE[scheme] in CPU_CALL_IDS, "%s is built on a call there is (%s)" % [scheme, DefScheme.BASE[scheme]])
		for id: String in DefScheme.MIX[scheme]:
			_ok(id in CPU_CALL_IDS, "%s: %s is one of the computer's calls" % [scheme, id])
	_ok(DefScheme.COVER_2_CALL == "4_3_base.cover_2" and DefScheme.weight(DefScheme.COVER_3, "4_3_base.cover_3", 1, 10.0) > DefScheme.weight(DefScheme.COVER_3, "4_3_base.tampa_2", 1, 10.0), "and weighs a call by its id")
	_ok(DefScheme.weight(DefScheme.COVER_3, "Cover 3", 1, 10.0) == 0.0 and DefScheme.weight(DefScheme.COVER_3, "own:built\n4-3 base\ncover 3", 1, 10.0) == 0.0, "never by a name, so a saved call that shares one is never the computer's")

	# A saved play's id is where it is and what it is called.
	var path := _temp_playbook()
	var book := _book_at(path)
	var front := _moved(DefFormations.base(), {"FS": Vector2(0.0, 18.0)})
	_ok(book.save_def_formation("Big Nickel", front) == "" and book.save_def_play("Fire", "Big Nickel", front, _jobs()) == "" and book.save_def_play("Fire", "Prevent", DefFormations.prevent(), _jobs()) == "", "two saved calls")
	_ok(book.save_play("Mesh", "Shotgun", Formations.shotgun(), _routes()) == "" and book.save_run("Lead", "Shotgun", Formations.shotgun(), _counter_spec(Formations.shotgun())) == "", "a saved pass and a saved run")
	var saved_ids := func(b: CustomPlaybook) -> Array:
		var out: Array = []
		for p: PlayData in b.play_data():
			out.append(p.id)
		for d: DefPlayData in b.def_play_data():
			out.append(d.id)
		return out
	var want := ["own:built\nshotgun\nmesh", "own:built\nshotgun\nlead", "own:own\nbig nickel\nfire", "own:built\nprevent\nfire"]
	_ok(saved_ids.call(book) == want, "each has the id its formation and name give it %s" % [saved_ids.call(book)])
	_ok(book.def_play_data()[0].id == CustomPlaybook.OWN_ID + CustomPlaybook.key("own", "Big Nickel", "Fire") and book.def_play_data()[0].own and book.def_play_data()[0].src == "own", "which is its key, marked as a saved play's")
	_ok(saved_ids.call(_book_at(path)) == want, "the same when it is loaded again")
	var later := _book_at(path, {"def_formations": ["Big Nickel"], "def_plays": [CustomPlaybook.key("built", "Prevent", "Fire")], "plays": [CustomPlaybook.key("built", "Shotgun", "Mesh")]})
	_ok(saved_ids.call(later) == want and later.def_play_data()[1].shown == "Fire (yours)", "and the same when the game comes to have plays of those names")
	for p: PlayData in book.play_data():
		_ok(p.copy().id == p.id and p.mirrored().id == p.id and p.copy().own and p.copy().src == p.src, "%s keeps its id, and whose it is, when it is copied or flipped" % p.name)
	for d: DefPlayData in later.def_play_data():
		_ok(d.copy().id == d.id and d.mirrored().id == d.id and d.copy().own and d.mirrored().src == d.src and d.mirrored().shown == d.shown, "%s keeps its id, whose it is and how it is shown" % d.name)
	_ok(book.save_def_play("Fire", "Big Nickel", front, _jobs({"SS": "hook_mid"}), "Fire") == "" and book.save_play("Mesh", "Shotgun", Formations.shotgun(), _routes({"X": "curl"}), "Mesh") == "" and saved_ids.call(book) == want, "redrawing a play does not change its id")
	_ok(book.save_def_play("Blaze", "Big Nickel", front, _jobs(), CustomPlaybook.key("own", "Big Nickel", "Fire")) == "" and saved_ids.call(book)[2] == "own:own\nbig nickel\nblaze" and saved_ids.call(book)[3] == want[3], "renaming it does, and no other play's")
	_remove_playbook(path)


## An entry that cannot be used is put to one side, not thrown away: it is
## written back just as it was, and tried again whenever the file is loaded.
func test_set_aside_keeps_the_rest() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	var ten := _spots_json(base)
	ten.erase("WLB")
	var good_call := {"name": "Good", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base), "assigns": _jobs()}
	var short_call := {"name": "Ten Men", "formation": "4-3 Base", "in": "built", "positions": ten, "assigns": _jobs(), "gaps": {"DT1": -1}}
	var no_jobs := {"name": "No Jobs", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base)}
	var held_call := {"name": "Held", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base), "assigns": _jobs({"SS": "hook_mid"})}
	var offside := _spots_json(_moved(Formations.shotgun(), {"X": Vector2(-18.0, 3.0)}))
	var bad_play := {"name": "No Routes", "formation": "Shotgun", "in": "built", "positions": _spots_json(Formations.shotgun()), "routes": {"X": "no_such_route"}, "motion": {}}
	var long_name := {"name": "A name that is far too long to be shown", "positions": _spots_json(_trips())}
	var data := {
		"version": 4,
		"formations": [{"name": "Trips", "positions": _spots_json(_trips())}, {"name": "Offside", "positions": offside}, long_name],
		"plays": [bad_play, {"name": "Mesh", "formation": "Trips", "in": "own", "positions": _spots_json(_trips()), "routes": _routes(), "motion": {}}],
		"schemes": [{"name": "Empty", "blocks": {"C": {"block": "no_such_block"}}, "toward": 1}, 7],
		"def_formations": [{"name": "Ten", "positions": ten}],
		"def_plays": [good_call, short_call, "junk", no_jobs],
		"stunts": [{"name": "Nobody", "toward": 0, "men": {"SS": {"job": "spy"}}}],
		"set_aside": {"def_plays": [{"name": "Older", "formation": "4-3 Base", "positions": ten, "assigns": _jobs()}, held_call], "plays": [], "mystery": [1, 2]},
	}
	var text := _write_book(path, data)
	var book := _book_at(path)
	_ok(FileAccess.get_file_as_string(path) == text, "loading does not touch the file")
	_ok(_book_names(book.formations) == ["Trips"] and _book_names(book.plays) == ["Mesh [Trips]"] and book.schemes.is_empty() and book.def_formations.is_empty() and book.stunts.is_empty(), "what can be used is loaded")
	_ok(_book_names(book.def_plays) == ["Good [4-3 Base]", "Held [4-3 Base]"], "with an entry set aside before that can be used now: it is a play again %s" % [_book_names(book.def_plays)])
	var aside := book.set_aside
	_ok(_same_set(aside.keys(), ["formations", "plays", "schemes", "def_formations", "def_plays", "stunts", "mystery"]), "everything else is put to one side, list by list %s" % [aside.keys()])
	_ok(aside["formations"].size() == 2 and aside["plays"].size() == 1 and aside["schemes"].size() == 2 and aside["def_formations"].size() == 1 and aside["def_plays"].size() == 4 and aside["stunts"].size() == 1, "eleven entries in all")
	_ok(_said(JSON.stringify(aside["def_plays"])) == _said(JSON.stringify([short_call, "junk", no_jobs, data["set_aside"]["def_plays"][0]])), "each exactly as the file has it, in the order they were met")
	_ok(aside["schemes"][1] is float and aside["mystery"].size() == 2, "even what is no entry at all, or no list this version has")
	_ok(book.problems.size() == 11 and book.problems.all(func(line: String) -> bool: return line.ends_with(" It stays in the file as it is.")), "each is reported, and said to be kept (%d) %s" % [book.problems.size(), book.problems])
	_ok(book.problems.any(func(line: String) -> bool: return line.begins_with("Defensive play Ten Men cannot be used: ")) and book.problems.any(func(line: String) -> bool: return line.begins_with("Formation Offside cannot be used: ")), "by name, with what is wrong with it")
	_ok(not book.will_back_up(), "setting an entry aside is no reason to back the file up: nothing is lost by saving it")
	var found := Checker.findings(_read_book(path), book)
	_ok(found.size() == 12 and found.all(func(line: String) -> bool: return line.ends_with(Checker.STAYS)), "the checker lists them as not loaded, and as kept (%d) %s" % [found.size(), found])
	_ok(found.filter(func(line: String) -> bool: return line.begins_with("NOT LOADED: ")).size() == 11 and found.any(func(line: String) -> bool: return line.begins_with("NOT READ: \"set_aside.mystery\"")), "with the list nobody reads")

	# Saved: every one of them is still in the file.
	_ok(book.save() == "" and not FileAccess.file_exists(path + ".bak"), "the playbook is saved, and no older file is kept")
	var saved := _read_book(path)
	var want: Dictionary = data.duplicate(true)
	want["formations"] = [data["formations"][0]]
	want["plays"] = [data["plays"][1]]
	want["schemes"] = []
	want["def_formations"] = []
	want["def_plays"] = [good_call, held_call]
	want["stunts"] = []
	want["set_aside"] = {
		"formations": [data["formations"][1], long_name], "plays": [bad_play], "schemes": data["schemes"],
		"def_formations": data["def_formations"], "def_plays": [short_call, "junk", no_jobs, data["set_aside"]["def_plays"][0]],
		"stunts": data["stunts"], "mystery": [1, 2],
	}
	_ok(_said(JSON.stringify(saved)) == _said(JSON.stringify(want)), "the file holds every entry it held: the usable ones in their lists, the rest set aside as they were")
	var first := FileAccess.get_file_as_string(path)
	var again := _book_at(path)
	_ok(_book_names(again.def_plays) == _book_names(book.def_plays) and again.problems.size() == 11 and _said(JSON.stringify(again.set_aside)) == _said(JSON.stringify(book.set_aside)), "loaded again, the same plays and the same entries set aside %s" % [again.problems])
	_ok(again.save() == "" and FileAccess.get_file_as_string(path) == first, "and saved again, the same file byte for byte")
	_ok(Checker.findings(_read_book(path), again).size() == 12, "the checker still counts every one of them")

	# The playbook is used and edited as ever, and they stay.
	_ok(again.save_def_play("New", "4-3 Base", base, _jobs()) == "" and again.remove_play(again.def_plays, CustomPlaybook.key("built", "4-3 Base", "Good")) == "" and again.save_formation("Bunch", _bunch()) == "", "plays are saved and deleted")
	var third := _book_at(path)
	_ok(_book_names(third.def_plays) == ["Held [4-3 Base]", "New [4-3 Base]"] and _said(JSON.stringify(third.set_aside)) == _said(JSON.stringify(book.set_aside)), "and what was set aside is all still there %s" % [_book_names(third.def_plays)])
	_ok(third.save_def_play("Ten Men", "4-3 Base", base, _jobs()) == "", "a name that only an entry set aside has is free")
	_ok(not FileAccess.file_exists(path + ".bak"), "none of it made an older file to keep")
	_remove_playbook(path)

	# A file from an older version: the same, and that file is kept whole.
	var old := _write_book(path, {
		"version": 3, "formations": [], "plays": [bad_play], "schemes": [],
		"def_formations": [{"name": "Ten", "positions": ten}],
		"def_plays": [good_call, short_call],
		"set_aside": {"def_plays": [held_call]},
	})
	book = _book_at(path)
	_ok(_book_names(book.def_plays) == ["Good [4-3 Base]"] and book.problems.size() == 3 and book.set_aside["def_plays"].size() == 2, "an older file's bad entries are set aside too, and whatever it has under that name is left alone %s" % [book.problems])
	_ok(book.save() == "" and FileAccess.get_file_as_string(path + ".bak") == old, "the old file is kept, being an older version")
	saved = _read_book(path)
	_ok(saved["set_aside"]["def_plays"].size() == 2 and saved["set_aside"]["plays"].size() == 1 and saved["set_aside"]["def_formations"].size() == 1 and saved["def_plays"].size() == 1, "and the new one has every entry")
	again = _book_at(path)
	_ok(_book_names(again.def_plays) == ["Good [4-3 Base]", "Held [4-3 Base]"] and again.set_aside["def_plays"].size() == 1, "where each is tried again %s" % [_book_names(again.def_plays)])
	_remove_playbook(path)

	# A file may have something that is no list where its set-aside entries
	# should be. What this load sets aside is still kept, and so is that.
	for version: int in [4, 3]:
		var damaged := {
			"version": version, "formations": [], "plays": [bad_play], "def_formations": [], "def_plays": [good_call, short_call, "junk"],
			"schemes": [7], "stunts": [],
			"set_aside": {"plays": {"x": 1}, "schemes": "notalist", "def_plays": 12, "stunts": null, "formations": [long_name], "mystery": {"plays": 3}},
		}
		if version < 4:
			damaged.erase("stunts")
		var as_it_was := _write_book(path, damaged)
		book = _book_at(path)
		var kept_plays: Array = book.set_aside.get("plays") if book.set_aside.get("plays") is Array else []
		var kept_calls: Array = book.set_aside.get("def_plays") if book.set_aside.get("def_plays") is Array else []
		var kept_schemes: Array = book.set_aside.get("schemes") if book.set_aside.get("schemes") is Array else []
		_ok(_said(JSON.stringify(kept_plays)) == _said(JSON.stringify([bad_play, {"x": 1}])), "version %d: the play set aside is kept, with what was there in place of a list %s" % [version, book.set_aside.get("plays")])
		_ok(_said(JSON.stringify(kept_calls)) == _said(JSON.stringify([short_call, "junk", 12])) and _said(JSON.stringify(kept_schemes)) == _said(JSON.stringify([7, "notalist"])), "version %d: and the calls and the scheme %s %s" % [version, book.set_aside.get("def_plays"), book.set_aside.get("schemes")])
		_ok(_said(JSON.stringify(book.set_aside.get("formations"))) == _said(JSON.stringify([long_name])) and _said(JSON.stringify(book.set_aside.get("mystery"))) == _said(JSON.stringify({"plays": 3})) and not book.set_aside.has("stunts"), "version %d: a list is read as ever, and what is nobody's list is left as it is %s" % [version, book.set_aside.keys()])
		_ok(book.problems.filter(func(line: String) -> bool: return line.ends_with(" It stays in the file as it is.")).size() == (5 if version == 4 else 4), "version %d: every entry said to stay in the file %s" % [version, book.problems])
		for what: String in ["plays", "blocking schemes", "defensive plays"]:
			_ok(("The saved playbook has no list of the %s that were set aside." % what) in book.problems, "version %d: the missing list of %s is reported" % [version, what])
		_ok(book.will_back_up() and FileAccess.get_file_as_string(path) == as_it_was, "version %d: such a file is kept whole when it is next replaced, and loading has not touched it" % version)
		_ok(book.save() == "" and FileAccess.get_file_as_string(path + ".bak") == as_it_was, "version %d: saved, the file as it was is beside the new one" % version)
		saved = _read_book(path)
		var aside_now: Dictionary = saved.get("set_aside", {})
		_ok(_said(JSON.stringify(aside_now.get("plays"))) == _said(JSON.stringify([bad_play, {"x": 1}])) and _said(JSON.stringify(aside_now.get("def_plays"))) == _said(JSON.stringify([short_call, "junk", 12])) and _said(JSON.stringify(aside_now.get("schemes"))) == _said(JSON.stringify([7, "notalist"])),
			"version %d: and the new one still has every entry that was said to stay %s" % [version, aside_now])
		_ok(_said(JSON.stringify(aside_now.get("mystery"))) == _said(JSON.stringify({"plays": 3})) and aside_now.get("formations", []).size() == 1, "version %d: with the rest of what was set aside" % version)
		again = _book_at(path)
		var first_save := FileAccess.get_file_as_string(path)
		_ok(not again.will_back_up() and _said(JSON.stringify(again.set_aside)) == _said(JSON.stringify(aside_now)), "version %d: loaded again, the same things are set aside, and the file is now sound" % version)
		_ok(again.save() == "" and FileAccess.get_file_as_string(path) == first_save and not FileAccess.file_exists(path + ".bak2"), "version %d: and saving it changes no byte" % version)
		_remove_playbook(path)


## A playbook of every version the game has written loads, and the first save
## keeps the older file. A version this build has never heard of is refused,
## and kept.
func test_a_v4_file_is_refused_by_nothing() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	var gun := Formations.shotgun()
	_ok(CustomPlaybook.VERSION == 4 and CustomPlaybook.READS == [1, 2, 3, 4], "this build writes version 4 and reads every version there has been")
	var lists := {
		"formations": [{"name": "Trips", "positions": _spots_json(_trips())}],
		"plays": [{"name": "Mesh", "formation": "Trips", "positions": _spots_json(_trips()), "routes": _routes(), "motion": {}}],
		"def_formations": [{"name": "Big Nickel", "positions": _spots_json(base)}],
		"def_plays": [{"name": "Fire", "formation": "Big Nickel", "positions": _spots_json(base), "assigns": _jobs()}],
		"schemes": [{"name": "My Blocks", "blocks": _counter_spec(gun)["blocks"], "toward": -1}],
		"stunts": [{"name": "Mike Late", "toward": 0, "men": {"MLB": {"job": "delay", "gap": -1, "delay": 0.8}}}],
	}
	for version: int in CustomPlaybook.READS:
		var data := {"version": version}
		var had: Array[String] = []
		for key: String in CustomPlaybook.LISTS:
			if version >= int(CustomPlaybook.SINCE[key]):
				data[key] = (lists[key] as Array).duplicate(true)
				had.append(key)
		if version == CustomPlaybook.VERSION:
			data["plays"][0]["in"] = "own"
			data["def_plays"][0]["in"] = "own"
			data["def_plays"][0]["gaps"] = {"DT1": -1}
			data["set_aside"] = {}
		var text := _write_book(path, data)
		var book := _book_at(path)
		_ok(book.problems.is_empty(), "version %d: the file loads without complaint %s" % [version, book.problems])
		_ok(FileAccess.get_file_as_string(path) == text, "version %d: and is not touched by it" % version)
		var loaded := Checker.lists_of(book)
		for key: String in CustomPlaybook.LISTS:
			_ok((loaded[key] as Array).size() == (1 if key in had else 0), "version %d: its %s are loaded (%d)" % [version, key, (loaded[key] as Array).size()])
		_ok(Checker.findings(_read_book(path), book).is_empty(), "version %d: nothing in it is left out %s" % [version, Checker.findings(_read_book(path), book)])
		_ok(book.plays[0]["in"] == "own" and (version < 2 or book.def_plays[0]["in"] == "own"), "version %d: each play is in the formation saved with it" % version)
		for p: PlayData in book.play_data():
			_ok(p.validate().is_empty() and p.id == "own:own\ntrips\nmesh", "version %d: %s can be called" % [version, p.name])
		for d: DefPlayData in book.def_play_data():
			_ok(d.validate().is_empty() and d.resolve(OffensePlaybook.slants()).size() == 11 and (d.assign["DT1"].get("gap") == -1) == (version == 4), "version %d: %s can be called" % [version, d.name])
		_ok(book.will_back_up() == (version < CustomPlaybook.VERSION), "version %d: %s" % [version, "it is an older file, to be kept" if version < 4 else "it is this version's own file"])
		_ok(book.save_formation("Bunch", _bunch()) == "", "version %d: something new can be saved to it" % version)
		_ok(FileAccess.file_exists(path + ".bak") == (version < CustomPlaybook.VERSION) and (version == CustomPlaybook.VERSION or FileAccess.get_file_as_string(path + ".bak") == text), "version %d: %s" % [version, "the older file is kept, byte for byte" if version < 4 else "and no copy is made of it"])
		var saved := _read_book(path)
		_ok(int(saved.get("version", 0)) == CustomPlaybook.VERSION and CustomPlaybook.LISTS.all(func(key: String) -> bool: return saved.get(key) is Array) and saved.get("set_aside") is Dictionary, "version %d: what is written is this version's file, with every list" % version)
		var again := _book_at(path)
		_ok(again.problems.is_empty() and not again.will_back_up() and again.formations.size() == 2, "version %d: which loads %s" % [version, again.problems])
		loaded = Checker.lists_of(again)
		for key: String in had:
			_ok((loaded[key] as Array).size() == (2 if key == "formations" else 1), "version %d: with its %s" % [version, key])
		_ok(again.save_formation("Bunch", _bunch(), "Bunch") == "" and not FileAccess.file_exists(path + ".bak2"), "version %d: and is never backed up again" % version)
		_remove_playbook(path)

	# What this build has never heard of is refused whole, and never lost.
	for odd: Variant in [5, 99, 0, -4, "4", null, [4], 4000000000.0]:
		var data := {"version": odd, "formations": lists["formations"], "plays": lists["plays"], "def_formations": [], "def_plays": [], "schemes": [], "stunts": [], "set_aside": {}}
		if odd == null:
			data.erase("version")
		var text := _write_book(path, data)
		var book := _book_at(path)
		_ok(book.problems == ["The saved playbook could not be read."] and book.formations.is_empty() and book.plays.is_empty() and book.set_aside.is_empty() and book.kept.is_empty(), "a file that says it is version %s is not read %s" % [JSON.stringify(odd), book.problems])
		_ok(FileAccess.get_file_as_string(path) == text and not FileAccess.file_exists(path + ".bak"), "version %s: nor touched" % JSON.stringify(odd))
		_ok(book.will_back_up() and book.save_formation("Bunch", _bunch()) == "", "version %s: the game can still save a playbook" % JSON.stringify(odd))
		_ok(FileAccess.get_file_as_string(path + ".bak") == text, "version %s: and the file it could not read is kept beside it, byte for byte" % JSON.stringify(odd))
		_ok(_book_at(path).problems.is_empty() and _book_at(path).formations.size() == 1, "version %s: the new one being a playbook of this version" % JSON.stringify(odd))
		_remove_playbook(path)


## A part of a call or a package that the player chooses again is written as
## they chose it, whatever the file had there that was not understood, even
## when that was the only thing the entry had left over.
func test_a_part_chosen_again_is_theirs() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	var old_stunt := {"name": "Old", "toward": 1, "men": {"DT2": {"job": "penetrate", "gap": 9}, "FS": {"job": "teleport", "gap": 9}}}
	var data := {
		"version": 4, "formations": [], "plays": [], "schemes": [],
		"def_formations": [{"name": "Odd Front", "positions": _spots_json(base), "tech": {"DT1": "L1", "NT": "0"}}],
		"def_plays": [{
			"name": "Call", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base), "assigns": _jobs(),
			"tech": {"DT1": "L1", "WLB": "Q77"}, "stunt": old_stunt.duplicate(true),
		}],
		"stunts": [
			{"name": "My Tex", "toward": 7, "men": {"DT2": {"job": "penetrate", "gap": 9}, "MLB": {"job": "teleport"}}},
			{"name": "Tagged", "toward": 1, "colour": "red", "men": {"MLB": {"job": "blitz", "gap": 1, "speed": "fast"}}},
		],
		"set_aside": {},
	}
	var text := _write_book(path, data)
	var book := _book_at(path)
	_ok(book.problems.is_empty() and book.def_plays.size() == 1 and book.stunts.size() == 2 and book.def_formations.size() == 1, "the file loads %s" % [book.problems])
	_ok(book.stunts[0]["men"] == {"DT2": {"job": "penetrate"}} and book.stunts[0]["toward"] == 0 and book.stunts[0]["_rest"] == {"toward": 7.0, "men": {"DT2": {"gap": 9.0}, "MLB": {"job": "teleport"}}}, "the package with what was understood of it, and the rest put by %s" % [book.stunts[0]])
	_ok(_same_set(book.def_plays[0].get("_rest", {}).keys(), ["tech", "stunt"]) and book.def_plays[0]["stunt"]["men"] == {"DT2": {"job": "penetrate"}}, "the call the same %s" % [book.def_plays[0].get("_rest")])

	# Saved again as it is, nothing has been chosen again and nothing changes.
	_ok(_save_everything_again(book) == "" and _said(FileAccess.get_file_as_string(path)) == _said(text), "saved as it stands, every part of it, the file says what it said")

	# The package is drawn up again.
	var men := {"DT2": {"job": "penetrate", "gap": 3}, "MLB": {"job": "blitz", "gap": -1}}
	_ok(book.save_stunt("My Tex", men, 0) == "" and book.stunts[0]["men"] == men, "its men are chosen again")
	var wrote: Dictionary = _read_book(path)["stunts"][0]
	_ok(_said(JSON.stringify(wrote)) == _said(JSON.stringify({"name": "My Tex", "toward": 7, "men": men})), "the file has the men as they were chosen, and the side nobody chose again as it was %s" % [wrote])
	var again := _book_at(path)
	_ok(again.problems.is_empty() and again.stunts[0]["men"] == men and again.stunts[0]["_rest"] == {"toward": 7.0}, "and they are the men that come back %s" % [again.stunts[0]])
	_ok(again.save_stunt("My Tex", men, -1) == "" and _read_book(path)["stunts"][0] == {"name": "My Tex", "toward": -1.0, "men": _read_book(path)["stunts"][0]["men"]}, "the side is chosen again, and is written as chosen %s" % [_read_book(path)["stunts"][0]])
	_ok(not again.stunts[0].has("_rest") and _book_at(path).stunts[0] == {"name": "My Tex", "toward": -1, "men": men}, "with nothing left over, the package says nothing of a rest %s" % [again.stunts[0]])
	# A package whose men are changed keeps what the file said of the package
	# itself, and one saved over an entry that had a rest does not get it back.
	_ok(again.save_stunt("Tagged", {"MLB": {"job": "blitz", "gap": 2}}, 1) == "", "another package has a man's gap changed")
	wrote = _read_book(path)["stunts"][1]
	_ok(_said(JSON.stringify(wrote)) == _said(JSON.stringify({"name": "Tagged", "toward": 1, "colour": "red", "men": {"MLB": {"job": "blitz", "gap": 2}}})), "it keeps what was not about its men, and the men are as chosen %s" % [wrote])

	# The call: a new stunt, and its techniques cleared.
	var new_stunt := {"name": "New", "toward": -1, "men": {"DT2": {"job": "penetrate", "gap": 2}, "WLB": {"job": "blitz", "gap": -2}}}
	var key := CustomPlaybook.key("built", "4-3 Base", "Call")
	_ok(again.save_def_play("Call", "4-3 Base", base, _jobs(), key, {"stunt": new_stunt, "tech": {}}) == "", "the call is given another stunt, and no techniques")
	var written: Dictionary = _read_book(path)["def_plays"][0]
	_ok(_said(JSON.stringify(written.get("stunt"))) == _said(JSON.stringify(new_stunt)) and not written.has("tech") and not written.has("_rest"), "the file has that stunt and nothing of the old one, and no technique %s" % [written])
	_ok(not again.def_plays[0].has("_rest") and again.def_plays[0]["stunt"] == new_stunt, "and so has the playbook")
	var third := _book_at(path)
	_ok(third.problems.is_empty() and third.def_plays[0]["stunt"] == new_stunt and not third.def_plays[0].has("tech") and not third.def_plays[0].has("_rest"), "which is what comes back %s" % [third.def_plays[0]])
	var played := third.def_play_data()[0]
	_ok(played.assign["DT2"].get("gap") == 2 and played.assign["WLB"]["type"] == "rush" and played.assign["WLB"].get("gap") == -2 and played.assign["FS"]["type"] != "rush", "and what is played")
	# Edited without a word about its parts, it keeps them.
	_ok(third.save_def_play("Call", "4-3 Base", base, _jobs({"SS": "hook_mid"}), key) == "" and _said(JSON.stringify(_read_book(path)["def_plays"][0].get("stunt"))) == _said(JSON.stringify(new_stunt)), "a job is changed, and the stunt stays")

	# The formation: its techniques chosen again.
	_ok(third.def_formations[0]["_rest"] == {"tech": {"NT": "0"}}, "the front has a technique for a man nobody has")
	_ok(third.save_def_formation("Odd Front", base, "Odd Front", {"tech": {"DT1": "R3"}}) == "", "its techniques are chosen again")
	var front: Dictionary = _read_book(path)["def_formations"][0]
	_ok(front.get("tech") == {"DT1": "R3"} and not third.def_formations[0].has("_rest"), "and are written as chosen %s" % [front])
	_ok(third.save_def_formation("Odd Front", base, "Odd Front") == "" and _read_book(path)["def_formations"][0].get("tech") == {"DT1": "R3"}, "and kept when it is saved with no word of them")
	_ok(not FileAccess.file_exists(path + ".bak") and not _read_book(path).has("_rest"), "none of it made an older file to keep")
	_remove_playbook(path)


## A gap a file gives a man is read the same way wherever it is written: for
## the call's own gaps and for the stunt laid over it. One there is no place
## for is kept in the file and never reaches the field.
func test_stunt_gaps_in_a_file() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	var stunt := {"name": "Wide", "toward": 1, "men": {"SLB": {"job": "blitz", "gap": 5}, "MLB": {"job": "blitz", "gap": -1}}}
	var data := {
		"version": 4, "formations": [], "plays": [], "schemes": [], "def_formations": [],
		"def_plays": [{
			"name": "Call", "formation": "4-3 Base", "in": "built", "positions": _spots_json(base), "assigns": _jobs(),
			"gaps": {"DE1": 5, "DT1": -1, "DE2": -5}, "stunt": stunt.duplicate(true),
		}],
		"stunts": [stunt.duplicate(true)],
		"set_aside": {},
	}
	var text := _write_book(path, data)
	var book := _book_at(path)
	_ok(book.problems.is_empty() and book.def_plays.size() == 1 and book.stunts.size() == 1, "the file loads %s" % [book.problems])
	var e := book.def_plays[0]
	_ok(e.get("gaps") == {"DT1": -1} and e["_rest"].get("gaps") == {"DE1": 5.0, "DE2": -5.0}, "a gap there is no place for is put by among the call's own %s" % [e.get("_rest")])
	_ok(e["stunt"]["men"] == {"MLB": {"job": "blitz", "gap": -1}, "SLB": {"job": "blitz"}} and e["_rest"].get("stunt") == {"men": {"SLB": {"gap": 5.0}}}, "and in its stunt just the same %s" % [e["stunt"]])
	_ok(book.stunts[0]["men"]["SLB"] == {"job": "blitz"} and book.stunts[0]["_rest"] == {"men": {"SLB": {"gap": 5.0}}}, "and in a package saved on its own")
	var notes: Array[String] = []
	var d := book.def_play_data(notes)[0]
	_ok(notes.is_empty() and d.assign["SLB"]["type"] == "rush" and d.assign["MLB"].get("gap") == -1, "the call is played, with both of them coming %s" % [notes])
	var front := RushFront.assign(d.resolve(OffensePlaybook.slants()), d.assign, OffensePlaybook.slants().positions)
	var lost := 0
	for role: String in front:
		lost += int(not RushFront.GAP_X.has(absi(int(front[role]["gap"]))))
	_ok(front.has("SLB") and front.size() == 6 and lost == 0, "and every rusher has a gap there is a place for %s" % [front])
	for pack: Dictionary in book.packages():
		for role: String in pack["men"]:
			_ok(not pack["men"][role].has("gap") or StuntPackage.is_gap(pack["men"][role]["gap"]), "%s: %s is sent to a gap there is" % [pack["name"], role])
	_ok(book.save() == "" and _said(FileAccess.get_file_as_string(path)) == _said(text), "saved, the file still says what it said, wide gaps and all")
	_remove_playbook(path)


## The play last saved in the designer is the one the play-call screen picks
## when it closes. A formation that is renamed, deleted or made again changes
## what its plays are known by but never where they are in their list, so the
## designer notes the play's place before the formation is touched and reads
## its id from there afterwards (PlayDesigner._last_at and _keep_last). This
## is that, done by hand against a playbook.
func test_designer_keeps_up_with_a_formation() -> void:
	var path := _temp_playbook()
	var base := DefFormations.base()
	# A formation of their own, and a call that lost a formation of that
	# name long ago and was never taken in by this one.
	_write_book(path, {
		"version": 4, "formations": [], "plays": [], "schemes": [], "stunts": [], "set_aside": {},
		"def_formations": [{"name": "Solo", "positions": _spots_json(base)}],
		"def_plays": [{"name": "Yak", "formation": "Solo", "in": "lost", "positions": _spots_json(base), "assigns": _jobs()}],
	})
	var book := _book_at(path)
	var last := {"id": "", "list": book.def_plays}
	var offered := func() -> Array:
		var ids: Array = []
		for p: DefPlayData in book.def_play_data():
			ids.append(p.id)
		for p: PlayData in book.play_data():
			ids.append(p.id)
		return ids
	var keep := func(at: int) -> void:
		var list: Array[Dictionary] = last["list"]
		if at >= 0 and at < list.size():
			last["id"] = CustomPlaybook.id_of(list[at])
	# What the designer does around a formation that is saved or deleted.
	var front := func(name: String, replacing: String) -> String:
		var at := CustomPlaybook.find_id(last["list"], last["id"])
		var err := book.save_def_formation(name, base, replacing)
		if err == "":
			keep.call(at)
		return err
	var drop := func(name: String) -> String:
		var at := CustomPlaybook.find_id(last["list"], last["id"])
		var err := book.remove(book.def_formations, name)
		if err == "":
			keep.call(at)
		return err

	_ok(CustomPlaybook.find_id(book.def_plays, "") == -1 and CustomPlaybook.find_id(book.def_plays, "4_3_base.cover_3") == -1 and CustomPlaybook.find_id(book.def_plays, "lost\nsolo\nyak") == -1, "only a saved play has a place in the list")
	_ok(CustomPlaybook.id_of(book.def_plays[0]) == "own:lost\nsolo\nyak" and CustomPlaybook.find_id(book.def_plays, "own:lost\nsolo\nyak") == 0 and book.def_play_data()[0].id == "own:lost\nsolo\nyak", "and is found there by the id it is called by")

	# Renamed.
	_ok(front.call("Nick", "") == "" and book.save_def_play("Zed", "Nick", base, _jobs()) == "", "a call is saved in a formation of their own")
	last["id"] = CustomPlaybook.id_of(book.def_plays[1])
	_ok(last["id"] == "own:own\nnick\nzed" and last["id"] in offered.call(), "it is the one to pick (%s)" % String(last["id"]).c_escape())
	_ok(front.call("Dime", "Nick") == "" and CustomPlaybook.find_key(book.def_plays, CustomPlaybook.key("own", "Dime", "Zed")) == 1, "the formation is renamed, and the call with it")
	_ok(last["id"] == "own:own\ndime\nzed" and last["id"] in offered.call(), "and it is still the one to pick (%s)" % String(last["id"]).c_escape())
	_ok(front.call("Dime", "Dime") == "" and last["id"] == "own:own\ndime\nzed", "saved again as it is, nothing changes")
	_ok(front.call("4-3 Base", "Dime") != "" and last["id"] == "own:own\ndime\nzed", "nor when the new name is refused")
	# Deleted: the call has lost its formation.
	_ok(drop.call("Dime") == "" and last["id"] == "own:lost\ndime\nzed" and last["id"] in offered.call(), "the formation is deleted, and the call that lost it is still the one (%s)" % String(last["id"]).c_escape())
	# Made again: the call is taken in.
	_ok(front.call("Dime", "") == "" and last["id"] == "own:own\ndime\nzed" and last["id"] in offered.call(), "a new formation of that name takes it in, and it is still the one (%s)" % String(last["id"]).c_escape())
	# Deleted where another lost call has its name: it is given a number.
	_ok(book.save_def_play("Yak", "Solo", base, _jobs()) == "" and book.def_plays.size() == 3, "a Yak is saved in a formation that a lost Yak once had the name of")
	last["id"] = CustomPlaybook.id_of(book.def_plays[2])
	_ok(drop.call("Solo") == "" and last["id"] == "own:lost\nsolo\nyak (2)" and last["id"] in offered.call(), "when it loses its formation too, it is known by the name it is given (%s)" % String(last["id"]).c_escape())
	_ok(drop.call("Dime") == "" and book.def_formations.is_empty() and last["id"] == "own:lost\nsolo\nyak (2)", "and another formation's going changes nothing for it")
	# A play that is deleted is no longer anywhere, and nothing is made of that.
	_ok(book.remove_play(book.def_plays, CustomPlaybook.key("lost", "Solo", "Yak (2)")) == "" and CustomPlaybook.find_id(book.def_plays, last["id"]) == -1, "deleted, it is nowhere in the list")
	_ok(front.call("Solo", "") == "" and last["id"] == "own:lost\nsolo\nyak (2)" and last["id"] not in offered.call(), "and a formation saved afterwards does not make another play of it")

	# The other side of the ball is nothing to do with it.
	_ok(book.save_formation("Nick", _trips()) == "" and book.save_play("Zed", "Nick", _trips(), _routes()) == "", "a pass is saved in an offensive formation called Nick")
	last["id"] = CustomPlaybook.id_of(book.plays[0])
	last["list"] = book.plays
	_ok(front.call("Nick", "") == "" and book.save_def_play("Zed", "Nick", base, _jobs()) == "" and front.call("Quarter", "Nick") == "", "a defensive formation of the same name, with a call of the same name, is renamed")
	_ok(last["id"] == "own:own\nnick\nzed" and last["id"] in offered.call() and CustomPlaybook.find_key(book.def_plays, CustomPlaybook.key("own", "Quarter", "Zed")) >= 0, "and the pass is still the play to pick (%s)" % String(last["id"]).c_escape())
	var at := CustomPlaybook.find_id(book.plays, last["id"])
	_ok(book.save_formation("Bunch", _trips(), "Nick") == "", "its own formation is renamed")
	keep.call(at)
	_ok(last["id"] == "own:own\nbunch\nzed" and last["id"] in offered.call(), "and it follows (%s)" % String(last["id"]).c_escape())
	_remove_playbook(path)


# ------------------------------------------------------------------ fronts by technique

## How far from the ball each technique stands against the usual line, with a
## tight end 4.3 yards out.
const TECH_SEATS := [["0", 0.0], ["1", 0.6], ["2i", 1.1], ["2", 1.4], ["3", 2.0], ["4i", 2.5], ["4", 2.8], ["5", 3.3], ["7", 3.9], ["6", 4.3], ["9", 5.0]]
const OFF_SEATS := [["00", 0.0], ["10", 0.7], ["20", 1.4], ["30", 2.1], ["40", 2.8], ["50", 3.6]]
## How far from the tight end the three techniques that line up on him stand.
const ON_TIGHT_END := {"7": -0.4, "6": 0.0, "9": 0.7}
## The gap each technique plays, counted out from the ball.
const TECH_GAPS := {
	"0": 1, "1": 1, "2i": 1, "2": 1, "3": 2, "4i": 2, "4": 2, "5": 3, "7": 3, "6": 3, "9": 4,
	"00": 1, "10": 1, "20": 1, "30": 2, "40": 3, "50": 3,
}
## Who is in the box in each built-in formation.
const FRONT_SEVEN := ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]
const BUILT_BOXES := {
	"4-3 Base": FRONT_SEVEN, "4-3 Pressure": FRONT_SEVEN + ["SS"], "Prevent": DL,
	"4-3 Over": FRONT_SEVEN, "Under Front": FRONT_SEVEN, "3-4 Okie": FRONT_SEVEN,
	"Nickel 4-2-5": DL + ["WLB", "MLB"], "Dime 4-1-6": DL + ["MLB"], "Bear 46": FRONT_SEVEN + ["SS"],
}
## The formations whose men line up by technique, and how many of them have a
## hand down or stand up on the line.
const TECH_FRONTS := {"4-3 Over": 4, "Under Front": 5, "3-4 Okie": 5, "Nickel 4-2-5": 4, "Dime 4-1-6": 4, "Bear 46": 6}
## What each call from those fronts is: how many rush, how many are deep, the
## package laid over it, and the men in its box who go where their receivers
## go and so are given no technique.
const FRONT_CALLS := {
	"4_3_over.cover_3": [4, 3, "", []],
	"4_3_over.cover_4": [4, 4, "", []],
	"4_3_over.cover_1_man": [4, 1, "", ["SLB"]],
	"4_3_over.sam_fire_zone": [5, 3, "Fire Zone Strong", []],
	"under_front.cover_3": [4, 3, "", []],
	"under_front.tex_cover_1": [4, 1, "Tex", ["WLB"]],
	"3_4_okie.cover_3": [4, 3, "", []],
	"3_4_okie.okie_fire_zone": [5, 3, "Fire Zone Strong", []],
	"nickel_4_2_5.cover_3": [4, 3, "", []],
	"nickel_4_2_5.cover_2_man": [4, 2, "", ["MLB"]],
	"nickel_4_2_5.nickel_fire": [5, 1, "Nickel Edge", ["MLB"]],
	"dime_4_1_6.cover_4": [4, 4, "", []],
	"dime_4_1_6.dime_sim": [4, 4, "Sim Mike", []],
	"bear_46.cover_1_man": [5, 1, "", ["SLB", "SS"]],
	"bear_46.bear_zero": [6, 0, "Green Dog", ["SS"]],
	"prevent.prevent_quarters": [3, 4, "", []],
}


## An offensive formation as it looks in a mirror.
func _other_way(positions: Dictionary) -> Dictionary:
	var out := {}
	for role: String in positions:
		var v: Vector2 = positions[role]
		out[role] = Vector2(-v.x, v.y)
	return out


## What is wrong with where the eleven stand: somebody offside, or two men on
## one spot. "" when nothing is.
func _crowded(spots: Dictionary) -> String:
	for i in FC.DEF_ROLES.size():
		var a: Vector2 = spots[FC.DEF_ROLES[i]]
		if a.y < DefFormations.MIN_Y - 0.01:
			return "%s is offside" % FC.DEF_ROLES[i]
		for j in range(i + 1, FC.DEF_ROLES.size()):
			if a.distance_to(spots[FC.DEF_ROLES[j]]) < DefFormations.MIN_GAP - 0.01:
				return "%s and %s are on one spot" % [FC.DEF_ROLES[i], FC.DEF_ROLES[j]]
	return ""


## True when one line-up is the other seen in a mirror: a man on every spot
## the other has one, whoever he is.
func _mirror_images(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	var left: Array = b.values()
	for v: Vector2 in a.values():
		var found := -1
		for i in left.size():
			if (left[i] as Vector2).distance_to(Vector2(-v.x, v.y)) < 0.01:
				found = i
				break
		if found < 0:
			return false
		left.remove_at(found)
	return true


## The technique a man is in where he stands, on the line or off it.
func _reads_as(at: Vector2, off_positions: Dictionary) -> String:
	var t := RushFront.technique(at, off_positions)
	return t if t != "" else RushFront.off_technique(at)


func _at(seat: Dictionary, x: float, y: float) -> bool:
	return (seat["at"] as Vector2).is_equal_approx(Vector2(x, y))


func test_technique_moves_the_man() -> void:
	var tight := Formations.singleback()
	var spread := Formations.shotgun()
	var drawn := Vector2(6.0, 0.9)
	# On the line. Beside a tight end every technique is where its number
	# says. With nobody there to line up on, a 7 or a 6 is a 5 and a 9 is a
	# wide 9, and the player is told. Either way, the name for where he
	# stands is the technique he is in.
	for row: Array in TECH_SEATS:
		var t: String = row[0]
		for side: float in [-1.0, 1.0]:
			for has_one: bool in [true, false]:
				var off := tight if has_one else spread
				var where := "left" if side < 0.0 else "right"
				var what := "a %s on the %s, %s" % [t, where, "tight end right" if has_one else "no tight end"]
				var seat := RushFront.spot(t, side, drawn, off, "DT1")
				if ON_TIGHT_END.has(t) and not (has_one and side > 0.0):
					var wide := t == "9"
					_ok(_at(seat, side * (4.8 if wide else 3.3), 0.9), "%s has nobody to line up on, and stands %s %s" % [what, "wide" if wide else "outside the tackle", seat["at"]])
					_ok(seat["tech"] == ("9" if wide else "5"), "%s is really a %s" % [what, seat["tech"]])
					_ok(seat["note"] == "No tight end on the %s: DT1 lines up as a %s." % [where, "wide 9" if wide else "5"], "%s: the player is told (%s)" % [what, seat["note"]])
				else:
					_ok(_at(seat, side * float(row[1]), 0.9), "%s stands %.1f yards out %s" % [what, row[1], seat["at"]])
					_ok(seat["tech"] == t and seat["note"] == "", "%s is what he was asked to be, and nothing is said (%s)" % [what, seat["note"]])
				_ok(RushFront.technique(seat["at"], off) == seat["tech"], "%s: where he stands is called a %s" % [what, RushFront.technique(seat["at"], off)])
	# The 7, the 6 and the 9 go with the tight end wherever he really is, on
	# either side, and are still a 7, a 6 and a 9 there.
	for te_x: float in [3.9, 4.3, 4.6, 5.4]:
		for side: float in [-1.0, 1.0]:
			var off := Formations.singleback()
			off["Y"] = Vector2(side * te_x, Formations.LINE_Y)
			for row: Array in TECH_SEATS:
				var t: String = row[0]
				var x: float = te_x + float(ON_TIGHT_END[t]) if ON_TIGHT_END.has(t) else float(row[1])
				var seat := RushFront.spot(t, side, drawn, off, "DE2")
				var what := "a %s with the tight end %.1f out on the %s" % [t, te_x, "left" if side < 0.0 else "right"]
				_ok(_at(seat, side * x, 0.9) and seat["note"] == "", "%s stands %.1f out %s" % [what, x, seat["at"]])
				_ok(seat["tech"] == t and RushFront.technique(seat["at"], off) == t, "%s is still a %s (%s)" % [what, t, RushFront.technique(seat["at"], off)])
	# Off the ball it is the same on either side, tight end or no.
	for row: Array in OFF_SEATS:
		var t: String = row[0]
		for side: float in [-1.0, 1.0]:
			for off: Dictionary in [tight, spread]:
				var seat := RushFront.spot(t, side, Vector2(5.0, 5.2), off, "MLB")
				_ok(_at(seat, side * float(row[1]), 5.2) and seat["tech"] == t and seat["note"] == "", "a %s linebacker stands %.1f yards out at his own depth %s" % [t, row[1], seat["at"]])
				_ok(RushFront.off_technique(seat["at"]) == t and RushFront.technique(seat["at"], off) == "", "and where he stands is called a %s" % t)
	# He keeps his depth when it suits the technique and is given the usual
	# one when it does not.
	_ok(_at(RushFront.spot("R3", 1.0, Vector2(1.1, 4.6), tight), 2.0, 0.9), "a linebacker given a 3 technique comes up to the line")
	_ok(_at(RushFront.spot("R9", 1.0, Vector2(6.0, 1.0), tight), 5.0, 1.0), "a man standing up on the line stays standing")
	_ok(_at(RushFront.spot("L30", -1.0, Vector2(-0.5, 0.9), tight), -2.1, 4.5), "a lineman given a 30 backs off to where a linebacker stands")
	# The side is the one the technique names, or else the one he stands on.
	_ok(_at(RushFront.spot("L3", 0.0, Vector2(4.0, 0.9), tight), -2.0, 0.9), "an L3 is on the left wherever he was drawn")
	_ok(_at(RushFront.spot("3", 0.0, Vector2(4.0, 0.9), tight), 2.0, 0.9) and _at(RushFront.spot("3", 0.0, Vector2(-4.0, 0.9), tight), -2.0, 0.9), "a bare 3 is on the side he stands on")
	_ok(RushFront.side_of("R30", Vector2(-3.0, 4.0)) == 1.0 and RushFront.side_of("30", Vector2(-3.0, 4.0)) == -1.0 and RushFront.side_of("0", Vector2(0.0, 0.9)) == 1.0, "and a man over the ball is counted on the right")
	for t: String in ["3", "R2i", "L50", "00", "L9", "R7"]:
		_ok(RushFront.is_technique(t) and CustomPlaybook.is_tech(t), "%s is a technique" % t)
	for bad: Variant in ["", "8", "R", "3i", "60", "r3", 3, null]:
		_ok(not RushFront.is_technique(bad) and not CustomPlaybook.is_tech(bad), "%s is not a technique" % [bad])
	var lost := RushFront.spot("8", 1.0, drawn, tight, "DT1")
	_ok(_at(lost, 6.0, 0.9) and lost["tech"] == "" and lost["note"] == "", "a man given one there is not stays where he was drawn")

	# Two men sent to one spot: the second to arrive lines up a yard further
	# out, is called what he is there, and the player is told.
	var second := RushFront.spot("R3", 1.0, drawn, tight, "DT2", {"DT1": Vector2(2.0, 0.9)})
	_ok(_at(second, 3.0, 0.9) and second["tech"] == "5", "a second 3 technique lines up a yard outside the first, as a 5 %s" % [second])
	_ok(second["note"] == "DT2 has no room beside DT1: he lines up a yard further out.", "and the player is told (%s)" % second["note"])
	var weak := RushFront.spot("L5", -1.0, drawn, tight, "DT1", {"DE1": Vector2(-3.3, 0.9)})
	_ok(_at(weak, -4.3, 0.9) and weak["note"] == "DT1 has no room beside DE1: he lines up a yard further out.", "on the left he moves out to the left %s" % [weak])
	var both := RushFront.spot("R9", 1.0, drawn, spread, "SLB", {"DE2": Vector2(4.8, 0.9)})
	_ok(_at(both, 5.8, 0.9) and both["note"] == "No tight end on the right: SLB lines up as a wide 9. SLB has no room beside DE2: he lines up a yard further out.", "both things are said when both happen %s" % [both])
	_ok(_at(RushFront.spot("R3", 1.0, drawn, tight, "DT2", {"DT2": Vector2(2.0, 0.9)}), 2.0, 0.9), "a man is not in his own way")
	var behind := RushFront.spot("R30", 1.0, Vector2(2.0, 4.5), tight, "MLB", {"DT2": Vector2(2.0, 0.9)})
	_ok(_at(behind, 2.1, 4.5) and behind["note"] == "", "nor is a linebacker crowded by the lineman in front of him")

	# In a call. The man with a technique lines up in it whatever the offense
	# does, even with a receiver of his own split out wide; everybody else
	# stands where the play drew him.
	var sb := OffensePlaybook.inside_zone()
	var gun := OffensePlaybook.slants()
	_ok(is_equal_approx(RushFront.tight_end_x(1.0, sb.positions), 4.3) and not RushFront.has_tight_end(1.0, gun.positions) and not RushFront.has_tight_end(-1.0, gun.positions), "one play has a tight end on the right and the other has none")
	var jobs := _jobs({"WLB": "man_H"})
	var base := DefFormations.base()
	var plain := DefensePlaybook.custom("Plain", "4-3 Base", base, jobs)
	var d := DefensePlaybook.custom("Shade", "4-3 Base", base, jobs, {"tech": {"DT2": "R3", "DE2": "R9", "MLB": "R20", "WLB": "L30"}})
	var said: Array[String] = []
	var spots := d.resolve(sb, said)
	_ok((spots["DT2"] as Vector2).is_equal_approx(Vector2(2.0, 0.9)) and (spots["DE2"] as Vector2).is_equal_approx(Vector2(5.0, 0.9)), "the tackle is moved to a 3 and the end to a 9 on the tight end %s %s" % [spots["DT2"], spots["DE2"]])
	_ok((spots["MLB"] as Vector2).is_equal_approx(Vector2(1.4, 4.9)) and (spots["WLB"] as Vector2).is_equal_approx(Vector2(-2.1, 4.6)), "the linebackers are moved over the guard and into the B gap, each at his own depth %s %s" % [spots["MLB"], spots["WLB"]])
	_ok(spots["DE1"] == base["DE1"] and spots["DT1"] == base["DT1"] and spots["SLB"] == base["SLB"], "and nobody else in the box is moved")
	_ok(said.is_empty() and _crowded(spots) == "", "with a tight end there nothing need be said %s %s" % [said, _crowded(spots)])
	said = []
	spots = d.resolve(gun, said)
	_ok((spots["DE2"] as Vector2).is_equal_approx(Vector2(4.8, 0.9)) and said == ["No tight end on the right: DE2 lines up as a wide 9."], "with none, the end is a wide 9 and the player is told %s %s" % [spots["DE2"], said])
	_ok((spots["WLB"] as Vector2).is_equal_approx(Vector2(-2.1, 4.6)) and absf((plain.resolve(gun)["WLB"] as Vector2).x) > 7.0, "a man with a technique does not go out with his receiver, as he would without one %s" % [spots["WLB"]])
	_ok(_same_job(plain.resolve(sb), DefensePlaybook.custom("Plain", "4-3 Base", base, jobs, {"tech": {}}).resolve(sb)) and plain.tech.is_empty(), "and a call with no techniques lines up as it always did")
	var seven := DefensePlaybook.custom("Seven", "4-3 Base", base, jobs, {"tech": {"DE1": "L7"}})
	said = []
	spots = seven.resolve(sb, said)
	_ok((spots["DE1"] as Vector2).is_equal_approx(Vector2(-3.3, 0.9)) and said == ["No tight end on the left: DE1 lines up as a 5."], "a 7 on the side without the tight end is a 5 %s %s" % [spots["DE1"], said])
	said = []
	spots = seven.resolve(sb.mirrored(), said)
	_ok((spots["DE1"] as Vector2).is_equal_approx(Vector2(-3.9, 0.9)) and said.is_empty(), "and a 7 when the tight end comes over %s %s" % [spots["DE1"], said])
	var twice := DefensePlaybook.custom("Twice", "4-3 Base", base, jobs, {"tech": {"DT1": "R3", "DT2": "R3"}})
	said = []
	spots = twice.resolve(sb, said)
	_ok((spots["DT1"] as Vector2).is_equal_approx(Vector2(2.0, 0.9)) and (spots["DT2"] as Vector2).is_equal_approx(Vector2(3.0, 0.9)), "two men given one technique: the first in the list has it %s %s" % [spots["DT1"], spots["DT2"]])
	_ok(said == ["DT2 has no room beside DT1: he lines up a yard further out."] and _crowded(spots) == "", "and the player is told about the other %s %s" % [said, _crowded(spots)])
	var held := base.duplicate()
	held["SLB"] = Vector2(2.0, 1.0)
	var pinned := DefensePlaybook.custom("Pinned", "4-3 Base", held, jobs, {"tech": {"DT2": "R3"}, "place": {"SLB": DefPlayData.PLACE_SPOT}})
	said = []
	spots = pinned.resolve(sb, said)
	_ok(spots["SLB"] == held["SLB"] and (spots["DT2"] as Vector2).is_equal_approx(Vector2(3.0, 0.9)) and said == ["DT2 has no room beside SLB: he lines up a yard further out."], "a man the play pins to his spot keeps it %s %s" % [spots["DT2"], said])

	# The gap that goes with a technique.
	for t: String in TECH_GAPS:
		var gap: int = TECH_GAPS[t]
		_ok(RushFront.default_gap(t, 1.0) == gap and RushFront.default_gap(t, -1.0) == -gap, "a %s plays the %s, on his own side" % [t, RushFront.gap_name(gap)])
		_ok(RushFront.default_gap("L" + t, 1.0) == -gap and RushFront.default_gap("R" + t, -1.0) == gap, "and on the side it names when it names one")
	_ok(RushFront.default_gap("9", 1.0, false) == 3 and RushFront.default_gap("L9", 1.0, false) == -3 and RushFront.default_gap("5", 1.0, false) == 3, "with no tight end a 9 has the C gap")
	_ok(RushFront.default_gap("8") == 0 and RushFront.default_gap("") == 0, "and what is not a technique has none")
	_ok(d.assign["DT2"].get("gap", 0) == 2 and d.assign["DE2"].get("gap", 0) == 4, "a rusher given a technique and no gap goes through the one it plays")
	_ok(not d.assign["DE1"].has("gap") and not d.assign["MLB"].has("gap") and d.fits.is_empty(), "a man without a technique, or one who does not rush, is given none")
	var own := DefensePlaybook.custom("Own", "4-3 Base", base, jobs, {"tech": {"DT2": "R3"}, "gaps": {"DT2": 1}})
	_ok(own.assign["DT2"]["gap"] == 1, "a gap he is given is the one he keeps")
	var theirs := DefensePlaybook.custom("Theirs", "4-3 Base", base, jobs, {"tech": {"DT2": "R3"}, "gaps": {"DE2": 2}})
	_ok(not theirs.assign["DT2"].has("gap") and theirs.assign["DE2"]["gap"] == 2, "and he is not sent through a gap a teammate has been given")
	# A fifth gap, outside everybody, for a man who comes from out wide.
	_near(RushFront.gap_x(5), 8.0, "the wide gap is eight yards out")
	_near(RushFront.gap_x(-5), -8.0, "on either side")
	for n: int in [1, 2, 3, 4]:
		_ok(is_equal_approx(RushFront.gap_x(n), RushFront.GAP_X[n]) and is_equal_approx(RushFront.gap_x(-n), -RushFront.GAP_X[n]), "the %s gap is where it was" % RushFront.LETTERS[n])
	_ok(RushFront.GAP_X.size() == 4 and RushFront.gap_name(-5) == "wide left side" and RushFront.gap_name(5) == "wide right side" and RushFront.gap_name(-2) == "left B gap", "it has a name, and nobody is given it for where he stands")
	# Two men the call itself sends through one gap are worth a second look.
	var doubled := RushFront.assign({"DE1": Vector2(-4.0, 0.9), "MLB": Vector2(0.0, 4.5)}, {"DE1": {"type": "rush", "gap": 2}, "MLB": {"type": "rush", "gap": 2}}, tight)
	_ok(RushFront.problems(doubled) == ["DE1 and MLB are both sent through the right B gap."], "two men given one gap are reported %s" % [RushFront.problems(doubled)])
	var crowd := {}
	var all_rush := {}
	for i in 9:
		all_rush[FC.DEF_ROLES[i]] = {"type": "rush"}
		crowd[FC.DEF_ROLES[i]] = Vector2(i - 4.0, 1.0)
	_ok(RushFront.problems(RushFront.assign(crowd, all_rush, tight)).is_empty(), "men who find their own gaps are not")
	_ok(not doubled["DE1"]["auto"] and RushFront.assign(crowd, all_rush, tight)["DE1"]["auto"], "and each gap says whether the call gave it or he found it")


func test_every_new_preset_has_technique_and_gap() -> void:
	var fronts := DefensePlaybook.fronts()
	var ids: Array = fronts.map(func(d: DefPlayData) -> String: return d.id)
	_ok(ids == FRONT_CALL_IDS and FRONT_CALLS.size() == FRONT_CALL_IDS.size(), "the calls from the fronts that line up by technique are the ones on the list %s" % [ids])
	var offs: Array[PlayData] = []
	for off: PlayData in OffensePlaybook.for_people():
		offs.append(off)
		offs.append(off.mirrored())
	for d: DefPlayData in fronts:
		var want: Array = FRONT_CALLS.get(d.id, [0, 0, "", []])
		var f := DefFormations.built(d.formation)
		_ok(not f.is_empty() and d.validate().is_empty(), "%s is a legal call from a formation there is (%s) %s" % [d.id, d.formation, d.validate()])
		_ok(d.to_strength, "%s is set to the offense's strong side" % d.id)
		_ok(str(d.box) == str(BUILT_BOXES.get(d.formation, [])), "%s has its formation's box %s" % [d.id, d.box])
		# Everybody in the box has a technique, the one his formation gives
		# him if it gives one. The only men who have none are the ones who go
		# where their receivers go.
		var loose: Array = []
		for role: String in d.box:
			if not d.tech.has(role):
				loose.append(role)
				_ok(d.assign[role]["type"] == "man" and d.align.get(role, {}).get("over", "") == d.assign[role].get("target", "-"), "%s: %s has no technique because he lines up over his man" % [d.id, role])
				continue
			var t: String = d.tech[role]
			_ok(RushFront.is_technique(t) and (RushFront.named_side(t) != 0 or RushFront.bare(t) in ["0", "00"]), "%s: %s has a technique that says which side (%s)" % [d.id, role, t])
			_ok(not d.align.has(role), "%s: %s lines up in it and nowhere else" % [d.id, role])
			var given: Dictionary = f.get("tech", {})
			_ok(given.is_empty() or given.get(role, "") == t, "%s: %s has his formation's technique (%s, %s)" % [d.id, role, t, given.get(role, "")])
		_ok(loose == want[3], "%s: the men in the box with no technique are %s (%s)" % [d.id, want[3], loose])
		for role: String in d.tech:
			_ok(role in d.box, "%s: %s has a technique, so he is in the box" % [d.id, role])
		# Every rusher has a gap the call gave him, to himself, and it is one
		# his technique can play.
		var rushers := 0
		var deep := 0
		var covered: Array = []
		var seen := {}
		for role: String in FC.DEF_ROLES:
			var a: Dictionary = d.assign[role]
			match String(a["type"]):
				"zone":
					deep += 1 if a.get("deep", false) else 0
				"man":
					covered.append(a["target"])
				"rush":
					rushers += 1
					var gap := int(a.get("gap", 0))
					_ok(gap != 0 and absi(gap) <= 4 and not seen.has(gap), "%s: %s has a gap of his own (%s)" % [d.id, role, RushFront.gap_name(gap)])
					seen[gap] = true
					_ok(role in d.box or a.has("stunt"), "%s: %s rushes from the box, or is sent by a package" % [d.id, role])
					if d.tech.has(role) and not a.has("stunt"):
						var t: String = d.tech[role]
						# These fronts are drawn for a tight end on the right.
						var plays := RushFront.default_gap(t, RushFront.side_of(t, d.positions[role]), RushFront.named_side(t) > 0)
						var next_out := RushFront.bare(t) in RushFront.TWO_GAP and gap == plays + signi(plays)
						_ok(gap == plays or next_out, "%s: %s, a %s, has a gap that technique plays (%s)" % [d.id, role, t, RushFront.gap_name(gap)])
		_ok(rushers == want[0] and StuntPackage.rushers(d.assign) == rushers, "%s rushes %d (%d)" % [d.id, want[0], rushers])
		_ok(deep == want[1], "%s has %d deep (%d)" % [d.id, want[1], deep])
		_ok(String(d.stunt.get("name", "")) == want[2], "%s is called with %s (%s)" % [d.id, want[2] if want[2] != "" else "no package", d.stunt.get("name", "")])
		covered.sort()
		_ok(covered.is_empty() or covered == ["H", "RB", "X", "Y", "Z"], "%s: in man coverage every receiver has one man %s" % [d.id, covered])
		# Lined up against everything the offense has, either way round.
		for off: PlayData in offs:
			var call := d.set_for(off)
			var said: Array[String] = []
			var spots := call.resolve(off, said)
			var what := "%s vs %s%s" % [d.id, off.id, " flipped" if off.flipped else ""]
			_ok(_crowded(spots) == "", "%s: everybody has a spot of his own (%s)" % [what, _crowded(spots)])
			_ok(spots.size() == FC.DEF_ROLES.size() and DefFormations.validate(spots).is_empty(), "%s: all eleven are onside and in bounds %s" % [what, DefFormations.validate(spots)])
			var front := RushFront.assign(spots, call.assign, off.positions)
			var gaps := {}
			var found := 0
			for role: String in front:
				gaps[int(front[role]["gap"])] = true
				found += 1 if front[role]["auto"] else 0
			_ok(front.size() == want[0] and gaps.size() == want[0] and found == 0, "%s: %d rushers in %d gaps, none left to find his own %s" % [what, front.size(), gaps.size(), front])
			_ok(RushFront.problems(front).is_empty(), "%s: nothing is wrong with the front %s" % [what, RushFront.problems(front)])
			for role: String in call.tech:
				var t: String = call.tech[role]
				var bare := RushFront.bare(t)
				var is_in := _reads_as(spots[role], off.positions)
				var no_end := bare in ["7", "6"] and not RushFront.has_tight_end(RushFront.side_of(t, spots[role]), off.positions)
				_ok(is_in == ("5" if no_end else bare), "%s: %s is where a %s lines up (he is in a %s) %s" % [what, role, t, is_in, said])


func test_front_sets_to_strength() -> void:
	var tight := Formations.singleback()
	var spread := Formations.shotgun()
	_ok(DefPlayData.strength(tight) == 1 and DefPlayData.strength(_other_way(tight)) == -1, "the strong side is the tight end's")
	_ok(DefPlayData.strength(spread) == 0, "two receivers a side and no tight end, and neither side is strong: the back beside the quarterback does not count")
	var trips := Formations.shotgun()
	trips["H"] = Vector2(13.0, Formations.OFF_Y)
	_ok(DefPlayData.strength(trips) == 1 and DefPlayData.strength(_other_way(trips)) == -1, "with no tight end it is the side with more receivers")
	var two := Formations.singleback()
	two["H"] = Vector2(-4.3, Formations.LINE_Y)
	_ok(RushFront.has_tight_end(-1.0, two) and RushFront.has_tight_end(1.0, two) and DefPlayData.strength(two) == 0, "a tight end on each side and a receiver outside each: neither is strong")
	two["X"] = Vector2(10.0, Formations.OFF_Y)
	_ok(DefPlayData.strength(two) == 1 and DefPlayData.strength(_other_way(two)) == -1, "a tight end on each side, and it is the side with more receivers")

	var sb := OffensePlaybook.inside_zone()
	var gun := OffensePlaybook.slants()
	# A play drawn with its tight end on the left, and that play flipped.
	var drawn_left := sb.mirrored()
	drawn_left.flipped = false
	var flipped_right := drawn_left.mirrored()
	_ok(DefPlayData.strength(drawn_left.positions) == -1 and DefPlayData.strength(flipped_right.positions) == 1 and flipped_right.flipped, "a play can be drawn strong to the left, and flipped to the right")
	_ok(DefPlayData.strength(gun.positions) == 0 and DefPlayData.strength(gun.mirrored().positions) == 0, "and one has no strong side either way round")
	for d: DefPlayData in DefensePlaybook.for_people():
		var front := d.id in FRONT_CALL_IDS
		_ok(d.to_strength == front, "%s: only the fronts that line up by technique are set to strength" % d.id)
		if front:
			_ok(not d.turns_for(sb) and d.turns_for(sb.mirrored()), "%s goes to the tight end's side" % d.id)
			_ok(d.turns_for(drawn_left) and not d.turns_for(flipped_right), "%s: it is where the tight end is that counts, not whether the play was flipped" % d.id)
			_ok(not d.turns_for(gun) and d.turns_for(gun.mirrored()), "%s: with no strong side it turns when the play is flipped" % d.id)
		else:
			for off: PlayData in [sb, sb.mirrored(), drawn_left, flipped_right, gun, gun.mirrored()]:
				_ok(d.turns_for(off) == off.flipped, "%s turns when the play is flipped and not otherwise (%s)" % [d.id, off.id])
		_ok(d.set_for(sb) == d and d.set_for(sb.mirrored()) != d, "%s is itself against the play as drawn, and a turned copy against the flip" % d.id)
		var back := d.mirrored().mirrored()
		_ok(back.to_strength == d.to_strength and _same_job(back.tech, d.tech) and _same_job(back.positions, d.positions) and str(back.box) == str(d.box), "%s turned twice is as it was" % d.id)

	# Set to strength, the whole picture goes over with the tight end.
	for d: DefPlayData in DefensePlaybook.fronts():
		for off: PlayData in OffensePlaybook.for_people():
			var other := off.mirrored()
			var here := d.set_for(off).resolve(off)
			var there := d.set_for(other).resolve(other)
			_ok(_mirror_images(here, there), "%s vs %s: against the flipped play the defense is the other way round" % [d.id, off.id])
	var over := DefensePlaybook.over_cover_3()
	var other := sb.mirrored()
	var said: Array[String] = []
	over.resolve(other, said)
	_ok(said == ["No tight end on the right: DE2 lines up as a wide 9."], "left as it was drawn, its 9 technique would have nobody to line up on %s" % [said])
	var told: Array[String] = []
	var turned := over.set_for(other).resolve(other, told)
	_ok(told.is_empty() and (turned["DE1"] as Vector2).is_equal_approx(Vector2(-5.0, 0.9)) and (turned["DT1"] as Vector2).is_equal_approx(Vector2(-2.0, 0.9)), "set to the strong side, the 9 and the 3 are on the tight end's side %s %s" % [turned["DE1"], turned["DT1"]])
	_ok((turned["SLB"] as Vector2).is_equal_approx(Vector2(-3.6, 4.5)) and (turned["WLB"] as Vector2).is_equal_approx(Vector2(2.1, 4.5)), "and the strong-side linebacker has gone over with them %s %s" % [turned["SLB"], turned["WLB"]])
	var set_over := over.set_for(other)
	_ok(set_over.tech["DE1"] == "L9" and set_over.tech["DT1"] == "L3" and set_over.tech["SLB"] == "L50" and set_over.assign["DE1"]["gap"] == -4, "each man's technique and gap are turned with him %s" % [set_over.tech])


func test_new_fronts_define_their_box() -> void:
	var built := DefFormations.built_in()
	_ok(built.keys() == ["4-3 Base", "4-3 Pressure", "Prevent", "4-3 Over", "Under Front", "3-4 Okie", "Nickel 4-2-5", "Dime 4-1-6", "Bear 46"], "nine formations are built in, the three there always were first %s" % [built.keys()])
	_ok(not built.has("4-3 Under") and BUILT_BOXES.size() == built.size(), "and none of them is called 4-3 Under")
	_ok(_same_job(built["4-3 Base"], DefFormations.base()) and _same_job(built["4-3 Pressure"], DefFormations.pressure()) and _same_job(built["Prevent"], DefFormations.prevent()), "the first three are where they were")
	var tight := Formations.singleback()
	var shaped := DefFormations.shaped()
	_ok(shaped.size() == built.size(), "each is offered once")
	for f: Dictionary in shaped:
		var name: String = f["name"]
		var spots: Dictionary = f["positions"]
		var box: Array = f.get("box", [])
		_ok(_same_job(spots, built.get(name, {})) and _same_job(DefFormations.built(name), f), "%s is the same formation however it is asked for" % name)
		_ok(str(box) == str(BUILT_BOXES.get(name, [])), "%s says who is in its box %s" % [name, box])
		_ok(str(DefFormations.box_of(f)) == str(box) and str(DefFormations.default_box(spots)) == str(box), "%s: they are the men who stand in it %s" % [name, DefFormations.default_box(spots)])
		_ok(DefFormations.validate(spots).is_empty() and DefFormations.warnings(spots, box).is_empty(), "%s is a legal formation %s %s" % [name, DefFormations.validate(spots), DefFormations.warnings(spots, box)])
		var tech: Dictionary = f.get("tech", {})
		if not TECH_FRONTS.has(name):
			# The three oldest are drawn near their techniques, not on them:
			# every lineman has one, and nobody outside the box.
			for role: String in FC.DL_ROLES:
				_ok(RushFront.is_technique(tech.get(role, "")), "%s: %s has a technique (%s)" % [name, role, tech.get(role, "")])
			for role: String in tech:
				_ok(role in box and RushFront.is_technique(tech[role]), "%s: %s has a technique, so he is in the box" % [name, role])
				var drawn: Vector2 = spots[role]
				var seat: Dictionary = RushFront.spot(tech[role], RushFront.side_of(tech[role], drawn), drawn, Formations.singleback(), role)
				_ok((seat["at"] as Vector2).distance_to(drawn) <= RESEAT_MOST, "%s: %s is drawn near his technique (%s to %s)" % [name, role, drawn, seat["at"]])
			continue
		# Every man in the box has a technique, and nobody else has: and the
		# formation draws him where that technique stands against a tight
		# end on the right.
		_ok(_same_set(tech.keys(), box), "%s gives a technique to each man in its box and to nobody else %s" % [name, tech.keys()])
		var up := 0
		for role: String in FC.DEF_ROLES:
			var v: Vector2 = spots[role]
			up += 1 if v.y <= RushFront.ON_LINE else 0
			if not tech.has(role):
				continue
			var t: String = tech[role]
			var seat := RushFront.spot(t, 0.0, v, tight, role)
			_ok(RushFront.is_technique(t) and (seat["at"] as Vector2).is_equal_approx(v), "%s: %s is drawn where a %s lines up %s %s" % [name, role, t, v, seat["at"]])
			_ok(_reads_as(v, tight) == RushFront.bare(t) and RushFront.is_down(t) == (v.y <= RushFront.ON_LINE), "%s: %s is in a %s there (%s)" % [name, role, t, _reads_as(v, tight)])
			_ok(RushFront.named_side(t) == int(signf(v.x)) or absf(v.x) < 0.01, "%s: %s's technique names the side he is on (%s)" % [name, role, t])
		_ok(up == TECH_FRONTS[name], "%s has %d men up on the line (%d)" % [name, TECH_FRONTS[name], up])
		# A call made from it with nothing else said lines up as it is drawn
		# against a tight end, and says so when there is none.
		var d := DefensePlaybook.custom("Plain", name, spots, _jobs({"CB1": "deep_third_left", "CB2": "deep_third_right"}), {"box": box, "tech": tech})
		var said: Array[String] = []
		_ok(_same_job(d.resolve(OffensePlaybook.inside_zone(), said), spots) and said.is_empty(), "%s lines up as drawn against a tight end on the right %s" % [name, said])
		said = []
		var wide := d.resolve(OffensePlaybook.slants(), said)
		var leans := 0
		for role: String in tech:
			leans += 1 if RushFront.bare(tech[role]) in ["7", "6", "9"] and RushFront.named_side(tech[role]) > 0 else 0
		_ok(said.size() == leans and _crowded(wide) == "", "%s: with no tight end each man who lines up on one is moved, and the player is told (%d) %s" % [name, leans, said])
	# The calls made from each formation are in its box and no other.
	for d: DefPlayData in DefensePlaybook.fronts():
		_ok(str(d.box) == str(DefFormations.box_of(DefFormations.built(d.formation))), "%s plays its formation's box" % d.id)
	var counts := {}
	for d: DefPlayData in DefensePlaybook.fronts():
		counts[d.formation] = int(counts.get(d.formation, 0)) + 1
	_ok(counts == {"4-3 Over": 4, "Under Front": 2, "3-4 Okie": 2, "Nickel 4-2-5": 3, "Dime 4-1-6": 2, "Bear 46": 2, "Prevent": 1}, "every new formation has calls of its own %s" % [counts])


func test_new_calls_are_not_cpu_calls_yet() -> void:
	var all := DefensePlaybook.all()
	var first: Array[DefPlayData] = []
	for d: DefPlayData in all:
		if d.id in FIRST_CALL_IDS:
			first.append(d)
	_ok(first.size() == 7 and all.slice(0, 7) == first and all.size() == 23, "the seven calls there always were come first, and sixteen after them")
	for id: String in FRONT_CALL_IDS:
		_ok(id not in PlayPick.ORIGINALS, "%s is not what a bare name means in a test" % id)
	for scheme: String in DefScheme.ALL:
		_ok(DefScheme.BASE[scheme] in FIRST_CALL_IDS, "%s is built on one of the seven" % scheme)
		for id: String in DefScheme.MIX[scheme]:
			_ok(id in FIRST_CALL_IDS, "%s mixes in only the seven (%s)" % [scheme, id])
	# Whatever the situation, none of the new calls has any weight: so the
	# computer picks what it would have picked without them, from the same
	# draw, and leaves its dice exactly as it would have.
	var drive := Drive.new()
	for scheme: String in DefScheme.ALL + ["", "nobody's"]:
		for down: int in [1, 2, 3, 4]:
			for to_go: float in [1.0, 3.0, 5.0, 8.0, 10.0, 20.0]:
				drive.down = down
				drive.line_to_gain = drive.ball_on + to_go
				var what := "%s on down %d with %.0f to go" % [scheme, down, to_go]
				var total := 0.0
				for id: String in FIRST_CALL_IDS:
					total += DefScheme.weight(scheme, id, down, to_go)
				var called: Array = []
				for id: String in FRONT_CALL_IDS:
					if DefScheme.weight(scheme, id, down, to_go) != 0.0:
						called.append(id)
				_ok(total > 0.0 and called.is_empty(), "%s: the seven have all the weight %s" % [what, called])
				for n in 10:
					var dice := RandomNumberGenerator.new()
					var same := RandomNumberGenerator.new()
					dice.seed = 4000 + n
					same.seed = 4000 + n
					var a := PlayCaller.pick_defense(all, scheme, drive, dice)
					var b := PlayCaller.pick_defense(first, scheme, drive, same)
					_ok(a == b and a.id in FIRST_CALL_IDS and dice.state == same.state, "%s: the same call from the same draw, with the new calls there or not (%s, %s)" % [what, a.id, b.id])
	# And the eight calls there always were are still the calls they were:
	# no package, nobody placed or given a run fit by hand, and they turn with
	# the offense's play, not to its strong side. (Their techniques and gaps
	# are looked at in test_every_preset_has_technique_and_gap.)
	for d: DefPlayData in DefensePlaybook.for_people():
		if d.id in FRONT_CALL_IDS:
			continue
		_ok(d.stunt.is_empty() and d.fits.is_empty() and d.place.is_empty() and not d.to_strength, "%s is the call it always was" % d.id)
	# A game the computer plays against itself is still dealt from the seven.
	var g := _match(31)
	_ok(g.def_plays.size() == all.size() and g.def_plays[0].id == FIRST_CALL_IDS[0], "the match is given every call, Cover 2 first")
	var bot := g.input as BotInput
	bot.rng.seed = 77
	bot.think = 0.0
	for n in 200:
		g.drive.down = 1 + n % 4
		g.drive.line_to_gain = g.drive.ball_on + float(1 + n % 12)
		var pick := bot.pick_defense(g)
		_ok(pick != null and pick.id in FIRST_CALL_IDS, "the computer calls one of the seven (%s)" % (pick.id if pick != null else "nothing"))
	g.free()


## What test_every_block_finds_a_man asks, of the calls from the fronts that
## line up by technique: whatever a man is given to do on a run, he finds
## somebody to do it to. Each call is run at from one side for each job, the
## sides taken in turn.
##
## A man faking a run blocks nobody until the fake is over, and a front with
## its linebackers close behind the tackles often has the runner down before
## that. So he is not counted as the old calls count him: he is asked to have
## found somebody whenever the play goes on for FAKE_LEAD seconds after his
## fake. He is run at from both sides, so that some plays last that long.
const FAKE_LEAD := 0.5
## A play stopped inside this many seconds is over before a man coming round
## from along the line has had time to get to anybody.
const BLOCK_LEAD := 1.5


func test_blocks_find_a_man_against_the_new_fronts() -> void:
	var g := _match(502)
	var calls := DefensePlaybook.fronts()
	var turn := 0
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
		turn += 1
		for i in calls.size():
			var d := calls[i]
			var first := 2 if (i + turn) % 2 == 0 else -2
			for gap: int in ([first, -first] if id == "fake" else [first]):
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
				var seen := {"man": false, "faked": -1.0, "over": 0.0}
				var o: Player = g.off_by_role[role]
				_run(g, 25.0, func() -> bool:
					seen["man"] = seen["man"] or o.block_target != null or o.engaged_with != null
					if g.state == FootballMatch.State.LIVE:
						seen["over"] = g.time
						var path := o.brain as PathBrain
						if seen["faked"] < 0.0 and path != null and path.then != null and path.idx >= path.points.size():
							seen["faked"] = g.time
					return g.state != FootballMatch.State.PRE_SNAP and g.state != FootballMatch.State.LIVE)
				_ok(g.last_result != null and g.state != FootballMatch.State.LIVE, "%s against %s ends" % [id, d.id])
				if id == "fake":
					if seen["faked"] >= 0.0 and seen["over"] - seen["faked"] >= FAKE_LEAD:
						fakers += 1
						_ok(seen["man"], "fake against %s, gap %d: the fake is over and the play is not, and %s finds somebody" % [d.id, gap, role])
				elif id != "run_off":
					_ok(seen["man"] or seen["over"] < BLOCK_LEAD, "%s against %s, gap %d: %s finds somebody, unless the play was over before he could (%.2f s)" % [id, d.id, gap, role, seen["over"]])
	_ok(fakers > 0, "some plays against them go on long enough for a man faking a run to block somebody (%d)" % fakers)
	_ok(g.stuck_plays == 0, "and no play gets stuck")
	g.queue_free()


# ---- Reading the play from what shows ----

## A run by its scheme name out of Singleback, to the offense's right (1) or
## its left (-1).
func _keys_run(id: String, side: int) -> PlayData:
	var row: Array = RunPlays.SCHEMES[id]
	var f := Formations.singleback()
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": row[1], "carrier": "RB", "track": row[2], "gap": absi(row[3]) * side}
	spec["blocks"] = RunPlays.scheme(id, spec, f)
	return RunPlays.build(id, "Singleback", f, spec)


## Lines `p` up against `d`, snaps it and follows it for `seconds` with a
## RunKeys of its own, started at the snap and shown every tick. `each` is
## called with the keys after each one.
func _keys_watch(g: FootballMatch, seed_value: int, p: PlayData, d: DefPlayData, seconds: float, each: Callable = Callable()) -> RunKeys:
	g.rng.seed = seed_value
	_call(g, p, d)
	_run(g, 8.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	var keys := RunKeys.new()
	if g.state != FootballMatch.State.LIVE:
		_ok(false, "%s is snapped" % p.name)
		return keys
	keys.start(g)
	while g.time < seconds:
		g.step(1.0 / 60.0)
		if g.state != FootballMatch.State.LIVE:
			break
		keys.sample(g, 1.0 / 60.0)
		if each.is_valid():
			each.call(keys)
	return keys


## What one play showed and when it first showed it; -1 is never. "blocks"
## has, for each defender and each way he was blocked ("DT2 3" is DT2 and
## Block.DOWN), when that was first seen, which way it was working, whether
## the blocker had come round, and who he was; "kicks" has the same for the
## first time each defender had a man on him who had come round.
func _keys_trace(g: FootballMatch, seed_value: int, p: PlayData, d: DefPlayData, seconds: float = 1.2) -> Dictionary:
	var seen := {
		"low": -1.0, "high": -1.0, "run": -1.0, "pass": -1.0, "pull": -1.0, "pull_side": 0, "pull_n": 0,
		"first_side": 0, "fast": -1.0, "fast_side": 0, "split": -1.0, "mesh": -1.0, "give": -1.0,
		"most_low": 0, "most_high": 0, "set_early": 0, "fired_late": 0, "let_go": 0, "shown": true, "unhid": -1.0,
		"was_high": {}, "turned": {}, "blocks": {}, "kicks": {},
	}
	var keys := _keys_watch(g, seed_value, p, d, seconds, func(k: RunKeys) -> void:
		var s := k.now()
		if seen["low"] < 0.0 and s.hats_low >= 3:
			seen["low"] = s.t
		if seen["high"] < 0.0 and s.hats_high >= 3:
			seen["high"] = s.t
		if seen["pull"] < 0.0 and s.pull_n > 0:
			seen["pull"] = s.t
		if seen["fast"] < 0.0 and s.flow_shape == RunKeys.Flow.FAST:
			seen["fast"] = s.t
			seen["fast_side"] = s.flow_side
		if seen["split"] < 0.0 and s.flow == RunKeys.Flow.SPLIT:
			seen["split"] = s.t
		if seen["mesh"] < 0.0 and s.mesh:
			seen["mesh"] = s.t
		if s.mesh and not s.ball_hidden:
			seen["shown"] = false
		if seen["unhid"] < 0.0 and s.mesh_end_t >= 0.0 and not s.ball_hidden:
			seen["unhid"] = s.t
		seen["most_low"] = maxi(seen["most_low"], s.hats_low)
		seen["most_high"] = maxi(seen["most_high"], s.hats_high)
		if s.t < 0.6:
			seen["set_early"] = maxi(seen["set_early"], s.hats_high)
		if s.t > 0.9:
			seen["fired_late"] = maxi(seen["fired_late"], s.hats_low)
		seen["let_go"] = maxi(seen["let_go"], s.releases)
		for i in s.hat.size():
			if s.hat[i] == RunKeys.Hat.HIGH:
				seen["was_high"][i] = true
			elif s.hat[i] == RunKeys.Hat.LOW and seen["was_high"].has(i):
				seen["turned"][i] = true
		for j in g.defense.size():
			if s.block[j] == RunKeys.Block.NONE:
				continue
			var what := "%s %d" % [g.defense[j].role, s.block[j]]
			var by := k.man(s.block_by[j])
			if not seen["blocks"].has(what):
				seen["blocks"][what] = [s.t, s.block_side[j], s.kick[j], by.role if by != null else ""]
			if s.kick[j] == 1 and not seen["kicks"].has(g.defense[j].role):
				seen["kicks"][g.defense[j].role] = [s.t, s.block_side[j], s.block[j], by.role if by != null else "", k.line_index(by) >= 0 and s.pull[k.line_index(by)] != 0]
	)
	var last := keys.now()
	seen["run"] = last.run_t
	seen["pass"] = last.pass_t
	seen["pull_side"] = last.pull_side
	seen["pull_n"] = last.pull_n
	seen["first_side"] = last.first_side
	seen["give"] = last.give_t
	seen["mesh_end"] = last.mesh_end_t
	seen["ball_with"] = last.ball_with
	return seen


## When this defender was first blocked this way on a traced play, or -1.
func _keys_block_t(seen: Dictionary, role: String, block: int) -> float:
	var what := "%s %d" % [role, block]
	return seen["blocks"][what][0] if seen["blocks"].has(what) else -1.0


func test_keys_are_observable() -> void:
	# By reading it: the file never names anything a defender could not see.
	var src := FileAccess.get_file_as_string("res://scripts/ai/run_keys.gd")
	_ok(src.length() > 1000, "the keys' source can be read")
	for banned: String in [
		".job", ".path", ".toward", ".mode", ".play", "PlayData", "run_aim_x", "aim_x", "play_action", "guided",
		"option", ".kind", "reads_run", "brain", "rng", "randf", "randi", ".plan", ".assignment", "block_target",
		".get(", ".call(", ".phase", "carrier", "Blocker", "Defender", "RunScheme", "RunFits",
	]:
		_ok(not src.contains(banned), "the keys never mention %s" % banned)
	var re := RegEx.new()
	re.compile("\\bg\\.(\\w+)")
	var asked := {}
	for m: RegExMatch in re.search_all(src):
		asked[m.get_string(1)] = true
	for what: String in asked:
		_ok(what in ["offense", "defense", "qb", "ball", "time", "los_z", "ball_x"], "all the keys ask the match for is who is on the field, the ball and the clock (%s)" % what)
	_ok(asked.has("offense") and asked.has("ball"), "and they do ask it for those")
	re.compile("\\.ball\\.(\\w+)")
	for m: RegExMatch in re.search_all(src):
		_ok(m.get_string(1) == "holder", "and all they ask of the ball is who has it (%s)" % m.get_string(1))

	# A picture's `values` leaves nothing out, so two pictures with the same
	# values are the same picture.
	var fields := 0
	for prop: Dictionary in RunKeys.Sample.new().get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			fields += 1
	_ok(fields > 30 and RunKeys.Sample.new().values().size() == fields, "a picture's values are every one of its %d fields (%d)" % [fields, RunKeys.Sample.new().values().size()])

	# By what it does: a run is played and every man's movement written down,
	# then a play-action pass is lined up against another defense and its men
	# are walked through the run's movements by hand. The two matches differ
	# in everything but what can be seen, and the keys cannot tell them apart.
	var g1 := _match(41)
	var film: Array = []
	var shot := func(g: FootballMatch) -> Dictionary:
		var f := {"t": g.time, "op": [], "ov": [], "oe": [], "dp": [], "dv": [], "de": [], "dh": [], "has": g.offense.find(g.ball.holder)}
		for o: Player in g.offense:
			f["op"].append(o.position)
			f["ov"].append(o.vel)
			f["oe"].append(g.defense.find(o.engaged_with))
		for d: Player in g.defense:
			f["dp"].append(d.position)
			f["dv"].append(d.vel)
			f["de"].append(g.offense.find(d.engaged_with))
			f["dh"].append(g.offense.find(d.helper))
		return f
	g1.rng.seed = 41
	_call(g1, _keys_run("inside_zone", 1), DefensePlaybook.cover_3())
	_run(g1, 8.0, func() -> bool: return g1.state == FootballMatch.State.LIVE)
	var keys1 := RunKeys.new()
	keys1.start(g1)
	var first: Dictionary = shot.call(g1)
	first["see"] = var_to_bytes(keys1.now().values())
	film.append(first)
	while g1.time < 1.0 and g1.state == FootballMatch.State.LIVE:
		g1.step(1.0 / 60.0)
		keys1.sample(g1, 1.0 / 60.0)
		var f: Dictionary = shot.call(g1)
		f["see"] = var_to_bytes(keys1.now().values())
		film.append(f)
	_ok(film.size() > 50, "the run goes on long enough to film (%d ticks)" % film.size())
	_ok(keys1.now().hats_low >= 3 and keys1.now().mesh_end_t > 0.0, "and it shows something worth telling apart: low hats and an exchange")

	var g2 := _match(97)
	g2.rng.seed = 97
	_call(g2, _play_by_id("singleback.pa_post"), _call_by_id("4_3_pressure.man_blitz"))
	_run(g2, 8.0, func() -> bool: return g2.state == FootballMatch.State.LIVE)
	_ok(g2.state == FootballMatch.State.LIVE and g2.play.play_action and g2.play.kind == "pass" and g1.play.kind == "run" and g1.play.guided and not g2.play.guided,
		"the second match has called a play-action pass where the first called a run")
	_ok(g2.offense.size() == g1.offense.size() and g2.defense.size() == g1.defense.size() and g2.offense.find(g2.qb) == g1.offense.find(g1.qb)
		and is_equal_approx(g2.los_z, g1.los_z) and is_equal_approx(g2.ball_x, g1.ball_x), "with as many men, the same quarterback and the ball on the same spot")
	var blockers_differ := false
	for i in g2.offense.size():
		var b1 := g1.offense[i].brain as Blocker
		var b2 := g2.offense[i].brain as Blocker
		if (b1 == null) != (b2 == null) or (b1 != null and b1.mode != b2.mode):
			blockers_differ = true
	_ok(blockers_differ, "and its blockers have been told something else")
	var keys2 := RunKeys.new()
	var differ := 0
	var differ_at := -1.0
	for n in film.size():
		var f: Dictionary = film[n]
		g2.time = f["t"]
		for i in g2.offense.size():
			var o := g2.offense[i]
			o.position = f["op"][i]
			o.vel = f["ov"][i]
			o.engaged_with = g2.defense[f["oe"][i]] if f["oe"][i] >= 0 else null
		for j in g2.defense.size():
			var d := g2.defense[j]
			d.position = f["dp"][j]
			d.vel = f["dv"][j]
			d.engaged_with = g2.offense[f["de"][j]] if f["de"][j] >= 0 else null
			d.helper = g2.offense[f["dh"][j]] if f["dh"][j] >= 0 else null
		g2.ball.holder = g2.offense[f["has"]] if f["has"] >= 0 else null
		if n == 0:
			keys2.start(g2)
		else:
			keys2.sample(g2, 1.0 / 60.0)
		if var_to_bytes(keys2.now().values()) != f["see"]:
			differ += 1
			if differ_at < 0.0:
				differ_at = f["t"]
	_ok(differ == 0, "two plays that move the same way are seen the same way, tick for tick (%d of %d differ, first at %.2f)" % [differ, film.size(), differ_at])
	_ok(keys2.now().hats_low >= 3 and keys2.now().run_t >= 0.0 and keys2.now().run_t <= 0.4, "so a pass whose line fired out like a run would be read as one (%.2f)" % keys2.now().run_t)
	g1.queue_free()
	g2.queue_free()


func test_hats() -> void:
	var g := _match(31)
	var fronts: Array = [DefensePlaybook.cover_3(), _call_by_id("4_3_base.cover_2"), _call_by_id("4_3_base.cover_1_man")]
	# A run blocked straight ahead: the line fires out.
	for d: DefPlayData in fronts:
		for side: int in [1, -1]:
			var seen := _keys_trace(g, 3, _keys_run("inside_zone", side), d)
			_ok(seen["low"] >= 0.0 and seen["low"] <= 0.35, "inside zone to %d against %s shows three low hats within a third of a second (%.2f)" % [side, d.id, seen["low"]])
			_ok(seen["run"] >= 0.0 and seen["run"] <= 0.35, "so the line shows run by then (%.2f)" % seen["run"])
			_ok(seen["most_high"] < 3 and seen["pass"] < 0.0, "and never shows pass (%d high at most)" % seen["most_high"])
	# A drop-back pass: the line sets.
	for id: String in ["shotgun.slants", "singleback.curl_flat", "shotgun.four_verticals"]:
		for d: DefPlayData in fronts:
			var seen := _keys_trace(g, 3, _play_by_id(id), d)
			_ok(seen["high"] >= 0.0 and seen["high"] <= 0.5, "%s against %s shows three high hats within half a second (%.2f)" % [id, d.id, seen["high"]])
			_ok(seen["pass"] >= 0.0 and seen["pass"] <= 0.5, "so the line shows pass by then (%.2f)" % seen["pass"])
			_ok(seen["most_low"] < 3 and seen["run"] < 0.0, "and never shows run (%d low at most)" % seen["most_low"])
	# A draw: men who set to pass block fire out late, and the line as a whole
	# shows run only then, long after a run blocked from the snap has.
	for d: DefPlayData in fronts:
		for side: int in [1, -1]:
			var seen := _keys_trace(g, 3, _keys_run("draw", side), d, 1.6)
			_ok(seen["set_early"] >= 1, "a draw to %d against %s shows high hats first (%d)" % [side, d.id, seen["set_early"]])
			_ok(seen["turned"].size() >= 1 and seen["let_go"] >= 1, "then men who had set come off low (%d of them, %d upfield with nobody on them)" % [seen["turned"].size(), seen["let_go"]])
			_ok(seen["low"] > 0.8 and seen["run"] > 0.8, "and only then does the line show run (three low at %.2f, run at %.2f)" % [seen["low"], seen["run"]])
			_ok(seen["mesh"] > 0.8, "about when the ball is handed over (%.2f)" % seen["mesh"])
	# Play action shows whatever its line does: nothing is asked of that
	# here. What is asked is that the exchange hides the ball, and that the
	# ball is never seen with the back, who never had it. (By the time it can
	# be seen again a quick throw may already be in the air.)
	for id: String in ["singleback.pa_post", "singleback.pa_naked", "singleback.pa_boot"]:
		var seen := _keys_trace(g, 3, _play_by_id(id), fronts[0], 1.25)
		_ok(seen["mesh"] > 0.0 and seen["mesh"] < 0.8 and seen["shown"], "%s shows an exchange, and the ball is hidden all through it (from %.2f)" % [id, seen["mesh"]])
		_ok(seen["mesh_end"] > seen["mesh"] and seen["unhid"] >= seen["mesh_end"] + RunKeys.MESH_HIDE - 0.02, "and for a moment after it breaks up (broke at %.2f, seen again at %.2f)" % [seen["mesh_end"], seen["unhid"]])
		_ok((seen["give"] < 0.0 and seen["ball_with"] != RunKeys.Held.BACK) or g.pass_caught, "and at no time is it seen with the back, unless it was thrown to him and caught")
	# A real hand-off is hidden the same way, then seen with the back.
	var given := _keys_trace(g, 3, _keys_run("inside_zone", 1), fronts[0], 1.4)
	_ok(given["mesh"] > 0.0 and given["shown"] and given["give"] >= given["mesh_end"] + RunKeys.MESH_HIDE - 0.02 and given["ball_with"] == RunKeys.Held.BACK,
		"a hand-off is hidden through the exchange and then seen with the back (exchange %.2f to %.2f, seen %.2f)" % [given["mesh"], given["mesh_end"], given["give"]])
	g.queue_free()


func test_pull_and_flow() -> void:
	var g := _match(32)
	var fronts: Array = [DefensePlaybook.cover_3(), _call_by_id("4_3_base.cover_2"), _call_by_id("4_3_base.cover_1_man")]
	for d: DefPlayData in fronts:
		for side: int in [1, -1]:
			var where := "to %d against %s" % [side, d.id]
			for id: String in ["power", "trap", "sweep"]:
				var seen := _keys_trace(g, 3, _keys_run(id, side), d)
				_ok(seen["pull"] >= 0.0 and seen["pull"] <= 0.45, "%s %s shows a puller within half a second (%.2f)" % [id, where, seen["pull"]])
				_ok(seen["pull_side"] == side, "and he is going the way the play is (%d)" % seen["pull_side"])
				_ok(seen["run"] >= 0.0 and seen["run"] <= 0.45, "and the line shows run (%.2f)" % seen["run"])
			var counter := _keys_trace(g, 3, _keys_run("counter", side), d)
			_ok(counter["pull"] >= 0.0 and counter["pull"] <= 0.45 and counter["pull_n"] >= 2, "counter %s shows two pullers (%d, the first at %.2f)" % [where, counter["pull_n"], counter["pull"]])
			_ok(counter["pull_side"] == side, "going the way the play is (%d)" % counter["pull_side"])
			_ok(counter["first_side"] == -side, "while the back's first step is the other way (%d)" % counter["first_side"])
			_ok(counter["split"] >= 0.0 and counter["split"] <= 0.5, "which shows as split flow (%.2f)" % counter["split"])
			var toss := _keys_trace(g, 3, _keys_run("toss", side), d)
			_ok(toss["fast"] >= 0.0 and toss["fast"] <= 0.3 and toss["fast_side"] == side, "toss %s shows fast flow that way at once (%.2f, %d)" % [where, toss["fast"], toss["fast_side"]])
			_ok(toss["first_side"] == side and toss["pull_side"] == side, "with the back's first step and the puller both going with it")
			# Nothing pulls and nothing splits on a plain zone run.
			var zone := _keys_trace(g, 3, _keys_run("inside_zone", side), d, 0.6)
			_ok(zone["pull"] < 0.0 and zone["split"] < 0.0 and zone["fast"] < 0.0, "inside zone %s shows no puller, no split flow and no fast flow" % where)
			_ok(zone["first_side"] == side, "and the back's first step is the way the play is (%d)" % zone["first_side"])
		# From this formation the tight end is on the right, so split zone
		# brings him back against the flow only when the play goes right.
		var split := _keys_trace(g, 3, _keys_run("split_zone", 1), d)
		_ok(split["pull_side"] == -1 and split["first_side"] == 1, "split zone to the right against %s shows a man coming back against the back's step" % d.id)
		_ok(split["split"] >= 0.0 and split["split"] <= 0.6, "which shows as split flow (%.2f)" % split["split"])
	g.queue_free()


func test_block_on() -> void:
	var g := _match(33)
	var cover_3 := DefensePlaybook.cover_3()
	var b := RunKeys.Block
	# Reached: the end on the side an outside run is going to.
	for side: int in [1, -1]:
		var end_man := "DE2" if side > 0 else "DE1"
		var seen := _keys_trace(g, 3, _keys_run("outside_zone", side), cover_3, 0.9)
		var t := _keys_block_t(seen, end_man, b.REACH)
		_ok(t >= 0.0 and t <= 0.6, "outside zone to %d: the end on that side is told he is being reached (%.2f)" % [side, t])
		_ok(t >= 0.0 and seen["blocks"]["%s %d" % [end_man, b.REACH]][1] == side, "to his outside")
	# Sealed off: the tackle on the other side of it, with the back going away.
	var away := _keys_trace(g, 3, _keys_run("outside_zone", 1), cover_3, 0.9)
	var cut := _keys_block_t(away, "DT1", b.CUTOFF)
	_ok(cut >= 0.0 and cut <= 0.6 and away["blocks"]["DT1 %d" % b.CUTOFF][1] == 1, "and the tackle on the other side is told he is being cut off from it (%.2f)" % cut)
	# Down-blocked, and pulled away from: counter.
	for side: int in [1, -1]:
		var tackle := "DT2" if side > 0 else "DT1"
		var seen := _keys_trace(g, 3, _keys_run("counter", side), cover_3, 0.9)
		var t := _keys_block_t(seen, tackle, b.DOWN)
		_ok(t >= 0.0 and t <= 0.6, "counter to %d: the tackle on that side is told a man has come down on him (%.2f)" % [side, t])
		_ok(t >= 0.0 and seen["blocks"]["%s %d" % [tackle, b.DOWN]][1] == side and seen["blocks"]["%s %d" % [tackle, b.DOWN]][3] in ["RT", "LT"], "from outside, by the tackle next door")
	var counter := _keys_trace(g, 3, _keys_run("counter", 1), cover_3, 0.9)
	var left := _keys_block_t(counter, "DE1", b.PULL)
	_ok(left >= 0.0 and left <= 0.45 and counter["blocks"]["DE1 %d" % b.PULL][1] == 1, "and the end on the other side is told the man over him has pulled, and which way (%.2f)" % left)
	# Doubled: duo.
	for side: int in [1, -1]:
		var tackle := "DT2" if side > 0 else "DT1"
		var seen := _keys_trace(g, 3, _keys_run("duo", side), cover_3, 0.9)
		var t := _keys_block_t(seen, tackle, b.DOUBLE)
		_ok(t >= 0.0 and t <= 0.6, "duo to %d: the tackle on that side is told two men are on him (%.2f)" % [side, t])
	# Left alone for a trap: the man who comes for him has come round from
	# along the line, and is there to turn him out.
	var trap := _keys_trace(g, 3, _keys_run("trap", 1), cover_3, 0.9)
	_ok(trap["kicks"].has("DT2") and trap["kicks"]["DT2"][0] <= 0.5, "trap to the right: the tackle left alone is told a man has come round for him (%.2f)" % (trap["kicks"]["DT2"][0] if trap["kicks"].has("DT2") else -1.0))
	if trap["kicks"].has("DT2"):
		var kick: Array = trap["kicks"]["DT2"]
		_ok(kick[4] and kick[3] == "LG", "the guard who pulled from the other side (%s)" % kick[3])
		_ok(kick[2] == b.BASE and kick[1] == -1, "and that the ball is meant to go inside him")
	_ok(trap["kicks"].size() == 1, "and nobody else is told so (%s)" % str(trap["kicks"].keys()))
	# The man over him gone and nobody in his place: the linebacker behind a
	# tight end who has fired out at the end.
	var zone := _keys_trace(g, 3, _keys_run("inside_zone", 1), cover_3, 0.9)
	var gone := _keys_block_t(zone, "SLB", b.VACATE)
	_ok(gone >= 0.0 and gone <= 0.4, "inside zone: the linebacker over the tight end is told his man has gone (%.2f)" % gone)
	var falsely := 0
	for role: String in ["DE1", "DT1", "DT2", "DE2"]:
		if _keys_block_t(zone, role, b.PASS_SET) >= 0.0 or zone["kicks"].has(role):
			falsely += 1
	_ok(falsely == 0, "and nobody up front is told he is being pass blocked or kicked out (%d)" % falsely)
	# Pass-set against: a drop-back pass.
	var pass_play := _keys_trace(g, 3, _play_by_id("shotgun.four_verticals"), cover_3, 0.9)
	for role: String in ["DE1", "DT1", "DT2"]:
		var t := _keys_block_t(pass_play, role, b.PASS_SET)
		_ok(t >= 0.0 and t <= 0.4, "four verticals: %s is told the man on him has set to pass block (%.2f)" % [role, t])
	for role: String in ["DE1", "DT1", "DT2", "DE2"]:
		_ok(_keys_block_t(pass_play, role, b.DOWN) < 0.0 and _keys_block_t(pass_play, role, b.PULL) < 0.0 and not pass_play["kicks"].has(role), "and %s sees no down block, puller or kick-out" % role)
	# The reading is the same asked of a picture or of the keys themselves.
	var keys := _keys_watch(g, 3, _keys_run("duo", 1), cover_3, 0.6)
	var same := true
	for d: Player in g.defense:
		var j := keys.def_index(d)
		if keys.block_on(d) != keys.now().block[j] or keys.block_side(d) != keys.now().block_side[j] or keys.kicked(d) != (keys.now().kick[j] == 1):
			same = false
		if keys.block_on(d, keys.at(0.2)) != keys.at(0.2).block[j]:
			same = false
	_ok(same and keys.block_on(null) == b.NONE and not keys.kicked(null), "a defender's block can be asked for by the man, now or in an older picture, and nobody's is none")
	g.queue_free()


func test_keys_remember() -> void:
	var g := _match(34)
	var film := {}                 # tick time -> that tick's picture, kept as bytes
	var times: Array[float] = []
	var early := {}
	var keys := _keys_watch(g, 3, _play_by_id("shotgun.four_verticals"), DefensePlaybook.cover_3(), 1.6, func(k: RunKeys) -> void:
		var s := k.now()
		film[s.t] = var_to_bytes(s.values())
		times.append(s.t)
		if not early.has("snap") and s.t >= 0.5:
			# Half a second in: the play as it was at the snap is still there.
			early["snap"] = k.at(-1.0).t
			early["snap_high"] = k.at(0.0).hats_high
			early["now_high"] = s.hats_high
			early["before"] = k.at(s.t - 0.4).t
			early["at"] = s.t
	)
	var last := keys.now()
	_ok(times.size() > 85 and last.t >= 1.5, "the play is watched for a second and a half (%d ticks, to %.2f)" % [times.size(), last.t])
	_ok(early.has("snap") and early["snap"] == 0.0 and early["snap_high"] == 0 and early["now_high"] >= 3,
		"half a second in the line has set to pass block, and the picture from the snap still shows it standing")
	_ok(early.has("before") and early["before"] <= early["at"] - 0.4 and early["before"] > early["at"] - 0.4 - 0.02, "and a picture 0.4 s old is that old, to the tick")
	# Every delay a defender could have: the picture given is the newest one no newer than asked for.
	var wrong := 0
	var stale := 0
	for lag: float in [0.0, 0.04, 0.11, 0.21, 0.34, 0.52, 0.79, 1.01, 1.19]:
		var want := last.t - lag
		var got := keys.at(want)
		var best := -1.0
		for t: float in times:
			if t <= want and t > best:
				best = t
		if got.t != best:
			wrong += 1
		elif var_to_bytes(got.values()) != film[best]:
			stale += 1
	_ok(wrong == 0, "asked for the play as it was a moment ago, the keys give the newest picture no newer than that (%d wrong)" % wrong)
	_ok(stale == 0, "and it is the picture as it was taken then, untouched since (%d changed)" % stale)
	_ok(keys.at(last.t + 1.0) == last and keys.at(last.t) == last, "asked for now or later they give the newest")
	# Older than is kept: the oldest there is.
	var oldest := keys.at(last.t - 5.0)
	_ok(oldest.t <= last.t - RunKeys.BUFFER_T + 0.0001 and oldest.t > last.t - RunKeys.BUFFER_T - 0.02, "asked for further back than is kept they give the oldest, %.1f s back (%.3f)" % [RunKeys.BUFFER_T, last.t - oldest.t])
	_ok(keys.at(-1.0) == oldest and keys.at(0.0) == oldest, "even when asked for the snap")
	_ok(var_to_bytes(oldest.values()) == film[oldest.t], "and that one too is as it was taken")
	# A new play starts again from nothing.
	keys.start(g)
	_ok(keys.at(-1.0) == keys.now() and keys.at(5.0) == keys.now() and keys.now().t == g.time, "started again, the only picture is the one from the start")
	g.queue_free()


# ---------------------------------------------------------------- run fits

const FIT_FRONT_MEN := ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"]

## What the seven men up front have against a run, front by front, when the
## offense lines up with a tight end on its right (see _fit_words): + is the
## offense's right, the strong side.
const FRONT_FITS := {
	"4_3_base.cover_4": ["gap -3 box ~bcr", "gap -2", "gap +1", "gap +4 box ~bcr", "gap -1", "gap +2", "gap +3"],
	"4_3_over.cover_3": ["gap -3 box ~bcr", "gap -1", "gap +2", "gap +4 spill ~bcr", "gap -2", "gap +1 spill", "gap +3 spill"],
	"under_front.cover_3": ["gap -3 box ~bcr", "gap -2", "gap +1", "gap +3", "gap -1", "gap +2 spill", "gap +4 spill ~bcr"],
	"3_4_okie.cover_3": ["two_gap -2 and -3", "two_gap +1 and -1", "two_gap +2 and +3", "gap +4 spill ~bcr", "gap -3 box ~bcr", "gap -1", "gap +2 spill"],
	"nickel_4_2_5.cover_3": ["gap -3 spill ~bcr", "gap -2", "gap +1", "gap +3 spill ~bcr", "gap -1 spill", "gap +2 spill", "force L box ~fold"],
	"dime_4_1_6.cover_4": ["gap -3 spill ~bcr", "gap -2", "gap +2", "gap +4 spill ~bcr", "force L box ~fold", "two_gap +1 and -1 spill", "force R and +3 box ~fold"],
	"bear_46.cover_1_man": ["gap -3 box ~bcr", "gap -2", "two_gap +1 and -1", "gap +2", "gap +4 box ~bcr", "gap -1", "gap +3"],
}

## What each coverage gives the run, against the same line-up: the kind of
## coverage RunFits takes it for with how many play deep, cover a man and
## rush, then the men who make it what it is. Who turns the run back in on
## each side, who fills the alley, who has the cutback.
const SHELL_FITS := {
	"4_3_base.cover_2": ["cover_2", 2, 0, 4, {
		"CB1": "force L box", "CB2": "force R box", "FS": "alley L", "SS": "alley R",
		"DE1": "gap -3 spill ~bcr", "DE2": "gap +4 spill ~bcr"}],
	"4_3_base.tampa_2": ["cover_2", 2, 0, 4, {
		"CB1": "force L box", "CB2": "force R box", "FS": "alley L", "SS": "alley R",
		"DE1": "gap -3 spill ~bcr", "DE2": "gap +4 spill ~bcr"}],
	"4_3_base.cover_3": ["cover_3", 3, 0, 4, {
		"WLB": "force L and -1 box ~fold", "SS": "force R box ~fold", "FS": "alley M", "CB1": "deep L", "CB2": "deep R",
		"DE1": "gap -3 spill ~bcr", "DE2": "gap +4 spill ~bcr"}],
	"4_3_over.cover_3": ["cover_3", 3, 0, 4, {
		"SS": "force R box ~fold", "FS": "alley M", "CB1": "deep L", "CB2": "deep R",
		"DE1": "gap -3 box ~bcr", "DE2": "gap +4 spill ~bcr"}],
	"4_3_base.cover_4": ["cover_4", 4, 0, 4, {
		"FS": "alley L >force ~cutback", "SS": "alley R >force ~cutback", "CB1": "man_first L >deep", "CB2": "man_first R >deep",
		"DE1": "gap -3 box ~bcr", "DE2": "gap +4 box ~bcr"}],
	"4_3_base.cover_1_man": ["cover_1", 1, 5, 4, {
		"CB1": "man_first L >force", "CB2": "man_first R >force", "FS": "alley M", "SS": "gap +2",
		"WLB": "man_first L >alley", "MLB": "gap -1", "DE1": "gap -3 box ~bcr", "DE2": "gap +4 box ~bcr"}],
	"4_3_base.cover_2_man": ["cover_2_man", 2, 5, 4, {
		"CB1": "man_first L >force", "CB2": "man_first R >force", "FS": "alley L", "SS": "alley R",
		"WLB": "man_first L >alley", "MLB": "two_gap +2 and -1", "DE1": "gap -3 box ~bcr", "DE2": "gap +4 box ~bcr"}],
	"4_3_pressure.man_blitz": ["cover_0", 0, 5, 6, {
		"CB1": "man_first L >force", "CB2": "man_first R >force", "FS": "gap +2", "SS": "cutback R",
		"WLB": "man_first L >alley", "MLB": "gap -1", "SLB": "gap +3", "DE1": "gap -3 box ~bcr", "DE2": "gap +4 box ~bcr"}],
}

## Every warning a built-in call is known to give against a built-in look, as
## "type gap" with the gap counted toward the strong side (+) or away from it
## (-). Each is the nature of the call, not something forgotten:
##   Cover 3 from the base front walks its Will out to be the force, and he is
##   the only one who falls back into the weak A gap.
##   In Cover 2 Man the Will is out on the slot, so the Mike, who has the
##   back, has the weak A gap as his second.
##   A fire zone drops a tackle off the line: the gap he leaves is his only
##   when he falls back into it.
##   The Under front's twist with a man on everybody leaves the weak A gap to
##   the man with the back, when there is no tight end to hold the Sam.
##   A nickel in man coverage has two men behind four: one of them has a gap
##   and the next one over.
##   The dime has one, for both A gaps, and its men over the slots fall back
##   into the C gap; when he blitzes, or three rush, there is less still.
## A man with two gaps has the one to the strong side first. When a receiver
## goes across and takes the strength with him, it is his other gap that is
## short: those are the second entries below.
const FIT_WARNINGS := {
	"4_3_base.cover_3": ["soft -1"],
	"4_3_base.cover_2_man": ["soft -1", "soft +2"],
	"4_3_over.sam_fire_zone": ["soft +1"],
	"under_front.tex_cover_1": ["soft -1", "soft +2"],
	"3_4_okie.okie_fire_zone": ["soft +1"],
	"nickel_4_2_5.cover_2_man": ["soft +2", "soft -2"],
	"nickel_4_2_5.nickel_fire": ["soft +2", "soft -2"],
	"dime_4_1_6.cover_4": ["soft -1", "soft +3", "soft +1"],
	"dime_4_1_6.dime_sim": ["open -1", "soft +1", "soft +2", "soft +3", "soft -1", "soft -2"],
	"prevent.prevent_quarters": ["soft -1", "soft +2", "soft +3", "soft +1"],
}


## A man's run fit in a few words, for a table: what he is, the side he works
## when his job has no gap (L, R, or M for the middle), his gap and a second
## one, how he takes on a block, what he becomes once his first job is done
## (>) and what he is when the run goes away from him (~). Gaps are as the
## offense sees them: + to its right.
func _fit_words(f: Dictionary) -> String:
	var kind: int = f["kind"]
	var out := RunFits.kind_name(kind)
	if kind != RunFits.Kind.GAP and kind != RunFits.Kind.TWO_GAP:
		out += " M" if f["side"] == 0 else (" L" if f["side"] < 0 else " R")
	if f["gap"] != 0:
		out += " %+d" % [f["gap"]]
	if f["gap2"] != 0:
		out += " and %+d" % [f["gap2"]]
	if f["take"] != RunFits.Take.DENT:
		out += " " + RunFits.take_name(f["take"])
	if f["then"] != RunFits.Kind.NONE:
		out += " >" + RunFits.kind_name(f["then"])
	if f["away"] != RunFits.Kind.NONE:
		out += " ~" + RunFits.kind_name(f["away"])
	return out


## A call against a play as the eleven stand at the snap: the call is laid for
## the play as it is drawn and not again for a man in motion, and everybody
## goes to his place against the line-up as it is once the motion is over.
## Gives the spots, the jobs, the offense's line-up, the strong side, the fits
## and what `check` says about them. `overrides` are fits chosen by hand, on
## top of any the call carries.
func _fitted(d: DefPlayData, off: PlayData, overrides: Dictionary = {}) -> Dictionary:
	var lined := off.copy()
	lined.positions = off.at_snap()
	lined.motion = {}
	var laid := d.set_for(off)
	var spots := laid.resolve(lined)
	var chosen := laid.fits.duplicate(true)
	chosen.merge(overrides, true)
	var fits := RunFits.assign(spots, laid.assign, lined.positions, chosen)
	var drawn := off.copy()
	drawn.motion = {}
	return {
		"spots": spots, "jobs": laid.assign, "off": lined.positions, "fits": fits,
		"strong": RunFits.strong_side(spots, lined.positions),
		"laid": RunFits.strong_side(laid.resolve(drawn), off.positions),
		"warnings": RunFits.check(fits, RunFits.gaps(lined.positions)),
	}


## What `check` said, as "type gap" with the gap counted toward the strong
## side (+) or away from it (-): the side that was strong when the call was
## laid, before anybody went in motion.
func _warned(got: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in got["warnings"]:
		out.append("%s %+d" % [w["type"], int(w["gap"]) * int(got["laid"])])
	return out


## The warning of this type (about this gap, or on this side for one about a
## whole side), or {} when `check` gave none.
func _warning(got: Dictionary, type: String, gap: int = 0, side: int = 0) -> Dictionary:
	for w: Dictionary in got["warnings"]:
		if w["type"] == type and (gap == 0 or w["gap"] == gap) and (side == 0 or w["side"] == side):
			return w
	return {}


## The gaps the offense presents that nobody owns outright and `check` does
## not name either: there should never be one.
func _gaps_forgotten(got: Dictionary) -> Array[int]:
	var real := RunFits.gaps(got["off"])
	var state := RunFits.gap_state(got["fits"], real)
	var out: Array[int] = []
	for gap: int in real:
		var firm: Array = state[gap]["firm"]
		if firm.is_empty() and _warning(got, "open", gap).is_empty() and _warning(got, "soft", gap).is_empty():
			out.append(gap)
	return out


## How many men on one side are the force from the snap, and how many become
## it once their first job is done: [now, later].
func _forces(fits: Dictionary, side: int) -> Array[int]:
	var out: Array[int] = [0, 0]
	for role: String in fits:
		var f: Dictionary = fits[role]
		if f["side"] != side:
			continue
		if f["kind"] == RunFits.Kind.FORCE:
			out[0] += 1
		if f["then"] == RunFits.Kind.FORCE:
			out[1] += 1
	return out


## A pass from a built-in formation with one receiver in motion across it to
## `to_x`.
func _across(formation: String, role: String, to_x: float) -> PlayData:
	var routes := {"X": "go", "Z": "go", "H": "slant", "Y": "slant", "RB": "flat_right"}
	var p := OffensePlaybook.custom_pass("Across", formation, Formations.built_in()[formation], routes, {"role": role, "kind": "across", "x": to_x})
	_ok(p.validate().is_empty() and not p.motion.is_empty(), "%s can send %s across %s" % [formation, role, p.validate()])
	_ok(absf((p.at_snap()[role] as Vector2).x - to_x) < 0.01 and (p.positions[role] as Vector2).x * to_x < 0.0, "and he ends up on the other side of the ball")
	return p


## A look by name, for a message: "Shotgun (Mesh) with H in motion".
func _look_name(p: PlayData) -> String:
	return "%s (%s)%s" % [p.formation, p.name, "" if p.motion.is_empty() else " with %s in motion, %s" % [p.motion["role"], p.motion["kind"]]]


## The looks a call is tried against: one play from every formation in the
## playbooks, one for every way a man goes in motion in them, and three with
## a receiver all the way across the formation.
func _fit_looks() -> Array[PlayData]:
	var seen := {}
	var out: Array[PlayData] = []
	for p: PlayData in OffensePlaybook.for_people() + RunPlays.options():
		var key := "%s %s" % [p.formation, p.motion]
		if not seen.has(key):
			seen[key] = true
			out.append(p)
	out.append(_across("Shotgun", "Y", -13.0))
	out.append(_across("Singleback", "Z", -13.0))
	out.append(_across("Singleback", "H", 11.0))
	return out


## The fits of the seven fronts and of the seven coverages against a line-up
## with a tight end on the right, the names fits are saved under, the gaps a
## line-up has, and how a fit reads in a menu.
func test_fit_tables() -> void:
	# The names a file carries, and the loader's lists are these.
	_ok(RunFits.KIND_NAMES == ["gap", "two_gap", "force", "fold", "cutback", "bcr", "alley", "deep", "man_first"], "the kinds are saved under these names %s" % [RunFits.KIND_NAMES])
	_ok(RunFits.TAKE_NAMES == ["spill", "box", "dent"], "and the ways to take on a block under these %s" % [RunFits.TAKE_NAMES])
	_ok(str(RunFits.Kind.keys()) == str(["NONE", "GAP", "TWO_GAP", "FORCE", "FOLD", "CUTBACK", "BCR", "ALLEY", "DEEP", "MAN_FIRST"]) and str(RunFits.Take.keys()) == str(["DENT", "SPILL", "BOX"]), "the kinds and takes are the ones there are, in order %s %s" % [RunFits.Kind.keys(), RunFits.Take.keys()])
	for name: String in RunFits.KIND_NAMES:
		_ok(RunFits.kind_from(name) != RunFits.Kind.NONE and RunFits.kind_name(RunFits.kind_from(name)) == name, "%s is a kind and comes back as itself" % name)
	for name: String in RunFits.TAKE_NAMES:
		_ok(RunFits.take_from(name) >= 0 and RunFits.take_name(RunFits.take_from(name)) == name, "%s is a take and comes back as itself" % name)
	_ok(RunFits.kind_from("gap") == RunFits.Kind.GAP and RunFits.kind_from("man_first") == RunFits.Kind.MAN_FIRST and RunFits.take_from("dent") == RunFits.Take.DENT and RunFits.take_from("box") == RunFits.Take.BOX, "each name means its own kind")
	_ok(RunFits.kind_from("robber") == RunFits.Kind.NONE and RunFits.kind_from(3) == RunFits.Kind.NONE and RunFits.kind_name(RunFits.Kind.NONE) == "" and RunFits.take_from("crash") == -1, "a name nobody knows is no kind and no take")
	_ok(CustomPlaybook.FIT_KINDS == RunFits.KIND_NAMES and CustomPlaybook.FIT_TAKES == RunFits.TAKE_NAMES, "a playbook file is held to the same names")
	_ok(DefPlayData.mirror_fit({"kind": "gap", "gap": 2, "take": "spill"}) == {"kind": "gap", "gap": -2, "take": "spill"} and RunFits.mirror_fit({"kind": "force", "gap": -1, "take": "box"}) == {"kind": "force", "gap": 1, "take": "box"}, "a saved fit mirrors to the gap across from it and gains nothing")
	# The gaps a line-up has, and where they are.
	var single := Formations.singleback()
	var gun := Formations.shotgun()
	var two_ends := single.duplicate()
	two_ends["H"] = Vector2(-4.3, Formations.LINE_Y)
	_ok(str(RunFits.gaps(single)) == "[-3, -2, -1, 1, 2, 3, 4]", "a tight end on the right gives that side a D gap %s" % [RunFits.gaps(single)])
	_ok(str(RunFits.gaps(_other_way(single))) == "[-4, -3, -2, -1, 1, 2, 3]", "one on the left gives it to the left %s" % [RunFits.gaps(_other_way(single))])
	_ok(str(RunFits.gaps(gun)) == "[-3, -2, -1, 1, 2, 3]", "with none there are six gaps %s" % [RunFits.gaps(gun)])
	_ok(str(RunFits.gaps(two_ends)) == "[-4, -3, -2, -1, 1, 2, 3, 4]", "and a second tight end makes eight %s" % [RunFits.gaps(two_ends)])
	_ok(RunFits.strength(single) == 1 and RunFits.strength(_other_way(single)) == -1 and RunFits.strength(gun) == 0 and RunFits.strength(two_ends) == 0, "the strong side is the tight end's; two by two, or an end on each side with as many out wide, has none")
	_near(RunFits.gap_x(RushFront.WIDE_GAP), 8.0, "the gap outside everybody is eight yards out")
	_near(RunFits.gap_x(-RushFront.WIDE_GAP), -8.0, "on either side")
	_near(RunFits.gap_x(-2), RushFront.gap_x(-2), "the B gap is where the front says it is")
	_near(RunFits.gap_x(4, single), 4.3 + RunFits.D_GAP_OUT, "and the D gap is just outside the tight end, wherever he is")
	_ok(RunFits.gap_x(1) > 0.0 and RunFits.gap_x(1) < RunFits.gap_x(2) and RunFits.gap_x(2) < RunFits.gap_x(3) and RunFits.gap_x(3) < RunFits.gap_x(4, single), "the gaps run outward in order")

	var zone := _play_by_id("singleback.inside_zone")
	if zone == null:
		return
	_ok(zone.positions == single and zone.motion.is_empty(), "the tables are against the Singleback as it is drawn, tight end right")
	# The fronts.
	for id: String in FRONT_FITS:
		var d := _call_by_id(id)
		if d == null:
			continue
		var got := _fitted(d, zone)
		var fits: Dictionary = got["fits"]
		_ok(got["strong"] == 1, "%s: the strong side is the right" % id)
		for i in FIT_FRONT_MEN.size():
			var role: String = FIT_FRONT_MEN[i]
			_ok(_fit_words(fits[role]) == FRONT_FITS[id][i], "%s: %s is %s (%s)" % [id, role, FRONT_FITS[id][i], _fit_words(fits[role])])
			_ok(fits[role]["src"] == "auto", "%s: %s got it from where he stands" % [id, role])
		# A fit saved and read back is the fit, for the man standing where he is.
		for role: String in fits:
			var f: Dictionary = fits[role]
			var back := RunFits.from_saved(RunFits.saved(f), got["spots"][role], got["off"])
			var kept: bool = back.get("kind", -1) == f["kind"] and back.get("take", -1) == f["take"] and back.get("side", 9) == f["side"]
			if f["kind"] == RunFits.Kind.GAP or f["kind"] == RunFits.Kind.TWO_GAP:
				kept = kept and back.get("gap", 0) == f["gap"]
			if f["kind"] == RunFits.Kind.TWO_GAP and f["cls"] == RunFits.Cls.LINE:
				kept = kept and back.get("gap2", 0) == f["gap2"]
			_ok(kept, "%s: %s's fit is the same saved and read back (%s, %s -> %s)" % [id, role, _fit_words(f), RunFits.saved(f), back])
	# A stand-up man on the line is fitted as a lineman and a walked-out
	# backer as an edge man: by where he stands, never by what he is called.
	var under := _fitted(_call_by_id("under_front.cover_3"), zone)
	var nickel := _fitted(_call_by_id("nickel_4_2_5.cover_3"), zone)
	var bear := _fitted(_call_by_id("bear_46.cover_1_man"), zone)
	_ok(under["fits"]["SLB"]["cls"] == RunFits.Cls.LINE and bear["fits"]["WLB"]["cls"] == RunFits.Cls.LINE and bear["fits"]["SLB"]["cls"] == RunFits.Cls.LINE, "the Under's Sam and the Bear's two backers on the line are linemen to the run")
	_ok(nickel["fits"]["SLB"]["cls"] == RunFits.Cls.OVERHANG and nickel["fits"]["SS"]["cls"] == RunFits.Cls.OVERHANG, "the nickel over the slot and the safety down over the tight end are edge men")
	_ok(_fit_words(nickel["fits"]["SS"]) == "force R +4 box ~fold", "that safety closes the D gap himself, with nobody on the line outside the tight end (%s)" % _fit_words(nickel["fits"]["SS"]))
	var man_blitz := _fitted(_call_by_id("4_3_pressure.man_blitz"), zone)
	_ok(man_blitz["fits"]["SS"]["cls"] == RunFits.Cls.BOX and bear["fits"]["MLB"]["key"] == "RB", "a safety walked up over the tight end is a box man, and the man with the back reads the back")

	# The coverages.
	for id: String in SHELL_FITS:
		var d := _call_by_id(id)
		if d == null:
			continue
		var row: Array = SHELL_FITS[id]
		var got := _fitted(d, zone)
		var fits: Dictionary = got["fits"]
		var shell := RunFits.shell(got["spots"], got["jobs"])
		_ok(shell["family"] == row[0] and shell["deep"] == row[1] and shell["man"] == row[2] and shell["rush"] == row[3], "%s is played as %s: %d deep, %d on a man, %d rushing (%s)" % [id, row[0], row[1], row[2], row[3], shell])
		for role: String in row[4]:
			_ok(_fit_words(fits[role]) == row[4][role], "%s: %s is %s (%s)" % [id, role, row[4][role], _fit_words(fits[role])])
		for side: int in [-1, 1]:
			var forces := _forces(fits, side)
			var boxing := false
			for role: String in fits:
				var f: Dictionary = fits[role]
				boxing = boxing or (f["cls"] == RunFits.Cls.LINE and f["take"] == RunFits.Take.BOX and f["gap"] * side >= 3)
			_ok(forces[0] <= 1 and forces[1] <= 1, "%s: one man at most is the force on a side %s" % [id, forces])
			_ok(forces[0] + forces[1] > 0 or boxing, "%s: somebody turns the run back in on each side" % id)
			_ok(forces[0] == 0 or not boxing, "%s: no end boxes with a force man outside him" % id)
		for role: String in fits:
			_ok(fits[role]["kind"] != RunFits.Kind.NONE, "%s: %s has something to do against a run" % [id, role])
	# Who each of them reads.
	var cover_2 := _fitted(_call_by_id("4_3_base.cover_2"), zone)
	var cover_4 := _fitted(_call_by_id("4_3_base.cover_4"), zone)
	var cover_1 := _fitted(_call_by_id("4_3_base.cover_1_man"), zone)
	_ok(cover_2["fits"]["FS"]["key"] == "X" and cover_2["fits"]["SS"]["key"] == "Z", "a safety over a corner who is the force comes up when the widest receiver blocks")
	_ok(cover_4["fits"]["FS"]["key"] == "H" and cover_4["fits"]["SS"]["key"] == "Y" and cover_4["fits"]["CB1"]["key"] == "X" and cover_4["fits"]["CB2"]["key"] == "Z", "in quarters the safety reads the second receiver in and the corner the widest")
	_ok(cover_1["fits"]["CB1"]["key"] == "X" and cover_1["fits"]["WLB"]["key"] == "H" and cover_1["fits"]["MLB"]["key"] == "RB", "a man in man coverage reads his own man")
	# The kind of coverage comes from who plays deep and who has a man: the
	# same eleven under another name are the same coverage.
	var renamed := _call_by_id("4_3_base.cover_3").copy()
	renamed.id = "mine.cover_2"
	renamed.name = "Cover 2"
	var again := _fitted(renamed, zone)
	_ok(RunFits.shell(again["spots"], again["jobs"])["family"] == "cover_3" and _same_job(again["fits"], _fitted(_call_by_id("4_3_base.cover_3"), zone)["fits"]), "a call's name says nothing about how it fits the run")

	# A fit in a few words.
	var okie := _fitted(_call_by_id("3_4_okie.cover_3"), zone)
	var over := _fitted(_call_by_id("4_3_over.cover_3"), zone)
	var fire := _fitted(_call_by_id("4_3_over.sam_fire_zone"), zone)
	var said := {
		"B gap left": cover_4["fits"]["DT1"], "C gap left, box": cover_4["fits"]["DE1"], "D gap right, spill": over["fits"]["DE2"],
		"Force right, box": over["fits"]["SS"], "Alley": over["fits"]["FS"], "Deep": over["fits"]["CB1"],
		"Cutback": man_blitz["fits"]["SS"], "Both A gaps": okie["fits"]["DT1"], "B and C gaps left": okie["fits"]["DE1"],
		"Alley, then force": cover_4["fits"]["SS"], "Man first, then deep": cover_4["fits"]["CB1"], "Man first, then force": cover_1["fits"]["CB2"],
		"Fold, A gap right": fire["fits"]["DT1"],
	}
	for words: String in said:
		_ok(RunFits.describe(said[words]) == words, "a fit reads \"%s\" (%s)" % [words, RunFits.describe(said[words])])
	_ok(RunFits.describe({"kind": "force", "gap": 1, "take": "box"}) == "Force right, box" and RunFits.describe({"kind": "gap", "gap": -2, "take": "dent"}) == "B gap left" and RunFits.describe({"kind": "cutback", "gap": 0, "take": "dent"}) == "Cutback", "and reads the same as it is saved with a call")
	_ok(RunFits.describe({}) == "" and RunFits.describe({"kind": "robber", "gap": 2}) == "", "a fit of no kind reads as nothing")


## Every built-in call against every built-in look, each way round: every gap
## the offense presents has an owner or `check` names it, somebody turns the
## run back in on both sides, and a call gives no warning but the ones that
## are in its nature.
func test_fits_cover_every_gap() -> void:
	var looks := _fit_looks()
	var formations := {}
	for p: PlayData in looks:
		formations[p.formation] = true
	for name: String in Formations.built_in():
		_ok(formations.has(name), "the calls are tried against the %s" % name)
	var calls := DefensePlaybook.for_people()
	_ok(calls.size() == FIRST_CALL_IDS.size() + FRONT_CALL_IDS.size() + PEOPLE_CALL_IDS.size() and calls.size() == 24, "every built-in call is tried (%d)" % calls.size())
	_ok(looks.size() >= 8, "against every look there is (%d)" % looks.size())
	var met := {}
	var kinds := ["open", "double", "no_force", "no_edge", "soft"]
	for d: DefPlayData in calls:
		var known: Array = FIT_WARNINGS.get(d.id, [])
		for drawn: PlayData in looks:
			for off: PlayData in [drawn, drawn.mirrored()]:
				var what := "%s against %s%s" % [d.id, _look_name(drawn), "" if off == drawn else ", the other way round"]
				var got := _fitted(d, off)
				var fits: Dictionary = got["fits"]
				var real := RunFits.gaps(got["off"])
				var state := RunFits.gap_state(fits, real)
				var everybody := fits.size() == FC.DEF_ROLES.size()
				for role: String in FC.DEF_ROLES:
					everybody = everybody and fits.has(role) and fits[role]["kind"] != RunFits.Kind.NONE
				_ok(everybody, "%s: all eleven have something to do against a run" % what)
				_ok(_gaps_forgotten(got).is_empty(), "%s: every gap has an owner or is named %s" % [what, _gaps_forgotten(got)])
				for gap: int in real:
					_ok((state[gap]["state"] == "open") == (not _warning(got, "open", gap).is_empty()), "%s: gap %d is called open when it is, and only then (%s)" % [what, gap, state[gap]])
				for w: Dictionary in got["warnings"]:
					_ok(w["type"] in kinds and String(w["text"]).length() > 10 and String(w["text"]).ends_with("."), "%s: a warning says what is wrong in a sentence (%s)" % [what, w])
				_ok(_warning(got, "no_force").is_empty() and _warning(got, "no_edge").is_empty(), "%s: somebody turns the run back in on both sides %s" % [what, _warned(got)])
				for t: String in _warned(got):
					_ok(t in known, "%s: \"%s\" is no part of this call's nature (it is known for %s)" % [what, t, known])
					met["%s %s" % [d.id, t]] = true
	# The list of what each call gives says no more than happens.
	for id: String in FIT_WARNINGS:
		for t: String in FIT_WARNINGS[id]:
			_ok(met.has("%s %s" % [id, t]), "%s does give \"%s\" against some look" % [id, t])
	var opens := 0
	for key: String in met:
		if " open " in key:
			opens += 1
			_ok(key == "dime_4_1_6.dime_sim open -1", "the one gap a built-in call leaves open is the weak A gap when the dime sends its only backer (%s)" % key)
	_ok(opens == 1, "and it does leave it")


## A fit chosen by hand is played as chosen, whatever it does to the rest:
## two men in one gap leave another short, and `check` says which.
func test_fit_override_warns() -> void:
	var zone := _play_by_id("singleback.inside_zone")
	var c4 := _call_by_id("4_3_base.cover_4")
	var c2 := _call_by_id("4_3_base.cover_2")
	if zone == null or c4 == null or c2 == null:
		return
	var plain := _fitted(c4, zone)
	_ok(plain["warnings"].is_empty() and _fit_words(plain["fits"]["MLB"]) == "gap +2" and _fit_words(plain["fits"]["DT2"]) == "gap +1", "left alone, Cover 4 has every gap: the Mike the strong B, a tackle the strong A")
	# The Mike is told to take the A gap the tackle already has.
	var got := _fitted(c4, zone, {"MLB": {"kind": "gap", "gap": 1, "take": "dent"}})
	var fits: Dictionary = got["fits"]
	_ok(_fit_words(fits["MLB"]) == "gap +1" and fits["MLB"]["src"] == "user", "the Mike plays the gap he was given (%s)" % _fit_words(fits["MLB"]))
	_ok(_fit_words(fits["DT2"]) == "gap +1" and fits["DT2"]["src"] == "auto", "and the tackle still has it")
	_ok(_fit_words(fits["SLB"]) == "two_gap +3 and +2", "the Sam is left with his own gap and the Mike's (%s)" % _fit_words(fits["SLB"]))
	for role: String in fits:
		if role != "MLB" and role != "SLB":
			_ok(_same_job(fits[role], plain["fits"][role]), "%s does what he did before" % role)
	var double := _warning(got, "double")
	var soft := _warning(got, "soft")
	_ok(got["warnings"].size() == 2 and not double.is_empty() and not soft.is_empty(), "two things are wrong with it %s" % [_warned(got)])
	_ok(double.get("gap") == 1 and double.get("side") == 1 and double.get("roles") == ["DT2", "MLB"], "two men are in the strong A gap %s" % [double])
	_ok(double.get("text") == "Two men have the A gap on the right while the B gap on the right is left to a man who has another job first.", "and it says so: %s" % [double.get("text")])
	_ok(soft.get("gap") == 2 and soft.get("roles") == ["SLB"] and soft.get("text") == "The B gap on the right is covered only by a man who has another job first.", "the B gap is the one that is short: %s" % [soft])
	# The call carries the same choice itself.
	var mine := c4.copy()
	mine.fits = {"MLB": {"kind": "gap", "gap": 1, "take": "dent"}}
	_ok(_same_job(_fitted(mine, zone)["fits"], fits) and c4.fits.is_empty(), "a fit saved with the call is played the same way")
	# Two backers sent to it: now gaps are open.
	got = _fitted(c4, zone, {"MLB": {"kind": "gap", "gap": 1, "take": "dent"}, "SLB": {"kind": "gap", "gap": 1, "take": "dent"}})
	fits = got["fits"]
	_ok(_fit_words(fits["MLB"]) == "gap +1" and _fit_words(fits["SLB"]) == "gap +1" and fits["SLB"]["src"] == "user", "both play it all the same")
	_ok(_warned(got) == ["open +2", "open +3", "double +1"], "three men in one gap leave two open %s" % [_warned(got)])
	_ok(_warning(got, "open", 2).get("text") == "Nobody has the B gap on the right." and _warning(got, "open", 3).get("text") == "Nobody has the C gap on the right.", "each is named: %s" % [_warning(got, "open", 2).get("text")])
	double = _warning(got, "double")
	_ok(double.get("roles") == ["DT2", "MLB", "SLB"] and double.get("text") == "Three men have the A gap on the right while the B gap on the right is open.", "and so is the crowd: %s" % [double.get("text")])
	_ok((_warning(got, "open", 2).get("roles") as Array).is_empty(), "nobody is named for an open gap")
	# On the other side of the ball.
	got = _fitted(c4, zone, {"WLB": {"kind": "gap", "gap": -2}})
	_ok(_fit_words(got["fits"]["WLB"]) == "gap -2" and _warned(got) == ["open -1", "double -2"], "the Will sent to the tackle's gap leaves his own open %s" % [_warned(got)])
	_ok(_warning(got, "open").get("text") == "Nobody has the A gap on the left." and _warning(got, "double").get("text") == "Two men have the B gap on the left while the A gap on the left is open.", "in as many words: %s" % [_warning(got, "double").get("text")])
	# A lineman moved: the men behind him move to suit, and nothing is wrong.
	got = _fitted(c4, zone, {"DE2": {"kind": "gap", "gap": 3}})
	_ok(_fit_words(got["fits"]["DE2"]) == "gap +3" and _fit_words(got["fits"]["SLB"]) == "gap +4 box" and got["warnings"].is_empty(), "an end told to play inside is covered for: the Sam takes the outside and boxes (%s)" % _fit_words(got["fits"]["SLB"]))
	got = _fitted(c4, zone, {"DT1": {"kind": "two_gap", "gap": -1}})
	_ok(_fit_words(got["fits"]["DT1"]) == "two_gap -1 and -2" and got["fits"]["DT1"]["src"] == "user" and _fit_words(got["fits"]["WLB"]) == "fold L" and got["warnings"].is_empty(), "a tackle told to play two gaps has the next one out too, and the Will behind him is free (%s, %s)" % [_fit_words(got["fits"]["DT1"]), _fit_words(got["fits"]["WLB"])])
	# The force taken away.
	plain = _fitted(c2, zone)
	_ok(_fit_words(plain["fits"]["CB2"]) == "force R box" and _fit_words(plain["fits"]["DE2"]) == "gap +4 spill ~bcr", "in Cover 2 the corner is the force and the end spills to him")
	got = _fitted(c2, zone, {"CB2": {"kind": "deep", "gap": 1}})
	_ok(_fit_words(got["fits"]["CB2"]) == "deep R" and got["fits"]["CB2"]["src"] == "user" and _fit_words(got["fits"]["DE2"]) == "gap +4 box ~bcr" and got["warnings"].is_empty(), "with the corner told to stay deep the end boxes instead (%s)" % _fit_words(got["fits"]["DE2"]))
	got = _fitted(c2, zone, {"CB2": {"kind": "deep", "gap": 1}, "DE2": {"kind": "gap", "gap": 4, "take": "spill"}})
	_ok(_fit_words(got["fits"]["DE2"]) == "gap +4 spill" and got["fits"]["DE2"]["src"] == "user", "an end told to spill with nobody outside him spills")
	_ok(_warned(got) == ["no_force +4"] and _warning(got, "no_force").get("side") == 1 and _warning(got, "no_force").get("text") == "Nobody turns the run back in on the right.", "and the call is told nobody turns the run back in: %s" % [got["warnings"]])
	_ok(_forces(got["fits"], -1) == [1, 0] and _warning(got, "no_force", 0, -1).is_empty(), "the other side still has its corner")
	# A fit this version does not know is passed over, not played as a guess.
	got = _fitted(c4, zone, {"SS": {"kind": "robber", "gap": 2}, "FS": 7, "MLB": {"kind": "gap"}})
	plain = _fitted(c4, zone)
	_ok(_same_job(got["fits"], plain["fits"]) and got["fits"]["SS"]["src"] == "auto", "a kind nobody knows, or a gap fit with no gap, leaves the man what he had")
	# A gap that is not there this play is still played.
	got = _fitted(c4, zone, {"WLB": {"kind": "gap", "gap": -4, "take": "box"}})
	_ok(_fit_words(got["fits"]["WLB"]) == "gap -4 box" and not _warning(got, "open", -1).is_empty() and _gaps_forgotten(got).is_empty(), "a man sent outside a tackle with no tight end goes there, and the gap he left is named %s" % [_warned(got)])


## A blitz or a twist changes who has which gap, and the gaps stay accounted
## for: a blitzer owns the gap he comes through, two men who twist trade
## gaps, a lineman who drops leaves his to somebody or it is reported, and a
## corner who comes leaves nobody to turn the run back in.
func test_blitz_fits() -> void:
	var zone := _play_by_id("singleback.inside_zone")
	var c3 := _call_by_id("4_3_base.cover_3")
	var c4 := _call_by_id("4_3_base.cover_4")
	var c2 := _call_by_id("4_3_base.cover_2")
	var c1 := _call_by_id("4_3_base.cover_1_man")
	if zone == null or c3 == null or c4 == null or c2 == null or c1 == null:
		return
	var plain := _fitted(c3, zone)
	_ok(_fit_words(plain["fits"]["MLB"]) == "gap +2 spill" and _fit_words(plain["fits"]["DE1"]) == "gap -3 spill ~bcr" and _fit_words(plain["fits"]["DT1"]) == "gap -2" and _fit_words(plain["fits"]["DT2"]) == "gap +1", "Cover 3 as it is: the Mike has the strong B gap, the line its own")
	# A blitzer.
	var got := _fitted(StuntPackage.apply(c3, StuntPackage.package("mike_a")), zone)
	var fits: Dictionary = got["fits"]
	_ok(_fit_words(fits["MLB"]) == "gap -1" and fits["MLB"]["src"] == "stunt", "the Mike sent through the weak A gap owns it (%s)" % _fit_words(fits["MLB"]))
	_ok(_fit_words(fits["SLB"]) == "two_gap +3 and +2 spill" and _warned(got) == ["soft +2"] and _warning(got, "soft").get("roles") == ["SLB"], "the gap he left goes to the Sam next to it, as a second gap, and is reported %s" % [_warned(got)])
	_ok(fits["WLB"]["gap2"] == 0 and plain["fits"]["WLB"]["gap2"] == -1, "and the Will no longer has to fall back into the one the Mike now fills")
	_ok(_gaps_forgotten(got).is_empty(), "no gap is forgotten")
	# A man who comes only if his back stays in owns the gap he would come through.
	got = _fitted(StuntPackage.apply(c1, StuntPackage.package("green_dog")), zone)
	_ok(_fit_words(got["fits"]["MLB"]) == "gap -1" and got["fits"]["MLB"]["src"] == "stunt" and got["fits"]["MLB"]["key"] == "RB" and got["warnings"].is_empty(), "the back's man who comes when the back blocks has a gap of his own (%s)" % _fit_words(got["fits"]["MLB"]))
	# Twists: the two trade gaps.
	got = _fitted(StuntPackage.apply(c3, StuntPackage.package("tex")), zone)
	fits = got["fits"]
	_ok(_fit_words(fits["DT1"]) == "gap -3 spill ~bcr" and _fit_words(fits["DE1"]) == "gap -2", "tackle out, end round behind him: the tackle has the end's gap and the end the tackle's (%s, %s)" % [_fit_words(fits["DT1"]), _fit_words(fits["DE1"])])
	_ok(fits["DT1"]["src"] == "stunt" and fits["DE1"]["src"] == "stunt" and _warned(got) == _warned(plain), "nothing is left short that was not before %s" % [_warned(got)])
	got = _fitted(StuntPackage.apply(c3, StuntPackage.package("tt")), zone)
	fits = got["fits"]
	_ok(_fit_words(fits["DT1"]) == "gap +1" and _fit_words(fits["DT2"]) == "gap -2" and fits["DT2"]["src"] == "stunt", "two tackles who cross trade gaps (%s, %s)" % [_fit_words(fits["DT1"]), _fit_words(fits["DT2"])])
	_ok(_warned(got) == _warned(plain) and _gaps_forgotten(got).is_empty(), "and nothing else changes %s" % [_warned(got)])
	# Everybody pinches: the backers behind them have the outside.
	got = _fitted(StuntPackage.apply(c4, StuntPackage.package("pinch")), zone)
	fits = got["fits"]
	var inside: Array[String] = []
	for role: String in ["DE1", "DT1", "DT2", "DE2"]:
		inside.append(_fit_words(fits[role]))
	_ok(inside == ["gap -2", "gap -1", "gap +1", "gap +2"], "a line that pinches has the four inside gaps %s" % [inside])
	_ok(_fit_words(fits["WLB"]) == "gap -3 box ~bcr" and _fit_words(fits["MLB"]) == "gap +3" and _fit_words(fits["SLB"]) == "gap +4 box ~bcr", "and the backers the three outside them, the outside two boxing (%s, %s, %s)" % [_fit_words(fits["WLB"]), _fit_words(fits["MLB"]), _fit_words(fits["SLB"])])
	_ok(got["warnings"].is_empty(), "so nothing is open and the edge is not lost %s" % [_warned(got)])
	# A lineman who drops.
	for id: String in ["4_3_over.sam_fire_zone", "3_4_okie.okie_fire_zone"]:
		got = _fitted(_call_by_id(id), zone)
		fits = got["fits"]
		_ok(_fit_words(fits["DT1"]) == "fold R +1" and fits["DT1"]["src"] == "stunt" and fits["DT1"]["cls"] == RunFits.Cls.LINE, "%s: the tackle who drops off falls back into the gap he leaves (%s)" % [id, _fit_words(fits["DT1"])])
		_ok(_warned(got) == ["soft +1"] and _warning(got, "soft").get("roles") == ["DT1"] and _warning(got, "soft").get("text") == "The A gap on the right is covered only by a man who has another job first.", "%s: and it is reported as his alone %s" % [id, got["warnings"]])
		_ok(fits["MLB"]["src"] == "stunt" and fits["MLB"]["kind"] == RunFits.Kind.GAP and fits["SLB"]["src"] == "stunt" and fits["SLB"]["kind"] == RunFits.Kind.GAP and fits["MLB"]["gap"] != fits["SLB"]["gap"], "%s: the two who come each own a gap of their own" % id)
		_ok(_gaps_forgotten(got).is_empty(), "%s: no gap is forgotten" % id)
	got = _fitted(_call_by_id("dime_4_1_6.dime_sim"), zone)
	_ok(_fit_words(got["fits"]["MLB"]) == "gap +1" and _fit_words(got["fits"]["DT2"]) == "fold R +2" and _warning(got, "open").get("text") == "Nobody has the A gap on the left.", "the dime's only backer sent through one A gap leaves the other open, and it says so %s" % [_warned(got)])
	# A corner who comes.
	plain = _fitted(c2, zone)
	_ok(_forces(plain["fits"], -1) == [1, 0] and _forces(plain["fits"], 1) == [1, 0] and plain["warnings"].is_empty(), "Cover 2 has a corner for the force on each side")
	got = _fitted(StuntPackage.apply(c2, {"name": "Corner Fire", "toward": 0, "men": {"CB1": {"job": "blitz", "gap": -RushFront.WIDE_GAP}}}), zone)
	fits = got["fits"]
	_ok(_fit_words(fits["CB1"]) == "gap -5 box" and fits["CB1"]["src"] == "stunt", "a corner sent from out wide owns the outside he comes through (%s)" % _fit_words(fits["CB1"]))
	_ok(_forces(fits, -1) == [0, 0] and _forces(fits, 1) == [1, 0], "that side has no force any more, the other still has")
	_ok(_warned(got) == ["no_force -3"] and _warning(got, "no_force").get("side") == -1 and _warning(got, "no_force").get("text") == "Nobody turns the run back in on the left.", "and the call is told: %s" % [got["warnings"]])
	_ok(_fit_words(fits["DE1"]) == "gap -3 ~bcr" and _fit_words(fits["DE2"]) == "gap +4 spill ~bcr", "the end inside him neither boxes nor spills: there is nobody up there to spill to yet (%s)" % _fit_words(fits["DE1"]))
	_ok(_gaps_forgotten(got).is_empty(), "every gap is still somebody's")
	# In Cover 3 the other corner does not come up to fill for him.
	got = _fitted(StuntPackage.apply(c3, {"name": "Corner Fire", "toward": 0, "men": {"CB2": {"job": "blitz", "gap": RushFront.WIDE_GAP}}}), zone)
	_ok(_fit_words(got["fits"]["CB2"]) == "gap +5 spill" and _fit_words(got["fits"]["CB1"]) == "deep L" and _fit_words(got["fits"]["SS"]) == "force R box ~fold" and _warning(got, "no_force").is_empty(), "a corner who comes from under a safety who is the force spills to him, and the far corner stays deep (%s, %s)" % [_fit_words(got["fits"]["CB2"]), _fit_words(got["fits"]["CB1"])])


## The same call against the line-up a man in motion leaves behind: the strong
## side goes with him, the spare man's job goes with it, a man in man coverage
## goes across with his receiver and takes his run job to the other side, and
## a front that goes to strength turns when the offense lines up that way.
func test_fits_follow_motion() -> void:
	var trips := _across("Shotgun", "Y", -13.0)
	var still := trips.copy()
	still.motion = {}
	var lined := trips.copy()
	lined.positions = trips.at_snap()
	lined.motion = {}
	_ok(RunFits.strength(still.positions) == 0 and RunFits.strength(trips.at_snap()) == -1, "two receivers a side has no strong side; the slot going across makes the left strong")
	var c4 := _call_by_id("4_3_base.cover_4")
	var before := _fitted(c4, still)
	var after := _fitted(c4, trips)
	_ok(before["strong"] == 1 and after["strong"] == -1, "the fits take the back's side for strong until then, and the left after (%d, %d)" % [before["strong"], after["strong"]])
	_ok(_same_job(before["spots"], after["spots"]), "nobody in a zone moves for it")
	_ok(_fit_words(before["fits"]["WLB"]) == "fold L" and _fit_words(after["fits"]["WLB"]) == "cutback L", "the spare backer on the left folds while it is the weak side and has the cutback once it is the strong side (%s, %s)" % [_fit_words(before["fits"]["WLB"]), _fit_words(after["fits"]["WLB"])])
	_ok(before["fits"]["FS"]["key"] == "H" and before["fits"]["SS"]["key"] == "Y" and after["fits"]["FS"]["key"] == "Y" and after["fits"]["SS"]["key"] == "", "the safety he came to reads him now, and the one he left has no second receiver to read (%s, %s)" % [after["fits"]["FS"]["key"], after["fits"]["SS"]["key"]])
	_ok(after["warnings"].is_empty() and _gaps_forgotten(after).is_empty(), "and no gap is lost %s" % [_warned(after)])
	# One backer for two A gaps: his first is the one to the strong side.
	var dime := _call_by_id("dime_4_1_6.cover_4")
	before = _fitted(dime, still)
	after = _fitted(dime, trips)
	_ok(_fit_words(before["fits"]["MLB"]) == "two_gap +1 and -1 spill" and _fit_words(after["fits"]["MLB"]) == "two_gap -1 and +1 spill", "the dime's backer has the strong A gap first: it changes sides with the strength (%s, %s)" % [_fit_words(before["fits"]["MLB"]), _fit_words(after["fits"]["MLB"])])
	_ok(_warning(before, "soft").get("gap") == -1 and _warning(after, "soft").get("gap") == 1 and before["warnings"].size() == 1 and after["warnings"].size() == 1, "and the gap that is short is always the weak one %s %s" % [before["warnings"], after["warnings"]])
	# A call that is not laid again for motion keeps its force where it is.
	var over := _call_by_id("4_3_over.cover_3")
	before = _fitted(over, still)
	after = _fitted(over, trips)
	_ok(_fit_words(before["fits"]["SS"]) == "force R box ~fold" and _fit_words(after["fits"]["SS"]) == "force R box ~fold", "the safety who came down is still the force on his side")
	_ok(_fit_words(before["fits"]["SLB"]) == "cutback R" and _fit_words(after["fits"]["SLB"]) == "fold R", "the spare backer behind him had the cutback on the strong side and folds now it is the weak one (%s, %s)" % [_fit_words(before["fits"]["SLB"]), _fit_words(after["fits"]["SLB"])])
	# Lined up that way from the start, the front goes to the strength: the
	# force and the end who boxes change sides with it.
	var turned := _fitted(over, lined)
	_ok(turned["strong"] == -1 and _fit_words(turned["fits"]["SS"]) == "force L box ~fold", "against three receivers to the left from the start the safety comes down on the left (%s)" % _fit_words(turned["fits"]["SS"]))
	_ok(_fit_words(before["fits"]["DE1"]) == "gap -3 box ~bcr" and _fit_words(before["fits"]["DE2"]) == "gap +3 spill ~bcr" and _fit_words(turned["fits"]["DE1"]) == "gap -3 spill ~bcr" and _fit_words(turned["fits"]["DE2"]) == "gap +3 box ~bcr", "the end under him spills and the far end boxes, each way round (%s, %s)" % [_fit_words(turned["fits"]["DE1"]), _fit_words(turned["fits"]["DE2"])])
	_ok(_forces(before["fits"], 1) == [1, 0] and _forces(before["fits"], -1) == [0, 0] and _forces(turned["fits"], -1) == [1, 0] and _forces(turned["fits"], 1) == [0, 0], "the force has changed sides")
	_ok(turned["warnings"].is_empty() and before["warnings"].is_empty() and after["warnings"].is_empty(), "and nothing is left short either way")
	# A man in man coverage goes with his receiver.
	var c1 := _call_by_id("4_3_base.cover_1_man")
	before = _fitted(c1, still)
	after = _fitted(c1, trips)
	_ok(_fit_words(before["fits"]["SS"]) == "man_first R >alley" and _fit_words(after["fits"]["SS"]) == "man_first L >alley" and after["fits"]["SS"]["key"] == "Y", "the safety on the slot goes across with him and fills the alley on that side (%s)" % _fit_words(after["fits"]["SS"]))
	_ok((before["spots"]["SS"] as Vector2).x > 0.0 and (after["spots"]["SS"] as Vector2).x < 0.0, "because that is where he stands now")
	# The widest receiver leaves a side: the corner on him is no longer its force.
	var z_over := _across("Singleback", "Z", -13.0)
	var z_still := z_over.copy()
	z_still.motion = {}
	_ok(RunFits.strength(z_still.positions) == 1 and RunFits.strength(z_over.at_snap()) == 1, "a tight end keeps the strong side whoever goes in motion")
	before = _fitted(c1, z_still)
	after = _fitted(c1, z_over)
	_ok(_fit_words(before["fits"]["CB2"]) == "man_first R >force" and _fit_words(after["fits"]["CB2"]) == "man_first L >alley", "the corner who was the late force on the right goes with his man and fills inside the other corner (%s)" % _fit_words(after["fits"]["CB2"]))
	_ok(_forces(before["fits"], 1) == [0, 1] and _forces(after["fits"], 1) == [0, 0] and _forces(after["fits"], -1) == [0, 1] and _fit_words(after["fits"]["CB1"]) == "man_first L >force", "the left still has one late force, the right has none")
	_ok(_fit_words(after["fits"]["DE2"]) == "gap +4 box ~bcr" and after["warnings"].is_empty(), "so the end who boxes is the edge there, and nothing is reported")
	var c2 := _call_by_id("4_3_base.cover_2")
	before = _fitted(c2, z_still)
	after = _fitted(c2, z_over)
	_ok(_fit_words(before["fits"]["CB2"]) == "force R box" and _fit_words(after["fits"]["CB2"]) == "force R box ~fold" and after["fits"]["CB2"]["cls"] == RunFits.Cls.OVERHANG, "a corner in a zone stays on his side, closes down with nobody out wide, and is still the force (%s)" % _fit_words(after["fits"]["CB2"]))
	_ok(before["fits"]["SS"]["key"] == "Z" and after["fits"]["SS"]["key"] == "Y" and _forces(after["fits"], 1) == [1, 0] and _forces(after["fits"], -1) == [1, 0], "and the safety behind him reads the tight end, the widest man left")
	_ok(after["warnings"].is_empty() and _gaps_forgotten(after).is_empty(), "with every gap still somebody's")


## RunFits works from what it is handed and nothing else: the same line-up
## gives the same fits every time, in whatever order it is handed over,
## nothing handed over is altered, and the fits of a line-up turned round are
## the fits turned round.
func test_fits_are_pure() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/plays/run_fits.gd")
	_ok(src.length() > 1000, "the rules can be read")
	for word: String in ["rng", "randf", "randi", "randomize", "FootballMatch", "get_tree", "get_node", "Engine.", "Time.", "OS.", "extends Node"]:
		_ok(not src.contains(word), "the rules never mention %s" % word)
	var looks := _fit_looks()
	var calls := DefensePlaybook.for_people()
	var tried := 0
	for d: DefPlayData in calls:
		for off: PlayData in looks:
			var what := "%s against %s" % [d.id, _look_name(off)]
			var lined := off.copy()
			lined.positions = off.at_snap()
			lined.motion = {}
			var laid := d.set_for(off)
			var spots := laid.resolve(lined)
			var jobs: Dictionary = laid.assign
			var at: Dictionary = lined.positions
			var kept := [spots.duplicate(true), jobs.duplicate(true), at.duplicate(true)]
			var fits := RunFits.assign(spots, jobs, at)
			var real := RunFits.gaps(at)
			var warnings := RunFits.check(fits, real)
			var state := RunFits.gap_state(fits, real)
			_ok(_same_job(spots, kept[0]) and _same_job(jobs, kept[1]) and _same_job(at, kept[2]), "%s: nothing handed over is altered" % what)
			var held := fits.duplicate(true)
			_ok(_same_job(RunFits.assign(spots, jobs, at), fits) and _same_job(RunFits.assign(spots, jobs, at, {}), fits), "%s: the same line-up gives the same fits" % what)
			_ok(_same_job(RunFits.check(fits, real), warnings) and _same_job(RunFits.gap_state(fits, real), state) and _same_job(fits, held), "%s: and the same warnings, and looking at the fits does not alter them" % what)
			# Handed over back to front.
			var back := [{}, {}, {}]
			var given := [spots, jobs, at]
			for i in 3:
				var keys: Array = (given[i] as Dictionary).keys()
				keys.reverse()
				for k: String in keys:
					back[i][k] = given[i][k]
			_ok(_same_job(RunFits.assign(back[0], back[1], back[2]), fits), "%s: the order the men are handed over in makes no difference" % what)
			# Turned round: the linemen trade names, as they do when a call is mirrored.
			var m_spots := {}
			var m_jobs := {}
			for role: String in spots:
				var to: String = DefPlayData.SWAP.get(role, role)
				m_spots[to] = Vector2(-(spots[role] as Vector2).x, (spots[role] as Vector2).y)
				m_jobs[to] = DefPlayData.mirror_job(jobs[role])
			var m_at := _other_way(at)
			var m_fits := RunFits.assign(m_spots, m_jobs, m_at)
			var same := m_fits.size() == fits.size()
			var odd := ""
			for role: String in fits:
				var to: String = DefPlayData.SWAP.get(role, role)
				if not _same_job(RunFits.mirror_fit(fits[role]), m_fits.get(to, {})):
					same = false
					odd = "%s: %s, turned round %s" % [role, _fit_words(fits[role]), _fit_words(m_fits[to]) if m_fits.has(to) else "nothing"]
			_ok(same, "%s: turned round, every man has the same job on the other side (%s)" % [what, odd])
			_ok(RunFits.strength(m_at) == -RunFits.strength(at) and RunFits.strong_side(m_spots, m_at) == -RunFits.strong_side(spots, at), "%s: and the strong side is the other one" % what)
			var m_real := RunFits.gaps(m_at)
			var turned: Array[int] = []
			for gap: int in real:
				turned.append(-gap)
			turned.sort()
			var m_warned: Array[String] = []
			for w: Dictionary in RunFits.check(m_fits, m_real):
				m_warned.append("%s %d" % [w["type"], -int(w["gap"])])
			var warned: Array[String] = []
			for w: Dictionary in warnings:
				warned.append("%s %d" % [w["type"], int(w["gap"])])
			m_warned.sort()
			warned.sort()
			_ok(m_real == turned and m_warned == warned, "%s: the same gaps are short on the other side %s %s" % [what, warned, m_warned])
			tried += 1
	_ok(tried == calls.size() * looks.size() and tried >= 24 * 8, "every call was turned round against every look (%d)" % tried)
	# A fit turned round twice is itself, and is not the one handed over.
	var zone := _play_by_id("singleback.inside_zone")
	var okie := _call_by_id("3_4_okie.cover_3")
	if zone == null or okie == null:
		return
	var got := _fitted(okie, zone)
	for role: String in got["fits"]:
		var f: Dictionary = got["fits"][role]
		var held := f.duplicate(true)
		var m := RunFits.mirror_fit(f)
		_ok(_same_job(RunFits.mirror_fit(m), f) and _same_job(f, held), "%s turned round twice is what he was" % role)
		_ok(m["gap"] == -int(f["gap"]) and m["gap2"] == -int(f["gap2"]) and m["side"] == -int(f["side"]) and m["kind"] == f["kind"] and m["take"] == f["take"] and m["then"] == f["then"] and m["away"] == f["away"], "%s turned round has the same job in the gap across the ball" % role)
		_ok(_same_job(DefPlayData.mirror_fit(f), m), "a call mirrors a fit the same way")
	# Overrides are read, never kept or changed.
	var chosen := {"MLB": {"kind": "gap", "gap": 1, "take": "dent"}}
	var chosen_held := chosen.duplicate(true)
	var with := RunFits.assign(got["spots"], got["jobs"], got["off"], chosen)
	_ok(_same_job(chosen, chosen_held) and with["MLB"]["src"] == "user" and _same_job(RunFits.assign(got["spots"], got["jobs"], got["off"], chosen), with), "a fit chosen by hand is read and left as it was")
	with["MLB"]["gap"] = 3
	_ok(chosen["MLB"]["gap"] == 1 and RunFits.TEMPLATE["gap"] == 0, "and what comes back can be altered without touching it")


# ---- Playing the run from what shows ----

## Lines `p` up against `d` from `seed_value`, snaps it and plays it for up to
## `most` seconds, calling `each` after every tick of the live play.
func _fit_watch(g: FootballMatch, seed_value: int, p: PlayData, d: DefPlayData, each: Callable, most: float = 12.0) -> void:
	_again(g, seed_value, p, d)
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_run(g, most, func() -> bool:
		if g.state == FootballMatch.State.LIVE:
			each.call()
		return g.state != FootballMatch.State.LIVE)


func _mind(g: FootballMatch, role: String) -> DefenderBrain:
	return (g.def_by_role[role] as Player).brain as DefenderBrain


func test_recognition() -> void:
	# One linebacker, sharp and slow, the same snaps for both.
	var g := _match(4100)
	var c2 := _call_by_id("4_3_base.cover_2")
	var snaps := 10
	var went := {55: 0.0, 95: 0.0}
	for s in snaps:
		for rec: int in [55, 95]:
			_rate(g, "play_recognition", rec, ["MLB"])
			var seen := {"t": 2.5}
			_fit_watch(g, 4101 + s, _keys_run("inside_zone", 1 if s % 2 == 0 else -1), c2, func() -> void:
				if seen["t"] > 2.0 and _mind(g, "MLB").belief == DefenderBrain.Belief.RUN:
					seen["t"] = g.time, 2.0)
			went[rec] += float(seen["t"]) / snaps
	_ok(went[95] < went[55] - 0.15, "a middle linebacker who reads plays well is coming downhill against inside zone sooner (%.2f s against %.2f)" % [went[95], went[55]])
	_ok(went[95] > 0.3, "though nobody knows before the line has moved (%.2f)" % went[95])
	var pa := _play_named(g, "PA Post")
	var back := {55: 0.0, 95: 0.0}
	for s in snaps:
		for rec: int in [55, 95]:
			_rate(g, "play_recognition", rec, ["MLB"])
			var seen := {"t": 2.5}
			_fit_watch(g, 4151 + s, pa.mirrored() if s % 2 == 1 else pa, c2, func() -> void:
				if seen["t"] > 2.0 and _mind(g, "MLB").belief == DefenderBrain.Belief.PASS:
					seen["t"] = g.time, 2.0)
			back[rec] += float(seen["t"]) / snaps
	_ok(back[95] < back[55] - 0.15, "and he is onto a play fake sooner (%.2f s against %.2f)" % [back[95], back[55]])
	g.queue_free()
	# The rule: how far behind the play a man is goes by where he reads it
	# from, how well he reads plays and how his read is today.
	var p := Player.new()
	p.data = PlayerData.new()
	p.data.play_recognition = 99
	var E := DefenderBrain.Eyes
	_near(DefenderBrain.read_lag(p, E.LINE, 0.0), 0.10 * 0.85, "the best there is, on the line, on his best day")
	_near(DefenderBrain.read_lag(p, E.DEEP, 1.0), 0.55 * 1.25, "and from deep on his worst")
	p.data.play_recognition = 59
	_near(DefenderBrain.read_lag(p, E.BOX, 0.5), (0.22 + 40 * 0.005) * 1.05, "a linebacker forty points short of that is a fifth of a second later")
	var order := true
	for e: int in [E.BOX, E.FORCE, E.SHALLOW, E.WIDE, E.DEEP]:
		order = order and DefenderBrain.read_lag(p, e, 0.5) > DefenderBrain.read_lag(p, e - 1, 0.5)
	_ok(order, "and the further from the ball a man reads it from, the later he is")
	p.free()


func test_play_action_fools_hat_readers() -> void:
	var g := _match(4200)
	var c3 := DefensePlaybook.cover_3()
	var backers := ["WLB", "MLB", "SLB"]
	var snaps := 8
	var showed := 0
	var bit := {"fake": 0, "plain": 0, "fired": 0}
	var depth := {"fake": 0.0, "plain": 0.0}
	for s in snaps:
		for what: String in ["fake", "plain", "fired"]:
			var p := _play_named(g, "PA Post") if what == "fake" else _play_by_id("singleback.curl_flat")
			var seen := {"roles": {}, "run_t": -1.0, "depth": -1.0, "set": false}
			_again(g, 4201 + s, p, c3)
			_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
			if what == "fired":
				# A plain pass whose line comes off the ball like a run: nothing
				# about the play says fake, only what the five of them do.
				for role: String in FC.OL_ROLES:
					var b := (g.off_by_role[role] as Player).brain as Blocker
					b.sell_until = Blocker.SELL_TIME
					b.sell_way = 1.0
			_run(g, 2.0, func() -> bool:
				if g.state != FootballMatch.State.LIVE:
					return true
				for role: String in backers:
					if _mind(g, role).belief == DefenderBrain.Belief.RUN:
						seen["roles"][role] = true
				var now := g.keys.now()
				if seen["run_t"] < 0.0 and now.run_t >= 0.0:
					seen["run_t"] = now.run_t
				seen["set"] = seen["set"] or FitSteer.line_has_set(g.keys, now)
				if seen["depth"] < 0.0 and g.time >= 1.0:
					seen["depth"] = 0.0
					for role: String in backers:
						seen["depth"] += (g.los_z - (g.def_by_role[role] as Player).position.z) / backers.size()
				return false)
			bit[what] += (seen["roles"] as Dictionary).size()
			if what == "fake":
				showed += int(seen["run_t"] >= 0.0 and seen["run_t"] <= 0.45 and seen["set"])
			if what != "fired":
				depth[what] += maxf(seen["depth"], 0.0) / snaps
	_ok(showed == snaps, "on a play fake the line comes off the ball like a run, then sets (%d of %d)" % [showed, snaps])
	_ok(bit["fake"] >= snaps * 2, "and the linebackers take it for a run: two of the three, a snap, at least (%d over %d snaps)" % [bit["fake"], snaps])
	_ok(bit["plain"] <= snaps / 2, "where a line that sets from the snap fools next to nobody (%d)" % bit["plain"])
	_ok(bit["fired"] >= snaps * 2, "it is the hats that fool them: a plain pass whose line fires out the same way does it too (%d)" % bit["fired"])
	_ok(depth["fake"] < depth["plain"] - 0.5, "so a second in they are up at the line and not back in coverage (%.1f yds deep against %.1f)" % [depth["fake"], depth["plain"]])
	g.queue_free()


## Everything about the offense on one tick, for showing it again to another
## defense: where each man is and how he is moving, and who has the ball.
func _film_tick(g: FootballMatch) -> Dictionary:
	var f := {
		"t": g.time, "phase": g.phase, "carrier": g.offense.find(g.carrier), "holder": g.offense.find(g.ball.holder),
		"state": g.ball.state, "ball": g.ball.position, "declared": g.run_declared_at, "fast": g.run_declared_fast,
		"pos": [], "vel": [],
	}
	for o: Player in g.offense:
		f["pos"].append(o.position)
		f["vel"].append(o.vel)
	return f


## Snaps `p` against `d`, then shows the defense `film` in place of the play:
## the offense is put where the film has it on every tick, and only the
## defenders think and move. With `shown` the play the match holds is swapped
## for that one as soon as the ball is snapped. Returns where every defender
## was on every tick.
func _puppets(g: FootballMatch, seed_value: int, p: PlayData, d: DefPlayData, film: Array, shown: PlayData = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	_again(g, seed_value, p, d)
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	if shown != null:
		g.play = shown
	for f: Dictionary in film:
		g.time = f["t"]
		g.phase = f["phase"]
		g.carrier = g.offense[f["carrier"]] if f["carrier"] >= 0 else null
		g.run_declared_at = f["declared"]
		g.run_declared_fast = f["fast"]
		for i in g.offense.size():
			g.offense[i].position = f["pos"][i]
			g.offense[i].vel = f["vel"][i]
		g.ball.holder = g.offense[f["holder"]] if f["holder"] >= 0 else null
		g.ball.state = f["state"]
		g.ball.position = f["ball"]
		g.keys.sample(g, 1.0 / 60.0)
		for dp: Player in g.defense:
			dp.brain.tick(dp, g, 1.0 / 60.0)
		for dp: Player in g.defense:
			dp.integrate(1.0 / 60.0)
			out.append(dp.position)
	return out


func test_fits_do_not_know_the_play() -> void:
	# By reading them: outside the handful of functions that play an option
	# (the play itself tells the defense who is being read), nothing a
	# defender runs asks what was called.
	var asks := ["g.play", "PlayData", "run_aim_x", "reads_run", ".guided", "play_action", "pass_look", "g.runner", "g.reader", "is_run_context", "protect_point", "shows_wide"]
	var option_rules := ["_play_option", "fooled", "_other_man", "_has_pitch", "_option_step"]
	var lined_up := ["_pick_up"]      # asks where the receivers lined up, which anybody can see
	var src := FileAccess.get_file_as_string("res://scripts/ai/defender.gd")
	var parts := src.split("\nfunc ")
	_ok(parts.size() > 25, "the defender's source can be read, function by function (%d)" % parts.size())
	var found := {}
	for i in range(1, parts.size()):
		var body: String = parts[i]
		var fn := body.substr(0, body.find("("))
		found[fn] = true
		if fn in option_rules:
			continue
		for word: String in asks:
			if word == "g.play" and fn in lined_up:
				_ok(body.count("g.play") == 1 and body.contains("g.play.positions"), "%s asks the play only where the receivers lined up" % fn)
				continue
			_ok(not body.contains(word), "%s never asks for %s" % [fn, word])
	for fn: String in option_rules + lined_up:
		_ok(found.has(fn), "there is a function %s to leave out" % fn)
	_ok(not (parts[0] as String).contains("g.play"), "and nothing before the first of them does")
	for fn: String in ["_trails", "_sets_edge", "_run_delay"]:
		_ok(not found.has(fn), "%s is gone" % fn)
	var steer := FileAccess.get_file_as_string("res://scripts/ai/fit_steer.gd")
	_ok(steer.length() > 1000, "the fits' source can be read")
	for word: String in asks + ["g.carrier", "g.kept", "g.phase", "option"]:
		_ok(not steer.contains(word), "playing a fit never asks for %s" % word)
	var keys_src := FileAccess.get_file_as_string("res://scripts/ai/run_keys.gd")
	for word: String in [".play", "carrier", "guided", "play_action"]:
		_ok(not keys_src.contains(word), "nor do the keys (%s)" % word)
	var match_src := FileAccess.get_file_as_string("res://scripts/game/match.gd")
	var brief := match_src.substr(match_src.find("func _make_def_brain"))
	brief = brief.substr(0, brief.find("\nfunc ", 10))
	_ok(brief.length() > 200 and not brief.contains("play.play_action") and not brief.contains("play.kind") and not brief.contains("bite_until"), "and a defender is not told at the snap whether to bite")

	# By watching them. One run is filmed, then shown again to the same
	# defense from the same snap while the match is told it was some other
	# play: an unguided one, a pass, a play fake, a run the other way.
	var g := _match(4300)
	for d: DefPlayData in [DefensePlaybook.cover_3(), _call_by_id("4_3_base.cover_2"), _call_by_id("4_3_base.cover_1_man")]:
		for id: String in ["power", "outside_zone"]:
			var run := _keys_run(id, 1)
			var film: Array = []
			_fit_watch(g, 4301, run, d, func() -> void: film.append(_film_tick(g)), 1.5)
			var as_it_was := _puppets(g, 4301, run, d, film)
			var moved := 0.0
			for i in g.defense.size():
				moved += as_it_was[as_it_was.size() - g.defense.size() + i].distance_to(g.defense[i].start_pos)
			_ok(film.size() > 60 and moved > 15.0, "%s against %s is filmed and the defense plays it again (%d ticks, %.0f yds moved)" % [id, d.id, film.size(), moved])
			_ok(_puppets(g, 4301, run, d, film) == as_it_was, "shown the same film twice it plays it the same way twice")
			var told := run.copy()
			told.guided = not run.guided
			told.name = "Something Else"
			told.id = "singleback.something_else"
			_ok(_puppets(g, 4301, run, d, film, told) == as_it_was, "told the run was not drawn up man by man, it plays it the same")
			told = run.copy()
			told.kind = "pass"
			told.play_action = true
			told.pass_look = true
			told.aim_x = -run.aim_x
			told.carrier = "X"
			_ok(told.kind != run.kind and told.aim_x != run.aim_x, "the play can be called something it is not")
			_ok(_puppets(g, 4301, run, d, film, told) == as_it_was, "and told it was a play fake going the other way, it still plays what it sees")
	g.queue_free()


## The defender on `side` of the ball (1 the offense's right) whose fit is the
## force there, or null.
func _force_man(g: FootballMatch, side: int) -> Player:
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b != null and RunFits.kind_of(b.fit) == RunFits.Kind.FORCE and FitSteer.my_side(d, b, g) == side:
			return d
	return null


## True once a run has crossed the line on this play.
func _crossed(g: FootballMatch) -> bool:
	return g.phase == FootballMatch.Phase.CARRIER and g.carrier != null and g.carrier.is_offense and g.carrier.position.z < g.los_z


func test_force_turns_it_back() -> void:
	var g := _match(4400)
	var c2 := _call_by_id("4_3_base.cover_2")
	var snaps := 8
	var kept := 0
	var inside := 0
	var seen := 0
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var at := {"man": null, "crossed": 0.0, "least": 99.0, "done": false}
		_fit_watch(g, 4401 + s, _keys_run("toss", side), c2, func() -> void:
			if at["man"] == null:
				at["man"] = _force_man(g, side)
			var d: Player = at["man"]
			var c := g.carrier
			if d == null or c == null or at["done"]:
				return
			if _crossed(g):
				at["done"] = true
				at["crossed"] = (d.position.x - c.position.x) * side
			elif _mind(g, d.role).belief == DefenderBrain.Belief.RUN:
				at["least"] = minf(at["least"], (d.position.x - c.position.x) * side), 4.0)
		if at["man"] != null and at["done"]:
			seen += 1
			kept += int(at["least"] > 0.0)
			inside += int(at["crossed"] > 0.0)
	_ok(seen >= snaps - 3, "a toss against Cover 2 has a force man on the side it goes to, and mostly gets to the line (%d of %d)" % [seen, snaps])
	_ok(kept == seen, "he is never inside the ball while it is still behind the line (%d of %d)" % [kept, seen])
	_ok(inside == seen, "so it comes across the line inside him, where the others are (%d of %d)" % [inside, seen])
	g.queue_free()


func test_cutback_player() -> void:
	# Quarters: the safety on the side a run leaves has the cutback.
	var g := _match(4500)
	var c4 := _call_by_id("4_3_base.cover_4")
	var snaps := 8
	var played := 0
	var behind := 0
	var came := 0
	var long := 0
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var who := "FS" if side == 1 else "SS"       # the one on the other side from the run
		var at := {"cut": false, "least": 99.0, "deepest": 0.0, "depth": 99.0, "over": 0.0, "since": -1.0}
		_fit_watch(g, 4501 + s, _keys_run("outside_zone", side), c4, func() -> void:
			var d: Player = g.def_by_role[who]
			var b := _mind(g, who)
			var c := g.carrier
			if c == null:
				return
			var depth := g.los_z - d.position.z
			at["deepest"] = maxf(at["deepest"], depth)
			if b.belief == DefenderBrain.Belief.RUN and b.belief_side == side and b.run_state != DefenderBrain.RunState.READ:
				at["cut"] = true
				if at["since"] < 0.0:
					at["since"] = g.time
				if not _crossed(g):
					at["least"] = minf(at["least"], (c.position.x - d.position.x) * side)
				at["depth"] = minf(at["depth"], depth)
				at["over"] = maxf(at["over"], (d.position.x - d.start_pos.x) * side), 4.0)
		_ok(int(_mind(g, who).fit.get("away", 0)) == RunFits.Kind.CUTBACK and FitSteer.my_side(g.def_by_role[who], _mind(g, who), g) == -side, "%s is the cutback man on a run to %d" % [who, side])
		played += int(at["cut"])
		behind += int(at["cut"] and at["least"] > 0.0)
		# A play that is over inside a second of his seeing it gives a man
		# fifteen yards deep no time to show anything.
		if at["cut"] and g.time >= at["since"] + 1.0:
			long += 1
			came += int(at["depth"] < at["deepest"] - 1.0 and at["over"] > 0.0)
	_ok(played >= snaps - 1, "the safety away from an outside zone plays the cutback (%d of %d)" % [played, snaps])
	_ok(behind == played, "he is never ahead of the ball while it is behind the line, so a cut back runs into him (%d of %d)" % [behind, played])
	_ok(long >= 3 and came >= long - 1, "and he stops giving ground and comes down and across behind it (%d of the %d plays that lasted)" % [came, long])
	g.queue_free()


func test_bcr_holds_boot() -> void:
	# The end on the side a run fake goes away from: the quarterback may be
	# coming back round him with it.
	var g := _match(4600)
	var c3 := DefensePlaybook.cover_3()
	var held := 0
	var readers := 0
	var bit := 0
	var backs := 0
	for s in 12:
		var p := _play_named(g, "PA Boot" if s % 2 == 0 else "PA Naked")
		if (s / 2) % 2 == 1:
			p = p.mirrored()
		var at := {"role": "", "in": 0.0, "thrown": false}
		_fit_watch(g, 4601 + s, p, c3, func() -> void:
			# Once the ball is thrown he is after whoever catches it.
			at["thrown"] = at["thrown"] or g.ball.state == Ball.S.PASS or g.pass_caught
			if at["thrown"]:
				return
			for role: String in ["DE1", "DE2"]:
				var d: Player = g.def_by_role[role]
				var b := _mind(g, role)
				var side := FitSteer.my_side(d, b, g)
				if b.belief == DefenderBrain.Belief.RUN and b.belief_side == -side and int(b.fit.get("away", 0)) == RunFits.Kind.BCR:
					at["role"] = role
					at["in"] = maxf(at["in"], (d.start_pos.x - d.position.x) * side), 1.6)
		if at["role"] == "":
			continue
		if _mind(g, at["role"]).trusts_back:
			backs += 1
			bit += int(at["in"] > 0.75)
		else:
			readers += 1
			held += int(at["in"] <= 1.0)
	_ok(readers >= 3 and held == readers, "an end who goes by the line stays home when the run goes away: boot, counter, reverse (%d of %d)" % [held, readers])
	_ok(readers + backs >= 8, "the end away from a run fake sees it go away (%d of 12)" % (readers + backs))
	_ok(backs == 0 or bit <= backs, "one who goes by the back may chase it down the line (%d of %d did)" % [bit, backs])
	_near(FitSteer.bcr_hold(g.def_by_role["DE1"]), 0.35 + (99 - (g.def_by_role["DE1"] as Player).data.play_recognition) * 0.006, "and how long he holds once he has seen who has it goes by how well he reads plays")
	g.queue_free()


func test_alley_fill() -> void:
	# Cover 3: the safety in the middle comes down inside the force.
	var g := _match(4700)
	var c3 := DefensePlaybook.cover_3()
	var snaps := 8
	var came := 0
	var inside := 0
	var waited := 0
	var long := 0
	var started := 0
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var at := {"first": -1.0, "seen": -1.0, "depth": 99.0, "deepest": 0.0, "in": null}
		_fit_watch(g, 4701 + s, _keys_run("toss", side), c3, func() -> void:
			var d: Player = g.def_by_role["FS"]
			var b := _mind(g, "FS")
			if at["first"] < 0.0 and b.run_state != DefenderBrain.RunState.READ:
				at["first"] = g.time
				at["seen"] = g.time if b.runner != null else -1.0
			at["depth"] = minf(at["depth"], g.los_z - d.position.z)
			at["deepest"] = maxf(at["deepest"], g.los_z - d.position.z)
			# Where he fills is where he is while the ball is still behind
			# the line: once it is across he is chasing it wherever it goes.
			var force := _force_man(g, side)
			if force != null and b.run_state != DefenderBrain.RunState.READ and (not _crossed(g) or at["in"] == null):
				at["in"] = (force.position.x - d.position.x) * side > 0.0, 5.0)
		_ok(RunFits.kind_of(_mind(g, "FS").fit) == RunFits.Kind.ALLEY, "the free safety has the alley")
		# A play that is over inside a second of his seeing it gives him no time.
		if at["first"] >= 0.0 and g.time >= at["first"] + 1.0:
			long += 1
			came += int(at["depth"] < at["deepest"] - 3.0)
		inside += int(at["in"] == true)
		started += int(at["first"] >= 0.0)
		waited += int(at["first"] >= 0.0 and at["seen"] >= 0.0)
	_ok(started >= snaps - 1 and long >= 3 and came == long, "he comes down on a toss (%d of %d set off, and %d of the %d plays that lasted brought him three yards down)" % [started, snaps, came, long])
	_ok(waited == started, "but not before he has seen who has the ball: he has nobody's block to go by (%d of %d)" % [waited, started])
	_ok(inside >= snaps - 1, "and he fills inside the force man, not outside him (%d)" % inside)
	g.queue_free()


func test_gap_men_hold_their_gaps() -> void:
	var g := _match(4800)
	var tot := {"worst": 0.0, "who": "", "men": 0, "far": 0, "closing": 0}
	for d: DefPlayData in [_call_by_id("4_3_base.cover_2"), _call_by_id("4_3_over.cover_3")]:
		for s in 10:
			var side := 1 if s % 2 == 0 else -1
			var touched := {}
			var at := {"done": false}
			_fit_watch(g, 4801 + s, _keys_run("inside_zone", side), d, func() -> void:
				for dp: Player in g.defense:
					if dp.engaged_with != null:
						touched[dp] = true
				if at["done"] or g.run_declared_at < 0.0 or not (g.time >= g.run_declared_at + 0.5 or _crossed(g)):
					return
				at["done"] = true
				for dp: Player in g.defense:
					var b := dp.brain as DefenderBrain
					if touched.has(dp) or RunFits.kind_of(b.fit) != RunFits.Kind.GAP or b.belief != DefenderBrain.Belief.RUN:
						continue
					if b.run_state == DefenderBrain.RunState.PURSUE or b.run_state == DefenderBrain.RunState.READ:
						continue        # he has gone for the ball, which is at the line
					var mine := FitSteer.my_side(dp, b, g)
					if not dp.down and b.belief_side != 0 and mine != b.belief_side:
						continue        # a linebacker from the backside scrapes: see test_scrape_and_fill
					var gx := g.keys.gap_x_now(int(b.fit["gap"]))
					var off := absf(dp.position.x - gx)
					if absf(dp.start_pos.x - gx) > 2.0:
						# He lined up well away from it: all that can be asked is
						# that he is on his way.
						tot["far"] += 1
						tot["closing"] += int(off < absf(dp.start_pos.x - gx) - 0.5)
						continue
					tot["men"] += 1
					if off > tot["worst"]:
						tot["worst"] = off
						tot["who"] = "%s %s seed %d" % [dp.role, d.id, 4801 + s], 3.0)
	_ok(tot["men"] >= 2 and tot["men"] + tot["far"] >= 6, "men with a gap and nobody on them are found still playing it as the ball gets to the line (%d near it, %d who started a long way off)" % [tot["men"], tot["far"]])
	_ok(tot["worst"] <= 1.25, "and each is within a yard or so of where his gap now is (%.2f at worst, %s)" % [tot["worst"], tot["who"]])
	_ok(tot["closing"] == tot["far"], "a man who lined up a long way from his gap is on his way to it (%d of %d)" % [tot["closing"], tot["far"]])
	g.queue_free()


func test_scrape_and_fill() -> void:
	var g := _match(4900)
	var c2 := _call_by_id("4_3_base.cover_2")
	var snaps := 8
	var n := {"past": 0, "scraped": 0, "back": 0, "filled": 0, "front": 0}
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var at := {"done": false}
		_fit_watch(g, 4901 + s, _keys_run("outside_zone", side), c2, func() -> void:
			if at["done"] or not _crossed(g):
				return
			at["done"] = true
			for role: String in ["WLB", "MLB", "SLB"]:
				var d: Player = g.def_by_role[role]
				var b := _mind(g, role)
				if b.belief != DefenderBrain.Belief.RUN or b.belief_side == 0:
					continue
				var flow := b.belief_side
				if FitSteer.my_side(d, b, g) == flow:
					n["front"] += 1
					n["filled"] += int((g.los_z - d.position.z) < (g.los_z - d.start_pos.z) - 0.5)
				else:
					n["back"] += 1
					n["scraped"] += int((d.position.x - d.start_pos.x) * flow > 1.0)
					n["past"] += int((d.position.x - g.carrier.position.x) * flow > 0.0), 4.0)
	_ok(n["front"] >= snaps - 2 and n["filled"] >= n["front"] - 1, "linebackers on the side a run comes to fill downhill (%d of %d)" % [n["filled"], n["front"]])
	_ok(n["back"] >= snaps / 2 and n["scraped"] * 3 >= n["back"] * 2, "the one on the side it leaves scrapes over the top after it (%d of %d)" % [n["scraped"], n["back"]])
	_ok(n["past"] == 0, "and never gets ahead of the ball, so a cut back is his (%d did)" % n["past"])
	g.queue_free()


func test_pullers_are_met() -> void:
	var g := _match(5000)
	var over := _call_by_id("4_3_over.cover_3")
	var right := {"spill": 0, "box": 0}
	var met := {"spill": 0, "box": 0}
	var followed := 0
	var readers := 0
	for s in 12:
		var side := 1 if s % 2 == 0 else -1
		var done := {}
		var lb := {}
		_fit_watch(g, 5001 + s, _keys_run("counter" if s < 8 else "power", side), over, func() -> void:
			var now := g.keys.now()
			for dp: Player in g.defense:
				var b := dp.brain as DefenderBrain
				if not dp.down and int(b.fit.get("cls", -1)) == RunFits.Cls.BOX and not b.trusts_back and b.belief == DefenderBrain.Belief.RUN and now.pull_side == side and b.runner == null:
					lb[dp.role] = b.belief_side == side or lb.get(dp.role, false)
				if done.has(dp) or not g.keys.kicked(dp, now) or RunFits.kind_of(b.fit) != RunFits.Kind.GAP:
					continue
				var o := g.keys.man(now.block_by[g.keys.def_index(dp)])
				if o == null:
					continue
				done[dp] = true
				var take := RunFits.take_of(b.fit)
				var inside := signi(int(signf(g.ball_x - o.position.x)))
				var sh := FitSteer.shoulder(dp, b, g, now, o)
				if take == RunFits.Take.SPILL:
					met["spill"] += 1
					right["spill"] += int(sh == inside)
				elif take == RunFits.Take.BOX:
					met["box"] += 1
					right["box"] += int(inside != 0 and sh == -inside), 2.0)
		for role: String in lb:
			readers += 1
			followed += int(lb[role])
	_ok(met["spill"] >= 6 and right["spill"] == met["spill"], "a man told to spill takes a puller on with his inside half, so the run has to bounce (%d of %d)" % [right["spill"], met["spill"]])
	_ok(met["box"] >= 2 and right["box"] == met["box"], "one told to box takes the outside half and turns it back in (%d of %d)" % [right["box"], met["box"]])
	_ok(readers >= 6 and followed == readers, "and a linebacker who goes by the line goes with the pulling guard (%d of %d)" % [followed, readers])
	g.queue_free()


func test_pursuit_angle() -> void:
	var g := _match(5100)
	_again(g, 5101, _keys_run("outside_zone", 1), _call_by_id("4_3_base.cover_2"))
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	var d: Player = g.def_by_role["WLB"]
	var b := _mind(g, "WLB")
	var c: Player = g.runner
	c.position = Vector3(g.ball_x + 2.0, 0.0, g.los_z + 2.0)
	c.vel = Vector3(7.0, 0.0, -2.0)
	b.belief_side = 1
	# Level with the runner along the line already, and a long way off.
	d.position = Vector3(c.position.x - 0.5, 0.0, g.los_z - 8.0)
	b.chasing = null
	b.chase(d, c, g, false)
	var free_x := d.want_vel.x
	b.chasing = null
	b.chase(d, c, g, true)
	_ok(free_x > 1.0 and d.want_vel.x == 0.0 and d.want_vel.z > 1.0, "a man coming from the backside comes up to the ball but does not get ahead of it along the line (%.1f across, where another man would go %.1f)" % [d.want_vel.x, free_x])
	_ok(b.run_state == DefenderBrain.RunState.PURSUE, "he is in pursuit")
	d.position = Vector3(c.position.x - DefenderBrain.TRAIL_BACK - 2.0, 0.0, g.los_z - 8.0)
	b.chasing = null
	b.chase(d, c, g, true)
	_ok(d.want_vel.x > 1.0, "further back than that he closes on him (%.1f)" % d.want_vel.x)
	d.position = Vector3(c.position.x + 1.0, 0.0, c.position.z - 2.5)
	b.chasing = null
	b.chase(d, c, g, true)
	b.chasing = null
	var near_x := d.want_vel.x
	b.chase(d, c, g, false)
	_ok(near_x == d.want_vel.x, "and inside %.0f yards he just goes and gets him" % DefenderBrain.TRAIL_NEAR)
	g.queue_free()


func test_option_still_works() -> void:
	var g := _match(5200)
	var c3 := DefensePlaybook.cover_3()
	var read := _play_by_id("shotgun.zone_read")
	var keyed := 0
	var fitted := 0
	var swapped := 0
	var traded := 0
	var crashes := 0
	var sat := 0
	var sits := 0
	for s in 16:
		var at := {"fit": false, "in": 0.0, "who": null}
		_fit_watch(g, 5201 + s, read.mirrored() if s % 2 == 1 else read, c3, func() -> void:
			var r := g.reader
			if r == null:
				return
			at["who"] = r
			var b := r.brain as DefenderBrain
			if g.option_open() and g.time > 0.05:
				at["fit"] = at["fit"] or b.run_state != DefenderBrain.RunState.READ
				at["in"] = maxf(at["in"], absf(r.position.x - r.start_pos.x)), 1.2)
		var r: Player = at["who"]
		if r == null:
			continue
		var b := r.brain as DefenderBrain
		keyed += int(b.option_key)
		fitted += int(at["fit"])
		var with := 0
		var readers := 0
		var mine := int(b.fit.get("gap", b.gap))
		for d: Player in g.defense:
			var db := d.brain as DefenderBrain
			if db.exchange:
				with += 1
				_ok(d != r and not d.down and signf(d.start_pos.x - g.ball_x) == signf(r.start_pos.x - g.ball_x) and absf(db.exchange_x - r.start_pos.x) < 0.01, "the man who has the quarterback for a crashing end is a linebacker on his side (%s for %s)" % [d.role, r.role])
				_ok(not db.trusts_back, "and one who reads the line in front of him, so he sees the end go (%s)" % d.role)
			var gap := int(db.fit.get("gap", 0))
			if d != r and not d.down and db.kind != DefenderBrain.Kind.RUSH and int(db.fit.get("cls", -1)) == RunFits.Cls.BOX and RunFits.kind_of(db.fit) == RunFits.Kind.GAP and gap != 0 and signi(gap) == signi(mine) and not db.trusts_back:
				readers += 1
		if b.plays_qb:
			sits += 1
			sat += int(with == 0)
		else:
			crashes += 1
			swapped += int(with == mini(readers, 1))
			traded += with
	_ok(keyed == 16 and fitted == 0, "the man a read option leaves alone plays the option and not his run fit while it is open (%d read, %d of them fitting)" % [keyed, fitted])
	_ok(crashes >= 2 and swapped == crashes and traded >= crashes / 2, "when he is going for the back, a linebacker on his side who reads the line has the quarterback in his place, and when they all go by the back nobody has (%d of %d right, %d traded)" % [swapped, crashes, traded])
	_ok(sits >= 2 and sat == sits, "and when he sits on the quarterback nobody needs to (%d of %d)" % [sat, sits])
	# The pitch: the force man on the side it is going to has the pitch man.
	var speed := _play_by_id("shotgun.speed_option")
	var n := {"has": 0, "wrong": 0, "seen": 0}
	for s in 8:
		var p := speed.mirrored() if s % 2 == 1 else speed
		var at := {"n": 0}
		_fit_watch(g, 5251 + s, p, c3, func() -> void:
			if at["n"] > 0 or g.time < 0.6 or g.phase == FootballMatch.Phase.DEAD:
				return
			at["n"] = 1
			var pitch: Player = g.off_by_role[g.play.option["pitch"]]
			var way := 1 if pitch.position.x > g.qb.position.x else -1
			n["seen"] += 1
			for d: Player in g.defense:
				var db := d.brain as DefenderBrain
				var force := RunFits.kind_of(db.fit) == RunFits.Kind.FORCE or int(db.fit.get("then", 0)) == RunFits.Kind.FORCE
				var mine := db._has_pitch(d, g)
				if mine:
					n["has"] += 1
				if mine and not (force and FitSteer.my_side(d, db, g) == (db.belief_side if db.belief_side != 0 else way)):
					n["wrong"] += 1, 1.0)
	_ok(n["seen"] == 8 and n["has"] >= 6 and n["wrong"] == 0, "on a pitch play the pitch man belongs to the force on that side, and to nobody else (%d snaps, %d men, %d wrong)" % [n["seen"], n["has"], n["wrong"]])
	g.queue_free()


func test_fits_survive_flip_and_motion() -> void:
	var g := _match(5300)
	var sound: Array = [_call_by_id("4_3_base.cover_2"), _call_by_id("4_3_over.cover_3"), _call_by_id("4_3_over.sam_fire_zone")]
	for d: DefPlayData in sound:
		_call(g, _keys_run("inside_zone", 1), d)
		var rev := g.fit_rev
		_ok(rev > 0 and g.run_fits.size() == 11 and _open(g) == 0, "%s lines up with every gap somebody's (%s)" % [d.id, _fit_notes(g)])
		_ok(_fits_are_live(g), "and every defender has been given his fit")
		_ok(g.flip_play() and g.fit_rev > rev, "flipping the play fits the defense again")
		_ok(_open(g) == 0 and _fits_are_live(g), "with every gap still somebody's (%s)" % _fit_notes(g))
		rev = g.fit_rev
		_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		_ok(g.state == FootballMatch.State.LIVE and g.fit_rev > rev and _open(g) == 0 and _fits_are_live(g), "and they are fitted once more as the ball is snapped (%s)" % _fit_notes(g))
	# A man in motion: the defense that answers him is fitted to where he ends up.
	var trips := _across("Shotgun", "Y", -13.0)
	for d: DefPlayData in [_call_by_id("4_3_base.cover_4"), _call_by_id("4_3_base.cover_1_man")]:
		_call(g, trips, d)
		var rev := g.fit_rev
		var before := var_to_str(g.run_fits)
		var revs := {}
		_run(g, 12.0, func() -> bool:
			revs[g.fit_rev] = true
			return g.state == FootballMatch.State.LIVE)
		_ok(g.state == FootballMatch.State.LIVE and revs.size() >= 3, "%s is fitted again when a man goes in motion, and again at the snap (%d times)" % [d.id, revs.size() - 1])
		_ok(var_to_str(g.run_fits) != before, "the fits are not what they were before he went")
		_ok(_open(g) == 0 and _fits_are_live(g), "and no gap is lost (%s)" % _fit_notes(g))
		var spots := {}
		for role: String in g.def_by_role:
			var pl: Player = g.def_by_role[role]
			spots[role] = Vector2(pl.position.x - g.ball_x, g.los_z - pl.position.z)
		_ok(_same_job(RunFits.assign(spots, g.def_play.assign, g.play.positions, g.def_play.fits), g.run_fits), "they are the fits for where everybody now stands")
	g.queue_free()


func _open(g: FootballMatch) -> int:
	var n := 0
	for w: Dictionary in g.fit_warnings:
		n += int(w.get("type", "") == "open")
	return n


func _fit_notes(g: FootballMatch) -> String:
	var out := PackedStringArray()
	for w: Dictionary in g.fit_warnings:
		out.append("%s %d" % [w.get("type", ""), w.get("gap", 0)])
	return ", ".join(out)


func _fits_are_live(g: FootballMatch) -> bool:
	for role: String in g.def_by_role:
		var b := (g.def_by_role[role] as Player).brain as DefenderBrain
		if b == null or not g.run_fits.has(role) or not _same_job(b.fit, g.run_fits[role]):
			return false
	return true


func test_fit_telemetry() -> void:
	var g := _match(5400)
	var c2 := _call_by_id("4_3_base.cover_2")
	var c3 := DefensePlaybook.cover_3()
	var holes := 0
	var fooled := {"run": 0, "fake": 0, "pass": 0}
	for s in 8:
		var side := 1 if s % 2 == 0 else -1
		var at := {"x": 0.0, "done": false, "owners": [], "near": false}
		_fit_watch(g, 5401 + s, _keys_run("inside_zone", side), c2 if s < 4 else c3, func() -> void:
			if at["done"] or not _crossed(g):
				return
			at["done"] = true
			at["x"] = g.carrier.position.x, 10.0)
		var r := g.last_result
		_ok(r.open_gaps == _open(g) and r.fooled >= 0 and r.fooled <= 11, "a run writes down how many gaps nobody had and how many men read it wrong (%d, %d)" % [r.open_gaps, r.fooled])
		fooled["run"] += r.fooled
		if at["done"]:
			holes += 1
			_ok(r.hole_gap != 0 and absf(g.keys.gap_x_now(r.hole_gap) - at["x"]) < 3.0, "the gap it came through is the one nearest where it crossed (%d)" % r.hole_gap)
			var owner: Player = g.def_by_role.get(r.hole_owner)
			if owner != null:
				var f := (owner.brain as DefenderBrain).fit
				_ok(int(f.get("gap", 0)) == r.hole_gap or int(f.get("gap2", 0)) == r.hole_gap, "and the man named as its owner had that gap (%s)" % r.hole_owner)
			else:
				_ok(r.hole_owner == "" and not r.hole_filled, "a gap with no owner is not filled")
			_ok(r.unblocked_l2 >= 0 and r.unblocked_l2 <= 5, "and the linebackers and safeties nobody blocked are counted (%d)" % r.unblocked_l2)
		if r.tackler != "":
			var b := (g.def_by_role[r.tackler] as Player).brain as DefenderBrain
			_ok(r.tackler_fit == RunFits.kind_name(RunFits.kind_of(b.fit)) and r.tackler_fit != "", "the tackler's fit is written down (%s, %s)" % [r.tackler, r.tackler_fit])
	_ok(holes >= 6, "most runs get to the line (%d of 8)" % holes)
	for s in 6:
		_fit_watch(g, 5451 + s, _play_named(g, "PA Post"), c3, func() -> void: pass, 10.0)
		_ok(g.last_result.fake and g.last_result.hole_gap == 0, "a play fake is marked as one, and has no hole")
		fooled["fake"] += g.last_result.fooled
		_fit_watch(g, 5451 + s, _play_by_id("singleback.curl_flat"), c3, func() -> void: pass, 10.0)
		_ok(not g.last_result.fake, "a plain pass is not")
		fooled["pass"] += maxi(g.last_result.fooled, 0)
	_ok(fooled["fake"] >= 6 * 2 and fooled["fake"] > fooled["pass"] * 3 + 6, "a play fake has far more defenders wrong %.1f seconds in than a plain pass (%d against %d over 6 snaps)" % [FootballMatch.FOOLED_AT, fooled["fake"], fooled["pass"]])
	_ok(fooled["run"] <= 8 * 3, "and an ordinary run has few (%d over 8)" % fooled["run"])
	# The report adds them up.
	var report: Dictionary = SimReport.build(g.play_log)
	_ok(report["runs"]["overall"].has("pct_hole_filled") and report["runs"]["overall"]["holes"] == holes, "the report counts the runs that reached a hole (%d)" % report["runs"]["overall"]["holes"])
	_ok(not (report["runs"]["tackles"]["by_fit"] as Dictionary).is_empty(), "the tackles by the tackler's fit")
	_ok(report["fooled"].has("play_action") and report["fooled"].has("handoff") and report["fooled"]["play_action"]["per_play"] > report["fooled"]["pass"]["per_play"], "and the defenders fooled a play, by the kind of play")
	# Writing it down changes nothing.
	var gains: Array = []
	for tally: bool in [true, false]:
		_again(g, 5490, _keys_run("power", 1), c2)
		_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		if not tally:
			g._tally = null
		_run(g, 12.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
		gains.append("%.4f %.4f %d" % [g.last_result.gain, g.time, g.rng.state])
	_ok(gains[0] == gains[1], "a play goes the same whether or not it is being written down (%s, %s)" % [gains[0], gains[1]])
	g.queue_free()


func test_a_person_plays_his_own_fit() -> void:
	# A person takes the middle linebacker and runs him away from the play.
	# The computer leaves him alone, and the other ten still fit the run.
	var g := _match(5600)
	var c2 := _call_by_id("4_3_base.cover_2")
	var me := Scripted.new()
	me.manual = true
	var snaps := 6
	var tot := {"left": 0, "his": 0, "others": 0, "back": 0.0}
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var at := {"taken": false, "read": true, "fit": {}, "z": 0.0}
		_fit_watch(g, 5601 + s, _keys_run("inside_zone", side), c2, func() -> void:
			var mlb: Player = g.def_by_role["MLB"]
			if not at["taken"]:
				at["taken"] = true
				at["z"] = mlb.position.z
				g.def_input = me
				g.chaser = mlb
				me.mv = Vector2(0.0, 1.0)        # straight back, away from the line
			var b := mlb.brain as DefenderBrain
			if g.chaser == mlb and (b.run_state != DefenderBrain.RunState.READ or b.belief != DefenderBrain.Belief.READ):
				at["read"] = false
			if g.chaser == mlb and g.chaser_manual:
				tot["back"] = maxf(tot["back"], at["z"] - mlb.position.z)
			for d: Player in g.defense:
				var db := d.brain as DefenderBrain
				if d != mlb and RunFits.kind_of(db.fit) == RunFits.Kind.GAP and db.belief == DefenderBrain.Belief.RUN and db.run_state != DefenderBrain.RunState.READ:
					at["fit"][d.role] = true, 8.0)
		g.def_input = null
		me.mv = Vector2.ZERO
		_ok(RunFits.kind_of(_mind(g, "MLB").fit) == RunFits.Kind.GAP, "snap %d: the man he took had a gap of his own" % s)
		tot["left"] += int(at["read"])
		tot["others"] += int((at["fit"] as Dictionary).size() >= 4)
	_ok(tot["left"] == snaps, "the computer plays no part of a fit for the man a person is steering (%d of %d)" % [tot["left"], snaps])
	_ok(tot["back"] > 3.0, "he goes where the stick sends him, here %.1f yards back off the line" % tot["back"])
	_ok(tot["others"] == snaps, "and the others with gaps still play theirs (%d of %d)" % [tot["others"], snaps])
	g.queue_free()


# ---- Blocks: leverage, double teams, zone rules, the runner's lane ----

## Inside Zone lined up against Cover 3 and snapped, with the right guard's
## hands put on the tackle over him. Nothing has moved yet.
func _block_set(g: FootballMatch, seed_value: int) -> void:
	_again(g, seed_value, _play_named(g, "Inside Zone"), DefensePlaybook.cover_3())
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	BlockSystem._engage(g.off_by_role["RG"], g.def_by_role["DT2"], true, g)


## Seconds the tackle is held when he stands `off` yards to the offense's
## right of the guard blocking him, wanting the side `want` (-1, 0 or 1), with
## everybody held where he is: only the block goes on. `runner` puts a man
## with the ball that far from the tackle, as seen from him; `seconds` when he
## never gets off.
func _held_for(g: FootballMatch, off: float, want: int, runner: Variant = null, seconds: float = 6.0) -> float:
	var d: Player = g.def_by_role["DT2"]
	var b: Player = g.off_by_role["RG"]
	var at := Vector3(g.ball_x + 1.4, 0.0, g.los_z - 0.5)
	for o: Player in g.offense:
		if o != b:
			o.block_target = null
	if d.engaged_with != b:
		b.act = Player.Act.FREE
		b.stun_t = 0.0
		b.block_cd = 0.0
		BlockSystem._engage(b, d, true, g)
	d.shed_time = 2.0
	d.shed_prog = 0.0
	(d.brain as DefenderBrain).lev_side = want
	g.carrier = null
	g.phase = FootballMatch.Phase.MESH
	if runner != null:
		g.carrier = g.rb
		g.phase = FootballMatch.Phase.CARRIER
	var place := func() -> void:
		d.position = at + Vector3(off, 0.0, 0.0)
		b.position = at + Vector3(0.0, 0.0, 0.86)
		if runner != null:
			g.rb.position = d.position + (runner as Vector3)
	place.call()
	var t := 0.0
	while t < seconds and d.engaged_with == b:
		place.call()
		BlockSystem.update(g, 1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func test_shed_side() -> void:
	var g := _match(6100)
	g.trace = true
	_block_set(g, 6101)
	var d: Player = g.def_by_role["DT2"]
	var b: Player = g.off_by_role["RG"]
	# The rule: where he stands next to his blocker, against the side he wants.
	d.position = b.position + Vector3(BlockSystem.LEV_FULL, 0.0, -0.8)
	_near(BlockSystem.lev(d, b, 1), 1.0, "a man this far to one side of his blocker has that side")
	_near(BlockSystem.lev(d, b, -1), -1.0, "and is walled off from the other")
	_near(BlockSystem.lev(d, b, 0), 0.0, "a man who wants neither side has neither")
	d.position = b.position + Vector3(BlockSystem.LEV_FULL * 0.5, 0.0, -0.8)
	_near(BlockSystem.lev(d, b, 1), 0.5, "half way there he has half of it")
	_near(BlockSystem.lev_rate(1.0), BlockSystem.LEV_QUICK, "with the side he wants he gets off quicker")
	_near(BlockSystem.lev_rate(-1.0), BlockSystem.LEV_SLOW, "walled off he is slower")
	_near(BlockSystem.lev_rate(0.0), 1.0, "and square on him it is as it was")
	_ok(BlockSystem.LEV_SLOW < 1.0 and BlockSystem.LEV_QUICK > 1.0, "the two are either side of one")

	# The same block, the same luck, three ways.
	var his := _held_for(g, BlockSystem.LEV_FULL, 1)
	_ok(g.events.size() > 0 and g.events[g.events.size() - 1].contains("DT2 sheds RG to the offense's right"), "he comes off the block to the side he was on (%s)" % [g.events[g.events.size() - 1] if g.events.size() > 0 else ""])
	_near(d.eng_lev, 0.0, "and his leverage goes with the block")
	var even := _held_for(g, BlockSystem.LEV_FULL, 0)
	var wrong := _held_for(g, BlockSystem.LEV_FULL, -1)
	_ok(g.events[g.events.size() - 1].contains("DT2 sheds RG to the offense's right"), "a man walled off from his gap still comes off on the side he is on, which is the wrong one")
	_ok(his < even - 0.1 and even < wrong - 0.5, "the man who has his side gets off first and the man who is pinned last (%.2f, %.2f, %.2f s)" % [his, even, wrong])
	_near(wrong / his, BlockSystem.LEV_QUICK / BlockSystem.LEV_SLOW, "by as much as the rule says", 0.1)
	var left := _held_for(g, -BlockSystem.LEV_FULL, -1)
	_ok(g.events[g.events.size() - 1].contains("DT2 sheds RG to the offense's left"), "and on the other side of him it is the other way about")
	_near(left, his, "the same either way", 0.03)

	# The ball next to him only helps when it is on his side of the block.
	var open := _held_for(g, BlockSystem.LEV_FULL, 0, Vector3(1.2, 0.0, 0.3))
	var across := _held_for(g, BlockSystem.LEV_FULL, 0, Vector3(-1.0, 0.0, 1.7))
	_held_for(g, BlockSystem.LEV_FULL, 0, Vector3(-1.0, 0.0, 1.7), 0.0)
	_ok(BlockSystem.ball_side(d, g.rb) == false, "a runner behind his blocker is not on his side of the block")
	_held_for(g, BlockSystem.LEV_FULL, 0, Vector3(1.2, 0.0, 0.3), 0.0)
	_ok(BlockSystem.ball_side(d, g.rb), "and one out to the side he stands on is")
	_ok(open < even * 0.6, "with the runner coming by on his side he throws the blocker off (%.2f s against %.2f)" % [open, even])
	_near(across, even, "with the blocker between them the ball being close is no help", 0.03)
	var by := _held_for(g, BlockSystem.LEV_FULL, 0, Vector3(0.5, 0.0, -BlockSystem.BALL_PAST - 0.5))
	_ok(by < open, "and once it is by him he is off quickest of all (%.2f s)" % by)
	g.queue_free()

	# Played: of the men who get off a block on a run, more had the side
	# their fit wanted than were walled off from it.
	var g2 := _match(6110)
	g2.trace = true
	var n := {"right": 0, "wrong": 0}
	for s in 16:
		var lev := {}
		var seen := {"n": 0}
		_fit_watch(g2, 6111 + s, _keys_run("inside_zone" if s % 2 == 0 else "outside_zone", 1 if (s / 2) % 2 == 0 else -1), DefensePlaybook.cover_3() if s < 8 else _call_by_id("4_3_over.cover_3"), func() -> void:
			while seen["n"] < g2.events.size():
				var e: String = g2.events[seen["n"]]
				seen["n"] += 1
				if not e.contains(" sheds "):
					continue
				var who := e.get_slice(" sheds ", 0).get_slice(" ", 1)
				if lev.has(who) and absf(lev[who]) > 0.2:
					n["right" if lev[who] > 0.0 else "wrong"] += 1
			for dp: Player in g2.defense:
				if dp.engaged_with != null and dp.eng_run:
					lev[dp.role] = dp.eng_lev, 6.0)
	_ok(n["right"] + n["wrong"] >= 12, "men get off blocks in these runs (%d)" % (n["right"] + n["wrong"]))
	_ok(n["right"] > n["wrong"], "and more of them with the side their fit wanted than without it (%d against %d)" % [n["right"], n["wrong"]])
	g2.queue_free()


func test_anchor() -> void:
	var d0 := Player.new()
	d0.data = PlayerData.new()
	d0.data.strength = 90
	d0.data.block_shed = 60
	_near(BlockSystem.anchor(d0), 90 * BlockSystem.ANCHOR_STRENGTH + 60 * (1.0 - BlockSystem.ANCHOR_STRENGTH), "holding his ground against two is mostly strength, and the rest his hands")
	_ok(BlockSystem.ANCHOR_STRENGTH > 0.5 and BlockSystem.ANCHOR_HOLD < 1.0, "strength is the larger part, and digging in is worth something")
	d0.free()

	# Two men on him, everything held still: how hard they move him.
	var g := _match(6200)
	_block_set(g, 6201)
	var d: Player = g.def_by_role["DT2"]
	var rt: Player = g.off_by_role["RT"]
	var mind := d.brain as DefenderBrain
	var push := {}
	for strength: int in [60, 90]:
		for dug: bool in [false, true]:
			d.data.strength = strength
			rt.position = d.position + Vector3(0.6, 0.0, 0.6)
			d.helper = rt
			rt.engaged_with = d
			mind.anchors = dug
			mind.lev_side = 0
			d.shed_prog = 0.0
			BlockSystem.update(g, 1.0 / 60.0)
			push[[strength, dug]] = d.eng_push.length()
	_ok(push[[90, false]] < push[[60, false]] - 0.2, "two blockers move a strong man less than a weak one (%.2f against %.2f yards a second)" % [push[[90, false]], push[[60, false]]])
	_near(push[[90, true]], push[[90, false]] * BlockSystem.ANCHOR_HOLD, "and less again while he digs in")
	_near(push[[60, true]], push[[60, false]] * BlockSystem.ANCHOR_HOLD, "whoever he is")
	_ok(d.eng_speed < 0.8, "a man with two on him is going nowhere himself (%.2f)" % d.eng_speed)
	g.queue_free()

	# Played: the same double team on the same snaps, on a tackle of 60
	# strength and of 90.
	var both := _run_with("Singleback", "RT", RunBlocks.job("double", -1), 4)
	both.assign["RG"] = RunBlocks.job("drive")
	both.assign["C"] = RunBlocks.job("climb")
	var weak := _moved_back(both, "DT2", 12, 60)
	var strong := _moved_back(both, "DT2", 12, 90)
	_ok(strong < weak - 0.15, "a 90-strength tackle holds his ground against a double team better than a 60 (moved %.2f yards off the ball against %.2f)" % [strong, weak])


func test_unguided_runs_block_by_rule() -> void:
	var g := _match(6300)
	var calls: Array[DefPlayData] = [DefensePlaybook.cover_3(), DefensePlaybook.cover_2(), _call_by_id("4_3_over.cover_3"), _call_by_id("under_front.cover_3")]
	var snaps := 16
	var ruled := 0
	var climbed := 0
	var accounted := 0
	var line_left := 0
	var unsure := 0
	for s in snaps:
		var p := _play_named(g, "Inside Zone")
		if s % 2 == 1:
			p = p.mirrored()
		_again(g, 6301 + s, p, calls[(s / 2) % calls.size()])
		_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		var side := 1 if g.play.aim_x >= 0.0 else -1
		# The rule, read off the men as they stand: a lineman with a defender
		# on the line over him or on his play-side shoulder blocks that man; one
		# with nobody there helps the next man up and goes on to a linebacker,
		# or goes straight to one.
		var up: Array[Player] = []
		var blockers := 0
		var by_rule := true
		for o: Player in g.offense:
			var ob := o.brain as Blocker
			if ob == null or ob.mode != Blocker.Mode.RUN or ob.job.is_empty():
				continue
			blockers += 1
			if o.role not in FC.OL_ROLES:
				continue
			var block: String = ob.job["block"]
			var over := false
			for d: Player in g.defense:
				var off := (d.position.x - o.position.x) * side
				if g.los_z - d.position.z <= RunScheme.LINE_DEPTH and off > -RunScheme.COVERED_IN and off < 0.9:
					over = true
			by_rule = by_rule and block in ["zone", "combo", "climb"] and (block == "zone" or not over)
			if block != "zone":
				up.append(o)
		ruled += int(by_rule and blockers >= 5)
		# The first linebacker to the side the play goes, and the men in the box.
		var backer: Player = null
		var box: Array[Player] = []
		for d: Player in g.defense:
			var depth := g.los_z - d.position.z
			if absf(d.position.x - g.ball_x) > RunScheme.BOX_X * 0.7 or depth > 6.0:
				continue
			box.append(d)
			if depth > RunScheme.LINE_DEPTH and (backer == null or absf(d.position.x - g.ball_x - g.play.aim_x) < absf(backer.position.x - g.ball_x - g.play.aim_x)):
				backer = d
		var gone_for := {}
		var met := {"backer": false}
		_run(g, 12.0, func() -> bool:
			for o: Player in g.offense:
				for d: Player in [o.block_target, o.engaged_with]:
					if d != null:
						gone_for[d] = true
						if d == backer and o in up:
							met["backer"] = true
			return g.state != FootballMatch.State.LIVE)
		if backer == null:
			unsure += 1
		climbed += int(met["backer"])
		var left := 0
		for d: Player in box:
			if not gone_for.has(d):
				left += 1
				line_left += int(d.down)
		accounted += int(left <= maxi(1, box.size() - blockers))
	_ok(ruled == snaps, "every lineman on an inside zone the playbook's own way blocks by the rule: the man on him, or up to a linebacker (%d of %d)" % [ruled, snaps])
	_ok(unsure == 0 and climbed >= snaps - 4, "a lineman with nobody on him goes for the first linebacker to the side of the play (%d of %d)" % [climbed, snaps])
	_ok(line_left == 0, "nobody on the defensive line is left alone (%d)" % line_left)
	_ok(accounted >= snaps - 2, "and nobody else in the box is, bar the one the offense has no man for (%d of %d)" % [accounted, snaps])
	g.queue_free()

	# A toss the playbook's own way pulls the men its scheme pulls.
	var g2 := _match(6320)
	var pulls := 0
	for s in 4:
		var p := _play_named(g2, "Outside Toss")
		if s % 2 == 1:
			p = p.mirrored()
		_again(g2, 6321 + s, p, DefensePlaybook.cover_3())
		_run(g2, 10.0, func() -> bool: return g2.state == FootballMatch.State.LIVE)
		var any := false
		for o: Player in g2.offense:
			var ob := o.brain as Blocker
			if ob != null and ob.job.get("block", "") == "pull":
				any = true
				_ok(int(ob.job["gap"]) == RunBlocks.OUTSIDE * (1 if g2.play.aim_x >= 0.0 else -1), "%s pulls round the end the toss goes to" % o.role)
		pulls += int(any)
	_ok(pulls == 4, "somebody pulls on every toss (%d of 4)" % pulls)
	g2.queue_free()


## Tosses to both sides against `call`: for each, what the corner on that side
## did. Returns how many snaps, on how many he was off his receiver's block
## (or never held) by a second after the ball crossed the line, how many
## tackles he tried, and how many he made.
func _corner_on_the_edge(call: DefPlayData, snaps: int, seed_value: int) -> Dictionary:
	var g := _match(seed_value)
	g.trace = true
	var out := {"snaps": 0, "free": 0, "tried": 0, "made": 0, "held": 0.0}
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		var at := {"cross": -1.0, "free": false, "held": 0.0}
		var corner: Player = null
		_fit_watch(g, seed_value + 1 + s, _keys_run("toss", side), call, func() -> void:
			var cb: Player = null
			for d: Player in g.defense:
				if d.home_role in ["CB1", "CB2"] and (d.start_pos.x - g.ball_x) * side > 0.0:
					cb = d
			if cb == null:
				return
			if cb.engaged_with != null:
				at["held"] += 1.0 / 60.0
			if at["cross"] < 0.0 and _crossed(g):
				at["cross"] = g.time
			if at["cross"] >= 0.0 and g.time <= at["cross"] + 1.0 and cb.engaged_with == null:
				at["free"] = true, 8.0)
		for d: Player in g.defense:
			if d.home_role in ["CB1", "CB2"] and (d.start_pos.x - g.ball_x) * side > 0.0:
				corner = d
		if corner == null or at["cross"] < 0.0:
			continue
		out["snaps"] += 1
		out["free"] += int(at["free"])
		out["held"] += at["held"]
		for e: String in g.events:
			if e.contains(" %s tackle attempt " % corner.role):
				out["tried"] += 1
		out["made"] += int(g.last_result != null and g.last_result.tackler == corner.role)
	g.queue_free()
	return out


func test_corner_can_tackle_on_the_edge() -> void:
	# The rule: a receiver cannot hold a block the way a lineman can.
	_ok(BlockSystem.STALK_HOLD < BlockSystem.RUN_HOLD * 0.6, "a receiver's block out wide lasts well under what a lineman's does (%.1f s against %.1f for even men)" % [BlockSystem.STALK_HOLD, BlockSystem.RUN_HOLD])
	var c2 := _corner_on_the_edge(_call_by_id("4_3_base.cover_2"), 16, 6400)
	var c3 := _corner_on_the_edge(DefensePlaybook.cover_3(), 16, 6450)
	var snaps: int = c2["snaps"] + c3["snaps"]
	var free: int = c2["free"] + c3["free"]
	var tried: int = c2["tried"] + c3["tried"]
	var made: int = c2["made"] + c3["made"]
	_ok(snaps >= 16, "tosses get to the line against both (%d of 32)" % snaps)
	_ok(free >= snaps * 0.6, "the corner on that side is off his receiver, or was never held, within a second of the ball crossing the line (%d of %d)" % [free, snaps])
	_ok(tried >= 4 and made >= 2, "and he gets his hands on the runner out there (%d tackles tried, %d made, in %d tosses)" % [tried, made, snaps])


## The back's choice of lane, looked at on one inside zone at the moment he
## gets the ball: what it costs him to leave the lane the play was drawn up
## for, what a defender in a lane does to it, and that it goes by where the
## defenders are and not by what they have been told.
func test_lane_choice_reads_the_defense() -> void:
	var c := Player.new()
	c.data = PlayerData.new()
	c.data.awareness = 50
	var plain := BotInput.cut_margin(c)
	c.data.awareness = 75
	var good := BotInput.cut_margin(c)
	c.data.awareness = 99
	var best := BotInput.cut_margin(c)
	c.free()
	_ok(plain > good and good > best and best >= BotInput.CUT_LEAST, "the better a back sees the field the less another lane has to beat his own by (%.2f, %.2f and %.2f seconds at 50, 75 and 99)" % [plain, good, best])

	var g := _match(6500)
	var bot := g.input as BotInput
	_again(g, 6501, _keys_run("inside_zone", 1), _call_by_id("4_3_over.cover_3"))
	_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
	_run(g, 5.0, func() -> bool: return g.state != FootballMatch.State.LIVE or g.carrier == g.rb)
	_ok(g.state == FootballMatch.State.LIVE and g.carrier == g.rb, "the back gets the ball")
	if g.carrier != g.rb:
		g.queue_free()
		return
	var rb := g.rb
	var all := BotInput.lanes(g)
	var design := BotInput.design_lane(g)
	var at := all.find(design)
	_ok(at >= 2 and at < all.size() - 2, "inside zone is drawn up for a lane with two more either side of it (%d of %d)" % [at, all.size()])
	bot._lane = 0
	var own := bot._pick_lane(g, rb)
	_ok(absi(all.find(own) - at) <= BotInput.LANE_REACH, "he looks no further than %d lanes from it (he is on %d, drawn up for %d)" % [BotInput.LANE_REACH, own, design])

	# What they have been told is nothing to him.
	var before := {}
	for gap: int in all:
		before[gap] = BotInput.lane_score(g, rb, gap)
	var fits := {}
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b != null:
			fits[d] = b.fit
			b.fit = {}
	var same := true
	for gap: int in all:
		same = same and is_equal_approx(BotInput.lane_score(g, rb, gap), before[gap])
	_ok(same, "every lane looks the same to him with the defense told nothing")
	for d: Player in fits:
		(d.brain as DefenderBrain).fit = fits[d]

	# A man standing free in a lane two over closes it.
	var far: int = all[at - 2]
	var free: Player = null
	for d: Player in g.defense:
		if d.act == Player.Act.FREE and d.engaged_with == null and not BlockSystem.on_line(d) and (free == null or d.position.z > free.position.z):
			free = d
	_ok(free != null, "somebody off the line is free")
	if free != null:
		var was := free.position
		free.position = Vector3(g.keys.gap_x_now(far), 0.0, g.los_z - BotInput.LANE_DEPTH)
		var shut := BotInput.lane_score(g, rb, far)
		free.position = was
		_ok(shut < before[far] - 0.3, "a free man standing in a lane makes it a worse one (%.2f against %.2f with him where he was)" % [shut, before[far]])

	# A man being blocked in a lane is in the way too.
	var held: Player = null
	for d: Player in g.defense:
		if d.act == Player.Act.FREE and d.engaged_with != null and absf(d.position.z - g.los_z) < 2.0 and absf(d.position.x - g.keys.gap_x_now(design)) >= BotInput.LANE_NEAR and (held == null or absf(d.position.x - g.keys.gap_x_now(design)) < absf(held.position.x - g.keys.gap_x_now(design))):
			held = d
	_ok(held != null, "a man on the line is being blocked outside the lane the run is drawn up for")
	if held != null:
		var was := held.position
		held.position.x = g.keys.gap_x_now(design)
		var jammed := BotInput.lane_score(g, rb, design)
		var better := false
		for gap: int in all:
			better = better or (gap != design and absi(all.find(gap) - at) <= BotInput.LANE_REACH and BotInput.lane_score(g, rb, gap) > jammed + BotInput.cut_margin(rb))
		bot._lane = 0
		var then := bot._pick_lane(g, rb)
		held.position = was
		_near(before[design] - jammed, BotInput.LANE_BODY, "a blocked man standing square in the lane costs it %.1f" % BotInput.LANE_BODY, 0.05)
		_ok((then != design) == better, "and he leaves it exactly when another lane within reach then beats it by his margin (he goes to %d from %d)" % [then, design])
	g.queue_free()



## A run that crosses the line this far outside the end has bounced out to the
## force man.
const BOUNCED := 2.0



## Counter to each side against the Over front, with the men on the line on
## that side told how to take on a blocker who comes round for them (a
## RunFits.Take). For the last of them, whom the guard comes round for, on
## each snap: whether he met him, which half he met him with, and where the
## ball crossed the line from where he then stood (out is past him, away
## from the middle).
func _kick_out(take: int, snaps: int, seed_value: int) -> Dictionary:
	var g := _match(seed_value)
	g.trace = true
	var over := _call_by_id("4_3_over.cover_3")
	var out := {"kicked": 0, "met": 0, "inside": 0, "crossed": 0, "out": 0, "off": 0.0}
	for s in snaps:
		var side := 1 if s % 2 == 0 else -1
		_again(g, seed_value + 1 + s, _keys_run("counter", side), over)
		_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
		# The last man on the line on that side is the one the guard comes for.
		var end: Player = null
		for d: Player in g.defense:
			var b := d.brain as DefenderBrain
			if b != null and BlockSystem.on_line(d) and RunFits.kind_of(b.fit) == RunFits.Kind.GAP and FitSteer.my_side(d, b, g) == side:
				b.fit = b.fit.duplicate()
				b.fit["take"] = take
				b.trusts_back = false       # he goes by the line, so he sees the guard pull
				if end == null or (d.position.x - end.position.x) * side > 0.0:
					end = d
		var at := {"man": end, "x": NAN, "kicked": false}
		_run(g, 40.0, func() -> bool:
			if g.state != FootballMatch.State.LIVE:
				return true
			at["kicked"] = at["kicked"] or (end != null and g.keys.kicked(end))
			if is_nan(at["x"]) and end != null and _crossed(g):
				at["x"] = (g.carrier.position.x - end.position.x) * side
			return false)
		if end == null or not at["kicked"]:
			continue
		out["kicked"] += 1
		for e: String in g.events:
			if e.contains(" %s meets " % end.role):
				# The first man to get to him is the one who came round for him.
				out["met"] += 1
				out["inside"] += int(e.contains("spills"))
				break
		if not is_nan(at["x"]):
			out["crossed"] += 1
			out["out"] += int(at["x"] > BOUNCED)
			out["off"] += at["x"]
	g.queue_free()
	return out


func test_spill_and_box() -> void:
	var spill := _kick_out(RunFits.Take.SPILL, 16, 6600)
	var box := _kick_out(RunFits.Take.BOX, 16, 6600)
	_ok(spill["kicked"] >= 12 and box["kicked"] >= 12, "the counter sends a guard round for the last man on the line (%d and %d of 16)" % [spill["kicked"], box["kicked"]])
	_ok(spill["met"] >= 6 and spill["inside"] >= spill["met"] - 1, "told to spill, he meets him with his inside half (%d of %d)" % [spill["inside"], spill["met"]])
	_ok(box["met"] >= 6 and box["inside"] <= 1, "told to box, with his outside half (%d of %d inside)" % [box["inside"], box["met"]])
	_ok(spill["crossed"] >= 6 and box["crossed"] >= 6, "the ball gets to the line either way (%d and %d)" % [spill["crossed"], box["crossed"]])
	var spilled: float = float(spill["out"]) / maxf(spill["crossed"], 1)
	var boxed: float = float(box["out"]) / maxf(box["crossed"], 1)
	_ok(spilled > boxed + 0.25 and box["out"] <= 1, "spilled, the run bounces out wide of him to the force; boxed, it is turned back inside (%d of %d against %d of %d cross %.0f yards or more outside him)" % [spill["out"], spill["crossed"], box["out"], box["crossed"], BOUNCED])
	_ok(spill["off"] / maxf(spill["crossed"], 1) > box["off"] / maxf(box["crossed"], 1) + 1.0, "and crosses the line further out from him (%.1f yards outside him against %.1f)" % [spill["off"] / maxf(spill["crossed"], 1), box["off"] / maxf(box["crossed"], 1)])


## What a small sample of the computer's runs has to stay inside: yards a
## carry (no carry counting for more than twenty), the middle carry, how many
## in a hundred lose yards or make none, how many make ten or more, and the
## share of the tackles the front seven has to make and the safeties may.
## Each is a good deal wider than what the game is tuned to, so that only a
## change that breaks the run game or the run defense trips it.
const RUN_MEAN := [3.2, 5.8]
const RUN_MEDIAN := [1.5, 4.5]
const RUN_LOST := [6.0, 30.0]
const RUN_LONG := [3.0, 22.0]
const RUN_FRONT := 0.45
const RUN_DEEP := 0.45


## The computer's own runs against its own base calls, both ways, from one
## seed: the gains of every snap that ended up a run, by the kind of run.
func _run_sample(seed_value: int, rounds: int) -> Dictionary:
	var g := _match(seed_value)
	var names := ["Inside Zone", "Outside Toss", "Zone Read", "Power Read", "Speed Option", "RPO Slant"]
	var calls: Array[DefPlayData] = [DefensePlaybook.cover_3(), _call_by_id("4_3_base.cover_2"), _call_by_id("4_3_base.cover_1_man"), _call_by_id("4_3_base.cover_4")]
	var out := {"gains": [], "by": {}, "tacklers": {}}
	var n := 0
	for r in rounds:
		for name: String in names:
			for c in calls.size():
				for way in 2:
					var p := _play_named(g, name)
					if way == 1:
						p = p.mirrored()
					n += 1
					_again(g, seed_value + n, p, calls[c])
					_run(g, 10.0, func() -> bool: return g.state == FootballMatch.State.LIVE)
					_run(g, 40.0, func() -> bool: return g.state != FootballMatch.State.LIVE)
					var res := g.last_result
					if res == null or res.run_type == "":
						continue
					out["gains"].append(res.gain)
					if not out["by"].has(res.run_type):
						out["by"][res.run_type] = []
					out["by"][res.run_type].append(res.gain)
					if res.tackler_pos != "":
						out["tacklers"][res.tackler_pos] = int(out["tacklers"].get(res.tackler_pos, 0)) + 1
	g.queue_free()
	return out


func test_run_bands_hold() -> void:
	var runs := _run_sample(6800, 2)
	var gains: Array = runs["gains"]
	var sorted := gains.duplicate()
	sorted.sort()
	var n := gains.size()
	_ok(n >= 80, "the sample is big enough to say anything (%d carries of 96 snaps)" % n)
	if n == 0:
		return
	var mean := _mean_gain(gains)
	var median: float = sorted[n / 2]
	var lost := 100.0 * _stops(gains, 0.0) / n
	var long := 100.0 * (n - _stops(gains, 9.999)) / n
	_ok(mean >= RUN_MEAN[0] and mean <= RUN_MEAN[1], "the computer's runs against its own base calls make %.1f to %.1f yards a carry (%.2f)" % [RUN_MEAN[0], RUN_MEAN[1], mean])
	_ok(median >= RUN_MEDIAN[0] and median <= RUN_MEDIAN[1], "the middle carry of them makes %.1f to %.1f (%.2f)" % [RUN_MEDIAN[0], RUN_MEDIAN[1], median])
	_ok(lost >= RUN_LOST[0] and lost <= RUN_LOST[1], "%.0f to %.0f in a hundred are stopped for nothing or a loss (%.1f)" % [RUN_LOST[0], RUN_LOST[1], lost])
	_ok(long >= RUN_LONG[0] and long <= RUN_LONG[1], "and %.0f to %.0f in a hundred go for ten yards or more (%.1f)" % [RUN_LONG[0], RUN_LONG[1], long])
	var tk: Dictionary = runs["tacklers"]
	var all := 0
	for k: String in tk:
		all += int(tk[k])
	var front := int(tk.get("LB", 0)) + int(tk.get("DL", 0))
	_ok(all > 0 and front >= all * RUN_FRONT, "the linebackers and the line make at least %.0f in a hundred of the tackles (%d of %d)" % [RUN_FRONT * 100.0, front, all])
	_ok(all > 0 and int(tk.get("S", 0)) <= all * RUN_DEEP, "and the safeties no more than %.0f (%d of %d)" % [RUN_DEEP * 100.0, int(tk.get("S", 0)), all])


# ------------------------------------------------------- the skills trainer

## A drill with a bot at the controls, lined up for its first rep.
func _drill(id: String, variant: int, level: int, reps: int, react: float = 0.25, idle: bool = false, fooled: float = 0.0) -> DrillMatch:
	var g := DrillMatch.new()
	g.visual = false
	g.manual_step = true
	g.rng.seed = 77
	g.drill = DrillCatalog.make(id, variant, level)
	g.drill.reps = reps
	var bot := DrillBot.new(react, idle)
	bot.fooled = fooled
	bot.rng.seed = 5
	g.you = bot
	root.add_child(g)
	g.setup()
	g.post_time = 0.0
	return g


func _play_set(g: DrillMatch) -> void:
	for i in g.drill.reps * 1500:
		g.step(1.0 / 60.0)
		if g.state == FootballMatch.State.GAME_OVER:
			return


## Reps won out of `reps`.
func _drill_wins(id: String, variant: int, level: int, reps: int, react: float = 0.25, idle: bool = false) -> int:
	var g := _drill(id, variant, level, reps, react, idle)
	_play_set(g)
	_ok(g.reps.size() == reps and g.state == FootballMatch.State.GAME_OVER, "%s: every rep of the set came to an end (%d of %d)" % [g.drill.key(), g.reps.size(), reps])
	_ok(g.reps.all(func(r: DrillRep) -> bool: return r.title != "" and r.points >= 0 and r.points <= 100), "%s: every rep says how it came out, for 0 to 100 points" % g.drill.key())
	var n := g.wins()
	g.free()
	return n


func test_drills_are_won_and_lost() -> void:
	_ok(DrillCatalog.all().size() == 12, "there are twelve drills")
	var ids := {}
	for d: Drill in DrillCatalog.all():
		ids[d.id] = d.title
	_ok(ids.size() == 12 and ids.get("pass_protection") == "Pass Protection" and ids.get("jump_ball") == "Dogfight" and not ids.has("dog_fight"), "each with an id of its own; the old Dog fight is Pass Protection, and Dogfight is another drill")
	for d: Drill in DrillCatalog.all():
		for v in d.variants.size():
			var won := 0
			for level in 3:
				won += _drill_wins(d.id, v, level, 12, 0.4)
			_ok(won > 0, "%s as the %s can be won (%d of 36)" % [d.title, d.variants[v]["name"], won])
			_ok(won < 36, "and lost")
			var nothing := _drill_wins(d.id, v, 1, 12, 0.4, true)
			_ok(nothing <= 6, "%s as the %s is not won by doing nothing (%d of 12)" % [d.title, d.variants[v]["name"], nothing])


## The same hands do worse at the hardest level than at the easiest.
func test_drill_levels_matter() -> void:
	for d: Drill in DrillCatalog.all():
		for v in d.variants.size():
			if d.id == "pass_defense":
				# Half points for a tackle: it is the score that tells.
				var a := _drill(d.id, v, 0, 30, 0.5)
				var b := _drill(d.id, v, 2, 30, 0.5)
				_play_set(a)
				_play_set(b)
				_ok(b.score() < a.score() * 0.6, "%s as the %s: Rookie is worth more than All-Pro (%d and %d points)" % [d.title, d.variants[v]["name"], a.score(), b.score()])
				a.queue_free()
				b.queue_free()
				continue
			var easy := _drill_wins(d.id, v, 0, 30, 0.5)
			var hard := _drill_wins(d.id, v, 2, 30, 0.5)
			_ok(hard <= easy - 4, "%s as the %s: Rookie is won more often than All-Pro (%d and %d of 30)" % [d.title, d.variants[v]["name"], easy, hard])


func test_drill_sets() -> void:
	var g := _drill("oklahoma", 1, 0, 3)
	var bot := g.you
	g.you = InputProvider.new()
	g.def_input = g.you
	for i in 300:
		g.step(1.0 / 60.0)
	_ok(g.state == FootballMatch.State.PRE_SNAP and not g.begun, "the first rep waits until somebody starts it")
	g.you = bot
	g.def_input = bot
	for i in 600:
		g.step(1.0 / 60.0)
		if g.reps.size() == 1 and g.state == FootballMatch.State.LIVE:
			break
	_ok(g.reps.size() == 1 and g.state == FootballMatch.State.LIVE, "the second rep starts by itself on the computer's count")
	g.restart()
	_ok(g.reps.is_empty() and g.score() == 0 and g.state == FootballMatch.State.PRE_SNAP and not g.begun, "starting again in the middle of a rep goes back to the first at once")
	_play_set(g)
	_ok(g.reps.size() == 3 and g.state == FootballMatch.State.GAME_OVER, "and the set can then be played out")
	var sum := 0
	for r: DrillRep in g.reps:
		sum += r.points
	_ok(g.score() == sum, "its score is the points of its reps")
	_ok(is_nan(g.average("nothing")) and not is_nan(g.average("yards")), "averages are only given for what was measured")
	g.free()
	var a := DrillMatch.squads()
	var b := DrillMatch.squads()
	_ok(a[1].roster["CB1"].to_dict() == b[1].roster["CB1"].to_dict(), "it is always the same men, so that bests can be compared")


func test_drill_leaves_ratings_alone() -> void:
	for id: String in ["oklahoma", "pocket", "pass_defense"]:
		var g := _drill(id, 0, 0, 2)
		var was: Array = []
		for t: TeamData in g.teams:
			for role: String in t.roster:
				was.append(t.roster[role].to_dict())
		_play_set(g)
		var now: Array = []
		for t: TeamData in g.teams:
			for role: String in t.roster:
				now.append(t.roster[role].to_dict())
		_ok(was == now, "%s: the level changes how good a man is for the drill, not his ratings" % id)
		g.free()


## His head can lie; his shoulders only ever turn to the man he will throw to.
func test_break_drill_looks() -> void:
	for level in 3:
		var g := _drill("db_break", 0, level, 12, 0.2)
		var d: DbBreakDrill = g.drill
		var fakes := 0
		var pumps := 0
		var square := true
		var turned := true
		var ringed := false
		var on_spot := true
		var checked := 0
		var marked := true
		var last_look := Vector2(-1.0, 0.0)
		var right_man := true
		for i in 12 * 1500:
			g.step(1.0 / 60.0)
			if g.state == FootballMatch.State.GAME_OVER:
				break
			if g.state != FootballMatch.State.LIVE:
				continue
			var up := d.props(g).map(func(x: Dictionary) -> String: return x["kind"])
			ringed = ringed or up.has("ring")
			marked = marked and up.has("spot") == (d.look_at == INF)
			if g.phase == FootballMatch.Phase.QB:
				var kind: int = d.looking(g)[1]
				if kind == DbBreakDrill.Look.REAL:
					if g.time < d.look_at + 0.03:
						on_spot = on_spot and g.me.position.z <= d.spot.z + DbBreakDrill.AT_SPOT + 0.15
						checked += 1
						continue         # he turns on the next tick
					var side := signf((g.receivers[d.target] as Player).position.x)
					turned = turned and absf(g.qb.look_body) >= 0.4 and (absf(g.qb.look_body) > 0.8) == (d.target == 0 or d.target == 3) and signf(g.qb.look_body) == signf(g.qb.look_yaw) and signf(g.qb.look_yaw) == -side
				else:
					square = square and g.qb.look_body == 0.0
					if kind != DbBreakDrill.Look.AHEAD and last_look.x != float(d.looks.find(d.looking(g))):
						last_look.x = float(d.looks.find(d.looking(g)))
						fakes += 1
						pumps += 1 if kind == DbBreakDrill.Look.PUMP else 0
			elif g.ball.state == Ball.S.PASS and g.ball.target != null:
				right_man = right_man and g.ball.target == g.receivers[d.target]
		_ok(turned, "level %d: on the real look his head and shoulders both turn to that side" % level)
		_ok(on_spot and checked >= 12, "level %d: he turns once the person is on the spot, and not before" % level)
		_ok(marked, "level %d: the spot is marked until then" % level)
		_ok(square, "level %d: his shoulders stay square until then" % level)
		_ok(right_man, "level %d: and that is who he throws to" % level)
		_ok((fakes > 0) == (level > 0), "level %d: %d fakes" % [level, fakes])
		_ok(level == 2 or pumps == 0, "pump fakes are kept for All-Pro")
		_ok(ringed == (level == 0), "level %d: the ground %s who it is" % [level, "shows" if level == 0 else "does not show"])
		g.free()


func test_break_drill_going_early() -> void:
	var idle := _drill("db_break", 0, 0, 4, 0.2, true)
	_play_set(idle)
	_ok(idle.reps.all(func(r: DrillRep) -> bool: return not r.won and r.points == 0 and r.title == "NEVER GOT THERE"), "the quarterback turns to nobody until the person has got to the spot")
	idle.free()
	var keen := _drill("db_break", 0, 0, 6, -0.3)
	_play_set(keen)
	_ok(keen.reps.all(func(r: DrillRep) -> bool: return r.early and not r.won), "breaking before the spot does not count")
	keen.free()
	# Going for a fake is not the end of it: one who brings the stick round gets
	# there more often than not, and one who cuts straight back does not.
	var won := {}
	for rounds: bool in [true, false]:
		var biting := _drill("db_break", 0, 2, 25, 0.25, false, 1.0)
		(biting.you as DrillBot).rounds = rounds
		_play_set(biting)
		_ok(biting.reps.all(func(r: DrillRep) -> bool: return not r.early), "going for a fake does not end the rep")
		_ok(biting.reps.all(func(r: DrillRep) -> bool: return not r.won or r.points <= 75), "one that was won back is worth less than one that was won")
		if not rounds:
			_ok(biting.reps.any(func(r: DrillRep) -> bool: return not r.won and r.why.contains("cut straight back")), "somebody who cuts back is told what it cost him")
		won[rounds] = biting.wins()
		biting.free()
	_ok(won[true] >= 13 and won[false] <= 9, "bringing the stick round gets him there, cutting back does not (%d and %d of 25)" % [won[true], won[false]])
	var fair := _drill("db_break", 0, 2, 8, 0.2)
	_play_set(fair)
	_ok(fair.reps.all(func(r: DrillRep) -> bool: return absf(float(r.stats.get("reaction", -1.0)) - 0.2) < 0.1), "the time from the look to the break is measured")
	fair.free()


func test_drill_pass_choice() -> void:
	var g := _drill("qb_passing", 0, 1, 12, 0.1)
	_play_set(g)
	_ok(g.average("choice") > 80.0, "taking the pass that fits is marked as right (%.0f)" % g.average("choice"))
	g.free()
	var margins: Array[float] = [0.35, 0.1, -0.5]
	var values: Array[float] = [0.4, 0.3, -0.3]
	var r := {"margins": margins, "values": values, "best": 0, "dist": 15.0}
	_ok(PassRead.judge(r, FC.LOB) == PassRead.Verdict.RIGHT and PassRead.judge(r, FC.TOUCH) == PassRead.Verdict.FINE and PassRead.judge(r, FC.BULLET) == PassRead.Verdict.WRONG, "the best pass is right, one nearly as good is fine, the rest are wrong")
	_ok(PassRead.because(r, FC.BULLET).contains("lob goes over him"), "a pass that does not fit comes with the reason")


## Whoever is defending can look at the route for as long as he likes: the
## computer does not snap it until he has let go.
func test_drill_routes_before_the_snap() -> void:
	var g := _drill("pass_defense", 0, 1, 2)
	var bot := g.you
	_ok(not g.showing_routes(), "the route is not shown until it is asked for")
	var looking := LookingInput.new()
	g.begun = true
	g.you = looking
	g.def_input = looking
	for i in 600:
		g.step(1.0 / 60.0)
	_ok(g.showing_routes() and g.state == FootballMatch.State.PRE_SNAP, "with the button held it is shown, and the snap waits")
	var drawn: Array = g.play.assign.values().filter(func(a: Dictionary) -> bool: return a["type"] == "route" and a["points"].size() > 0)
	_ok(drawn.size() == 1, "and there is one to draw")
	g.you = bot
	g.def_input = bot
	for i in 60:
		g.step(1.0 / 60.0)
	_ok(g.state == FootballMatch.State.LIVE and not g.showing_routes(), "it is snapped soon after he lets go")
	g.free()
	for id: String in ["oklahoma", "pass_protection", "db_break", "defending_seams", "pursuit", "jump_ball"]:
		_ok(not DrillCatalog.make(id).has_routes(), "%s has no route to show" % id)


func test_pocket_holds_the_ball() -> void:
	for level in 3:
		var g := _drill("pocket", 0, level, 12, 0.2)
		var d: PocketDrill = g.drill
		var seen := {}
		var last := -1
		var changed := true
		var kept := true
		var thrown := 0
		var was := FootballMatch.State.GAME_OVER
		for i in 12 * 1500:
			if g.state == FootballMatch.State.PRE_SNAP and was != FootballMatch.State.PRE_SNAP:
				changed = changed and d.concept != last
				last = d.concept
				seen[last] = true
			was = g.state
			if g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.QB and g.time < PocketDrill.HOLD - 0.05:
				g.throw_to(d.open_man, 0.7, FC.TOUCH)         # he tries to all the time
				g.throw_away()
				kept = kept and g.phase == FootballMatch.Phase.QB
			g.step(1.0 / 60.0)
			if g.pass_thrown and g.state == FootballMatch.State.LIVE:
				thrown += 1
			if g.state == FootballMatch.State.GAME_OVER:
				break
		_ok(kept, "level %d: the ball cannot be thrown in the first three seconds" % level)
		_ok(thrown > 0, "level %d: and can after them" % level)
		_ok(changed and seen.size() >= 3, "level %d: the concept is never the same twice running (%d of them)" % [level, seen.size()])
		g.free()


func test_drill_catches_are_automatic() -> void:
	for id: String in ["qb_passing", "pocket"]:
		var g := _drill(id, 0, 0, 4)
		_ok(g.drill.auto_catch(), "%s leaves the catch to the receiver" % id)
		_play_set(g)
		g._call_catch(FC.CATCH_AGGRESSIVE)
		_ok(g.catch_style == FC.CATCH_NONE, "%s: no button calls for a catch" % id)
		g.free()
	var g := _drill("qb_passing", 0, 0, 30, 0.25)
	_play_set(g)
	var dropped := g.reps.filter(func(r: DrillRep) -> bool: return not r.won and float(r.stats.get("miss", 9.0)) < 1.0 and r.title == "INCOMPLETE" and not r.why.contains("a man on him"))
	_ok(dropped.is_empty(), "a good ball to a man with nobody on him is always caught")
	g.free()


func test_oklahoma_sizes() -> void:
	var widest := 0.0
	for n: Array in [[1, 1], [2, 1], [2, 2], [3, 3], [5, 5]]:
		var d: OklahomaDrill = DrillCatalog.make("oklahoma", 0, 0, n)
		_ok(d.half() > widest, "%d on %d has a wider lane than fewer men" % n)
		widest = d.half()
	_ok(DrillCatalog.make("oklahoma", 0, 0, [9, 0]).size_values() == [5, 1], "there are one to five of each")
	_ok(DrillCatalog.make("oklahoma").key() == "oklahoma/carrier/0" and DrillCatalog.make("oklahoma", 0, 0, [3, 2]).key() == "oklahoma/carrier/0/3v2", "every size keeps its own best")
	for v in 2:
		for n: Array in [[3, 3], [4, 2], [2, 4]]:
			var g := _drill("oklahoma", v, 1, 12)
			g.drill.set_sizes(n)
			g.restart()
			var d: OklahomaDrill = g.drill
			_ok(g.offense.size() == int(n[0]) + 1 and g.defense.size() == n[1], "%d blockers and a runner against %d" % n)
			var inside := true
			for i in 12 * 1500:
				g.step(1.0 / 60.0)
				if g.state == FootballMatch.State.LIVE:
					inside = inside and g.players.all(func(p: Player) -> bool: return absf(p.position.x) <= d.half())
				if g.state == FootballMatch.State.GAME_OVER:
					break
			_ok(inside and g.reps.size() == 12, "%d on %d: nobody leaves the lane, and every rep ends" % n)
			_ok(g.wins() > 0 or n[0] < n[1], "%d on %d as the %s can be won" % [n[0], n[1], d.side()["name"]])
			_ok(g.wins() < 12 or (v == 1 and n[1] > n[0]), "and lost")
			g.free()


## A receiver who catches it runs until he is tackled, for half the points, or
## scores, for none, and has something to celebrate.
func test_drill_after_the_catch() -> void:
	var tackled := 0
	var scored := 0
	for v in 2:
		var g := _drill("pass_defense", v, 1 + v, 30)
		var b := DrillBot.new(0.4)
		b.rng.seed = 9
		g.you = b
		var ok_half := true
		var ok_td := true
		var stayed_up := true
		var steps := 0
		while g.state != FootballMatch.State.GAME_OVER and steps < 40000:
			var was := g.reps.size()
			g.step(1.0 / 60.0)
			steps += 1
			if g.reps.size() == was:
				continue
			var r: DrillRep = g.reps.back()
			var c: Player = (g.drill as PassDefenseDrill)._recv(g)
			if r.half:
				tackled += 1
				ok_half = ok_half and r.points == 50 and not r.won and g.pass_caught and c.act == Player.Act.DOWN
			elif r.title == "TOUCHDOWN":
				scored += 1
				ok_td = ok_td and r.points == 0 and not r.won and c.celebrate and c.position.z <= -FC.GOAL_Z + 1.0
			elif g.pass_caught and not r.won:
				stayed_up = stayed_up and absf(c.position.x) > FC.HALF_WIDTH - 1.0
		_ok(ok_half, "a tackle after the catch is worth half and is not a win")
		_ok(ok_td, "one who is missed runs into the end zone and celebrates, and it is worth nothing")
		_ok(stayed_up, "a rep with a catch ends in no other way, but for one out of bounds")
		g.queue_free()
	_ok(tackled > 5 and scored > 5, "both happen (%d tackled, %d scored)" % [tackled, scored])


## A rusher who gets home takes the dummy down, in one of several ways, ends
## up back on his feet and only then celebrates.
func test_drill_dummy_tackles() -> void:
	var seen := {}
	for v in 2:
		var g := _drill("pass_protection", v, 0 if v == 0 else 2, 25)
		g.post_time = 2.4
		var d: PassProtectionDrill = g.drill
		var fell := true
		var waited := true
		var skipped := true
		var was: DummyTackle = null
		for i in 25 * 600:
			g.step(1.0 / 60.0)
			var t := d.tackle
			if was != null and t != was:
				skipped = skipped and was.over()      # the bot is on the button all the time
			was = t
			if t == null:
				continue
			seen[t.kind] = int(seen.get(t.kind, 0)) + int(t.over() and not seen.has(t))
			seen[t] = true
			var rusher: Player = g.def_by_role["DE1"]
			if t.over():
				fell = fell and absf(t.dummy().basis.y.y) < 0.05
			else:
				waited = waited and not rusher.celebrate and rusher.current_anim() == "sack_" + t.kind
			if g.state == FootballMatch.State.GAME_OVER:
				break
		_ok(fell, "the dummy ends up on the ground")
		_ok(waited, "he does nothing else until the tackle is done")
		_ok(skipped, "and a press does not cut it short")
		g.queue_free()
	_ok(DummyTackle.KINDS.all(func(k: String) -> bool: return seen.has(k)), "all five are seen in two sets")

	var straight := DummyTackle.odds(8.0, 0.0, 1.1)
	var across := DummyTackle.odds(3.0, 1.0, 1.1)
	_ok(straight["hit"] > across["hit"] and straight["dive"] > across["dive"], "flat out and straight at it, he hits it or dives")
	_ok(across["drag"] > straight["drag"] and across["chop"] > straight["chop"], "from the side he drags it down or chops at it")


## However good the break, a ball that is caught is worth nothing.
func test_drill_break_no_catch() -> void:
	var g := _drill("db_break", 0, 1, 1)
	var d: DbBreakDrill = g.drill
	d.reaction = 0.1
	d.closest = 0.2
	for how: String in ["complete", "tackle", "td", "oob"]:
		var r := d._result(g, how)
		_ok(not r.won and r.points == 0, "nothing for a receiver who catches it (%s)" % how)
	_ok(d._result(g, "incomplete").won and d._result(g, "interception").won, "but for being there when he does not, yes")
	g.queue_free()


## A press as the ring closes makes more of the ball. Holding the button from
## the throw on is worth exactly what it was before there was a ring.
func test_defender_timing() -> void:
	var g := _match(3)
	var cb: Player = g.def_by_role["CB1"]
	var picks := {}
	var swats := {}
	for grade: int in [CatchState.Grade.NONE, CatchState.Grade.EARLY, CatchState.Grade.GOOD, CatchState.Grade.PERFECT]:
		cb.ball_timing = grade
		for play: int in [FC.PLAY_INT, FC.PLAY_SWAT]:
			cb.ball_play = play
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var n := 0
			for i in 4000:
				n += int(CatchResolver.in_flight(cb, rng, true) != "")
			(picks if play == FC.PLAY_INT else swats)[grade] = n
	for t: Dictionary in [picks, swats]:
		_ok(t[CatchState.Grade.EARLY] == t[CatchState.Grade.NONE], "early is no worse than it was")
		_ok(t[CatchState.Grade.PERFECT] > t[CatchState.Grade.GOOD] and t[CatchState.Grade.GOOD] > t[CatchState.Grade.NONE], "a good press is better, a perfect one better still")
	g.queue_free()

	var me := Scripted.new()
	me.manual = true
	g = _game(14, null, me)
	me.call_def = g.user_def_plays[0]
	_live_pass(g)
	me.call_def = null
	for role: String in FC.DL_ROLES:
		g.def_by_role[role].brain = Brain.new()
	g.throw_to(0, 0.2)
	g.chaser = g.def_by_role["FS"]
	var fs := g.chaser
	_run(g, 5.0, func() -> bool: return CatchPlan.gets_to(fs, g.ball) < 0.3)
	_ok(fs.ball_timing == CatchState.Grade.NONE, "nothing is graded until he presses")
	me.on_ball = FC.PLAY_SWAT
	g.step(1.0 / 60.0)
	_ok(fs.ball_timing == CatchState.Grade.PERFECT, "a press with the ring in the green is perfect")
	me.on_ball = FC.PLAY_NONE
	g.step(1.0 / 60.0)
	me.on_ball = FC.PLAY_INT
	g.step(1.0 / 60.0)
	_ok(fs.ball_timing == CatchState.Grade.PERFECT, "and only the first press counts")
	g.queue_free()


class LookingInput extends InputProvider:
	func manual_defense() -> bool:
		return true
	func sprint_held() -> bool:
		return true


func test_drill_controls_have_names() -> void:
	for d: Drill in DrillCatalog.all():
		_ok(d.about != "" and d.reps > 0, "%s says what it is" % d.title)
		for v: Dictionary in d.variants:
			_ok(v["goal"] != "", "%s: the %s is told how to win" % [d.title, v["name"]])
			for row: Array in v["controls"]:
				_ok(Glyphs.NAMES.has(row[1]), "%s: '%s' has a button name on every device" % [d.title, row[0]])


## A stick thrown across stops him; one brought round does not.
func test_drill_momentum() -> void:
	var left := {}
	for how: String in ["round", "cut", "bend"]:
		var g := _drill("defending_seams", 0, 1, 1, 0.2, true)
		var p := g.me
		p.act = Player.Act.FREE
		p.vel = Vector3(-p.top_speed(), 0.0, 0.0)
		p.want_vel = p.vel
		p.heeded = p.vel
		var m := Momentum.new()
		m.apply(p, 1.0 / 60.0)
		var from := p.position
		var slowest := INF
		for i in 90:
			var turn := minf(i / 60.0 * 8.0, PI * 0.85)
			var way := Vector3(-1.0, 0.0, 0.0).rotated(Vector3.UP, -turn if how == "round" else (-PI * 0.85 if how == "cut" else -PI * 0.3))
			p.want_vel = way * p.top_speed()
			m.apply(p, 1.0 / 60.0)
			p.integrate(1.0 / 60.0)
			slowest = minf(slowest, p.vel.length())
		left[how] = p.position.x - from.x
		_ok(m.plants == (1 if how == "cut" else 0), "%s: %d stops" % [how, m.plants])
		_ok((slowest < 1.0) == (how == "cut"), "%s: the slowest he gets is %.1f" % [how, slowest])
		g.free()
	_ok(left["round"] > left["cut"] + 2.0, "bringing it round he is further the other way (%.1f and %.1f yards)" % [left["round"], left["cut"]])
	var still := Momentum.new()
	var g := _drill("defending_seams", 0, 1, 1, 0.2, true)
	g.me.act = Player.Act.FREE
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
		g.me.vel = Vector3.ZERO
		g.me.want_vel = way * 8.0
		still.apply(g.me, 1.0 / 60.0)
	_ok(still.plants == 0, "a man standing still can go any way he likes")
	g.free()


func test_seams_drill() -> void:
	for level in 3:
		var won := {}
		for rounds: bool in [true, false]:
			var g := _drill("defending_seams", 0, level, 80, 0.25)
			(g.you as DrillBot).rounds = rounds
			var d: DefendingSeamsDrill = g.drill
			var got := {"back": 0, "backs": 0}
			var fair := {"thrown": true, "looks": true}
			g.rep_ended.connect(func(r: DrillRep) -> void:
				got["back"] += int(r.won and d.comes_back())
				got["backs"] += int(d.comes_back())
				fair["looks"] = fair["looks"] and d.looks.size() == (2 if d.comes_back() else 1) and int(d.looks[-1][1]) == d.target)
			for i in 80 * 1500:
				g.step(1.0 / 60.0)
				if g.state == FootballMatch.State.LIVE and g.ball.state == Ball.S.PASS and g.ball.target != null:
					fair["thrown"] = fair["thrown"] and g.ball.target == g.receivers[d.target] and (g.ball.target.role in ["H", "Y"])
				if g.state == FootballMatch.State.GAME_OVER:
					break
			_ok(fair["looks"] and fair["thrown"], "level %d: he throws to the last one he looks at" % level)
			_ok(got["backs"] >= 4 and got["backs"] < 80, "level %d: sometimes he comes back to the other one (%d of 80)" % [level, got["backs"]])
			won[rounds] = float(got["back"]) / got["backs"]
			_ok(g.defense.size() == 1 and g.offense.size() == 3, "one safety, a quarterback and two receivers")
			g.free()
		_ok(won[true] >= 0.45 and won[false] <= 0.35 and won[true] > won[false] + 0.2, "level %d: when he comes back to the other one, bringing the run round gets there and cutting across does not (%.2f and %.2f)" % [level, won[true], won[false]])


## He is the one to watch, so all of him has to be in the picture until he throws.
func test_seams_shows_the_quarterback() -> void:
	var g := _drill("defending_seams", 0, 2, 6, 0.3)
	var half := deg_to_rad(55.0 * 0.5)
	var worst := 0.0
	var back := 0.0
	for i in 6 * 1500:
		g.step(1.0 / 60.0)
		if g.state == FootballMatch.State.GAME_OVER:
			break
		if g.state != FootballMatch.State.LIVE or g.phase != FootballMatch.Phase.QB:
			continue
		back = maxf(back, g.qb.position.z - g.los_z)
		var v := g.drill.view(g)
		var from: Vector3 = v["focus"] + Vector3(0.0, v["height"], v["back"])
		var tilt := atan2(float(v["height"]) - 1.0, float(v["back"]) - float(v["ahead"]))
		var ahead := from.z - g.qb.position.z
		_ok(ahead > 2.0, "he is in front of the camera")
		worst = maxf(worst, tan(atan2(from.y - g.qb.position.y, ahead) - tilt) / tan(half))
	_ok(back > 7.0 and worst > 0.0 and worst < 0.85, "his feet are above the bottom of the screen when he has dropped back (%.2f of the way down)" % worst)
	g.free()


func test_pursuit_drill() -> void:
	for level in 3:
		var g := _drill("pursuit", 0, level, 150, 0.3)
		var d: PursuitDrill = g.drill
		var seen := {}
		var right := {"last": true, "alone": true}
		g.rep_ended.connect(func(_r: DrillRep) -> void:
			seen[d.play_name()] = true
			right["alone"] = right["alone"] and g.offense.size() == 4 and g.defense.size() == 1 and g.defense[0].engaged_with == null)
		for i in 150 * 1500:
			g.step(1.0 / 60.0)
			if g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.CARRIER:
				var due: Player = {PursuitDrill.Twist.KEEP: d._hands[0], PursuitDrill.Twist.FAKE: d._hands[1]}.get(d.twist, d._hands[-1])
				right["last"] = right["last"] and g.carrier == due and g.ball.holder == due
			if g.state == FootballMatch.State.GAME_OVER:
				break
		var tricks := seen.keys().filter(func(k: String) -> bool: return k.contains("fake"))
		_ok(tricks.is_empty() == (level == 0), "level %d: %s fakes %s" % [level, "no" if level == 0 else "some", tricks])
		_ok(level == 0 or (tricks.any(func(k: String) -> bool: return k.contains("fake reverse")) and tricks.any(func(k: String) -> bool: return k.begins_with("quarterback keeper"))), "level %d: fake reverses and quarterback keepers" % level)
		var back := seen.keys().filter(func(k: String) -> bool: return k.contains(" reverse") and not k.contains("fake"))
		_ok(back.is_empty() == (level == 0), "level %d: %s reverses %s" % [level, "no" if level == 0 else "some", back])
		for how: String in PursuitDrill.NAMES:
			for way: String in ["left", "right"]:
				_ok(seen.has("%s to the %s" % [how, way]), "level %d: a %s to the %s" % [level, how, way])
			_ok(level == 0 or back.any(func(k: String) -> bool: return k.begins_with(how)), "level %d: a %s reverse" % [level, how])
		_ok(right["last"], "level %d: the ball gets to the man it was drawn up for" % level)
		_ok(right["alone"], "level %d: nobody blocks" % level)
		g.free()


## Nothing tells a fake from the real thing until the ball changes hands or
## does not: not the men, and not the camera.
func test_pursuit_gives_nothing_away() -> void:
	for pair: Array in [[PursuitDrill.Twist.REVERSE, PursuitDrill.Twist.FAKE], [PursuitDrill.Twist.NONE, PursuitDrill.Twist.KEEP]]:
		for how: int in 3:
			var went := []
			for twist: int in pair:
				var g := _drill("pursuit", 0, 1, 1, 0.3, true)
				var d: PursuitDrill = g.drill
				var tries := 0
				while (d.how != how or d.comes_back() != (pair[0] == PursuitDrill.Twist.REVERSE)) and tries < 300:
					tries += 1
					g._line_up()
				d.twist = twist
				d._runner.side = d.goes()
				g._start_rep()
				var saw := []
				for i in 600:
					# Up to where the ball changes hands, or would have.
					if g.phase == FootballMatch.Phase.CARRIER or d._next > d._hands.size() - 1 or (d._next == d._hands.size() - 1 and g.ball.state == Ball.S.HOMING):
						break
					saw.append([g.offense.map(func(p: Player) -> Vector3: return p.position), g.ball.position, d.view(g)["focus"]])
					g.step(1.0 / 60.0)
				went.append(saw)
				g.free()
			_ok(went[0].size() > 15 and went[0] == went[1], "%s: %s and %s look the same for %d ticks" % [PursuitDrill.NAMES[how], PursuitDrill.Twist.keys()[pair[0]], PursuitDrill.Twist.keys()[pair[1]], went[0].size()])


func test_jump_ball_drill() -> void:
	var g := _drill("jump_ball", 0, 1, 25, 0.25)
	var d: DogfightDrill = g.drill
	var fair := {"near": true, "one": true}
	var starts := {}
	var was := 0
	for i in 25 * 1500:
		if g.state == FootballMatch.State.PRE_SNAP and g.state_t < 0.02:
			var men := d._men(g)
			fair["near"] = fair["near"] and men.size() == 4 and men.all(func(p: Player) -> bool: return absf(FieldGeo.hdist(p.position, d.lands) - DogfightDrill.RING) < 0.1)
			starts[signf(g.me.position.x - d.lands.x)] = true
		g.step(1.0 / 60.0)
		if g.reps.size() > was:
			was = g.reps.size()
			fair["one"] = fair["one"] and (g.ball.holder == g.me) == g.reps[-1].won
		if g.state == FootballMatch.State.GAME_OVER:
			break
	_ok(fair["near"] and starts.size() == 2, "four of them, all as far from where it is coming down, on either side of it")
	_ok(fair["one"], "he wins by being the one with the ball")
	_ok(g.wins() > 3 and g.wins() < 22, "sometimes him and sometimes one of them (%d of 25)" % g.wins())
	# What counts, one thing at a time.
	var me := g.me
	var at := me.position + Vector3(0.0, 2.6, 0.0)
	me.jump_t = 0.0
	var flat := d.claim(me, at)
	_ok(flat > d.claim(me, at + Vector3(0.9, 0.0, 0.0)) + 0.5, "it is worth something to be right under it")
	me.jump_t = Player.JUMP_TIME * 0.43
	_ok(d.claim(me, at) > flat + 1.0, "and more to be at the top of his jump")
	me.jump_t = 0.0
	g.free()
	# Never jumping, from the middle of the ring, loses most of them.
	var low := _drill("jump_ball", 0, 1, 25, 0.25)
	var bot := NoJump.new(0.25)
	bot.rng.seed = 5
	low.you = bot
	low.input = bot
	_play_set(low)
	_ok(low.wins() <= 5, "somebody who never leaves the ground hardly ever gets it (%d of 25)" % low.wins())
	low.free()


class NoJump extends DrillBot:
	func catch_pressed() -> int:
		return FC.CATCH_NONE


## What a person has in his hands: a stick or the keys.
class PocketInput extends InputProvider:
	var stick := Vector2.ZERO
	var right := Vector2.ZERO
	var pad := true
	func move_vector() -> Vector2:
		return stick
	func pocket_vector() -> Vector2:
		return right
	func sprint_held() -> bool:
		return true
	func has_right_stick() -> bool:
		return pad


func test_pocket_has_no_scramble() -> void:
	var went := {}
	for c: Array in [["left stick", Vector2(1, 0), Vector2.ZERO, true], ["right stick", Vector2.ZERO, Vector2(1, 0), true], ["keys", Vector2(1, 0), Vector2.ZERO, false]]:
		var g := _drill("pocket", 0, 0, 1)
		var ip := PocketInput.new()
		ip.stick = c[1]
		ip.right = c[2]
		ip.pad = c[3]
		g.you = ip
		g.input = ip
		g._start_rep()
		var from := g.qb.position.x
		var top := 0.0
		for i in 45:
			g.step(1.0 / 60.0)
			top = maxf(top, g.qb.vel.length())
		went[c[0]] = g.qb.position.x - from
		_ok(top <= g.qb.top_speed() * FootballMatch.POCKET_WALK + 0.05, "%s: he never runs (%.1f)" % [c[0], top])
		g.free()
	_ok(absf(went["left stick"]) < 0.05, "the left stick does nothing (%.2f)" % went["left stick"])
	_ok(went["right stick"] > 2.0 and is_equal_approx(went["right stick"], went["keys"]), "the right stick moves him, and so do the keys, which have no right stick (%.1f and %.1f)" % [went["right stick"], went["keys"]])
	# Up at the line is as far as he can go.
	var g := _drill("pocket", 0, 0, 1)
	var ip := PocketInput.new()
	ip.right = Vector2(0, 1)
	g.you = ip
	g.input = ip
	g._start_rep()
	for d: Player in g.defense:
		d.position.x += 40.0
	for i in 170:
		g.step(1.0 / 60.0)
	_ok(g.phase == FootballMatch.Phase.QB and g.qb.position.z > g.los_z + 0.3, "he cannot walk over the line with it")
	g.free()


## A sidestep away from a rusher goes on helping until he is by; one toward him
## does not, and neither does none.
func test_sidestep_works() -> void:
	var g := _match(3)
	var qb := g.qb
	var d: Player = g.def_by_role["DE1"]
	d.position = qb.position + Vector3(1.5, 0.0, 0.0)
	var plain := TackleResolver.chance(qb, d, true, false)
	qb.act = Player.Act.FREE
	qb.start_move(Player.Move.SIDESTEP, Vector3(-1, 0, 0))
	for i in 24:
		qb.integrate(1.0 / 60.0)
	d.position = qb.position + Vector3(1.5, 0.0, 0.0)
	_ok(qb.move == Player.Move.NONE and TackleResolver.chance(qb, d, true, false) < plain * 0.65, "0.4 seconds after a step away from him he still has trouble")
	d.position = qb.position + Vector3(-1.5, 0.0, 0.0)
	_ok(is_equal_approx(TackleResolver.chance(qb, d, true, false), plain), "a man he stepped toward has none")
	for i in 30:
		qb.integrate(1.0 / 60.0)
	d.position = qb.position + Vector3(1.5, 0.0, 0.0)
	_ok(is_equal_approx(TackleResolver.chance(qb, d, true, false), plain), "and it does not last")
	g.queue_free()


## Where a ball is put decides which defenders can play it.
func test_high_and_low_passes() -> void:
	var from := Vector3(0.0, 2.0, 0.0)
	var spot := Vector3(0.0, 1.45, -20.0)
	var front := spot + Vector3(0.0, 0.0, 1.4)
	var behind := spot + Vector3(0.0, 0.0, -1.4)
	for at: Vector3 in [front, behind]:
		_near(CatchResolver.placed_share(at, spot, from, FC.LEVEL), 1.0, "at the chest it makes no difference which side he is")
	_ok(CatchResolver.placed_share(front, spot, from, FC.HIGH) < 0.3 and CatchResolver.placed_share(behind, spot, from, FC.HIGH) > 1.5, "a high one goes over a man in front, and is there for one behind")
	_ok(CatchResolver.placed_share(behind, spot, from, FC.LOW) < 0.3 and CatchResolver.placed_share(front, spot, from, FC.LOW) > 1.5, "a low one is the other way round")
	_ok(PassSolver.arrives_at(FC.HIGH) > Player.STAND_REACH and PassSolver.arrives_at(FC.HIGH) < Player.JUMP_REACH and PassSolver.arrives_at(FC.LOW) < CatchPlan.LOW, "one has to be jumped for, and the other is below the knees")
	for c: Array in [[-1.4, FC.LOW, "behind"], [1.4, FC.HIGH, "in front"]]:
		var r := {"best": c[1], "near": 1.4, "beside": false}
		_ok(PassRead.judge_place(r, c[1]) == PassRead.Verdict.RIGHT and PassRead.judge_place(r, -int(c[1])) == PassRead.Verdict.WRONG and PassRead.judge_place(r, FC.LEVEL) == PassRead.Verdict.WRONG, "a man %s: one way is right" % c[2])
		_ok(PassRead.because_place(r, FC.LEVEL).contains(c[2]), "and he is told where the man was")
	_ok(PassRead.judge_place({"best": FC.LEVEL, "near": 9.0, "beside": false}, FC.LEVEL) == PassRead.Verdict.RIGHT, "to a man alone the chest is right")
	_ok(ReceiverIcons.pass_word(FC.BULLET, FC.HIGH) == "HIGH BULLET" and ReceiverIcons.pass_word(FC.LOB, FC.LOW) == "LOW LOB" and ReceiverIcons.pass_word(FC.TOUCH, FC.LEVEL) == "TOUCH", "each has a name")


## LB or L1 for a high one and LT or L2 for a low one, held as the ball leaves.
func test_high_and_low_buttons() -> void:
	InputSetup.ensure()
	var on := func(action: String, want: Callable) -> bool: return InputMap.action_get_events(action).any(want)
	_ok(on.call("pass_high", func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER), "the left bumper is high")
	_ok(on.call("pass_low", func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_LEFT), "the left trigger is low")
	_ok(Glyphs.label("pass_high", Glyphs.Style.XBOX) == "LB" and Glyphs.label("pass_high", Glyphs.Style.PLAYSTATION) == "L1" and Glyphs.label("pass_low", Glyphs.Style.XBOX) == "LT" and Glyphs.label("pass_low", Glyphs.Style.PLAYSTATION) == "L2", "and they are called that")
	var g := _drill("qb_passing", 0, 0, 1, 0.3, true)
	var d: QbPassingDrill = g.drill
	for c: Array in [["", FC.LEVEL], ["pass_high", FC.HIGH], ["pass_low", FC.LOW]]:
		for hold: Array in [[0.05, FC.LOB], [0.2, FC.TOUCH]]:
			var me := HumanInput.new()
			if c[0] != "":
				Input.action_press(c[0])
			me._hold[d.target] = hold[0]
			var asked := me.throw_request(g)
			if c[0] != "":
				Input.action_release(c[0])
			_ok(asked.get("style") == hold[1] and asked.get("height") == c[1], "%s is what is asked for" % ReceiverIcons.pass_word(hold[1], c[1]))
			me.free()
	g.free()


## Every pass of the three can go to all three places, in the drill and nowhere else.
func test_passes_are_put_where_he_says() -> void:
	for style: int in [FC.LOB, FC.TOUCH, FC.BULLET]:
		for put: int in [FC.LEVEL, FC.HIGH, FC.LOW]:
			var g := _drill("qb_passing", 0, 0, 1, 0.3, true)
			var d: QbPassingDrill = g.drill
			g._start_rep()
			for i in 300:
				g.step(1.0 / 60.0)
				if d.broke_at() >= 0.0 and g.time > d.broke_at() + 0.4:
					break
			g.throw_to(d.target, 0.7, style, put)
			_ok(g.pass_style == style and g.ball.height == put, "%s is thrown" % ReceiverIcons.pass_word(style, put))
			_near(g.ball.land_point.y, PassSolver.arrives_at(put), "and gets there at that height")
			var jumped := false
			for i in 300:
				g.step(1.0 / 60.0)
				jumped = jumped or g.ball.target != null and g.ball.target.jump_t > 0.0
				if g.state != FootballMatch.State.LIVE:
					break
			_ok(jumped == (put == FC.HIGH), "%s: he %s" % [ReceiverIcons.pass_word(style, put), "goes up for it" if put == FC.HIGH else "stays on his feet"])
			g.free()
	var g := _match(3)
	_run(g, 3.0, func() -> bool: return g.phase == FootballMatch.Phase.QB)
	_ok(not g.may_place(), "in a game he has no say in it")
	g.throw_to(0, 0.7, FC.TOUCH, FC.HIGH)
	_ok(g.ball.height == FC.LEVEL, "and it goes to the chest")
	g.queue_free()


## Two receivers and two defenders, and one of the two is always the one: wide
## open for a Rookie, covered poorly for a Starter and well for an All-Pro.
func test_one_man_comes_open() -> void:
	for level in 3:
		var g := _drill("qb_passing", 0, level, 40, 0.3, true)
		var d: QbPassingDrill = g.drill
		var open := []
		var gap := -1.0
		var shut := 0.0
		var sides := {}
		var most := [0.0, 0.0]
		var was := 0
		for i in 40 * 1500:
			g.step(1.0 / 60.0)
			if g.state == FootballMatch.State.LIVE:
				for n in 2:
					var r: Player = g.receivers[[d.target, d.covered][n]]
					var near := INF
					for x: Player in g.defense:
						near = minf(near, FieldGeo.hdist(x.position, r.position))
					# Before the breaks a gap is only the cushion he lines up with.
					if g.time > (0.9 if n == 0 else 2.0):
						most[n] = maxf(most[n], near)
					# How open the one to throw to is, a moment after he has made his move.
					if n == 0 and d.broke_at() >= 0.0 and g.time >= d.broke_at() + (0.45 if level > 0 else 0.9):
						gap = near if gap < 0.0 or level == 0 and near > gap else gap
			if g.reps.size() > was:
				was = g.reps.size()
				open.append(gap)
				gap = -1.0
				shut += most[1]
				sides[d.target] = int(sides.get(d.target, 0)) + 1
				most = [0.0, 0.0]
			if g.state == FootballMatch.State.GAME_OVER:
				break
		_ok(g.offense.size() == 3 and g.defense.size() == 2, "level %d: two receivers against two defenders" % level)
		open.sort()
		var usual: float = open[20]
		match level:
			0:
				_ok(open[0] >= 3.0, "Rookie: he is wide open every time (%.1f yards at the least)" % open[0])
			1:
				_ok(usual > 1.6 and usual < 3.0 and open[36] < 4.0, "Starter: there is a man on him, not a good one (%.1f yards, %.1f at the most)" % [usual, open[36]])
			2:
				_ok(usual > 0.9 and usual < 2.2 and open[36] < 3.0, "All-Pro: there is only a window (%.1f yards, %.1f at the most)" % [usual, open[36]])
		_ok(shut / 40.0 < 3.0, "level %d: and the other one does not (%.1f yards at most, on average)" % [level, shut / 40.0])
		_ok(sides.size() == 2 and sides.values().all(func(n: int) -> bool: return n >= 8), "level %d: it can be either of them %s" % [level, sides])
		g.free()
		for put: int in [FC.LEVEL, FC.HIGH, FC.LOW]:
			var bad := _drill("qb_passing", 0, level, 60, 0.3)
			var bot := WrongMan.new(0.3)
			bot.put = put
			bot.rng.seed = 8
			bad.you = bot
			bad.input = bot
			_play_set(bad)
			_ok(bad.wins() <= 21, "level %d: throwing to the covered one seldom works (%d of 60 at %d)" % [level, bad.wins(), put])
			_ok(bad.reps.all(func(r: DrillRep) -> bool: return r.points <= QbPassingDrill.LUCKY), "level %d: and is not worth much when it does" % level)
			bad.free()


class WrongMan extends DrillBot:
	var put: int = FC.LEVEL
	func _pass(g: DrillMatch) -> void:
		if g.phase == FootballMatch.Phase.QB and g.time > 1.7:
			_throw = {"index": (g.drill as QbPassingDrill).covered, "power": 0.7, "style": 0, "height": put}


func test_trainer_records() -> void:
	var path := OS.get_cache_dir().path_join("open_football_trainer_%d.json" % OS.get_process_id())
	var r := TrainerRecords.new(path)
	r.load_file()
	_ok(r.best("a/b/0").is_empty() and r.problem == "", "no file is no bests")
	_ok(not r.hand_in("a/b/0", 0, 0, 8), "a set with nothing in it is not a best")
	_ok(r.hand_in("a/b/0", 400, 5, 8), "the first set with points is")
	_ok(not r.hand_in("a/b/0", 400, 6, 8) and not r.hand_in("a/b/0", 300, 8, 8), "the same or fewer points is not")
	_ok(r.hand_in("a/b/1", 100, 1, 8), "every level has its own")
	var again := TrainerRecords.new(path)
	again.load_file()
	_ok(again.best("a/b/0") == {"points": 400, "wins": 5, "reps": 8} and int(again.best("a/b/1")["points"]) == 100, "they are there the next time")
	# The bests of a drill that has changed its name go with it.
	var old := FileAccess.open(path, FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 1, "best": {"dog_fight/rusher/1": {"points": 640, "wins": 6, "reps": 8}, "dog_fight/blocker/0": {"points": 300, "wins": 3, "reps": 8},
		"pass_protection/blocker/0": {"points": 500, "wins": 5, "reps": 8}, "pocket/passer/0": {"points": 70, "wins": 1, "reps": 8}}}))
	old.close()
	var moved := TrainerRecords.new(path)
	moved.load_file()
	_ok(moved.best("pass_protection/rusher/1").get("points") == 640 and moved.best("dog_fight/rusher/1").is_empty(), "a best from when it was called Dog fight is Pass Protection's")
	_ok(moved.best("pass_protection/blocker/0")["points"] == 500 and moved.best("pocket/passer/0")["points"] == 70, "the better of the two if there is one under each name, and nobody else's are touched")
	_ok(DrillCatalog.all().all(func(d: Drill) -> bool: return TrainerRecords.current_key(d.key()) == d.key()), "no drill there is today goes by an old name")
	for bad: String in ["{ not json", "[1, 2]", "{\"best\": 3}"]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		var x := TrainerRecords.new(path)
		x.load_file()
		_ok(x.best("a/b/0").is_empty() and x.problem != "" and FileAccess.get_file_as_string(path + ".damaged") == bad, "a damaged file is put aside, not written over")
	for p: String in [path, path + ".damaged", path + ".new"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
