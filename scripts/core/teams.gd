class_name Teams
extends RefCounted
## Builds the two fictional teams. Nothing here refers to a
## real team or player; names are assembled from the generic lists below.

const FIRST := [
	"Marcus", "Dale", "Theo", "Andre", "Luis", "Kofi", "Owen", "Jalen", "Pete", "Ravi",
	"Sione", "Grant", "Malik", "Tobias", "Emeka", "Cody", "Hiro", "Desmond", "Wyatt", "Nico",
	"Tariq", "Brandt", "Elias", "Jonah", "Kai", "Russ", "Mateo", "Darnell", "Felix", "Soren",
]
const LAST := [
	"Halloran", "Okafor", "Brightwater", "Delacroix", "Tanaka", "Whitlock", "Mbeki", "Castellan",
	"Rourke", "Vandermeer", "Ashby", "Fonoti", "Greaves", "Lindqvist", "Marlowe", "Nakoa",
	"Oyelaran", "Pruitt", "Quintero", "Radcliffe", "Santoro", "Thackeray", "Underhill", "Vasquez",
	"Wainwright", "Yarrow", "Zielinski", "Bellweather", "Cardoza", "Dunmore",
]

## Speed comes in three groups: linemen, then linebackers, tight ends and
## quarterbacks, then receivers and defensive backs. Ratings.SPEED_BAND keeps
## them apart.
const ARCH := {
	"QB": {"speed": 76, "accel": 80, "agility": 78, "strength": 62, "awareness": 86, "throw_power": 90, "throw_acc": 87, "break_tackle": 52},
	"RB": {"speed": 87, "accel": 92, "agility": 90, "strength": 74, "awareness": 80, "catching": 72, "break_tackle": 84, "pass_block": 58, "run_block": 50, "route_running": 76},
	"WR": {"speed": 92, "accel": 91, "agility": 90, "strength": 60, "awareness": 82, "catching": 90, "break_tackle": 66, "run_block": 50, "route_running": 88},
	"SLOT": {"speed": 91, "accel": 92, "agility": 93, "strength": 56, "awareness": 82, "catching": 87, "break_tackle": 68, "run_block": 46, "route_running": 88},
	"FB": {"speed": 82, "accel": 86, "agility": 80, "strength": 82, "awareness": 80, "catching": 70, "break_tackle": 78, "pass_block": 68, "run_block": 74, "route_running": 66},
	"TE": {"speed": 77, "accel": 81, "agility": 75, "strength": 80, "awareness": 80, "catching": 83, "break_tackle": 76, "pass_block": 68, "run_block": 74, "route_running": 80},
	"OL": {"speed": 56, "accel": 66, "agility": 56, "strength": 90, "awareness": 80, "pass_block": 85, "run_block": 85, "footwork": 82},
	"DE": {"speed": 64, "accel": 86, "agility": 72, "strength": 84, "awareness": 78, "tackle": 80, "pass_rush": 85, "man_coverage": 35, "zone_coverage": 35, "footwork": 85},
	"DT": {"speed": 60, "accel": 77, "agility": 60, "strength": 92, "awareness": 78, "tackle": 82, "pass_rush": 80, "man_coverage": 25, "zone_coverage": 25, "footwork": 79},
	"LB": {"speed": 77, "accel": 89, "agility": 77, "strength": 80, "awareness": 82, "tackle": 86, "pass_rush": 72, "man_coverage": 66, "catching": 55, "zone_coverage": 70},
	"CB": {"speed": 92, "accel": 91, "agility": 90, "strength": 58, "awareness": 80, "tackle": 66, "pass_rush": 40, "man_coverage": 86, "catching": 64, "zone_coverage": 86},
	"K": {"speed": 62, "accel": 64, "agility": 62, "strength": 52, "awareness": 76, "kick_power": 86, "kick_acc": 85},
	"S": {"speed": 89, "accel": 88, "agility": 84, "strength": 68, "awareness": 84, "tackle": 77, "pass_rush": 45, "man_coverage": 80, "catching": 66, "zone_coverage": 82},
}

const ROLE_ARCH := {
	"QB": "QB", "RB": "RB", "X": "WR", "Z": "WR", "H": "SLOT", "Y": "TE",
	"LT": "OL", "LG": "OL", "C": "OL", "RG": "OL", "RT": "OL",
	"DE1": "DE", "DE2": "DE", "DT1": "DT", "DT2": "DT",
	"WLB": "LB", "MLB": "LB", "SLB": "LB", "CB1": "CB", "CB2": "CB", "FS": "S", "SS": "S",
	"K": "K",
	"RB2": "FB", "TE2": "TE", "WR4": "SLOT", "WR5": "WR",
	"RB3": "RB", "TE3": "TE", "RB4": "FB", "TE4": "TE", "RB5": "RB", "TE5": "TE",
	"DL5": "DT", "DL6": "DE", "DL7": "DT", "DL8": "DE", "DL9": "DT", "DL10": "DE", "DL11": "DT",
	"LB4": "LB", "LB5": "LB", "LB6": "LB", "LB7": "LB", "LB8": "LB", "LB9": "LB", "LB10": "LB", "LB11": "LB",
	"DB5": "CB", "DB6": "S", "DB7": "CB", "DB8": "S", "DB9": "CB", "DB10": "S", "DB11": "CB",
}

const ROLE_NUMBER := {
	"QB": 12, "RB": 28, "X": 81, "Z": 84, "H": 11, "Y": 87,
	"LT": 72, "LG": 66, "C": 55, "RG": 64, "RT": 77,
	"DE1": 94, "DT1": 97, "DT2": 92, "DE2": 91,
	"WLB": 52, "MLB": 54, "SLB": 58, "CB1": 24, "CB2": 21, "FS": 31, "SS": 43,
	"K": 3,
	"RB2": 44, "TE2": 88, "WR4": 17, "WR5": 18,
	"RB3": 33, "TE3": 85, "RB4": 45, "TE4": 89, "RB5": 22, "TE5": 86,
	"DL5": 95, "DL6": 98, "DL7": 90, "DL8": 96, "DL9": 93, "DL10": 99, "DL11": 78,
	"LB4": 56, "LB5": 53, "LB6": 57, "LB7": 51, "LB8": 59, "LB9": 50, "LB10": 48, "LB11": 49,
	"DB5": 26, "DB6": 29, "DB7": 34, "DB8": 37, "DB9": 23, "DB10": 38, "DB11": 27,
}

## Ratings that came later. They are drawn from a stream of their own, so the
## players a seed has always made keep the ratings they had.
const LATER := ["zone_coverage", "route_running", "footwork"]


static func offense_team(rng: RandomNumberGenerator) -> TeamData:
	var t := TeamData.new()
	t.city = "Bay Harbor"
	t.nickname = "Herons"
	t.abbr = "BHH"
	t.scheme = DefScheme.TAMPA_2
	t.primary = Color(0.04, 0.40, 0.47)
	t.secondary = Color(0.98, 0.60, 0.16)
	Uniform.dress(t, Uniform.HOME)
	_fill(t, FC.OFF_ROLES, rng)
	_fill_rest(t, rng)
	return t


static func defense_team(rng: RandomNumberGenerator) -> TeamData:
	var t := TeamData.new()
	t.city = "Granite Ridge"
	t.nickname = "Stags"
	t.abbr = "GRS"
	t.scheme = DefScheme.COVER_3
	t.primary = Color(0.45, 0.08, 0.13)
	t.secondary = Color(0.80, 0.66, 0.24)
	Uniform.dress(t, Uniform.AWAY)
	_fill(t, FC.DEF_ROLES, rng)
	_fill_rest(t, rng)
	return t


## Both teams, each with a full roster. Index 0 is the Herons.
static func both(rng: RandomNumberGenerator) -> Array[TeamData]:
	var out: Array[TeamData] = [offense_team(rng), defense_team(rng)]
	return out


## Every role the first pass left empty. These come from a separate random
## stream, so the players a seeded practice drive has always had stay the same.
static func _fill_rest(t: TeamData, rng: RandomNumberGenerator) -> void:
	var extra := RandomNumberGenerator.new()
	extra.seed = hash([rng.seed, t.abbr])
	var roles: Array = []
	for role: String in FC.OFF_ROLES + FC.DEF_ROLES + [FC.KICKER]:
		if not t.roster.has(role):
			roles.append(role)
	_fill(t, roles, extra)
	# And the men who come on for a play now and then, from dice of their own.
	var more := RandomNumberGenerator.new()
	more.seed = hash([rng.seed, t.abbr, "bench"])
	for place: String in Personnel.BENCH:
		t.bench[place] = make_player(place, more)
	more.seed = hash([rng.seed, t.abbr, "defense bench"])
	for place: String in DefPersonnel.BENCH:
		t.bench[place] = make_player(place, more)


static func _fill(t: TeamData, roles: Array, rng: RandomNumberGenerator) -> void:
	var used := {}
	for d: PlayerData in t.roster.values():
		used[d.full_name] = true
	for role: String in roles:
		var d := make_player(role, rng)
		while used.has(d.full_name):
			d = make_player(role, rng)
		used[d.full_name] = true
		t.roster[role] = d


static func make_player(role: String, rng: RandomNumberGenerator) -> PlayerData:
	var d := PlayerData.new()
	d.pos = role
	d.number = ROLE_NUMBER.get(role, 0)
	d.full_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
	d.skin = rng.randi() % 4
	var arch: Dictionary = ARCH[ROLE_ARCH[role]]
	var later := RandomNumberGenerator.new()
	later.seed = hash([d.full_name, role, rng.seed])
	for key: String in PlayerData.RATINGS:
		if arch.has(key):
			var v: int = arch[key]
			var from := later if key in LATER else rng
			d.set(key, clampi(v + from.randi_range(-3, 3), 20, 99))
	Ratings.hold_speed(d)
	# The defensive skills came later still, and follow from the ratings above.
	Ratings.derive_defense(d, later)
	return d
