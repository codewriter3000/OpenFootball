class_name FrUI
extends RefCounted
## Small builders for the franchise screens, so every page looks alike and
## every control can be reached from the keyboard or a controller.

const GOLD := Look.GOLD
const SOFT := Look.SOFT
const DIM := Look.DIM
const BAD := Look.BAD
const GOOD := Look.GOOD
const SWATCH_EDGE := Color(1, 1, 1, 0.4)
const FONT := 15


static func label(parent: Node, text: String, size: int = FONT, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if parent != null:
		parent.add_child(l)
	return l


## A label that wraps to the width it is given.
static func note(parent: Node, text: String, color: Color = SOFT, size: int = 14) -> Label:
	var l := label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func heading(parent: Node, text: String) -> Label:
	var l := label(parent, text, 21)
	l.add_theme_font_override("font", Look.display)
	return l


## `key` names the button so it can be given the focus back after the page
## has been rebuilt; it defaults to the text.
static func button(parent: Node, text: String, action: Callable, key: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", FONT)
	b.custom_minimum_size = Vector2(0, 32)
	b.set_meta("key", key if key != "" else text)
	if action.is_valid():
		b.pressed.connect(action)
	if parent != null:
		parent.add_child(b)
	return b


static func hbox(parent: Node, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	if parent != null:
		parent.add_child(h)
	return h


static func vbox(parent: Node, sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	if parent != null:
		parent.add_child(v)
	return v


static func gap(parent: Node, height: float = 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	parent.add_child(c)
	return c


## Takes up whatever room is left in a row or column.
static func fill(parent: Node) -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c


static func box_style(color: Color, pad: int = 12, radius: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


static func panel(parent: Node, color: Color = Color(Look.RAISED, 0.55), pad: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(color, pad))
	if parent != null:
		parent.add_child(p)
	return p


## A column that scrolls when it is too long, and follows the focus.
static func scroll(parent: Node, sep: int = 6) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var v := vbox(s, sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func swatch(parent: Node, color: Color, size: Vector2 = Vector2(16, 16)) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# A thin edge, or a navy team would vanish into the navy panel.
	var edge := ReferenceRect.new()
	edge.editor_only = false
	edge.border_color = SWATCH_EDGE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(edge)
	if parent != null:
		parent.add_child(c)
	return c


## "Title            [-]  value  [+]". `step` is called with -1 or +1.
static func stepper(parent: Node, title: String, value: String, step: Callable, key: String, locked: bool = false, title_width: float = 380.0, value_width: float = 90.0) -> HBoxContainer:
	var row := hbox(parent)
	var l := label(row, title)
	l.custom_minimum_size.x = title_width
	var minus := button(row, "−", step.bind(-1), key + " -")
	minus.custom_minimum_size.x = 36
	minus.disabled = locked
	var v := label(row, value, FONT, GOLD)
	v.custom_minimum_size.x = value_width
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus := button(row, "+", step.bind(1), key + " +")
	plus.custom_minimum_size.x = 36
	plus.disabled = locked
	return row


## A stepper whose number can also be typed in. `set_to` is called with the new
## number, between `low` and `high`: by Enter, on leaving the box, and by the
## buttons, which count from what is in the box. Anything that is not a number
## puts the old one back.
static func number_stepper(parent: Node, title: String, value: int, low: int, high: int, set_to: Callable, key: String, title_width: float = 380.0, value_width: float = 90.0) -> LineEdit:
	var row := hbox(parent)
	label(row, title).custom_minimum_size.x = title_width
	var box := LineEdit.new()
	var now := [value]               # in an array, for the functions below to share
	var enter := func(by: int = 0) -> void:
		var text := box.text.strip_edges()
		var n := clampi((int(text) if text.is_valid_int() else int(now[0])) + by, low, high)
		box.text = str(n)
		if n != now[0]:
			now[0] = n
			set_to.call(n)
		elif box.has_focus():
			box.select_all()         # ready for another try
	button(row, "−", enter.bind(-1), key + " -").custom_minimum_size.x = 36
	box.text = str(value)
	box.max_length = str(high).length()
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.select_all_on_focus = true
	box.keep_editing_on_text_submit = true
	box.custom_minimum_size.x = value_width
	box.add_theme_color_override("font_color", GOLD)
	box.tooltip_text = "%d to %d" % [low, high]
	box.set_meta("key", key)
	box.text_submitted.connect(func(_text: String) -> void: enter.call())
	box.focus_exited.connect(enter)
	row.add_child(box)
	button(row, "+", enter.bind(1), key + " +").custom_minimum_size.x = 36
	return box


## A button that reads "Title:   value" and moves to the next value when pressed.
static func choice(parent: Node, title: String, value: String, next: Callable, key: String, locked: bool = false) -> Button:
	var b := button(parent, "%s:   %s" % [title, value], next, key)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = locked
	return b


## A drop-down list. `chosen` is called with the number of the item picked.
static func pick(parent: Node, items: Array, now: int, chosen: Callable, key: String) -> OptionButton:
	var o := OptionButton.new()
	for item: String in items:
		o.add_item(item)
	o.select(now)
	o.fit_to_longest_item = false
	o.clip_text = true
	o.add_theme_font_size_override("font_size", FONT)
	o.custom_minimum_size = Vector2(120, 32)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.set_meta("key", key)
	o.item_selected.connect(chosen)
	parent.add_child(o)
	return o


static func problems(parent: Node, lines: Array) -> void:
	points(parent, lines, BAD)


## A list of points, cut short when it is very long.
static func points(parent: Node, lines: Array, color: Color, most: int = 40) -> void:
	for i in mini(lines.size(), most):
		note(parent, "•  %s" % lines[i], color)
	if lines.size() > most:
		note(parent, "•  And %d more like these." % (lines.size() - most), color)


## A table with a row cursor. `titles` and `widths` run in step; a width of 0
## lets the column stretch.
static func table(parent: Node, titles: Array, widths: Array) -> Tree:
	var t := Tree.new()
	t.columns = titles.size()
	t.column_titles_visible = true
	t.hide_root = true
	t.select_mode = Tree.SELECT_ROW
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_font_size_override("title_button_font_size", 13)
	t.add_theme_font_override("title_button_font", Look.heavy)
	for i in titles.size():
		t.set_column_title(i, titles[i])
		t.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
		var w := float(widths[i])
		t.set_column_expand(i, w <= 0.0)
		if w > 0.0:
			t.set_column_custom_minimum_width(i, int(w))
	t.create_item()
	parent.add_child(t)
	return t


static func team_tag(parent: Node, team: FranchiseTeam, size: int = FONT, color: Color = Color.WHITE) -> HBoxContainer:
	var row := hbox(parent, 4)
	swatch(row, team.primary, Vector2(10, 16))
	swatch(row, team.secondary, Vector2(6, 16))
	label(row, " %s" % team.full_name(), size, color)
	return row


## The ratings that matter at a player's position, as one line.
static func ratings_line(p: PlayerData) -> String:
	var parts: Array[String] = []
	var w: Dictionary = Ratings.WEIGHTS.get(p.pos, {})
	for key: String in w:
		parts.append("%s %d" % [key.capitalize(), int(p.get(key))])
	return "   ".join(parts)
