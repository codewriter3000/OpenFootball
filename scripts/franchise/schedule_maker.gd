class_name ScheduleMaker
extends RefCounted
## Turns the alignment and the game settings into a season: a list of weeks,
## each a list of games, with nobody playing twice in a week.
##
## It works in three steps. First it decides how often each pair of teams
## meets: division rivals and conference opponents as asked, then whoever is
## short is topped up (teams from other conferences first) or trimmed until
## every team has the right number of games. A conference can keep its games
## to itself, or have numbers of its own. Then it deals those meetings out
## over the weeks. Last it hands out home and away.
##
## A game is {"h", "a", "hs", "as", "done", "ot"} with team ids and scores.

const TRIES_PER_LENGTH := 30


## {"weeks": Array of Array of games, "notes": what could not be honoured}.
static func build(rules: LeagueRules, rng: RandomNumberGenerator) -> Dictionary:
	var ids := rules.team_ids()
	var n := ids.size()
	var notes: Array[String] = []
	if n < 2:
		return {"weeks": [], "notes": notes}
	var need := _targets(rules, ids, rng, notes)
	var rounds := _deal(need, n, rules.byes, rng)
	var most := rules.most_games()
	var tidy := maxi(most, _odd_minimum(n, most)) + maxi(rules.byes, 0)
	if rounds.size() > tidy:
		notes.append("These games do not fit a tidy calendar, so the season runs %d weeks and some teams have extra weeks off." % rounds.size())
	return {"weeks": _home_and_away(rounds, ids, rng), "notes": notes}


static func _odd_minimum(n: int, games: int) -> int:
	return int(ceil(float(n * games) / float(n - 1))) if n % 2 == 1 else games


## How many times each pair meets, as an n-by-n table.
##
## Every conference has its own numbers (LeagueRules.sched): games per team,
## meetings with each division rival and each other conference team, and how
## many games may be played outside the conference.
static func _targets(rules: LeagueRules, ids: Array[int], rng: RandomNumberGenerator, notes: Array[String]) -> Array:
	var n := ids.size()
	var at: Array = []
	for id: int in ids:
		at.append(rules.where(id))
	var alone := rules.conferences.size() < 2
	var goal: Array[int] = []        # games each team is to play
	var cap: Array[int] = []         # the most of them outside its conference
	var exact: Array[bool] = []      # true if that many were asked for by number
	var outside: Array[int] = []     # outside games so far
	var need: Array = []
	var row: Array[int] = []
	for i in n:
		var s := rules.sched(at[i][0])
		var asked := int(s["outside_games"])
		goal.append(maxi(int(s["games"]), 0))
		cap.append(0 if alone else (goal[i] if asked < 0 else mini(asked, goal[i])))
		exact.append(asked > 0 and not alone)
		outside.append(0)
		var line: Array[int] = []
		line.resize(n)
		line.fill(0)
		need.append(line)
		row.append(0)
	for i in n:
		var s := rules.sched(at[i][0])
		for j in n:
			if i == j or at[i][0] != at[j][0]:
				continue
			need[i][j] = maxi(int(s["division_games"] if at[i][1] == at[j][1] else s["conference_games"]), 0)
			row[i] += need[i][j]
	# Too many: drop conference games before division games.
	var trimmed := false
	for guard in 100000:
		var worst := -1
		for i in n:
			if row[i] > goal[i] and (worst < 0 or row[i] - goal[i] > row[worst] - goal[worst]):
				worst = i
		if worst < 0:
			break
		var pick := -1
		var pick_key := -1.0
		for j in n:
			if need[worst][j] <= 0:
				continue
			var same_div: bool = at[worst][1] == at[j][1]
			var key := (0.0 if same_div else 1000.0) + float(row[j] - goal[j]) * 10.0 + float(need[worst][j]) + rng.randf()
			if pick < 0 or key > pick_key:
				pick_key = key
				pick = j
		need[worst][pick] -= 1
		need[pick][worst] -= 1
		row[worst] -= 1
		row[pick] -= 1
		trimmed = true
	if trimmed:
		notes.append("Not every division and conference game that was asked for fits into the number of games, so some were left out.")
	# Too few: add opponents. Teams from other conferences come first, for as
	# long as both sides may still play outside; then the team's own conference.
	var stuck := {}
	for guard in 100000:
		var short := -1
		for i in n:
			if row[i] < goal[i] and not stuck.has(i) and (short < 0 or goal[i] - row[i] > goal[short] - row[short]):
				short = i
		if short < 0:
			break
		var pick := -1
		var pick_key := 0.0
		for j in n:
			if j == short or row[j] >= goal[j]:
				continue
			var tier := 0.0
			if at[short][0] == at[j][0]:
				tier = 2.0 if at[short][1] == at[j][1] else 1.0
			elif outside[short] >= cap[short] or outside[j] >= cap[j]:
				continue
			elif exact[short] or exact[j]:
				tier = -1000.0       # games outside that were asked for by number
			var key := float(need[short][j]) * 10.0 + tier + rng.randf() * 0.5
			if pick < 0 or key < pick_key:
				pick_key = key
				pick = j
		if pick >= 0:
			_meet(need, row, outside, at, short, pick, 1)
			continue
		# Only this team is short. Two games short: break up another pair and
		# play each of them instead. One short cannot be fixed.
		if goal[short] - row[short] >= 2:
			var found := false
			var order: Array = range(n)
			_shuffle(order, rng)
			for j: int in order:
				if found or j == short:
					continue
				for k: int in order:
					if k == short or k == j or need[j][k] <= 0:
						continue
					_meet(need, row, outside, at, j, k, -1)
					var out_j: bool = at[short][0] != at[j][0]
					var out_k: bool = at[short][0] != at[k][0]
					var extra := (1 if out_j else 0) + (1 if out_k else 0)
					if outside[short] + extra > cap[short] or (out_j and outside[j] >= cap[j]) or (out_k and outside[k] >= cap[k]):
						_meet(need, row, outside, at, j, k, 1)
						continue
					_meet(need, row, outside, at, short, j, 1)
					_meet(need, row, outside, at, short, k, 1)
					found = true
					break
			if found:
				continue
		stuck[short] = true
	if stuck.size() == 1 and goal[stuck.keys()[0]] - row[stuck.keys()[0]] == 1:
		notes.append("With these numbers one team has to play a game fewer than the rest.")
	elif not stuck.is_empty():
		notes.append("With these numbers %d teams play fewer games than was asked for." % stuck.size())
	for ci in rules.conferences.size():
		var wanted := int(rules.sched(ci)["outside_games"])
		var fewest := wanted
		for i in n:
			if at[i][0] == ci and exact[i]:
				fewest = mini(fewest, outside[i])
		if fewest < mini(wanted, int(rules.sched(ci)["games"])):
			notes.append("%s: not all of its %d games against other conferences could be arranged, because the other conferences have too few to give. The rest are played inside the conference." % [
				rules.conferences[ci]["name"], wanted])
	return need


## Adds (or with `by` = -1 takes away) one meeting of teams i and j.
static func _meet(need: Array, row: Array[int], outside: Array[int], at: Array, i: int, j: int, by: int) -> void:
	need[i][j] += by
	need[j][i] += by
	row[i] += by
	row[j] += by
	if at[i][0] != at[j][0]:
		outside[i] += by
		outside[j] += by


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## Deals the meetings in `need` out over weeks. Returns an Array of weeks,
## each an Array of [i, j] pairs of team indices.
##
## Each meeting is given a week nobody in it is using yet. When there is no
## such week, one team's free week and the other's are traded along the chain
## of games that alternate between the two, which frees one for both.
static func _deal(need: Array, n: int, byes: int, rng: RandomNumberGenerator) -> Array:
	var edges: Array = []
	var most := 0
	for i in n:
		var r := 0
		for j in n:
			r += int(need[i][j])
			if j > i:
				for k in int(need[i][j]):
					edges.append([i, j])
		most = maxi(most, r)
	if edges.is_empty():
		return []
	var per_week := n / 2
	var shortest := maxi(most + maxi(byes, 0), int(ceil(float(edges.size()) / float(per_week))))
	for length in range(shortest, shortest + 12):
		for attempt in TRIES_PER_LENGTH:
			var out := _colour(edges, n, length, rng)
			if not out.is_empty():
				return _arrange(out, n, rng)
	return _deal_anyhow(need, n, rng)


## One go at giving every meeting one of `length` weeks; empty if it fails.
static func _colour(edges: Array, n: int, length: int, rng: RandomNumberGenerator) -> Array:
	var at: Array = []               # at[team][week] = the meeting it has then, or -1
	for i in n:
		var line: Array[int] = []
		line.resize(length)
		line.fill(-1)
		at.append(line)
	var week_of: Array[int] = []
	week_of.resize(edges.size())
	week_of.fill(-1)
	var count: Array[int] = []
	count.resize(length)
	count.fill(0)
	# The first and last two weeks fill up first, so weeks off fall in between.
	var edge_week := func(w: int) -> bool: return length >= 7 and (w < 2 or w >= length - 2)
	var order: Array = range(edges.size())
	_shuffle(order, rng)
	for e: int in order:
		var u: int = edges[e][0]
		var v: int = edges[e][1]
		var best := -1
		var best_key := 0.0
		for w in length:
			if at[u][w] < 0 and at[v][w] < 0:
				var key := float(count[w]) - (1000.0 if edge_week.call(w) else 0.0) + rng.randf() * 0.5
				if best < 0 or key < best_key:
					best = w
					best_key = key
		if best < 0:
			var free_u: Array = []
			var free_v: Array = []
			for w in length:
				if at[u][w] < 0:
					free_u.append(w)
				if at[v][w] < 0:
					free_v.append(w)
			_shuffle(free_u, rng)
			_shuffle(free_v, rng)
			var tries := 0
			for a: int in free_u:
				if best >= 0 or tries > 24:
					break
				for b: int in free_v:
					tries += 1
					# From v, follow the games in weeks a, b, a, ... to the end.
					var chain: Array[int] = []
					var x := v
					var w := a
					while at[x][w] >= 0:
						var g: int = at[x][w]
						chain.append(g)
						x = edges[g][1] if edges[g][0] == x else edges[g][0]
						w = b if w == a else a
					if x == u:
						continue         # it comes back to u: trading would not help
					for g: int in chain:
						var old := week_of[g]
						at[edges[g][0]][old] = -1
						at[edges[g][1]][old] = -1
					for g: int in chain:
						var to := b if week_of[g] == a else a
						count[week_of[g]] -= 1
						count[to] += 1
						week_of[g] = to
						at[edges[g][0]][to] = g
						at[edges[g][1]][to] = g
					best = a
					break
		if best < 0:
			return []
		week_of[e] = best
		at[u][best] = e
		at[v][best] = e
		count[best] += 1
	var weeks: Array = []
	for w in length:
		weeks.append([])
	for e in edges.size():
		(weeks[week_of[e]] as Array).append(edges[e])
	return weeks


## Drops empty weeks and shuffles the middle of the season to keep the same
## two teams from meeting in back-to-back weeks.
static func _arrange(weeks_in: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var weeks: Array = []
	for w: Array in weeks_in:
		if not w.is_empty():
			weeks.append(w)
	if weeks.size() < 4:
		return weeks
	var keep := 2 if weeks.size() >= 7 else 0
	var best: Array = weeks
	var best_repeats := _repeats(weeks, n)
	for attempt in 30:
		if best_repeats == 0:
			break
		var middle: Array = weeks.slice(keep, weeks.size() - keep)
		_shuffle(middle, rng)
		var trial: Array = weeks.slice(0, keep) + middle + weeks.slice(weeks.size() - keep)
		var r := _repeats(trial, n)
		if r < best_repeats:
			best = trial
			best_repeats = r
	return best


static func _repeats(weeks: Array, n: int) -> int:
	var total := 0
	var last := {}
	for w: Array in weeks:
		var now := {}
		for p: Array in w:
			var key: int = mini(p[0], p[1]) * n + maxi(p[0], p[1])
			now[key] = true
			if last.has(key):
				total += 1
		last = now
	return total


## As many pairs as a simple pass can find, busiest teams first.
static func _pair_some(playing: Array[int], need: Array, left: Array[int], rng: RandomNumberGenerator) -> Array:
	var order: Array = playing.duplicate()
	_shuffle(order, rng)
	order.sort_custom(func(a: int, b: int) -> bool: return left[a] > left[b])
	var used := {}
	var pairs: Array = []
	for i: int in order:
		if used.has(i):
			continue
		var best := -1
		for j: int in order:
			if j != i and not used.has(j) and int(need[i][j]) > 0 and (best < 0 or left[j] > left[best]):
				best = j
		if best >= 0:
			used[i] = true
			used[best] = true
			pairs.append([i, best])
	return pairs


static func _copy(need: Array) -> Array:
	var out: Array = []
	for line: Array in need:
		out.append(line.duplicate())
	return out


## The last resort: keep adding weeks until every game has a home.
static func _deal_anyhow(need_in: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var need := _copy(need_in)
	var left: Array[int] = []
	var all: Array[int] = []
	for i in n:
		var r := 0
		for j in n:
			r += int(need[i][j])
		left.append(r)
		all.append(i)
	var weeks: Array = []
	for guard in 10000:
		var pairs := _pair_some(all, need, left, rng)
		if pairs.is_empty():
			break
		for p: Array in pairs:
			var a: int = p[0]
			var b: int = p[1]
			need[a][b] -= 1
			need[b][a] -= 1
			left[a] -= 1
			left[b] -= 1
		weeks.append(pairs)
	return weeks


static func game(home: int, away: int) -> Dictionary:
	return {"h": home, "a": away, "hs": -1, "as": -1, "done": false, "ot": false}


## Gives each game a host: whoever has been at home less, and the other team
## when the same two meet again. Then the hosts are evened out (`_even_out`),
## so that nobody is at home more than one game more or less often than away.
static func _home_and_away(rounds: Array, ids: Array[int], rng: RandomNumberGenerator) -> Array:
	var n := ids.size()
	var homes: Array[int] = []
	homes.resize(n)
	homes.fill(0)
	var hosted := {}
	var hosts: Array = []            # the same weeks, each game as [home, away]
	for pairs: Array in rounds:
		var week: Array = []
		for p: Array in pairs:
			var a: int = p[0]
			var b: int = p[1]
			var key := mini(a, b) * n + maxi(a, b)
			var home := a
			if hosted.has(key):
				home = b if int(hosted[key]) == a else a
			elif homes[a] != homes[b]:
				home = a if homes[a] < homes[b] else b
			elif rng.randf() < 0.5:
				home = b
			hosted[key] = home
			homes[home] += 1
			week.append([home, b if home == a else a])
		hosts.append(week)
	_even_out(hosts, n)
	var weeks: Array = []
	for pairs: Array in hosts:
		var week: Array = []
		for p: Array in pairs:
			week.append(game(ids[p[0]], ids[p[1]]))
		weeks.append(week)
	return weeks


## Evens out who is at home, in weeks of [home, away] games between `n` teams.
##
## Choosing one game at a time can leave a team hosting ten of its sixteen.
## Two teams that meet an odd number of times play one game more at one
## ground than at the other, and that one could as well be at the other. So
## from a team at home too often, a chain of such games is followed to a team
## at home too seldom, and every pair along it trades grounds: all of their
## games, so that they still take turns. The teams in between host as often as
## before. This goes on until nobody is more than a game from even, which can
## always be done. No dice are rolled.
static func _even_out(hosts: Array, n: int) -> void:
	var lead: Array[int] = []        # home games less away games
	lead.resize(n)
	lead.fill(0)
	var between := {}                # two teams -> the games between them
	for week: Array in hosts:
		for p: Array in week:
			lead[p[0]] += 1
			lead[p[1]] -= 1
			var key: int = mini(p[0], p[1]) * n + maxi(p[0], p[1])
			if not between.has(key):
				between[key] = []
			(between[key] as Array).append(p)
	# guests[i]: the teams that come to i once more than i goes to them.
	# grounds[i]: the teams i goes to once more than they come to i.
	var guests: Array = []
	var grounds: Array = []
	for i in n:
		guests.append({})
		grounds.append({})
	for key: int in between:
		var at_first := 0
		for p: Array in between[key]:
			at_first += 1 if p[0] == key / n else -1
		if at_first != 0:
			var home := key / n if at_first > 0 else key % n
			var away := key % n if at_first > 0 else key / n
			guests[home][away] = true
			grounds[away][home] = true
	for guard in 100000:
		var from := -1
		for i in n:
			if absi(lead[i]) >= 2 and (from < 0 or absi(lead[i]) > absi(lead[from])):
				from = i
		if from < 0:
			break
		# The nearest team this one can trade a home game to (or take one from).
		var over := lead[from] > 0
		var came_from := {from: -1}
		var queue: Array[int] = [from]
		var to := -1
		while to < 0 and not queue.is_empty():
			var x: int = queue.pop_front()
			for y: int in (guests[x] if over else grounds[x]):
				if came_from.has(y):
					continue
				came_from[y] = x
				if (lead[y] <= lead[from] - 3) if over else (lead[y] >= lead[from] + 3):
					to = y
					break
				queue.append(y)
		if to < 0:
			break
		while int(came_from[to]) >= 0:
			var x := int(came_from[to])
			var home := x if over else to
			var away := to if over else x
			for p: Array in between[mini(home, away) * n + maxi(home, away)]:
				var t: int = p[0]
				p[0] = p[1]
				p[1] = t
			guests[home].erase(away)
			grounds[away].erase(home)
			guests[away][home] = true
			grounds[home][away] = true
			lead[home] -= 2
			lead[away] += 2
			to = x


# -------------------------------------------------------------------- edits

static func flip(weeks: Array, week: int, index: int) -> bool:
	if week < 0 or week >= weeks.size() or index < 0 or index >= (weeks[week] as Array).size():
		return false
	var g: Dictionary = weeks[week][index]
	if bool(g["done"]):
		return false
	var h: int = g["h"]
	g["h"] = g["a"]
	g["a"] = h
	return true


## Trades the visiting teams of two games in the same week.
static func swap(weeks: Array, week: int, first: int, second: int) -> bool:
	if week < 0 or week >= weeks.size():
		return false
	var list: Array = weeks[week]
	if first == second or first < 0 or second < 0 or first >= list.size() or second >= list.size():
		return false
	var a: Dictionary = list[first]
	var b: Dictionary = list[second]
	if bool(a["done"]) or bool(b["done"]):
		return false
	var t: int = a["a"]
	a["a"] = b["a"]
	b["a"] = t
	return true


## Games per team id over a whole schedule.
static func games_per_team(weeks: Array) -> Dictionary:
	var out := {}
	for week: Array in weeks:
		for g: Dictionary in week:
			out[g["h"]] = int(out.get(g["h"], 0)) + 1
			out[g["a"]] = int(out.get(g["a"], 0)) + 1
	return out


## What is wrong with a schedule: a team twice in a week, or a team against
## itself. Empty if it can be played.
static func problems(weeks: Array) -> Array[String]:
	var out: Array[String] = []
	for w in weeks.size():
		var seen := {}
		for g: Dictionary in weeks[w]:
			if g["h"] == g["a"]:
				out.append("Week %d has a team playing itself." % (w + 1))
			for id: int in [g["h"], g["a"]]:
				if seen.has(id):
					out.append("Week %d has a team playing twice." % (w + 1))
				seen[id] = true
	return out
