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
	"DE": {
		"pass_rush": 0.175, "tackle": 0.125, "strength": 0.1, "speed": 0.1, "power_move": 0.1, "finesse_move": 0.1, "block_shed": 0.1,
		"footwork": 0.05, "play_recognition": 0.05, "pursuit": 0.05, "accel": 0.025, "awareness": 0.025,
	},
	"DT": {
		"tackle": 0.2, "strength": 0.175, "block_shed": 0.15, "pass_rush": 0.1, "power_move": 0.1, "footwork": 0.075,
		"finesse_move": 0.05, "play_recognition": 0.05, "pursuit": 0.05, "awareness": 0.025, "accel": 0.025,
	},
	"LB": {
		"tackle": 0.15, "speed": 0.125, "pass_rush": 0.1, "strength": 0.1, "block_shed": 0.1, "play_recognition": 0.1, "pursuit": 0.1,
		"man_coverage": 0.075, "zone_coverage": 0.075, "hit_power": 0.05, "awareness": 0.025,
	},
	"CB": {
		"speed": 0.2, "man_coverage": 0.15, "zone_coverage": 0.15, "agility": 0.1, "accel": 0.1, "press": 0.1, "ball_skills": 0.1,
		"awareness": 0.05, "play_recognition": 0.05,
	},
	"S": {
		"speed": 0.175, "man_coverage": 0.15, "tackle": 0.125, "zone_coverage": 0.1, "agility": 0.1, "ball_skills": 0.1,
		"play_recognition": 0.1, "awareness": 0.05, "pursuit": 0.05, "hit_power": 0.05,
	},
	"K": {"kick_power": 0.5, "kick_acc": 0.5},
}

## What mattered on defense in leagues saved before a defender had skills for
## shedding blocks, rushing with power or finesse, hitting, pursuit, reading
## the play, pressing and playing the ball. The other positions are as above.
const WEIGHTS_V3 := {
	"DE": {"pass_rush": 0.3, "strength": 0.2, "tackle": 0.15, "footwork": 0.1, "speed": 0.1, "accel": 0.05, "awareness": 0.1},
	"DT": {"strength": 0.3, "pass_rush": 0.2, "tackle": 0.25, "footwork": 0.1, "awareness": 0.1, "accel": 0.05},
	"LB": {"tackle": 0.3, "awareness": 0.15, "speed": 0.15, "man_coverage": 0.075, "zone_coverage": 0.075, "pass_rush": 0.1, "strength": 0.15},
	"CB": {"man_coverage": 0.2, "zone_coverage": 0.2, "speed": 0.2, "agility": 0.15, "accel": 0.1, "awareness": 0.1, "catching": 0.05},
	"S": {"man_coverage": 0.15, "zone_coverage": 0.15, "tackle": 0.2, "speed": 0.2, "awareness": 0.15, "agility": 0.1, "catching": 0.05},
}

## The defensive skills, in the order they are saved.
const DEFENSE := ["block_shed", "power_move", "finesse_move", "hit_power", "pursuit", "play_recognition", "press", "ball_skills"]

## Where each defensive skill's share of the overall came from: the ratings
## that gave it up, and how much each gave. A defender's skill starts as the
## average of those ratings, weighted the same way, so his overall comes out
## within a point of what it was. It goes on following them: see `shift`.
const DEF_FROM := {
	"DE": {
		"power_move": {"pass_rush": 0.05, "strength": 0.05},
		"finesse_move": {"pass_rush": 0.05, "footwork": 0.05},
		"block_shed": {"strength": 0.05, "tackle": 0.025, "pass_rush": 0.025},
		"play_recognition": {"awareness": 0.05},
		"pursuit": {"accel": 0.025, "awareness": 0.025},
	},
	"DT": {
		"block_shed": {"strength": 0.075, "tackle": 0.05, "pass_rush": 0.025},
		"power_move": {"strength": 0.05, "pass_rush": 0.05},
		"finesse_move": {"pass_rush": 0.025, "footwork": 0.025},
		"play_recognition": {"awareness": 0.05},
		"pursuit": {"accel": 0.025, "awareness": 0.025},
	},
	"LB": {
		"block_shed": {"tackle": 0.075, "strength": 0.025},
		"play_recognition": {"awareness": 0.1},
		"pursuit": {"tackle": 0.05, "awareness": 0.025, "speed": 0.025},
		"hit_power": {"strength": 0.025, "tackle": 0.025},
	},
	"CB": {
		"press": {"man_coverage": 0.05, "agility": 0.05},
		"ball_skills": {"catching": 0.05, "zone_coverage": 0.05},
		"play_recognition": {"awareness": 0.05},
	},
	"S": {
		"ball_skills": {"catching": 0.05, "zone_coverage": 0.05},
		"play_recognition": {"awareness": 0.1},
		"pursuit": {"tackle": 0.025, "speed": 0.025},
		"hit_power": {"tackle": 0.05},
	},
}
## What makes one defender unlike another with the same overall: [one skill,
## another, the most they are pulled apart]. What one gains the other loses,
## and the two count the same toward the overall, so it does not move.
const DEF_SWING := {
	"DE": [["power_move", "finesse_move", 6], ["play_recognition", "pursuit", 4]],
	"DT": [["play_recognition", "pursuit", 4]],
	"LB": [["play_recognition", "pursuit", 4]],
	"CB": [["press", "ball_skills", 4]],
	"S": [["ball_skills", "play_recognition", 4], ["pursuit", "hit_power", 3]],
}
## How many pairs anybody has: everybody draws for this many.
const SWINGS := 2
## How far a skill that does not count at a man's position can be from what
## his other ratings say it should be.
const DEF_SPREAD := 3
## Ratings that do not count toward the overall at a position but still get
## better and worse with the player. A defensive back's catching is here
## because it used to count, and his ball skills follow from it.
const TRAILS := {
	"DE": ["hit_power"], "DT": ["hit_power"],
	"LB": ["power_move", "finesse_move", "press", "ball_skills"],
	"CB": ["catching", "pursuit", "hit_power", "block_shed"],
	"S": ["catching", "press", "block_shed"],
}
## No rating is ever below or above these.
const LOWEST := 20
const HIGHEST := 99

## Three letters for each rating, and what it is in plain words.
const SHORT := {
	"speed": "SPD", "accel": "ACL", "agility": "AGI", "strength": "STR", "awareness": "AWR",
	"throw_power": "POW", "throw_acc": "ACC", "catching": "CTH", "break_tackle": "BTK", "tackle": "TCK",
	"man_coverage": "MAN", "pass_block": "PBK", "run_block": "RBK", "pass_rush": "PRS",
	"kick_power": "KPW", "kick_acc": "KAC", "zone_coverage": "ZON", "route_running": "RTE", "footwork": "FTW",
	"block_shed": "SHD", "power_move": "PWM", "finesse_move": "FNM", "hit_power": "HIT", "pursuit": "PUR",
	"play_recognition": "REC", "press": "PRE", "ball_skills": "BSK",
}
const NAMES := {
	"speed": "Speed", "accel": "Acceleration", "agility": "Agility", "strength": "Strength", "awareness": "Awareness",
	"throw_power": "Throwing power", "throw_acc": "Throwing accuracy", "catching": "Catching",
	"break_tackle": "Breaking tackles", "tackle": "Tackling", "man_coverage": "Man coverage",
	"pass_block": "Pass blocking", "run_block": "Run blocking", "pass_rush": "Pass rush",
	"kick_power": "Kicking power", "kick_acc": "Kicking accuracy", "zone_coverage": "Zone coverage",
	"route_running": "Route running", "footwork": "Footwork",
	"block_shed": "Shedding blocks", "power_move": "Power rush", "finesse_move": "Finesse rush",
	"hit_power": "Hitting", "pursuit": "Pursuit", "play_recognition": "Reading the play",
	"press": "Press coverage", "ball_skills": "Ball skills",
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
	# And the men who come on for another grouping.
	"RB2": "RB", "RB3": "RB", "RB4": "RB", "RB5": "RB",
	"TE2": "TE", "TE3": "TE", "TE4": "TE", "TE5": "TE", "WR4": "WR", "WR5": "WR",
	"DL5": "DT", "DL6": "DE", "DL7": "DT", "DL8": "DE", "DL9": "DT", "DL10": "DE", "DL11": "DT",
	"LB4": "LB", "LB5": "LB", "LB6": "LB", "LB7": "LB", "LB8": "LB", "LB9": "LB", "LB10": "LB", "LB11": "LB",
	"DB5": "CB", "DB6": "S", "DB7": "CB", "DB8": "S", "DB9": "CB", "DB10": "S", "DB11": "CB",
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


## What counted at `pos` in leagues saved before the defensive skills.
static func weights_v3(pos: String) -> Dictionary:
	return WEIGHTS_V3.get(pos, WEIGHTS.get(pos, {}))


## The overall `p` had in a league saved before the defensive skills.
static func overall_v3(p: PlayerData, pos: String = "") -> int:
	var w := weights_v3(pos if pos != "" else p.pos)
	var total := 0.0
	for key: String in w:
		total += float(p.get(key)) * float(w[key])
	return int(floor(total + 0.5))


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


## A whole number to start a random stream of a player's own from, worked out
## from `parts` (numbers and text) one byte at a time. It is the same on every
## machine and in every build, which a saved league depends on.
static func stream_seed(parts: Array) -> int:
	var text := ""
	for part: Variant in parts:
		text += str(part) + "\n"
	var h := 2166136261
	for byte: int in text.to_utf8_buffer():
		h = ((h ^ byte) * 16777619) & 0xFFFFFFFF
	return h


## Gives `p` the eight defensive skills, worked out from the ratings he has.
## `pos` is the position he is judged at (his own if left out); a place on the
## field will do. At a defensive position each skill that counts toward the
## overall is the average of the ratings that gave up its share, so the
## overall stays within a point, and then pairs of them are pulled apart to
## make him a power rusher or a quick one, a hitter or a ball hawk. Every
## other skill is what his older ratings say it should be, give or take a
## little. It always draws the same number of times from `rng`.
static func derive_defense(p: PlayerData, rng: RandomNumberGenerator, pos: String = "") -> void:
	var at := pos if pos != "" else p.pos
	at = ROLE_POS.get(at, at)
	var from: Dictionary = DEF_FROM.get(at, {})
	for key: String in from:
		p.set(key, _blend(p, from[key]))
	var pairs: Array = DEF_SWING.get(at, [])
	for i in SWINGS:
		if i >= pairs.size():
			rng.randi()
			continue
		var a := String(pairs[i][0])
		var b := String(pairs[i][1])
		var most := int(pairs[i][2])
		var up := maxi(mini(HIGHEST - int(p.get(a)), int(p.get(b)) - LOWEST), 0)
		var down := maxi(mini(int(p.get(a)) - LOWEST, HIGHEST - int(p.get(b))), 0)
		var by := clampi(rng.randi_range(-most, most), -down, up)
		p.set(a, int(p.get(a)) + by)
		p.set(b, int(p.get(b)) - by)
	var feet := p.footwork if at in ["DE", "DT"] else p.agility
	var plain := {
		"block_shed": maxi(p.tackle * 2, p.strength + p.pass_rush),
		"power_move": p.strength + p.pass_rush,
		"finesse_move": feet + p.pass_rush,
		"hit_power": p.tackle + p.strength,
		"pursuit": p.accel + p.awareness,
		"play_recognition": p.awareness * 2,
		"press": p.man_coverage + p.strength,
		"ball_skills": p.catching + maxi(p.man_coverage, p.zone_coverage),
	}
	for key: String in DEFENSE:
		var off := rng.randi_range(-DEF_SPREAD, DEF_SPREAD)
		if not from.has(key):
			p.set(key, clampi((int(plain[key]) + 1) / 2 + off, LOWEST, HIGHEST))


## Gives a player from an older save the defensive skills that did not exist
## then. It depends only on who he is, so the same file always gives the same
## players, whatever machine opens it and whoever is worked out first.
static func update_defense(p: PlayerData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = stream_seed([p.id, p.full_name, "defense"])
	derive_defense(p, rng)


## The average of the ratings in `gave` (rating -> its share), each counting
## for its share. Whole numbers, so that a half always rounds up.
static func _blend(p: PlayerData, gave: Dictionary) -> int:
	var total := 0
	var parts := 0
	for old: String in gave:
		var part := roundi(float(gave[old]) * 1000.0)
		total += part * int(p.get(old))
		parts += part
	return (total * 2 + parts) / (parts * 2)


static func _move(p: PlayerData, keys: Array, amount: float) -> void:
	for key: String in keys:
		var share := 1.0
		if key in PHYSICAL:
			share = SPEED_SHARE if key == "speed" else PHYSICAL_SHARE
		p.set(key, clampi(int(round(float(p.get(key)) + amount * share)), LOWEST, HIGHEST))
	hold_speed(p)


## How far each defensive skill that counts toward his overall is above or
## below the ratings it came from (see `DEF_FROM`): skill -> points. Taken
## before those ratings are changed, and handed to `follow` afterwards.
static func apart(p: PlayerData) -> Dictionary:
	var from: Dictionary = DEF_FROM.get(p.pos, {})
	var out := {}
	for key: String in from:
		out[key] = int(p.get(key)) - _blend(p, from[key])
	return out


## Brings those skills along after the ratings they came from have changed:
## each ends as far above or below them as `was` says it used to be.
static func follow(p: PlayerData, was: Dictionary) -> void:
	var from: Dictionary = DEF_FROM.get(p.pos, {})
	for key: String in was:
		if from.has(key):
			p.set(key, clampi(_blend(p, from[key]) + int(was[key]), LOWEST, HIGHEST))


## Moves every rating that matters at his position by `amount`; the physical
## ones move less. A defensive skill that counts toward his overall is not
## pushed itself: it follows the ratings it came from (see `DEF_FROM`), and
## stays as far above or below them as it was. So a defender gets better and
## worse exactly as fast as he did before he had those skills, and a power
## rusher is still one ten years on. Anything else that changes those ratings
## has to bring the skills along the same way: see `apart` and `follow`.
static func shift(p: PlayerData, amount: float) -> void:
	var w: Dictionary = WEIGHTS.get(p.pos, {})
	var from: Dictionary = DEF_FROM.get(p.pos, {})
	var was := apart(p)
	var keys: Array = TRAILS.get(p.pos, []).duplicate()
	for key: String in w:
		if not from.has(key):
			keys.append(key)
	_move(p, keys, amount)
	follow(p, was)
	refresh(p)


## The same for a man who does not have his defensive skills yet: only the
## ratings older leagues had are moved. His overall is left alone.
static func shift_v3(p: PlayerData, amount: float) -> void:
	_move(p, weights_v3(p.pos).keys(), amount)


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
