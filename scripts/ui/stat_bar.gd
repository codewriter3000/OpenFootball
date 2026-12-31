class_name StatBar
extends Control
## One figure for both teams: what it is in the middle, each team's at its own
## edge, and under them a bar split between the two in their colours.

var what := ""
var much: Array = [0, 0]
var says: Array = ["0", "0"]
var tints: Array = [Color.WHITE, Color.GRAY]


func _init() -> void:
	custom_minimum_size = Vector2(0, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var base := size.y / 2.0 + 4.0
	draw_string(Look.body, Vector2(0, base), what, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Look.SOFT)
	for side in 2:
		var ahead: bool = much[side] > much[1 - side]
		draw_string(Look.heavy, Vector2(0, base + 1.0), says[side], HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT,
			size.x, 24, Look.WHITE if ahead or much[0] == much[1] else Look.DIM)
	var y := base + 10.0
	var a := maxf(0.0, much[0])
	var b := maxf(0.0, much[1])
	if a + b <= 0.0:
		draw_rect(Rect2(0, y, size.x, 4), Color(Look.LINE, 0.6))
		return
	var cut := size.x * a / (a + b)
	draw_rect(Rect2(0, y, maxf(0.0, cut - 2.0), 4), _bright(tints[0]))
	draw_rect(Rect2(cut + 2.0, y, maxf(0.0, size.x - cut - 2.0), 4), _bright(tints[1]))


## A dark team colour would be lost on the panel.
static func _bright(c: Color) -> Color:
	return c if c.get_luminance() > 0.12 else c.lerp(Color.WHITE, 0.35)
