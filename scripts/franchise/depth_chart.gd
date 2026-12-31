class_name DepthChart
extends RefCounted
## Who lines up where. For each of the 23 places on the field there is an
## ordered list of player ids: the first one starts, the rest are next up.
##
## A player may be a backup in several places but can only start in one.

## The positions allowed in each place, best fit first.
const ALLOWED := {
	"QB": ["QB"], "RB": ["RB"], "X": ["WR"], "Z": ["WR"], "H": ["WR", "RB", "TE"], "Y": ["TE"],
	"LT": ["OT", "OG"], "RT": ["OT", "OG"], "LG": ["OG", "OT", "C"], "RG": ["OG", "OT", "C"], "C": ["C", "OG"],
	"DE1": ["DE", "DT", "LB"], "DE2": ["DE", "DT", "LB"], "DT1": ["DT", "DE"], "DT2": ["DT", "DE"],
	"WLB": ["LB", "S", "DE"], "MLB": ["LB", "S", "DE"], "SLB": ["LB", "S", "DE"],
	"CB1": ["CB", "S"], "CB2": ["CB", "S"], "FS": ["S", "CB"], "SS": ["S", "CB"],
	"K": ["K"],
}
## Filled in this order, so the scarce jobs get first pick.
const ORDER := [
	"QB", "K", "C", "LT", "RT", "LG", "RG", "X", "Z", "Y", "RB", "H",
	"DE1", "DE2", "DT1", "DT2", "MLB", "WLB", "SLB", "CB1", "CB2", "FS", "SS",
]
const LABELS := {
	"QB": "Quarterback", "RB": "Running back", "X": "Split end (X)", "Z": "Flanker (Z)", "H": "Slot (H)",
	"Y": "Tight end (Y)", "LT": "Left tackle", "LG": "Left guard", "C": "Center", "RG": "Right guard",
	"RT": "Right tackle", "DE1": "Left end", "DE2": "Right end", "DT1": "Left tackle (DT)", "DT2": "Right tackle (DT)",
	"WLB": "Weak-side linebacker", "MLB": "Middle linebacker", "SLB": "Strong-side linebacker",
	"CB1": "Left cornerback", "CB2": "Right cornerback", "FS": "Free safety", "SS": "Strong safety", "K": "Kicker",
}
const DEPTH := 3                 # how many names the automatic chart lists per place

var slots := {}                  # role -> Array of player ids


func _init() -> void:
	for role: String in ORDER:
		slots[role] = []


static func allowed(role: String, p: PlayerData) -> bool:
	return p.pos in (ALLOWED[role] as Array)


## How good `p` is in `role`.
static func fit(role: String, p: PlayerData) -> int:
	return Ratings.overall(p, Ratings.ROLE_POS[role])


## Everyone on `players` who may line up at `role`: those whose own position
## it is first, then the positions that can fill in, each best first. Taking
## a man from another position only when there is nobody of the right one
## means a short-handed position is never robbed to fill a different one.
static func candidates(role: String, players: Array) -> Array:
	var order: Array = ALLOWED[role]
	var out: Array = []
	for p: PlayerData in players:
		if allowed(role, p):
			out.append(p)
	out.sort_custom(func(a: PlayerData, b: PlayerData) -> bool:
		var pa := order.find(a.pos)
		var pb := order.find(b.pos)
		if pa != pb:
			return pa < pb
		var fa := fit(role, a)
		var fb := fit(role, b)
		return fa > fb if fa != fb else a.id < b.id)
	return out


## Rebuilds the whole chart with the best man in every place.
func auto(players: Array) -> void:
	var starting := {}
	var lines := {}                  # role -> who can play there, best first
	for role: String in ORDER:
		slots[role] = []
		lines[role] = candidates(role, players)
		for p: PlayerData in lines[role]:
			if not starting.has(p.id):
				starting[p.id] = role
				slots[role] = [p.id]
				break
	# Then the backups: the best of whoever is not starting somewhere.
	for role: String in ORDER:
		for p: PlayerData in lines[role]:
			if (slots[role] as Array).size() >= DEPTH:
				break
			if not starting.has(p.id):
				(slots[role] as Array).append(p.id)


## Drops players who have left and fills any place that has lost its starter.
func repair(players: Array) -> void:
	var here := {}
	for p: PlayerData in players:
		here[p.id] = p
	for role: String in ORDER:
		var keep: Array = []
		for id: int in slots.get(role, []):
			if here.has(id) and not keep.has(id) and allowed(role, here[id]):
				keep.append(id)
		slots[role] = keep
	var starting := {}
	for role: String in ORDER:
		var list: Array = slots[role]
		while not list.is_empty() and starting.has(list[0]):
			list.pop_front()
		if not list.is_empty():
			starting[list[0]] = role
	for role: String in ORDER:
		var list: Array = slots[role]
		if not list.is_empty():
			continue
		for p: PlayerData in candidates(role, players):
			if not starting.has(p.id):
				starting[p.id] = role
				list.append(p.id)
				break


func starter(role: String) -> int:
	var list: Array = slots.get(role, [])
	return -1 if list.is_empty() else int(list[0])


## The place `id` starts in, or "".
func starts_at(id: int) -> String:
	for role: String in ORDER:
		if starter(role) == id:
			return role
	return ""


## Puts `id` at `index` in a place's list. Refused (false) if he cannot play
## there. Starting him takes him out of any other starting job.
func place(role: String, id: int, index: int, players: Array) -> bool:
	var who: PlayerData = null
	for p: PlayerData in players:
		if p.id == id:
			who = p
	if who == null or not allowed(role, who):
		return false
	var list: Array = slots.get(role, [])
	list.erase(id)
	index = clampi(index, 0, list.size())
	list.insert(index, id)
	slots[role] = list
	if index == 0:
		for other: String in ORDER:
			if other != role and starter(other) == id:
				(slots[other] as Array).pop_front()
		repair(players)
	return true


func move(role: String, index: int, by: int, players: Array) -> void:
	var list: Array = slots.get(role, [])
	var to := index + by
	if index < 0 or index >= list.size() or to < 0 or to >= list.size():
		return
	place(role, int(list[index]), to, players)


func remove(role: String, index: int, players: Array) -> void:
	var list: Array = slots.get(role, [])
	if index >= 0 and index < list.size():
		list.remove_at(index)
		repair(players)


## What stops this chart taking the field, in plain words; empty if nothing.
func problems(players: Array) -> Array[String]:
	var out: Array[String] = []
	var here := {}
	for p: PlayerData in players:
		here[p.id] = p
	var starting := {}
	for role: String in ORDER:
		var id := starter(role)
		if id < 0 or not here.has(id):
			out.append("Nobody can start at %s." % String(LABELS[role]).to_lower())
		elif starting.has(id):
			out.append("%s is starting in two places." % (here[id] as PlayerData).full_name)
		else:
			starting[id] = true
	return out


func to_dict() -> Dictionary:
	return slots.duplicate(true)


static func from_dict(d: Dictionary) -> DepthChart:
	var c := DepthChart.new()
	for role: String in ORDER:
		var list: Array = []
		for id: Variant in d.get(role, []):
			list.append(int(id))
		c.slots[role] = list
	return c
