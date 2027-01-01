class_name DefPersonnel
extends RefCounted
## Who is on the field without the ball: how many linemen, linebackers and
## defensive backs. The eleven places stay what they are (DE1 to SS); a
## grouping only says which of them somebody off the bench takes for the play.
## See Personnel for the same on the other side.
##
## A grouping is written the way people say it, "4-2-5": linemen, linebackers
## and backs. Any mix of eleven will do.

const USUAL := "4-3-4"
const ELEVEN := 11
const KINDS := ["DL", "LB", "DB"]
## Everybody who can come on. New ones go at the end, as in Personnel.BENCH.
const BENCH := [
	"DL5", "DL6", "DL7", "DL8", "DL9", "DL10", "DL11",
	"LB4", "LB5", "LB6", "LB7", "LB8", "LB9", "LB10", "LB11",
	"DB5", "DB6", "DB7", "DB8", "DB9", "DB10", "DB11",
]
## The places of each kind, in the order the men in them go off.
const OFF := {"DL": ["DE2", "DE1", "DT2", "DT1"], "LB": ["SLB", "WLB", "MLB"], "DB": ["SS", "FS", "CB2", "CB1"]}


## Whether this is a grouping at all: three figures that add up to eleven.
static func known(group: String) -> bool:
	var parts := group.split("-")
	if parts.size() != 3:
		return false
	var sum := 0
	for x in parts:
		if not x.is_valid_int() or str(int(x)) != x:
			return false
		sum += int(x)
	return sum == ELEVEN


## The grouping with this many linemen, linebackers and backs.
static func named(linemen: int, linebackers: int, backs: int) -> String:
	return "%d-%d-%d" % [linemen, linebackers, backs]


## How many of each a grouping asks for: {"DL", "LB", "DB"}.
static func wants(group: String) -> Dictionary:
	var g := (group if known(group) else USUAL).split("-")
	return {"DL": int(g[0]), "LB": int(g[1]), "DB": int(g[2])}


## A grouping with `n` of one kind where there were more or fewer. The
## linebackers make up the difference, or the backs when it is the linebackers
## that change, and only then whoever is left.
static func changed(group: String, pos: String, n: int) -> String:
	var now := wants(group)
	now[pos] = clampi(n, 0, ELEVEN)
	for other: String in {"DL": ["LB", "DB"], "LB": ["DB", "DL"], "DB": ["LB", "DL"]}[pos]:
		var over: int = now["DL"] + now["LB"] + now["DB"] - ELEVEN
		now[other] = maxi(0, now[other] - over)
	return named(now["DL"], now["LB"], now["DB"])


## The places somebody off the bench takes: place -> who (see BENCH). With
## fewer than four linemen a linebacker stands up in the open place on the
## line, as long as there are any, so a 3-3-5 still has four on the line and
## its fifth back is out where a linebacker was.
static func subs(group: String) -> Dictionary:
	var n := wants(group)
	var edge := mini(maxi(0, 4 - int(n["DL"])), n["LB"])
	var stay := {"DL": mini(4, n["DL"]), "LB": mini(3, int(n["LB"]) - edge), "DB": mini(4, n["DB"])}
	var coming := {}
	for pos: String in KINDS:
		var first: int = OFF[pos].size() + 1
		coming[pos] = range(first, first + int(n[pos]) - int(stay[pos])).map(func(i: int) -> String: return pos + str(i))
	var out := {}
	for pos: String in KINDS:
		var open: Array = OFF[pos].slice(0, OFF[pos].size() - int(stay[pos]))
		for place: String in open:
			for other: String in {"DL": ["LB", "DB"], "LB": ["DL", "DB"], "DB": ["LB", "DL"]}[pos]:
				if not coming[other].is_empty():
					out[place] = coming[other].pop_front()
					break
	return out


## The grouping a call is run from: its own if it has one, or the usual men. A
## kicking unit has men of its own.
static func of(p: DefPlayData) -> String:
	return p.group if p != null and p.unit == "" and known(p.group) else USUAL


## What kind of man a grouping has in a place: "DL", "LB" or "DB".
static func kind(group: String, role: String) -> String:
	var man: String = subs(group).get(role, "")
	if man != "":
		return man.left(2)
	for pos: String in KINDS:
		if role in OFF[pos]:
			return pos
	return ""


## A grouping in words, as it is on any team: "4-2-5:  4 DL, 2 LB, 5 DB".
static func label(group: String) -> String:
	var n := wants(group)
	var parts: Array[String] = []
	for pos: String in KINDS:
		if int(n[pos]) > 0:
			parts.append("%d %s" % [n[pos], pos])
	return "%s:  %s" % [group if known(group) else USUAL, ", ".join(parts)]


## The men who come on for a grouping: place -> PlayerData. A place the team
## has nobody on the bench for is left to the man who usually has it.
static func men(team: TeamData, group: String) -> Dictionary:
	var out := {}
	var on := subs(group)
	for role: String in on:
		if team.bench.has(on[role]):
			out[role] = team.bench[on[role]]
	return out
