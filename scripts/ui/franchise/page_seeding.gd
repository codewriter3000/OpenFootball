class_name PageSeeding
extends FrPage
## Who reaches the playoffs and in what order: how many teams, what division
## winners are owed, what a win is worth, whether teams are ranked by record
## or by a formula of your own, and the order of the tiebreakers.


func build() -> void:
	var off := locked()
	var r := fr.rules
	FrUI.heading(self, "PLAYOFF SEEDING")
	if off:
		FrUI.note(self, "The seeding rules are fixed while a season is being played. They can be changed in the preseason.")
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.scroll(cols)
	var many := r.scopes().size() > 1
	FrUI.stepper(left, "Playoff teams%s" % (" in each bracket" if many else ""), str(r.playoff_teams), func(by: int) -> void:
		r.playoff_teams = clampi(r.playoff_teams + by, 2, _largest_scope())
		touch(), "playoff teams", off)
	FrUI.choice(left, "Division winners", "always qualify" if r.winners_qualify else "must earn a place like anyone else", func() -> void:
		r.winners_qualify = not r.winners_qualify
		touch(), "winners qualify", off)
	if r.winners_qualify:
		for s: Dictionary in r.scopes():
			var winners := 0
			for ci: int in s["conferences"]:
				winners += (r.conferences[ci]["divisions"] as Array).size()
			var places := r.field_size((s["teams"] as Array).size())
			if winners > places:
				FrUI.note(left, "%s %d divisions but only %d playoff places, so only the best %d division winners get in." % [
					"There are" if not many else "%s has" % s["name"], winners, places, places], FrUI.GOLD)
	var shared := r.shares_brackets()
	if not r.single():
		FrUI.stepper(left, "Places kept for the best teams of each conference", str(r.conference_berths) if shared else "no shared bracket", func(by: int) -> void:
			r.conference_berths = clampi(r.conference_berths + by, 0, _most_kept())
			touch(), "conference places", off or not shared, 380.0, 150.0)
	FrUI.choice(left, "Teams owed a place are seeded", "above the wild cards" if r.winners_first else "where their ranking puts them", func() -> void:
		r.winners_first = not r.winners_first
		touch(), "winners first", off or not (r.winners_qualify or (shared and r.conference_berths > 0)))
	if shared:
		FrUI.note(left, "Conferences that share a bracket are seeded together. The places not owed to anybody are wild cards: they go to the best teams left, whichever conference they are from.")
	elif r.conferences.size() > 1:
		FrUI.note(left, "Every conference has a bracket to itself. To have conferences seeded together and wild cards open to all of them, share a bracket on the Bracket page.")

	FrUI.gap(left)
	FrUI.choice(left, "Teams are ranked by", "a formula of your own" if r.seed_mode == "formula" else "their record", func() -> void:
		r.seed_mode = "standard" if r.seed_mode == "formula" else "formula"
		touch(), "seed mode", off)
	if r.seed_mode == "formula":
		FrUI.note(left, "A team's score is each number below times its weight, added up. The highest score is seeded first. Use a negative weight for something that should count against a team.")
		for term: Dictionary in r.formula:
			# With one conference it is the same number as win percentage.
			if r.single() and term["stat"] == "conf_pct" and is_zero_approx(float(term["weight"])):
				continue
			var row := FrUI.hbox(left, 4)
			FrUI.label(row, LeagueRules.STAT_LABELS[term["stat"]]).custom_minimum_size.x = 260
			for step: float in [-0.1, -0.01]:
				_weight_button(row, term, step, off)
			var v := FrUI.label(row, "%.2f" % float(term["weight"]), FrUI.FONT, FrUI.GOLD if absf(float(term["weight"])) > 0.0001 else FrUI.DIM)
			v.custom_minimum_size.x = 60
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for step: float in [0.01, 0.1]:
				_weight_button(row, term, step, off)
		FrUI.note(left, _formula_text(), FrUI.GOOD)
	else:
		FrUI.note(left, "Table points per game played. With the usual values (1, ½, 0) that is win percentage.")
		var names := ["Points for a win", "Points for a tie", "Points for a loss"]
		for i in 3:
			FrUI.stepper(left, names[i], _num(float(r.points[i])), func(by: int) -> void:
				r.points[i] = clampf(float(r.points[i]) + 0.5 * float(by), 0.0, 5.0)
				touch(), "points %d" % i, off)

	FrUI.gap(left)
	FrUI.heading(left, "TIEBREAKERS, IN ORDER")
	FrUI.note(left, "Used when teams are level on the ranking above. Each one is tried in turn until the teams are apart.")
	for i in r.tiebreakers.size():
		var tb: Dictionary = r.tiebreakers[i]
		var row := FrUI.hbox(left, 4)
		var on := bool(tb["on"])
		var name := FrUI.label(row, "%d.  %s" % [i + 1, "Overall record" if r.single() and tb["id"] == "conf" else String(LeagueRules.TB_LABELS[tb["id"]])], FrUI.FONT, Color.WHITE if on else FrUI.DIM)
		name.custom_minimum_size.x = 260
		FrUI.button(row, "On" if on else "Off", func() -> void:
			tb["on"] = not on
			touch(), "tb on %s" % tb["id"]).disabled = off
		FrUI.button(row, "Up", _move_tb.bind(i, -1), "tb up %s" % tb["id"]).disabled = off or i == 0
		FrUI.button(row, "Down", _move_tb.bind(i, 1), "tb down %s" % tb["id"]).disabled = off or i == r.tiebreakers.size() - 1
	FrUI.label(left, "%d.  A coin flip" % (r.tiebreakers.size() + 1), FrUI.FONT, FrUI.SOFT)

	var right := FrUI.vbox(cols)
	right.custom_minimum_size.x = 430
	_preview(right)


## The most places that can be kept per conference: together they must fit
## into the smallest shared bracket.
func _most_kept() -> int:
	var most := 16
	for s: Dictionary in fr.rules.scopes():
		var conferences: int = (s["conferences"] as Array).size()
		if conferences > 1:
			most = mini(most, fr.rules.field_size((s["teams"] as Array).size()) / conferences)
	return most


func _largest_scope() -> int:
	var most := 2
	for s: Dictionary in fr.rules.scopes():
		most = maxi(most, (s["teams"] as Array).size())
	return most


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v


func _weight_button(row: Node, term: Dictionary, step: float, off: bool) -> void:
	var text := ("+%s" % _trim(step)) if step > 0.0 else ("−%s" % _trim(-step))
	var b := FrUI.button(row, text, func() -> void:
		term["weight"] = snappedf(clampf(float(term["weight"]) + step, -10.0, 10.0), 0.01)
		touch(), "w %s %s" % [term["stat"], text])
	b.custom_minimum_size.x = 56
	b.disabled = off


static func _trim(v: float) -> String:
	return "%.2f" % v if v < 0.1 else "%.1f" % v


func _formula_text() -> String:
	var parts: Array[String] = []
	for term: Dictionary in fr.rules.formula:
		var w := float(term["weight"])
		if absf(w) > 0.0001:
			parts.append("%.2f × %s" % [w, String(LeagueRules.STAT_LABELS[term["stat"]]).to_lower()])
	return "Score = %s" % ("nothing yet" if parts.is_empty() else "  +  ".join(parts))


func _move_tb(i: int, by: int) -> void:
	var list := fr.rules.tiebreakers
	var j := i + by
	if j < 0 or j >= list.size():
		return
	var t: Dictionary = list[i]
	list[i] = list[j]
	list[j] = t
	touch()


## The playoff field as it would be if the season ended now.
func _preview(parent: Node) -> void:
	var played := false
	for week: Array in fr.schedule:
		for g: Dictionary in week:
			if bool(g["done"]):
				played = true
	FrUI.heading(parent, "IF THE SEASON ENDED TODAY" if played else "SEEDS")
	if not played:
		FrUI.note(parent, "No games have been played, so for now the order is a coin flip.")
	var table := fr.standings()
	var list := FrUI.scroll(parent, 2)
	for s: Dictionary in fr.rules.scopes():
		if fr.rules.scopes().size() > 1:
			FrUI.label(list, String(s["name"]).to_upper(), 14, FrUI.SOFT)
		var seeded := Seeding.detail(table, s["teams"])
		var field: Array[int] = seeded["field"]
		var why: Dictionary = seeded["why"]
		for i in field.size():
			var id := field[i]
			var t := fr.team(id)
			var row := FrUI.hbox(list, 6)
			FrUI.label(row, "%d." % (i + 1), FrUI.FONT, FrUI.GOLD).custom_minimum_size.x = 26
			FrUI.swatch(row, t.primary, Vector2(10, 16))
			var text := "%s  %s" % [t.full_name(), table.record(id)]
			if fr.rules.seed_mode == "formula":
				text += "   score %.3f" % table.score(id)
			text += "   %s" % why.get(id, "")
			FrUI.label(row, text, FrUI.FONT, FrUI.GOLD if id == fr.user_team else Color.WHITE)
		FrUI.gap(list, 6)
