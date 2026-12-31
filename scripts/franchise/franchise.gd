class_name Franchise
extends RefCounted
## A whole franchise: the league, its teams and players, and where it has
## got to. Pure logic with no scene dependencies, so a league can be drafted
## and played through whole seasons without a window.
##
## It moves through these phases, round and round:
##
##   SETUP           make the teams and the rules
##   FANTASY_DRAFT   every team drafts a 53-man roster (first season only)
##   PRESEASON       change rules, look at the schedule, set the depth chart
##   REGULAR_SEASON  week by week
##   PLAYOFFS        round by round
##   OFFSEASON       players age, improve, decline and retire
##   ROOKIE_DRAFT    a snake draft of the new class
##   CUTS            every roster back down to 53, then PRESEASON again

enum Phase { SETUP, FANTASY_DRAFT, PRESEASON, REGULAR_SEASON, PLAYOFFS, OFFSEASON, ROOKIE_DRAFT, CUTS }

## 1 had linebackers as fast as receivers (Ratings.update_speed); 2 had one
## coverage rating, and no route running or footwork (Ratings.update_skills);
## 3 had none of the eight defensive skills (Ratings.update_defense).
const VERSION := 4
const DIR := "user://franchises"
## What a league saved by an older build is kept as, beside the file, before
## this build writes over it: the old version number goes in. A second older
## file at the same place is kept with a 2 on the end, and so on.
const KEPT := ".v%d.bak"
## What the list of saves says of a league this build is too old to open.
const NEWER := "made by a newer version"
const PHASE_NAMES := ["Setup", "Fantasy draft", "Preseason", "Regular season", "Playoffs", "Offseason", "Rookie draft", "Roster cuts"]
## What a person can play of their own team's games. The computer plays the rest.
const SIDES := ["both", "offense", "defense"]
const SIDE_NAMES := {"both": "offense and defense", "offense": "offense only", "defense": "defense only"}
const POOL_EXTRA := 1.12         # the first draft has this many times the players needed
const FREE_AGENTS_PER_TEAM := 12

var name := "My League"
var path := ""
var season := 1
var phase: int = Phase.SETUP
var rng := RandomNumberGenerator.new()
var teams: Array[FranchiseTeam] = []
var user_team := 0               # the id of the team a person runs
var sides := "both"              # what they play themselves in their games: see SIDES
var rules := LeagueRules.new()
var free_agents: Array[PlayerData] = []
var draft: SnakeDraft = null
var schedule: Array = []         # weeks of games, from ScheduleMaker
var schedule_notes: Array[String] = []
var week := 0
var playoffs: Playoffs = null
var champion := -1
var history: Array = []          # one entry per finished season
var report := {}                 # what the last offseason did
var last_results: Array = []     # the games of the week or round just finished
var _next_id := 1
var _team_at := {}               # team id -> where it is in `teams`; only a hint, see team()
var _schedule_for := ""          # the settings the schedule was built from
var _safe_path := ""             # the file it is known to be safe to write over


# -------------------------------------------------------------------- setup

static func create(p_name: String, team_count: int, seed_value: int) -> Franchise:
	var f := Franchise.new()
	f.name = p_name
	f.rng.seed = seed_value
	f.set_team_count(team_count)
	f.teams[0].is_human = true
	f.user_team = f.teams[0].id
	f.rules = LeagueRules.defaults(f.team_ids())
	f.make_schedule()
	return f


func team_ids() -> Array[int]:
	var out: Array[int] = []
	for t: FranchiseTeam in teams:
		out.append(t.id)
	return out


func team(id: int) -> FranchiseTeam:
	# Where it was last time, if it is still there.
	var at := int(_team_at.get(id, -1))
	if at >= 0 and at < teams.size() and teams[at].id == id:
		return teams[at]
	for i in teams.size():
		if teams[i].id == id:
			_team_at[id] = i
			return teams[i]
	return null


func user() -> FranchiseTeam:
	return team(user_team)


func set_user(id: int) -> void:
	if team(id) == null:
		return
	user_team = id
	for t: FranchiseTeam in teams:
		t.is_human = t.id == id


## Adds or removes teams (setup only). The standard alignment is laid out
## afresh; one changed by hand is kept, and new teams join its smallest divisions.
func set_team_count(n: int) -> void:
	n = clampi(n, LeagueRules.MIN_TEAMS, LeagueRules.MAX_TEAMS)
	var standard := teams.is_empty() or rules.is_standard(team_ids())
	while teams.size() > n:
		var gone: FranchiseTeam = teams.pop_back()
		if gone.id == user_team:
			set_user(teams[0].id)
	var next := 0
	for other: FranchiseTeam in teams:
		next = maxi(next, other.id + 1)
	var taken := TeamNames.names_of(teams)
	while teams.size() < n:
		var t := FranchiseTeam.new()
		t.id = next
		next += 1
		TeamNames.apply(t, TeamNames.free_entry(taken, teams.size()))
		taken[TeamNames.name_key(t.city, t.nickname)] = true
		taken[t.abbr.to_upper()] = true
		teams.append(t)
	if standard:
		rules.align(team_ids())
	else:
		rules.sync_teams(team_ids())
	if rules.conferences.size() < 2:
		rules.scope = "league"
	make_schedule()


## What is wrong with the teams themselves, in plain words.
func team_problems() -> Array[String]:
	var out: Array[String] = []
	var names := {}
	var abbrs := {}
	for t: FranchiseTeam in teams:
		if t.city.strip_edges() == "" or t.nickname.strip_edges() == "":
			out.append("Every team needs a location and a name.")
		if t.abbr.strip_edges() == "":
			out.append("%s needs an abbreviation." % t.full_name())
		var key := t.full_name().to_lower()
		if names.has(key):
			out.append("Two teams are called %s." % t.full_name())
		names[key] = true
		if abbrs.has(t.abbr.to_upper()):
			out.append("Two teams use the abbreviation %s." % t.abbr)
		abbrs[t.abbr.to_upper()] = true
		for line: String in Uniform.problems(t.primary, t.secondary):
			out.append("%s: %s" % [t.full_name(), line.to_lower()])
	return out


func setup_problems() -> Array[String]:
	var out := team_problems()
	out.append_array(rules.problems(team_ids()))
	return out


func _new_id() -> int:
	_next_id += 1
	return _next_id - 1


# -------------------------------------------------------------------- drafts

func begin_fantasy_draft() -> bool:
	if phase != Phase.SETUP or not setup_problems().is_empty():
		return false
	var players := PlayerGen.pool(teams.size(), POOL_EXTRA, false, rng)
	for p: PlayerData in players:
		p.id = _new_id()
	var order := team_ids()
	ScheduleMaker._shuffle(order, rng)
	draft = SnakeDraft.make("fantasy", order, Ratings.ROSTER_SIZE, players)
	phase = Phase.FANTASY_DRAFT
	return true


func begin_rookie_draft() -> bool:
	if phase != Phase.OFFSEASON:
		return false
	# Worst record first; the champions pick last.
	var order: Array[int] = standings().rank(team_ids())
	order.reverse()
	if order.has(champion):
		order.erase(champion)
		order.append(champion)
	if rules.rookie_order == "random":
		ScheduleMaker._shuffle(order, rng)
	season += 1
	var rounds := clampi(rules.rookie_rounds, 1, 12)
	# The class is spread over the positions the way a roster is.
	var quota := {}
	var scale := float(rounds) * float(teams.size()) * 1.3 / float(Ratings.ROSTER_SIZE)
	for pos: String in Ratings.POSITIONS:
		quota[pos] = maxf(float(Ratings.QUOTA[pos]) * scale, 1.0)
	var players := PlayerGen.pool(1, 1.0, true, rng, quota)
	for p: PlayerData in players:
		p.id = _new_id()
	draft = SnakeDraft.make("rookie", order, rounds, players)
	phase = Phase.ROOKIE_DRAFT
	return true


func drafting() -> bool:
	return draft != null and phase in [Phase.FANTASY_DRAFT, Phase.ROOKIE_DRAFT]


func user_on_clock() -> bool:
	return drafting() and draft.on_clock() == user_team


## The computer picks for whoever is on the clock, person or not.
func draft_auto_pick() -> bool:
	if not drafting() or draft.done():
		return false
	var t := team(draft.on_clock())
	var p := draft.choice(t, rng)
	if p == null:
		return false
	var ok := draft.pick(t, p, rng)
	_check_draft_over()
	return ok


func draft_pick(player_id: int) -> bool:
	if not user_on_clock():
		return false
	var who: PlayerData = null
	for p: PlayerData in draft.pool:
		if p.id == player_id:
			who = p
			break
	if who == null:
		return false
	var ok := draft.pick(user(), who, rng)
	_check_draft_over()
	return ok


## Makes the computer teams' picks, at most `limit` of them, until it is the
## person's turn. Returns how many were made.
func draft_run_cpu(limit: int = 1000000) -> int:
	var made := 0
	while drafting() and not draft.done() and draft.on_clock() != user_team and made < limit:
		if not draft_auto_pick():
			break
		made += 1
	return made


func draft_finish() -> void:
	while drafting() and not draft.done():
		if not draft_auto_pick():
			break
	_check_draft_over()


func _check_draft_over() -> void:
	if draft == null or not draft.done():
		return
	var was_fantasy := draft.kind == "fantasy"
	free_agents.append_array(draft.pool)
	draft.pool.clear()
	if was_fantasy:
		for t: FranchiseTeam in teams:
			if t.is_human:
				t.depth.auto(t.players)
			else:
				Offseason.settle_roster(t, free_agents, rng, _new_id)
		_trim_free_agents()
		phase = Phase.PRESEASON
		pick_schemes()
		make_schedule()
	else:
		for t: FranchiseTeam in teams:
			if t.is_human:
				t.depth.repair(t.players)
			else:
				Offseason.settle_roster(t, free_agents, rng, _new_id)
		phase = Phase.CUTS


func _trim_free_agents() -> void:
	free_agents.sort_custom(func(a: PlayerData, b: PlayerData) -> bool: return Ratings.value(a) > Ratings.value(b))
	var keep := teams.size() * FREE_AGENTS_PER_TEAM
	# Always leave a few of every position on the street.
	var kept: Array[PlayerData] = []
	var per := {}
	for p: PlayerData in free_agents:
		if kept.size() < keep or int(per.get(p.pos, 0)) < 3:
			kept.append(p)
			per[p.pos] = int(per.get(p.pos, 0)) + 1
	free_agents = kept


# ------------------------------------------------------------------- roster

func can_change_roster() -> bool:
	return phase in [Phase.CUTS, Phase.PRESEASON]


func release_player(player_id: int) -> bool:
	if not can_change_roster():
		return false
	var p := user().remove(player_id)
	if p == null:
		return false
	free_agents.append(p)
	return true


func sign_player(player_id: int) -> bool:
	if not can_change_roster() or user().players.size() >= Ratings.ROSTER_SIZE + 12:
		return false
	for p: PlayerData in free_agents:
		if p.id == player_id:
			free_agents.erase(p)
			p.number = 0
			user().add(p, rng)
			user().depth.repair(user().players)
			return true
	return false


## Lets the computer sort out the person's roster: down (or up) to 53 with
## the best man starting everywhere.
func auto_manage() -> void:
	if can_change_roster():
		Offseason.settle_roster(user(), free_agents, rng, _new_id)


## Settles the coverage each defense is built on, from who starts for it. The
## person's team plays the one they asked for, if they asked for one.
func pick_schemes() -> void:
	var best := _best_schemes()
	for i in teams.size():
		teams[i].scheme = best[i]
	_user_scheme()


func _best_schemes() -> Array[String]:
	var lineups: Array = []
	var now: Array = []
	for t: FranchiseTeam in teams:
		lineups.append(t.lineup())
		now.append(t.scheme)
	return DefScheme.choose(lineups, now)


## The person's own team only. Nobody else changes because they did.
func _user_scheme() -> void:
	var t := user()
	if t.scheme_pick != "":
		t.scheme = t.scheme_pick
		return
	t.scheme = ""            # what was being tried on before earns no loyalty
	t.scheme = _best_schemes()[teams.find(t)]


## Moves on to the next base defense for the person's team: the best fit for
## the roster, then each of the four.
func next_scheme() -> void:
	var picks: Array = [""] + DefScheme.ALL
	var t := user()
	t.scheme_pick = picks[(picks.find(t.scheme_pick) + 1) % picks.size()]
	_user_scheme()


func finish_cuts() -> bool:
	if phase != Phase.CUTS or not user().problems().is_empty():
		return false
	_trim_free_agents()
	phase = Phase.PRESEASON
	pick_schemes()
	make_schedule()
	return true


# ----------------------------------------------------------------- schedule

func _schedule_key() -> String:
	var parts: Array = [rules.byes]
	for ci in rules.conferences.size():
		var divisions: Array = []
		for d: Dictionary in rules.conferences[ci]["divisions"]:
			divisions.append(d["teams"])
		parts.append([divisions, rules.sched(ci)])
	return JSON.stringify(parts)


## Builds the season's games from the current rules, replacing any there are.
func make_schedule() -> void:
	var made := ScheduleMaker.build(rules, rng)
	schedule = made["weeks"]
	schedule_notes = made["notes"]
	_schedule_for = _schedule_key()


## True if the rules have changed since the schedule was made.
func schedule_stale() -> bool:
	return _schedule_for != _schedule_key()


func season_problems() -> Array[String]:
	var out := rules.problems(team_ids())
	out.append_array(user().problems())
	if out.is_empty() and not schedule_stale():
		out.append_array(ScheduleMaker.problems(schedule))
	return out


func start_season() -> bool:
	if phase != Phase.PRESEASON or not season_problems().is_empty():
		return false
	if schedule_stale() or schedule.is_empty():
		make_schedule()
	for t: FranchiseTeam in teams:
		if not t.is_human:
			t.depth.auto(t.players)
	_user_scheme()           # they may have changed their starters since
	week = 0
	champion = -1
	playoffs = null
	last_results = []
	phase = Phase.REGULAR_SEASON
	_skip_empty_weeks()
	return true


func standings() -> Standings:
	return Standings.compute(rules, schedule, hash([rng.seed, season]))


# ------------------------------------------------------------ regular season

func week_games() -> Array:
	return schedule[week] if week >= 0 and week < schedule.size() else []


## The person's game this week if it has not been played; {} on a week off.
func user_game() -> Dictionary:
	if phase != Phase.REGULAR_SEASON:
		return {}
	for g: Dictionary in week_games():
		if not bool(g["done"]) and (int(g["h"]) == user_team or int(g["a"]) == user_team):
			return g
	return {}


## What the match engine needs to play `home` against `away` with the person
## on their own team.
func game_setup(home: int, away: int, playoff: bool) -> Dictionary:
	var h := team(home).team_data()
	var a := team(away).team_data()
	Uniform.dress_game(h, a)
	return {
		"mode": "franchise", "teams": [h, a], "team": 0 if home == user_team else 1,
		"quarter": rules.quarter_len, "overtime": rules.overtime or playoff, "must_have_winner": playoff,
		"sides": sides,
	}


## Moves on to the next choice of what the person plays.
func next_sides() -> void:
	sides = SIDES[(SIDES.find(sides) + 1) % SIDES.size()]


func _sim(home: int, away: int, playoff: bool) -> Dictionary:
	return QuickSim.play(team(home).lineup(), team(away).lineup(), rules.quarter_len, rules.overtime, playoff, rng)


static func _set_score(g: Dictionary, hs: int, as_: int, ot: bool) -> void:
	g["hs"] = hs
	g["as"] = as_
	g["ot"] = ot
	g["done"] = true


## Records the game the person has just played, then plays out the week.
func finish_user_game(home_score: int, away_score: int, ot: bool) -> void:
	var g := user_game()
	if g.is_empty():
		return
	_set_score(g, home_score, away_score, ot)
	sim_week()


## Simulates every game of the week that has not been played and moves on.
func sim_week() -> void:
	if phase != Phase.REGULAR_SEASON:
		return
	for g: Dictionary in week_games():
		if not bool(g["done"]):
			var r := _sim(int(g["h"]), int(g["a"]), false)
			_set_score(g, r["hs"], r["as"], r["ot"])
	last_results = week_games().duplicate(true)
	week += 1
	_skip_empty_weeks()


func _skip_empty_weeks() -> void:
	while week < schedule.size() and (schedule[week] as Array).is_empty():
		week += 1
	if week >= schedule.size():
		_start_playoffs()


func sim_season() -> void:
	while phase == Phase.REGULAR_SEASON:
		sim_week()


# ----------------------------------------------------------------- playoffs

func _start_playoffs() -> void:
	playoffs = Playoffs.start(standings())
	phase = Phase.PLAYOFFS
	_check_champion()


## The person's playoff game waiting to be played, as an entry from
## Playoffs.pending; {} if they have none.
func user_playoff_game() -> Dictionary:
	if phase != Phase.PLAYOFFS:
		return {}
	for e: Dictionary in playoffs.pending():
		if int(e["home"]) == user_team or int(e["away"]) == user_team:
			return e
	return {}


func finish_user_playoff_game(home_score: int, away_score: int) -> void:
	var e := user_playoff_game()
	if e.is_empty() or home_score == away_score:
		return
	var round_games := playoffs.pending()
	last_results = []
	for other: Dictionary in round_games:
		if int(other["home"]) == int(e["home"]) and int(other["away"]) == int(e["away"]):
			_record_playoff(other, home_score, away_score, false)
		else:
			var r := _sim(int(other["home"]), int(other["away"]), true)
			_record_playoff(other, r["hs"], r["as"], r["ot"])
	_check_champion()


## Simulates every game of the current round.
func sim_playoff_round() -> void:
	if phase != Phase.PLAYOFFS:
		return
	last_results = []
	for e: Dictionary in playoffs.pending():
		var r := _sim(int(e["home"]), int(e["away"]), true)
		_record_playoff(e, r["hs"], r["as"], r["ot"])
	_check_champion()


func _record_playoff(e: Dictionary, hs: int, as_: int, ot: bool) -> void:
	playoffs.record(e, hs, as_)
	var g := ScheduleMaker.game(int(e["home"]), int(e["away"]))
	_set_score(g, hs, as_, ot)
	last_results.append(g)


func sim_playoffs() -> void:
	while phase == Phase.PLAYOFFS:
		sim_playoff_round()


func _check_champion() -> void:
	if phase != Phase.PLAYOFFS or playoffs.champion() < 0:
		return
	champion = playoffs.champion()
	var table := standings()
	history.append({
		"season": season, "champion": team(champion).full_name(), "champion_id": champion,
		"record": table.record(champion), "user": table.record(user_team),
		"user_playoffs": playoffs.made_it(user_team),
	})
	phase = Phase.OFFSEASON
	_run_offseason()


# ---------------------------------------------------------------- offseason

func _run_offseason() -> void:
	var retired: Array = []
	var changes: Array = []
	for t: FranchiseTeam in teams:
		var staying: Array[PlayerData] = []
		for p: PlayerData in t.players:
			var before := p.ovr
			Offseason.age_player(p, rng)
			if Offseason.retires(p, rng):
				if t.is_human or before >= 85:
					retired.append({"name": p.full_name, "pos": p.pos, "age": p.age, "ovr": before, "team": t.abbr, "mine": t.is_human})
				continue
			staying.append(p)
			if t.is_human and p.ovr != before:
				changes.append({"name": p.full_name, "pos": p.pos, "age": p.age, "from": before, "to": p.ovr})
		t.players = staying
		t.depth.repair(t.players)
	var still_free: Array[PlayerData] = []
	for p: PlayerData in free_agents:
		Offseason.age_player(p, rng)
		if not Offseason.retires(p, rng):
			still_free.append(p)
	free_agents = still_free
	changes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absi(int(a["to"]) - int(a["from"])) > absi(int(b["to"]) - int(b["from"])))
	report = {"season": season, "retired": retired, "changes": changes}


# ----------------------------------------------------------------- save/load

func to_dict() -> Dictionary:
	var players: Array = []
	var team_list: Array = []
	for t: FranchiseTeam in teams:
		team_list.append(t.to_dict())
		for p: PlayerData in t.players:
			players.append(p.to_dict())
	var free_ids: Array[int] = []
	for p: PlayerData in free_agents:
		players.append(p.to_dict())
		free_ids.append(p.id)
	if draft != null:
		for p: PlayerData in draft.pool:
			players.append(p.to_dict())
	return {
		"version": VERSION, "name": name, "season": season, "phase": phase,
		"rng_seed": str(rng.seed), "rng_state": str(rng.state),
		"user_team": user_team, "sides": sides, "next_id": _next_id,
		"teams": team_list, "players": players, "free_agents": free_ids,
		"draft": draft.to_dict() if draft != null and drafting() else {},
		"rules": rules.to_dict(),
		"schedule": schedule.duplicate(true), "schedule_notes": schedule_notes.duplicate(), "schedule_for": _schedule_for,
		"week": week, "playoffs": playoffs.to_dict() if playoffs != null else {},
		"champion": champion, "history": history.duplicate(true), "report": report.duplicate(true),
		"last_results": last_results.duplicate(true),
	}


static func _games(list: Array) -> Array:
	var out: Array = []
	for g: Dictionary in list:
		out.append({
			"h": int(g.get("h", 0)), "a": int(g.get("a", 0)), "hs": int(g.get("hs", -1)), "as": int(g.get("as", -1)),
			"done": bool(g.get("done", false)), "ot": bool(g.get("ot", false)),
		})
	return out


## JSON has only one kind of number: makes these keys whole numbers again.
static func _whole(d: Dictionary, keys: Array) -> Dictionary:
	var out := d.duplicate()
	for key: String in keys:
		if out.has(key):
			out[key] = int(out[key])
	return out


## The franchise a saved file describes. `settled` is for a league from an
## older build that this build has brought up to date once before (see
## `_settled`): each man's potential has had its move, and is not moved again.
static func from_dict(d: Dictionary, settled: bool = false) -> Franchise:
	var f := Franchise.new()
	f.name = String(d.get("name", "League"))
	f.season = int(d.get("season", 1))
	f.phase = clampi(int(d.get("phase", 0)), 0, Phase.size() - 1)
	f.rng.seed = int(String(d.get("rng_seed", "0")))
	f.rng.state = int(String(d.get("rng_state", "0")))
	f.user_team = int(d.get("user_team", 0))
	var side := String(d.get("sides", "both"))
	f.sides = side if side in SIDES else "both"
	f._next_id = int(d.get("next_id", 1))
	var version := int(d.get("version", 1))
	var by_id := {}
	for pd: Dictionary in d.get("players", []):
		var p := PlayerData.from_dict(pd)
		if version < 2:
			Ratings.update_speed(p)
		if version < 3:
			Ratings.update_skills(p)
		# A file from before the defensive skills, or one that has lost them.
		# His potential moves with his overall, which can change by a point,
		# but never past the most a rating can be.
		var saved: Variant = pd.get("r")
		var was := -1
		if version < 4 or not saved is Array or (saved as Array).size() < PlayerData.RATINGS.size():
			was = Ratings.overall_v3(p)
			Ratings.update_defense(p)
		Ratings.refresh(p)
		if was >= 0 and not settled:
			p.potential = mini(p.potential + p.ovr - was, Ratings.HIGHEST)
		p.potential = maxi(p.potential, p.ovr)
		by_id[p.id] = p
	for td: Dictionary in d.get("teams", []):
		f.teams.append(FranchiseTeam.from_dict(td, by_id))
	for id: Variant in d.get("free_agents", []):
		if by_id.has(int(id)):
			f.free_agents.append(by_id[int(id)])
	var dd: Dictionary = d.get("draft", {})
	if not dd.is_empty():
		f.draft = SnakeDraft.from_dict(dd, by_id)
	f.rules = LeagueRules.from_dict(d.get("rules", {}))
	for week_games: Array in d.get("schedule", []):
		f.schedule.append(_games(week_games))
	for line: Variant in d.get("schedule_notes", []):
		f.schedule_notes.append(String(line))
	f._schedule_for = String(d.get("schedule_for", ""))
	# A file from before conferences had game numbers of their own.
	var r := f.rules
	if f._schedule_for == JSON.stringify([r.conferences, r.games, r.division_games, r.conference_games, r.byes]):
		f._schedule_for = f._schedule_key()
	f.week = int(d.get("week", 0))
	var po: Dictionary = d.get("playoffs", {})
	if not po.is_empty():
		f.playoffs = Playoffs.from_dict(po)
	f.champion = int(d.get("champion", -1))
	for h: Dictionary in d.get("history", []):
		f.history.append(_whole(h, ["season", "champion_id"]))
	var rep: Dictionary = d.get("report", {})
	if not rep.is_empty():
		var retired: Array = []
		for e: Dictionary in rep.get("retired", []):
			retired.append(_whole(e, ["age", "ovr"]))
		var changes: Array = []
		for e: Dictionary in rep.get("changes", []):
			changes.append(_whole(e, ["age", "from", "to"]))
		f.report = {"season": int(rep.get("season", f.season)), "retired": retired, "changes": changes}
	f.last_results = _games(d.get("last_results", []))
	# A league from before teams had a base defense.
	if f.teams.any(func(t: FranchiseTeam) -> bool: return t.scheme == "" and not t.players.is_empty()) and not f.drafting():
		f.pick_schemes()
	return f


## Writes the franchise to `path`. Returns false if it could not. A league
## saved there by an older build is first copied to one side (see `KEPT`), and
## one saved by a newer build is never written over.
func save() -> bool:
	if path == "":
		return false
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if path != _safe_path:
		if not _keep_older(path):
			return false
		_safe_path = path
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


## What is saved at `p_path`, or nothing if it is missing or is not a franchise.
static func _read(p_path: String) -> Dictionary:
	if not FileAccess.file_exists(p_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(p_path)) != OK:
		return {}
	var parsed: Variant = json.data
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("teams"):
		return {}
	return parsed


## The version of the build that saved the franchise at `p_path`: 0 if there
## is no franchise there.
static func saved_version(p_path: String) -> int:
	var d := _read(p_path)
	return 0 if d.is_empty() else int(d.get("version", 1))


## Makes it safe to write a franchise to `p_path`. Returns false if it is not:
## the league there was saved by a newer build, or it is an older one and no
## copy of it could be kept. A copy is never replaced, so the first is always
## the file as the older build left it; an older file that is not the same as
## any copy already there (the league went back to the older build and was
## saved again, or another league has taken the name) is kept as one more.
static func _keep_older(p_path: String) -> bool:
	var version := saved_version(p_path)
	if version > VERSION:
		return false
	if version < 1 or version == VERSION:
		return true
	var first := p_path + KEPT % version
	var kept := first
	var n := 1
	while FileAccess.file_exists(kept):
		if _same_file(kept, p_path):
			return true
		n += 1
		kept = "%s%d" % [first, n]
	var tmp := kept + ".tmp"
	if DirAccess.copy_absolute(p_path, tmp) != OK:
		return false
	return DirAccess.rename_absolute(tmp, kept) == OK


static func _same_file(a: String, b: String) -> bool:
	return FileAccess.get_file_as_bytes(a) == FileAccess.get_file_as_bytes(b)


## True when the older-version league at `p_path` is one this build has
## brought up to date before: there is a copy kept from then, and this file is
## not that copy put back. It has been through an older build since, which
## wrote down what this build had made of it.
static func _settled(p_path: String, version: int) -> bool:
	if version < 1 or version >= VERSION:
		return false
	var first := p_path + KEPT % version
	return FileAccess.file_exists(first) and not _same_file(first, p_path)


## Deletes the league saved at `p_path`, and with it every copy of it kept
## from an older build, so that none is ever taken for a copy of whatever
## league is saved under that name next.
static func remove_save(p_path: String) -> void:
	var dir := p_path.get_base_dir()
	var file := p_path.get_file()
	for name: String in DirAccess.get_files_at(dir):
		if name == file or name == file + ".tmp" or _is_kept(name, file):
			DirAccess.remove_absolute(dir.path_join(name))


## True if the file called `name` is a copy kept of the league in `file` (see
## `KEPT`), or one that was being written.
static func _is_kept(name: String, file: String) -> bool:
	if not name.begins_with(file + ".v"):
		return false
	var rest := name.trim_prefix(file + ".v").trim_suffix(".tmp")
	var at := rest.find(".bak")
	if at < 1 or not rest.substr(0, at).is_valid_int():
		return false
	var count := rest.substr(at + 4)
	return count == "" or count.is_valid_int()


## Null if the file is missing, is not a franchise, or was saved by a newer
## build than this one. Nothing is written.
static func load_file(p_path: String) -> Franchise:
	return _opened(_read(p_path), p_path)


## The franchise in `parsed`, which was read from `p_path`, or null.
static func _opened(parsed: Dictionary, p_path: String) -> Franchise:
	var version := int(parsed.get("version", 1))
	if parsed.is_empty() or version > VERSION:
		return null
	var f := from_dict(parsed, _settled(p_path, version))
	f.path = p_path
	if f.teams.size() < 2 or f.user() == null:
		return null
	return f


## A file name nobody is using in `dir` for a league called `title`.
static func free_path(dir: String, title: String) -> String:
	var slug := ""
	for ch: String in title.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			slug += ch
		elif slug != "" and not slug.ends_with("-"):
			slug += "-"
	slug = slug.trim_suffix("-")
	if slug == "":
		slug = "league"
	var candidate := dir.path_join("%s.json" % slug)
	var n := 2
	while FileAccess.file_exists(candidate):
		candidate = dir.path_join("%s-%d.json" % [slug, n])
		n += 1
	return candidate


## Every saved franchise in `dir`: [{"path", "name", "season", "phase", "team",
## "status", "newer"}]. One saved by a newer build is listed, so that nobody
## thinks it is gone, but with `newer` set and `NEWER` for its status: it
## cannot be opened.
static func list_saves(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	var names := d.get_files()
	names.sort()
	for file: String in names:
		if not file.ends_with(".json"):
			continue
		var at := dir.path_join(file)
		var raw := _read(at)
		if not raw.is_empty() and int(raw.get("version", 1)) > VERSION:
			out.append({
				"path": at, "name": str(raw.get("name", file.get_basename())), "season": int(raw.get("season", 1)),
				"phase": clampi(int(raw.get("phase", 0)), 0, Phase.size() - 1), "team": "", "status": NEWER, "newer": true,
			})
			continue
		var f := _opened(raw, at)
		if f != null:
			out.append({"path": f.path, "name": f.name, "season": f.season, "phase": f.phase, "team": f.user().full_name(), "status": f.status(), "newer": false})
	return out


## One line on where things stand, for the top of the screen and the save list.
func status() -> String:
	match phase:
		Phase.REGULAR_SEASON:
			return "Season %d, week %d of %d" % [season, week + 1, schedule.size()]
		Phase.PLAYOFFS:
			return "Season %d, %s" % [season, playoffs.stage().to_lower()]
	return "Season %d, %s" % [season, String(PHASE_NAMES[phase]).to_lower()]
