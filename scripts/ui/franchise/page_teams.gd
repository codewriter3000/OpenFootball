class_name PageTeams
extends FrPage
## League setup: how many teams, and for each its location, name,
## abbreviation and two colours. The preview shows the uniforms those colours
## make. One team is yours.

var sel := 0
var _buttons: Array[Button] = []
var _preview: UniformPreview
var _problems: VBoxContainer
var _pick_a: ColorPickerButton
var _pick_b: ColorPickerButton


func build() -> void:
	_buttons.clear()
	sel = clampi(sel, 0, fr.teams.size() - 1)
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var left := FrUI.vbox(cols)
	left.custom_minimum_size.x = 400
	var name_row := FrUI.hbox(left)
	FrUI.label(name_row, "League name").custom_minimum_size.x = 110
	var league := LineEdit.new()
	league.text = fr.name
	league.max_length = 28
	league.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	league.set_meta("key", "league name")
	league.text_changed.connect(func(text: String) -> void:
		fr.name = text.strip_edges() if text.strip_edges() != "" else "League"
		screen.changed_quietly())
	name_row.add_child(league)
	FrUI.stepper(left, "Teams", str(fr.teams.size()), _count, "teams", false, 110.0)
	FrUI.note(left, "Changing the number of teams lays the divisions out afresh.")
	var list := FrUI.scroll(left, 3)
	for i in fr.teams.size():
		var t := fr.teams[i]
		var row := FrUI.hbox(list, 4)
		FrUI.swatch(row, t.primary, Vector2(12, 24)).set_meta("swatch", "a%d" % i)
		FrUI.swatch(row, t.secondary, Vector2(8, 24)).set_meta("swatch", "b%d" % i)
		var b := FrUI.button(row, _row_text(t), _select.bind(i), "team %d" % t.id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == sel:
			b.add_theme_color_override("font_color", FrUI.GOLD)
		_buttons.append(b)

	var right := FrUI.vbox(cols)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var team := fr.teams[sel]
	FrUI.heading(right, "TEAM %d OF %d" % [sel + 1, fr.teams.size()])
	var top := FrUI.hbox(right, 14)
	var fields := FrUI.vbox(top)
	_field(fields, "Location", team.city, 24, func(text: String) -> void:
		fr.teams[sel].city = text.strip_edges()
		_edited())
	_field(fields, "Name", team.nickname, 24, func(text: String) -> void:
		fr.teams[sel].nickname = text.strip_edges()
		_edited())
	_field(fields, "Abbreviation", team.abbr, 4, func(text: String) -> void:
		fr.teams[sel].abbr = text.strip_edges().to_upper()
		_edited())
	_pick_a = _colour(fields, "Primary", team.primary, true)
	_pick_b = _colour(fields, "Secondary", team.secondary, false)
	FrUI.button(fields, "Another ready-made team", _random, "random")
	if team.id == fr.user_team:
		FrUI.label(fields, "This is your team.", FrUI.FONT, FrUI.GOLD)
	else:
		FrUI.button(fields, "Make this my team", _mine, "mine")
	_preview = UniformPreview.new()
	_preview.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_preview)
	_preview.show_colours(team.primary, team.secondary)
	FrUI.note(right, "Every team wears the same pattern in its own two colours. Left and middle: at home, front and back. Right: away, in white.")
	_problems = FrUI.scroll(right, 2)
	_show_problems()


func _row_text(t: FranchiseTeam) -> String:
	return "%s   %s%s" % [t.abbr, t.full_name(), "   (you)" if t.id == fr.user_team else ""]


func _field(parent: Node, title: String, value: String, limit: int, on_change: Callable) -> void:
	var row := FrUI.hbox(parent)
	FrUI.label(row, title).custom_minimum_size.x = 110
	var e := LineEdit.new()
	e.text = value
	e.max_length = limit
	e.custom_minimum_size.x = 250
	e.set_meta("key", title)
	e.text_changed.connect(on_change)
	row.add_child(e)


func _colour(parent: Node, title: String, value: Color, primary: bool) -> ColorPickerButton:
	var row := FrUI.hbox(parent)
	FrUI.label(row, title).custom_minimum_size.x = 110
	var pick := ColorPickerButton.new()
	pick.color = value
	pick.edit_alpha = false
	pick.custom_minimum_size = Vector2(84, 32)
	pick.set_meta("key", title)
	pick.color_changed.connect(func(c: Color) -> void: _set_colour(primary, c))
	row.add_child(pick)
	FrUI.button(row, "Previous", _swatch.bind(primary, -1), title + " prev")
	FrUI.button(row, "Next", _swatch.bind(primary, 1), title + " next")
	return pick


func _set_colour(primary: bool, c: Color) -> void:
	c.a = 1.0
	if primary:
		fr.teams[sel].primary = c
	else:
		fr.teams[sel].secondary = c
	_edited()


## Steps to the next ready-made colour, starting from the nearest one.
func _swatch(primary: bool, by: int) -> void:
	var now := fr.teams[sel].primary if primary else fr.teams[sel].secondary
	var nearest := 0
	var best := 99.0
	for i in TeamNames.SWATCHES.size():
		var d := Uniform.distance(now, Color.html(TeamNames.SWATCHES[i]))
		if d < best:
			best = d
			nearest = i
	var c := Color.html(TeamNames.SWATCHES[posmod(nearest + by, TeamNames.SWATCHES.size())])
	(_pick_a if primary else _pick_b).color = c
	_set_colour(primary, c)


## Something about the selected team changed: update what shows it without
## rebuilding the page (that would take the cursor out of a text box).
func _edited() -> void:
	var t := fr.teams[sel]
	_buttons[sel].text = _row_text(t)
	for c: Node in find_children("*", "ColorRect", true, false):
		if c.get_meta("swatch", "") == "a%d" % sel:
			(c as ColorRect).color = t.primary
		elif c.get_meta("swatch", "") == "b%d" % sel:
			(c as ColorRect).color = t.secondary
	_preview.show_colours(t.primary, t.secondary)
	_show_problems()
	screen.changed_quietly()


func _show_problems() -> void:
	for c: Node in _problems.get_children():
		_problems.remove_child(c)
		c.queue_free()
	FrUI.problems(_problems, fr.team_problems())
	for line: String in fr.colour_clashes(fr.teams[sel].id):
		FrUI.note(_problems, "•  %s The visitors change kit when the jerseys would be hard to tell apart." % line, FrUI.GOLD)


func _select(i: int) -> void:
	sel = i
	rebuild()


func _count(by: int) -> void:
	fr.set_team_count(fr.teams.size() + by)
	touch()


func _random() -> void:
	var t := fr.teams[sel]
	var at := 0
	for i in TeamNames.POOL.size():
		if String(TeamNames.POOL[i][1]) == t.nickname:
			at = i + 1
	TeamNames.apply(t, TeamNames.unused(fr.teams, at))
	touch()


func _mine() -> void:
	fr.set_user(fr.teams[sel].id)
	touch()
