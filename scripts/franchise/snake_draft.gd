class_name SnakeDraft
extends RefCounted
## A draft that snakes: the order runs forward in odd rounds and backward in
## even ones, so whoever picks last in one round picks first in the next.
## Used for the opening fantasy draft and for each year's rookie draft.

var kind := "fantasy"            # or "rookie"
var order: Array[int] = []       # team ids as they pick in round one
var rounds := 1
var pool: Array[PlayerData] = [] # who is left, best first
var picks: Array = []            # [{"team", "player", "name", "pos", "ovr", "round", "pick"}]
var _made := {}                  # team id -> picks made so far


static func make(p_kind: String, p_order: Array, p_rounds: int, players: Array) -> SnakeDraft:
	var d := SnakeDraft.new()
	d.kind = p_kind
	d.order.assign(p_order)
	d.rounds = p_rounds
	d.pool.assign(players)
	d.sort_pool()
	return d


func sort_pool() -> void:
	pool.sort_custom(func(a: PlayerData, b: PlayerData) -> bool:
		var va := Ratings.value(a) if kind == "rookie" else float(a.ovr)
		var vb := Ratings.value(b) if kind == "rookie" else float(b.ovr)
		return va > vb if va != vb else a.id < b.id)


func total() -> int:
	return order.size() * rounds


func done() -> bool:
	return picks.size() >= total() or pool.is_empty()


## The team id picking at overall pick `n` (from 0).
func team_at(n: int) -> int:
	var size := order.size()
	var r := n / size
	var i := n % size
	return order[size - 1 - i] if r % 2 == 1 else order[i]


func on_clock() -> int:
	return -1 if done() else team_at(picks.size())


func round_now() -> int:
	return picks.size() / maxi(order.size(), 1) + 1


func pick_in_round() -> int:
	return picks.size() % maxi(order.size(), 1) + 1


## How many picks until `team_id` is up; 0 = now, -1 = never again.
func picks_until(team_id: int) -> int:
	for n in range(picks.size(), total()):
		if team_at(n) == team_id:
			return n - picks.size()
	return -1


func picks_left(team_id: int) -> int:
	return rounds - int(_made.get(team_id, 0))


## In the fantasy draft a team must come out able to field a side: once it
## has only as many picks left as jobs it cannot fill, it must fill them.
func can_pick(team: FranchiseTeam, p: PlayerData) -> bool:
	if not pool.has(p):
		return false
	if kind != "fantasy":
		return true
	var have := team.counts()
	var owed := 0
	for pos: String in Ratings.MINIMUM:
		owed += maxi(int(Ratings.MINIMUM[pos]) - int(have[pos]), 0)
	if picks_left(team.id) > owed:
		return true
	return int(have[p.pos]) < int(Ratings.MINIMUM[p.pos])


## Gives the team on the clock a player. False if it is not allowed.
func pick(team: FranchiseTeam, p: PlayerData, rng: RandomNumberGenerator) -> bool:
	if done() or on_clock() != team.id or not can_pick(team, p):
		return false
	pool.erase(p)
	picks.append({
		"team": team.id, "player": p.id, "name": p.full_name, "pos": p.pos, "ovr": p.ovr,
		"round": round_now(), "pick": pick_in_round(),
	})
	_made[team.id] = int(_made.get(team.id, 0)) + 1
	team.add(p, rng)
	return true


## Who the computer would take for `team`: the best player on the board,
## leaning toward positions the team is short of.
func choice(team: FranchiseTeam, rng: RandomNumberGenerator) -> PlayerData:
	var have := team.counts()
	var seen := {}
	var best: PlayerData = null
	var best_score := -1.0e9
	for p: PlayerData in pool:
		# The pool is sorted, so the first of each position is its best.
		if seen.has(p.pos):
			continue
		seen[p.pos] = true
		if not can_pick(team, p):
			continue
		var n := int(have[p.pos])
		var quota := int(Ratings.QUOTA[p.pos])
		var least := int(Ratings.MINIMUM[p.pos])
		var s := Ratings.value(p) if kind == "rookie" else float(p.ovr)
		if kind == "fantasy":
			if n >= quota:
				continue
			# Starters first, and no kicker before the late rounds.
			s += 7.0 if n < least else -3.0 * float(n - least)
			if p.pos == "K" and picks_left(team.id) > 6:
				s -= 30.0
			if p.pos == "QB" and n == 0:
				s += 4.0
		else:
			s += 3.0 * float(clampi(quota - n, -2, 3))
		s += rng.randf() * 2.5
		if s > best_score:
			best_score = s
			best = p
		if seen.size() >= Ratings.POSITIONS.size():
			break
	if best == null:
		for p: PlayerData in pool:
			if can_pick(team, p):
				return p
	return best


func to_dict() -> Dictionary:
	var ids: Array[int] = []
	for p: PlayerData in pool:
		ids.append(p.id)
	return {"kind": kind, "order": order.duplicate(), "rounds": rounds, "pool": ids, "picks": picks.duplicate(true)}


static func from_dict(d: Dictionary, by_id: Dictionary) -> SnakeDraft:
	var s := SnakeDraft.new()
	s.kind = String(d.get("kind", "fantasy"))
	for id: Variant in d.get("order", []):
		s.order.append(int(id))
	s.rounds = int(d.get("rounds", 1))
	for id: Variant in d.get("pool", []):
		if by_id.has(int(id)):
			s.pool.append(by_id[int(id)])
	for e: Dictionary in d.get("picks", []):
		s.picks.append({
			"team": int(e.get("team", 0)), "player": int(e.get("player", 0)), "name": String(e.get("name", "")),
			"pos": String(e.get("pos", "")), "ovr": int(e.get("ovr", 0)),
			"round": int(e.get("round", 0)), "pick": int(e.get("pick", 0)),
		})
		s._made[int(e.get("team", 0))] = int(s._made.get(int(e.get("team", 0)), 0)) + 1
	s.sort_pool()
	return s
