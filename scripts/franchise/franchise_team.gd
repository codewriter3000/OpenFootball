class_name FranchiseTeam
extends RefCounted
## One club in a franchise: who it is, what it wears, who is on the roster
## and who starts.

var id := 0
var city := ""
var nickname := ""
var abbr := ""
var primary := Color(0.1, 0.3, 0.6)
var secondary := Color(0.9, 0.9, 0.9)
var is_human := false
var players: Array[PlayerData] = []
var depth := DepthChart.new()
var scheme := ""                 # the DefScheme its defense plays, "" until there is a roster
var scheme_pick := ""            # the one the person asked for, "" for the best fit


func full_name() -> String:
	return "%s %s" % [city, nickname]


func find(player_id: int) -> PlayerData:
	for p: PlayerData in players:
		if p.id == player_id:
			return p
	return null


func count(pos: String) -> int:
	var n := 0
	for p: PlayerData in players:
		if p.pos == pos:
			n += 1
	return n


func counts() -> Dictionary:
	var out := {}
	for pos: String in Ratings.POSITIONS:
		out[pos] = 0
	for p: PlayerData in players:
		out[p.pos] = int(out.get(p.pos, 0)) + 1
	return out


func add(p: PlayerData, rng: RandomNumberGenerator) -> void:
	var taken := {}
	for other: PlayerData in players:
		taken[other.number] = true
	if p.number <= 0 or taken.has(p.number):
		p.number = PlayerGen.free_number(p, taken, rng)
	players.append(p)


func remove(player_id: int) -> PlayerData:
	var p := find(player_id)
	if p != null:
		players.erase(p)
		depth.repair(players)
	return p


## role -> PlayerData for the eleven on each side and the kicker.
func lineup() -> Dictionary:
	var out := {}
	for role: String in DepthChart.ORDER:
		var p := find(depth.starter(role))
		if p != null:
			out[role] = p
	return out


## Who comes on for another grouping of players: the next man on the depth
## chart at running back, tight end and receiver, or the best there is who
## does not start. A place nobody can fill is left out.
func bench() -> Dictionary:
	var starting := lineup().values()
	var out := {}
	for want: Array in [["RB2", "RB", ["RB"]], ["TE2", "TE", ["Y"]], ["WR4", "WR", ["X", "Z", "H"]]]:
		var best: PlayerData = null
		for role: String in want[2]:
			for id: int in depth.slots.get(role, []):
				var p := find(id)
				if best == null and p != null and p.pos == want[1] and p not in starting:
					best = p
		if best == null:
			for p: PlayerData in players:
				if p.pos == want[1] and p not in starting and (best == null or p.ovr > best.ovr):
					best = p
		if best != null:
			out[want[0]] = best
	return out


## The average overall of the 23 starters, each judged where he lines up.
func overall() -> int:
	var line := lineup()
	if line.is_empty():
		return 0
	var total := 0.0
	for role: String in line:
		total += DepthChart.fit(role, line[role])
	return int(round(total / float(line.size())))


## What stops this roster playing a game, in plain words.
func problems() -> Array[String]:
	var out: Array[String] = []
	if players.size() > Ratings.ROSTER_SIZE:
		out.append("%d players: release %d to get down to %d." % [players.size(), players.size() - Ratings.ROSTER_SIZE, Ratings.ROSTER_SIZE])
	elif players.size() < Ratings.ROSTER_SIZE:
		out.append("%d players: sign %d more to reach %d." % [players.size(), Ratings.ROSTER_SIZE - players.size(), Ratings.ROSTER_SIZE])
	out.append_array(depth.problems(players))
	return out


## What the match engine plays with. Colours are filled in by Uniform.
func team_data() -> TeamData:
	var t := TeamData.new()
	t.city = city
	t.nickname = nickname
	t.abbr = abbr
	t.primary = primary
	t.secondary = secondary
	Uniform.dress(t, Uniform.HOME)
	t.roster = lineup()
	t.bench = bench()
	t.scheme = scheme if scheme != "" else DefScheme.DEFAULT
	return t


func to_dict() -> Dictionary:
	var ids: Array[int] = []
	for p: PlayerData in players:
		ids.append(p.id)
	return {
		"id": id, "city": city, "nickname": nickname, "abbr": abbr,
		"primary": primary.to_html(false), "secondary": secondary.to_html(false),
		"human": is_human, "players": ids, "depth": depth.to_dict(),
		"scheme": scheme, "scheme_pick": scheme_pick,
	}


## `by_id` is every player in the franchise, id -> PlayerData.
static func from_dict(d: Dictionary, by_id: Dictionary) -> FranchiseTeam:
	var t := FranchiseTeam.new()
	t.id = int(d.get("id", 0))
	t.city = String(d.get("city", ""))
	t.nickname = String(d.get("nickname", ""))
	t.abbr = String(d.get("abbr", ""))
	t.primary = Color.html(String(d.get("primary", "1a4d99")))
	t.secondary = Color.html(String(d.get("secondary", "e6e6e6")))
	t.is_human = bool(d.get("human", false))
	for pid: Variant in d.get("players", []):
		if by_id.has(int(pid)):
			t.players.append(by_id[int(pid)])
	t.depth = DepthChart.from_dict(d.get("depth", {}))
	var base := String(d.get("scheme", ""))
	t.scheme = base if base in DefScheme.ALL else ""
	var pick := String(d.get("scheme_pick", ""))
	t.scheme_pick = pick if pick in DefScheme.ALL else ""
	return t
