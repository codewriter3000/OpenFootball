class_name Playoffs
extends RefCounted
## A whole postseason: one bracket for the league, or several (one per
## conference, or conferences sharing brackets) and then a final bracket for
## their winners. With the rescue rule an odd number of winners is joined by
## the best of the beaten finalists.

var brackets: Array[Bracket] = []
var final: Bracket = null
var ranks := {}                  # team id -> place in the league table, 0 best
var host := "seed"
var rescue := ""                 # see Bracket.rescue
var shared := false              # true if a bracket has teams from more than one conference


## Seeds every bracket from the table.
static func start(table: Standings) -> Playoffs:
	var rules := table.rules
	var p := Playoffs.new()
	p.host = rules.host
	p.rescue = rules.rescue_rule()
	var order := table.rank(rules.team_ids())
	for i in order.size():
		p.ranks[order[i]] = i
	var scopes := rules.scopes()
	for s: Dictionary in scopes:
		var field := Seeding.field(table, s["teams"])
		var title: String = "Playoffs" if scopes.size() == 1 else "%s playoffs" % s["name"]
		p.brackets.append(Bracket.make(title, field, rules.layout(field.size()), rules.reseed, rules.host, p.ranks, p.rescue))
		if (s["conferences"] as Array).size() > 1:
			p.shared = true
	p._check_final()
	return p


## Once every bracket has a winner, they play off for the title.
func _check_final() -> void:
	if final != null or brackets.size() < 2:
		return
	var champs: Array[int] = []
	for b: Bracket in brackets:
		if b.champion() < 0:
			return
		champs.append(b.champion())
	champs.sort_custom(func(a: int, b: int) -> bool: return int(ranks.get(a, 0)) < int(ranks.get(b, 0)))
	var back: Array = []
	var beaten_by := -1
	if _rescue_due():
		var saved := _best_finalist()
		if not saved.is_empty():
			champs.append(int(saved["team"]))
			beaten_by = int(saved["by"])
			back = [champs.size() - 1]
	var layout := LeagueRules.standard_slots(champs.size() if rescue != "" else LeagueRules.bracket_size(champs.size()))
	# The team that comes back does not go straight to the one that beat it.
	if not back.is_empty() and champs.size() >= 4:
		var at := layout.find(champs.size())
		var against := int(layout[at + 1 if at % 2 == 0 else at - 1])
		if champs[against - 1] == beaten_by:
			var other := layout.find(champs.size() - 1)
			layout[at] = champs.size() - 1
			layout[other] = champs.size()
	final = Bracket.make("Championship", champs, layout, false, host, ranks, rescue, back)


## True if the bracket winners are an odd number and a beaten finalist is to
## join them.
func _rescue_due() -> bool:
	return rescue != "" and brackets.size() > 1 and brackets.size() % 2 == 1


## The beaten finalist who played the best game: {"team", "by"} as team ids.
func _best_finalist() -> Dictionary:
	var best := {}
	var best_key: Array = []
	for b: Bracket in brackets:
		var found := Bracket.best_loser(b.rounds.back(), rescue, b)
		if found.is_empty():
			continue
		var g: Dictionary = b.rounds.back()[0]
		var lost := int(found["seed"])
		var scored := int(g["sa"]) if int(g["a"]) == lost else int(g["sb"])
		var margin := absi(int(g["sa"]) - int(g["sb"]))
		var place := int(ranks.get(b.team(lost), 0))
		var key: Array = [-scored, margin, place] if rescue == "points" else [margin, -scored, place]
		if best.is_empty() or key < best_key:
			best = {"team": b.team(lost), "by": b.team(int(found["by"]))}
			best_key = key
	return best


func all() -> Array[Bracket]:
	var out: Array[Bracket] = brackets.duplicate()
	if final != null:
		out.append(final)
	return out


## Games ready to be played now: [{"bracket", "index", "home", "away"}] with
## team ids for home and away.
func pending() -> Array:
	var out: Array = []
	var live: Array[Bracket] = brackets
	if final != null:
		live = [final]
	for b: Bracket in live:
		for i: int in b.pending():
			var g: Dictionary = b.rounds.back()[i]
			var sides := b.sides(g)
			out.append({"bracket": b, "index": i, "home": b.team(sides[0]), "away": b.team(sides[1])})
	return out


## Home and away scores for one of the games from `pending`.
func record(entry: Dictionary, home_score: int, away_score: int) -> bool:
	var b: Bracket = entry["bracket"]
	var g: Dictionary = b.rounds.back()[int(entry["index"])]
	var home_is_a := b.team(int(g["a"])) == int(entry["home"])
	var ok := b.record(int(entry["index"]), home_score if home_is_a else away_score, away_score if home_is_a else home_score)
	_check_final()
	return ok


func champion() -> int:
	if brackets.size() == 1:
		return brackets[0].champion()
	return -1 if final == null else final.champion()


## "Semifinals", "Eastern playoffs: Final", "Championship" ...
func stage() -> String:
	if final != null:
		return "Championship" if final.rounds.back().size() == 1 else "Championship %s" % Bracket.round_name(final.rounds.back().size()).to_lower()
	var most := 0
	for b: Bracket in brackets:
		if not b.pending().is_empty():
			most = maxi(most, b.rounds.back().size())
	if brackets.size() > 1:
		return "%s %s" % ["Bracket" if shared else "Conference", Bracket.round_name(most).to_lower()] if most > 0 else "Playoffs"
	return Bracket.round_name(most) if most > 0 else "Playoffs"


## True while `team_id` is in the playoffs and can still win them.
func alive(team_id: int) -> bool:
	if waiting(team_id):
		return true
	if final != null and final.seeds.has(team_id):
		return not final.eliminated(team_id)
	var entered := false
	for b: Bracket in brackets:
		if b.seeds.has(team_id):
			entered = true
			if b.eliminated(team_id):
				return false
	return entered and final == null


## True while `team_id` has lost a game but may still be the loser who
## comes back: its round, or the other brackets, are not finished.
func waiting(team_id: int) -> bool:
	for b: Bracket in all():
		if b.waiting(team_id):
			return true
	if final != null or not _rescue_due():
		return false
	for b: Bracket in brackets:
		if b.finished() and b.seeds.has(team_id) and b.champion() != team_id:
			var g: Dictionary = b.rounds.back()[0]
			return b.team(int(g["a"])) == team_id or b.team(int(g["b"])) == team_id
	return false


func made_it(team_id: int) -> bool:
	for b: Bracket in brackets:
		if b.seeds.has(team_id):
			return true
	return false


func to_dict() -> Dictionary:
	var list: Array = []
	for b: Bracket in brackets:
		list.append(b.to_dict())
	var r := {}
	for id: int in ranks:
		r[str(id)] = ranks[id]
	return {"brackets": list, "final": final.to_dict() if final != null else {}, "ranks": r, "host": host,
		"rescue": rescue, "shared": shared}


static func from_dict(d: Dictionary) -> Playoffs:
	var p := Playoffs.new()
	p.host = String(d.get("host", "seed"))
	p.rescue = String(d.get("rescue", ""))
	p.shared = bool(d.get("shared", false))
	var r: Dictionary = d.get("ranks", {})
	for key: String in r:
		p.ranks[int(key)] = int(r[key])
	for bd: Dictionary in d.get("brackets", []):
		p.brackets.append(Bracket.from_dict(bd))
	var f: Dictionary = d.get("final", {})
	if not f.is_empty():
		p.final = Bracket.from_dict(f)
	return p
