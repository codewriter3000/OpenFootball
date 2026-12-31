class_name PageBracket
extends FrPage
## The shape of the playoffs: one bracket, one per conference or brackets
## that conferences share; how many teams; fixed or reseeded; what happens to
## an odd team out; who is at home; and the first-round pairings, which can
## be rearranged by hand.

var picked := -1                 # a slot in the first-round layout waiting to be swapped


func build() -> void:
	var off := locked()
	var r := fr.rules
	FrUI.heading(self, "PLAYOFF BRACKET")
	if off:
		FrUI.note(self, "The bracket is fixed while a season is being played. It can be changed in the preseason.")
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.scroll(cols)
	left.get_parent().custom_minimum_size.x = 560
	(left.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	var can_split := r.conferences.size() > 1
	var kinds: Array[String] = ["league"]
	if can_split:
		kinds.append("conference")
	if r.conferences.size() > 2:
		kinds.append("groups")
	var kind := r.scope if r.scope in kinds else "league"
	var kind_text := {
		"league": "one for the whole league",
		"conference": "one per conference, then a championship",
		"groups": "shared by conferences as set below, then a championship",
	}
	if can_split:
		FrUI.choice(left, "Brackets", kind_text[kind], func() -> void:
			r.scope = kinds[(kinds.find(kind) + 1) % kinds.size()]
			picked = -1
			touch(), "scope", off)
	if kind == "groups":
		var groups := r.scopes()
		for ci in r.conferences.size():
			var at := 0
			for gi in groups.size():
				if (groups[gi]["conferences"] as Array).has(ci):
					at = gi
			var partners: Array[String] = []
			for other: int in groups[at]["conferences"]:
				if other != ci:
					partners.append(String(r.conferences[other]["name"]))
			FrUI.choice(left, "    %s plays in" % r.conferences[ci]["name"],
				"bracket %s  (%s)" % [char(65 + at), "with " + " and ".join(partners) if not partners.is_empty() else "on its own"], func() -> void:
					r.next_bracket(ci)
					picked = -1
					touch(), "bracket of %d" % ci, off)
		if groups.size() == 1:
			FrUI.note(left, "Every conference is in the same bracket, which is the same as one for the whole league.")
	var many := r.scopes().size() > 1
	FrUI.stepper(left, "Teams in %s" % ("each bracket" if many else "the bracket"), str(r.playoff_teams), func(by: int) -> void:
		var most := 2
		for s: Dictionary in r.scopes():
			most = maxi(most, (s["teams"] as Array).size())
		r.playoff_teams = clampi(r.playoff_teams + by, 2, most)
		picked = -1
		touch(), "playoff teams", off, 240.0)
	FrUI.choice(left, "After each round", "reseed: the best seed left plays the worst" if r.reseed else "fixed: winners follow the bracket", func() -> void:
		r.reseed = not r.reseed
		touch(), "reseed", off)
	FrUI.choice(left, "An odd team out", "is joined by the best loser (the rescue)" if r.rescue else "gets a bye", func() -> void:
		r.rescue = not r.rescue
		picked = -1
		touch(), "rescue", off)
	if r.rescue:
		FrUI.choice(left, "    The best loser is", "the one who scored the most points" if r.rescue_by == "points" else "the one beaten by the fewest points", func() -> void:
			r.rescue_by = "margin" if r.rescue_by == "points" else "points"
			touch(), "rescue by", off)
		FrUI.note(left, "The bracket is not filled up with byes; only an odd number of teams gives the top seed a first round off. When a round leaves an odd number of teams, the loser of that round who played the best game comes back as the lowest seed, and the next round is drawn best seed against worst. %sA team can be rescued once." % (
			"The same goes for the championship: if an odd number of brackets send a winner, the best of the beaten finalists joins them. " if many else ""))
	FrUI.choice(left, "Home team", "the higher seed" if r.host == "seed" else "the team with the better record", func() -> void:
		r.host = "record" if r.host == "seed" else "seed"
		touch(), "host", off)

	FrUI.gap(left)
	FrUI.heading(left, "FIRST ROUND")
	var field := r.field_size(_scope_size())
	var layout := r.layout(field)
	if not off:
		FrUI.note(left, "Press one seed, then another, to swap their places. A seed drawn against a bye goes straight through.")
	for g in layout.size() / 2:
		var row := FrUI.hbox(left, 6)
		FrUI.label(row, "Game %d" % (g + 1)).custom_minimum_size.x = 70
		_slot(row, layout, g * 2, field, off)
		FrUI.label(row, "v", FrUI.FONT, FrUI.SOFT)
		_slot(row, layout, g * 2 + 1, field, off)
	if layout.size() > 2:
		var first_games := layout.size() / 2
		if r.reseed:
			FrUI.note(left, "Then the teams left are put back in seed order each round, best against worst.")
		elif r.rescue and first_games % 2 == 1:
			FrUI.note(left, "Then the %d winners and the rescued team are drawn by seed, best against worst." % first_games)
		else:
			var parts: Array[String] = []
			for g in range(0, layout.size() / 2, 2):
				parts.append("winner of game %d v winner of game %d" % [g + 1, g + 2])
			FrUI.note(left, "Then: %s, and so on." % "; ".join(parts))
	var standard := FrUI.button(left, "Back to the usual pairings", func() -> void:
		r.slots = []
		picked = -1
		touch(), "standard")
	standard.disabled = off or r.slots.is_empty()

	var right := ScrollContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var views := FrUI.vbox(right, 14)
	var real := fr.playoffs != null and fr.phase in [Franchise.Phase.PLAYOFFS, Franchise.Phase.OFFSEASON]
	FrUI.heading(views, "THIS SEASON'S PLAYOFFS" if real else "AS THINGS STAND")
	var po := fr.playoffs if real else Playoffs.start(fr.standings())
	add_views(views, po, fr)


## One BracketView per bracket of `po`.
static func add_views(parent: Node, po: Playoffs, f: Franchise) -> void:
	var by_id := {}
	for t: FranchiseTeam in f.teams:
		by_id[t.id] = t
	for b: Bracket in po.all():
		var v := BracketView.new()
		parent.add_child(v)
		v.show_bracket(b, by_id, f.user_team)
	if po.rescue != "":
		FrUI.note(parent, "R: lost in the round before and was rescued.")


func _scope_size() -> int:
	var most := 2
	for s: Dictionary in fr.rules.scopes():
		most = maxi(most, (s["teams"] as Array).size())
	return most


func _slot(row: Node, layout: Array, index: int, field: int, off: bool) -> void:
	var seed_number := int(layout[index])
	var text := "Seed %d" % seed_number if seed_number <= field else "Bye"
	var b := FrUI.button(row, text, _press.bind(index, field), "slot %d" % index)
	b.custom_minimum_size.x = 100
	b.disabled = off
	if index == picked:
		b.add_theme_color_override("font_color", FrUI.GOLD)


func _press(index: int, field: int) -> void:
	if picked < 0:
		picked = index
		rebuild()
		return
	if picked != index:
		var layout := fr.rules.layout(field)
		var t: int = layout[picked]
		layout[picked] = layout[index]
		layout[index] = t
		fr.rules.slots = layout
	picked = -1
	touch()
