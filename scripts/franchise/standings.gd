class_name Standings
extends RefCounted
## The league table, worked out from the games played so far, and the ranking
## rules: points or a custom formula first, then the tiebreakers in order.

var rules: LeagueRules
var rows := {}                   # team id -> row
var places := {}                 # team id -> [conference, division], from LeagueRules.places()
var coin := 0                    # settles what nothing else can, the same way every time


static func blank(id: int) -> Dictionary:
	return {
		"id": id, "w": 0, "l": 0, "t": 0, "pf": 0, "pa": 0,
		"dw": 0, "dl": 0, "dt": 0, "cw": 0, "cl": 0, "ct": 0,
		"opp": [], "beat": [], "seq": [], "h2h": {},
	}


## `weeks` is a schedule from ScheduleMaker; only finished games count.
static func compute(p_rules: LeagueRules, weeks: Array, p_coin: int = 0) -> Standings:
	var s := Standings.new()
	s.rules = p_rules
	s.coin = p_coin
	s.places = p_rules.places()
	for id: int in p_rules.team_ids():
		s.rows[id] = blank(id)
	for week: Array in weeks:
		for g: Dictionary in week:
			if bool(g["done"]):
				s.add(int(g["h"]), int(g["a"]), int(g["hs"]), int(g["as"]))
	return s


func add(home: int, away: int, hs: int, as_: int) -> void:
	if not rows.has(home) or not rows.has(away):
		return
	_one(home, away, hs, as_)
	_one(away, home, as_, hs)


func _one(me: int, them: int, mine: int, theirs: int) -> void:
	var r: Dictionary = rows[me]
	var res := "t"
	if mine > theirs:
		res = "w"
	elif mine < theirs:
		res = "l"
	r[res] += 1
	r["pf"] += mine
	r["pa"] += theirs
	var here: Array = places[me]
	var there: Array = places[them]
	if here[0] == there[0]:
		r["c" + res] += 1
		if here[1] == there[1]:
			r["d" + res] += 1
	(r["opp"] as Array).append(them)
	(r["seq"] as Array).append(res)
	if res == "w":
		(r["beat"] as Array).append(them)
	var h: Dictionary = r["h2h"]
	if not h.has(them):
		h[them] = [0, 0, 0]
	h[them][["w", "l", "t"].find(res)] += 1


static func _pct(w: int, l: int, t: int) -> float:
	var g := w + l + t
	return 0.0 if g == 0 else (float(w) + 0.5 * float(t)) / float(g)


func games(id: int) -> int:
	var r: Dictionary = rows[id]
	return int(r["w"]) + int(r["l"]) + int(r["t"])


func win_pct(id: int) -> float:
	var r: Dictionary = rows[id]
	return _pct(r["w"], r["l"], r["t"])


func record(id: int) -> String:
	var r: Dictionary = rows[id]
	if int(r["t"]) > 0:
		return "%d-%d-%d" % [r["w"], r["l"], r["t"]]
	return "%d-%d" % [r["w"], r["l"]]


func streak(id: int) -> String:
	var seq: Array = rows[id]["seq"]
	if seq.is_empty():
		return "-"
	var kind: String = seq.back()
	var n := 0
	for i in range(seq.size() - 1, -1, -1):
		if seq[i] != kind:
			break
		n += 1
	return "%s%d" % [kind.to_upper(), n]


## Table points under the league's win / tie / loss values.
func table_points(id: int) -> float:
	var r: Dictionary = rows[id]
	return float(r["w"]) * float(rules.points[0]) + float(r["t"]) * float(rules.points[1]) + float(r["l"]) * float(rules.points[2])


## One of the LeagueRules.STATS for a team.
func stat(id: int, what: String) -> float:
	var r: Dictionary = rows[id]
	var g := float(maxi(games(id), 1))
	match what:
		"win_pct":
			return win_pct(id)
		"div_pct":
			return _pct(r["dw"], r["dl"], r["dt"])
		"conf_pct":
			return _pct(r["cw"], r["cl"], r["ct"])
		"pf_pg":
			return float(r["pf"]) / g
		"pa_pg":
			return float(r["pa"]) / g
		"pd_pg":
			return float(int(r["pf"]) - int(r["pa"])) / g
		"sos":
			return _mean_pct(r["opp"])
		"sov":
			return _mean_pct(r["beat"])
		"last5":
			var seq: Array = r["seq"]
			var w := 0
			var l := 0
			var t := 0
			for i in range(maxi(0, seq.size() - 5), seq.size()):
				match seq[i]:
					"w":
						w += 1
					"l":
						l += 1
					_:
						t += 1
			return _pct(w, l, t)
	return 0.0


func _mean_pct(ids: Array) -> float:
	if ids.is_empty():
		return 0.0
	var total := 0.0
	for id: int in ids:
		total += win_pct(id)
	return total / float(ids.size())


## The number teams are ranked by before any tiebreaker: table points per
## game, or the league's own formula.
func score(id: int) -> float:
	if rules.seed_mode == "formula":
		var total := 0.0
		for f: Dictionary in rules.formula:
			var w := float(f["weight"])
			if absf(w) > 0.0001:
				total += w * stat(id, f["stat"])
		return total
	return table_points(id) / float(maxi(games(id), 1))


func _tie_value(id: int, what: String, group: Array) -> float:
	var r: Dictionary = rows[id]
	match what:
		"h2h":
			var w := 0
			var l := 0
			var t := 0
			var h: Dictionary = r["h2h"]
			for other: int in group:
				if other != id and h.has(other):
					w += int(h[other][0])
					l += int(h[other][1])
					t += int(h[other][2])
			return 0.5 if w + l + t == 0 else _pct(w, l, t)
		"div":
			return stat(id, "div_pct")
		"conf":
			return stat(id, "conf_pct")
		"diff":
			return float(int(r["pf"]) - int(r["pa"]))
		"pf":
			return float(r["pf"])
		"pa":
			return -float(r["pa"])
		"sos":
			return stat(id, "sos")
		"sov":
			return stat(id, "sov")
	return 0.0


## `ids` from best to worst.
func rank(ids: Array) -> Array[int]:
	var scored: Array = []
	for id: int in ids:
		scored.append([score(id), id])
	var out: Array[int] = []
	for group: Array in _split(scored):
		out.append_array(_break(group, 0))
	return out


## Sorts [value, id] pairs from high to low and returns the ids in groups of
## equal value.
func _split(scored: Array) -> Array:
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] > b[0] if absf(float(a[0]) - float(b[0])) > 0.000001 else int(a[1]) < int(b[1]))
	var groups: Array = []
	for e: Array in scored:
		if not groups.is_empty() and absf(float(e[0]) - float(groups.back()[0])) <= 0.000001:
			(groups.back()[1] as Array).append(int(e[1]))
		else:
			groups.append([float(e[0]), [int(e[1])]])
	var out: Array = []
	for g: Array in groups:
		out.append(g[1])
	return out


func _break(group: Array, from: int) -> Array[int]:
	var out: Array[int] = []
	if group.size() <= 1:
		out.assign(group)
		return out
	var order := rules.tiebreaker_order()
	if from >= order.size():
		var flipped: Array = []
		for id: int in group:
			flipped.append([float(hash([coin, id]) % 1000003), id])
		for g: Array in _split(flipped):
			for id: int in g:
				out.append(id)
		return out
	var scored: Array = []
	for id: int in group:
		scored.append([_tie_value(id, order[from], group), id])
	for sub: Array in _split(scored):
		out.append_array(_break(sub, from + 1))
	return out


## The best team in each division of the conference(s) that `ids` covers.
func division_winners(ids: Array) -> Array[int]:
	var out: Array[int] = []
	for c: Dictionary in rules.conferences:
		for d: Dictionary in c["divisions"]:
			var teams: Array = d["teams"]
			if teams.is_empty() or not ids.has(teams[0]):
				continue
			out.append(rank(teams)[0])
	return out
