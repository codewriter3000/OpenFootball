class_name MatchupCard
extends Control
## The two teams of a game side by side in their colours, and who plays them.

var left: TeamData
var right: TeamData
var left_who := ""
var right_who := ""
var score: Array = []            # once a game is on: the points of each


static func make(a: TeamData, b: TeamData, who_a: String, who_b: String) -> MatchupCard:
	var m := MatchupCard.new()
	m.left = a
	m.right = b
	m.left_who = who_a
	m.right_who = who_b
	m.custom_minimum_size = Vector2(0, 104)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _draw() -> void:
	var mid := size.x / 2.0
	var slant := 16.0
	_side(left, left_who, 0.0, PackedVector2Array([Vector2(0, 0), Vector2(mid + slant - 3, 0), Vector2(mid - slant - 3, size.y), Vector2(0, size.y)]), false)
	_side(right, right_who, mid, PackedVector2Array([Vector2(mid + slant + 3, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(mid - slant + 3, size.y)]), true)
	if not score.is_empty():
		return
	draw_circle(Vector2(mid, size.y / 2.0), 19.0, Look.NAVY, true, -1.0, true)
	draw_circle(Vector2(mid, size.y / 2.0), 19.0, Look.LINE, false, 1.5, true)
	_say("VS", Vector2(mid - 20, size.y / 2.0 + 6), 40, 16, Look.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Look.heavy)


func _side(t: TeamData, who: String, x: float, shape: PackedVector2Array, from_right: bool) -> void:
	var wide := size.x / 2.0
	var near := t.primary
	var far := t.primary.darkened(0.45)
	draw_polygon(shape, PackedColorArray([far, near, near, far] if from_right else [near, far, far, near]))
	var trim := Rect2(size.x - 6.0 if from_right else 0.0, 0, 6, size.y)
	draw_rect(trim, t.secondary)
	var ink := Color.WHITE if near.get_luminance() < 0.55 else Look.NAVY
	var al := HORIZONTAL_ALIGNMENT_RIGHT if from_right else HORIZONTAL_ALIGNMENT_LEFT
	var room := wide - 60.0
	var at := x + (40.0 if from_right else 20.0)
	if not score.is_empty():
		_say(str(score[1 if from_right else 0]), Vector2(x + 22.0 if from_right else x + wide - 82.0, size.y / 2.0 + 17.0), 60, 46, ink,
			HORIZONTAL_ALIGNMENT_LEFT if from_right else HORIZONTAL_ALIGNMENT_RIGHT, Look.display)
		room -= 48.0
		if from_right:
			at += 48.0
	_say(t.city.to_upper(), Vector2(at, 28), room, 15, Color(ink, 0.8), al, Look.strong)
	_say(t.nickname.to_upper(), Vector2(at, 60), room, 32, ink, al, Look.heavy)
	_say(who, Vector2(at, 88), room, 16, Color(ink, 0.9), al, Look.strong)


func _say(what: String, at: Vector2, room: float, fs: int, col: Color, al: HorizontalAlignment, font: Font) -> void:
	while fs > 10 and font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	draw_string(font, at, what, al, room, fs, col)
