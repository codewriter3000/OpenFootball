class_name PromptBar
extends Control
## Which buttons do what here, drawn as the keys or the buttons of whatever was
## used last. Give it pairs of a control and what it does:
## [["move", "Navigate"], ["south", "Select"], ["east", "Back"]].

const KEYS := {"move": "↑↓", "across": "←→", "south": "ENTER", "east": "ESC", "west": "J", "north": "I", "bumpers": "Q / E"}
const FS := 13

static var device := -1             # a controller, or -1 for the keyboard

var items: Array = []:
	set(v):
		items = v
		_resize()
var centred := false
var _style := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The style of the device used last.
static func style() -> int:
	return Glyphs.style_for(InputSetup.DEV_KEYBOARD if device < 0 else device)


func _process(_d: float) -> void:
	if _style != style():
		_style = style()
		_resize()


func _resize() -> void:
	var w := 0.0
	for it: Array in items:
		w += _cap(it[0]) + 7.0 + _wide(it[1]) + 22.0
	custom_minimum_size = Vector2(maxf(w - 22.0, 0.0), 26)
	queue_redraw()


func _wide(s: String) -> float:
	return Look.strong.get_string_size(s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x


func _name(control: String) -> String:
	if style() == Glyphs.Style.KEYBOARD:
		return KEYS.get(control, Glyphs.label(control, 0))
	return "" if control in ["move", "across"] else Glyphs.label(control, style())


func _round(control: String) -> bool:
	return style() != Glyphs.Style.KEYBOARD and control in ["south", "east", "west", "north", "move", "across"]


func _cap(control: String) -> float:
	return 24.0 if _round(control) else maxf(24.0, _wide(_name(control)) + 14.0)


func _draw() -> void:
	var x := (size.x - custom_minimum_size.x) / 2.0 if centred else 0.0
	var mid := size.y / 2.0
	var base := mid + (Look.strong.get_ascent(FS) - Look.strong.get_descent(FS)) / 2.0
	for it: Array in items:
		var w := _cap(it[0])
		if _round(it[0]):
			_pad_button(it[0], Vector2(x + 12.0, mid))
		else:
			draw_style_box(Look.box(Look.RAISED, 4, Look.DIM), Rect2(x, mid - 11.0, w, 22.0))
			var says := _name(it[0])
			draw_string(Look.strong, Vector2(x, base), says, HORIZONTAL_ALIGNMENT_CENTER, w, FS, Look.WHITE)
		x += w + 7.0
		draw_string(Look.strong, Vector2(x, base), String(it[1]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Look.SOFT)
		x += _wide(it[1]) + 22.0


func _pad_button(control: String, c: Vector2) -> void:
	if control in ["move", "across"]:
		for flat: bool in [true, false]:
			var on := (control == "across") == flat
			var s := Vector2(20, 7) if flat else Vector2(7, 20)
			draw_rect(Rect2(c - s / 2.0, s), Look.WHITE if on else Look.LINE)
		return
	var col: Color = {"south": Color("6fd48a"), "east": Color("ff7676"), "west": Color("6db3ff"), "north": Color("ffd65c")}[control]
	if style() == Glyphs.Style.XBOX:
		draw_circle(c, 11.0, col, true, -1.0, true)
		var fs := 14
		var base := c.y + (Look.heavy.get_ascent(fs) - Look.heavy.get_descent(fs)) / 2.0
		draw_string(Look.heavy, Vector2(c.x - 11.0, base), Glyphs.label(control, style()), HORIZONTAL_ALIGNMENT_CENTER, 22, fs, Look.NAVY)
		return
	draw_circle(c, 11.0, Look.RAISED, true, -1.0, true)
	draw_circle(c, 11.0, Look.DIM, false, 1.0, true)
	match control:
		"south":
			draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), Color("8fb4ff"), 2.0, true)
			draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), Color("8fb4ff"), 2.0, true)
		"east":
			draw_circle(c, 4.5, Color("ff7676"), false, 2.0, true)
		"west":
			draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Color("f29ad0"), false, 2.0)
		"north":
			draw_polyline(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 4), c + Vector2(-5, 4), c + Vector2(0, -5)]), Color("6fd4b4"), 2.0, true)
