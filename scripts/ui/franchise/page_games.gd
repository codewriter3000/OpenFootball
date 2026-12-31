class_name PageGames
extends FrPage
## How long the season is, who plays whom how often, and the rules of the
## games themselves. Also the rookie draft settings.


func build() -> void:
	var off := locked()
	var r := fr.rules
	FrUI.heading(self, "THE GAMES")
	if off:
		FrUI.note(self, "These are fixed while a season is being played. They can be changed in the preseason.")
	var body := FrUI.scroll(self)
	var several := r.conferences.size() > 1
	if several:
		FrUI.choice(body, "The numbers below are", "set for each conference on its own" if r.split_games else "the same for every conference", func() -> void:
			r.set_split_games(not r.split_games)
			touch(), "split games", off)
	if r.split_games:
		for ci in r.conferences.size():
			if not several:
				_numbers(body, ci, off)
				continue
			FrUI.gap(body, 2)
			FrUI.label(body, "%s  ·  %s" % [String(r.conferences[ci]["name"]).to_upper(), _shape(ci)], 14, FrUI.SOFT)
			_numbers(body, ci, off)
	else:
		_numbers(body, -1, off)
	FrUI.stepper(body, "Weeks off for each team", str(r.byes), func(by: int) -> void:
		r.byes = clampi(r.byes + by, 0, 3)
		touch(), "byes", off)
	FrUI.note(body, "Asking for more meetings makes the season longer when it has to. If you then shorten it so that not everything fits, games against other divisions go before division games. Games that are left over are spread over the whole league." if not several else
		"Asking for more meetings makes the season longer when it has to. If you then shorten it so that not everything fits, games against other conferences go first, then conference games, then division games. Games that are left over are played against other conferences when that is allowed, otherwise inside the conference.")
	for line: String in _summary():
		FrUI.label(body, line, FrUI.FONT, FrUI.GOOD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: String in fr.schedule_notes:
		FrUI.note(body, "•  %s" % line, FrUI.GOLD)
	if not off:
		FrUI.note(body, "Changing any of these draws up a new schedule. Individual games can be changed on the Schedule page.")

	FrUI.gap(body)
	FrUI.heading(body, "GAME RULES")
	FrUI.stepper(body, "Quarter length in the games you play", "%d min" % int(r.quarter_len / 60.0), func(by: int) -> void:
		var at := LeagueRules.QUARTERS.find(r.quarter_len)
		r.quarter_len = LeagueRules.QUARTERS[clampi(maxi(at, 0) + by, 0, LeagueRules.QUARTERS.size() - 1)]
		touch(), "quarter", off)
	FrUI.choice(body, "Level after four quarters in the regular season",
		"sudden-death overtime, then a tie" if r.overtime else "the game is a tie", func() -> void:
			r.overtime = not r.overtime
			touch(), "overtime", off)
	FrUI.note(body, "Playoff games always go on until somebody wins.")

	FrUI.gap(body)
	FrUI.heading(body, "ROOKIE DRAFT")
	FrUI.stepper(body, "Rounds", str(r.rookie_rounds), func(by: int) -> void:
		r.rookie_rounds = clampi(r.rookie_rounds + by, 1, 12)
		touch(), "rookie rounds", off)
	FrUI.choice(body, "First-round order", "worst record first, champions last" if r.rookie_order == "standings" else "drawn at random", func() -> void:
		r.rookie_order = "random" if r.rookie_order == "standings" else "standings"
		touch(), "rookie order", off)
	FrUI.note(body, "It is a snake draft: the order turns round every round. Afterwards every roster is cut back to %d." % Ratings.ROSTER_SIZE)


## "7 teams in 1 division".
func _shape(ci: int) -> String:
	var divisions: int = (fr.rules.conferences[ci]["divisions"] as Array).size()
	return "%d teams in %d division%s" % [fr.rules.conference_teams(ci).size(), divisions, "" if divisions == 1 else "s"]


## The four game numbers of conference `ci`, or of the league for -1. A row
## that cannot apply for want of other divisions is switched off, and there is
## none about other conferences when there are none.
func _numbers(parent: Node, ci: int, off: bool) -> void:
	var r := fr.rules
	var s := r.sched(ci)
	var tag := "" if ci < 0 else " %d" % ci
	var step := func(by: int, key: String) -> void:
		r.step_sched(ci, key, by)
		touch()
	var one_division := true
	for i in r.conferences.size():
		if (ci < 0 or i == ci) and (r.conferences[i]["divisions"] as Array).size() > 1:
			one_division = false
	var one_conference := r.conferences.size() < 2
	FrUI.stepper(parent, "Games each team plays", str(s["games"]), step.bind("games"), "games" + tag, off, 380.0, 170.0)
	FrUI.stepper(parent, "Games against each team in your division", str(s["division_games"]), step.bind("division_games"), "division games" + tag, off, 380.0, 170.0)
	FrUI.stepper(parent, "Games against each team in the other divisions" if one_conference else "Games against each other team in your conference",
		"no other divisions" if one_division else str(s["conference_games"]), step.bind("conference_games"), "conference games" + tag, off or one_division, 380.0, 170.0)
	if one_conference:
		return
	var outside := int(s["outside_games"])
	var text := "what is left over" if outside < 0 else ("none" if outside == 0 else str(outside))
	FrUI.stepper(parent, "Games against other conferences",
		text, step.bind("outside_games"), "outside games" + tag, off, 380.0, 170.0)


## What the schedule as drawn gives each conference, and your team.
func _summary() -> Array[String]:
	var out: Array[String] = []
	if fr.schedule.is_empty():
		return out
	var r := fr.rules
	# Per team: [division games, other conference games, games outside].
	var mix := {}
	for id: int in r.team_ids():
		mix[id] = [0, 0, 0]
	for week: Array in fr.schedule:
		for g: Dictionary in week:
			var h := int(g["h"])
			var a := int(g["a"])
			if not mix.has(h) or not mix.has(a):
				continue
			var kind := 0 if r.same_division(h, a) else (1 if r.same_conference(h, a) else 2)
			mix[h][kind] += 1
			mix[a][kind] += 1
	out.append("As drawn: a %d-week season." % fr.schedule.size())
	var words := ["division games", "other conference games", "games outside the conference"]
	if r.conferences.size() > 1:
		for ci in r.conferences.size():
			var parts: Array[String] = []
			for kind in 3:
				var low := 9999
				var high := 0
				for id: int in r.conference_teams(ci):
					low = mini(low, int(mix[id][kind]))
					high = maxi(high, int(mix[id][kind]))
				if high > 0:
					parts.append("%s %s" % [str(low) if low == high else "%d to %d" % [low, high], words[kind]])
			out.append("%s teams play %s." % [r.conferences[ci]["name"], ", ".join(parts) if not parts.is_empty() else "no games"])
	if mix.has(fr.user_team):
		var mine: Array = mix[fr.user_team]
		if r.single():
			out.append("Your team plays %d division games and %d against other divisions." % [mine[0], mine[1]])
			return out
		out.append("Your team plays %d division games, %d other conference games and %d outside the conference." % [mine[0], mine[1], mine[2]])
	return out
