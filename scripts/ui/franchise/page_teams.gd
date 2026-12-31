class_name PageTeams
extends FrPage
## League setup: how many teams, and for each its location, name,
## abbreviation and two colours. The preview shows the uniforms those colours
## make. One team is yours. The list can be searched and filtered, and the
## right side switches between the team and the conferences and divisions.

var sel := 0
var query := ""                  # what the names in the list must contain
var in_conf := -1                # the conference listed, -1 for all of them
var in_div := -1                 # the division of it listed, -1 for all
var arranging := false           # showing the conferences, not the team
var _buttons: Array[Button] = []
var _rows: Array[Control] = []
var _conf_pick: OptionButton
var _div_pick: OptionButton
var _found: Label
var _right: VBoxContainer
var _places: VBoxContainer       # the list of conferences
var _teams: VBoxContainer        # the list of teams
var _preview: UniformPreview
var _problems: VBoxContainer
var _pick_a: ColorPickerButton
var _pick_b: ColorPickerButton


func build() -> void:
	_buttons.clear()
	_rows.clear()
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
	FrUI.number_stepper(left, "Teams", fr.teams.size(), LeagueRules.MIN_TEAMS, LeagueRules.MAX_TEAMS, _count, "teams", 110.0)
	FrUI.note(left, "From %d to %d. Conferences and divisions you have changed are kept; the standard layout is drawn afresh." % [LeagueRules.MIN_TEAMS, LeagueRules.MAX_TEAMS])
	var find := FrUI.hbox(left)
	FrUI.label(find, "Find").custom_minimum_size.x = 110
	var search := LineEdit.new()
	search.text = query
	search.placeholder_text = "Name or abbreviation"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.set_meta("key", "search")
	search.text_changed.connect(func(text: String) -> void:
		query = text
		_filter())
	search.text_submitted.connect(func(_text: String) -> void: _select_first())
	find.add_child(search)
	var show := FrUI.hbox(left)
	FrUI.label(show, "Show").custom_minimum_size.x = 50
	_conf_pick = FrUI.pick(show, [], -1, func(i: int) -> void: _show_only(i - 1, -1), "filter conference")
	_div_pick = FrUI.pick(show, [], -1, func(i: int) -> void: _show_only(in_conf, i - 1), "filter division")
	var count := FrUI.hbox(left)
	_found = FrUI.label(count, "", 14, FrUI.SOFT)
	_found.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.button(count, "Show all", func() -> void:
		query = ""
		search.text = ""
		_show_only(-1, -1), "show all")
	var list := FrUI.scroll(left, 3)
	_keep_place(_teams, list)
	_teams = list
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
		_rows.append(row)

	_right = FrUI.vbox(cols)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_right()
	_show_only(in_conf, in_div)


func _build_right() -> void:
	var was: Variant = _places
	_places = null
	for c: Node in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	var head := FrUI.hbox(_right)
	var title := FrUI.heading(head, ("DIVISIONS" if fr.rules.single() else "CONFERENCES AND DIVISIONS") if arranging else "TEAM %d OF %d" % [sel + 1, fr.teams.size()])
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.button(head, "Edit the team" if arranging else ("Divisions" if fr.rules.single() else "Conferences and divisions"), func() -> void:
		arranging = not arranging
		_build_right()
		focus("arrange"), "arrange")
	if arranging:
		_build_alignment(_right)
	else:
		_build_team(_right)
	_keep_place(was, _places)


func _build_team(right: Node) -> void:
	var team := fr.teams[sel]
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
	_place(fields, team)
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


## The conference and the division a team is in, both to be chosen from a list.
func _place(parent: Node, team: FranchiseTeam) -> void:
	var r := fr.rules
	var at := r.where(team.id)
	if at[0] < 0:
		return
	var row := FrUI.hbox(parent)
	FrUI.label(row, "Division").custom_minimum_size.x = 110
	if not r.single():
		FrUI.pick(row, _names(r.conferences), at[0], func(ci: int) -> void:
			# Into the smallest division there.
			var divs: Array = r.conferences[ci]["divisions"]
			var into := 0
			for di in divs.size():
				if (divs[di]["teams"] as Array).size() < (divs[into]["teams"] as Array).size():
					into = di
			if ci != at[0]:
				r.move_team(team.id, ci, into)
				touch(), "team conference")
	FrUI.pick(row, _names(r.conferences[at[0]]["divisions"]), at[1], func(di: int) -> void:
		r.move_team(team.id, at[0], di)
		touch(), "team division")


## Every conference and division: make, name and remove them, list their teams
## on the left, and move the selected team into one.
func _build_alignment(right: Node) -> void:
	var r := fr.rules
	var team := fr.teams[sel]
	FrUI.note(right, "Pick a team on the left, then press \"Move here\" beside a division. \"List\" shows only the teams in it. The teams of a division you remove join the one next to it.")
	var tools := FrUI.hbox(right)
	if r.single():
		division_count(tools)
	FrUI.button(tools, "Add a conference", func() -> void:
		r.add_conference()
		touch(), "add conf").disabled = r.conferences.size() >= LeagueRules.MAX_CONFERENCES
	if not r.single():
		FrUI.button(tools, "Use one conference", func() -> void:
			r.merge_conferences()
			_forget_places(), "one conf")
	FrUI.button(tools, "Even out the teams", func() -> void:
		r.balance()
		touch(), "balance")
	FrUI.button(tools, "Standard layout", func() -> void:
		r.align(fr.team_ids())
		_forget_places(), "standard")
	var here := r.where(team.id)
	if here[0] >= 0:
		FrUI.label(right, "Selected: %s, now in %s" % [team.full_name(), r.place_name(here[0], here[1])], FrUI.FONT, FrUI.GOLD)
	FrUI.points(right, r.problems(fr.team_ids()), FrUI.BAD, 3)
	_places = FrUI.scroll(right, 10)
	for ci in r.conferences.size():
		var conf: Dictionary = r.conferences[ci]
		var col := FrUI.vbox(FrUI.panel(_places), 4)
		if not r.single():
			var head := FrUI.hbox(col)
			name_box(head, conf, "conference %d" % ci, false, _fill_filters)
			_size(head, r.conference_teams(ci).size())
			FrUI.button(head, "List", _show_only.bind(ci, -1), "list %d" % ci)
			FrUI.button(head, "Add a division", func() -> void:
				r.add_division(ci)
				touch(), "add div %d" % ci)
			FrUI.button(head, "Remove", func() -> void:
				r.remove_conference(ci)
				_forget_places(), "drop conf %d" % ci)
		var divs: Array = conf["divisions"]
		for di in divs.size():
			var row := FrUI.hbox(col)
			if not r.single():
				FrUI.label(row, "").custom_minimum_size.x = 16
			name_box(row, divs[di], "division %d %d" % [ci, di], false, _fill_filters)
			_size(row, (divs[di]["teams"] as Array).size())
			FrUI.button(row, "List", _show_only.bind(ci, di), "list %d %d" % [ci, di])
			FrUI.button(row, "Move here", func() -> void:
				r.move_team(team.id, ci, di)
				touch(), "here %d %d" % [ci, di]).disabled = here[0] == ci and here[1] == di
			FrUI.button(row, "Remove", func() -> void:
				r.remove_division(ci, di)
				_forget_places(), "drop div %d %d" % [ci, di]).disabled = divs.size() <= 1


func _size(parent: Node, teams: int) -> void:
	var l := FrUI.label(parent, "%d team%s" % [teams, "" if teams == 1 else "s"], 14, FrUI.SOFT)
	l.custom_minimum_size.x = 84
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Scrolls a list drawn afresh to where the old one was.
func _keep_place(old: Variant, new: VBoxContainer) -> void:
	if not is_instance_valid(old) or new == null:
		return
	var at := (old.get_parent() as ScrollContainer).scroll_vertical
	await get_tree().process_frame
	if at > 0 and is_instance_valid(new) and new.is_inside_tree():
		(new.get_parent() as ScrollContainer).scroll_vertical = at


## Conferences or divisions have gone, so the numbers the filter goes by may
## now mean others.
func _forget_places() -> void:
	in_conf = -1
	in_div = -1
	touch()


func _names(holders: Array) -> Array:
	return holders.map(func(h: Dictionary) -> String: return h["name"])


# ----------------------------------------------------------- finding a team

## Lists only the teams of a conference, or of one division of it. A league of
## one conference has only divisions to choose from, and `in_conf` stays -1.
func _show_only(ci: int, di: int) -> void:
	var confs := fr.rules.conferences
	in_conf = ci if ci < confs.size() and not fr.rules.single() else -1
	in_div = di if di < _listed_divisions().size() else -1
	_fill_filters()
	_filter()


## The divisions that the second filter chooses from.
func _listed_divisions() -> Array:
	if in_conf < 0 and not fr.rules.single():
		return []
	return fr.rules.conferences[maxi(in_conf, 0)]["divisions"]


func _fill_filters() -> void:
	var confs := fr.rules.conferences
	_conf_pick.clear()
	for text: String in ["All conferences"] + _names(confs):
		_conf_pick.add_item(text)
	_conf_pick.select(in_conf + 1)
	_conf_pick.visible = not fr.rules.single()
	_div_pick.clear()
	for text: String in ["All divisions"] + _names(_listed_divisions()):
		_div_pick.add_item(text)
	_div_pick.select(in_div + 1)
	_div_pick.disabled = _listed_divisions().is_empty()


## Hides the rows that do not match. Every word typed must be somewhere in the
## team's name or abbreviation.
func _filter() -> void:
	var words := query.to_lower().split(" ", false)
	var at := fr.rules.places()
	var n := 0
	for i in mini(_rows.size(), fr.teams.size()):
		var t := fr.teams[i]
		var here: Array = at.get(t.id, [-1, -1])
		var fits: bool = (in_conf < 0 or here[0] == in_conf) and (in_div < 0 or here[1] == in_div)
		var text := ("%s %s" % [t.abbr, t.full_name()]).to_lower()
		for word: String in words:
			fits = fits and text.contains(word)
		_rows[i].visible = fits
		n += int(fits)
	_found.text = "No team matches" if n == 0 else "%d of %d teams" % [n, _rows.size()]


func _select_first() -> void:
	for i in _rows.size():
		if _rows[i].visible:
			_select(i)
			focus("team %d" % fr.teams[i].id)
			return


## Opens on the team being edited, or the first one listed when that one is
## filtered out. The first thing on the page is a box to type in, and the keys
## that change page would go into that.
func focus(key: String = "") -> void:
	if key != "":
		for c: Node in find_children("*", "Control", true, false):
			if String(c.get_meta("key", "")) == key and (c as Control).is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
				super.focus(key)
				return
	var at := sel
	if not _rows[sel].visible:
		at = _rows.find_custom(func(row: Control) -> bool: return row.visible)
	super.focus("team %d" % fr.teams[at].id if at >= 0 else "show all")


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


## Only the right side is drawn afresh: the list can be a thousand rows long.
func _select(i: int) -> void:
	if _rows.size() != fr.teams.size():
		# The number of teams has just changed under this list.
		sel = mini(i, fr.teams.size() - 1)
		touch()
		return
	_buttons[sel].remove_theme_color_override("font_color")
	sel = i
	_buttons[sel].add_theme_color_override("font_color", FrUI.GOLD)
	_build_right()


func _count(n: int) -> void:
	fr.set_team_count(n)
	sel = mini(sel, fr.teams.size() - 1)
	# A click elsewhere takes the cursor out of the box as the button goes down.
	# Drawing the page afresh then would lose the click, so that waits for the
	# button to come up.
	var drawn := _right
	while Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
		if not is_instance_valid(drawn) or not drawn.is_inside_tree():
			return                   # the click has seen to it
	touch()


func _random() -> void:
	var t := fr.teams[sel]
	var at := TeamNames.index_of(t.city, t.nickname) + 1
	TeamNames.apply(t, TeamNames.unused(fr.teams, at))
	touch()


func _mine() -> void:
	fr.set_user(fr.teams[sel].id)
	touch()
