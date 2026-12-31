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
var _lines := {}                 # position -> who is left there, best last
var _lines_size := -1            # how big the pool was when `_lines` was right


static func make(p_kind: String, p_order: Array, p_rounds: int, players: Array) -> SnakeDraft:
	var d := SnakeDraft.new()
	d.kind = p_kind
	d.order.assign(p_order)
	d.rounds = p_rounds
	d.pool.assign(players)
	d.sort_pool()
	return d


func sort_pool() -> void:
	pool.sort_custom(_before)


func _before(a: PlayerData, b: PlayerData) -> bool:
	var va := Ratings.value(a) if kind == "rookie" else float(a.ovr)
	var vb := Ratings.value(b) if kind == "rookie" else float(b.ovr)
	return va > vb if va != vb else a.id < b.id


## Where a player is in the pool, or -1. The pool is in order, so there is no
## need to go through all of it.
func _find(p: PlayerData) -> int:
	var i := pool.bsearch_custom(p, _before)
	return i if i < pool.size() and pool[i] == p else pool.find(p)


## The best player left at each position, best first.
func _tops() -> Array[PlayerData]:
	# Somebody took players out of the pool by hand, or this is the first time.
	if _lines_size != pool.size():
		_lines.clear()
		for i in range(pool.size() - 1, -1, -1):
			var p := pool[i]
			if not _lines.has(p.pos):
				_lines[p.pos] = []
			(_lines[p.pos] as Array).append(p)
		_lines_size = pool.size()
	var out: Array[PlayerData] = []
	for pos: String in _lines:
		if not (_lines[pos] as Array).is_empty():
			out.append(_lines[pos].back())
	out.sort_custom(_before)
	return out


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
	return _find(p) >= 0 and _may_pick(team, p, team.counts())


## can_pick() for somebody who is known to be in the pool, by a team that has
## `have` players at each position.
func _may_pick(team: FranchiseTeam, p: PlayerData, have: Dictionary) -> bool:
	if kind != "fantasy":
		return true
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
	pool.remove_at(_find(p))
	if _lines_size == pool.size() + 1:
		var line: Array = _lines[p.pos]
		line.remove_at(line.rfind(p))
		_lines_size -= 1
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
	var best: PlayerData = null
	var best_score := -1.0e9
	for p: PlayerData in _tops():
		if not _may_pick(team, p, have):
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
	if best == null:
		for p: PlayerData in pool:
			if _may_pick(team, p, have):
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
