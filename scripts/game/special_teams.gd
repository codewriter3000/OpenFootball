class_name SpecialTeams
extends RefCounted
## Who is on the field for a kick. A team has the same 23 men as ever; for one
## play some of them stand in places that are not theirs, so that the men who
## run down under a kick can tackle and the ones waiting for it can run.
##
## A unit is place on the field -> whose place he comes from: {"X": "CB1"}
## means the first cornerback stands where the split end would. Whoever is not
## mentioned is where he always is, unless he has been sent somewhere else.

const RETURNER := "FS"           # the place that is deep on every return

const UNITS := {
	# Kicking.
	"punt": {"QB": "K", "X": "CB1", "Z": "CB2", "H": "WLB", "Y": "SLB", "RB": "SS"},
	"fg": {"RB": "K"},
	"drop": {"QB": "K"},
	"kickoff": {"QB": "K", "X": "CB1", "Z": "CB2", "H": "FS", "Y": "SS", "RB": "MLB", "LT": "WLB", "LG": "SLB", "C": "DE1", "RG": "DE2", "RT": "Y"},
	"onside": {"QB": "K", "X": "X", "Z": "Z", "H": "H", "Y": "CB1", "RB": "RB", "LT": "FS", "LG": "SS", "C": "CB2", "RG": "WLB", "RT": "SLB"},
	# Receiving. The returner is worked out from who is best at it.
	"fg_block": {},
	"punt_return": {},
	"kick_return": {"DE1": "Y", "DT1": "MLB", "DT2": "SLB", "DE2": "WLB", "WLB": "DE1", "MLB": "SS", "SLB": "DE2", "CB1": "CB1", "CB2": "CB2", "SS": "RB"},
	"hands": {"DE1": "X", "DT1": "Y", "DT2": "RB", "DE2": "Z", "WLB": "CB1", "MLB": "SS", "SLB": "CB2", "CB1": "H", "CB2": "MLB", "SS": "WLB"},
}
## Who may be sent back to return a kick.
const RETURNERS := ["RB", "H", "X", "Z", "CB1", "CB2", "SS", "FS"]
## Who a person starts as when he has called something that is not a return.
const STARTS_AS := {"special.punt_block": "DE2", "special.fg_block": "CB2", "special.fg_safe": "MLB"}
const THROWS := 62               # a kicker who fakes it can throw at least this well


## How good a man is with a kick to run back.
static func return_skill(p: PlayerData) -> float:
	return p.speed * 0.4 + p.accel * 0.2 + p.agility * 0.25 + p.catching * 0.15


## The role of the best returner a team has.
static func returner(team: TeamData) -> String:
	var best := RETURNER
	var most := -1.0
	for role: String in RETURNERS:
		var p: PlayerData = team.roster.get(role)
		if p != null and return_skill(p) > most:
			most = return_skill(p)
			best = role
	return best


## Whose place on the roster a man has.
static func place_of(team: TeamData, p: PlayerData) -> String:
	for role: String in team.roster:
		if team.roster[role] == p:
			return role
	for place: String in team.bench:
		if team.bench[place] == p:
			return place
	return FC.KICKER


## The men of `team` in a unit's places: role -> PlayerData for each of
## `places`. Nobody is in two of them: a man who is wanted somewhere is
## replaced where he was by the one whose place he has taken, or failing that
## by whoever of the 23 is not on the field.
static func men(team: TeamData, which: String, places: Array) -> Dictionary:
	var from: Dictionary = (UNITS.get(which, {}) as Dictionary).duplicate()
	if which in ["punt_return", "kick_return", "hands"]:
		from[RETURNER] = returner(team)
	var out := {}
	var used := {}
	# The ones picked for a place first, then everybody who is where he belongs.
	var order: Array = from.keys()
	if order.has(RETURNER):
		order.erase(RETURNER)
		order.push_front(RETURNER)
	for role: String in order:
		var who: String = from[role]
		if team.roster.has(who) and not used.has(who):
			out[role] = team.roster[who]
			used[who] = true
	for role: String in places:
		if not out.has(role) and team.roster.has(role) and not used.has(role):
			out[role] = team.roster[role]
			used[role] = true
	for role: String in places:
		if out.has(role):
			continue
		for who: String in FC.DEF_ROLES + FC.OFF_ROLES:
			if team.roster.has(who) and not used.has(who):
				out[role] = team.roster[who]
				used[who] = true
				break
	return out


## The same kicker, who has practised throwing it for this one play.
static func who_can_throw(p: PlayerData) -> PlayerData:
	var d := PlayerData.from_dict(p.to_dict())
	d.throw_power = maxi(d.throw_power, THROWS + 8)
	d.throw_acc = maxi(d.throw_acc, THROWS)
	return d
