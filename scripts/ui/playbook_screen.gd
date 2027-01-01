class_name PlaybookScreen
extends Control
## The Playbook page of the creation center: every play the player can be
## offered in a game, the built-in ones and their own, by formation. From here
## they draw a new play, open one of their own, copy a built-in one to change
## it, choose which built-in plays they are offered, and give formations other
## names.
##
## They can also make playbooks here, each with some of these plays in it, and
## say which one they play from. That is the one plays are put in and taken out
## of, and the only one they are offered plays from in a game.
##
## A built-in play is never changed or deleted. Hiding one only leaves it off
## the player's own play-call screen: the CPU and online opponents still run it.
##
## Everything here works from the keyboard, the mouse or any controller. Select
## goes from a play to its buttons, and Back the other way and then out.

signal exit_requested

const SIDE := 400.0              # how wide the list of plays is, in pixels
const SIDES := ["Offense", "Defense"]

var book_path := CustomPlaybook.DEFAULT_PATH
var book: CustomPlaybook
var defense := false
var designer: PlayDesigner

var _main: Control               # everything but a question that is asked, and the designer
var _status: Label
var _bar: HBoxContainer
var _from: Button                # says which playbook they play from, and changes it
var _side_buttons: Array[Button] = []
var _list: VBoxContainer
var _rows := {}                  # play id -> its button
var _plays := {}                 # play id -> PlayData or DefPlayData, for the side that is up
var _group := {}                 # play id -> the plays it is listed with
var _sides: Array[Array] = [[], []]   # everything there is on offense, and on defense
var _art: PlayArt
var _head: Label
var _facts: Label
var _says: Label
var _edit: Button                # opens one of the player's own, or a copy of a built-in one
var _toggle: Button              # hides or shows a built-in one, or deletes one of the player's own
var _rename: Button              # gives the formation of the play that is up another name
var _put: Button                 # puts the play in the playbook they play from, or takes it out
var _put_all: Button             # the same for everything in its formation
var _prompts: PromptBar
var _ask: Control                # the question that is up, or null
var _ask_says: Label             # what it says under its heading
var _chosen := ""                # id of the play that is up
var _word := ""                  # the last thing there was to say


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Look.backdrop("bowl", false))
	_main = Control.new()
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	_main.add_child(MenuShell.brand("PLAYBOOK"))
	_bar = HBoxContainer.new()
	_bar.anchor_left = 1.0
	_bar.anchor_right = 1.0
	_bar.offset_right = -MenuShell.EDGE
	_bar.offset_top = 42.0
	_bar.offset_bottom = 78.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.add_theme_constant_override("separation", 8)
	_main.add_child(_bar)
	for i in 2:
		_side_buttons.append(_button(_bar, SIDES[i], show_side.bind(i == 1)))
	_from = _button(_bar, "", choose_playbook)
	for b: Array in [["New play", new_play], ["Show all built-in", show_all], ["Back", leave]]:
		_button(_bar, b[0], b[1])
	_status = Look.label("", 16, Look.SOFT, Look.strong)
	_status.anchor_right = 1.0
	_status.offset_left = MenuShell.EDGE
	_status.offset_right = -MenuShell.EDGE
	_status.offset_top = 94.0
	_status.clip_text = true
	_main.add_child(_status)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = MenuShell.EDGE
	body.offset_right = -MenuShell.EDGE
	body.offset_top = 126.0
	body.offset_bottom = -MenuShell.FOOT - 14.0
	body.add_theme_constant_override("separation", 14)
	_main.add_child(body)
	var side := _panel(body, 10)
	(side.get_parent() as Control).custom_minimum_size.x = SIDE
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	var picture := _panel(right, 10)
	(picture.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art = PlayArt.new()
	_art.clip_contents = true
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(_art)
	var about := _panel(right, 14)
	about.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	about.add_child(top)
	_head = Look.label("", 20, Look.WHITE, Look.heavy)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.clip_text = true
	top.add_child(_head)
	_facts = Look.label("", 15, Look.GOLD, Look.strong)
	top.add_child(_facts)
	_says = Look.label("", 16, Look.SOFT)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_child(_says)
	var does := HBoxContainer.new()
	does.add_theme_constant_override("separation", 8)
	about.add_child(does)
	_edit = _button(does, "", edit)
	_toggle = _button(does, "", toggle)
	_rename = _button(does, "Rename formation", rename)
	var keeps := HBoxContainer.new()
	keeps.add_theme_constant_override("separation", 8)
	about.add_child(keeps)
	_put = _button(keeps, "", put)
	_put_all = _button(keeps, "", put_all)
	for b: Button in _under():
		b.custom_minimum_size = Vector2(150, 38)

	var foot := Control.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -MenuShell.FOOT
	_main.add_child(foot)
	_prompts = MenuShell.fill_foot(foot, "")


## The buttons under the play that is up.
func _under() -> Array[Button]:
	return [_edit, _toggle, _rename, _put, _put_all]


func _panel(on: Control, margin: int) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.panel(0.86, margin))
	on.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	return v


func _button(on: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(action)
	on.add_child(b)
	return b


# ------------------------------------------------------------------ the page

## Comes up with the playbook as it is on disk.
func enter() -> void:
	_close()
	book = CustomPlaybook.new(book_path)
	book.load_file()
	if designer != null:
		designer.queue_free()
	designer = PlayDesigner.new()
	designer.book = book
	add_child(designer)
	designer.build()
	designer.closed.connect(_designed)
	_word = "" if book.problems.is_empty() else book.problems[0]
	_fill()
	_focus_play()


func show_side(on_defense: bool) -> void:
	if on_defense != defense:
		defense = on_defense
		_chosen = ""
	_word = ""
	_fill()
	_focus_play()


func _saved() -> Array[Dictionary]:
	return book.def_plays if defense else book.plays


## Lists the plays again, and stays on the one that was up if it is there.
func _fill() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	_plays.clear()
	_group.clear()
	_sides = [OffensePlaybook.with_saved(book.play_data()), DefensePlaybook.with_saved(book.def_play_data())]
	var own_formations := book.def_formations if defense else book.formations
	for g: Dictionary in PlayGroups.build(_sides[int(defense)], own_formations, PlayCallScreen.built_in(defense), book.names_of(defense)):
		_list.add_child(Look.label("  " + String(g["label"]).to_upper(), 13, Look.DIM, Look.heavy))
		for p: Variant in g["plays"]:
			var b := _button(_list, "", _go_in.bind(p.id))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size.y = 32
			b.focus_entered.connect(_choose.bind(p.id))
			_rows[p.id] = b
			_plays[p.id] = p
			_group[p.id] = g["plays"]
	if not _plays.has(_chosen):
		_chosen = _plays.keys()[0]
	var first: Button = _rows.values()[0]
	first.focus_neighbor_top = first.get_path_to(_side_buttons[int(defense)])
	_choose(_chosen)


func _focus_play() -> void:
	MenuShell.focus_soon(_rows[_chosen])


func _choose(id: String) -> void:
	if id != _chosen:
		_word = ""
	_chosen = id
	_refresh()


## From the list to the buttons of one play.
func _go_in(id: String) -> void:
	_choose(id)
	_edit.grab_focus()


func _is_hidden(id: String) -> bool:
	return id in book.hidden and not _plays[id].own


func _refresh() -> void:
	var p: Variant = _plays[_chosen]
	_art.play = null if defense else p
	_art.def_play = p if defense else null
	_head.text = _title(p)
	_facts.text = "%s   ·   %s" % [book.label_of(p), "Yours" if p.own else "Hidden" if _is_hidden(p.id) else "Built-in"]
	var some := book.used(defense) != ""     # they play from a playbook with some of the plays
	if some:
		_facts.text += "   ·   %s %s" % ["In" if _is_in(p) else "Not in", book.used(defense)]
	_from.text = "%s playbook:  %s" % ["Defensive" if defense else "Offensive", book.using_label(defense)]
	_put.text = "Add to a playbook" if not some else "Take out of playbook" if _is_in(p) else "Add to playbook"
	_put_all.visible = some
	_put_all.text = "Take out formation" if _group[_chosen].all(_is_in) else "Add formation"
	_says.text = p.blurb
	_edit.text = "Edit" if p.own else "Copy and edit"
	_toggle.text = "Delete" if p.own else "Show in games" if _is_hidden(p.id) else "Hide in games"
	_rename.disabled = not _can_rename()
	_rename.focus_mode = Control.FOCUS_NONE if _rename.disabled else Control.FOCUS_ALL
	for id: String in _rows:
		var b: Button = _rows[id]
		var off := _is_hidden(id)
		b.text = _title(_plays[id]) + ("   (yours)" if _plays[id].own else "   (hidden)" if off else "")
		if some and _is_in(_plays[id]):
			b.text = "•  " + b.text
		off = off or some and not _is_in(_plays[id])
		b.add_theme_stylebox_override("normal", Look.button_box(Look.CRIMSON_DEEP, Look.CRIMSON_EDGE) if id == _chosen
				else Look.button_box(Color(Look.RAISED, 0.5), Color(Look.LINE, 0.3)))
		b.add_theme_color_override("font_color", Look.DIM if off else Look.GOLD if _plays[id].own else Look.WHITE)
	for i in 2:
		var on := i == int(defense)
		_side_buttons[i].add_theme_stylebox_override("normal", Look.button_box(Look.CRIMSON_DEEP, Look.CRIMSON_EDGE) if on
				else Look.button_box(Look.RAISED, Look.LINE))
	var built := 0
	var shown := 0
	for id: String in _plays:
		if not _plays[id].own:
			built += 1
			shown += int(not _is_hidden(id))
	_status.text = "%s:  %d of %d built-in plays shown in games   ·   %d of your own" % [SIDES[int(defense)], shown, built, _plays.size() - built]
	if some:
		_status.text = _what_is_in()
	if _word != "":
		_status.text += "   ·   " + _word
	_status.add_theme_color_override("font_color", Look.GOLD if _word != "" else Look.SOFT)


func _is_in(p: Variant) -> bool:
	return book.holds(book.used(defense), p)


## How much the playbook this side of the ball is played from has for it, and
## what that means when it has nothing.
func _what_is_in() -> String:
	var n: int = _sides[int(defense)].filter(func(p: Variant) -> bool: return _is_in(p) and (p.own or not p.id in book.hidden)).size()
	var what := "calls on defense" if defense else "plays on offense"
	if n == 0:
		return "%s:  no %s yet   ·   You are offered every one until you add some" % [book.used(defense), what]
	return "%s:  %d %s   ·   These are the only ones you are offered there" % [book.used(defense), n, what]


func _title(p: Variant) -> String:
	return p.shown if p.shown != "" else p.name


func _say(what: String) -> void:
	_word = what
	_refresh()


func _process(_dt: float) -> void:
	if not is_visible_in_tree() or designer == null or designer.visible:
		return
	var items := [["move", "Navigate"], ["south", "Select"], ["east", "Back"]]
	if _ask == null:
		items = [["move", "Navigate"], ["south", "Select"], ["west", _toggle.text if book.used(defense) == "" else _put.text], ["north", "New play"], ["bumpers", "Offense / Defense"], ["east", "Back"]]
	if _prompts.items != items:
		_prompts.items = items


# ------------------------------------------------------------------- actions

func new_play() -> void:
	_to_designer()
	designer.open(defense)


## Opens one of the player's own plays, or a copy of a built-in one.
func edit() -> void:
	var p: Variant = _plays[_chosen]
	if p.own:
		var at := CustomPlaybook.find_id(_saved(), _chosen)
		if at < 0:
			_say("That play is not in the playbook any more.")
			return
		_to_designer()
		designer.open_play(defense, _saved()[at], false)
		return
	var draft := PlayDraft.from_def(p) if defense else PlayDraft.from_play(p)
	var entry: Dictionary = draft["entry"]
	if entry.is_empty():
		_say("The designer cannot draw %s." % p.name)
		return
	entry["name"] = PlayDraft.copy_name(_saved(), p.name)
	var note := "A copy of %s. Save to keep it." % p.name
	for more: String in draft["notes"]:
		note += " " + more
	_to_designer()
	designer.open_play(defense, entry, true, note)


func _to_designer() -> void:
	_word = ""
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_main.visible = false


## The designer has closed. Goes to the play that was saved last, if any,
## whichever side of the ball it is on.
func _designed(saved_id: String) -> void:
	_main.visible = true
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if saved_id != "":
		defense = CustomPlaybook.find_id(book.def_plays, saved_id) >= 0
		_chosen = saved_id
	_fill()
	_focus_play()


## Hides a built-in play or puts it back, or asks about deleting one of the
## player's own.
func toggle() -> void:
	var p: Variant = _plays[_chosen]
	if p.own:
		_question("Delete %s?" % p.name, "It is gone from your playbook for good.", [["Delete", _delete], ["Cancel", _close]])
		return
	var hide_it := not _is_hidden(_chosen)
	if hide_it and _plays.values().filter(func(q: Variant) -> bool: return not _is_hidden(q.id)).size() <= 1:
		_say("That is the last play you have on this side. Show another one first.")
		return
	var ids: Array[String] = [_chosen]
	var err := book.set_hidden(ids, hide_it)
	_say(err if err != "" else "%s is %s." % [p.name, "hidden" if hide_it else "back in your playbook"])


func _delete() -> void:
	_close()
	var name: String = _plays[_chosen].name
	var ids := _rows.keys()
	var at := ids.find(_chosen)
	var saved := CustomPlaybook.find_id(_saved(), _chosen)
	var err := book.remove_play(_saved(), CustomPlaybook.key_of(_saved()[saved])) if saved >= 0 else ""
	if err != "":
		_say(err)
		return
	_chosen = ids[at + 1] if at + 1 < ids.size() else ids[maxi(at - 1, 0)]
	_word = "%s is deleted." % name
	_fill()
	_focus_play()


## Whose formation the chosen play is run from. Built-in plays do not say.
func _formation_src() -> String:
	var p: Variant = _plays[_chosen]
	return p.src if p.own else CustomPlaybook.SRC_BUILT


## Kicks, kneel-downs and plays that have lost their formation have none that
## can be given a name.
func _can_rename() -> bool:
	var src := _formation_src()
	if src == CustomPlaybook.SRC_BUILT:
		return PlayCallScreen.built_in(defense).has(_plays[_chosen].formation)
	return src == CustomPlaybook.SRC_OWN


## Asks what the formation of the chosen play should be called. One of the
## game's that has a new name already can also have its own one back.
func rename() -> void:
	if not _can_rename():
		return
	var formation: String = _plays[_chosen].formation
	var name_box := LineEdit.new()
	name_box.max_length = CustomPlaybook.MAX_NAME
	name_box.text = formation if _formation_src() == CustomPlaybook.SRC_OWN else book.built_in_label(formation, defense)
	name_box.select_all_on_focus = true
	name_box.keep_editing_on_text_submit = true
	name_box.text_submitted.connect(func(to: String) -> void: _give_name(to))
	var answers := [["Rename", func() -> void: _give_name(name_box.text)]]
	if _formation_src() == CustomPlaybook.SRC_BUILT and book.names_of(defense).has(formation):
		answers.append(["Back to %s" % formation, _give_name.bind(formation)])
	answers.append(["Cancel", _close])
	_question("Rename %s" % name_box.text, "Every play that is run from it goes with it.", answers, name_box)


## Gives the formation of the chosen play the name `to`. If it cannot have it
## the question stays up and says why.
func _give_name(to: String) -> void:
	to = to.strip_edges()
	var p: Variant = _plays[_chosen]
	var src := _formation_src()
	var err := "Give it a name." if to == "" else book.rename_formation(p.formation, src, to, defense)
	if err != "":
		_wrong(err)
		return
	if src == CustomPlaybook.SRC_OWN:
		# The id of a play of theirs has its formation in it.
		_chosen = CustomPlaybook.OWN_ID + CustomPlaybook.key(src, to, p.name)
	_word = "The formation is called %s." % to
	_fill()
	_close()


## Puts back every built-in play on the side that is up.
func show_all() -> void:
	var ids: Array[String] = []
	for id: String in _plays:
		if _is_hidden(id):
			ids.append(id)
	if ids.is_empty():
		_say("Every built-in play is shown already.")
		return
	var err := book.set_hidden(ids, false)
	_say(err if err != "" else "Every built-in play is back.")


# ----------------------------------------------------------------- playbooks

## Puts the play that is up in the playbook they play from, or takes it out.
## With none to put it in, they choose or make one first.
func put() -> void:
	if book.used(defense) == "":
		choose_playbook()
		return
	var p: Variant = _plays[_chosen]
	var on: bool = not _is_in(p)
	var err := book.put_in_playbook(book.used(defense), [p], on)
	if err == "" and on and _is_hidden(_chosen):
		err = "%s is in it, but hidden. Show it to call it in games." % p.name
	_say(err if err != "" else "%s is %s." % [p.name, "in" if on else "out"])


## The same for everything listed with it. If some of them are in, the rest go in.
func put_all() -> void:
	var on: bool = not _group[_chosen].all(_is_in)
	var err := book.put_in_playbook(book.used(defense), _group[_chosen], on)
	_say(err if err != "" else "%d plays are %s." % [_group[_chosen].size(), "in" if on else "out"])


## Asks which playbook to play from, with every play there is as the first.
## The one in use can be given another name or deleted.
func choose_playbook() -> void:
	var answers := [["New playbook", _name_playbook.bind(false)]]
	# One that comes with the game has nothing to rename or delete.
	if book.used(defense) != "" and not book.is_built_playbook(book.used(defense)):
		answers.append(["Rename", _name_playbook.bind(true)])
		answers.append(["Delete", _ask_delete_playbook])
	answers.append(["Cancel", _close])
	_question("Play defense from" if defense else "Play offense from",
		"Without the ball you are offered only the calls in it. The offense has a playbook of its own." if defense
		else "With the ball you are offered only the plays in it. The defense has a playbook of its own.", answers)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var names: Array[String] = [""]
	names.append_array(book.playbooks_for(defense, true))
	scroll.custom_minimum_size.y = minf(names.size() * 42.0, 294.0)
	_ask_says.add_sibling(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for name: String in names:
		var b := _button(list, CustomPlaybook.ALL_PLAYS if name == "" else name, _use.bind(name))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 38
		if name != "" and not book.suits(name, defense):
			b.text += "   (nothing for %s yet)" % ("defense" if defense else "offense")
		if name == book.used(defense):
			b.text += "   (in use)"
			MenuShell.focus_soon(b)


func _use(name: String) -> void:
	_close()
	var err := book.use_playbook(name, defense)
	_say(err if err != "" else "You play %s from %s." % ["defense" if defense else "offense", ("every call" if defense else "every play") if name == "" else name])


## Asks for a name: for a new playbook, or for the one in use.
func _name_playbook(old: bool) -> void:
	_close()
	var name_box := LineEdit.new()
	name_box.max_length = CustomPlaybook.MAX_NAME
	name_box.text = book.used(defense) if old else CustomPlaybook.free_name(book.playbooks, "My Playbook")
	name_box.select_all_on_focus = true
	name_box.keep_editing_on_text_submit = true
	var answers := []
	if old:
		answers = [["Rename", func() -> void: _call_playbook(name_box.text)]]
	else:
		answers = [["Start empty", func() -> void: _make(name_box.text, false)], ["Start with every play", func() -> void: _make(name_box.text, true)]]
	name_box.text_submitted.connect(func(_to: String) -> void: (answers[0][1] as Callable).call())
	answers.append(["Cancel", _close])
	_question("Rename %s" % book.used(defense) if old else "New playbook",
		"The plays in it stay the same." if old else "Start empty and add plays to it, or start with every play and take some out.", answers, name_box)


func _make(name: String, full: bool) -> void:
	name = name.strip_edges()
	var its_plays: Array = []
	if full:
		its_plays = (_sides[0] + _sides[1]).filter(func(p: Variant) -> bool: return p.own or not p.id in book.hidden)
	var err := book.make_playbook(name, its_plays)
	if err == "":
		err = book.use_playbook(name, defense)
	_named_it(err, "%s is made." % name)


func _call_playbook(to: String) -> void:
	_named_it(book.rename_playbook(book.used(defense), to), "The playbook is called %s." % to.strip_edges())


## Closes the question, or keeps it up to say what was wrong with the name.
func _named_it(err: String, done: String) -> void:
	if err != "":
		_wrong(err)
		return
	_close()
	_say(done)


func _ask_delete_playbook() -> void:
	_close()
	_question("Delete %s?" % book.used(defense), "The plays in it stay. You go back to playing from every play.", [["Delete", _delete_playbook], ["Cancel", _close]])


func _delete_playbook() -> void:
	var name := book.used(defense)
	_close()
	var err := book.remove_playbook(name)
	_say(err if err != "" else "%s is deleted." % name)


func leave() -> void:
	exit_requested.emit()


# ------------------------------------------------------------------ questions

## Puts a question over the page: what to answer as [[words, action], ...].
## The cursor starts in `box`, a place to type, or without one on the last
## answer. Back closes it.
func _question(head: String, says: String, answers: Array, box: LineEdit = null) -> void:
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
	v.custom_minimum_size.x = 480
	v.add_child(Look.label(head.to_upper(), 24, Look.WHITE, Look.display))
	_ask_says = Look.label(says, 16, Look.SOFT)
	v.add_child(_ask_says)
	if box != null:
		v.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for a: Array in answers:
		var b := _button(row, a[0], a[1])
		b.custom_minimum_size = Vector2(96, 38)
		if box == null:
			MenuShell.focus_soon(b)
	if box != null:
		# A box that is typed in keeps the arrow keys to itself, and from a
		# controller Down would go to whichever answer is nearest its middle.
		var first := row.get_child(0) as Button
		box.gui_input.connect(func(e: InputEvent) -> void:
			if e.is_action_pressed("ui_down"):
				box.accept_event()
				first.grab_focus())
		MenuShell.focus_soon(box)


## Says why an answer will not do.
func _wrong(err: String) -> void:
	_ask_says.text = err
	_ask_says.add_theme_color_override("font_color", Look.GOLD)


func _close() -> void:
	if _ask == null:
		return
	_ask.queue_free()
	_ask = null
	_main.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_focus_play()


# -------------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or designer == null or designer.visible or not InputSetup.hears(e):
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ask != null:
			_close()
		elif get_viewport().gui_get_focus_owner() in _under():
			(_rows[_chosen] as Control).grab_focus()
		else:
			leave()
		return
	if _ask != null:
		return
	for act: Array in [["designer_prev", show_side.bind(not defense)], ["designer_next", show_side.bind(not defense)], ["btn_west", toggle if book.used(defense) == "" else put], ["btn_north", new_play]]:
		if e.is_action_pressed(act[0]):
			get_viewport().set_input_as_handled()
			(act[1] as Callable).call()
			return
