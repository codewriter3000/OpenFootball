class_name Personnel
extends RefCounted
## Who is on the field with the ball: how many backs, tight ends and wide
## receivers. The five places stay what they are (X, H, Z, Y and RB); a
## grouping only says which of them somebody off the bench takes for the play.
##
## A grouping is known by two figures, the backs and then the tight ends. The
## rest of the five are receivers, so 11 is one back, one tight end and three
## receivers. Any mix of five will do.

const USUAL := "11"
const FIVE := 5
## Everybody who can come on. New ones go at the end: a team's bench is made in
## this order, and the men a seed has always given it should stay the same.
const BENCH := ["RB2", "TE2", "WR4", "WR5", "RB3", "TE3", "RB4", "TE4", "RB5", "TE5"]
## What a kicking unit looks like from the other side. An onside kick and a
## fake look like the kick they are not.
const TEAMS := {
	"punt": "PUNT TEAM", "fg": "FIELD GOAL TEAM", "drop": "FIELD GOAL TEAM",
	"kickoff": "KICKOFF TEAM", "onside": "KICKOFF TEAM",
}


## Whether this is a grouping at all: two figures that leave nobody over.
static func known(group: String) -> bool:
	return group.length() == 2 and group.is_valid_int() and "+" not in group and "-" not in group \
			and int(group[0]) + int(group[1]) <= FIVE


## The grouping with this many backs and tight ends.
static func named(backs: int, ends: int) -> String:
	return "%d%d" % [backs, ends]


## How many of each a grouping asks for: {"RB", "TE", "WR"}.
static func wants(group: String) -> Dictionary:
	var g := group if known(group) else USUAL
	return {"RB": int(g[0]), "TE": int(g[1]), "WR": FIVE - int(g[0]) - int(g[1])}


## A grouping with `n` of one kind where there were more or fewer. The
## receivers make up the difference, or the tight ends when it is the receivers
## that change, and only then whoever is left.
static func changed(group: String, pos: String, n: int) -> String:
	var now := wants(group)
	now[pos] = clampi(n, 0, FIVE)
	for other: String in {"RB": ["WR", "TE"], "TE": ["WR", "RB"], "WR": ["TE", "RB"]}[pos]:
		var over: int = now["RB"] + now["TE"] + now["WR"] - FIVE
		now[other] = maxi(0, now[other] - over)
	return named(now["RB"], now["TE"])


## The places somebody off the bench takes: place -> who (see BENCH). The usual
## men stay where they are as far as there is room for them; the slot receiver
## is the first to go off, and the split end the last.
static func subs(group: String) -> Dictionary:
	var n := wants(group)
	var coming: Array[String] = []
	for i in range(2, int(n["RB"]) + 1):
		coming.append("RB%d" % i)
	for i in range(2, int(n["TE"]) + 1):
		coming.append("TE%d" % i)
	for i in range(4, int(n["WR"]) + 1):
		coming.append("WR%d" % i)
	var out := {}
	for place: Array in [["H", n["WR"] < 3], ["Z", n["WR"] < 2], ["X", n["WR"] < 1], ["Y", n["TE"] < 1], ["RB", n["RB"] < 1]]:
		if place[1]:
			out[place[0]] = coming.pop_front()
	return out


## The grouping a play is run from: its own if it has one, or the one its
## formation comes with. A play made in one of the player's own formations is
## given that formation's men when it is drawn up; without any it has the usual.
static func of(p: PlayData) -> String:
	if p == null or p.unit != "":
		return USUAL
	return pick(p.group, p.src, p.formation)


## The same for a play that is still being drawn up: `src` says whose
## formation it is in, and `group` may be "".
static func pick(group: String, src: String, formation: String) -> String:
	if known(group):
		return group
	return Formations.PERSONNEL.get(formation, USUAL) if src == "built" else USUAL


## What kind of man a grouping has in a place: "RB", "TE" or "WR".
static func kind(group: String, role: String) -> String:
	var man: String = subs(group).get(role, "")
	return man.left(2) if man != "" else String(Ratings.ROLE_POS[role])


## A grouping in words, as it is on any team: "12:  1 RB, 2 TE, 2 WR".
static func label(group: String) -> String:
	return "%s:  %s" % [group, _listed(wants(group))]


## The men who come on for a grouping: place -> PlayerData. A place the team
## has nobody on the bench for is left to the man who usually has it.
static func men(team: TeamData, group: String) -> Dictionary:
	var out := {}
	var on: Dictionary = subs(group)
	for role: String in on:
		if team.bench.has(on[role]):
			out[role] = team.bench[on[role]]
	return out


## How many of each there really are: {"RB", "TE", "WR"}.
static func count(team: TeamData, group: String) -> Dictionary:
	var on := men(team, group)
	var out := {"RB": 0, "TE": 0, "WR": 0}
	for role: String in Formations.ELIGIBLE:
		var p: PlayerData = on.get(role, team.roster.get(role))
		var pos: String = Ratings.ROLE_POS.get(p.pos, p.pos) if p != null else Ratings.ROLE_POS[role]
		if out.has(pos):
			out[pos] += 1
	return out


## What a defense can see of the play that has been called against it: who has
## come on, and nothing of what they mean to do.
static func seen(team: TeamData, p: PlayData) -> String:
	if p.unit != "":
		return TEAMS.get(p.unit, "FIELD GOAL TEAM")
	var n := count(team, of(p))
	return "%d%d PERSONNEL:  %s" % [n["RB"], n["TE"], _listed(n)]


static func _listed(n: Dictionary) -> String:
	var parts: Array[String] = []
	for pos: String in ["RB", "TE", "WR"]:
		if int(n[pos]) > 0:
			parts.append("%d %s" % [n[pos], pos])
	return ", ".join(parts)
