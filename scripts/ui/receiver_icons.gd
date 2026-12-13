class_name ReceiverIcons
extends Control
## Floating button icons above each eligible receiver, shown before the snap
## and while the quarterback still has the ball. They show the passer's own
## buttons: keys, Xbox letters, or PlayStation shapes.

var game: FootballMatch
var camera: Camera3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _showing() -> bool:
	if game == null or game.play == null or game.play.kind != "pass":
		return false
	# With a person on defense and the computer throwing, the icons would only
	# tell the defender it is a pass.
	if not game.is_human(game.input) and game.is_human(game.def_input):
		return false
	if game.state == FootballMatch.State.PRE_SNAP:
		return true
	if game.state != FootballMatch.State.LIVE:
		return false
	return game.phase in [FootballMatch.Phase.SNAP, FootballMatch.Phase.MESH, FootballMatch.Phase.QB]


func _draw() -> void:
	if not _showing() or camera == null:
		return
	var style := Glyphs.Style.KEYBOARD
	var human := game.input as HumanInput
	if human != null:
		style = human.style()
	var font := ThemeDB.fallback_font
	var ink := Color(0.05, 0.05, 0.08)
	for i in game.receivers.size():
		var r: Player = game.receivers[i]
		if r == null:
			continue
		var world := r.global_position + Vector3(0, 2.75, 0)
		if camera.is_position_behind(world):
			continue
		var p := camera.unproject_position(world)
		var col: Color = FC.BUTTON_COLORS[i]
		var radius := 15.0
		draw_circle(p, radius + 2.5, Color(0, 0, 0, 0.75))
		draw_circle(p, radius, col)
		if style == Glyphs.Style.PLAYSTATION and i < 4:
			_shape(i, p, ink)
			continue
		var text := Glyphs.receiver(i, style)
		var fs := 18 if text.length() == 1 else 14
		var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, p + Vector2(-ts.x * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## The PlayStation face buttons, drawn rather than typed so they do not
## depend on the font having them. Index order: square, cross, circle, triangle.
func _shape(index: int, p: Vector2, ink: Color) -> void:
	var s := 7.0
	match index:
		0:
			draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), ink, false, 2.5)
		1:
			draw_line(p - Vector2(s, s), p + Vector2(s, s), ink, 2.5, true)
			draw_line(p + Vector2(-s, s), p + Vector2(s, -s), ink, 2.5, true)
		2:
			draw_arc(p, s + 1.0, 0.0, TAU, 24, ink, 2.5, true)
		3:
			var a := p + Vector2(0, -s - 1.5)
			var b := p + Vector2(s + 1.5, s - 0.5)
			var c := p + Vector2(-s - 1.5, s - 0.5)
			draw_polyline(PackedVector2Array([a, b, c, a]), ink, 2.5, true)
