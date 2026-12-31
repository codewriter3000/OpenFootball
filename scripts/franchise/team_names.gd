class_name TeamNames
extends RefCounted
## Ready-made identities for new franchise teams: a place, a nickname, an
## abbreviation and two colours. All invented; none is a real club.

## [city, nickname, abbreviation, primary, secondary]
const POOL := [
	["Bay Harbor", "Herons", "BHH", "0a6678", "fa9929"],
	["Granite Ridge", "Stags", "GRS", "731421", "ccA83d"],
	["Port Calloway", "Lanterns", "PCL", "14254f", "f2c230"],
	["Cedar Hollow", "Lumberjacks", "CHL", "1f5c33", "d9c7a0"],
	["Red Mesa", "Scorpions", "RMS", "b0401f", "ead9b0"],
	["Silver Lake", "Otters", "SLO", "3d5c80", "c4ccd4"],
	["Ironbridge", "Hammers", "IBH", "33363d", "f07a1a"],
	["Sunhaven", "Comets", "SHC", "5b2a86", "f5c518"],
	["North Reach", "Glaciers", "NRG", "5fb4d9", "12284a"],
	["Marrow Bay", "Barracudas", "MBB", "0f8f8a", "101418"],
	["Copper Canyon", "Prospectors", "CCP", "b5651d", "163d2b"],
	["Westmark", "Sentinels", "WMS", "1d4ed8", "f2f2f2"],
	["Ashford", "Phantoms", "AFP", "16161a", "b8bcc4"],
	["Thornfield", "Thrashers", "TFT", "c1121f", "111111"],
	["Kingsgate", "Monarchs", "KGM", "6d1f8f", "e0b83a"],
	["Emberton", "Firebirds", "EMF", "e8590c", "1c1c1c"],
	["Galeport", "Cyclones", "GPC", "0b525b", "b5e61d"],
	["Pinecrest", "Grizzlies", "PCG", "5c3a21", "e3b23c"],
	["Blackwater", "Gators", "BWG", "14432a", "f58a1f"],
	["Summit City", "Yaks", "SCY", "6fb7e9", "4a2f1b"],
	["Dune Harbor", "Stingrays", "DHS", "17306b", "dcc48e"],
	["Old Quarry", "Miners", "OQM", "6b7280", "b91c1c"],
	["Fair Meadow", "Mustangs", "FMM", "d62828", "f7f7f7"],
	["Riverbend", "Rapids", "RBR", "2563eb", "a3e635"],
	["Crescent Bay", "Voyagers", "CBV", "312e81", "fb923c"],
	["Starling Heights", "Aviators", "SHA", "38a3d1", "c1272d"],
	["Amber Plains", "Bison", "APB", "d99a1c", "3b2412"],
	["Windrow", "Harvesters", "WRH", "2f6b2f", "f2d544"],
	["Tallgrass", "Coyotes", "TGC", "b08d57", "5a1a28"],
	["Obsidian Peak", "Condors", "OPC", "1b1b1f", "d92323"],
	["Saltmarsh", "Egrets", "SME", "d9478a", "0d6e6e"],
	["Glenrock", "Highlanders", "GRH", "1e5945", "d8c9a3"],
	["Brasswick", "Cannons", "BWC", "a8842c", "1a2340"],
	["Harrow Point", "Beacons", "HPB", "f2c80f", "151515"],
	["Vale City", "Vipers", "VCV", "65a30d", "4c1d95"],
	["Frostholm", "Huskies", "FHH", "9aa9b8", "1e3a5f"],
]

## Colours offered by the swatch buttons, for anyone without a mouse.
const SWATCHES := [
	"c1121f", "e8590c", "f58a1f", "f2c80f", "a3e635", "2f6b2f", "14432a", "0f8f8a",
	"38a3d1", "1d4ed8", "14254f", "312e81", "6d1f8f", "d9478a", "731421", "5c3a21",
	"b08d57", "d9c7a0", "f2f2f2", "b8bcc4", "6b7280", "33363d", "111111",
]


## Leagues larger than the pool go on with towns put together from these, one
## front and one back each.
const FRONTS := [
	"Alder", "Amber", "Birch", "Black", "Bram", "Clear", "Cold", "Crest", "Dun", "Elder",
	"Ember", "Fair", "Fern", "Flint", "Frost", "Glen", "Gold", "Hazel", "High", "Holly",
	"Iron", "Kings", "Lark", "Long", "Maple", "Mill", "Moss", "Oak", "Pine", "Quarry",
	"Raven", "River", "Rose", "Salt", "Stone", "Summer", "Thorn", "Wheat", "Willow", "Winter",
]
const BACKS := [
	"brook", "burn", "bury", "cliff", "combe", "crest", "dale", "fall", "field", "ford",
	"gate", "grove", "haven", "hill", "hurst", "market", "mere", "mont", "moor", "port",
	"ridge", "stead", "ton", "view", "wick",
]
const MORE_NICKNAMES := [
	"Badgers", "Blacksmiths", "Bobcats", "Bulldozers", "Captains", "Condors", "Coyotes", "Cyclones", "Drifters",
	"Engineers", "Firebirds", "Foxes", "Gators", "Grizzlies", "Hornets", "Huskies", "Jackals", "Kestrels",
	"Lynx", "Mammoths", "Mariners", "Miners", "Monarchs", "Mustangs", "Navigators", "Owls", "Pioneers",
	"Pythons", "Railmen", "Rangers", "Sharks", "Stallions", "Storm", "Tempest", "Thunder", "Voyagers", "Wolverines",
]

static var _more: Array = []


## Everything there is to pick from: the pool, then the made-up towns.
static func count() -> int:
	return POOL.size() + FRONTS.size() * BACKS.size()


## Entry `index` of the pool and the made-up towns after it.
static func entry(index: int) -> Array:
	var i := posmod(index, count())
	if i < POOL.size():
		return POOL[i]
	if _more.is_empty():
		_more = _make_more()
	return _more[i - POOL.size()]


static func _make_more() -> Array:
	var colours: Array = []
	for a: String in SWATCHES:
		for b: String in SWATCHES:
			if a != b and Uniform.problems(Color.html(a), Color.html(b)).is_empty():
				colours.append([a, b])
	var used := {}
	for e: Array in POOL:
		used[e[2]] = true
	var out: Array = []
	var total := FRONTS.size() * BACKS.size()
	for i in total:
		# Steps that share no factor with the sizes, so that neighbours differ
		# and every town still comes up once.
		var at := i * 377 % total
		var front: String = FRONTS[at / BACKS.size()]
		var back: String = BACKS[at % BACKS.size()]
		var nickname: String = MORE_NICKNAMES[i % MORE_NICKNAMES.size()]
		var pair: Array = colours[i * 211 % colours.size()]
		out.append([front + back, nickname, _free_abbr(front, back, nickname, used), pair[0], pair[1]])
	return out


## Three letters of the town in order, or four if those are all in use.
static func _free_abbr(front: String, back: String, nickname: String, used: Dictionary) -> String:
	var town := (front + back).to_upper()
	var tries: Array[String] = [
		town[0] + back[0].to_upper() + nickname[0], town.substr(0, 3), town.substr(0, 2) + back[0].to_upper()]
	for i in range(1, town.length()):
		for j in range(i + 1, town.length()):
			tries.append(town[0] + town[i] + town[j])
	for t: String in tries.duplicate():
		tries.append(t + nickname[0])
	for t: String in tries:
		if not used.has(t):
			used[t] = true
			return t
	return tries[0]


## Fills in a team from entry `index`.
static func apply(team: FranchiseTeam, index: int) -> void:
	var e := entry(index)
	team.city = e[0]
	team.nickname = e[1]
	team.abbr = e[2]
	team.primary = Color.html(e[3])
	team.secondary = Color.html(e[4])


static func name_key(city: String, nickname: String) -> String:
	return city + "|" + nickname


## The names and the abbreviations `teams` have, for free_entry().
static func names_of(teams: Array) -> Dictionary:
	var out := {}
	for t: FranchiseTeam in teams:
		out[name_key(t.city, t.nickname)] = true
		out[t.abbr.to_upper()] = true
	return out


## The first entry no team in `teams` is using, searching from `start`.
static func unused(teams: Array, start: int = 0) -> int:
	return free_entry(names_of(teams), start)


## The same for a set of names from names_of(). The pool is gone through
## before any made-up town is used.
static func free_entry(taken: Dictionary, start: int = 0) -> int:
	if start < POOL.size():
		for step in POOL.size():
			var i := posmod(start + step, POOL.size())
			if not taken.has(name_key(POOL[i][0], POOL[i][1])):
				return i
	for step in count():
		var i := posmod(maxi(start, POOL.size()) + step, count())
		var e := entry(i)
		if not taken.has(name_key(e[0], e[1])) and not taken.has(e[2]):
			return i
	return posmod(start, count())


## Which entry a team is, by its name, or -1.
static func index_of(city: String, nickname: String) -> int:
	for i in count():
		var e := entry(i)
		if e[0] == city and e[1] == nickname:
			return i
	return -1


## "Bay Harbor", "Herons" -> "BHH".
static func make_abbr(city: String, nickname: String) -> String:
	var out := ""
	for word: String in city.split(" ", false):
		out += word.substr(0, 1)
	out += nickname.substr(0, 1)
	if out.length() < 3:
		out = (city.replace(" ", "") + nickname).substr(0, 3)
	return out.to_upper().substr(0, 4)
