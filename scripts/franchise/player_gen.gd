class_name PlayerGen
extends RefCounted
## Makes franchise players: veterans for the first draft, and a rookie class
## each year after. Unlike the two exhibition teams, these are spread from
## journeymen to stars, with an age and room (or not) to improve.
##
## Names are assembled from the generic lists below; nobody real is meant.

const FIRST := [
	"Marcus", "Dale", "Theo", "Andre", "Luis", "Kofi", "Owen", "Jalen", "Pete", "Ravi",
	"Sione", "Grant", "Malik", "Tobias", "Emeka", "Cody", "Hiro", "Desmond", "Wyatt", "Nico",
	"Tariq", "Brandt", "Elias", "Jonah", "Kai", "Russ", "Mateo", "Darnell", "Felix", "Soren",
	"Amari", "Beckett", "Cal", "Dante", "Ezra", "Finn", "Gideon", "Hollis", "Idris", "Jasper",
	"Keanu", "Lamar", "Milo", "Nash", "Omari", "Paxton", "Quincy", "Rafael", "Silas", "Tavita",
	"Ulises", "Vance", "Wendell", "Xavier", "Yusuf", "Zeke", "Abel", "Boone", "Cyrus", "Dmitri",
	"Enzo", "Fabian", "Garrick", "Hakeem", "Ivo", "Jerome", "Kendrick", "Leif", "Maceo", "Nolan",
	"Otis", "Percy", "Reggie", "Stellan", "Tyrell", "Vaughn", "Walker", "Anders", "Bram", "Cortez",
	"Deshawn", "Eamon", "Florian", "Gus", "Harlan", "Isaiah", "Joaquin", "Kwame", "Lorenzo", "Mose",
]
const LAST := [
	"Halloran", "Okafor", "Brightwater", "Delacroix", "Tanaka", "Whitlock", "Mbeki", "Castellan",
	"Rourke", "Vandermeer", "Ashby", "Fonoti", "Greaves", "Lindqvist", "Marlowe", "Nakoa",
	"Oyelaran", "Pruitt", "Quintero", "Radcliffe", "Santoro", "Thackeray", "Underhill", "Vasquez",
	"Wainwright", "Yarrow", "Zielinski", "Bellweather", "Cardoza", "Dunmore",
	"Abernathy", "Balogun", "Calloway", "Dragovic", "Eastlake", "Fairweather", "Galloway", "Hargrove",
	"Ironwood", "Jankowski", "Kealoha", "Lockridge", "Montclair", "Nwosu", "Ostrander", "Pemberton",
	"Quimby", "Ravenscroft", "Sorensen", "Tuilagi", "Umeh", "Villanueva", "Westbrook", "Yamada",
	"Zamora", "Aldridge", "Birchfield", "Crowhurst", "Devereux", "Ekwueme", "Farrow", "Gauthier",
	"Holloway", "Iglesias", "Jessup", "Kowalczyk", "Lassiter", "Maddox", "Northcott", "Obuya",
	"Penhallow", "Rasmussen", "Stonebridge", "Talbot", "Ugwu", "Vickery", "Winterbourne", "Yeboah",
	"Zubiri", "Ackerley", "Blackwood", "Cresswell", "Dalgaard", "Eriksen", "Faleolo", "Goodfellow",
	"Hathaway", "Ibekwe", "Kettering", "Lumley", "Makana", "Nettleton", "Oakhurst", "Prescott",
	"Redfearn", "Salazar", "Tennyson", "Uzoma", "Varga", "Wolcott", "Adeyemi", "Barlow",
	"Coldwell", "Draper", "Ellery", "Fitzroy", "Gillingham", "Hawthorne", "Ingram", "Joubert",
	"Kilbride", "Longfellow", "Merriweather", "Novak", "Oduya", "Pascoe", "Rutledge", "Sandoval",
	"Tremaine", "Vanterpool", "Wexford", "Yancey", "Alarie", "Brackett", "Cavanagh", "Dunleavy",
	"Esposito", "Finau", "Grimaldi", "Hartigan", "Ives", "Kaleikini", "Larkspur", "Mwangi",
]

## Which exhibition archetype each position starts from.
const ARCH := {
	"QB": ["QB"], "RB": ["RB"], "WR": ["WR", "SLOT"], "TE": ["TE"],
	"OT": ["OL"], "OG": ["OL"], "C": ["OL"],
	"DE": ["DE"], "DT": ["DT"], "LB": ["LB"], "CB": ["CB"], "S": ["S"], "K": ["K"],
}

## Shirt numbers by position, as [low, high] ranges in order of preference.
const NUMBERS := {
	"QB": [[1, 19]], "K": [[1, 19]],
	"RB": [[20, 49]], "WR": [[80, 89], [10, 19]], "TE": [[80, 89], [40, 49]],
	"OT": [[70, 79], [60, 69]], "OG": [[60, 69], [70, 79]], "C": [[50, 59], [60, 79]],
	"DE": [[90, 99], [50, 59]], "DT": [[90, 99], [70, 79]], "LB": [[50, 59], [40, 49], [90, 99]],
	"CB": [[20, 39]], "S": [[20, 49]],
}


## One player at `pos` whose overall is close to `target`.
static func make(pos: String, target: int, age: int, room: int, rng: RandomNumberGenerator) -> PlayerData:
	var d := PlayerData.new()
	d.pos = pos
	d.full_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
	d.skin = rng.randi() % 4
	d.age = age
	var kinds: Array = ARCH[pos]
	var arch: Dictionary = Teams.ARCH[kinds[rng.randi() % kinds.size()]]
	for key: String in PlayerData.RATINGS:
		if arch.has(key):
			var v: int = arch[key]
			d.set(key, clampi(v + rng.randi_range(-5, 5), 20, 99))
	Ratings.lean(d, rng)
	Ratings.hold_speed(d)
	# He is built the way players always were, from the ratings there have
	# always been, so a seed still makes the men it made. The physical ratings
	# only move half as far, so it takes a few passes.
	var ovr := Ratings.overall_v3(d)
	for i in 4:
		if ovr == target:
			break
		Ratings.shift_v3(d, float(target - ovr) * 1.25)
		ovr = Ratings.overall_v3(d)
	# The defensive skills follow from those, drawn from a stream of his own.
	# They can leave his overall a point either side of where it was.
	var own := RandomNumberGenerator.new()
	own.seed = Ratings.stream_seed([d.full_name, pos, age, "defense"])
	Ratings.derive_defense(d, own)
	Ratings.refresh(d)
	d.potential = clampi(d.ovr + maxi(room, 0), d.ovr, 99)
	return d


static func _bell(rng: RandomNumberGenerator, mean: float, spread: float, low: int, high: int) -> int:
	return clampi(int(round(rng.randfn(mean, spread))), low, high)


## A veteran for the first draft: anything from a camp body to a star.
static func veteran(pos: String, rng: RandomNumberGenerator) -> PlayerData:
	var age := clampi(21 + int(absf(rng.randfn(0.0, 4.6))) + rng.randi_range(0, 2), 21, 36)
	var target := _bell(rng, 69.0, 9.0, 45, 97)
	var room := 0
	if age <= 26:
		room = rng.randi_range(0, (27 - age) * 3)
	return make(pos, target, age, room, rng)


## A rookie: raw now, with more or less of a future.
static func rookie(pos: String, rng: RandomNumberGenerator) -> PlayerData:
	var target := _bell(rng, 61.0, 8.0, 42, 86)
	return make(pos, target, rng.randi_range(21, 23), rng.randi_range(2, 20), rng)


## `per_team` players of each position for every team in `quota`, times `extra`.
static func pool(teams: int, extra: float, rookies: bool, rng: RandomNumberGenerator, quota: Dictionary = Ratings.QUOTA) -> Array[PlayerData]:
	var out: Array[PlayerData] = []
	for pos: String in Ratings.POSITIONS:
		var n := int(ceil(float(quota.get(pos, 0)) * float(teams) * extra))
		for i in n:
			out.append(rookie(pos, rng) if rookies else veteran(pos, rng))
	return out


## A free shirt number for `p` among `taken` (a number -> true dictionary).
static func free_number(p: PlayerData, taken: Dictionary, rng: RandomNumberGenerator) -> int:
	for span: Array in NUMBERS.get(p.pos, []):
		var free: Array[int] = []
		for n in range(int(span[0]), int(span[1]) + 1):
			if not taken.has(n):
				free.append(n)
		if not free.is_empty():
			return free[rng.randi() % free.size()]
	for n in range(1, 100):
		if not taken.has(n):
			return n
	return 0
