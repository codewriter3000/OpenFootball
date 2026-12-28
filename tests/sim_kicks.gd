extends SceneTree
## Kicks and nothing else, a few hundred of each, to see that they come out
## like football and to tune them by. No window needed.
##
##   godot --headless -s tests/sim_kicks.gd
##   godot --headless -s tests/sim_kicks.gd -- --kinds=kickoff,punt --n=200 --seed=3
##
## `--from=77,67` are the yard lines tries at goal are made from.
## Kinds: kickoff, squib, onside, surprise, punt, pooch, rugby, block (a punt
## with everybody after it), fg (from each distance), fgblock, drop, fakes.
## Give several processes a kind or two each to run them side by side.
## Prints a line for each and exits non-zero if any is out of its band.

const DT := 1.0 / 60.0
## What each is expected to come out at: [what, least, most].
const BANDS := {
	"kickoff": [["return", 19.0, 28.0], ["touchback_pct", 25.0, 75.0], ["td_pct", 0.0, 2.5]],
	"punt": [["return", 5.0, 13.0], ["gross", 41.0, 49.0], ["blocked_pct", 0.0, 2.0], ["td_pct", 0.0, 3.0]],
	"block": [["blocked_pct", 2.0, 16.0]],
	"pooch": [["touchback_pct", 0.0, 25.0]],
	"onside": [["kept_pct", 5.0, 20.0]],
	"fgblock": [["blocked_pct", 1.0, 10.0]],
}

var failed := false


func _initialize() -> void:
	var kinds: PackedStringArray = ["kickoff", "squib", "onside", "surprise", "punt", "pooch", "rugby", "block", "fg", "fgblock", "drop", "fakes"]
	var n := 120
	var spots: Array = [87.0, 77.0, 72.0, 67.0, 62.0, 57.0]
	var seed_value := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			kinds = a.trim_prefix("--kinds=").split(",")
		elif a.begins_with("--from="):
			spots = Array(a.trim_prefix("--from=").split(",")).map(func(x: String) -> float: return float(x))
		elif a.begins_with("--n="):
			n = int(a.trim_prefix("--n="))
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.rng.seed = seed_value
	g.rules = GameState.new(3000.0, 0)
	for i in 2:
		var bot := BotInput.new()
		bot.rng.seed = seed_value * 77 + i
		g.controllers[i] = bot
	root.add_child(g)
	g.setup()
	for kind: String in kinds:
		match kind:
			"kickoff":
				_report(kind, _many(g, n, 35.0, "kick_deep", "kick_return"))
			"squib":
				_report(kind, _many(g, n, 35.0, "squib", "kick_return"))
			"onside":
				_report(kind, _many(g, n, 35.0, "onside", "hands"))
			"surprise":
				_report(kind, _many(g, n, 35.0, "onside", "kick_return"))
			"punt":
				_report(kind, _many(g, n, 30.0, "punt", "punt_return"))
			"pooch":
				_report(kind, _many(g, n, 57.0, "pooch", "punt_return"))
			"rugby":
				_report(kind, _many(g, n, 35.0, "rugby", "punt_return"))
			"block":
				_report(kind, _many(g, n, 30.0, "punt", "punt_block"))
			"fg", "drop", "fgblock":
				for on: float in (spots if kind != "fgblock" else [72.0]):
					var res := _many(g, n, on, "field_goal" if kind != "drop" else "drop_kick", "fg_safe" if kind != "fgblock" else "fg_block")
					_report("%s %d" % [kind, int(KickResolver.kick_length(on))], res, kind)
			"fakes":
				for f: Array in [["fake_punt_run", 40.0, "punt_return"], ["fake_punt_run", 40.0, "punt_block"], ["fake_punt_run", 40.0, "punt_safe"],
						["fake_punt_pass", 40.0, "punt_return"], ["fake_punt_pass", 40.0, "punt_safe"],
						["fake_fg_run", 70.0, "fg_safe"], ["fake_fg_run", 70.0, "fg_block"], ["fake_fg_pass", 70.0, "fg_safe"], ["fake_fg_pass", 70.0, "fg_block"]]:
					_report("%s v %s" % [f[0], f[2]], _many(g, n, f[1], f[0], f[2]), "fakes")
	print("RESULT: %s" % ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)


func _many(g: FootballMatch, n: int, on: float, off: String, def: String) -> Array[PlayResult]:
	var out: Array[PlayResult] = []
	for i in n:
		g.rules.quarter = 1
		g.rules.clock = 2900.0
		g.rules.over = false
		g._give_ball_to(i % 2)
		g.rules.poss = i % 2
		g.drive = Drive.new(on)
		if g.specials[off].kind == "kickoff":
			g.drive = Drive.new_kickoff(on)
		else:
			g.drive.down = 4
			g.drive.line_to_gain = on + 4.0
		g.drive.ball_x = [-3.0, 0.0, 3.0][i % 3]
		g._wind_rng.seed = hash([g.rng.seed, i])
		g.wind = Wind.of_the_day(g._wind_rng)      # each on a day of its own
		g._huddle()
		g._set_state(FootballMatch.State.PLAY_CALL)
		g.call_play(g.specials[off])
		g.call_defense(g.def_specials[def])
		for t in 60 * 45:
			if g.state == FootballMatch.State.POST_PLAY:
				break
			g.step(DT)
		out.append(g.last_result)
	return out


func _report(title: String, all: Array[PlayResult], kind: String = title) -> void:
	var n := float(all.size())
	var ends := {}
	var s := {"return": 0.0, "gross": 0.0, "net": 0.0, "hang": 0.0, "blocked_pct": 0.0, "touchback_pct": 0.0, "td_pct": 0.0, "kept_pct": 0.0, "good_pct": 0.0, "gain": 0.0, "first_pct": 0.0}
	var runs := 0
	for r: PlayResult in all:
		var e := r.ending if r.ending != "" else r.type
		ends[e] = int(ends.get(e, 0)) + 1
		s["gross"] += r.kick_dist / n
		s["hang"] += r.hang / n
		s["gain"] += r.gain / n
		s["net"] += (minf(r.end_yards, 80.0) - r.start_yards) / n
		s["blocked_pct"] += 100.0 / n * float(r.blocked)
		s["touchback_pct"] += 100.0 / n * float(r.ending == "touchback")
		s["td_pct"] += 100.0 / n * float(r.ending == "return_td")
		s["kept_pct"] += 100.0 / n * float(r.ending in ["recovered", "kick_td"])
		s["good_pct"] += 100.0 / n * float(r.good)
		s["first_pct"] += 100.0 / n * float(r.outcome in ["first_down", "touchdown"])
		if r.ending in ["return", "return_td"] and not r.blocked:
			runs += 1
			s["return"] += r.return_yards
	s["return"] /= maxf(runs, 1)
	print("%-28s %s" % [title, ends])
	if kind == "fakes":
		print("    average gain %.1f   first down %.0f%%" % [s["gain"], s["first_pct"]])
	elif kind in ["fg", "drop", "fgblock"]:
		var k: PlayerData = null
		print("    good %.0f%%   blocked %.1f%%   (the curve says %.0f%%)" % [s["good_pct"], s["blocked_pct"], 100.0 * KickResolver.chance(_kicker(), KickResolver.kick_length(all[0].start_yards))])
	else:
		print("    %.1f yards, %.1f in the air, back %.1f (of %d), net %.1f   blocked %.1f%%   touchbacks %.0f%%   kept %.0f%%" % [
			s["gross"], s["hang"], s["return"], runs, s["net"], s["blocked_pct"], s["touchback_pct"], s["kept_pct"]])
	for band: Array in BANDS.get(kind, []):
		var v: float = s[band[0]]
		if v < float(band[1]) or v > float(band[2]):
			failed = true
			print("    OUT OF BAND: %s %.1f, expected %.1f to %.1f" % [band[0], v, band[1], band[2]])


func _kicker() -> PlayerData:
	var p := PlayerData.new()
	p.kick_power = 86
	p.kick_acc = 85
	return p
