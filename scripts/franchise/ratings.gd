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

## The slowest and fastest a man at each position can be. The three groups do
## not overlap: the fastest lineman is slower than the slowest linebacker, and
## the fastest linebacker is slower than the slowest receiver. Tight ends and
## linebackers are level. Running backs sit between the last two.
const SPEED_BAND := {
	"OT": [42, 67], "OG": [42, 67], "C": [42, 67], "DE": [50, 67], "DT": [45, 67],
	"LB": [72, 81], "TE": [72, 81], "QB": [72, 81],
	"RB": [80, 96],
	"WR": [87, 99], "CB": [87, 99], "S": [87, 99],
}
## How far each physical rating moves when a player gets better or worse.
## Speed is mostly what he was born with.
const PHYSICAL_SHARE := 0.5
const SPEED_SHARE := 0.2

## The typical speeds in leagues saved before the bands (see `update_speed`).
const OLD_SPEED := {
	"QB": 76, "RB": 90, "WR": 91, "TE": 81, "OT": 58, "OG": 58, "C": 58,
	"DE": 77, "DT": 66, "LB": 82, "CB": 91, "S": 88,
}

## What matters at each position, adding up to 1.
const WEIGHTS := {
	"QB": {"throw_acc": 0.35, "throw_power": 0.25, "awareness": 0.25, "speed": 0.05, "agility": 0.05, "accel": 0.05},
	"RB": {"speed": 0.2, "accel": 0.2, "agility": 0.2, "break_tackle": 0.2, "awareness": 0.05, "catching": 0.05, "route_running": 0.1},
	"WR": {"catching": 0.25, "speed": 0.2, "route_running": 0.2, "agility": 0.1, "accel": 0.1, "awareness": 0.1, "break_tackle": 0.05},
	"TE": {"catching": 0.2, "run_block": 0.15, "pass_block": 0.1, "strength": 0.15, "speed": 0.15, "awareness": 0.1, "route_running": 0.1, "break_tackle": 0.05},
	"OT": {"pass_block": 0.35, "run_block": 0.25, "strength": 0.2, "footwork": 0.1, "awareness": 0.1},
	"OG": {"pass_block": 0.25, "run_block": 0.35, "strength": 0.2, "footwork": 0.1, "awareness": 0.1},
	"C": {"pass_block": 0.25, "run_block": 0.3, "strength": 0.15, "footwork": 0.1, "awareness": 0.2},
	"DE": {"pass_rush": 0.3, "strength": 0.2, "tackle": 0.15, "footwork": 0.1, "speed": 0.1, "accel": 0.05, "awareness": 0.1},
	"DT": {"strength": 0.3, "pass_rush": 0.2, "tackle": 0.25, "footwork": 0.1, "awareness": 0.1, "accel": 0.05},
	"LB": {"tackle": 0.3, "awareness": 0.15, "speed": 0.15, "man_coverage": 0.075, "zone_coverage": 0.075, "pass_rush": 0.1, "strength": 0.15},
	"CB": {"man_coverage": 0.2, "zone_coverage": 0.2, "speed": 0.2, "agility": 0.15, "accel": 0.1, "awareness": 0.1, "catching": 0.05},
	"S": {"man_coverage": 0.15, "zone_coverage": 0.15, "tackle": 0.2, "speed": 0.2, "awareness": 0.15, "agility": 0.1, "catching": 0.05},
	"K": {"kick_power": 0.5, "kick_acc": 0.5},
}

## Leagues saved before route running and footwork: the two ratings each of them
## is worked out from. They are the ones that gave up a share of the overall to
## it, so a player comes through with very nearly the overall he had.
const OLD_SKILLS := {
	"route_running": {"RB": ["awareness", "catching"], "TE": ["awareness", "catching"], "WR": ["agility", "awareness", "accel", "catching"]},
	"footwork": {
		"OT": ["pass_block", "awareness"], "OG": ["pass_block", "awareness"], "C": ["pass_block", "awareness"],
		"DE": ["pass_rush", "accel"], "DT": ["pass_rush", "accel"],
	},
}
## The most a defender's man and zone ratings are pulled apart: he is better at
## one of them, by up to twice this.
const LEAN := 7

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


## Keeps his speed inside the band for his position. `p.pos` may be a
## franchise position or a place on the field.
static func hold_speed(p: PlayerData) -> void:
	var band: Array = SPEED_BAND.get(ROLE_POS.get(p.pos, p.pos), [])
	if not band.is_empty():
		p.speed = clampi(p.speed, band[0], band[1])


## Gives a player from an older save a speed that fits today's bands. He stays
## as fast or slow for his position as he was.
static func update_speed(p: PlayerData) -> void:
	if not OLD_SPEED.has(p.pos):
		return
	var typical: int = Teams.ARCH[PlayerGen.ARCH[p.pos][0]]["speed"]
	p.speed = typical + int(round(float(p.speed - int(OLD_SPEED[p.pos])) * SPEED_SHARE / PHYSICAL_SHARE))
	hold_speed(p)


## Makes a linebacker or defensive back better at man or at zone.
static func lean(p: PlayerData, rng: RandomNumberGenerator) -> void:
	if not p.pos in ["LB", "CB", "S"]:
		return
	var by := rng.randi_range(-LEAN, LEAN)
	p.man_coverage = clampi(p.man_coverage + by, 20, 99)
	p.zone_coverage = clampi(p.zone_coverage - by, 20, 99)


## Gives a player from an older save the ratings that did not exist then. His
## one coverage rating is already in `man_coverage`. It depends only on who he
## is, so the same file always gives the same players.
static func update_skills(p: PlayerData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([p.id, p.full_name, "skills"])
	p.zone_coverage = p.man_coverage
	lean(p, rng)
	for key: String in OLD_SKILLS:
		var from: Array = OLD_SKILLS[key].get(p.pos, [])
		if from.is_empty():
			continue
		var total := 0.0
		for old: String in from:
			total += float(p.get(old))
		p.set(key, clampi(int(round(total / from.size())) + rng.randi_range(-4, 4), 20, 99))


## Moves every rating that matters at his position by `amount`; the physical
## ones move less.
static func shift(p: PlayerData, amount: float) -> void:
	var w: Dictionary = WEIGHTS.get(p.pos, {})
	for key: String in w:
		var share := 1.0
		if key in PHYSICAL:
			share = SPEED_SHARE if key == "speed" else PHYSICAL_SHARE
		p.set(key, clampi(int(round(float(p.get(key)) + amount * share)), 20, 99))
	hold_speed(p)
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
