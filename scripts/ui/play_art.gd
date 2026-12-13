class_name PlayArt
extends Control
## Draws a play diagram. For an offensive play: the formation, each route in
## its receiver's button colour, blocking marks, and the run path. For a
## defensive call: where the eleven line up and what each one does, over a
## faint offense for reference.

const X_SPAN := 46.0      # yards shown left to right
const Y_MIN := -9.0
const Y_MAX := 21.0

const RUSH_COL := Color(1.0, 0.36, 0.32)
const MAN_COL := Color(0.86, 0.52, 1.0)
const DEEP_COL := Color(0.36, 0.66, 1.0)
const UNDER_COL := Color(1.0, 0.84, 0.30)

var play: PlayData:
	set(v):
		play = v
		queue_redraw()

var def_play: DefPlayData:
	set(v):
		def_play = v
		queue_redraw()

## Defense only: draw each man where he will line up against the reference
## offense (true) or exactly where the formation puts him (false, for editing).
var resolve_def := true:
	set(v):
		resolve_def = v
		queue_redraw()

static var _reference: PlayData = null


## The offense a defensive diagram is drawn against.
static func reference() -> PlayData:
	if _reference == null:
		_reference = PlayData.new()
		_reference.positions = Formations.singleback()
	return _reference


## Where each player is drawn, by role.
func shown_positions() -> Dictionary:
	if def_play != null:
		return def_play.resolve(reference()) if resolve_def else def_play.positions
	if play != null:
		return play.positions
	return {}


func _scale() -> float:
	return minf(size.x / X_SPAN, size.y / (Y_MAX - Y_MIN))


func _to_px(v: Vector2) -> Vector2:
	var s := _scale()
	return Vector2(size.x * 0.5 + v.x * s, size.y - (clampf(v.y, Y_MIN, Y_MAX) - Y_MIN) * s)


func _draw() -> void:
	if play == null and def_play == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.27, 0.13))
	var los_y := _to_px(Vector2.ZERO).y
	draw_line(Vector2(0, los_y), Vector2(size.x, los_y), Color(1, 1, 1, 0.35), 1.0)
	for yd in [5, 10, 15, 20]:
		var ly := _to_px(Vector2(0, yd)).y
		draw_line(Vector2(0, ly), Vector2(size.x, ly), Color(1, 1, 1, 0.08), 1.0)
	if def_play != null:
		_draw_defense()
	else:
		_draw_offense()


func _draw_offense() -> void:
	var s := _scale()
	var white := Color(0.95, 0.95, 0.95)
	for role: String in play.assign:
		var a: Dictionary = play.assign[role]
		var start: Vector2 = play.positions[role]
		match a["type"]:
			"route":
				var button: int = a.get("button", -1)
				var col: Color = FC.BUTTON_COLORS[button] if button >= 0 else white
				var pts := PackedVector2Array([_to_px(start)])
				for v: Vector2 in a["points"]:
					pts.append(_to_px(v))
				_path(pts, col, 2.5, not a["settle"])
			"run":
				var pts := PackedVector2Array([_to_px(start)])
				for v: Vector2 in a["path"]:
					pts.append(_to_px(v))
				_path(pts, white, 3.5, true)
			"pass_block":
				_tee(_to_px(start), _to_px(start + Vector2(0, -1.6)), white)
			"run_block", "stalk":
				_tee(_to_px(start), _to_px(start + Vector2(0, 2.0)), white)
			"qb_handoff", "qb_pa":
				var mesh: Vector2 = a["mesh"]
				draw_dashed_line(_to_px(start), _to_px(mesh), white, 1.5, 4.0)
			"qb_toss":
				var rb_pos: Vector2 = play.positions["RB"]
				draw_dashed_line(_to_px(start), _to_px(rb_pos + Vector2(3.0, 0.3)), white, 1.5, 4.0)
			"kick":
				_path(PackedVector2Array([_to_px(start), _to_px(Vector2(start.x, Y_MAX - 1.0))]), Color(1.0, 0.86, 0.3), 2.5, true)

	var r := maxf(3.0, s * 0.62)
	for role: String in play.positions:
		var p := _to_px(play.positions[role])
		var col := white
		var a: Dictionary = play.assign.get(role, {})
		if a.get("type", "") == "route" and int(a.get("button", -1)) >= 0:
			col = FC.BUTTON_COLORS[int(a["button"])]
		if role == "C":
			draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), col)
		else:
			draw_circle(p, r, col)
		draw_arc(p, r, 0.0, TAU, 16, Color(0, 0, 0, 0.6), 1.0)


## The colour that says what a defender is doing.
static func job_color(a: Dictionary) -> Color:
	match a.get("type", ""):
		"rush":
			return RUSH_COL
		"man":
			return MAN_COL
		"zone":
			return DEEP_COL if a.get("deep", false) else UNDER_COL
	return Color(0.95, 0.95, 0.95)


func _draw_defense() -> void:
	var s := _scale()
	var r := maxf(3.0, s * 0.62)
	var ghost: Dictionary = reference().positions
	for role: String in ghost:
		draw_arc(_to_px(ghost[role]), r * 0.85, 0.0, TAU, 14, Color(1, 1, 1, 0.28), 1.0)

	var spots := shown_positions()
	# Zones first, so the lines and players sit on top of them.
	for role: String in spots:
		var a: Dictionary = def_play.assign.get(role, {})
		if a.get("type", "") == "zone":
			var col := job_color(a)
			var at: Vector2 = a["at"]
			var zr := maxf(float(a["radius"]) * s * 0.55, 6.0)
			draw_circle(_to_px(at), zr, Color(col.r, col.g, col.b, 0.20))
			draw_arc(_to_px(at), zr, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.55), 1.0)
	for role: String in spots:
		var a: Dictionary = def_play.assign.get(role, {})
		var from := _to_px(spots[role])
		var col := job_color(a)
		match a.get("type", ""):
			"rush":
				var aim := Vector2(clampf((spots[role] as Vector2).x * 0.35, -2.5, 2.5), -3.5)
				_path(PackedVector2Array([from, _to_px(aim)]), col, 2.0, true)
			"man":
				if ghost.has(a["target"]):
					draw_dashed_line(from, _to_px(ghost[a["target"]]), col, 1.5, 4.0)
			"zone":
				draw_line(from, _to_px(a["at"]), Color(col.r, col.g, col.b, 0.7), 1.5)
	for role: String in spots:
		var p := _to_px(spots[role])
		var col := job_color(def_play.assign.get(role, {}))
		# Defenders are diamonds, so they never look like the offense's circles.
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -r * 1.25), p + Vector2(r * 1.25, 0), p + Vector2(0, r * 1.25), p + Vector2(-r * 1.25, 0)]), col)
		draw_polyline(PackedVector2Array([
			p + Vector2(0, -r * 1.25), p + Vector2(r * 1.25, 0), p + Vector2(0, r * 1.25), p + Vector2(-r * 1.25, 0),
			p + Vector2(0, -r * 1.25)]), Color(0, 0, 0, 0.6), 1.0)


func _path(pts: PackedVector2Array, col: Color, width: float, arrow: bool) -> void:
	if pts.size() < 2:
		return
	draw_polyline(pts, col, width, true)
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 2]).normalized()
	var side := Vector2(-dir.y, dir.x)
	if arrow:
		var h := 7.0
		draw_colored_polygon(PackedVector2Array([tip + dir * h, tip - dir * 1.0 + side * h * 0.6, tip - dir * 1.0 - side * h * 0.6]), col)
	else:
		draw_line(tip - side * 5.0, tip + side * 5.0, col, width)


func _tee(from: Vector2, to: Vector2, col: Color) -> void:
	draw_line(from, to, col, 1.5)
	draw_line(to - Vector2(4, 0), to + Vector2(4, 0), col, 1.5)
