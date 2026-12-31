class_name MenuRow
extends Button
## A line of a menu: an icon, what it does, and at the right either the value
## it changes or an arrow. The one that is chosen is lit.
##
## `text` is what it says. "Your team:   Rivermen" is shown as a setting, with
## the value at the right.

const HEIGHT := 58.0

var picture: Texture2D
var _lit := 0.0


static func make(says: String, icon_name: String, action: Callable) -> MenuRow:
	var r := MenuRow.new()
	r.text = says
	r.picture = Look.icon(icon_name) if icon_name != "" else null
	r.custom_minimum_size = Vector2(0, HEIGHT)
	r.clip_text = true
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		r.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	# It draws its own words, below.
	for state: String in ["", "hover_", "pressed_", "hover_pressed_", "focus_", "disabled_"]:
		r.add_theme_color_override("font_%scolor" % state, Color(0, 0, 0, 0))
	if action.is_valid():
		r.pressed.connect(action)
	return r


func _ready() -> void:
	focus_entered.connect(set_process.bind(true))
	focus_exited.connect(set_process.bind(true))


## Moving the mouse over it chooses it, as the arrows would. A mouse that is
## only lying there does not.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative != Vector2.ZERO:
		if not has_focus() and focus_mode != Control.FOCUS_NONE:
			grab_focus()


func _process(delta: float) -> void:
	var want := 1.0 if has_focus() else 0.0
	_lit = move_toward(_lit, want, delta * 9.0)
	queue_redraw()
	if _lit == want:
		set_process(false)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(Look.PANEL, 0.80))
	if _lit > 0.0:
		var a := Color(Look.CRIMSON, _lit)
		var deep := Color(Look.CRIMSON.lerp(Look.CRIMSON_DEEP, 0.75 if button_pressed or is_pressed() else 0.45), _lit)
		Look.shaded(self, r, a, deep)
		draw_rect(Rect2(0, 0, 5, size.y), Color(1, 1, 1, _lit))
	draw_rect(r.grow(-0.5), Color(Look.LINE, 0.75).lerp(Look.CRIMSON_EDGE, _lit), false, 1.0)
	var ink := Look.SOFT.lerp(Color.WHITE, _lit)
	if disabled:
		ink = Color(Look.DIM, 0.6)
	var x := 22.0
	if picture != null:
		draw_texture_rect(picture, Rect2(x, (size.y - 28.0) / 2.0, 28, 28), false, ink)
		x += 46.0
	var parts := text.split(":   ", true, 1)
	var fs := 21
	var base := size.y / 2.0 + Look.heavy.get_ascent(fs) / 2.0 - Look.heavy.get_descent(fs) / 2.0
	var ink_main := Color(Look.WHITE, 0.45) if disabled else Look.WHITE
	var head := parts[0].to_upper()
	if parts.size() > 1:
		var said := Look.heavy.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(Look.heavy, Vector2(x, base - 1.0), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		var room := size.x - 20.0 - x - said - 16.0
		draw_string(Look.heavy, Vector2(x + said + 16.0, base), parts[1], HORIZONTAL_ALIGNMENT_RIGHT, room, fs, ink_main)
		return
	draw_string(Look.heavy, Vector2(x, base), head, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 48.0, fs, ink_main)
	var c := Vector2(size.x - 28.0 + 3.0 * _lit, size.y / 2.0)
	draw_polyline(PackedVector2Array([c + Vector2(-4, -7), c + Vector2(3, 0), c + Vector2(-4, 7)]), Color(ink, 0.5 + 0.5 * _lit), 2.2, true)
