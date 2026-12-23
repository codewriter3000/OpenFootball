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


## Fills in a team from pool entry `index`.
static func apply(team: FranchiseTeam, index: int) -> void:
	var e: Array = POOL[posmod(index, POOL.size())]
	team.city = e[0]
	team.nickname = e[1]
	team.abbr = e[2]
	team.primary = Color.html(e[3])
	team.secondary = Color.html(e[4])


## The first pool entry no team in `teams` is using, searching from `start`.
static func unused(teams: Array, start: int = 0) -> int:
	for step in POOL.size():
		var i := posmod(start + step, POOL.size())
		var taken := false
		for t: FranchiseTeam in teams:
			if t.nickname == String(POOL[i][1]) and t.city == String(POOL[i][0]):
				taken = true
		if not taken:
			return i
	return posmod(start, POOL.size())


## "Bay Harbor", "Herons" -> "BHH".
static func make_abbr(city: String, nickname: String) -> String:
	var out := ""
	for word: String in city.split(" ", false):
		out += word.substr(0, 1)
	out += nickname.substr(0, 1)
	if out.length() < 3:
		out = (city.replace(" ", "") + nickname).substr(0, 3)
	return out.to_upper().substr(0, 4)
