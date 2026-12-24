extends SceneTree
## Headless full-game simulation. Two bots play a batch of seeded games with
## no window, then the totals are checked against what football looks like.
##
##   godot --headless -s tests/sim_games.gd -- --games=20 --seed=1 --quarter=300
##
## The games of a run do not depend on each other. `--from=N` starts at game N of
## the seed instead of the first, so a long run can be split between processes:
## two runs of 10 games, the second with --from=10, are the same 20 games. Add
## --part to leave out the checks that need a whole run.
##
## Add --verbose for every game's scoring, and --json=PATH to write the numbers
## to a file as well (nothing is written unless a path is given).
##
## Exits non-zero if a game does not finish, a play gets stuck, or a number
## falls outside its band.

const SimReport := preload("res://tests/sim_report.gd")

const DT := 1.0 / 60.0

# Loose sanity bands, per game for both teams together unless it says
# otherwise. They catch a broken game (nobody scores, nobody ever punts, the
# clock never runs out), not a slightly unrealistic one.
const BANDS := {
	"points_per_team": [6.0, 45.0],
	"plays_per_game": [60.0, 190.0],
	"punts_per_game": [1.0, 14.0],
	"field_goal_tries_per_game": [0.3, 8.0],
	"field_goal_pct": [55.0, 98.0],
	"extra_point_pct": [85.0, 100.0],
	"possessions_per_game": [8.0, 40.0],
}


func _initialize() -> void:
	var games := 20
	var seed_value := 1
	var quarter := 300.0
	var first := 0
	var part := false
	var verbose := false
	var json_path := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--games="):
			games = int(a.trim_prefix("--games="))
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
		elif a.begins_with("--from="):
			first = int(a.trim_prefix("--from="))
		elif a == "--part":
			part = true
		elif a.begins_with("--quarter="):
			quarter = float(a.trim_prefix("--quarter="))
		elif a.begins_with("--json="):
			json_path = a.trim_prefix("--json=")
		elif a == "--verbose":
			verbose = true

	var t := {
		"points": 0, "plays": 0, "punts": 0, "fg_att": 0, "fg_good": 0, "pat_att": 0, "pat_good": 0,
		"possessions": 0, "ints": 0, "returns": 0, "pick_sixes": 0, "safeties": 0, "two_pt": 0,
		"overtimes": 0, "ties": 0, "tds": 0, "downs": 0,
	}
	var finished := 0
	var stuck := 0
	var failed := false
	var problems: Array[String] = []
	var every_play: Array[PlayResult] = []

	for n in range(first, first + games):
		var g := FootballMatch.new()
		g.visual = false
		g.manual_step = true
		g.post_time = 0.0
		g.break_time = 0.0
		g.rng.seed = seed_value + n
		g.rules = GameState.new(quarter, n % 2)
		for i in 2:
			var bot := BotInput.new()
			bot.rng.seed = seed_value * 1000 + n * 2 + i
			g.controllers[i] = bot
		root.add_child(g)
		g.setup()

		# A lambda gets its own copy of a plain number, so count in an array.
		var possessions := [0]
		g.possession_changed.connect(func() -> void: possessions[0] += 1)
		var ticks := 0
		# Far more than a game can need: 4 quarters plus overtime, with the
		# clock stopped half the time.
		var max_ticks := int(quarter * 60.0 * 40.0)
		while g.state != FootballMatch.State.GAME_OVER and ticks < max_ticks:
			g.step(DT)
			ticks += 1
		if g.state == FootballMatch.State.GAME_OVER:
			finished += 1
		else:
			problems.append("game %d did not finish (quarter %d, clock %s)" % [n, g.rules.quarter, g.rules.clock_text()])
		stuck += g.stuck_plays

		var r := g.rules
		if verbose:
			print("GAME %d  %s %d, %s %d%s   %d plays" % [
				n, g.teams[0].abbr, r.score[0], g.teams[1].abbr, r.score[1],
				"  (OT)" if r.quarter >= GameState.OVERTIME else "", g.play_log.size()])
			for line: String in r.scoring:
				print("    %s" % line)
		t["points"] += r.score[0] + r.score[1]
		t["plays"] += g.play_log.size()
		every_play.append_array(g.play_log)
		t["possessions"] += possessions[0]
		if r.quarter >= GameState.OVERTIME:
			t["overtimes"] += 1
		if r.winner() < 0:
			t["ties"] += 1
		var total := 0
		for res: PlayResult in g.play_log:
			total += res.points
			match res.type:
				"punt":
					t["punts"] += 1
				"field_goal":
					t["fg_att"] += 1
					t["fg_good"] += int(res.good)
				"pat":
					t["pat_att"] += 1
					t["pat_good"] += int(res.good)
				"interception":
					t["ints"] += 1
					t["returns"] += int(res.returned)
					t["pick_sixes"] += int(res.how == "td")
			match res.outcome:
				"touchdown":
					t["tds"] += 1
				"safety":
					t["safeties"] += 1
				"turnover_downs":
					t["downs"] += 1
				"try_good":
					t["two_pt"] += int(res.type != "pat")
		if total != r.score[0] + r.score[1]:
			problems.append("game %d: the plays add up to %d points but the score says %d" % [n, total, r.score[0] + r.score[1]])
		if r.clock > 0.0 and r.quarter < GameState.OVERTIME and g.state == FootballMatch.State.GAME_OVER:
			problems.append("game %d ended with %s left in quarter %d" % [n, r.clock_text(), r.quarter])
		root.remove_child(g)
		g.free()

	var gm := maxf(games, 1)
	var s := {
		"points_per_team": t["points"] / (gm * 2.0),
		"plays_per_game": t["plays"] / gm,
		"punts_per_game": t["punts"] / gm,
		"field_goal_tries_per_game": t["fg_att"] / gm,
		"field_goal_pct": 100.0 * t["fg_good"] / maxf(t["fg_att"], 1),
		"extra_point_pct": 100.0 * t["pat_good"] / maxf(t["pat_att"], 1),
		"possessions_per_game": t["possessions"] / gm,
	}
	print("")
	print("Simulated %d games of %d-second quarters, seed %d" % [games, int(quarter), seed_value])
	print("  touchdowns %d   field goals %d of %d   extra points %d of %d   two-point tries made %d" % [
		t["tds"], t["fg_good"], t["fg_att"], t["pat_good"], t["pat_att"], t["two_pt"]])
	print("  punts %d   turnovers on downs %d   interceptions %d (returned %d, for a touchdown %d)   safeties %d" % [
		t["punts"], t["downs"], t["ints"], t["returns"], t["pick_sixes"], t["safeties"]])
	print("  overtime games %d   ties %d" % [t["overtimes"], t["ties"]])
	print("")
	var banded := {}
	for key: String in BANDS:
		var band: Array = BANDS[key]
		var v: float = s[key]
		var ok := v >= float(band[0]) and v <= float(band[1])
		if not ok and not part:
			failed = true
		banded[key] = {"value": v, "low": band[0], "high": band[1], "ok": ok}
		print("  %-28s %6.1f   expected %5.1f to %5.1f   %s" % [key, v, band[0], band[1], "ok" if ok else "OUT OF BAND"])
	var report := SimReport.build(every_play)
	SimReport.show(report)
	print("")
	for line: String in problems:
		print("FAIL: %s" % line)
		failed = true
	if finished < games:
		failed = true
	if stuck > 0:
		print("FAIL: %d plays hit the time limit" % stuck)
		failed = true
	if games >= 10 and not part and t["returns"] == 0:
		print("FAIL: no interception was ever returned")
		failed = true
	print("RESULT: %s" % ("FAIL" if failed else "PASS"))
	if json_path != "":
		SimReport.save_json(json_path, {
			"script": "sim_games", "games": games, "finished": finished, "seed": seed_value, "quarter": quarter,
			"stuck_plays": stuck, "totals": t, "bands": banded, "problems": problems, "report": report,
			"result": "FAIL" if failed else "PASS",
		})
	quit(1 if failed else 0)
