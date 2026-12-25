class_name Personnel
extends RefCounted
## Who is on the field with the ball: how many backs, tight ends and wide
## receivers. The five places stay what they are (X, H, Z, Y and RB); a
## grouping only says which of them somebody off the bench takes for the play.
##
## A grouping is known by two figures, the backs and then the tight ends. The
## rest of the five are receivers, so 11 is one back, one tight end and three
## receivers.

const USUAL := "11"
const BENCH := ["RB2", "TE2", "WR4"]
## Grouping -> the places taken by men off the bench.
const GROUPS := {
	"11": {},
	"12": {"H": "TE2"},
	"21": {"H": "RB2"},
	"10": {"Y": "WR4"},
}
## What a kicking unit looks like from the other side. An onside kick and a
## fake look like the kick they are not.
const TEAMS := {
	"punt": "PUNT TEAM", "fg": "FIELD GOAL TEAM", "drop": "FIELD GOAL TEAM",
	"kickoff": "KICKOFF TEAM", "onside": "KICKOFF TEAM",
}


## The grouping a play is run from: the one its formation comes with. A
## formation made in the designer has the usual men.
static func of(p: PlayData) -> String:
	if p == null or p.unit != "" or p.src != "built":
		return USUAL
	return Formations.PERSONNEL.get(p.formation, USUAL)


## The men who come on for a grouping: place -> PlayerData. A place the team
## has nobody on the bench for is left to the man who usually has it.
static func men(team: TeamData, group: String) -> Dictionary:
	var out := {}
	var on: Dictionary = GROUPS.get(group, {})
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
	var parts: Array[String] = []
	for pos: String in ["RB", "TE", "WR"]:
		if int(n[pos]) > 0:
			parts.append("%d %s" % [n[pos], pos])
	return "%d%d PERSONNEL:  %s" % [n["RB"], n["TE"], ", ".join(parts)]
