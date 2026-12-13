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

const ARCH := {
	"QB": {"speed": 76, "accel": 80, "agility": 78, "strength": 62, "awareness": 86, "throw_power": 90, "throw_acc": 87, "break_tackle": 52},
	"RB": {"speed": 90, "accel": 92, "agility": 90, "strength": 74, "awareness": 80, "catching": 72, "break_tackle": 84, "pass_block": 58, "run_block": 50},
	"WR": {"speed": 92, "accel": 91, "agility": 90, "strength": 60, "awareness": 82, "catching": 90, "break_tackle": 66, "run_block": 50},
	"SLOT": {"speed": 90, "accel": 92, "agility": 93, "strength": 56, "awareness": 82, "catching": 87, "break_tackle": 68, "run_block": 46},
	"TE": {"speed": 81, "accel": 81, "agility": 75, "strength": 80, "awareness": 80, "catching": 83, "break_tackle": 76, "pass_block": 68, "run_block": 74},
	"OL": {"speed": 58, "accel": 66, "agility": 56, "strength": 90, "awareness": 80, "pass_block": 85, "run_block": 85},
	"DE": {"speed": 77, "accel": 83, "agility": 72, "strength": 84, "awareness": 78, "tackle": 80, "pass_rush": 85, "coverage": 35},
	"DT": {"speed": 66, "accel": 74, "agility": 60, "strength": 92, "awareness": 78, "tackle": 82, "pass_rush": 80, "coverage": 25},
	"LB": {"speed": 82, "accel": 84, "agility": 77, "strength": 80, "awareness": 82, "tackle": 86, "pass_rush": 72, "coverage": 68, "catching": 55},
	"CB": {"speed": 91, "accel": 91, "agility": 90, "strength": 58, "awareness": 80, "tackle": 66, "pass_rush": 40, "coverage": 86, "catching": 64},
	"K": {"speed": 62, "accel": 64, "agility": 62, "strength": 52, "awareness": 76, "kick_power": 86, "kick_acc": 85},
	"S": {"speed": 88, "accel": 88, "agility": 84, "strength": 68, "awareness": 84, "tackle": 77, "pass_rush": 45, "coverage": 81, "catching": 66},
}

const ROLE_ARCH := {
	"QB": "QB", "RB": "RB", "X": "WR", "Z": "WR", "H": "SLOT", "Y": "TE",
	"LT": "OL", "LG": "OL", "C": "OL", "RG": "OL", "RT": "OL",
	"DE1": "DE", "DE2": "DE", "DT1": "DT", "DT2": "DT",
	"WLB": "LB", "MLB": "LB", "SLB": "LB", "CB1": "CB", "CB2": "CB", "FS": "S", "SS": "S",
	"K": "K",
}

const ROLE_NUMBER := {
	"QB": 12, "RB": 28, "X": 81, "Z": 84, "H": 11, "Y": 87,
	"LT": 72, "LG": 66, "C": 55, "RG": 64, "RT": 77,
	"DE1": 94, "DT1": 97, "DT2": 92, "DE2": 91,
	"WLB": 52, "MLB": 54, "SLB": 58, "CB1": 24, "CB2": 21, "FS": 31, "SS": 43,
	"K": 3,
}

const RATING_KEYS := [
	"speed", "accel", "agility", "strength", "awareness", "throw_power", "throw_acc",
	"catching", "break_tackle", "tackle", "coverage", "pass_block", "run_block", "pass_rush",
	"kick_power", "kick_acc",
]


static func offense_team(rng: RandomNumberGenerator) -> TeamData:
	var t := TeamData.new()
	t.city = "Bay Harbor"
	t.nickname = "Herons"
	t.abbr = "BHH"
	t.jersey = Color(0.04, 0.40, 0.47)
	t.numbers = Color(0.96, 0.96, 0.94)
	t.helmet = Color(0.93, 0.93, 0.90)
	t.pants = Color(0.90, 0.90, 0.88)
	t.accent = Color(0.98, 0.60, 0.16)
	_fill(t, FC.OFF_ROLES, rng)
	_fill_rest(t, rng)
	return t


static func defense_team(rng: RandomNumberGenerator) -> TeamData:
	var t := TeamData.new()
	t.city = "Granite Ridge"
	t.nickname = "Stags"
	t.abbr = "GRS"
	t.jersey = Color(0.93, 0.93, 0.93)
	t.numbers = Color(0.45, 0.08, 0.13)
	t.helmet = Color(0.45, 0.08, 0.13)
	t.pants = Color(0.80, 0.66, 0.24)
	t.accent = Color(0.80, 0.66, 0.24)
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
	for key: String in RATING_KEYS:
		if arch.has(key):
			var v: int = arch[key]
			d.set(key, clampi(v + rng.randi_range(-3, 3), 20, 99))
	return d
