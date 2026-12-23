class_name Bracket
extends RefCounted
## One knockout bracket. Teams are known by seed index (0 is the top seed);
## a game is {"a", "b", "sa", "sb", "win", "done"} where a side of -1 is
## nobody, so the other side goes through without playing.
##
## Round one comes from a layout: seed numbers in bracket order, two at a
## time, with numbers past the end of the field standing for byes. After
## that either the winners of neighbouring games meet (a fixed bracket), or
## the survivors are reseeded so the best one left plays the worst.
##
## With the rescue rule there are no byes to make the numbers work. When a
## round leaves an odd number of teams, the loser who played the best game
## comes back as the lowest seed, and that round is drawn best against worst.

var title := ""
var seeds: Array[int] = []       # team ids, top seed first
var ranks := {}                  # team id -> place in the league table, 0 best
var reseed := false
var host := "seed"               # who is at home: the better "seed", or the better "record"
var rescue := ""                 # "" for byes, or how the loser who comes back is chosen: "margin" or "points"
var rescued: Array = []          # [{"seed": seed index, "round": the round it came back for}]
var rounds: Array = []


## `p_back` lists seed indices that are in this bracket because they were
## rescued from another one: they count as the lowest seeds from the start.
static func make(p_title: String, p_seeds: Array, layout: Array, p_reseed: bool, p_host: String, p_ranks: Dictionary,
		p_rescue: String = "", p_back: Array = []) -> Bracket:
	var b := Bracket.new()
	b.title = p_title
	b.seeds.assign(p_seeds)
	b.reseed = p_reseed
	b.host = p_host
	b.ranks = p_ranks
	b.rescue = p_rescue
	for i: int in p_back:
		b.rescued.append({"seed": i, "round": 0})
	var first: Array = []
	for i in range(0, layout.size() - 1, 2):
		first.append(_game(b._index(layout[i]), b._index(layout[i + 1])))
	b.rounds.append(first)
	b._settle()
	return b


func _index(seed_number: int) -> int:
	return seed_number - 1 if seed_number >= 1 and seed_number <= seeds.size() else -1


static func _game(a: int, b: int) -> Dictionary:
	return {"a": a, "b": b, "sa": -1, "sb": -1, "win": -1, "done": false}


func team(seed_index: int) -> int:
	return seeds[seed_index] if seed_index >= 0 and seed_index < seeds.size() else -1


## [home seed index, away seed index] for a game with two teams in it.
func sides(g: Dictionary) -> Array[int]:
	var a: int = g["a"]
	var b: int = g["b"]
	var a_home := _order(a) < _order(b)
	if host == "record" and ranks.has(team(a)) and ranks.has(team(b)):
		a_home = int(ranks[team(a)]) < int(ranks[team(b)])
	var out: Array[int] = [a, b]
	if not a_home:
		out = [b, a]
	return out


## Where a seed stands when teams are put in order: a rescued team comes
## after everyone who has not lost.
func _order(seed_index: int) -> int:
	for i in rescued.size():
		if int(rescued[i]["seed"]) == seed_index:
			return 1000 + i
	return seed_index


## True if this seed is playing in `round_index` because it was rescued.
func came_back(seed_index: int, round_index: int) -> bool:
	for r: Dictionary in rescued:
		if int(r["seed"]) == seed_index and int(r["round"]) <= round_index:
			return true
	return false


## True if the round with this many games is followed by a rescue.
func _rescue_after(games: int) -> bool:
	return rescue != "" and games > 1 and games % 2 == 1


## 0: still in it (or never was). 1: beaten, but the round is not over and
## its best loser comes back. 2: out.
func _fate(team_id: int) -> int:
	var at := seeds.find(team_id)
	if at < 0:
		return 0
	for r in range(rounds.size() - 1, -1, -1):
		for g: Dictionary in rounds[r]:
			if int(g["a"]) != at and int(g["b"]) != at:
				continue
			if not bool(g["done"]) or int(g["win"]) == at:
				return 0
			var last := r == rounds.size() - 1
			if last and _rescue_after((rounds[r] as Array).size()) and not pending().is_empty() and _order(at) < 1000:
				return 1
			return 2
	return 0


## True once `team_id` has lost in this bracket with no way back.
func eliminated(team_id: int) -> bool:
	return _fate(team_id) == 2


## True while `team_id` has lost but may yet be the loser who comes back.
func waiting(team_id: int) -> bool:
	return _fate(team_id) == 1


## Finishes the games nobody has to play, and moves on while a whole round
## is like that.
func _settle() -> void:
	for guard in 16:
		var current: Array = rounds.back()
		var open := false
		for g: Dictionary in current:
			if bool(g["done"]):
				continue
			if int(g["a"]) < 0 or int(g["b"]) < 0:
				g["win"] = maxi(int(g["a"]), int(g["b"]))
				g["done"] = true
			else:
				open = true
		if open or current.size() <= 1:
			return
		_next_round()


func _next_round() -> void:
	var current: Array = rounds.back()
	var next: Array = []
	var alive: Array[int] = []
	for g: Dictionary in current:
		if int(g["win"]) >= 0:
			alive.append(int(g["win"]))
	var back := -1
	if rescue != "" and alive.size() > 1 and alive.size() % 2 == 1:
		back = int(best_loser(current, rescue, self).get("seed", -1))
		if back >= 0:
			rescued.append({"seed": back, "round": rounds.size()})
			alive.append(back)
	if reseed or back >= 0 or (rescue != "" and current.size() % 2 == 1):
		alive.sort_custom(func(x: int, y: int) -> bool: return _order(x) < _order(y))
		# The team that comes back does not go straight to the one that beat it.
		if back >= 0 and alive.size() >= 4:
			for g: Dictionary in current:
				if bool(g["done"]) and (int(g["a"]) == back or int(g["b"]) == back) and int(g["win"]) == alive[0]:
					alive[-1] = alive[-2]
					alive[-2] = back
		var size := alive.size() + alive.size() % 2 if rescue != "" else LeagueRules.bracket_size(maxi(alive.size(), 1))
		for k in size / 2:
			var low := size - 1 - k
			next.append(_game(alive[k] if k < alive.size() else -1, alive[low] if low < alive.size() else -1))
	else:
		for i in range(0, current.size() - 1, 2):
			next.append(_game(int(current[i]["win"]), int(current[i + 1]["win"])))
	rounds.append(next)


## The loser of `games` who played the best game: {"seed", "by"} with the
## seed index and the seed index of the team that beat it, or {} if nobody
## lost. "margin": beaten by the fewest points, then the most points scored.
## "points": the other way round. A team is only rescued once.
static func best_loser(games: Array, rule: String, b: Bracket) -> Dictionary:
	var best := {}
	var best_key: Array = []
	for g: Dictionary in games:
		if not bool(g["done"]) or int(g["a"]) < 0 or int(g["b"]) < 0:
			continue
		var a_won := int(g["win"]) == int(g["a"])
		var loser := int(g["b"]) if a_won else int(g["a"])
		if b._order(loser) >= 1000:
			continue
		var scored := int(g["sb"]) if a_won else int(g["sa"])
		var margin := absi(int(g["sa"]) - int(g["sb"]))
		var place := int(b.ranks.get(b.team(loser), loser))
		var key: Array = [-scored, margin, place] if rule == "points" else [margin, -scored, place]
		if best.is_empty() or key < best_key:
			best = {"seed": loser, "by": int(g["win"])}
			best_key = key
	return best


## Games in every round from the first to the final, played or not.
func round_sizes() -> Array[int]:
	var out: Array[int] = []
	for games: Array in rounds:
		out.append(games.size())
	var g: int = out.back()
	while g > 1:
		g = (g + 1) / 2 if rescue != "" else g / 2
		out.append(g)
	return out


func current_round() -> int:
	return rounds.size() - 1


## Indices of the games in the current round still to be played.
func pending() -> Array[int]:
	var out: Array[int] = []
	var current: Array = rounds.back()
	for i in current.size():
		if not bool(current[i]["done"]):
			out.append(i)
	return out


## Scores are for side a and side b. A level score is not accepted.
func record(index: int, score_a: int, score_b: int) -> bool:
	var current: Array = rounds.back()
	if index < 0 or index >= current.size() or score_a == score_b:
		return false
	var g: Dictionary = current[index]
	if bool(g["done"]):
		return false
	g["sa"] = score_a
	g["sb"] = score_b
	g["win"] = int(g["a"]) if score_a > score_b else int(g["b"])
	g["done"] = true
	if pending().is_empty() and current.size() > 1:
		_next_round()
		_settle()
	return true


func finished() -> bool:
	var current: Array = rounds.back()
	return current.size() <= 1 and pending().is_empty()


## The winning team's id, or -1 while it is still going.
func champion() -> int:
	if not finished():
		return -1
	var current: Array = rounds.back()
	return -1 if current.is_empty() else team(int(current[0]["win"]))


static func round_name(games_in_round: int) -> String:
	match games_in_round:
		1:
			return "Final"
		2:
			return "Semifinals"
		4:
			return "Quarterfinals"
	return "Round of %d" % (games_in_round * 2)


func to_dict() -> Dictionary:
	var r := {}
	for id: int in ranks:
		r[str(id)] = ranks[id]
	return {"title": title, "seeds": seeds.duplicate(), "ranks": r, "reseed": reseed, "host": host,
		"rescue": rescue, "rescued": rescued.duplicate(true), "rounds": rounds.duplicate(true)}


static func from_dict(d: Dictionary) -> Bracket:
	var b := Bracket.new()
	b.title = String(d.get("title", ""))
	for id: Variant in d.get("seeds", []):
		b.seeds.append(int(id))
	var r: Dictionary = d.get("ranks", {})
	for key: String in r:
		b.ranks[int(key)] = int(r[key])
	b.reseed = bool(d.get("reseed", false))
	b.host = String(d.get("host", "seed"))
	b.rescue = String(d.get("rescue", ""))
	for e: Dictionary in d.get("rescued", []):
		b.rescued.append({"seed": int(e.get("seed", -1)), "round": int(e.get("round", 0))})
	for round_games: Array in d.get("rounds", []):
		var list: Array = []
		for g: Dictionary in round_games:
			list.append({
				"a": int(g.get("a", -1)), "b": int(g.get("b", -1)), "sa": int(g.get("sa", -1)), "sb": int(g.get("sb", -1)),
				"win": int(g.get("win", -1)), "done": bool(g.get("done", false)),
			})
		b.rounds.append(list)
	return b
