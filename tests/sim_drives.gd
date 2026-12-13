extends SceneTree
## Headless drive simulation. The bot plays a batch of seeded drives with no
## window, then prints how the results compare with real football.
##
##   godot --headless -s tests/sim_drives.gd -- --drives=300 --seed=1
##
## Exits non-zero if a play gets stuck or a number falls outside its band.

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
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--drives="):
			drives = int(a.trim_prefix("--drives="))
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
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

	print("")
	print("Simulated %d drives, %d plays, seed %d" % [done, g.play_log.size(), seed_value])
	print("  drive outcomes: %s" % [outcomes])
	print("  dropbacks %d   attempts %d   completions %d   carries %d   scrambles %d" % [
		s["dropbacks"], s["attempts"], s["completions"], s["carries"], s["scrambles"]])
	print("")
	var failed := false
	for key: String in BANDS:
		var band: Array = BANDS[key]
		var v: float = s[key]
		var lo: float = band[0]
		var hi: float = band[1]
		var ok := v >= lo and v <= hi
		if not ok:
			failed = true
		print("  %-22s %6.1f   expected %4.1f to %4.1f   %s" % [key, v, lo, hi, "ok" if ok else "OUT OF BAND"])
	print("")
	print("  per play:")
	for name: String in s["by_play"]:
		var bp: Dictionary = s["by_play"][name]
		print("    %-16s n=%-4d avg %5.1f yds" % [name, bp["n"], bp["yards"] / maxf(bp["n"], 1)])
	if done < drives:
		print("FAIL: only %d of %d drives finished" % [done, drives])
		failed = true
	if g.stuck_plays > 0:
		print("FAIL: %d plays hit the time limit" % g.stuck_plays)
		failed = true
	print("RESULT: %s" % ("FAIL" if failed else "PASS"))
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
	for r: PlayResult in log:
		if not by_play.has(r.play_name):
			by_play[r.play_name] = {"n": 0, "yards": 0.0}
		by_play[r.play_name]["n"] += 1
		by_play[r.play_name]["yards"] += r.gain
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
		"scrambles": scrambles, "dropbacks": dropbacks, "by_play": by_play,
		"completion_pct": 100.0 * comp / maxf(att, 1),
		"yards_per_attempt": pass_yards / maxf(att, 1),
		"yards_per_carry": rush_yards / maxf(carries, 1),
		"sack_pct": 100.0 * sacks / maxf(dropbacks, 1),
		"interception_pct": 100.0 * ints / maxf(att, 1),
	}
