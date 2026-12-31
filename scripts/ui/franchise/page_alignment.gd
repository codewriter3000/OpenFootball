class_name PageAlignment
extends FrPage
## Conferences, divisions and who is in which. Press a team, then another
## team to swap them, or a division's "Move here" to move it.

var picked := -1                 # the team id waiting to be moved


func build() -> void:
	var off := locked()
	var r := fr.rules
	FrUI.heading(self, "DIVISION ALIGNMENT")
	if off:
		FrUI.note(self, "The alignment is fixed while a season is being played. It can be changed in the preseason.")
	else:
		FrUI.note(self, "Press a team, then press another team to swap the two, or a division's \"Move here\". Division rivals meet most often, and division winners can be given playoff places.")
	var tools := FrUI.hbox(self)
	if r.single() and not off:
		division_count(tools)
	FrUI.button(tools, "Add a conference", func() -> void:
		r.add_conference()
		touch(), "add conf").disabled = off or r.conferences.size() >= LeagueRules.MAX_CONFERENCES
	if not r.single():
		FrUI.button(tools, "Use one conference", func() -> void:
			r.merge_conferences()
			touch(), "one conf").disabled = off
	FrUI.button(tools, "Even out the teams", func() -> void:
		r.balance()
		touch(), "balance").disabled = off
	FrUI.button(tools, "Standard layout", func() -> void:
		r.align(fr.team_ids())
		touch(), "standard").disabled = off
	if picked >= 0 and fr.team(picked) != null:
		FrUI.label(tools, "   Moving: %s" % fr.team(picked).full_name(), FrUI.FONT, FrUI.GOLD)

	if r.single():
		# Only divisions, side by side in as many rows as they need.
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		FrUI.scroll(self).add_child(flow)
		for di in (r.conferences[0]["divisions"] as Array).size():
			_division(flow, 0, di, off)
	else:
		_conferences(off)
	FrUI.points(self, r.problems(fr.team_ids()), FrUI.BAD, 4)


## A column for every conference, its divisions one below the other.
func _conferences(off: bool) -> void:
	var r := fr.rules
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	add_child(s)
	var cols := FrUI.hbox(s, 12)
	for ci in r.conferences.size():
		var conf: Dictionary = r.conferences[ci]
		var col := FrUI.vbox(FrUI.panel(cols))
		var head := FrUI.hbox(col)
		name_box(head, conf, "conference %d" % ci, off)
		FrUI.button(head, "Remove", func() -> void:
			r.remove_conference(ci)
			touch(), "drop conf %d" % ci).disabled = off
		for di in (conf["divisions"] as Array).size():
			_division(col, ci, di, off)
		FrUI.button(col, "Add a division", func() -> void:
			r.add_division(ci)
			touch(), "add div %d" % ci).disabled = off


func _division(parent: Node, ci: int, di: int, off: bool) -> void:
	var r := fr.rules
	var divs: Array = r.conferences[ci]["divisions"]
	var d: Dictionary = divs[di]
	var box := FrUI.panel(parent, Color(Look.RAISED, 0.55), 8)
	# Three to a row, filling it, when there are only divisions.
	box.custom_minimum_size.x = 386 if r.single() else 300
	var col := FrUI.vbox(box, 3)
	var head := FrUI.hbox(col)
	name_box(head, d, "division %d %d" % [ci, di], off)
	FrUI.button(head, "Move here", func() -> void:
		r.move_team(picked, ci, di)
		picked = -1
		touch(), "here %d %d" % [ci, di]).disabled = off or picked < 0
	FrUI.button(head, "Remove", func() -> void:
		r.remove_division(ci, di)
		touch(), "drop div %d %d" % [ci, di]).disabled = off or divs.size() <= 1
	for id: int in d["teams"]:
		var t := fr.team(id)
		if t == null:
			continue
		var row := FrUI.hbox(col, 4)
		FrUI.swatch(row, t.primary, Vector2(12, 22))
		FrUI.swatch(row, t.secondary, Vector2(8, 22))
		var b := FrUI.button(row, "%s%s" % [t.full_name(), "   (you)" if id == fr.user_team else ""], _press.bind(id), "team %d" % id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = off
		if id == picked:
			b.add_theme_color_override("font_color", FrUI.GOLD)
	if (d["teams"] as Array).is_empty():
		FrUI.label(col, "No teams", 13, FrUI.DIM)


func _press(id: int) -> void:
	if picked < 0:
		picked = id
		rebuild()
	elif picked == id:
		picked = -1
		rebuild()
	else:
		fr.rules.swap_teams(picked, id)
		picked = -1
		touch()
