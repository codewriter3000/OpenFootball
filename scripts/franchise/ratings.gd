class_name Ratings
extends RefCounted
## Overall ratings by position, and the unit ratings the quick simulation and
## the drafting computer work from.

const POSITIONS := ["QB", "RB", "WR", "TE", "OT", "OG", "C", "DE", "DT", "LB", "CB", "S", "K"]

## How many of each a 53-man roster carries.
const QUOTA := {
	"QB": 3, "RB": 4, "WR": 6, "TE": 3, "OT": 4, "OG": 4, "C": 2,
	"DE": 5, "DT": 4, "LB": 7, "CB": 6, "S": 4, "K": 1,
}
## The fewest of each that can field a team.
const MINIMUM := {
	"QB": 1, "RB": 1, "WR": 3, "TE": 1, "OT": 2, "OG": 2, "C": 1,
	"DE": 2, "DT": 2, "LB": 3, "CB": 2, "S": 2, "K": 1,
}
const ROSTER_SIZE := 53

const PHYSICAL := ["speed", "accel", "agility", "strength"]

## What matters at each position, adding up to 1.
const WEIGHTS := {
	"QB": {"throw_acc": 0.35, "throw_power": 0.25, "awareness": 0.25, "speed": 0.05, "agility": 0.05, "accel": 0.05},
	"RB": {"speed": 0.2, "accel": 0.2, "agility": 0.2, "break_tackle": 0.2, "awareness": 0.1, "catching": 0.1},
	"WR": {"catching": 0.3, "speed": 0.2, "agility": 0.15, "accel": 0.15, "awareness": 0.15, "break_tackle": 0.05},
	"TE": {"catching": 0.25, "run_block": 0.15, "pass_block": 0.1, "strength": 0.15, "speed": 0.15, "awareness": 0.15, "break_tackle": 0.05},
	"OT": {"pass_block": 0.4, "run_block": 0.25, "strength": 0.2, "awareness": 0.15},
	"OG": {"pass_block": 0.3, "run_block": 0.35, "strength": 0.2, "awareness": 0.15},
	"C": {"pass_block": 0.3, "run_block": 0.3, "strength": 0.15, "awareness": 0.25},
	"DE": {"pass_rush": 0.35, "strength": 0.2, "tackle": 0.15, "speed": 0.1, "accel": 0.1, "awareness": 0.1},
	"DT": {"strength": 0.3, "pass_rush": 0.25, "tackle": 0.25, "awareness": 0.1, "accel": 0.1},
	"LB": {"tackle": 0.3, "awareness": 0.15, "speed": 0.15, "coverage": 0.15, "pass_rush": 0.1, "strength": 0.15},
	"CB": {"coverage": 0.4, "speed": 0.2, "agility": 0.15, "accel": 0.1, "awareness": 0.1, "catching": 0.05},
	"S": {"coverage": 0.3, "tackle": 0.2, "speed": 0.2, "awareness": 0.15, "agility": 0.1, "catching": 0.05},
	"K": {"kick_power": 0.5, "kick_acc": 0.5},
}

## The position each of the 23 places on the field is judged as.
const ROLE_POS := {
	"QB": "QB", "RB": "RB", "X": "WR", "Z": "WR", "H": "WR", "Y": "TE",
	"LT": "OT", "LG": "OG", "C": "C", "RG": "OG", "RT": "OT",
	"DE1": "DE", "DE2": "DE", "DT1": "DT", "DT2": "DT",
	"WLB": "LB", "MLB": "LB", "SLB": "LB", "CB1": "CB", "CB2": "CB", "FS": "S", "SS": "S",
	"K": "K",
}


## How good `p` would be at `pos`, 0-99.
static func overall(p: PlayerData, pos: String = "") -> int:
	var w: Dictionary = WEIGHTS.get(pos if pos != "" else p.pos, {})
	var total := 0.0
	for key: String in w:
		total += float(p.get(key)) * float(w[key])
	return int(floor(total + 0.5))


static func refresh(p: PlayerData) -> void:
	p.ovr = overall(p, p.pos)


## Moves every rating that matters at his position by `amount`; the physical
## ones move half as far.
static func shift(p: PlayerData, amount: float) -> void:
	var w: Dictionary = WEIGHTS.get(p.pos, {})
	for key: String in w:
		var by := amount * (0.5 if key in PHYSICAL else 1.0)
		p.set(key, clampi(int(round(float(p.get(key)) + by)), 20, 99))
	refresh(p)


## What a player is worth to a team picking for the long run.
static func value(p: PlayerData) -> float:
	var v := float(p.ovr)
	if p.age <= 25:
		v += 0.45 * float(maxi(p.potential - p.ovr, 0))
	elif p.age >= 31 and p.pos != "K":
		v -= 1.5 * float(p.age - 30)
	return v


## The five numbers a game is simulated from, out of a role -> PlayerData lineup.
static func units(lineup: Dictionary) -> Dictionary:
	var r := func(role: String) -> float:
		var p: PlayerData = lineup.get(role)
		return 40.0 if p == null else float(overall(p, ROLE_POS[role]))
	var g := func(role: String, key: String) -> float:
		var p: PlayerData = lineup.get(role)
		return 40.0 if p == null else float(p.get(key))
	var line_pass := 0.0
	var line_run := 0.0
	for role: String in FC.OL_ROLES:
		line_pass += (g.call(role, "pass_block") * 0.7 + g.call(role, "awareness") * 0.3) / 5.0
		line_run += (g.call(role, "run_block") * 0.7 + g.call(role, "strength") * 0.3) / 5.0
	var catchers: float = (r.call("X") + r.call("Z") + r.call("H") + r.call("Y")) / 4.0
	var rush: float = (r.call("DE1") + r.call("DE2")) * 0.3 + (r.call("DT1") + r.call("DT2")) * 0.2
	var backers: float = (r.call("WLB") + r.call("MLB") + r.call("SLB")) / 3.0
	var cover: float = (r.call("CB1") + r.call("CB2")) * 0.3 + (r.call("FS") + r.call("SS")) * 0.2
	var front: float = (r.call("DT1") + r.call("DT2")) * 0.3 + (r.call("DE1") + r.call("DE2")) * 0.2
	var pass_off: float = r.call("QB") * 0.42 + catchers * 0.28 + line_pass * 0.25 + g.call("RB", "catching") * 0.05
	var run_off: float = r.call("RB") * 0.45 + line_run * 0.45 + g.call("Y", "run_block") * 0.10
	var pass_def: float = cover * 0.5 + rush * 0.3 + backers * 0.2
	var run_def: float = front * 0.4 + backers * 0.4 + (g.call("FS", "tackle") + g.call("SS", "tackle")) * 0.1
	return {
		"pass_off": pass_off, "run_off": run_off, "pass_def": pass_def, "run_def": run_def,
		"kick": r.call("K"),
		"offense": pass_off * 0.6 + run_off * 0.4,
		"defense": pass_def * 0.6 + run_def * 0.4,
	}
