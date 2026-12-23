class_name ReceiverIcons
extends Control
## Floating button icons above each eligible receiver, shown before the snap
## and while the quarterback still has the ball. They show the passer's own
## buttons: keys, Xbox letters, or PlayStation shapes.
##
## While a receiver's button is held a ring fills round his icon, through lob
## and touch to bullet. Once the ball is away, the man it is going to shows
## what was thrown and the three ways he can be told to catch it.

const PASS_NAMES := ["LOB", "TOUCH", "BULLET"]
const PASS_COLORS := [Color(0.55, 0.85, 1.0), Color(1.0, 0.86, 0.3), Color(1.0, 0.42, 0.32)]
## The catch buttons, as [receiver-button index, word, FC.CATCH_*].
const CATCHES := [[3, "HIGH", FC.CATCH_AGGRESSIVE], [0, "RAC", FC.CATCH_RAC], [1, "SAFE", FC.CATCH_POSSESSION]]

var game: FootballMatch
var camera: Camera3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _showing() -> bool:
	if game == null or game.play == null or not game.play.can_throw():
		return false
	if game.showing_ratings():
		return false
	# With a person on defense and the computer throwing, the icons would only
	# tell the defender it is a pass.
	if not game.is_human(game.input) and game.is_human(game.def_input):
		return false
	if game.state == FootballMatch.State.PRE_SNAP:
		return true
	if game.state != FootballMatch.State.LIVE:
		return false
	return game.phase in [FootballMatch.Phase.SNAP, FootballMatch.Phase.MESH, FootballMatch.Phase.OPTION, FootballMatch.Phase.QB]


## True while a pass thrown by a person is on its way to somebody.
func _in_the_air() -> bool:
	if game == null or game.state != FootballMatch.State.LIVE or game.phase != FootballMatch.Phase.AIR:
		return false
	return game.is_human(game.input) and not game.returning and game.ball.target != null


func _draw() -> void:
	if camera == null:
		return
	var style := Glyphs.Style.KEYBOARD
	var human := game.input as HumanInput if game != null else null
	if human != null:
		style = human.style()
	if _in_the_air():
		_draw_catch(style)
		return
	_draw_option(human)
	if not _showing():
		return
	for i in game.receivers.size():
		var r: Player = game.receivers[i]
		if r == null:
			continue
		var world := r.global_position + Vector3(0, 2.75, 0)
		if camera.is_position_behind(world):
			continue
		var p := camera.unproject_position(world)
		_button(i, p, 15.0, style, 1.0)
		var held := human.hold_fraction(i) if human != null else -1.0
		if held >= 0.0:
			# How long the button has been down, and what letting go now throws.
			var kind := PassTuning.style_for_hold(held * PassTuning.bullet_from)
			draw_arc(p, 22.0, -PI * 0.5, -PI * 0.5 + TAU * held, 32, PASS_COLORS[kind], 5.0, true)
			_word(PASS_NAMES[kind], p + Vector2(0, -30), 13, PASS_COLORS[kind])


## The keep and pitch buttons: over the man who can be pitched to, or over
## the quarterback while he can still keep it.
func _draw_option(human: HumanInput) -> void:
	if human == null or game.state != FootballMatch.State.LIVE:
		return
	var over: Player = null
	var says := ""
	var button := "keep"
	if game.can_pitch():
		over = game.off_by_role[game.play.option["pitch"]]
		says = "PITCH"
		button = "pitch"
	elif game.can_keep():
		over = game.qb
		says = "KEEPING IT" if human.keep_called() else "KEEP"
	if over == null:
		return
	var world := over.global_position + Vector3(0, 2.75, 0)
	if camera.is_position_behind(world):
		return
	var p := camera.unproject_position(world)
	_word("%s  %s" % [Glyphs.label(button, human.style()), says], p, 16, Color(1.0, 0.86, 0.3))


## One receiver button: a coloured disc with the key, letter or shape on it.
func _button(index: int, p: Vector2, radius: float, style: int, alpha: float) -> void:
	var ink := Color(0.05, 0.05, 0.08, alpha)
	var col: Color = FC.BUTTON_COLORS[index]
	draw_circle(p, radius + 2.5, Color(0, 0, 0, 0.75 * alpha))
	draw_circle(p, radius, Color(col.r, col.g, col.b, alpha))
	if style == Glyphs.Style.PLAYSTATION and index < 4:
		_shape(index, p, ink, radius / 15.0)
		return
	var font := ThemeDB.fallback_font
	var text := Glyphs.receiver(index, style)
	var fs := int((18 if text.length() == 1 else 14) * radius / 15.0)
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(font, p + Vector2(-ts.x * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _word(text: String, centre: Vector2, fs: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	var at := centre + Vector2(-ts.x * 0.5, fs * 0.36)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.85))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Over the man the ball is going to: what was thrown, and the three catches.
## The one that has been called stays lit; the others fade.
func _draw_catch(style: int) -> void:
	var r := game.ball.target
	var world := r.global_position + Vector3(0, 2.9, 0)
	if camera.is_position_behind(world):
		return
	var p := camera.unproject_position(world)
	_word(PASS_NAMES[game.pass_style], p + Vector2(0, -44), 13, PASS_COLORS[game.pass_style])
	for n in CATCHES.size():
		var c: Array = CATCHES[n]
		var at := p + Vector2((n - 1) * 46.0, 0)
		var chosen: bool = game.catch_style == c[2]
		var alpha := 1.0 if chosen or game.catch_style == FC.CATCH_NONE else 0.35
		if chosen:
			draw_arc(at, 17.0, 0.0, TAU, 28, Color(1, 1, 1), 3.0, true)
		_button(c[0], at, 12.0, style, alpha)
		_word(c[1], at + Vector2(0, -22), 11, Color(1, 1, 1, alpha))


## The PlayStation face buttons, drawn rather than typed so they do not
## depend on the font having them. Index order: square, cross, circle, triangle.
func _shape(index: int, p: Vector2, ink: Color, scale: float = 1.0) -> void:
	var s := 7.0 * scale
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
