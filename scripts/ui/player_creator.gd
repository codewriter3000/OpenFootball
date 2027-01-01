class_name PlayerCreator
extends Control
## Making a man: who he is, what he can do, how he is built, what he looks like
## and how he carries himself. He stands at the right as he is being made. The
## men made here are kept as YAML files, and those with a team play for it.
## From a franchise's roster the same screen changes one of its players.

signal exit_requested
signal kept(p: PlayerData)       # a franchise player, changed

const RATING_SAYS := {
	"speed": "How fast he runs flat out", "accel": "How soon he is at full speed", "agility": "How well he changes direction",
	"strength": "Pushing, and not being pushed", "awareness": "How well he reads what is going on", "throw_power": "How hard and how far he throws",
	"throw_acc": "How near to the target he throws", "catching": "Holding on to the ball", "break_tackle": "Running through men who try to bring him down",
	"tackle": "Bringing a man down once he is there", "man_coverage": "Staying with one receiver", "pass_block": "Keeping rushers off the passer",
	"run_block": "Moving men out of the runner's way", "pass_rush": "Getting to the passer", "kick_power": "How far he kicks", "kick_acc": "How straight he kicks",
	"zone_coverage": "Reading routes and throws from a zone", "route_running": "How sharply he comes out of a cut",
	"footwork": "Linemen: getting their feet where the rush is won", "block_shed": "Getting off a block to make the play",
	"power_move": "Rushing the passer through his blocker", "finesse_move": "Rushing the passer around his blocker",
	"hit_power": "How hard he hits when he gets there", "pursuit": "The angle he takes to a man with the ball",
	"play_recognition": "How soon he sees what the play is", "press": "Jamming a receiver at the line", "ball_skills": "Playing the ball in the air",
}
const RATING_NAMES := {"accel": "Acceleration", "throw_acc": "Throwing accuracy", "throw_power": "Throwing power", "kick_acc": "Kicking accuracy", "kick_power": "Kicking power"}
const WHERE := {
	"QB": "Quarterback", "RB": "Running back", "FB": "Fullback", "WR": "Receiver", "TE": "Tight end", "OT": "Tackle", "OG": "Guard", "C": "Center",
	"DE": "Defensive end", "DT": "Defensive tackle", "LB": "Linebacker", "CB": "Cornerback", "S": "Safety", "K": "Kicker",
}

var entry: PlayerFile.Entry
var preview: PlayerPreview
var for_franchise := false       # it was opened from a franchise, and goes back there
var page := "who"                # the section that is up
var rows: Array[CreatorRow] = []

var _was := ""                   # him as he was last kept
var _at := ""                    # his file, "" when he has none yet
var _editing: PlayerData         # the franchise player being changed, if any
var _editing_team: TeamData
var _taken := []                 # the numbers his teammates wear
var _teams: Array[TeamData] = []
var _rng := RandomNumberGenerator.new()

var _main: Control
var _brand: Control
var _bar: HBoxContainer
var _status: Label
var _sections := {}              # id -> its button
var _list: VBoxContainer
var _scroll: ScrollContainer
var _hint: Label
var _who: Label
var _what: Label
var _tools: HBoxContainer
var _from_life: HBoxContainer    # the two ways of taking a face from somebody
var _prompts: PromptBar
var _ask: Control
var _ask_back := Callable()
var _return_to: Control
var _files: FileDialog
var _face: FaceScan              # making a face from a camera or a picture


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	_teams = Teams.both(dice)
	for t in _teams:
		Uniform.dress(t, Uniform.HOME)
	add_child(Look.backdrop("bowl", false))
	_main = Control.new()
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	_brand = MenuShell.brand("PLAYER CREATOR")
	_main.add_child(_brand)
	_bar = HBoxContainer.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.offset_right = -MenuShell.EDGE
	_bar.offset_top = 42
	_bar.offset_bottom = 78
	_bar.add_theme_constant_override("separation", 8)
	_main.add_child(_bar)
	_status = Look.label("", 15, Look.SOFT)
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_left = MenuShell.EDGE
	_status.offset_right = -MenuShell.EDGE
	_status.offset_top = 94
	_status.clip_text = true
	_main.add_child(_status)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = MenuShell.EDGE
	body.offset_right = -MenuShell.EDGE
	body.offset_top = 122
	body.offset_bottom = -MenuShell.FOOT - 12
	body.add_theme_constant_override("separation", 14)
	_main.add_child(body)

	var left := _panel(body, 8)
	(left.get_parent() as Control).custom_minimum_size.x = 186
	var names := _scroller(left)
	names.add_theme_constant_override("separation", 1)
	var all := {"who": "Who he is", "ratings": "Ratings"}
	all.merge(PlayerLook.GROUPS)
	for id: String in all:
		var b := _button(names, all[id], _go_in.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 30
		b.add_theme_font_size_override("font_size", 15)
		b.focus_entered.connect(show_page.bind(id))
		_sections[id] = b

	var mid := _panel(body, 10)
	(mid.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(mid.get_parent() as Control).size_flags_stretch_ratio = 1.25
	_from_life = HBoxContainer.new()
	_from_life.add_theme_constant_override("separation", 8)
	mid.add_child(_from_life)
	var says := Look.label("Make him look like somebody", 16, Look.WHITE)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_from_life.add_child(says)
	if FaceScan.can_scan():
		_life_button("Scan a face", "Scan somebody's face with a camera", true)
	if FaceScan.can_read():
		_life_button("Face from a picture", "Choose a picture of somebody, or drop one on the window", false)
	_from_life.visible = _from_life.get_child_count() > 1
	# Left and right stay between the two: the rows below are wide enough that
	# the cursor would otherwise drop into them.
	for i in range(1, _from_life.get_child_count()):
		var b := _from_life.get_child(i) as Control
		var other := b.get_path_to(_from_life.get_child(-i))
		b.focus_neighbor_left = other
		b.focus_neighbor_right = other
	_list = _scroller(mid)
	_scroll = _list.get_parent()
	_hint = Look.label("", 14, Look.SOFT)
	_hint.custom_minimum_size.y = 22
	_hint.clip_text = true
	mid.add_child(_hint)

	var right := _panel(body, 10)
	(right.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview = PlayerPreview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.pointed.connect(_go_in)
	preview.tooltip_text = "Drag to turn him, and click a part of him to change it"
	right.add_child(preview)
	_who = Look.label("", 20, Look.WHITE, Look.heavy)
	_who.clip_text = true
	right.add_child(_who)
	_what = Look.label("", 14, Look.SOFT)
	_what.clip_text = true
	right.add_child(_what)
	_tools = HBoxContainer.new()
	_tools.add_theme_constant_override("separation", 6)
	right.add_child(_tools)
	for b: Array in [["Helmet", _swap_helmet], ["Face", _look_at.bind("face")], ["Body", _look_at.bind("body")], ["Celebrate", func() -> void: preview.celebrate()]]:
		_button(_tools, b[0], b[1]).add_theme_font_size_override("font_size", 14)

	var foot := Control.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -MenuShell.FOOT
	add_child(foot)
	_prompts = MenuShell.fill_foot(foot, "")
	get_window().files_dropped.connect(_dropped)


# ------------------------------------------------------------ opening him ---

## The creator by itself, with a new man in it unless one is being made already.
func open() -> void:
	if _editing != null or entry == null:
		_editing = null
		_start(_new_man(), "")
	_fill_bar()
	for_franchise = false
	_said("%d on file. Men with a team play for it in Play Now." % PlayerFile.files().size())
	_go_in("who")


## The same for a player who is on a franchise's roster.
func edit(p: PlayerData, team: TeamData, taken: Array = []) -> void:
	_taken = taken
	_editing = p
	_editing_team = team
	for_franchise = true
	_start(PlayerFile.entry_of(p), "")
	_fill_bar()
	_said("Changing %s. Nothing is kept until you say so." % p.full_name)
	_go_in("who")


func _start(e: PlayerFile.Entry, at: String) -> void:
	entry = e
	_at = at
	_was = PlayerFile.to_yaml(e)
	page = page if _sections.has(page) else "who"
	_show_rows()
	_refresh()


func _new_man(pos: String = "") -> PlayerFile.Entry:
	if pos == "":
		pos = PlayerFile.POSITIONS[_rng.randi() % PlayerFile.POSITIONS.size()]
	var role := PlayerFile.role_for(pos)
	var p := Teams.make_player(role, _rng)
	p.pos = pos
	p.age = _rng.randi_range(21, 33)
	p.look = PlayerLook.random(_rng, pos, p.number, -1, p.age)
	p.skin = PlayerFile.tone(p.look.colour("skin_colour"))
	Ratings.refresh(p)
	p.potential = clampi(p.ovr + _rng.randi_range(0, 8), 1, 99)
	return PlayerFile.entry_of(p, "none", role)


func changed() -> bool:
	return entry != null and PlayerFile.to_yaml(entry) != _was


func _team() -> TeamData:
	if _editing != null and _editing_team != null:
		return _editing_team
	for t in _teams:
		if t.abbr == entry.team:
			return t
	return _teams[0]


func _fill_bar() -> void:
	for b in _bar.get_children():
		_bar.remove_child(b)
		b.queue_free()
	var all: Array = [["New", new_man], ["Open", open_shelf], ["Save", save]] if _editing == null else [["Keep changes", save]]
	all += [["Import", import_file], ["Export", export_file], ["Randomise", randomise], ["Reset", reset]]
	if _editing == null:
		all.append(["Folder", _open_folder])
	all.append(["Back", leave])
	for b: Array in all:
		_button(_bar, b[0], b[1])
	var first := _bar.get_child(0) as Control
	var last := _bar.get_child(-1) as Control
	first.focus_neighbor_left = first.get_path_to(last)
	last.focus_neighbor_right = last.get_path_to(first)
	_prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Back"], ["across", "Change"], ["west", "Reset one"], ["bumpers", "Section"], ["north", "Save" if _editing == null else "Keep changes"]]


# --------------------------------------------------------------- the rows ---

func show_page(id: String) -> void:
	if page == id and not rows.is_empty():
		return
	page = id
	_show_rows()


func _go_in(id: String) -> void:
	show_page(id)
	if not rows.is_empty():
		MenuShell.focus_soon(rows[0])


func _show_rows() -> void:
	for r in rows:
		_list.remove_child(r)
		r.queue_free()
	rows.clear()
	_scroll.scroll_vertical = 0
	for id: String in _sections:
		var b: Button = _sections[id]
		for state: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(state, Look.button_box(Look.CRIMSON_DEEP, Look.CRIMSON_EDGE) if id == page else Look.button_box(Color(Look.RAISED, 0.5), Color(Look.LINE, 0.3)))
	match page:
		"who":
			_who_rows()
		"ratings":
			for key: String in PlayerData.RATINGS:
				var r := _row("dial", key, RATING_NAMES.get(key, key.capitalize()), RATING_SAYS.get(key, ""), entry.player.get(key), _set_rating.bind(key))
				r.low = PlayerFile.RATING[0]
				r.high = PlayerFile.RATING[1]
		_:
			for id in PlayerLook.ids(page):
				_look_row(id)
				if id == "weight":
					_bmi_row()
	preview.look_at_part("body" if page in ["who", "ratings"] else page)
	preview.wear_helmet(page == "gear")


func _row(kind: String, id: String, title: String, says: String, value: Variant, then: Callable) -> CreatorRow:
	var r := CreatorRow.new()
	r.kind = kind
	r.id = id
	r.title = title
	r.says = says
	r.value = value
	r.moved.connect(then)
	r.refused.connect(func(why: String) -> void: _said(why, true))
	r.focus_entered.connect(func() -> void: _hint.text = says)
	_list.add_child(r)
	rows.append(r)
	return r


func _who_rows() -> void:
	var p := entry.player
	var called := _row("text", "name", "Name", "Enter types it; left and right draw another", p.full_name, func(v: String) -> void:
		var name_now := PlayerFile.clean(v)
		if name_now == "":
			_said("He needs a name.", true)
		else:
			p.full_name = name_now
		_touched())
	called.longest = PlayerFile.LONGEST_NAME
	called.draws_name = func() -> String:
		return "%s %s" % [PlayerGen.FIRST[_rng.randi() % PlayerGen.FIRST.size()], PlayerGen.LAST[_rng.randi() % PlayerGen.LAST.size()]]
	var number := _row("dial", "number", "Number", "The number on his shirt", p.number, func(v: float) -> void:
		p.number = roundi(v)
		_touched())
	number.high = 99
	if _editing == null:
		var pos := _row("choice", "position", "Position", "What he plays", p.pos, func(v: String) -> void:
			p.pos = v
			entry.role = PlayerFile.role_for(v)
			_touched()
			_place_row())
		pos.options = PlayerFile.POSITIONS
		pos.labels = PlayerFile.POSITIONS.map(func(k: String) -> String: return WHERE.get(k, k))
	var age := _row("dial", "age", "Age", "How old he is, which his face shows only if you make it", p.age, func(v: float) -> void:
		p.age = roundi(v)
		_touched())
	age.low = PlayerFile.AGES[0]
	age.high = PlayerFile.AGES[1]
	var best := _row("dial", "potential", "Potential", "The overall he can grow into in a franchise", p.potential, func(v: float) -> void:
		p.potential = roundi(v)
		_touched())
	best.low = PlayerFile.RATING[0]
	best.high = PlayerFile.RATING[1]
	if _editing != null:
		return
	var team := _row("choice", "team", "Plays for", "The team he joins in Play Now, once he is saved", entry.team, func(v: String) -> void:
		entry.team = v
		_touched())
	team.options = PlayerFile.TEAMS
	team.labels = ["No team"] + _teams.map(func(t: TeamData) -> String: return "%s %s" % [t.city, t.nickname])
	_row("choice", "role", "Place in the line-up", "Whose place he takes there", entry.role, func(v: String) -> void:
		entry.role = v
		_touched())
	_place_row()


func _place_row() -> void:
	for r in rows:
		if r.id == "role":
			r.options = PlayerFile.ROLES.keys().filter(func(k: String) -> bool: return PlayerFile.ROLES[k] == entry.player.pos)
			r.take(entry.role)


func _look_row(id: String) -> void:
	var known := PlayerLook.entry(id)
	var item: Array = known[1]
	var l := entry.player.look
	match known[0]:
		"dial":
			var r := _row("dial", id, item[2], item[6], l.dial(id), func(v: float) -> void: _set_look(id, roundi(v)))
			r.low = item[3]
			r.high = item[4]
			r.usual = float(item[5])
			r.by = 5.0 if r.high - r.low >= 100.0 and id != "weight" else 1.0
			r.read_value = func(said: String) -> float: return PlayerFile.measure(id, said)
			if id == "height":
				r.show_value = func(v: Variant) -> String: return PlayerLook.height_text(roundi(v))
			elif id == "weight":
				r.show_value = func(v: Variant) -> String: return "%d lb" % roundi(v)
				r.usual = null
		"choice":
			var r := _row("choice", id, item[2], item[4], l.choice(id), func(v: String) -> void: _set_look(id, v))
			r.options = item[3]
			r.usual = item[3][0]
		"colour":
			var r := _row("colour", id, item[2], item[4] + ". Enter types one of your own", l.colour(id).to_html(false), func(v: String) -> void: _set_look(id, v))
			r.options = _swatches(id)


func _bmi_row() -> void:
	var r := _row("dial", "bmi", "BMI", "His weight for his height. Moving it changes his weight", snappedf(entry.player.look.bmi(), 0.1), func(v: float) -> void:
		entry.player.look.set_bmi(v)
		_touched())
	r.low = PlayerLook.LIGHTEST_BMI
	r.high = PlayerLook.HEAVIEST_BMI
	r.by = 0.5
	r.fine = 0.1
	r.show_value = func(v: Variant) -> String: return "%.1f" % v


static func _swatches(id: String) -> Array:
	match id:
		"skin_colour":
			return PlayerLook.SKINS
		"eye_colour":
			return PlayerLook.IRISES
		"lip_colour":
			return PlayerLook.LIPS
		"ink_colour":
			return PlayerLook.INKS
		"mask_colour":
			return PlayerLook.MASKS
	return PlayerLook.HAIRS


func _set_rating(v: float, key: String) -> void:
	entry.player.set(key, roundi(v))
	_touched()


func _set_look(id: String, v: Variant) -> void:
	entry.player.look.put(id, v)
	if id == "skin_colour":
		entry.player.skin = PlayerFile.tone(entry.player.look.colour(id))
	elif id == "celebration":
		preview.celebrate()
	_touched()


## After any change: him, his line, and the rows that hang on one another.
func _touched() -> void:
	var p := entry.player
	Ratings.refresh(p)
	for r in rows:
		if r.typing():
			continue
		match r.id:
			"name":
				r.take(p.full_name)
			"number", "age", "potential":
				r.take(p.get(r.id))
			"position":
				r.take(p.pos)
			"team":
				r.take(entry.team)
			"role":
				r.take(entry.role)
			"bmi":
				r.take(snappedf(p.look.bmi(), 0.1))
			_:
				if page == "ratings":
					r.take(p.get(r.id))
				elif r.kind == "dial":
					r.take(p.look.dial(r.id))
				elif r.kind == "choice":
					r.take(p.look.choice(r.id))
				elif r.kind == "colour":
					r.take(p.look.colour(r.id).to_html(false))
	_refresh()


func _refresh() -> void:
	var p := entry.player
	Ratings.refresh(p)
	_who.text = "%s  ·  #%d" % [p.full_name, p.number]
	_what.text = "%s  ·  %s  ·  %d lb  ·  BMI %.1f  ·  Overall %d" % [WHERE.get(p.pos, p.pos), PlayerLook.height_text(p.look.dial("height")), p.look.dial("weight"), p.look.bmi(), p.ovr]
	preview.show_man(entry, _team())


func _swap_helmet() -> void:
	preview.wear_helmet(not preview.helmet)


func _look_at(what: String) -> void:
	preview.view = what
	preview.closer = 1.0


func reset_one() -> void:
	var r := _on_row()
	if r == null:
		return
	match r.id:
		"name", "number", "position", "age", "potential", "team", "role":
			_said("There is no usual %s to go back to." % r.title.to_lower())
			return
		"bmi", "weight":
			entry.player.look.put("weight", PlayerLook.usual("weight"))
		_:
			if page == "ratings":
				entry.player.set(r.id, PlayerData.new().get(r.id))
			else:
				_set_look(r.id, PlayerLook.usual(r.id))
	_touched()


# ----------------------------------------------------- everything at once ---

func randomise() -> void:
	_two_ways("Draw him again?", "A new man at random, or only what is in this section.", _randomise)


func reset() -> void:
	_two_ways("Back to the usual?", "Everything about his looks, his ratings and his manner, or only what is in this section.", _reset)


func _two_ways(head: String, says: String, act: Callable) -> void:
	var title: String = (_sections[page] as Button).text
	_question(head, says, [
		["Only: %s" % title, func() -> void: _close(); act.call([page]); _touched(); _said("%s: done." % title)],
		["Everything", func() -> void: _close(); act.call(_sections.keys()); _touched(); _said("Done, all of him.")],
		["Cancel", _close]], 0)


func _randomise(which: Array) -> void:
	var p := entry.player
	if "who" in which:
		var other := _new_man(p.pos).player
		p.full_name = other.full_name
		p.age = other.age
		if _editing == null:
			p.number = _rng.randi_range(1, 99)
	if "ratings" in which:
		var other := Teams.make_player(entry.role, _rng)
		for key: String in PlayerData.RATINGS:
			p.set(key, clampi(int(other.get(key)) + _rng.randi_range(-6, 6), 1, 99))
	var l := PlayerLook.random(_rng, p.pos, p.number, -1, p.age)
	for g: String in which:
		_take_group(g, l)


func _reset(which: Array) -> void:
	if "ratings" in which:
		var plain := PlayerData.new()
		for key: String in PlayerData.RATINGS:
			entry.player.set(key, plain.get(key))
	var l := PlayerLook.new()
	for g: String in which:
		_take_group(g, l)


func _take_group(g: String, from: PlayerLook) -> void:
	if not PlayerLook.GROUPS.has(g):
		return
	var ids := PlayerLook.ids(g)
	# These two set others, so they go first.
	for first: String in ["height", "temperament"]:
		if first in ids:
			ids.erase(first)
			ids.push_front(first)
	for id in ids:
		_set_look_quietly(id, from)


func _set_look_quietly(id: String, from: PlayerLook) -> void:
	match PlayerLook.entry(id)[0]:
		"dial":
			entry.player.look.put(id, from.dial(id))
		"choice":
			entry.player.look.put(id, from.choice(id))
		"colour":
			entry.player.look.put(id, from.colour(id).to_html(false))
	if id == "skin_colour":
		entry.player.skin = PlayerFile.tone(from.colour(id))


# -------------------------------------------------------------- the files ---

func new_man() -> void:
	_unless_unsaved(func() -> void:
		_start(_new_man(), "")
		_said("A new man. He is not saved yet.")
		_go_in("who"))


func save() -> void:
	_save()


func _save() -> bool:
	if _editing != null:
		if entry.player.number in _taken:
			_said("A teammate already wears %d." % entry.player.number, true)
			return false
		_editing_kept()
		return true
	var at := _at
	# A new name is a new file, so that two men never share one.
	if at == "" or not at.get_file().get_basename().begins_with(Tuning.clean_name(entry.player.full_name)):
		at = PlayerFile.path_of(PlayerFile.free_name(entry.player.full_name))
	var wrong := PlayerFile.write(at, entry)
	if wrong != "":
		_said(wrong, true)
		return false
	if _at != "" and _at != at and FileAccess.file_exists(_at):
		_said("%s is saved. The file under his old name is still there." % entry.player.full_name)
	else:
		_said("%s is saved%s." % [entry.player.full_name, "" if entry.team == "none" else " and plays for %s" % _team().nickname])
	_at = at
	_was = PlayerFile.to_yaml(entry)
	return true


func _editing_kept() -> void:
	var p := entry.player
	for key: String in ["full_name", "number", "age", "potential", "skin"] + PlayerData.RATINGS:
		_editing.set(key, p.get(key))
	_editing.look = p.look.copy()
	Ratings.refresh(_editing)
	_was = PlayerFile.to_yaml(entry)
	var done := _editing
	_forget()
	kept.emit(done)


func _forget() -> void:
	_editing = null
	entry = null


func open_shelf() -> void:
	_unless_unsaved(_shelf)


func _shelf() -> void:
	var all := PlayerFile.files()
	if all.is_empty():
		_said("There is nobody on file yet. Save this one, or import a file.")
		return
	var list := VBoxContainer.new()
	for f in all:
		_button(list, f, func() -> void:
			_close()
			_read(PlayerFile.path_of(f), true)).alignment = HORIZONTAL_ALIGNMENT_LEFT
	_question("Open a player", "%d on file." % all.size(), [["Cancel", _close]], 0, list)


## Brings a file up. Off the shelf he is saved back to it; from elsewhere he
## is a new man here.
func _read(at: String, ours: bool) -> void:
	var got := PlayerFile.read(at)
	var notes: Array = got["notes"]
	if got["entry"] == null:
		_question("That file cannot be used", "\n".join(notes.slice(0, 8)), [["All right", _close]], 0)
		return
	if _editing != null:
		# He stays who he is on that roster: his place there does not move.
		var e: PlayerFile.Entry = got["entry"]
		e.player.pos = entry.player.pos
		e.role = entry.role
		e.team = "none"
		entry = e
		_show_rows()
		_refresh()
	else:
		_start(got["entry"], at if ours else "")
		if not ours:
			_was = ""
	_said("%s is up%s." % [entry.player.full_name, "" if ours else ", from %s. Save to keep him" % at.get_file()])
	if notes.is_empty():
		_go_in("who")
	else:
		var more := "" if notes.size() <= 8 else "\nand %d more." % (notes.size() - 8)
		_question("Some of it was left out", "\n".join(notes.slice(0, 8)) + more, [["All right", func() -> void: _close(); _go_in("who")]], 0)


func import_file() -> void:
	_unless_unsaved(func() -> void: _pick(true))


func export_file() -> void:
	_pick(false)


## The computer's own window for choosing files, or Godot's if it has none.
func _pick(bring: bool) -> void:
	if _files != null:
		_files.queue_free()
	_files = FileDialog.new()
	_files.access = FileDialog.ACCESS_FILESYSTEM
	_files.use_native_dialog = true
	_files.file_mode = FileDialog.FILE_MODE_OPEN_FILES if bring else FileDialog.FILE_MODE_SAVE_FILE
	_files.title = "Import players" if bring else "Export %s" % entry.player.full_name
	_files.filters = PackedStringArray(["*.yaml, *.yml ; Players"])
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs != "" and DirAccess.dir_exists_absolute(docs):
		_files.current_dir = docs
	add_child(_files)
	if bring:
		_files.files_selected.connect(func(all: PackedStringArray) -> void: bring_in(all))
	else:
		_files.current_file = Tuning.clean_name(entry.player.full_name) + ".yaml"
		_files.file_selected.connect(send_out)
	_files.popup_centered(Vector2i(900, 560))


## One file comes up to be looked at; several go straight on the shelf.
func bring_in(all: PackedStringArray) -> void:
	if all.size() == 1 or _editing != null:
		if not all.is_empty():
			_read(all[0], false)
		return
	var fine := 0
	var notes: Array[String] = []
	for at in all:
		var got := PlayerFile.read(at)
		if got["entry"] == null:
			notes.append("%s: %s" % [at.get_file(), got["notes"][0] if not got["notes"].is_empty() else "it cannot be used."])
			continue
		if not got["notes"].is_empty():
			notes.append("%s: %d things in it were left out." % [at.get_file(), got["notes"].size()])
		var wrong := PlayerFile.write(PlayerFile.path_of(PlayerFile.free_name(got["entry"].player.full_name)), got["entry"])
		if wrong == "":
			fine += 1
		else:
			notes.append("%s: %s" % [at.get_file(), wrong])
	_said("%d of %d players are on file now." % [fine, all.size()], fine < all.size())
	if not notes.is_empty():
		_question("%d of %d came in" % [fine, all.size()], "\n".join(notes.slice(0, 8)), [["All right", _close]], 0)


func send_out(at: String) -> void:
	if not at.get_extension().to_lower() in ["yaml", "yml"]:
		at += ".yaml"
	var wrong := PlayerFile.write(at, entry)
	_said(wrong if wrong != "" else "%s is exported to %s." % [entry.player.full_name, at], wrong != "")


func _dropped(all: PackedStringArray) -> void:
	if not is_visible_in_tree() or _ask != null or entry == null:
		return
	var pictures := Array(all).filter(FaceScan.is_picture)
	if _face != null:
		if not pictures.is_empty():
			_face.take_picture(pictures[0])
	elif all.size() == pictures.size() and not pictures.is_empty() and FaceScan.can_read():
		make_face(false, pictures[0])
	else:
		_unless_unsaved(bring_in.bind(all))


# ------------------------------------------------------- a face from life ---

## Makes his face from somebody's, with the camera or from a picture.
func make_face(scan: bool, picture: String = "") -> void:
	if _face != null or _ask != null:
		return
	var before := get_viewport().gui_get_focus_owner()
	if before != null and _main.is_ancestor_of(before):
		_return_to = before
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_face = FaceScan.new()
	add_child(_face)
	_face.used.connect(_take_face)
	_face.shut.connect(func() -> void:
		_face = null
		_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		_focus_back.call_deferred())
	_face.begin(entry, _team(), scan, picture)


## Only his face: his body, his name and what he wears stay as they are.
func _take_face(from: PlayerLook) -> void:
	for g: String in PlayerPreview.FACE:
		_take_group(g, from)
	_touched()
	_look_at("face")
	_said("%s has a new face. Everything about it can still be changed." % entry.player.full_name)


func _open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(PlayerFile.dir)
	var at := ProjectSettings.globalize_path(PlayerFile.dir)
	_said("The players are in %s" % at)
	if DisplayServer.get_name() != "headless":
		OS.shell_open(at)


func leave() -> void:
	_unless_unsaved(func() -> void:
		_forget()
		exit_requested.emit())


func _unless_unsaved(then: Callable) -> void:
	if not changed():
		then.call()
		return
	if _editing != null:
		_question("Leave him as he was?", "What you changed about %s has not been kept." % entry.player.full_name,
			[["Drop the changes", func() -> void: _close(); then.call()], ["Go on changing him", _close]], 1)
		return
	_question("Save %s first?" % entry.player.full_name, "What you changed has not been saved.", [
		["Save", func() -> void:
			_close()
			if _save():
				then.call()],
		["Don't save", func() -> void: _close(); then.call()],
		["Cancel", _close]], 0)


# ---------------------------------------------------------- bits of screen ---

func _said(words: String, bad: bool = false) -> void:
	_status.text = words
	_status.add_theme_color_override("font_color", Look.BAD if bad else Look.SOFT)


func _on_row() -> CreatorRow:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		f = f.get_parent() as Control
	return f as CreatorRow


func _on_section() -> bool:
	return get_viewport().gui_get_focus_owner() in _sections.values()


func _step_section(way: int) -> void:
	var all := _sections.keys()
	_go_in(all[posmod(all.find(page) + way, all.size())])


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or _face != null or not InputSetup.hears(e) or (_files != null and _files.visible):
		return
	var row := _on_row()
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ask != null:
			_ask_back.call()
		elif row != null and row.typing():
			row.finish(false)
		elif row != null or get_viewport().gui_get_focus_owner() in _tools.get_children() + _from_life.get_children():
			(_sections[page] as Control).grab_focus()
		elif _on_section():
			(_bar.get_child(0) as Control).grab_focus()
		else:
			leave()
		return
	if _ask != null or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if _on_section() and (e.is_action_pressed("ui_right") or e.is_action_pressed("ui_left")):
		get_viewport().set_input_as_handled()
		if e.is_action_pressed("ui_right"):
			_go_in(page)
		else:
			(_tools.get_child(0) as Control).grab_focus()
		return
	for act: Array in [["designer_prev", _step_section.bind(-1)], ["designer_next", _step_section.bind(1)], ["btn_west", reset_one], ["btn_north", save]]:
		if e.is_action_pressed(act[0]):
			get_viewport().set_input_as_handled()
			(act[1] as Callable).call()
			return


func _question(head: String, says: String, answers: Array, focus: int, extra: Control = null) -> void:
	var before := get_viewport().gui_get_focus_owner()
	if _ask == null:
		if before != null and _main.is_ancestor_of(before):
			_return_to = before
	else:
		_ask.queue_free()
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_ask = ColorRect.new()
	(_ask as ColorRect).color = Color(Look.NAVY, 0.75)
	_ask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask.offset_bottom = -MenuShell.FOOT
	add_child(_ask)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(centre)
	var v := _panel(centre, 24)
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 560
	var title := Look.label(head.to_upper(), 24, Look.WHITE, Look.display)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var words := Look.label(says, 16, Look.SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(words)
	var first: Control = null
	if extra is LineEdit:
		v.add_child(extra)
		first = extra
	elif extra != null:
		var list := _scroller(v)
		(list.get_parent() as Control).custom_minimum_size.y = minf(40.0 * extra.get_child_count(), 300.0)
		extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(extra)
		first = extra.get_child(0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for i in answers.size():
		var b := _button(row, answers[i][0], answers[i][1])
		b.custom_minimum_size = Vector2(96, 38)
		if first == null and i == focus:
			first = b
	_ask_back = answers[-1][1]
	MenuShell.focus_soon(first)


func _close() -> void:
	if _ask == null:
		return
	_ask.queue_free()
	_ask = null
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_focus_back.call_deferred()


## Unless another question has followed that one.
func _focus_back() -> void:
	if _ask != null or _face != null or not is_visible_in_tree() or not is_instance_valid(_return_to):
		return
	var now := get_viewport().gui_get_focus_owner()
	if now == null or not _main.is_ancestor_of(now):
		MenuShell.focus_soon(_return_to)


func _panel(on: Control, margin: int) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.panel(0.86, margin))
	on.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	return v


func _scroller(on: Control) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	on.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	s.add_child(v)
	return v


## They stand out from the rest: they do what would take a hundred of the rows.
func _life_button(text: String, says: String, scan: bool) -> void:
	var b := _button(_from_life, text, make_face.bind(scan))
	b.custom_minimum_size = Vector2(124, 36)
	b.tooltip_text = says
	b.focus_entered.connect(func() -> void: _hint.text = says)
	b.add_theme_stylebox_override("normal", Look.button_box(Look.CRIMSON_DEEP, Look.CRIMSON_EDGE))


func _button(on: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(action)
	on.add_child(b)
	return b
