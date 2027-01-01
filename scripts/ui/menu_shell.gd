class_name MenuShell
extends Control
## The frame of a full-screen menu: the stadium behind, the name of the game at
## the top left, the choices in a column at the left, a panel at the lower
## right that says more about the one that is chosen, and the prompts along the
## bottom. With no picture it is laid over whatever is there, for a pause.

const EDGE := 56.0
const COLUMN := 470.0
const DETAIL := 600.0
const FOOT := 58.0

var hold: VBoxContainer          # where the choices are, centred up and down
var column: VBoxContainer        # the choices go here
var foot: Control                # the bar along the bottom
var prompts: PromptBar
var _detail: PanelContainer
var _head: Label
var _meta: Label
var _says: Label
var _extra: VBoxContainer
var _go: Button
var _rule: ColorRect
var _hint: PromptBar
var _act := Callable()


func _init(art: String = "hero", words: String = "OPEN FOOTBALL", small: String = "Open source  •  MIT license") -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Look.backdrop(art, true) if art != "" else Look.veil())
	add_child(brand(words))

	# Centred between the title and the bar at the bottom.
	hold = VBoxContainer.new()
	hold.alignment = BoxContainer.ALIGNMENT_CENTER
	hold.anchor_bottom = 1.0
	hold.offset_left = EDGE
	hold.offset_right = EDGE + COLUMN
	hold.offset_top = 112.0
	hold.offset_bottom = -FOOT - 18.0
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hold)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	hold.add_child(column)
	_build_detail()
	foot = Control.new()
	foot.anchor_top = 1.0
	foot.anchor_right = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_top = -FOOT
	add_child(foot)
	prompts = fill_foot(foot, small)


## The game's mark and name, or the name of an inner screen.
static func brand(words: String = "OPEN FOOTBALL") -> Control:
	var row := HBoxContainer.new()
	row.position = Vector2(EDGE, 34)
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark(52.0))
	row.add_child(Look.label(words, 42, Color.WHITE, Look.display))
	return row


## The football in its crimson square.
static func mark(high: float) -> Control:
	var box := PanelContainer.new()
	var sb := Look.box(Look.CRIMSON, roundi(high * 0.17), Look.CRIMSON_EDGE)
	sb.set_content_margin_all(high * 0.15)
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size = Vector2(high, high)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.texture = Look.icon("football" if high <= 64.0 else "football_large")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	box.add_child(pic)
	return box


## Fills a bar along the bottom: a rule, a line of small print, the prompts.
static func fill_foot(bar: Control, small: String) -> PromptBar:
	var back := ColorRect.new()
	back.color = Color(Look.NAVY, 0.88)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(back)
	var rule := ColorRect.new()
	rule.color = Look.LINE
	rule.anchor_right = 1.0
	rule.offset_bottom = 1.0
	bar.add_child(rule)
	var print_ := Look.label(small.to_upper(), 13, Look.DIM, Look.strong)
	print_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	print_.offset_left = EDGE
	print_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(print_)
	var p := PromptBar.new()
	p.centred = true
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(p)
	return p


func _build_detail() -> void:
	_detail = PanelContainer.new()
	_detail.add_theme_stylebox_override("panel", Look.panel(0.88, 22))
	_detail.anchor_left = 1.0
	_detail.anchor_right = 1.0
	_detail.anchor_top = 1.0
	_detail.anchor_bottom = 1.0
	_detail.offset_left = -EDGE - DETAIL
	_detail.offset_right = -EDGE
	_detail.offset_bottom = -FOOT - 24.0
	_detail.offset_top = _detail.offset_bottom
	_detail.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_detail.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_detail.custom_minimum_size = Vector2(DETAIL, 0)
	add_child(_detail)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_detail.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	_head = Look.label("", 28, Color.WHITE, Look.display)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	_meta = Look.label("", 15, Look.SOFT, Look.strong)
	_meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_meta)
	_says = Look.label("", 17, Look.SOFT)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size = Vector2(DETAIL - 44.0, 0)
	v.add_child(_says)
	_extra = VBoxContainer.new()
	v.add_child(_extra)
	_rule = ColorRect.new()
	_rule.color = Color(Look.LINE, 0.8)
	_rule.custom_minimum_size = Vector2(0, 1)
	v.add_child(_rule)
	var last := HBoxContainer.new()
	v.add_child(last)
	_go = Button.new()
	_go.focus_mode = Control.FOCUS_NONE
	_go.icon = Look.icon("play")
	_go.expand_icon = false
	_go.add_theme_constant_override("icon_max_width", 16)
	_go.add_theme_constant_override("h_separation", 9)
	_go.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_go.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed"]:
		var fill: Color = {"normal": Look.CRIMSON, "hover": Look.CRIMSON.lightened(0.12), "pressed": Look.CRIMSON_DEEP}[state]
		var pill := Look.box(fill, 18, Look.CRIMSON_EDGE)
		pill.content_margin_left = 16
		pill.content_margin_right = 20
		pill.content_margin_top = 5
		pill.content_margin_bottom = 5
		_go.add_theme_stylebox_override(state, pill)
	_go.pressed.connect(func() -> void:
		if _act.is_valid():
			_act.call())
	last.add_child(_go)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(gap)
	_hint = PromptBar.new()
	_hint.items = [["south", "Select"]]
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	last.add_child(_hint)
	_detail.visible = false


## What the panel says. No action, no button; `extra` goes under the words.
func detail(head: String, meta: String, says: String, go: String = "", act := Callable(), extra: Control = null) -> void:
	_detail.visible = head != ""
	_head.text = head.to_upper()
	_meta.text = meta.to_upper()
	_says.text = says
	_says.visible = says != ""
	_act = act
	_go.text = go
	(_go.get_parent() as Control).visible = go != ""
	_rule.visible = go != ""
	for c: Node in _extra.get_children():
		_extra.remove_child(c)
		c.queue_free()
	_extra.visible = extra != null
	if extra != null:
		_extra.add_child(extra)
	# It grows from the bottom edge up, and has to be told when it may shrink.
	# Not with reset_size(), which holds the top edge still instead.
	_detail.offset_bottom = -FOOT - 24.0
	_detail.offset_top = _detail.offset_bottom


func clear() -> void:
	for c: Node in column.get_children():
		column.remove_child(c)
		c.queue_free()


## A line over the choices of an inner page.
func title(text: String, says: String = "") -> void:
	var l := Look.label(text.to_upper(), 32, Color.WHITE, Look.display)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(l)
	if says != "":
		note(says)
	space(8)


func note(text: String, size: int = 17, col: Color = Look.SOFT) -> Label:
	var l := Look.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(l)
	return l


func space(high: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, high)
	column.add_child(c)


func row(text: String, icon: String, action: Callable) -> MenuRow:
	var r := MenuRow.make(text, icon, action)
	column.add_child(r)
	return r


## Deferred: what is to have the focus is not laid out yet. It may be gone again
## by then (two page changes in one frame), so check first.
static func focus_soon(c: Control) -> void:
	(func() -> void:
		if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
			c.grab_focus()).call_deferred()
