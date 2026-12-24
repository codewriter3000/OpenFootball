extends RefCounted
## Turns the log of a batch of simulated plays into tables: how runs came out
## (overall, by the kind of run, by the defense called against them and by the
## number of men in the box), who made the tackles, and how dropbacks went by
## the number of rushers.
##
## Shared by sim_drives.gd and sim_games.gd, which print it and can write the
## same numbers to a JSON file. Load it with preload: it is not a named class.

const SHORT := 0.5               # a carry of this or less went nowhere
const BIG := 10.0                # and these are the long ones
const HUGE := 20.0
const RUSH_GROUPS := ["3", "4", "5", "6+"]


## Everything in the report, as plain numbers, lists and dictionaries. Shares
## are percentages. A mean nothing went into is null.
static func build(log: Array[PlayResult]) -> Dictionary:
	var runs: Array[PlayResult] = []
	var drops: Array[PlayResult] = []
	var tries := 0
	for r: PlayResult in log:
		if r.outcome in ["try_good", "try_failed"]:
			tries += 1          # a try gains no yards whatever happens on it
			continue
		if r.is_carry():
			runs.append(r)
		elif r.is_dropback():
			drops.append(r)

	var by_type := {}
	var by_call := {}        # the call's id -> the carries against it
	var called := {}         # the call's id -> its name and formation
	var by_box := {}
	var by_role := {}
	var by_group := {}
	var by_fit := {}
	var tackles := 0
	# How many defenders had each kind of play wrong, a play.
	var read_n := {}
	var read_wrong := {}
	for r: PlayResult in log:
		if r.fooled < 0:
			continue
		var what := fake_label(r)
		read_n[what] = int(read_n.get(what, 0)) + 1
		read_wrong[what] = int(read_wrong.get(what, 0)) + r.fooled
	var fooled := {}
	for what: String in read_n:
		fooled[what] = {"plays": read_n[what], "per_play": float(read_wrong[what]) / int(read_n[what])}
	for r: PlayResult in runs:
		_add(by_type, r.run_type, r)
		_add(by_call, call_key(r), r)
		called[call_key(r)] = call_label(r)
		_add(by_box, str(r.box), r)
		if r.tackler != "":
			tackles += 1
			by_role[r.tackler] = int(by_role.get(r.tackler, 0)) + 1
			by_group[r.tackler_pos] = int(by_group.get(r.tackler_pos, 0)) + 1
			var fit := r.tackler_fit if r.tackler_fit != "" else "none"
			by_fit[fit] = int(by_fit.get(fit, 0)) + 1

	var by_rush := {}
	for key: String in RUSH_GROUPS:
		var none: Array[PlayResult] = []
		by_rush[key] = none
	for r: PlayResult in drops:
		_add(by_rush, rush_group(r.rushers), r)
	var pass_rows := {}
	for key: String in RUSH_GROUPS:
		pass_rows[key] = pass_row(by_rush[key])

	return {
		"plays": log.size(), "tries_left_out": tries,
		"runs": {
			"overall": run_row(runs),
			"by_type": _rows(by_type),
			"by_call": _rows(labelled(by_call, called)),
			"by_box": _rows(by_box),
			"tackles": {
				"made": tackles, "no_tackler": runs.size() - tackles,
				"by_role": _shares(by_role, tackles),
				"by_group": _shares(by_group, tackles),
				"by_fit": _shares(by_fit, tackles),
			},
		},
		"fooled": fooled,
		"passes": {"overall": pass_row(drops), "by_rushers": pass_rows},
	}


## What a play is counted as when asking how many defenders it fooled: a pass
## with a run fake, the run it was drawn up as, or a plain pass.
static func fake_label(r: PlayResult) -> String:
	if r.fake:
		return "play_action"
	return r.run_type if r.run_type != "" else "pass"


## "Cover 3 [4-3 Base]": two calls of one name in different formations are
## different calls.
static func call_label(r: PlayResult) -> String:
	return "%s [%s]" % [r.def_name, r.def_formation]


## What plays against one call are counted under: the call's id, or for a
## play written down before calls had ids, its name and formation.
static func call_key(r: PlayResult) -> String:
	return r.def_id if r.def_id != "" else call_label(r)


## Groups that were gathered by id, under the names they are read by. Two
## ids that would be read the same (a call of the player's own in a formation
## of theirs, and the game's call of that name in its formation of that name)
## each have their id after the name.
static func labelled(groups: Dictionary, names: Dictionary) -> Dictionary:
	var uses := {}
	for key: String in groups:
		uses[names[key]] = int(uses.get(names[key], 0)) + 1
	var out := {}
	for key: String in groups:
		var label: String = names[key]
		if int(uses[label]) > 1:
			label = "%s (%s)" % [label, key.replace("\n", " ")]
		out[label] = groups[key]
	return out


static func rush_group(rushers: int) -> String:
	if rushers <= 3:
		return "3"
	return "6+" if rushers >= 6 else str(rushers)


static func _add(groups: Dictionary, key: String, r: PlayResult) -> void:
	if not groups.has(key):
		var fresh: Array[PlayResult] = []
		groups[key] = fresh
	(groups[key] as Array).append(r)


static func _rows(groups: Dictionary) -> Dictionary:
	var out := {}
	for key: String in groups:
		out[key] = run_row(groups[key])
	return out


static func _shares(counts: Dictionary, total: int) -> Dictionary:
	var out := {}
	for key: String in counts:
		out[key] = {"n": counts[key], "share": 100.0 * int(counts[key]) / maxf(total, 1)}
	return out


## One line of the run table.
static func run_row(runs: Array[PlayResult]) -> Dictionary:
	var gains: Array[float] = []
	var total := 0.0
	var short := 0
	var none := 0
	var lost := 0
	var big := 0
	var huge := 0
	var met := 0
	var depth := 0.0
	var after := 0.0
	var missed := 0
	var holes := 0
	var filled := 0
	for r: PlayResult in runs:
		if r.hole_gap != 0:
			holes += 1
			filled += int(r.hole_filled)
		gains.append(r.gain)
		total += r.gain
		short += int(r.gain <= SHORT)
		none += int(r.gain <= 0.0)
		lost += int(r.gain < 0.0)
		big += int(r.gain >= BIG)
		huge += int(r.gain >= HUGE)
		missed += r.missed
		if not is_nan(r.contact_depth):
			met += 1
			depth += r.contact_depth
			after += r.yards_after_contact
	var n := maxf(runs.size(), 1)
	return {
		"carries": runs.size(),
		"mean": total / n,
		"median": median(gains),
		"pct_half_or_less": 100.0 * short / n,
		"pct_zero_or_less": 100.0 * none / n,
		"pct_lost": 100.0 * lost / n,
		"pct_10_plus": 100.0 * big / n,
		"pct_20_plus": 100.0 * huge / n,
		"contacted": met,
		"contact_depth": depth / met if met > 0 else null,
		"yards_after_contact": after / met if met > 0 else null,
		"missed_per_carry": missed / n,
		"holes": holes,
		"pct_hole_filled": 100.0 * filled / holes if holes > 0 else null,
	}


## One line of the dropback table. A free rusher is counted only over the
## dropbacks the line pass-blocked for: on an RPO it run-blocks, and nobody
## can be left free by a protection that was never set.
static func pass_row(drops: Array[PlayResult]) -> Dictionary:
	var att := 0
	var comp := 0
	var ints := 0
	var sacks := 0
	var scrambles := 0
	var pressures := 0
	var guarded := 0
	var free := 0
	var thrown := 0
	var throw_time := 0.0
	for r: PlayResult in drops:
		match r.type:
			"complete":
				att += 1
				comp += 1
			"incomplete":
				att += 1
			"interception":
				att += 1
				ints += 1
			"sack":
				sacks += 1
			"run":
				scrambles += 1
		pressures += int(r.pressure)
		if r.is_protected():
			guarded += 1
			free += int(r.free_rusher != "")
		if r.throw_t >= 0.0:
			thrown += 1
			throw_time += r.throw_t
	var n := maxf(drops.size(), 1)
	return {
		"dropbacks": drops.size(), "attempts": att, "completions": comp, "interceptions": ints,
		"sacks": sacks, "scrambles": scrambles, "pressures": pressures,
		"protected": guarded, "free_rushers": free,
		"pressure_pct": 100.0 * pressures / n,
		"sack_pct": 100.0 * sacks / n,
		"completion_pct": 100.0 * comp / maxf(att, 1),
		"free_rusher_pct": 100.0 * free / guarded if guarded > 0 else null,
		"time_to_throw": throw_time / thrown if thrown > 0 else null,
	}


static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var v := values.duplicate()
	v.sort()
	var mid := v.size() / 2
	if v.size() % 2 == 1:
		return v[mid]
	return (v[mid - 1] + v[mid]) * 0.5


# ------------------------------------------------------------------ printing

static func show(report: Dictionary) -> void:
	var runs: Dictionary = report["runs"]
	print("")
	print("  called runs (an RPO handed off or kept is a carry; a scramble is not; %d tries left out):" % report["tries_left_out"])
	print("    %-30s %5s %6s %6s %7s %6s %6s %6s %6s %8s %7s %7s" % [
		"", "n", "avg", "median", "<=0.5", "<=0", "<0", "10+", "20+", "contact", "missed", "filled"])
	_run_line("all", runs["overall"])
	print("   by run:")
	for key: String in _by_size(runs["by_type"], "carries"):
		_run_line(key, runs["by_type"][key])
	print("   by defensive call:")
	for key: String in _by_size(runs["by_call"], "carries"):
		_run_line(key, runs["by_call"][key])
	print("   by men in the box:")
	var boxes: Array = (runs["by_box"] as Dictionary).keys()
	boxes.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for key: String in boxes:
		_run_line(key, runs["by_box"][key])

	var t: Dictionary = runs["tackles"]
	print("")
	print("  tackles on called runs: %d by a defender, %d runs ended without one" % [t["made"], t["no_tackler"]])
	print("    by role:   %s" % _share_text(t["by_role"]))
	print("    by group:  %s" % _share_text(t["by_group"]))
	print("    by fit:    %s" % _share_text(t.get("by_fit", {})))
	var fooled: Dictionary = report.get("fooled", {})
	if not fooled.is_empty():
		print("")
		print("  defenders who had the play wrong %.1f seconds in, a play (\"filled\" above is the share" % FootballMatch.FOOLED_AT)
		print("  of runs that crossed the line through a gap whose man was standing in it):")
		for what: String in _by_size(fooled, "plays"):
			print("    %-30s %5d %6.2f" % [what, fooled[what]["plays"], fooled[what]["per_play"]])

	var passes: Dictionary = report["passes"]
	print("")
	print("  dropbacks (thrown, sacked or scrambled) by the number of rushers; a free rusher is")
	print("  counted over the %d of them the line pass-blocked for (on an RPO it run-blocks):" % passes["overall"]["protected"])
	print("    %-8s %5s %10s %7s %7s %9s %12s" % ["rushers", "n", "pressure", "sack", "comp", "to throw", "free rusher"])
	_pass_line("all", passes["overall"])
	for key: String in RUSH_GROUPS:
		_pass_line(key, passes["by_rushers"][key])


static func _run_line(label: String, row: Dictionary) -> void:
	var filled := "-" if row.get("pct_hole_filled") == null else "%.0f%%" % row["pct_hole_filled"]
	print("    %-30s %5d %6.2f %6.1f %6.1f%% %5.1f%% %5.1f%% %5.1f%% %5.1f%% %8s %7.2f %7s" % [
		label, row["carries"], row["mean"], row["median"], row["pct_half_or_less"], row["pct_zero_or_less"],
		row["pct_lost"], row["pct_10_plus"], row["pct_20_plus"], _num(row["contact_depth"]), row["missed_per_carry"], filled])


static func _pass_line(label: String, row: Dictionary) -> void:
	var to_throw := "-" if row["time_to_throw"] == null else "%.2fs" % float(row["time_to_throw"])
	var free := "-" if row["free_rusher_pct"] == null else "%.1f%%" % float(row["free_rusher_pct"])
	print("    %-8s %5d %9.1f%% %6.1f%% %6.1f%% %9s %12s" % [
		label, row["dropbacks"], row["pressure_pct"], row["sack_pct"], row["completion_pct"],
		to_throw, free])


static func _num(v: Variant) -> String:
	return "-" if v == null else "%.2f" % float(v)


## Keys with the biggest count first, and by name where they are level.
static func _by_size(rows: Dictionary, count: String) -> Array:
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var na: int = rows[a][count]
		var nb: int = rows[b][count]
		return na > nb if na != nb else a < b)
	return keys


static func _share_text(shares: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in _by_size(shares, "n"):
		parts.append("%s %.1f%%" % [key, shares[key]["share"]])
	return "nobody" if parts.is_empty() else "   ".join(parts)


# ------------------------------------------------------------------ saving

## Writes `data` to `path` as JSON. Returns false, and says why, if it cannot.
static func save_json(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("Could not write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true
