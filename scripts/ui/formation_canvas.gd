class_name FormationCanvas
extends PlayArt
## A play diagram you can edit: click a player to select him and, when
## `movable`, drag him or nudge him with the arrow keys or stick. Works for an
## offensive play or a defensive call, whichever the diagram is showing.

signal player_selected(role: String)
signal player_moved(role: String, pos: Vector2)

const NUDGE := 0.5
const STICK_REPEAT := 0.12

var movable := false
var line_too := false            # the linemen can be picked as well (for blocking)
var selected := ""
var _dragging := false
var _stick := Vector2.ZERO
var _stick_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	focus_entered.connect(queue_redraw)
	focus_exited.connect(func() -> void:
		_stick = Vector2.ZERO
		queue_redraw())


func _empty() -> bool:
	return play == null and def_play == null


## A held stick keeps nudging at a steady rate, however many events it sends.
func _process(dt: float) -> void:
	_stick_t = maxf(0.0, _stick_t - dt)
	if movable and selected != "" and not _empty() and _stick.length() > 0.5 and _stick_t <= 0.0:
		_stick_t = STICK_REPEAT
		_move((shown_positions()[selected] as Vector2) + Vector2(roundf(_stick.x), -roundf(_stick.y)) * NUDGE)


func _from_px(p: Vector2) -> Vector2:
	var s := _scale()
	return Vector2((p.x - size.x * 0.5) / s, (size.y - p.y) / s + Y_MIN)


func _selectable(role: String) -> bool:
	if def_play != null:
		return true
	return role in Formations.ELIGIBLE or (movable and role == "QB") or (line_too and role in FC.OL_ROLES)


func _draw() -> void:
	if _empty():
		return
	super()
	var font := ThemeDB.fallback_font
	var r := _scale() * 0.62
	var spots := shown_positions()
	for role: String in spots:
		if not _selectable(role):
			continue
		var p := _to_px(spots[role])
		if role == selected:
			draw_arc(p, r + 6.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.2), 3.0, true)
		var at := p + Vector2(-20.0, r + 17.0)
		draw_string_outline(font, at, role, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 14, 5, Color(0, 0, 0, 0.8))
		draw_string(font, at, role, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 14)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(1.0, 0.85, 0.2), false, 2.0)


func _gui_input(e: InputEvent) -> void:
	if _empty() or not InputSetup.hears(e):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_dragging = false
		if e.pressed:
			var role := _nearest(e.position)
			if role != "":
				_dragging = movable
				player_selected.emit(role)
		accept_event()
	elif e is InputEventMouseMotion and _dragging:
		_move(_from_px(e.position))
		accept_event()
	elif movable and e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_LEFT_X:
			_stick.x = e.axis_value
		elif e.axis == JOY_AXIS_LEFT_Y:
			_stick.y = e.axis_value
		accept_event()
	elif movable and selected != "":
		for dir: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.DOWN], ["ui_down", Vector2.UP]]:
			# Play space has y pointing upfield, the opposite of the screen.
			if e.is_action_pressed(dir[0], true):
				_move((shown_positions()[selected] as Vector2) + (dir[1] as Vector2) * NUDGE)
				accept_event()
				return


func _move(to: Vector2) -> void:
	var pos := DefFormations.snap(selected, to) if def_play != null else Formations.snap(selected, to)
	if pos != shown_positions()[selected]:
		player_moved.emit(selected, pos)


func _nearest(px: Vector2) -> String:
	var best := ""
	var bd := 26.0
	var spots := shown_positions()
	for role: String in spots:
		var d := _to_px(spots[role]).distance_to(px)
		if _selectable(role) and d < bd:
			bd = d
			best = role
	return best
