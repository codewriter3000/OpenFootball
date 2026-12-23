class_name PageHome
extends FrPage
## What to do next: start the season, play or simulate this week's game,
## follow the playoffs, read what the offseason did, or cut the roster down.


func build() -> void:
	match fr.phase:
		Franchise.Phase.PRESEASON:
			_preseason()
		Franchise.Phase.REGULAR_SEASON:
			_season()
		Franchise.Phase.PLAYOFFS:
			_playoffs()
		Franchise.Phase.OFFSEASON:
			_offseason()
		Franchise.Phase.CUTS:
			_cuts()
		_:
			FrUI.note(self, "Nothing to do here yet.")


func _big(parent: Node, text: String, action: Callable, key: String) -> Button:
	var b := FrUI.button(parent, text, action, key)
	b.custom_minimum_size = Vector2(360, 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## Which side of the ball the person plays in the games they play.
func _sides(parent: Node) -> void:
	var b := FrUI.choice(parent, "You play", Franchise.SIDE_NAMES[fr.sides], func() -> void:
		fr.next_sides()
		touch(), "sides")
	b.custom_minimum_size = Vector2(360, 34)
	if fr.sides != "both":
		FrUI.note(parent, "The computer plays your %s. Those possessions are run through quickly." % ("defense" if fr.sides == "offense" else "offense"))


## The coverage the person's defense is built on when the computer calls it.
func _scheme(parent: Node) -> void:
	var me := fr.user()
	var text: String = DefScheme.NAMES.get(me.scheme, "")
	if me.scheme_pick == "":
		text = "best fit (%s)" % text
	FrUI.choice(parent, "Base defense", text, func() -> void:
		fr.next_scheme()
		touch(), "scheme").custom_minimum_size = Vector2(360, 34)


func _their_scheme(parent: Node, them: FranchiseTeam) -> void:
	FrUI.label(parent, "Their base defense is %s." % DefScheme.NAMES.get(them.scheme, "not known"), FrUI.FONT, FrUI.SOFT)


func _preseason() -> void:
	FrUI.heading(self, "SEASON %d  ·  PRESEASON" % fr.season)
	FrUI.note(self, "Before the first game you can change the alignment, the games, the seeding rules and the playoff bracket on their pages, look over the schedule, and set your depth chart on the Roster page.", Color.WHITE, 16)
	var me := fr.user()
	FrUI.label(self, "%s: %d players, starters rated %d overall." % [me.full_name(), me.players.size(), me.overall()], 16, FrUI.SOFT)
	var problems := fr.season_problems()
	FrUI.problems(self, problems)
	for line: String in fr.schedule_notes:
		FrUI.note(self, "•  %s" % line, FrUI.GOLD)
	FrUI.gap(self)
	_scheme(self)
	_big(self, "Start the season", func() -> void:
		if fr.start_season():
			touch(), "start").disabled = not problems.is_empty()
	_history(self)


func _results(parent: Node, title: String) -> void:
	if fr.last_results.is_empty():
		return
	FrUI.heading(parent, title)
	var list := FrUI.scroll(parent, 2)
	for g: Dictionary in fr.last_results:
		var mine := int(g["h"]) == fr.user_team or int(g["a"]) == fr.user_team
		FrUI.label(list, "%s %d   at   %s %d%s" % [
			team_label(int(g["a"])), g["as"], team_label(int(g["h"])), g["hs"], "   (OT)" if bool(g["ot"]) else ""],
			14, FrUI.GOLD if mine else Color.WHITE)


func _season() -> void:
	FrUI.heading(self, "SEASON %d  ·  WEEK %d OF %d" % [fr.season, fr.week + 1, fr.schedule.size()])
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.vbox(cols)
	left.custom_minimum_size.x = 480
	var table := fr.standings()
	var g := fr.user_game()
	if g.is_empty():
		FrUI.note(left, "Your team has the week off.", Color.WHITE, 17)
		_big(left, "Simulate the week", func() -> void:
			fr.sim_week()
			touch(), "sim week")
	else:
		var home := int(g["h"]) == fr.user_team
		var them := fr.team(int(g["a"]) if home else int(g["h"]))
		FrUI.label(left, "%s  %s" % ["At home to" if home else "Away at", them.full_name()], 20)
		FrUI.label(left, "They are %s, starters rated %d.  You are %s, rated %d." % [
			table.record(them.id), them.overall(), table.record(fr.user_team), fr.user().overall()], FrUI.FONT, FrUI.SOFT)
		_their_scheme(left, them)
		FrUI.gap(left, 4)
		_big(left, "Play the game", func() -> void: screen.play(int(g["h"]), int(g["a"]), false), "play")
		_sides(left)
		_scheme(left)
		_big(left, "Simulate it, and the rest of the week", func() -> void:
			fr.sim_week()
			touch(), "sim week")
	_big(left, "Simulate to the end of the regular season", func() -> void:
		fr.sim_season()
		touch(), "sim season")
	FrUI.gap(left)
	FrUI.heading(left, "YOUR DIVISION")
	for id: int in table.rank(fr.rules.division_teams(fr.user_team)):
		FrUI.label(left, "%-7s  %s" % [table.record(id), team_label(id)], FrUI.FONT, FrUI.GOLD if id == fr.user_team else Color.WHITE)
	var right := FrUI.vbox(cols)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_results(right, "LAST WEEK")


func _playoffs() -> void:
	var po := fr.playoffs
	FrUI.heading(self, "SEASON %d  ·  %s" % [fr.season, po.stage().to_upper()])
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.vbox(cols)
	left.custom_minimum_size.x = 420
	var e := fr.user_playoff_game()
	if not e.is_empty():
		var home := int(e["home"]) == fr.user_team
		var them := fr.team(int(e["away"]) if home else int(e["home"]))
		FrUI.label(left, "%s  %s" % ["At home to" if home else "Away at", them.full_name()], 20)
		FrUI.note(left, "Win or go home. A level game goes on until somebody scores.")
		_their_scheme(left, them)
		_big(left, "Play the game", func() -> void: screen.play(int(e["home"]), int(e["away"]), true), "play")
		_sides(left)
		_scheme(left)
	elif not po.made_it(fr.user_team):
		FrUI.note(left, "Your team did not make the playoffs.", Color.WHITE, 17)
	elif po.waiting(fr.user_team):
		FrUI.note(left, "Your team lost, but it is not over: the loser who played the best game comes back. That is settled when the other games have been played.", Color.WHITE, 17)
	elif po.alive(fr.user_team):
		FrUI.note(left, "Your team is through and waiting for an opponent.", Color.WHITE, 17)
	else:
		FrUI.note(left, "Your team has been knocked out.", Color.WHITE, 17)
	_big(left, "Simulate this round", func() -> void:
		fr.sim_playoff_round()
		touch(), "sim round")
	_big(left, "Simulate the rest of the playoffs", func() -> void:
		fr.sim_playoffs()
		touch(), "sim playoffs")
	FrUI.gap(left)
	_results(left, "LAST ROUND")
	var right := ScrollContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	PageBracket.add_views(FrUI.vbox(right, 14), po, fr)


func _history(parent: Node) -> void:
	if fr.history.is_empty():
		return
	FrUI.gap(parent)
	FrUI.heading(parent, "CHAMPIONS")
	var list := FrUI.scroll(parent, 2)
	for i in range(fr.history.size() - 1, -1, -1):
		var h: Dictionary = fr.history[i]
		FrUI.label(list, "Season %d     %s (%s)     you: %s%s" % [
			h["season"], h["champion"], h["record"], h["user"], ", made the playoffs" if bool(h.get("user_playoffs", false)) else ""],
			FrUI.FONT, FrUI.GOLD if int(h.get("champion_id", -1)) == fr.user_team else Color.WHITE)


func _offseason() -> void:
	var champ := fr.team(fr.champion)
	FrUI.heading(self, "SEASON %d CHAMPIONS" % int(fr.report.get("season", fr.season)))
	if champ != null:
		FrUI.team_tag(self, champ, 30, FrUI.GOLD if champ.id == fr.user_team else Color.WHITE)
	FrUI.note(self, "The year has turned. Every player is a year older: the young ones have grown toward what they can be, the old ones have slowed, and some have retired.", Color.WHITE, 15)
	_big(self, "Go to the rookie draft", func() -> void:
		if fr.begin_rookie_draft():
			touch(), "rookie draft")
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.vbox(cols)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.heading(left, "RETIRED")
	var gone := FrUI.scroll(left, 2)
	var retired: Array = fr.report.get("retired", [])
	if retired.is_empty():
		FrUI.label(gone, "Nobody of note.", 14, FrUI.SOFT)
	for r: Dictionary in retired:
		FrUI.label(gone, "%s   %s, %d, rated %d   (%s)" % [r["name"], r["pos"], r["age"], r["ovr"], r["team"]], 14, FrUI.GOLD if bool(r.get("mine", false)) else Color.WHITE)
	var right := FrUI.vbox(cols)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.heading(right, "YOUR PLAYERS: BIGGEST CHANGES")
	var moved := FrUI.scroll(right, 2)
	var changes: Array = fr.report.get("changes", [])
	if changes.is_empty():
		FrUI.label(moved, "Nobody changed.", 14, FrUI.SOFT)
	for i in mini(changes.size(), 24):
		var c: Dictionary = changes[i]
		var up := int(c["to"]) > int(c["from"])
		FrUI.label(moved, "%s   %s, %d:   %d to %d" % [c["name"], c["pos"], c["age"], c["from"], c["to"]], 14, FrUI.GOOD if up else FrUI.BAD)


func _cuts() -> void:
	var me := fr.user()
	FrUI.heading(self, "SEASON %d  ·  CUT DOWN TO %d" % [fr.season, Ratings.ROSTER_SIZE])
	FrUI.note(self, "The rookies are in. You have %d players and may keep %d. Release players on the Roster page, sign free agents if you are short, and make sure somebody can start everywhere. The other teams have already done theirs." % [
		me.players.size(), Ratings.ROSTER_SIZE], Color.WHITE, 16)
	var problems := me.problems()
	FrUI.problems(self, problems)
	FrUI.gap(self)
	_big(self, "Open my roster", screen.show_page.bind("roster"), "roster")
	_big(self, "Sort it out for me", func() -> void:
		fr.auto_manage()
		touch(), "auto")
	_big(self, "Done: on to the preseason", func() -> void:
		if fr.finish_cuts():
			touch(), "done").disabled = not problems.is_empty()
	FrUI.fill(self)
