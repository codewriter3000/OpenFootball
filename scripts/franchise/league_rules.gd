class_name LeagueRules
extends RefCounted
## Everything about a league that can be changed between seasons: who is in
## which division, how many games are played and against whom, how teams are
## seeded for the playoffs, and what the playoff bracket looks like.

const QUARTERS := [120.0, 180.0, 300.0, 480.0, 600.0, 900.0]
const MIN_TEAMS := 4
const MAX_TEAMS := 1000
const MAX_CONFERENCES := 8
const MAX_GAMES := 40
const MAX_MEETINGS := 8          # times two teams can be asked to meet
const SCHED_KEYS := ["games", "division_games", "conference_games", "outside_games"]

## The numbers a seeding formula can be built from.
const STATS := ["win_pct", "div_pct", "conf_pct", "pd_pg", "pf_pg", "pa_pg", "sos", "sov", "last5"]
const STAT_LABELS := {
	"win_pct": "Win %", "div_pct": "Division win %", "conf_pct": "Conference win %",
	"pd_pg": "Point difference per game", "pf_pg": "Points scored per game", "pa_pg": "Points allowed per game",
	"sos": "Strength of schedule", "sov": "Strength of victory", "last5": "Win % in the last five games",
}
const TIEBREAKERS := ["h2h", "div", "conf", "diff", "pf", "pa", "sos", "sov"]
const TB_LABELS := {
	"h2h": "Head-to-head record", "div": "Division record", "conf": "Conference record",
	"diff": "Point difference", "pf": "Points scored", "pa": "Fewest points allowed",
	"sos": "Strength of schedule", "sov": "Strength of victory",
}
const DIVISION_NAMES := ["North", "South", "East", "West", "Central", "Coastal", "Mountain", "Plains"]
const CONFERENCE_NAMES := ["Eastern", "Western", "Northern", "Southern"]

# Alignment: [{"name", "divisions": [{"name", "teams": [team ids]}]}].
# A conference may also carry "sched" (its own game numbers, used when
# `split_games` is on) and "bracket" (which shared playoff bracket it is in,
# used when `scope` is "groups").
var conferences: Array = []

# The games.
var games := 10                  # per team
var division_games := 2          # against each team in your division
var conference_games := 1        # against each other team in your conference
var outside_games := -1          # against other conferences; -1 = whatever is left over
var split_games := false         # every conference has its own four numbers
var byes := 0                    # weeks off per team
var quarter_len := 300.0         # for games you play yourself
var overtime := true             # in the regular season; off = a level game is a tie

# Seeding.
var playoff_teams := 4           # per bracket
var winners_qualify := true      # division winners are always in
var conference_berths := 0       # in a bracket conferences share: places kept for each one's best
var winners_first := true        # those two kinds are seeded above the wild cards
var points: Array = [1.0, 0.5, 0.0]     # for a win, a tie, a loss
var seed_mode := "standard"      # "standard" (record) or "formula"
var formula: Array = []          # [{"stat", "weight"}], every stat listed
var tiebreakers: Array = []      # [{"id", "on"}], in the order they are applied

# Bracket.
var scope := "league"            # "league", "conference" (one bracket each) or "groups" (shared as set)
var reseed := false              # every round: best seed left plays the worst
var rescue := false              # an odd team out is joined by the best loser, not given a bye
var rescue_by := "margin"        # the best loser: narrowest "margin", or most "points"
var host := "seed"               # "seed" or "record"
var slots: Array = []            # first-round layout as seed numbers; empty = the usual one

# Rookie draft.
var rookie_rounds := 7
var rookie_order := "standings"  # worst first, or "random"


func _init() -> void:
	for s: String in STATS:
		formula.append({"stat": s, "weight": 1.0 if s == "win_pct" else 0.0})
	for id: String in TIEBREAKERS:
		tiebreakers.append({"id": id, "on": true})


# ---------------------------------------------------------------- alignment

func team_ids() -> Array[int]:
	var out: Array[int] = []
	for c: Dictionary in conferences:
		for d: Dictionary in c["divisions"]:
			for id: int in d["teams"]:
				out.append(id)
	return out


## [conference index, division index] of a team, or [-1, -1].
func where(id: int) -> Array[int]:
	for ci in conferences.size():
		var divs: Array = conferences[ci]["divisions"]
		for di in divs.size():
			if (divs[di]["teams"] as Array).has(id):
				return [ci, di]
	return [-1, -1]


## where() for every team at once: team id -> [conference index, division
## index]. For anything that asks about many teams.
func places() -> Dictionary:
	var out := {}
	for ci in conferences.size():
		var divs: Array = conferences[ci]["divisions"]
		for di in divs.size():
			for id: int in divs[di]["teams"]:
				out[id] = [ci, di]
	return out


func same_conference(a: int, b: int) -> bool:
	return where(a)[0] == where(b)[0]


func same_division(a: int, b: int) -> bool:
	return where(a) == where(b)


func division_teams(id: int) -> Array:
	var at := where(id)
	if at[0] < 0:
		return []
	return conferences[at[0]]["divisions"][at[1]]["teams"]


func conference_teams(ci: int) -> Array[int]:
	var out: Array[int] = []
	for d: Dictionary in conferences[ci]["divisions"]:
		for id: int in d["teams"]:
			out.append(id)
	return out


func division_name(id: int) -> String:
	var at := where(id)
	if at[0] < 0:
		return ""
	return conferences[at[0]]["divisions"][at[1]]["name"]


## A fresh alignment for `ids`: two conferences from eight teams up, and
## divisions of about four. Past 64 teams there are more conferences, of about
## 32 teams, and once there are as many of those as a league can have, the
## divisions grow instead. More divisions than there are names for are only
## ever made by hand.
func align(ids: Array) -> void:
	var n := ids.size()
	var n_conf := clampi(ceili(float(n) / 32.0), 2, MAX_CONFERENCES) if n >= 8 else 1
	conferences.clear()
	var at := 0
	for ci in n_conf:
		var size := n / n_conf + (1 if ci < n % n_conf else 0)
		var n_div := clampi(int(round(float(size) / 4.0)), 1, DIVISION_NAMES.size())
		var conf := {"name": conference_name(ci) if n_conf > 1 else "League", "divisions": []}
		for di in n_div:
			var d_size := size / n_div + (1 if di < size % n_div else 0)
			var teams: Array = []
			for k in d_size:
				teams.append(int(ids[at]))
				at += 1
			(conf["divisions"] as Array).append({"name": DIVISION_NAMES[di], "teams": teams})
		conferences.append(conf)


## True if the whole league is one conference. It is then not worth a mention:
## its name is not shown, and only the divisions matter.
func single() -> bool:
	return conferences.size() < 2


## What to call a division where its conference is not already clear.
func place_name(ci: int, di: int) -> String:
	var name: String = conferences[ci]["divisions"][di]["name"]
	return name if single() else "%s %s" % [conferences[ci]["name"], name]


## True if the alignment is just as align() makes it for these teams.
func is_standard(ids: Array) -> bool:
	var usual := LeagueRules.new()
	usual.align(ids)
	if conferences.size() != usual.conferences.size():
		return false
	for ci in conferences.size():
		if (conferences[ci]["name"] != usual.conferences[ci]["name"] and not single()) or conferences[ci]["divisions"] != usual.conferences[ci]["divisions"]:
			return false
	return true


## Sensible rules for a league of these teams.
static func defaults(ids: Array) -> LeagueRules:
	var r := LeagueRules.new()
	r.align(ids)
	var n := ids.size()
	r.games = clampi(4 + n / 2, 6, 16)
	if (n * r.games) % 2 == 1:
		r.games += 1
	# As many division and conference games as fit.
	var division := 0
	var conference := 0
	for c: Dictionary in r.conferences:
		var in_conf := 0
		for d: Dictionary in c["divisions"]:
			division = maxi(division, (d["teams"] as Array).size())
			in_conf += (d["teams"] as Array).size()
		conference = maxi(conference, in_conf)
	r.division_games = 2 if 2 * (division - 1) <= r.games else 1
	r.conference_games = 1 if r.division_games * (division - 1) + (conference - division) <= r.games else 0
	r.scope = "conference" if r.conferences.size() > 1 else "league"
	var size := n / r.conferences.size()
	r.playoff_teams = clampi(int(floor(float(size) * 0.45)), 2, 8)
	return r


## What conference `i` is called until somebody renames it.
static func conference_name(i: int) -> String:
	return CONFERENCE_NAMES[i] if i < CONFERENCE_NAMES.size() else "Conference %d" % (i + 1)


func add_conference() -> void:
	if conferences.size() >= MAX_CONFERENCES:
		return
	if single() and conferences[0]["name"] == "League":
		conferences[0]["name"] = conference_name(0)
	conferences.append({"name": _unused(conferences, conference_name), "divisions": [{"name": DIVISION_NAMES[0], "teams": []}]})


## Removes a conference; its teams join the one before it (or after).
func remove_conference(ci: int) -> void:
	if conferences.size() <= 1 or ci < 0 or ci >= conferences.size():
		return
	var gone: Dictionary = conferences[ci]
	conferences.remove_at(ci)
	var into: Dictionary = conferences[maxi(ci - 1, 0)]
	var last: Dictionary = (into["divisions"] as Array).back()
	for d: Dictionary in gone["divisions"]:
		(last["teams"] as Array).append_array(d["teams"])
	_one_schedule()


## Puts every division into one conference. Where two would have the same name
## they all take their old conference's name as well.
func merge_conferences() -> void:
	if single():
		return
	var names := {}
	var count := 0
	for c: Dictionary in conferences:
		for d: Dictionary in c["divisions"]:
			names[d["name"]] = true
			count += 1
	var all: Array = []
	for c: Dictionary in conferences:
		for d: Dictionary in c["divisions"]:
			if names.size() < count:
				d["name"] = "%s %s" % [c["name"], d["name"]]
			all.append(d)
	conferences[0]["divisions"] = all
	conferences[0]["name"] = "League"
	conferences.resize(1)
	_one_schedule()


## A conference left on its own has no use for game numbers of its own: they
## become the league's.
func _one_schedule() -> void:
	if single() and split_games:
		var s := sched(0)
		split_games = false
		_set_sched(-1, s)


func add_division(ci: int) -> void:
	var divs: Array = conferences[ci]["divisions"]
	divs.append({"name": _unused(divs, division_label), "teams": []})


## Adds empty divisions to a conference, or removes its last ones, until it
## has `n`.
func set_division_count(ci: int, n: int) -> void:
	var divs: Array = conferences[ci]["divisions"]
	while divs.size() < n:
		add_division(ci)
	while divs.size() > maxi(n, 1):
		remove_division(ci, divs.size() - 1)


## What division `i` of a conference is called until somebody renames it.
static func division_label(i: int) -> String:
	return DIVISION_NAMES[i] if i < DIVISION_NAMES.size() else "Division %d" % (i + 1)


## The name for one more of `holders`: `label` of the next number, or of the
## first one after it that none of them has.
static func _unused(holders: Array, label: Callable) -> String:
	var taken := {}
	for h: Dictionary in holders:
		taken[h["name"]] = true
	for i in range(holders.size(), 2 * holders.size() + 1):
		if not taken.has(label.call(i)):
			return label.call(i)
	return label.call(holders.size())


func remove_division(ci: int, di: int) -> void:
	var divs: Array = conferences[ci]["divisions"]
	if divs.size() <= 1 or di < 0 or di >= divs.size():
		return
	var gone: Dictionary = divs[di]
	divs.remove_at(di)
	(divs[maxi(di - 1, 0)]["teams"] as Array).append_array(gone["teams"])


func move_team(id: int, ci: int, di: int) -> void:
	var at := where(id)
	if at[0] < 0 or (at[0] == ci and at[1] == di):
		return
	(conferences[at[0]]["divisions"][at[1]]["teams"] as Array).erase(id)
	(conferences[ci]["divisions"][di]["teams"] as Array).append(id)


func swap_teams(a: int, b: int) -> void:
	var wa := where(a)
	var wb := where(b)
	if wa[0] < 0 or wb[0] < 0 or a == b:
		return
	var la: Array = conferences[wa[0]]["divisions"][wa[1]]["teams"]
	var lb: Array = conferences[wb[0]]["divisions"][wb[1]]["teams"]
	var ia := la.find(a)
	var ib := lb.find(b)
	la[ia] = b
	lb[ib] = a


## Spreads the teams evenly over the divisions that exist, keeping the order.
func balance() -> void:
	var ids := team_ids()
	var all_divs: Array = []
	for c: Dictionary in conferences:
		for d: Dictionary in c["divisions"]:
			(d["teams"] as Array).clear()
			all_divs.append(d)
	var n := ids.size()
	var at := 0
	for i in all_divs.size():
		var size := n / all_divs.size() + (1 if i < n % all_divs.size() else 0)
		for k in size:
			(all_divs[i]["teams"] as Array).append(ids[at])
			at += 1


## Makes the alignment hold exactly `ids`: teams that have gone are dropped
## and new ones join the smallest division.
func sync_teams(ids: Array) -> void:
	for c: Dictionary in conferences:
		for d: Dictionary in c["divisions"]:
			var keep: Array = []
			for id: int in d["teams"]:
				if ids.has(id):
					keep.append(id)
			d["teams"] = keep
	var have := team_ids()
	for id: int in ids:
		if have.has(id):
			continue
		var best: Dictionary = {}
		for c: Dictionary in conferences:
			for d: Dictionary in c["divisions"]:
				if best.is_empty() or (d["teams"] as Array).size() < (best["teams"] as Array).size():
					best = d
		(best["teams"] as Array).append(id)


# -------------------------------------------------------------------- games

## The four game numbers that apply to conference `ci`: its own when every
## conference has its own, otherwise the league's (also for `ci` = -1).
func sched(ci: int = -1) -> Dictionary:
	var out := {"games": games, "division_games": division_games, "conference_games": conference_games, "outside_games": outside_games}
	if split_games and ci >= 0 and ci < conferences.size():
		var own: Dictionary = conferences[ci].get("sched", {})
		for key: String in SCHED_KEYS:
			if own.has(key):
				out[key] = int(own[key])
	return out


func _set_sched(ci: int, s: Dictionary) -> void:
	if split_games and ci >= 0 and ci < conferences.size():
		conferences[ci]["sched"] = s.duplicate()
	else:
		for key: String in SCHED_KEYS:
			set(key, int(s[key]))


## Switches between one set of numbers and one per conference. Going to one
## each, every conference starts from the league's numbers.
func set_split_games(on: bool) -> void:
	split_games = on and conferences.size() > 1
	if split_games:
		for c: Dictionary in conferences:
			if not c.has("sched"):
				c["sched"] = sched(-1)


func most_games() -> int:
	var most := games
	if split_games:
		most = 0
		for ci in conferences.size():
			most = maxi(most, int(sched(ci)["games"]))
	return most


## The games a team needs for everything `s` asks of conference `ci` (of the
## biggest conference for -1): its division rivals and conference opponents
## the stated number of times each, and its games outside.
func asked_games(ci: int, s: Dictionary) -> int:
	var most := 0
	for i in conferences.size():
		if ci >= 0 and i != ci:
			continue
		var in_conf := conference_teams(i).size()
		for d: Dictionary in conferences[i]["divisions"]:
			var in_div := (d["teams"] as Array).size()
			if in_div == 0:
				continue
			most = maxi(most, int(s["division_games"]) * (in_div - 1) + int(s["conference_games"]) * (in_conf - in_div))
	return most + maxi(int(s["outside_games"]), 0)


## Moves one of the game numbers up or down. Asking for more meetings makes
## the season longer when it has to, so nothing asked for is left out.
func step_sched(ci: int, key: String, by: int) -> void:
	var s := sched(ci)
	match key:
		"games":
			s[key] = clampi(int(s[key]) + by, 1, MAX_GAMES)
		"outside_games":
			s[key] = clampi(int(s[key]) + by, -1, MAX_GAMES)
		_:
			s[key] = clampi(int(s[key]) + by, 0, MAX_MEETINGS)
	if by > 0 and key != "games":
		s["games"] = clampi(maxi(int(s["games"]), asked_games(ci, s)), 1, MAX_GAMES)
	_set_sched(ci, s)


# ------------------------------------------------------------------ bracket

## The groups that each get a bracket: [{"name", "teams", "conferences"}].
## One for the league, one for every conference, or conferences sharing
## brackets as their "bracket" numbers say.
func scopes() -> Array:
	var out: Array = []
	if scope == "conference" and conferences.size() > 1:
		for ci in conferences.size():
			out.append({"name": conferences[ci]["name"], "teams": conference_teams(ci), "conferences": [ci]})
	elif scope == "groups" and conferences.size() > 2:
		var at := {}
		for ci in conferences.size():
			var g := bracket_of(ci)
			if not at.has(g):
				at[g] = out.size()
				out.append({"name": "", "teams": [], "conferences": []})
			var group: Dictionary = out[at[g]]
			(group["conferences"] as Array).append(ci)
			(group["teams"] as Array).append_array(conference_teams(ci))
			group["name"] = conferences[ci]["name"] if String(group["name"]) == "" else "%s & %s" % [group["name"], conferences[ci]["name"]]
	if out.size() < 2:
		var all: Array = range(conferences.size())
		out = [{"name": "League", "teams": team_ids(), "conferences": all}]
	return out


## Which shared bracket a conference is in when `scope` is "groups".
func bracket_of(ci: int) -> int:
	return clampi(int(conferences[ci].get("bracket", ci)), 0, conferences.size() - 1)


## Moves a conference to the next bracket.
func next_bracket(ci: int) -> void:
	conferences[ci]["bracket"] = (bracket_of(ci) + 1) % conferences.size()


## True if any bracket takes teams from more than one conference.
func shares_brackets() -> bool:
	for s: Dictionary in scopes():
		if (s["conferences"] as Array).size() > 1:
			return true
	return false


## How many teams a bracket for `count` teams takes.
func field_size(count: int) -> int:
	return clampi(playoff_teams, 2, maxi(count, 2))


## "" when an odd team out gets a bye, otherwise how the loser who comes
## back is chosen.
func rescue_rule() -> String:
	return rescue_by if rescue else ""


static func bracket_size(field: int) -> int:
	var p := 2
	while p < field:
		p *= 2
	return p


## Places in the first round for a field of `field`. Byes fill a bracket up
## to a power of two; with the rescue rule only an odd field has one.
func slots_for(field: int) -> int:
	return field + field % 2 if rescue else bracket_size(field)


## 1 v 8, 4 v 5, 2 v 7, 3 v 6 and so on, as seed numbers in bracket order:
## the best seed plays the worst, and the games are ordered so the top seeds
## are kept apart for as long as possible. `size` is rounded up to even.
static func standard_slots(size: int) -> Array:
	var games := maxi((size + 1) / 2, 1)
	var tops: Array = [1]
	while tops.size() < games:
		var next: Array = []
		var total := tops.size() * 2 + 1
		for s: int in tops:
			next.append(s)
			next.append(total - s)
		tops = next
	var out: Array = []
	for s: int in tops:
		if s <= games:
			out.append(s)
			out.append(games * 2 + 1 - s)
	return out


## The first-round layout for a field of `field` teams: the hand-made one if
## it still fits, otherwise the usual one. Seed numbers above `field` are byes.
func layout(field: int) -> Array:
	var size := slots_for(field)
	if slots.size() == size:
		var seen := {}
		for s: Variant in slots:
			seen[int(s)] = true
		if seen.size() == size:
			var out: Array = []
			for s: Variant in slots:
				out.append(int(s))
			return out
	return standard_slots(size)


# --------------------------------------------------------------- validation

func tiebreaker_order() -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in tiebreakers:
		if bool(t["on"]):
			out.append(String(t["id"]))
	return out


## What stops a season starting under these rules, in plain words.
func problems(ids: Array) -> Array[String]:
	var out: Array[String] = []
	var placed := team_ids()
	var times := {}
	for id: int in placed:
		times[id] = int(times.get(id, 0)) + 1
	for id: int in ids:
		if int(times.get(id, 0)) != 1:
			out.append("Every team must be in exactly one division.")
			break
	if placed.size() != ids.size() and out.is_empty():
		out.append("The alignment lists a team that is not in the league.")
	for ci in conferences.size():
		var divs: Array = conferences[ci]["divisions"]
		for di in divs.size():
			if (divs[di]["teams"] as Array).is_empty():
				out.append("%s has no teams. Move a team in or remove the division." % place_name(ci, di))
	if games < 1:
		out.append("Each team must play at least one game.")
	for s: Dictionary in scopes():
		var count := (s["teams"] as Array).size()
		if count < 2:
			out.append("%s needs at least two teams to hold a playoff." % s["name"])
		var kept := conference_berths * (s["conferences"] as Array).size()
		if (s["conferences"] as Array).size() > 1 and kept > field_size(count):
			out.append("The %s bracket takes %d teams but %d places are kept for its conferences. Keep fewer or take more teams." % [
				s["name"], field_size(count), kept])
	if seed_mode == "formula":
		var any := false
		for f: Dictionary in formula:
			if absf(float(f["weight"])) > 0.0001:
				any = true
		if not any:
			out.append("The seeding formula has no weights. Give at least one number a weight.")
	return out


# ----------------------------------------------------------------- save/load

func to_dict() -> Dictionary:
	return {
		"conferences": conferences.duplicate(true),
		"games": games, "division_games": division_games, "conference_games": conference_games, "byes": byes,
		"outside_games": outside_games, "split_games": split_games,
		"conference_berths": conference_berths, "rescue": rescue, "rescue_by": rescue_by,
		"quarter_len": quarter_len, "overtime": overtime,
		"playoff_teams": playoff_teams, "winners_qualify": winners_qualify, "winners_first": winners_first,
		"points": points.duplicate(), "seed_mode": seed_mode,
		"formula": formula.duplicate(true), "tiebreakers": tiebreakers.duplicate(true),
		"scope": scope, "reseed": reseed, "host": host, "slots": slots.duplicate(),
		"rookie_rounds": rookie_rounds, "rookie_order": rookie_order,
	}


static func from_dict(d: Dictionary) -> LeagueRules:
	var r := LeagueRules.new()
	r.conferences = []
	for c: Dictionary in d.get("conferences", []):
		var divs: Array = []
		for dv: Dictionary in c.get("divisions", []):
			var teams: Array = []
			for id: Variant in dv.get("teams", []):
				teams.append(int(id))
			divs.append({"name": String(dv.get("name", "")), "teams": teams})
		var conf := {"name": String(c.get("name", "")), "divisions": divs}
		if c.has("bracket"):
			conf["bracket"] = int(c["bracket"])
		if c.get("sched") is Dictionary:
			var own := {}
			for key: String in SCHED_KEYS:
				own[key] = int((c["sched"] as Dictionary).get(key, d.get(key, -1 if key == "outside_games" else 0)))
			conf["sched"] = own
		r.conferences.append(conf)
	r.games = int(d.get("games", r.games))
	r.division_games = int(d.get("division_games", r.division_games))
	r.conference_games = int(d.get("conference_games", r.conference_games))
	r.byes = int(d.get("byes", r.byes))
	r.outside_games = int(d.get("outside_games", r.outside_games))
	r.split_games = bool(d.get("split_games", r.split_games))
	r.conference_berths = int(d.get("conference_berths", r.conference_berths))
	r.rescue = bool(d.get("rescue", r.rescue))
	r.rescue_by = String(d.get("rescue_by", r.rescue_by))
	r.quarter_len = float(d.get("quarter_len", r.quarter_len))
	r.overtime = bool(d.get("overtime", r.overtime))
	r.playoff_teams = int(d.get("playoff_teams", r.playoff_teams))
	r.winners_qualify = bool(d.get("winners_qualify", r.winners_qualify))
	r.winners_first = bool(d.get("winners_first", r.winners_first))
	var pts: Array = d.get("points", r.points)
	if pts.size() == 3:
		r.points = [float(pts[0]), float(pts[1]), float(pts[2])]
	r.seed_mode = String(d.get("seed_mode", r.seed_mode))
	# Stats and tiebreakers added since the file was written keep their defaults.
	for f: Dictionary in d.get("formula", []):
		for mine: Dictionary in r.formula:
			if mine["stat"] == String(f.get("stat", "")):
				mine["weight"] = float(f.get("weight", 0.0))
	var order: Array = []
	for t: Dictionary in d.get("tiebreakers", []):
		var id := String(t.get("id", ""))
		if id in TIEBREAKERS:
			order.append({"id": id, "on": bool(t.get("on", true))})
	for mine: Dictionary in r.tiebreakers:
		var found := false
		for t: Dictionary in order:
			if t["id"] == mine["id"]:
				found = true
		if not found:
			order.append(mine)
	r.tiebreakers = order
	r.scope = String(d.get("scope", r.scope))
	r.reseed = bool(d.get("reseed", r.reseed))
	r.host = String(d.get("host", r.host))
	r.slots = []
	for s: Variant in d.get("slots", []):
		r.slots.append(int(s))
	r.rookie_rounds = int(d.get("rookie_rounds", r.rookie_rounds))
	r.rookie_order = String(d.get("rookie_order", r.rookie_order))
	return r
