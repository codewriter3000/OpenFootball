class_name SlidersScreen
extends Control
## The Custom Sliders page of the creation center: every number in
## TuningCatalog, by the file it is in, and the sets of them that are kept on
## disk (see Tuning).
##
## Everything here works from the keyboard, the mouse or any controller. Left and
## right move a slider, so they cannot lead out of the list. Back does: from a
## slider to the files, from there to the buttons along the top, and then out.
## Going along the files shows the sliders of each, and right or select goes in.

signal exit_requested

const SIDE := 236.0              # how wide the list of files is, in pixels
const NOTES_SHOWN := 8           # lines about a file that could not be used

var file := ""                   # the one whose sliders are up
var _main: Control               # everything but a question that is asked
var _status: Label
var _bar: HBoxContainer
var _files := {}                 # file -> its button
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _head: Label
var _where: Label
var _says: Label
var _facts: Label
var _prompts: PromptBar
var _ask: Control                # the question that is up, or null
var _ask_back := Callable()      # what Back does to it
var _return_to: Control          # what had the focus before it
var _word := ""                  # the last thing there was to say
var _chosen: SliderRow


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Look.backdrop("bowl", false))
	_main = Control.new()
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	_main.add_child(MenuShell.brand("CUSTOM SLIDERS"))
	_bar = HBoxContainer.new()
	_bar.anchor_left = 1.0
	_bar.anchor_right = 1.0
	_bar.offset_right = -MenuShell.EDGE
	_bar.offset_top = 42.0
	_bar.offset_bottom = 78.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.add_theme_constant_override("separation", 8)
	_main.add_child(_bar)
	for b: Array in [["Save", save], ["Save as", save_as], ["Load", load_set], ["Reset all", reset_all], ["Open folder", open_folder], ["Back", leave]]:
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
	var side := _scroller(_panel(body, 10))
	(side.get_parent().get_parent() as Control).custom_minimum_size.x = SIDE
	var folder := ""
	for f: String in Tuning.files():
		if f.get_base_dir() != folder:
			folder = f.get_base_dir()
			side.add_child(Look.label("  " + Tuning.spoken(folder).to_upper(), 13, Look.DIM, Look.heavy))
		var b := _button(side, "", _go_in.bind(f))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size.y = 32
		b.focus_entered.connect(_look_at.bind(f))
		_files[f] = b
	var top_file: Button = _files[Tuning.files()[0]]
	top_file.focus_neighbor_top = top_file.get_path_to(_bar.get_child(0))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	var list := _panel(right, 10)
	(list.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows = _scroller(list)
	_scroll = _rows.get_parent()
	var about := _panel(right, 14)
	(about.get_parent() as Control).custom_minimum_size.y = 118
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
	_says.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.add_child(_says)
	_where = Look.label("", 13, Look.DIM)
	about.add_child(_where)

	var foot := Control.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -MenuShell.FOOT
	_main.add_child(foot)
	_prompts = MenuShell.fill_foot(foot, "")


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


func _button(on: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(action)
	on.add_child(b)
	return b


# ------------------------------------------------------------------ the page

## Comes up on the file that was up last, in the list of them.
func enter() -> void:
	_close()
	_word = ""
	_look_at_file()
	show_file(file if file != "" else String(Tuning.files()[0]), "", false)
	MenuShell.focus_soon(_files[file])


## Puts up the sliders of one file, on the one called `id` if there is one. The
## cursor goes there too, unless it is to stay where it is.
func show_file(f: String, id: String = "", go_in: bool = true) -> void:
	file = f
	_chosen = null
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var first: SliderRow = null
	for d in Tuning.in_file(f):
		var r := SliderRow.make(d)
		_rows.add_child(r)
		r.focus_entered.connect(_choose.bind(r))
		r.moved.connect(_moved)
		r.refused.connect(_say)
		if first == null or d.id == id:
			first = r
	_scroll.scroll_vertical = 0
	_choose(first)
	_refresh()
	var b: Button = _files[f]
	(b.get_parent().get_parent() as ScrollContainer).ensure_control_visible(b)
	var save_button: Button = _bar.get_child(0)
	save_button.focus_neighbor_left = save_button.get_path_to(b)
	if go_in:
		MenuShell.focus_soon(first)


## The cursor has come to a file in the list.
func _look_at(f: String) -> void:
	if f != file:
		show_file(f, "", false)


## From the list of files to the sliders of one, on the one that was left.
func _go_in(f: String) -> void:
	_look_at(f)
	MenuShell.focus_soon(_chosen)


func _choose(r: SliderRow) -> void:
	_chosen = r
	var d := r.dial
	_head.text = d.title()
	_says.text = d.says + "."
	_facts.text = "Default %s   ·   %s to %s" % [d.show(d.standard), d.show(d.low), d.show(d.high)]
	_where.text = "scripts/%s.gd   ·   %s" % [d.file, " / ".join([d.name] + d.words)]


func _moved() -> void:
	_word = ""
	_refresh()


func _say(what: String) -> void:
	_word = what
	_refresh()


func _refresh() -> void:
	var n := Tuning.count_changed()
	var line := "Set:  %s   ·   %s" % [Tuning.in_use if Tuning.in_use != "" else "Default sliders",
			"nothing changed" if n == 0 else "%d changed" % n]
	if Tuning.unsaved():
		line += "   ·   not saved"
	if _word != "":
		line += "   ·   " + _word
	_status.text = line
	_status.add_theme_color_override("font_color", Look.GOLD if Tuning.unsaved() or _word != "" else Look.SOFT)
	for f: String in _files:
		var b: Button = _files[f]
		var own := Tuning.count_changed(f)
		b.text = Tuning.spoken(f.get_file()) + ("  (%d)" % own if own > 0 else "")
		var up := Look.button_box(Look.CRIMSON_DEEP, Look.CRIMSON_EDGE) if f == file else Look.button_box(Color(Look.RAISED, 0.5), Color(Look.LINE, 0.3))
		b.add_theme_stylebox_override("normal", up)
		b.add_theme_color_override("font_color", Look.GOLD if own > 0 else Look.WHITE)


## All of it again, after a set has been taken up.
func _again() -> void:
	show_file(file, _chosen.dial.id if is_instance_valid(_chosen) else "")


func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	var items := [["move", "Navigate"], ["south", "Select"], ["east", "Back"]]
	if _ask == null:
		items = [["bumpers", "Change file"], ["north", "Save"], ["south", "Select"], ["east", "Back"]]
		if _on_row() != null:
			items = [["across", "Adjust"], ["west", "Reset one"], ["bumpers", "Change file"], ["north", "Save"], ["east", "File list"]]
			if PromptBar.device < 0:
				items.insert(1, ["south", "Type"])
		elif _on_file():
			items = [["move", "Choose file"], ["south", "Go to sliders"], ["north", "Save"], ["east", "Top buttons"]]
	if _prompts.items != items:
		_prompts.items = items


func _on_row() -> SliderRow:
	var on := get_viewport().gui_get_focus_owner()
	return (on if on is SliderRow else on.get_parent() if on != null else null) as SliderRow


func _on_file() -> bool:
	return get_viewport().gui_get_focus_owner() in _files.values()


# ------------------------------------------------------------- the sets on disk

func save() -> void:
	if Tuning.in_use == "":
		save_as()
	elif Tuning.changed_outside():
		_question("The file has been changed", "%s was edited outside the game since it was read. Saving writes over those changes." % Tuning.file_of(Tuning.in_use).get_file(),
				[["Save over it", _write.bind(Tuning.in_use)], ["Cancel", _close]], 1)
	else:
		_write(Tuning.in_use)


func _write(called: String) -> void:
	_close()
	var wrong := Tuning.save(called)
	_say(wrong if wrong != "" else "Saved.")


## Asks for a name and saves under it.
func save_as() -> void:
	var name_box := LineEdit.new()
	name_box.max_length = Tuning.LONGEST_NAME
	name_box.text = _free_name()
	name_box.select_all_on_focus = true
	var go := func() -> void:
		var called := Tuning.clean_name(name_box.text)
		if called == "":
			name_box.grab_focus()
		elif FileAccess.file_exists(Tuning.file_of(called)) and called != Tuning.in_use:
			_question("There is a set called %s" % called, "Saving under that name replaces it.", [["Replace it", _write.bind(called)], ["Cancel", _close]], 1)
		else:
			_write(called)
	name_box.text_submitted.connect(func(_t: String) -> void: go.call())
	_question("Save these sliders as", "The name of the set, and of its file.", [["Save", go], ["Cancel", _close]], 0, name_box)


## Something to call a set, for anyone without a keyboard at hand.
func _free_name() -> String:
	var have := Tuning.sets()
	var n := 1
	while "Custom %d" % n in have:
		n += 1
	return "Custom %d" % n


func load_set() -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var have := Tuning.sets()
	var names: Array = [""] + have
	for called: String in names:
		var b := _button(list, called if called != "" else "Default sliders", _take.bind(called))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 36
		if called == Tuning.in_use:
			b.text += "   (in use)"
	var says := "Any .yaml file in the sliders folder is listed here." if not have.is_empty() else "There are none yet. Save your own, or put a .yaml file in the sliders folder."
	_question("Load a set of sliders", says, [["Cancel", _close]], 0, list)


func _take(called: String) -> void:
	if Tuning.unsaved():
		_question("Drop your changes?", "What you have changed since the last save will be lost.", [["Drop them", _use.bind(called)], ["Cancel", _close]], 1)
	else:
		_use(called)


func _use(called: String) -> void:
	_close()
	Tuning.use(called)
	_word = "Loaded."
	_again()
	_tell_notes()


## What could not be used in the file that was read last, if anything.
func _tell_notes() -> void:
	if Tuning.notes.is_empty():
		return
	var lines := Tuning.notes.slice(0, NOTES_SHOWN)
	if Tuning.notes.size() > NOTES_SHOWN:
		lines.append("And %d more." % (Tuning.notes.size() - NOTES_SHOWN))
	_question("Not everything in the file could be used", "\n".join(lines), [["OK", _close]], 0)


func reset_all() -> void:
	if Tuning.count_changed() == 0:
		_say("Every slider is at its default already.")
		return
	_question("Reset every slider?", "All %d changed sliders go back to their defaults. The saved file stays as it is until you save." % Tuning.count_changed(),
			[["Reset all", _reset_all], ["Cancel", _close]], 1)


func _reset_all() -> void:
	_close()
	Tuning.reset_all()
	_word = "Every slider is at its default."
	_again()


func reset_one() -> void:
	var r := _on_row()
	if r != null:
		r.set_to(r.dial.standard)


func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(Tuning.dir)
	var at := ProjectSettings.globalize_path(Tuning.dir)
	_say(at)
	if DisplayServer.get_name() != "headless":
		OS.shell_open(at)


## Reads the set in use again if it was edited outside the game.
func _look_at_file() -> bool:
	if not Tuning.changed_outside():
		return false
	if Tuning.unsaved():
		_word = "The file was changed outside the game. Load takes that up, Save writes over it."
		return false
	Tuning.refresh()
	_word = "Read again: the file was changed."
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _main != null and is_visible_in_tree() and _ask == null:
		if _look_at_file():
			_again()
			_tell_notes()
		else:
			_refresh()


func leave() -> void:
	if not Tuning.unsaved():
		exit_requested.emit()
		return
	var out := func() -> void:
		_close()
		exit_requested.emit()
	var drop := func() -> void:
		Tuning.revert()
		out.call()
	var keep := func() -> void:
		_close()
		save()
	_question("Your changes are not saved", "You can play with them as they are, but they are gone when the game closes.",
			[["Save", keep], ["Play without saving", out], ["Drop them", drop], ["Cancel", _close]], 0)


# ------------------------------------------------------------------ questions

## Puts a question over the page: what to answer as [[words, action], ...], and
## `extra` between the words and the answers. Back answers with the last one.
func _question(head: String, says: String, answers: Array, focus: int, extra: Control = null) -> void:
	var before := get_viewport().gui_get_focus_owner()
	if _ask == null:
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
	if is_instance_valid(_return_to):
		MenuShell.focus_soon(_return_to)


# -------------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not InputSetup.hears(e):
		return
	var row := _on_row()
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ask != null:
			_ask_back.call()
		elif row != null and row.typing():
			row.finish(false)
		elif row != null:
			(_files[file] as Control).grab_focus()
		elif _on_file():
			(_bar.get_child(0) as Control).grab_focus()     # a long list has no short way up
		else:
			leave()
		return
	if _ask != null or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if _on_file() and e.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_go_in(file)
		return
	for act: Array in [["designer_prev", _step_file.bind(-1)], ["designer_next", _step_file.bind(1)], ["btn_west", reset_one], ["btn_north", save]]:
		if e.is_action_pressed(act[0]):
			get_viewport().set_input_as_handled()
			(act[1] as Callable).call()
			return


func _step_file(by: int) -> void:
	var all := Tuning.files()
	var f: String = all[posmod(all.find(file) + by, all.size())]
	if _on_file():
		(_files[f] as Control).grab_focus()
	else:
		show_file(f)
