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
	FrUI.button(tools, "Add a conference", func() -> void:
		r.add_conference()
		touch(), "add conf").disabled = off or r.conferences.size() >= 8
	FrUI.button(tools, "Even out the teams", func() -> void:
		r.balance()
		touch(), "balance").disabled = off
	FrUI.button(tools, "Standard layout", func() -> void:
		r.align(fr.team_ids())
		touch(), "standard").disabled = off
	if picked >= 0 and fr.team(picked) != null:
		FrUI.label(tools, "   Moving: %s" % fr.team(picked).full_name(), FrUI.FONT, FrUI.GOLD)

	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	add_child(s)
	var cols := FrUI.hbox(s, 12)
	for ci in r.conferences.size():
		var conf: Dictionary = r.conferences[ci]
		var box := FrUI.panel(cols)
		box.custom_minimum_size.x = 300
		var col := FrUI.vbox(box)
		var head := FrUI.hbox(col)
		_name_box(head, conf, "conference %d" % ci, off)
		var drop := FrUI.button(head, "Remove", func() -> void:
			r.remove_conference(ci)
			touch(), "drop conf %d" % ci)
		drop.disabled = off or r.conferences.size() <= 1
		var divs: Array = conf["divisions"]
		for di in divs.size():
			var d: Dictionary = divs[di]
			var dbox := FrUI.panel(col, Color(1, 1, 1, 0.05), 8)
			var dcol := FrUI.vbox(dbox, 3)
			var dhead := FrUI.hbox(dcol)
			_name_box(dhead, d, "division %d %d" % [ci, di], off)
			var here := FrUI.button(dhead, "Move here", func() -> void:
				r.move_team(picked, ci, di)
				picked = -1
				touch(), "here %d %d" % [ci, di])
			here.disabled = off or picked < 0
			var gone := FrUI.button(dhead, "Remove", func() -> void:
				r.remove_division(ci, di)
				touch(), "drop div %d %d" % [ci, di])
			gone.disabled = off or divs.size() <= 1
			for id: int in d["teams"]:
				var t := fr.team(id)
				if t == null:
					continue
				var row := FrUI.hbox(dcol, 4)
				FrUI.swatch(row, t.primary, Vector2(12, 22))
				FrUI.swatch(row, t.secondary, Vector2(8, 22))
				var b := FrUI.button(row, "%s%s" % [t.full_name(), "   (you)" if id == fr.user_team else ""], _press.bind(id), "team %d" % id)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.disabled = off
				if id == picked:
					b.add_theme_color_override("font_color", FrUI.GOLD)
			if (d["teams"] as Array).is_empty():
				FrUI.label(dcol, "No teams", 13, FrUI.DIM)
		FrUI.button(col, "Add a division", func() -> void:
			r.add_division(ci)
			touch(), "add div %d" % ci).disabled = off or divs.size() >= 8
	FrUI.problems(self, r.problems(fr.team_ids()))


func _name_box(parent: Node, holder: Dictionary, key: String, off: bool) -> void:
	var e := LineEdit.new()
	e.text = holder["name"]
	e.max_length = 20
	e.editable = not off
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.set_meta("key", key)
	e.text_changed.connect(func(text: String) -> void:
		holder["name"] = text.strip_edges() if text.strip_edges() != "" else "?"
		screen.changed_quietly())
	parent.add_child(e)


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
