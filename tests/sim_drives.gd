extends SceneTree
## Headless drive simulation. The bot plays a batch of seeded drives with no
## window, then prints how the results compare with real football.
##
##   godot --headless -s tests/sim_drives.gd -- --drives=300 --seed=1
##
## Add --verbose for every play, and --json=PATH to write the numbers to a
## file as well (nothing is written unless a path is given).
##
## Exits non-zero if a play gets stuck or a number falls outside its band.

const SimReport := preload("res://tests/sim_report.gd")

const DT := 1.0 / 60.0

# Loose sanity bands. The bot is not a real quarterback, so these are wide;
# they exist to catch a broken game (nobody can complete a pass, every run
# scores, and so on), not to certify realism.
const BANDS := {
	"completion_pct": [45.0, 78.0],
	"yards_per_attempt": [4.5, 10.5],
	"yards_per_carry": [2.5, 6.5],
	"sack_pct": [2.0, 14.0],
	"interception_pct": [0.5, 7.0],
	"touchdown_drive_pct": [10.0, 50.0],
}


func _initialize() -> void:
	var drives := 300
	var seed_value := 1
	var verbose := false
	var json_path := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--drives="):
			drives = int(a.trim_prefix("--drives="))
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
		elif a.begins_with("--json="):
			json_path = a.trim_prefix("--json=")
		elif a == "--verbose":
			verbose = true

	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.rng.seed = seed_value
	var bot := BotInput.new()
	bot.rng.seed = seed_value + 1000
	g.input = bot
	root.add_child(g)
	g.setup()

	var outcomes := {}
	var done := 0
	var last_logged := 0
	var ticks := 0
	var max_ticks := drives * 60 * 60 * 20
	while done < drives and ticks < max_ticks:
		g.step(DT)
		ticks += 1
		if verbose and g.play_log.size() > last_logged:
			last_logged = g.play_log.size()
			var r: PlayResult = g.play_log[last_logged - 1]
			print("  %s  [%s]" % [r.summary(), g.def_play.name])
		if g.state == FootballMatch.State.DRIVE_OVER and int(g.session["drives"]) > done:
			done = g.session["drives"]
			outcomes[g.drive.outcome] = int(outcomes.get(g.drive.outcome, 0)) + 1
			if verbose:
				print("DRIVE %d: %s after %d plays" % [done, g.drive.outcome, g.drive.plays])

	var s := _stats(g.play_log)
	s["touchdown_drive_pct"] = 100.0 * int(outcomes.get("touchdown", 0)) / maxf(done, 1)
	var report := SimReport.build(g.play_log)
	# The bands count an RPO that is handed off as a scramble, so as a dropback
	# and not a carry. These are the same two numbers with it counted as a run.
	var recount := {
		"yards_per_carry": report["runs"]["overall"]["mean"],
		"sack_pct": report["passes"]["overall"]["sack_pct"],
	}

	print("")
	print("Simulated %d drives, %d plays, seed %d" % [done, g.play_log.size(), seed_value])
	print("  drive outcomes: %s" % [outcomes])
	print("  dropbacks %d   attempts %d   completions %d   carries %d   scrambles %d" % [
		s["dropbacks"], s["attempts"], s["completions"], s["carries"], s["scrambles"]])
	print("")
	var failed := false
	var banded := {}
	for key: String in BANDS:
		var band: Array = BANDS[key]
		var v: float = s[key]
		var lo: float = band[0]
		var hi: float = band[1]
		var ok := v >= lo and v <= hi
		if not ok:
			failed = true
		banded[key] = {"value": v, "low": lo, "high": hi, "ok": ok}
		var also := ""
		if recount.has(key):
			also = "   (%.1f with RPO hand-offs as carries)" % float(recount[key])
			banded[key]["with_rpo_carries"] = recount[key]
		print("  %-22s %6.1f   expected %4.1f to %4.1f   %s%s" % [key, v, lo, hi, "ok" if ok else "OUT OF BAND", also])
	print("")
	print("  per play:")
	var per_play := {}
	for name: String in s["by_play"]:
		var bp: Dictionary = s["by_play"][name]
		per_play[name] = {"n": bp["n"], "mean": bp["yards"] / maxf(bp["n"], 1)}
		print("    %-16s n=%-4d avg %5.1f yds" % [name, bp["n"], bp["yards"] / maxf(bp["n"], 1)])
	SimReport.show(report)
	if done < drives:
		print("FAIL: only %d of %d drives finished" % [done, drives])
		failed = true
	if g.stuck_plays > 0:
		print("FAIL: %d plays hit the time limit" % g.stuck_plays)
		failed = true
	print("RESULT: %s" % ("FAIL" if failed else "PASS"))
	if json_path != "":
		SimReport.save_json(json_path, {
			"script": "sim_drives", "drives": done, "asked_for": drives, "seed": seed_value,
			"plays": g.play_log.size(), "stuck_plays": g.stuck_plays, "outcomes": outcomes,
			"counts": {
				"dropbacks": s["dropbacks"], "attempts": s["attempts"], "completions": s["completions"],
				"carries": s["carries"], "scrambles": s["scrambles"],
			},
			"bands": banded, "per_play": per_play, "report": report,
			"result": "FAIL" if failed else "PASS",
		})
	quit(1 if failed else 0)


func _stats(log: Array[PlayResult]) -> Dictionary:
	var att := 0
	var comp := 0
	var pass_yards := 0.0
	var sacks := 0
	var ints := 0
	var carries := 0
	var rush_yards := 0.0
	var scrambles := 0
	var by_play := {}
	var played := {}         # a play's id -> its name
	for r: PlayResult in log:
		# Counted by the play's id: two plays of one name are two plays.
		var key := r.play_id if r.play_id != "" else r.play_name
		if not by_play.has(key):
			by_play[key] = {"n": 0, "yards": 0.0}
			played[key] = r.play_name
		by_play[key]["n"] += 1
		by_play[key]["yards"] += r.gain
		match r.type:
			"complete":
				att += 1
				comp += 1
				pass_yards += r.gain
			"incomplete":
				att += 1
			"interception":
				att += 1
				ints += 1
			"sack":
				sacks += 1
			"run":
				if r.play_kind == "run":
					carries += 1
					rush_yards += r.gain
				else:
					scrambles += 1
	var dropbacks := att + sacks + scrambles
	return {
		"attempts": att, "completions": comp, "carries": carries,
		"scrambles": scrambles, "dropbacks": dropbacks, "by_play": SimReport.labelled(by_play, played),
		"completion_pct": 100.0 * comp / maxf(att, 1),
		"yards_per_attempt": pass_yards / maxf(att, 1),
		"yards_per_carry": rush_yards / maxf(carries, 1),
		"sack_pct": 100.0 * sacks / maxf(dropbacks, 1),
		"interception_pct": 100.0 * ints / maxf(att, 1),
	}
