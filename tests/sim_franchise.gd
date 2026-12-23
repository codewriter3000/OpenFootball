extends SceneTree
## Headless franchise simulation. For leagues of several sizes it runs the
## fantasy draft, a season, the playoffs, the offseason, the rookie draft and
## the cut-down, changes the rules, and plays a second season. No window.
##
##   godot --headless -s tests/sim_franchise.gd -- --seed=1 --sizes=4,7,12,32
##
## Exits non-zero if a roster, depth chart, schedule or bracket comes out
## wrong, if a saved franchise does not carry on exactly as the original
## does, or if simulated scores stop looking like football.

var _failures: Array[String] = []
var _checks := 0
var _what := ""


func _ok(cond: bool, text: String) -> void:
	_checks += 1
	if not cond:
		_failures.append("%s: %s" % [_what, text])


func _initialize() -> void:
	var seed_value := 1
	var sizes: Array[int] = [4, 7, 12, 32]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
		elif a.begins_with("--sizes="):
			sizes.clear()
			for part: String in a.trim_prefix("--sizes=").split(","):
				sizes.append(int(part))
	var points := 0
	var games := 0
	for n: int in sizes:
		_what = "%d teams" % n
		var began := Time.get_ticks_msec()
		var f := Franchise.create("Test %d" % n, n, seed_value * 100 + n)
		_ok(f.teams.size() == n, "has %d teams" % n)
		_ok(f.setup_problems().is_empty(), "a new league has no problems: %s" % [f.setup_problems()])
		_ok(f.begin_fantasy_draft(), "the fantasy draft starts")
		_check_snake(f)
		# The person takes a few picks by hand, then lets the computer finish.
		var by_hand := 0
		while f.drafting() and by_hand < 3:
			f.draft_run_cpu()
			if f.user_on_clock():
				var best: PlayerData = f.draft.pool[0]
				_ok(f.draft_pick(best.id), "the person can take the best player on the board")
				by_hand += 1
		f.draft_finish()
		_ok(f.phase == Franchise.Phase.PRESEASON, "the draft ends in the preseason")
		_check_rosters(f, "after the fantasy draft")
		_check_schedule(f)
		_ok(f.start_season(), "season one starts: %s" % [f.season_problems()])

		# Save part-way, and check a loaded copy carries on identically.
		f.sim_week()
		f.sim_week()
		var path := OS.get_cache_dir().path_join("open_football_sim_franchise_%d_%d.json" % [OS.get_process_id(), n])
		f.path = path
		_ok(f.save(), "saves")
		var twin := Franchise.load_file(path)
		_ok(twin != null, "loads again")
		f.sim_season()
		if twin != null:
			twin.sim_season()
			_ok(JSON.stringify(twin.schedule) == JSON.stringify(f.schedule), "a loaded franchise plays out the same season")
			_ok(twin.teams.size() == f.teams.size() and twin.user().players.size() == f.user().players.size(), "a loaded franchise has the same teams")
		DirAccess.remove_absolute(path)

		for week: Array in f.schedule:
			for g: Dictionary in week:
				_ok(bool(g["done"]), "every game was played")
				points += int(g["hs"]) + int(g["as"])
				games += 1
		_ok(f.phase == Franchise.Phase.PLAYOFFS, "the playoffs follow the season")
		_check_field(f)
		var guard := 0
		while f.phase == Franchise.Phase.PLAYOFFS and guard < 20:
			f.sim_playoff_round()
			guard += 1
		_ok(f.phase == Franchise.Phase.OFFSEASON, "the playoffs end")
		_ok(f.champion >= 0 and f.team(f.champion) != null, "there is a champion")
		_ok(f.history.size() == 1, "the season is in the history")

		_ok(f.begin_rookie_draft(), "the rookie draft starts")
		_ok(f.season == 2, "it is season two")
		_check_snake(f)
		var before := f.user().players.size()
		f.draft_finish()
		_ok(f.phase == Franchise.Phase.CUTS, "the rookie draft ends in the cut-down")
		_ok(f.user().players.size() == before + f.rules.rookie_rounds, "the person's team drafted %d rookies" % f.rules.rookie_rounds)
		if f.user().players.size() != Ratings.ROSTER_SIZE:
			_ok(not f.finish_cuts(), "cannot go on with the wrong number of players")
		f.auto_manage()
		_ok(f.finish_cuts(), "cuts done: %s" % [f.user().problems()])
		_check_rosters(f, "after the cuts")

		# New season, new rules.
		var ids := f.team_ids()
		f.rules.swap_teams(ids[0], ids[ids.size() - 1])
		f.rules.seed_mode = "formula"
		for term: Dictionary in f.rules.formula:
			term["weight"] = {"win_pct": 1.0, "pd_pg": 0.02, "sos": 0.1}.get(term["stat"], 0.0)
		f.rules.reseed = true
		f.rules.winners_first = false
		f.rules.playoff_teams = mini(f.rules.playoff_teams + 1, n)
		var size := LeagueRules.bracket_size(f.rules.field_size(n))
		var custom := LeagueRules.standard_slots(size)
		custom.reverse()
		f.rules.slots = custom
		f.rules.games = maxi(f.rules.games - 1, 2)
		_ok(f.schedule_stale(), "the schedule knows the rules changed")
		f.make_schedule()
		_check_schedule(f)
		_ok(f.start_season(), "season two starts: %s" % [f.season_problems()])
		f.sim_season()
		f.sim_playoffs()
		_ok(f.phase == Franchise.Phase.OFFSEASON and f.history.size() == 2, "season two finishes")
		print("  %2d teams: two seasons in %d ms; champions %s, then %s" % [
			n, Time.get_ticks_msec() - began, f.history[0]["champion"], f.history[1]["champion"]])

	_three_conferences(seed_value)

	var per_team := float(points) / float(maxi(games * 2, 1))
	print("  simulated games: %d, %.1f points per team" % [games, per_team])
	_what = "quick sim"
	_ok(per_team > 16.0 and per_team < 38.0, "points per team per game is %.1f, expected 16 to 38" % per_team)

	print("")
	print("%d checks, %d failed" % [_checks, _failures.size()])
	for line: String in _failures:
		print("  FAIL %s" % line)
	print("RESULT: %s" % ("FAIL" if not _failures.is_empty() else "PASS"))
	quit(1 if not _failures.is_empty() else 0)


## Twenty-one teams in three conferences of one division each. The East
## plays only itself; the West and North add two games against each other.
## The East and West share a playoff bracket and the North has its own, with
## five teams in each and the rescue rule in place of byes.
func _three_conferences(seed_value: int) -> void:
	_what = "three conferences"
	var began := Time.get_ticks_msec()
	var f := Franchise.create("Three", 21, seed_value * 100 + 21)
	var r := f.rules
	var ids := f.team_ids()
	r.conferences = []
	for ci in 3:
		var teams: Array = []
		for k in 7:
			teams.append(ids[ci * 7 + k])
		r.conferences.append({"name": ["East", "West", "North"][ci], "divisions": [{"name": "All", "teams": teams}]})
	r.games = 12
	r.division_games = 2
	r.conference_games = 0
	r.outside_games = 0
	r.set_split_games(true)
	r.step_sched(1, "outside_games", 2)
	r.step_sched(2, "outside_games", 2)
	r.scope = "groups"
	r.next_bracket(0)
	r.playoff_teams = 5
	r.conference_berths = 2
	r.rescue = true
	_ok(f.setup_problems().is_empty(), "nothing wrong with the league: %s" % [f.setup_problems()])
	_ok(f.begin_fantasy_draft(), "the fantasy draft starts")
	f.draft_finish()
	f.make_schedule()
	_ok(ScheduleMaker.problems(f.schedule).is_empty() and f.schedule_notes.is_empty(), "the schedule is playable as asked: %s %s" % [ScheduleMaker.problems(f.schedule), f.schedule_notes])
	var division := {}
	var outside := {}
	var east_outside := 0
	for week: Array in f.schedule:
		for g: Dictionary in week:
			var same := r.same_conference(g["h"], g["a"])
			for id: int in [g["h"], g["a"]]:
				if same:
					division[id] = int(division.get(id, 0)) + 1
				else:
					outside[id] = int(outside.get(id, 0)) + 1
					if r.where(id)[0] == 0:
						east_outside += 1
	var wrong := 0
	for id: int in ids:
		if int(division.get(id, 0)) != 12 or int(outside.get(id, 0)) != (0 if r.where(id)[0] == 0 else 2):
			wrong += 1
	_ok(wrong == 0 and east_outside == 0, "the East plays twelve at home, the others twelve and two outside (%d teams wrong)" % wrong)
	_ok(f.start_season(), "the season starts: %s" % [f.season_problems()])
	f.sim_season()
	_ok(f.phase == Franchise.Phase.PLAYOFFS and f.playoffs.brackets.size() == 2, "two brackets for three conferences")
	var shared: Bracket = f.playoffs.brackets[0]
	var from := [0, 0, 0]
	for id: int in shared.seeds:
		from[r.where(id)[0]] += 1
	_ok(shared.seeds.size() == 5 and from[0] >= 2 and from[1] >= 2 and from[2] == 0, "the shared one has at least two from each of its conferences: %s" % [from])
	for id: int in f.playoffs.brackets[1].seeds:
		_ok(r.where(id)[0] == 2, "the other bracket is the North's own")
	_ok(shared.pending().size() == 2 and f.playoffs.pending().size() == 4, "five teams: two games and a bye in each")
	f.sim_playoff_round()
	for b: Bracket in f.playoffs.brackets:
		_ok(b.rescued.size() == 1 and b.rounds[1].size() == 2, "%s: three winners and a rescued team" % b.title)
		var back := b.team(int(b.rescued[0]["seed"]))
		_ok(f.playoffs.alive(back) and not b.eliminated(back), "the rescued team is still in it")
	var path := OS.get_cache_dir().path_join("open_football_sim_franchise_%d_three.json" % OS.get_process_id())
	f.path = path
	_ok(f.save(), "saves in the playoffs")
	var twin := Franchise.load_file(path)
	DirAccess.remove_absolute(path)
	var guard := 0
	while f.phase == Franchise.Phase.PLAYOFFS and guard < 20:
		f.sim_playoff_round()
		guard += 1
	_ok(f.phase == Franchise.Phase.OFFSEASON and f.champion >= 0, "the playoffs end with a champion")
	_ok(f.playoffs.final != null and f.playoffs.final.seeds.size() == 2, "after a final between the two bracket winners")
	if twin != null:
		twin.sim_playoffs()
		_ok(twin.champion == f.champion, "a loaded franchise finishes the same playoffs")

	# Season two: one bracket for everybody, places kept for each conference.
	_ok(f.begin_rookie_draft(), "the rookie draft starts")
	f.draft_finish()
	f.auto_manage()
	_ok(f.finish_cuts(), "cuts done")
	r.scope = "league"
	r.playoff_teams = 6
	r.conference_berths = 1
	r.set_split_games(false)
	r.outside_games = -1
	r.games = 14
	_ok(f.schedule_stale(), "the schedule knows the rules changed")
	_ok(f.start_season(), "season two starts: %s" % [f.season_problems()])
	var per := ScheduleMaker.games_per_team(f.schedule)
	wrong = 0
	for id: int in ids:
		if int(per.get(id, 0)) != 14:
			wrong += 1
	_ok(wrong == 0, "everybody plays fourteen (%d do not): %s" % [wrong, f.schedule_notes])
	f.sim_season()
	var seen := {}
	for id: int in f.playoffs.brackets[0].seeds:
		seen[r.where(id)[0]] = true
	_ok(f.playoffs.brackets.size() == 1 and seen.size() == 3, "one bracket with every conference in it")
	_ok(f.playoffs.pending().size() == 3, "six teams and no byes")
	f.sim_playoffs()
	_ok(f.phase == Franchise.Phase.OFFSEASON and f.history.size() == 2, "season two finishes")
	_ok(f.playoffs.brackets[0].rescued.size() == 1, "with one team rescued on the way")
	print("  21 teams in three conferences: two seasons in %d ms; champions %s, then %s" % [
		Time.get_ticks_msec() - began, f.history[0]["champion"], f.history[1]["champion"]])


func _check_snake(f: Franchise) -> void:
	var d := f.draft
	var n := d.order.size()
	_ok(d.team_at(0) == d.order[0] and d.team_at(n - 1) == d.order[n - 1], "round one runs in order")
	if d.rounds > 1:
		_ok(d.team_at(n) == d.order[n - 1] and d.team_at(2 * n - 1) == d.order[0], "round two runs backward")
	if d.rounds > 2:
		_ok(d.team_at(2 * n) == d.order[0], "round three runs forward again")


func _check_rosters(f: Franchise, when: String) -> void:
	var seen := {}
	for t: FranchiseTeam in f.teams:
		_ok(t.players.size() == Ratings.ROSTER_SIZE, "%s have %d players %s" % [t.abbr, t.players.size(), when])
		_ok(t.depth.problems(t.players).is_empty(), "%s can field a team %s: %s" % [t.abbr, when, t.depth.problems(t.players)])
		_ok(t.lineup().size() == 23, "%s have 23 starters %s" % [t.abbr, when])
		var numbers := {}
		for p: PlayerData in t.players:
			_ok(not seen.has(p.id), "player %d is on one team only" % p.id)
			seen[p.id] = true
			numbers[p.number] = true
			_ok(p.number >= 1 and p.number <= 99, "%s has a shirt number" % p.full_name)
		_ok(numbers.size() == t.players.size(), "%s share no shirt numbers %s" % [t.abbr, when])
	for p: PlayerData in f.free_agents:
		_ok(not seen.has(p.id), "free agent %d is not also on a team" % p.id)


func _check_schedule(f: Franchise) -> void:
	_ok(ScheduleMaker.problems(f.schedule).is_empty(), "the schedule is playable: %s" % [ScheduleMaker.problems(f.schedule)])
	var per := ScheduleMaker.games_per_team(f.schedule)
	var short := 0
	for id: int in f.team_ids():
		var played := int(per.get(id, 0))
		_ok(played <= f.rules.games, "team %d plays %d of %d games" % [id, played, f.rules.games])
		if played < f.rules.games:
			short += 1
	_ok(short <= 1, "%d teams are short of games (notes: %s)" % [short, f.schedule_notes])
	var homes := {}
	for week: Array in f.schedule:
		for g: Dictionary in week:
			homes[g["h"]] = int(homes.get(g["h"], 0)) + 1
	for id: int in f.team_ids():
		var h := int(homes.get(id, 0))
		var total := int(per.get(id, 0))
		_ok(absi(2 * h - total) <= 3, "team %d has %d home games of %d" % [id, h, total])


func _check_field(f: Franchise) -> void:
	for b: Bracket in f.playoffs.brackets:
		var unique := {}
		for id: int in b.seeds:
			unique[id] = true
		_ok(unique.size() == b.seeds.size() and b.seeds.size() >= 2, "%s has %d different teams" % [b.title, b.seeds.size()])
