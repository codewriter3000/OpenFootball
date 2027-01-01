class_name PlayDesigner
extends Control
## Full-screen editor for formations and plays on both sides of the ball:
## passes, runs, option plays and play action for the offense (runs are set up in
## RunEditor, play action and moving pockets in ActionEditor),
## coverage and blitz calls for the defense.
## Opened from the play-call screen; the game is paused while it is up.
##
## Each side has a Plays tab and a Formations tab, and each of the four edits
## its own draft. Nothing reaches the playbook until Save is pressed, and Save
## is only available when the draft is legal.
##
## A formation is for whatever men the player picks (see Personnel, and
## DefPersonnel for the defense), and the plays made in it are run with them.

signal closed(saved_id: String)

enum Tab { PLAYS, FORMATIONS }
enum Side { OFFENSE, DEFENSE }

const KINDS := ["pass", "run", "option", "action"]
const KIND_LABELS := ["Pass", "Run", "Option", "Play action"]
const KIND_NAMES := ["Custom Pass", "Custom Run", "Custom Option", "Custom Action"]

const NEW_NAMES := ["Custom Pass", "Custom Formation", "Custom Defense", "Custom Front"]

const DIM := Look.SOFT
const GOLD := Look.GOLD
const RED := Look.BAD
const GREEN := Look.GOOD

var book: CustomPlaybook

var side: int = Side.OFFENSE
var tab: int = Tab.PLAYS
var canvas: FormationCanvas
var name_edit: LineEdit
var save_button: Button
var route_buttons := {}              # route or job id -> Button, for the selected player

# The play being edited.
var play_formation := ""
var play_positions := {}
var play_routes := {}                # role -> route id; kept even while illegal
var play_name := ""
var play_editing := ""               # key of the saved play being edited, or ""
var play_src := CustomPlaybook.SRC_BUILT     # whose formation `play_formation` means
var play_group := ""                 # the men it is run with, when not the formation's usual ones
var play_role := "X"
var play_kind := "pass"
## Runs and options: see RunPlays. Play action: see ActionPass. The motion in it
## is used by every kind of play.
var play_spec := RunPlays.empty_spec()
var editor: RunEditor
var action_editor: ActionEditor
var motion_man := Stepper.new("Motion")
var motion_kind := Stepper.new("Kind")
var motion_spot := Stepper.new("Ends")

# The formation being edited.
var form_positions := {}
var form_group := ""                 # the men it is for; "" when the saved one does not say
var form_name := ""
var form_editing := ""
var form_role := "X"

# The defensive call being edited.
var dplay_group := ""                # the men it is run with, when not the usual ones
var dplay_formation := ""
var dplay_positions := {}
var dplay_assigns := {}              # role -> DefAssign id
var dplay_name := ""
var dplay_editing := ""              # key of the saved call being edited, or ""
var dplay_src := CustomPlaybook.SRC_BUILT    # whose formation `dplay_formation` means
var dplay_extra := {}                # whatever else the call says (see CustomPlaybook.DEF_EXTRAS)
var dplay_role := "MLB"

# The defensive formation being edited.
var dform_group := ""                # the men it is for; "" when the saved one does not say
var dform_positions := {}
var dform_name := ""
var dform_editing := ""
var dform_role := "MLB"

var _dirty := [false, false, false, false]      # indexed by _k()
var _armed := ""                     # an action waiting for a second press
var _other_spec := {}                # the run left behind for a play action pass, or the other way round
var _last_play := ""                 # id of the play last saved, for the play-call screen to pick
var _last_defense := false           # and whether that play is a defensive call
var _tab_buttons: Array[Button] = []
var _side_buttons: Array[Button] = []
var _kind_buttons: Array[Button] = []
var _kind_row: HBoxContainer
var _motion_row: HBoxContainer
var _editor_scroll: ScrollContainer
var _close_button: Button
var _list: VBoxContainer
var _form_row: HBoxContainer
var _form_label: Label
var _men_box: VBoxContainer
var _men_label: Label
var _men_picks := {}                 # "RB", "TE" or "WR" -> OptionButton
var _def_picks := {}                 # "DL", "LB" or "DB" -> OptionButton
var _form_arrows: Array[Button] = []
var _player_label: Label
var _help: Label
var _routes_box: GridContainer
var _routes_scroll: ScrollContainer
var _about: Label                # what the selected defender's job is, when its name does not say
var _status: Label
var _save_new: Button
var _delete: Button


# ------------------------------------------------------------------- layout

func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var bg := ColorRect.new()
	bg.color = Look.NAVY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	page.add_child(head)
	var name_l := _label("PLAY DESIGNER   ", 24)
	name_l.add_theme_font_override("font", Look.display)
	head.add_child(name_l)
	for i in 2:
		var b := _button(["Offense", "Defense"][i], head, _on_side.bind(i))
		b.toggle_mode = true
		_side_buttons.append(b)
	head.add_child(_label("   ", 24))
	for i in 2:
		var b := _button(["Plays", "Formations"][i], head, _on_tab.bind(i))
		b.toggle_mode = true
		_tab_buttons.append(b)
	_kind_row = HBoxContainer.new()
	_kind_row.add_theme_constant_override("separation", 8)
	head.add_child(_kind_row)
	_kind_row.add_child(_label("   ", 24))
	for i in KINDS.size():
		var b := _button(KIND_LABELS[i], _kind_row, _on_kind.bind(i))
		b.toggle_mode = true
		_kind_buttons.append(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_close_button = _button("Close", head, _on_close)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)

	var left := ScrollContainer.new()
	left.custom_minimum_size.x = 210
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.follow_focus = true
	cols.add_child(left)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_list)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(mid)
	canvas = FormationCanvas.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.player_selected.connect(_select)
	canvas.player_moved.connect(_on_player_moved)
	mid.add_child(canvas)
	_motion_row = HBoxContainer.new()
	mid.add_child(_motion_row)
	for s: Stepper in [motion_man, motion_kind, motion_spot]:
		_motion_row.add_child(s)
	motion_man.chosen.connect(_on_motion_man)
	motion_kind.chosen.connect(_on_motion_kind)
	motion_spot.chosen.connect(_on_motion_spot)
	_status = _label("", 16)
	_status.custom_minimum_size.y = 48
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(_status)
	_help = _label("", 13, DIM)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(_help)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 310
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	right.add_child(_label("Name", 13, DIM))
	name_edit = LineEdit.new()
	name_edit.max_length = CustomPlaybook.MAX_NAME
	name_edit.text_changed.connect(_on_name_changed)
	name_edit.text_submitted.connect(func(_t: String) -> void: save_button.grab_focus())
	right.add_child(name_edit)
	_form_row = HBoxContainer.new()
	right.add_child(_form_row)
	_form_arrows.append(_button("<", _form_row, _step_formation.bind(-1)))
	_form_label = _label("", 15)
	_form_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_form_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form_label.clip_text = true
	_form_row.add_child(_form_label)
	_form_arrows.append(_button(">", _form_row, _step_formation.bind(1)))
	for b in _form_arrows:
		b.custom_minimum_size.x = 36
	_build_men(right)
	_player_label = _label("", 17, GOLD)
	right.add_child(_player_label)
	_about = _label("", 13, DIM)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.visible = false
	right.add_child(_about)
	_routes_box = GridContainer.new()
	_routes_box.columns = 2
	# There are more jobs and routes than fit, so the list scrolls.
	_routes_scroll = ScrollContainer.new()
	_routes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_routes_scroll.follow_focus = true
	_routes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_routes_scroll)
	_routes_scroll.add_child(_routes_box)
	_editor_scroll = ScrollContainer.new()
	_editor_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_editor_scroll.follow_focus = true
	_editor_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_editor_scroll)
	editor = RunEditor.new()
	editor.book = book
	editor.build()
	editor.changed.connect(_changed)
	editor.told.connect(func(text: String, good: bool) -> void: _say(text, GREEN if good else GOLD))
	action_editor = ActionEditor.new()
	action_editor.build()
	action_editor.changed.connect(_changed)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(editor)
	both.add_child(action_editor)
	_editor_scroll.add_child(both)
	save_button = _button("Save", right, _on_save.bind(false))
	var row := HBoxContainer.new()
	right.add_child(row)
	_save_new = _button("Save as new", row, _on_save.bind(true))
	_delete = _button("Delete", row, _on_delete)
	for b: Button in [_save_new, _delete]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Who a formation is for: how many of each, in three drop-down lists for
## either side.
func _build_men(parent: Control) -> void:
	_men_box = VBoxContainer.new()
	parent.add_child(_men_box)
	_men_label = _label("", 13, DIM)
	_men_box.add_child(_men_label)
	_men_row([["RB", "Backs"], ["TE", "Tight ends"], ["WR", "Receivers"]], Personnel.FIVE, _men_picks)
	_men_row([["DL", "Linemen"], ["LB", "Linebackers"], ["DB", "Backs"]], DefPersonnel.ELEVEN, _def_picks)


func _men_row(kinds: Array, most: int, picks: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_men_box.add_child(row)
	for c: Array in kinds:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(_label(c[1], 14))
		var o := FrUI.pick(col, range(most + 1).map(func(n: int) -> String: return str(n)), 0, _on_men.bind(c[0]), c[0])
		o.custom_minimum_size = Vector2(80, 34)
		picks[c[0]] = o


## The three lists for the side on show.
func _picks() -> Dictionary:
	return _def_picks if _on_defense() else _men_picks


func _label(text: String, fs: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String, parent: Control, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 34
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# ------------------------------------------------------------ open and close

## `defense` chooses which side it opens on.
func open(defense: bool = false) -> void:
	_last_play = ""
	for s: int in [Side.DEFENSE, Side.OFFENSE]:
		side = s
		tab = Tab.FORMATIONS
		_new_formation()
		tab = Tab.PLAYS
		_new_play()
	side = Side.DEFENSE if defense else Side.OFFENSE
	visible = true
	get_tree().paused = true
	_show_tab(Tab.PLAYS)
	if not book.problems.is_empty():
		var backup := " Your old file is kept as a backup when you next save." if book.will_back_up() else ""
		_say(book.problems[0] + backup, RED)


## Opened on a play: `e` is one as the playbook keeps it. With `as_copy` it is
## a new one that has yet to be saved, and `note` is what to say about it.
func open_play(defense: bool, e: Dictionary, as_copy: bool, note: String = "") -> void:
	open(defense)
	_load_play(e)
	if as_copy:
		_set_editing("")
		_dirty[_k()] = true
	_refresh_all()
	_focus_route()
	if note != "":
		_say(note, GOLD)


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit(_last_play)


func _on_close() -> void:
	if _dirty.has(true) and not _confirm("close", "You have unsaved changes. Close again to discard them."):
		return
	close()


## True on the second press in a row of the same action.
func _confirm(action: String, warning: String) -> bool:
	if _armed == action:
		_armed = ""
		return true
	_armed = action
	_say(warning, GOLD)
	return false


func _typing() -> bool:
	return name_edit.is_editing() or editor.scheme_name.is_editing()


func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		# Back out one level: the name field or the diagram first, then the screen.
		get_viewport().set_input_as_handled()
		if _typing() or canvas.has_focus():
			save_button.grab_focus() if not save_button.disabled else _tab_buttons[tab].grab_focus()
		else:
			_on_close()
	elif not _typing():
		var by := int(e.is_action_pressed("designer_next")) - int(e.is_action_pressed("designer_prev"))
		if by != 0:
			get_viewport().set_input_as_handled()
			_cycle(by)


# -------------------------------------------------------------------- drafts

## Which of the four drafts is on screen: 0 offensive play, 1 offensive
## formation, 2 defensive play, 3 defensive formation.
func _k() -> int:
	return side * 2 + tab


func _on_defense() -> bool:
	return side == Side.DEFENSE


func _name() -> String:
	return [play_name, form_name, dplay_name, dform_name][_k()]


func _set_name(v: String) -> void:
	match _k():
		0: play_name = v
		1: form_name = v
		2: dplay_name = v
		3: dform_name = v


func _editing() -> String:
	return [play_editing, form_editing, dplay_editing, dform_editing][_k()]


func _set_editing(v: String) -> void:
	match _k():
		0: play_editing = v
		1: form_editing = v
		2: dplay_editing = v
		3: dform_editing = v


func _role() -> String:
	return [play_role, form_role, dplay_role, dform_role][_k()]


func _set_role(v: String) -> void:
	match _k():
		0: play_role = v
		1: form_role = v
		2: dplay_role = v
		3: dform_role = v


func _positions() -> Dictionary:
	return [play_positions, form_positions, dplay_positions, dform_positions][_k()]


## The saved list this draft belongs to.
func _saved() -> Array[Dictionary]:
	match _k():
		0: return book.plays
		1: return book.formations
		2: return book.def_plays
	return book.def_formations


## The players that can be picked on this tab.
func _roles() -> Array:
	if _on_defense():
		return FC.DEF_ROLES.duplicate()
	var roles: Array = Formations.ELIGIBLE.duplicate()
	if _on_run():
		roles = FC.OL_ROLES + roles
	if tab == Tab.FORMATIONS:
		roles.append("QB")
	return roles


## True when a run or an option play is being edited, not a pass.
func _on_run() -> bool:
	return _k() == 0 and play_kind in ["run", "option"]


## True when it is a pass off a fake or from a moving pocket.
func _on_action() -> bool:
	return _k() == 0 and play_kind == "action"


## The formations a play on this side can be built from: {"name", "positions",
## "in", "group"}. One of the player's own may have a built-in formation's
## name, so "in" says which is which. "group" is the men one of their own is
## for, and "" for the rest.
func _all_formations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var built := DefFormations.built_in() if _on_defense() else Formations.built_in()
	for n: String in built:
		out.append({"name": n, "positions": built[n], "in": CustomPlaybook.SRC_BUILT, "group": ""})
	for e: Dictionary in (book.def_formations if _on_defense() else book.formations):
		out.append({"name": e["name"], "positions": e["positions"], "in": CustomPlaybook.SRC_OWN, "group": e.get("group", "")})
	return out


func _new_play() -> void:
	if _on_defense():
		dplay_editing = ""
		dplay_name = CustomPlaybook.free_name(book.def_plays, NEW_NAMES[2])
		dplay_formation = "4-3 Base"
		dplay_src = CustomPlaybook.SRC_BUILT
		dplay_group = ""
		dplay_extra = {}
		dplay_positions = DefFormations.base()
		dplay_assigns = {}
		dplay_role = "MLB"
	else:
		play_editing = ""
		play_name = CustomPlaybook.free_name(book.plays, NEW_NAMES[0])
		play_formation = "Shotgun"
		play_src = CustomPlaybook.SRC_BUILT
		play_group = ""
		play_positions = Formations.shotgun()
		play_routes = {}
		play_role = "X"
		play_kind = "pass"
		play_spec = RunPlays.empty_spec()
		_other_spec = {}
	_dirty[side * 2 + Tab.PLAYS] = false


func _load_play(e: Dictionary) -> void:
	if _on_defense():
		dplay_editing = CustomPlaybook.key_of(e)
		dplay_name = e["name"]
		dplay_formation = e["formation"]
		dplay_src = e["in"]
		dplay_group = e.get("group", "")
		dplay_extra = CustomPlaybook.extras(e)
		dplay_positions = e["positions"].duplicate()
		dplay_assigns = e["assigns"].duplicate()
	else:
		play_editing = CustomPlaybook.key_of(e)
		play_name = e["name"]
		play_formation = e["formation"]
		play_src = e["in"]
		play_group = e.get("group", "")
		play_positions = e["positions"].duplicate()
		play_spec = RunPlays.empty_spec()
		_other_spec = {}
		if e.has("spec"):
			if ActionPass.is_spec(e["spec"]):
				play_kind = "action"
			else:
				play_kind = "run" if e["spec"]["option"].is_empty() else "option"
			play_spec = e["spec"].duplicate(true)
			play_routes = {}
		else:
			play_kind = "pass"
			play_routes = e["routes"].duplicate()
			play_spec["motion"] = e["motion"].duplicate()
	_dirty[side * 2 + Tab.PLAYS] = false


func _new_formation() -> void:
	if _on_defense():
		_start_def_formation(DefPersonnel.USUAL)
	else:
		_start_formation(Personnel.USUAL)


## A new offensive formation for a grouping.
func _start_formation(group: String) -> void:
	form_editing = ""
	form_name = CustomPlaybook.free_name(book.formations, NEW_NAMES[1])
	form_group = group
	form_positions = Formations.start(group)
	form_role = "X"
	_dirty[Side.OFFENSE * 2 + Tab.FORMATIONS] = false


## The same for the defense.
func _start_def_formation(group: String) -> void:
	dform_editing = ""
	dform_name = CustomPlaybook.free_name(book.def_formations, NEW_NAMES[3])
	dform_group = group
	dform_positions = DefFormations.start(group)
	dform_role = "MLB"
	_dirty[Side.DEFENSE * 2 + Tab.FORMATIONS] = false


func _load_formation(e: Dictionary) -> void:
	if _on_defense():
		dform_editing = e["name"]
		dform_name = e["name"]
		dform_group = e.get("group", "")
		dform_positions = e["positions"].duplicate()
	else:
		form_editing = e["name"]
		form_name = e["name"]
		form_group = e.get("group", "")
		form_positions = e["positions"].duplicate()
	_dirty[side * 2 + Tab.FORMATIONS] = false


func _errors() -> Array[String]:
	match _k():
		0:
			if _on_run():
				return RunPlays.check(play_positions, editor.finished())
			if _on_action():
				return ActionPass.check(play_positions, action_editor.finished())
			return CustomPlaybook.check_play(play_positions, play_routes, play_spec["motion"])
		1: return Formations.validate(form_positions)
		2: return CustomPlaybook.check_def_play(dplay_positions, dplay_assigns)
	return DefFormations.validate(dform_positions)


# ------------------------------------------------------------------- display

func _show_tab(t: int) -> void:
	tab = t
	for i in 2:
		_tab_buttons[i].set_pressed_no_signal(i == tab)
		_side_buttons[i].set_pressed_no_signal(i == side)
	canvas.movable = tab == Tab.FORMATIONS
	canvas.focus_mode = Control.FOCUS_ALL if canvas.movable else Control.FOCUS_NONE
	_form_row.visible = tab == Tab.PLAYS
	_men_box.visible = tab == Tab.FORMATIONS
	for picks: Dictionary in [_men_picks, _def_picks]:
		(picks.values()[0] as Control).get_parent().get_parent().visible = is_same(picks, _picks())
	_kind_row.visible = _k() == 0
	_motion_row.visible = _k() == 0
	# Left and right along the top row, whatever is showing in it.
	var last: Button = _kind_buttons[-1] if _kind_row.visible else _tab_buttons[1]
	_close_button.focus_neighbor_left = _close_button.get_path_to(last)
	last.focus_neighbor_right = last.get_path_to(_close_button)
	if _kind_row.visible:
		_tab_buttons[1].focus_neighbor_right = _tab_buttons[1].get_path_to(_kind_buttons[0])
		_kind_buttons[0].focus_neighbor_left = _kind_buttons[0].get_path_to(_tab_buttons[1])
	var what := "job" if _on_defense() else "route"
	if tab == Tab.PLAYS:
		_help.text = "Pick a player: click him, or Q / E, LB / RB.   Then pick his %s: click, or arrows and Enter, D-pad and (A).   Back: Esc / (B)" % what
	else:
		_help.text = "Drag players, or pick one with Q / E, LB / RB and move him with arrows, D-pad or stick while the diagram is outlined.   Done moving: Esc / (B)"
	if tab == Tab.FORMATIONS:
		_help.text += "\nPick who is on the field at the top right: any %s. Once you have moved somebody, changing the men leaves everybody where he is." % ("eleven" if _on_defense() else "five")
	if _k() == 0:
		_help.text += "\nRuns, options and play action: up and down move between the lines on the right, left and right change one. Motion is under the diagram."
	if _on_defense() and tab == Tab.PLAYS:
		_help.text += "\nRed rushes, purple covers a man, blue is a deep zone, yellow a short one. A man defender lines up across from his man."
		_help.text += "\nA zone with a broken edge is a match zone: he plays it until the receiver he reads shows his route, then takes him man to man."
	_refresh_all()
	if tab == Tab.PLAYS:
		_focus_route()
	else:
		canvas.grab_focus()


func _refresh_all() -> void:
	_armed = ""
	_refresh_list()
	name_edit.text = _name()
	_show_kind()
	_select(_role())


func _refresh_list() -> void:
	_clear(_list)
	var editing := _editing()
	if tab == Tab.PLAYS:
		_list_button("+ New play", false, _new_play)
		_list.add_child(_label("Your defensive plays" if _on_defense() else "Your plays", 13, DIM))
	else:
		_list_button("+ New formation", false, _new_formation)
		_list.add_child(_label("Your defensive formations" if _on_defense() else "Your formations", 13, DIM))
	var saved := _saved()
	for e: Dictionary in saved:
		if tab == Tab.PLAYS:
			_list_button(_listed(e, saved), CustomPlaybook.key_of(e) == editing, _load_play.bind(e))
		else:
			_list_button(e.get("shown", e["name"]), String(e["name"]).to_lower() == editing.to_lower(), _load_formation.bind(e))
	if saved.is_empty():
		_list.add_child(_label("None yet", 14))
	_link_focus()


## On a Formations tab the diagram keeps the arrows to itself, so the ways
## between the list, the men and Save go round it.
func _link_focus() -> void:
	var here := tab == Tab.FORMATIONS
	var way := func(from: Control, to: Control) -> NodePath: return from.get_path_to(to) if here else NodePath()
	var first: Button = null
	for c: Node in _list.get_children():
		if first == null and c is Button and not c.is_queued_for_deletion():
			first = c
	save_button.focus_neighbor_left = way.call(save_button, first)
	_tab_buttons[1].focus_neighbor_bottom = way.call(_tab_buttons[1], first)
	var picks := _picks().values()
	save_button.focus_neighbor_top = way.call(save_button, picks[2] if _men_box.visible else name_edit)
	name_edit.focus_neighbor_bottom = way.call(name_edit, picks[0] if _men_box.visible else save_button)
	for i in picks.size():
		var o: OptionButton = picks[i]
		o.focus_neighbor_top = o.get_path_to(name_edit)
		o.focus_neighbor_bottom = o.get_path_to(save_button)
		o.focus_neighbor_left = o.get_path_to(first if i == 0 else picks[i - 1])
		o.focus_neighbor_right = o.get_path_to(picks[mini(i + 1, 2)])


## A saved play as the list names it: with its formation after it when
## another saved play has the same name.
func _listed(e: Dictionary, saved: Array[Dictionary]) -> String:
	for other: Dictionary in saved:
		if not is_same(other, e) and String(other["name"]).to_lower() == String(e["name"]).to_lower():
			return "%s · %s" % [e["name"], book.label(e["formation"], e["in"], _on_defense())]
	return e["name"]


func _list_button(text: String, current: bool, load_draft: Callable) -> void:
	var b := _button(text, _list, func() -> void:
		if _dirty[_k()] and not _confirm("load " + text, "You have unsaved changes. Press again to discard them."):
			return
		load_draft.call()
		_refresh_all()
		if tab == Tab.PLAYS:
			_focus_route()
		else:
			canvas.grab_focus())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if current:
		b.add_theme_color_override("font_color", GOLD)


static func _clear(box: Container) -> void:
	for c: Node in box.get_children():
		box.remove_child(c)
		c.queue_free()


## Puts the right controls up for each kind of play.
func _show_kind() -> void:
	for i in KINDS.size():
		_kind_buttons[i].set_pressed_no_signal(KINDS[i] == play_kind)
	var lines := _on_run() or _on_action()
	_routes_scroll.visible = not lines
	_editor_scroll.visible = lines
	editor.visible = _on_run()
	action_editor.visible = _on_action()
	canvas.line_too = lines
	if _on_action():
		action_editor.edit(play_spec, play_positions)
	elif _on_run():
		editor.edit(play_spec, play_positions, play_kind == "option")
	elif _k() == 0 and play_role in FC.OL_ROLES:
		play_role = "X"


func _select(role: String) -> void:
	_set_role(role)
	if tab == Tab.PLAYS:
		_refresh_routes()
	else:
		_clear(_routes_box)
		route_buttons.clear()
	_refresh()


func _cycle(by: int) -> void:
	var roles := _roles()
	_select(roles[posmod(roles.find(_role()) + by, roles.size())])
	if tab == Tab.PLAYS:
		_focus_route()
	else:
		canvas.grab_focus()


## The choice the selected player has now: a route id or a defensive job id.
func _choice() -> String:
	if _on_defense():
		return dplay_assigns.get(dplay_role, "")
	return play_routes.get(play_role, "")


func _refresh_routes() -> void:
	_clear(_routes_box)
	route_buttons.clear()
	if _on_run():
		editor.show_player(play_role)
		return
	if _on_action():
		action_editor.show_player(play_role)
		return
	var group := ButtonGroup.new()
	var ids: Array[String] = DefAssign.ids() if _on_defense() else RouteLibrary.allowed(play_role, _spots())
	for id: String in ids:
		var text := DefAssign.label(id) if _on_defense() else RouteLibrary.label(id)
		var b := _button(text, _routes_box, _on_route.bind(id))
		if _on_defense():
			b.tooltip_text = DefAssign.about(id)
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(146, 34)
		b.set_pressed_no_signal(_choice() == id)
		route_buttons[id] = b
	_show_choice.call_deferred()


## Scrolls the list to what the selected player has now.
func _show_choice() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame      # the list has to be laid out first
	var b: Button = route_buttons.get(_choice())
	if is_instance_valid(b) and b.is_visible_in_tree():
		_routes_scroll.ensure_control_visible(b)


## Where everybody is at the snap in the play being edited, motion and all.
func _spots() -> Dictionary:
	return RunPlays.spots(play_positions, play_spec["motion"])


func _focus_route() -> void:
	if _on_run():
		editor.focus_first()
		return
	if _on_action():
		action_editor.focus_first()
		return
	var id := _choice()
	if not route_buttons.has(id):
		id = route_buttons.keys()[0]
	(route_buttons[id] as Button).grab_focus()


## The men the draft on show is run with.
func _group() -> String:
	if _on_defense():
		var group := dform_group if tab == Tab.FORMATIONS else dplay_group
		return group if DefPersonnel.known(group) else DefPersonnel.USUAL
	if tab == Tab.FORMATIONS:
		return Personnel.pick(form_group, CustomPlaybook.SRC_OWN, "")
	return Personnel.pick(play_group, play_src, play_formation)


## Redraws the diagram and re-checks the draft.
func _refresh() -> void:
	var positions := _positions()
	var role := _role()
	match _k():
		0:
			_refresh_motion()
			positions = _spots()
			canvas.def_play = null
			if _on_run():
				canvas.play = RunPlays.build(play_name, play_formation, play_positions, _drawable())
			elif _on_action():
				canvas.play = ActionPass.build(play_name, play_formation, play_positions, action_editor.drawable())
			else:
				var shown := {}
				for r: String in play_routes:
					if play_routes[r] in RouteLibrary.allowed(r, positions):
						shown[r] = play_routes[r]
				canvas.play = OffensePlaybook.custom_pass(play_name, play_formation, play_positions, shown, play_spec["motion"])
		1:
			var p := PlayData.new()
			p.positions = positions
			canvas.def_play = null
			canvas.play = p
		2:
			var jobs := {}
			for r: String in dplay_assigns:
				if DefAssign.is_valid(dplay_assigns[r]):
					jobs[r] = dplay_assigns[r]
			canvas.play = null
			canvas.resolve_def = true
			canvas.def_play = DefensePlaybook.custom(dplay_name, dplay_formation, positions, jobs, dplay_extra)
			canvas.def_play.group = dplay_group
		3:
			var d := DefPlayData.new()
			d.positions = positions
			d.group = dform_group
			canvas.play = null
			canvas.resolve_def = false       # show him where he is put, so he can be dragged
			canvas.def_play = d
	canvas.selected = role
	if tab == Tab.FORMATIONS:
		var men := DefPersonnel.wants(_group()) if _on_defense() else Personnel.wants(_group())
		_men_label.text = "On the field:  %s personnel" % _group()
		for pos: String in men:
			(_picks()[pos] as OptionButton).select(men[pos])
	else:
		_form_label.text = book.label(dplay_formation if _on_defense() else play_formation, dplay_src if _on_defense() else play_src, _on_defense())
	_about.text = ""
	if _on_defense():
		var job := DefAssign.label(_choice()) if tab == Tab.PLAYS and _choice() != "" else ""
		_player_label.text = ("%s (%s)   %s" % [role, DefPersonnel.kind(_group(), role), job]).strip_edges()
		_about.text = DefAssign.about(_choice()) if tab == Tab.PLAYS else ""
	elif role == "QB":
		_player_label.text = "QB"
	elif role in FC.OL_ROLES:
		var does: String = play_spec["blocks"].get(role, {}).get("block", "")
		_player_label.text = "%s   %s" % [role, ActionPass.BLOCK_LABELS.get(does, "") if _on_action() else RunBlocks.label(does)]
	else:
		_player_label.text = "%s (%s)   %s" % [role, Personnel.kind(_group(), role), RouteLibrary.kind_label(RouteLibrary.receiver_kind(role, positions))]
	_about.visible = _about.text != ""

	var errs := _errors()
	var editing := _editing()
	save_button.disabled = not errs.is_empty()
	save_button.text = "Save" if editing == "" else "Save changes"
	_save_new.disabled = not errs.is_empty() or editing == ""
	_delete.disabled = editing == ""
	for b: Button in [save_button, _save_new, _delete]:
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	if errs.is_empty():
		_say("Ready to save." if _dirty[_k()] or editing == "" else "Saved.", GREEN)
	else:
		_say("  ".join(errs.slice(0, 2)), RED)


## The run being edited, less anything that cannot be drawn yet.
func _drawable() -> Dictionary:
	var out := editor.finished()
	for r: String in out["routes"].keys():
		if out["routes"][r] != "" and out["routes"][r] not in RouteLibrary.allowed(r, _spots()):
			out["routes"].erase(r)
	return out


func _refresh_motion() -> void:
	var m: Dictionary = play_spec["motion"]
	var who: String = m.get("role", "")
	var men: Array = [["", "Nobody"]]
	for r: String in Motions.movers(play_positions):
		men.append([r, r])
	motion_man.offer(men, who)
	if motion_man.at < 0:
		motion_man.text = "◀  Motion: %s (on the line)  ▶" % who
	motion_kind.visible = who != ""
	motion_spot.visible = who != "" and Motions.has_spot(m.get("kind", ""))
	if who == "":
		return
	motion_kind.offer(Motions.KINDS.map(func(k: String) -> Array: return [k, Motions.LABELS[k]]), m.get("kind", ""))
	motion_kind.tooltip_text = Motions.HELP.get(m.get("kind", ""), "")
	var spots: Array = []
	for x in range(-int(Formations.MAX_X), int(Formations.MAX_X) + 1):
		var side := "in the middle" if x == 0 else ("%d yd %s" % [absi(x), "left" if x < 0 else "right"])
		spots.append([x, side])
	motion_spot.offer(spots, int(roundf(m.get("x", 0.0))))


func _say(text: String, col: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", col)


# ------------------------------------------------------------------- actions

func _on_tab(t: int) -> void:
	_show_tab(t)


func _on_side(to: int) -> void:
	side = to
	_show_tab(tab)


func _on_kind(i: int) -> void:
	if KINDS[i] == play_kind:
		_show_kind()
		return
	# A name nobody has chosen follows the kind of play.
	var given := play_editing != "" or not KIND_NAMES.any(func(n: String) -> bool: return play_name.begins_with(n + " "))
	play_kind = KINDS[i]
	_suit_spec()
	if not given:
		play_name = CustomPlaybook.free_name(book.plays, KIND_NAMES[i])
		name_edit.text = play_name
	if _on_run() and play_role in ["X", "RB"]:
		play_role = "LT"
	_show_kind()
	_dirty[_k()] = true
	_armed = ""
	_select(play_role)
	_focus_route()


## Play action keeps a different kind of spec from a run. The one not in use
## is put by, in case the player goes back to it. The motion goes with him.
func _suit_spec() -> void:
	var wants := play_kind == "action"
	if wants == ActionPass.is_spec(play_spec):
		return
	var was := play_spec
	play_spec = _other_spec
	if play_spec.is_empty():
		play_spec = ActionPass.empty_spec() if wants else RunPlays.empty_spec()
		if wants:
			_start_action()
	play_spec["motion"] = was["motion"].duplicate()
	_other_spec = was


## A new play action pass starts with the routes of the pass being drawn, and
## with a fake to somebody who is there.
func _start_action() -> void:
	for r: String in play_routes:
		if play_routes[r] != RouteLibrary.BLOCK:
			play_spec["routes"][r] = play_routes[r]
	if not ActionPass.in_backfield("RB", play_positions):
		play_spec["pass"]["fake"] = ""
		for r: String in ["H", "Z", "Y", "X"]:
			if ActionPass.in_backfield(r, play_positions):
				play_spec["pass"]["fake"] = r
				break


func _on_motion_man(who: String) -> void:
	var kind: String = play_spec["motion"].get("kind", "short")
	play_spec["motion"] = {} if who == "" else _motion(who, kind)
	_motion_changed()


func _on_motion_kind(kind: String) -> void:
	play_spec["motion"] = _motion(play_spec["motion"]["role"], kind)
	_motion_changed()


func _on_motion_spot(x: int) -> void:
	play_spec["motion"]["x"] = float(x)
	_motion_changed()


func _motion(who: String, kind: String) -> Dictionary:
	var m := {"role": who, "kind": kind}
	if Motions.has_spot(kind):
		m["x"] = roundf(Motions.usual_x(kind, who, play_positions))
	return m


## He may be somewhere else now, with other routes and blocks open to him.
func _motion_changed() -> void:
	if _on_run():
		editor.settle()
	elif _on_action():
		action_editor.settle()
	_refresh_routes()
	_changed()


func _changed() -> void:
	_dirty[_k()] = true
	_armed = ""
	_refresh()


func _on_name_changed(text: String) -> void:
	_set_name(text)
	_changed()


func _on_route(id: String) -> void:
	if _on_defense():
		dplay_assigns[dplay_role] = id
	else:
		play_routes[play_role] = id
	_changed()


func _on_player_moved(role: String, pos: Vector2) -> void:
	if _on_defense():
		dform_positions[role] = pos
	else:
		form_positions[role] = pos
	_changed()


## So many of one kind in the formation. A new one is laid out again for its
## men until somebody in it has been moved; after that they stay where they are.
func _on_men(n: int, pos: String) -> void:
	var was := _group()
	var now := DefPersonnel.changed(was, pos, n) if _on_defense() else Personnel.changed(was, pos, n)
	if now == was:
		return
	if _on_defense():
		if dform_editing == "" and dform_positions == DefFormations.start(was):
			dform_positions = DefFormations.start(now)
		dform_group = now
		_changed()
		return
	if form_editing == "" and form_positions == Formations.start(was):
		form_positions = Formations.start(now)
	form_group = now
	_changed()


## The arrows at the top right: the formation of a play.
func _step_formation(by: int) -> void:
	var all := _all_formations()
	var now := dplay_formation if _on_defense() else play_formation
	var src := dplay_src if _on_defense() else play_src
	var i := -1
	for j in all.size():
		if all[j]["in"] == src and String(all[j]["name"]).to_lower() == now.to_lower():
			i = j
	if i < 0:
		i = 0 if by < 0 else -1      # it has been deleted or renamed since
	var f := all[posmod(i + by, all.size())]
	if _on_defense():
		dplay_formation = f["name"]
		dplay_src = f["in"]
		dplay_group = f["group"]
		dplay_positions = f["positions"].duplicate()
		# Everybody is somewhere new: who was up at the line, in what
		# technique, and who was pinned to his spot went with the old spots.
		for part: String in ["box", "tech", "place"]:
			if dplay_extra.has(part):
				dplay_extra[part] = [] if part == "box" else {}
	else:
		play_formation = f["name"]
		play_src = f["in"]
		play_group = f["group"]
		play_positions = f["positions"].duplicate()
		_show_kind()
	_dirty[side * 2 + Tab.PLAYS] = true
	_armed = ""
	_refresh_routes()
	_refresh()


func _on_save(as_new: bool) -> void:
	var plays := tab == Tab.PLAYS
	var list := _saved()
	var editing := _editing()
	var n := _name().strip_edges()
	if as_new:
		# A play is edited by its key, which ends in its name.
		var was := editing.get_slice("\n", 2) if plays else editing.to_lower()
		if n.to_lower() == was:
			n = CustomPlaybook.free_name(list, KIND_NAMES[KINDS.find(play_kind)] if _k() == 0 else NEW_NAMES[_k()])
		editing = ""
	var last_at := _last_at()
	var err := ""
	match _k():
		0:
			if _on_run():
				err = book.save_run(n, play_formation, play_positions, editor.finished(), editing, play_src, play_group)
			elif _on_action():
				err = book.save_run(n, play_formation, play_positions, action_editor.finished(), editing, play_src, play_group)
			else:
				err = book.save_play(n, play_formation, play_positions, play_routes, editing, play_spec["motion"], play_src, play_group)
		1: err = book.save_formation(n, form_positions, editing, form_group)
		2: err = book.save_def_play(n, dplay_formation, dplay_positions, dplay_assigns, editing, dplay_extra, dplay_src, dplay_group)
		3: err = book.save_def_formation(n, dform_positions, editing, {}, dform_group)
	if err != "":
		_say(err, RED)
		return
	_set_name(n)
	if plays:
		var k := CustomPlaybook.key(dplay_src if _on_defense() else play_src, dplay_formation if _on_defense() else play_formation, n)
		_set_editing(k)
		_last_play = CustomPlaybook.OWN_ID + k
		_last_defense = _on_defense()
	else:
		_set_editing(n)
		# Its plays are renamed with it, and plays that had lost a formation
		# of this name are its plays now.
		_follow_formation(editing, CustomPlaybook.SRC_OWN, n, CustomPlaybook.SRC_OWN)
		_follow_formation(n, CustomPlaybook.SRC_LOST, n, CustomPlaybook.SRC_OWN)
		_keep_last(last_at)
	_dirty[_k()] = false
	_refresh_all()
	_say("Saved %s.%s" % [n, " It is on the play-call screen." if plays else " You can use it on the Plays tab."], GREEN)
	save_button.grab_focus()


## The play being drawn up on this side keeps up with its formation: the one
## called `was` (whose it was is `was_src`) is now called `now`, and is `src`'s.
func _follow_formation(was: String, was_src: String, now: String, src: String) -> void:
	if was == "":
		return
	if _on_defense():
		if dplay_src == was_src and dplay_formation.to_lower() == was.to_lower():
			dplay_formation = now
			dplay_src = src
			if dplay_editing != "":
				dplay_editing = CustomPlaybook.key(src, now, dplay_editing.get_slice("\n", 2))
	elif play_src == was_src and play_formation.to_lower() == was.to_lower():
		play_formation = now
		play_src = src
		if play_editing != "":
			play_editing = CustomPlaybook.key(src, now, play_editing.get_slice("\n", 2))


## The list the play last saved is in.
func _last_list() -> Array[Dictionary]:
	return book.def_plays if _last_defense else book.plays


## Where the play last saved is in its list, or -1 if it is not there.
func _last_at() -> int:
	return CustomPlaybook.find_id(_last_list(), _last_play)


## The play last saved was at `at` in its list before a formation was saved
## or deleted. That can change what its plays are known by (they follow a new
## name, lose their formation, or are taken in by one), but never where they
## are in the list: so its id is read again from there.
func _keep_last(at: int) -> void:
	if at >= 0 and at < _last_list().size():
		_last_play = CustomPlaybook.id_of(_last_list()[at])


func _on_delete() -> void:
	var editing := _editing()
	var what := editing
	var list := _saved()
	if tab == Tab.PLAYS and CustomPlaybook.find_key(list, editing) >= 0:
		what = list[CustomPlaybook.find_key(list, editing)]["name"]
	if not _confirm("delete " + editing, "Press Delete again to remove %s." % what):
		return
	var last_at := _last_at()
	var err := book.remove_play(list, editing) if tab == Tab.PLAYS else book.remove(list, editing)
	if err != "":
		_say(err, RED)
		return
	if tab == Tab.PLAYS:
		_new_play()
	else:
		_follow_formation(editing, CustomPlaybook.SRC_OWN, editing, CustomPlaybook.SRC_LOST)
		_keep_last(last_at)
		_new_formation()
	_refresh_all()
	_say("Deleted %s." % what, GREEN)
	_tab_buttons[tab].grab_focus()
