class_name LineCallPanel
extends Control
## Before the snap, for the person on offense: the protection the line is in,
## what the last call did, whichever quick menu is open, and a marker over the
## linebacker who has been pointed out as the Mike. On an option play, a marker
## over the defender to read, until it is settled who has the ball.

const NOTE_TIME := 2.5
const GOLD := Color(1.0, 0.86, 0.3)
const RED := Color(1.0, 0.45, 0.38)
const SOFT := Color(0.80, 0.84, 0.92)
const W := 470.0

var game: FootballMatch
var camera: Camera3D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null or game.showing_ratings() or game.hides_offense():
		return
	var who := game.input as HumanInput
	if who == null:
		return
	_mark(game.man_to_read(), "READ", RED)
	if not game.can_call():
		return
	var style := who.style()
	var menu := who.menu
	var rows := 1
	if menu.open == LineMenu.Open.PROTECTION:
		rows = 5
	elif menu.open == LineMenu.Open.HOT:
		rows = 4
	var noted := game.state_t - game.line_note_at < NOTE_TIME and game.line_note != ""
	if noted:
		rows += 1
	# Each player's menu is on his own side of the screen when two are playing.
	var x := (size.x - W) * 0.5
	if who.label == "P1":
		x = 16.0
	elif who.label == "P2":
		x = size.x - W - 16.0
	var y := 92.0
	draw_rect(Rect2(x, y, W, rows * 26.0 + 14.0), Color(0.04, 0.06, 0.10, 0.86))
	y += 24.0
	_text("Protection: %s" % PassProtection.LABELS[game.protection.call_id], x, y, 17, Color.WHITE)
	if noted:
		y += 26.0
		_text(game.line_note, x, y, 16, GOLD)
	match menu.open:
		LineMenu.Open.PROTECTION:
			_protection(menu, style, x, y)
		LineMenu.Open.HOT:
			_hot(menu, style, x, y)
	_mark(game.protection.mike, "MIKE", GOLD)


func _text(text: String, x: float, y: float, fs: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, W, fs, col)


func _protection(menu: LineMenu, style: int, x: float, y: float) -> void:
	var names: Array[String] = []
	for id: String in LineMenu.PAGES[menu.page]:
		names.append(PassProtection.LABELS.get(id, ""))
	if names[1] != "":
		_text("▲  %s" % names[1], x, y + 28.0, 17, SOFT)
	_text("◀  %s          %s  ▶" % [names[0], names[2]], x, y + 54.0, 17, SOFT)
	_text("▼  More calls (%d of %d)" % [menu.page + 1, menu.pages(game.play.play_action)], x, y + 80.0, 15, SOFT)
	_text("%s: Close" % Glyphs.label("east", style), x, y + 106.0, 14, SOFT)


func _hot(menu: LineMenu, style: int, x: float, y: float) -> void:
	if menu.receiver < 0:
		_text("Hot route: press a receiver's button", x, y + 28.0, 17, SOFT)
	else:
		_text("New route for %s" % Glyphs.receiver(menu.receiver, style), x, y + 28.0, 17, FC.BUTTON_COLORS[menu.receiver])
		_text("▲ Go    ◀ Slant    ▶ Out    ▼ Hitch    %s Flat" % Glyphs.label("south", style), x, y + 54.0, 17, SOFT)
	_text("%s: Close" % Glyphs.label("lb", style), x, y + 80.0, 14, SOFT)


## A word over one defender.
func _mark(m: Player, word: String, col: Color) -> void:
	if m == null or camera == null:
		return
	var world := m.global_position + Vector3(0, 2.05, 0)
	if camera.is_position_behind(world):
		return
	var p := camera.unproject_position(world)
	var font := ThemeDB.fallback_font
	var at := p + Vector2(-40, -12)
	draw_colored_polygon(PackedVector2Array([p, p + Vector2(-6, -9), p + Vector2(6, -9)]), col)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, 6, Color(0, 0, 0, 0.85))
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, col)
