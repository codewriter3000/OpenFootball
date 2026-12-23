class_name Seeding
extends RefCounted
## Who makes the playoffs from the teams that share a bracket, and in what
## order.
##
## Some places are owed: to division winners, and, in a bracket that more
## than one conference plays in, to the best teams of each conference. The
## places left are wild cards, and go to the best teams remaining whichever
## conference they are from.

const DIVISION := "division winner"
const CONFERENCE := "conference place"
const WILD := "wild card"


## Team ids, first seed first.
static func field(table: Standings, ids: Array) -> Array[int]:
	return detail(table, ids)["field"]


## {"field": team ids in seed order, "why": team id -> how it got in}.
static func detail(table: Standings, ids: Array) -> Dictionary:
	var rules := table.rules
	var size := rules.field_size(ids.size())
	var order := table.rank(ids)
	var why := {}
	var owed: Array[int] = []
	if rules.winners_qualify:
		for id: int in table.division_winners(ids):
			owed.append(id)
			why[id] = DIVISION
	if rules.conference_berths > 0:
		var by_conference := {}
		for id: int in ids:
			var ci := rules.where(id)[0]
			if not by_conference.has(ci):
				by_conference[ci] = []
			(by_conference[ci] as Array).append(id)
		if by_conference.size() > 1:
			for ci: int in by_conference:
				var best := table.rank(by_conference[ci])
				for k in mini(rules.conference_berths, best.size()):
					if not owed.has(best[k]):
						owed.append(best[k])
						why[best[k]] = CONFERENCE
	owed.sort_custom(func(a: int, b: int) -> bool: return order.find(a) < order.find(b))
	if owed.size() > size:
		owed.resize(size)
	var rest: Array[int] = []
	for id: int in order:
		if not owed.has(id) and owed.size() + rest.size() < size:
			rest.append(id)
			why[id] = WILD
	var out: Array[int] = []
	out.append_array(owed)
	out.append_array(rest)
	if not rules.winners_first:
		out.sort_custom(func(a: int, b: int) -> bool: return order.find(a) < order.find(b))
	for id: int in why.keys():
		if not out.has(id):
			why.erase(id)
	return {"field": out, "why": why}
