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

## About where the man an option reads is standing, for the diagram.
const READ_SPOTS := {
	"edge_left": Vector2(-5.2, 0.9), "edge_right": Vector2(5.2, 0.9),
	"tackle_left": Vector2(-1.6, 0.9), "tackle_right": Vector2(1.6, 0.9),
	"backer_left": Vector2(-5.0, 4.7), "backer_right": Vector2(5.0, 4.7),
}
const BLOCK_COL := Color(0.80, 0.86, 0.92)
const MATCH_DASHES := 14     # how many pieces the edge of a match zone is drawn in

static var _reference: PlayData = null


## The way one man goes on this play, from where he is at the snap: a route, a
## run, or the idea of a block. Empty when there is nothing to draw.
static func trace(p: PlayData, role: String) -> Array[Vector2]:
	var a: Dictionary = p.assign.get(role, {})
	var start: Vector2 = p.at_snap()[role]
	var pts: Array[Vector2] = [start]
	match a.get("type", ""):
		"route":
			pts.append_array(a["points"])
		"run", "fake", "via", "qb_run", "qb_option":
			pts.append_array(a["path"])
		"pitch":
			var s := signf(a["side"])
			pts.append(Vector2(start.x + s * 3.0, start.y - 0.1))
			pts.append(Vector2(s * 9.5, minf(start.y + 2.0, -2.0)))
			pts.append(Vector2(s * 10.5, 4.0))
		"pass_block":
			pts.append_array(_protects(a, start))
		"qb_handoff", "qb_toss", "qb_pa", "qb_pass":
			pts.append_array(_quarterback(p, a))
		"block":
			return RunBlocks.sketch(a, start, p.aim_x)
		_:
			pts.clear()
	return pts


## Where a man goes to protect: nowhere, unless he pulls, leads a screen or has
## a spot of his own to get to.
static func _protects(a: Dictionary, from: Vector2) -> Array[Vector2]:
	var w := float(a.get("way", 0.0))
	match a.get("set", ""):
		"pull":
			return [Vector2(w * 1.5, -3.6), Vector2(w * 6.0, -3.8)]
		"screen":
			return [Vector2(from.x, -2.6), Vector2(w * float(a.get("wide", 6.5)), -0.4)]
		"middle", "edge":
			return [a["spot"]]
	return []


## Where the quarterback goes when that is part of the play: to his own spot
## in a moving pocket, all the way round on a bootleg, or off to fake one.
static func _quarterback(p: PlayData, a: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if a.has("after"):
		if a.has("mesh"):
			out.append(a["mesh"])
		out.append_array(a["after"])
	elif p.qb_spot != Vector2.ZERO:
		if a.has("mesh"):
			out.append(a["mesh"])
		out.append(p.qb_spot)
	elif p.protection in ["naked", "boot"] and a.has("mesh"):
		var s := -signf(float(a.get("fake", 1.0)))
		out = [a["mesh"], Vector2(s * 3.5, -6.2), Vector2(s * 9.0, -6.0)]
	return out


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
		return play.at_snap()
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
	var spots := play.at_snap()
	if not play.motion.is_empty():
		_draw_motion()
	for role: String in play.assign:
		var a: Dictionary = play.assign[role]
		var start: Vector2 = spots[role]
		match a["type"]:
			"route":
				var button: int = a.get("button", -1)
				var col: Color = FC.BUTTON_COLORS[button] if button >= 0 else white
				var pts := PackedVector2Array([_to_px(start)])
				for v: Vector2 in a["points"]:
					pts.append(_to_px(v))
				_path(pts, col, 2.5, not a["settle"])
				if a.has("alt"):
					# The other way he may finish, when the defense decides it.
					var way: Array[Vector2] = [start]
					way.append_array(a["alt"])
					_dashes(_px(way), col, 2.0)
			"run", "qb_run":
				_path(_px(trace(play, role)), white, 3.5, true)
			"qb_option":
				# Where he goes if he keeps it, dashed because he may not.
				_dashes(_px(trace(play, role)), Color(1.0, 0.86, 0.3), 2.0)
				if a.has("mesh"):
					draw_dashed_line(_to_px(start), _to_px(a["mesh"]), white, 1.5, 4.0)
			"pitch":
				_dashes(_px(trace(play, role)), white, 2.5)
			"fake":
				_dashes(_px(trace(play, role)), white, 1.5)
			"via":
				_dashes(_px(trace(play, role)), white, 2.5)
			"block":
				_block(_px(trace(play, role)))
			"pass_block" when a.get("set", "") in ["pull", "screen", "middle", "edge"]:
				_block(_px(trace(play, role)))
			"pass_block":
				_tee(_to_px(start), _to_px(start + Vector2(0, -1.6)), white)
			"run_block", "stalk":
				_tee(_to_px(start), _to_px(start + Vector2(0, 2.0)), white)
			"qb_handoff", "qb_pa":
				var mesh: Vector2 = a["mesh"]
				var goes := trace(play, role)
				if goes.size() > 1:
					_dashes(_px(goes), Color(1.0, 0.86, 0.3), 1.5)
				else:
					draw_dashed_line(_to_px(start), _to_px(mesh), white, 1.5, 4.0)
			"qb_pass":
				_dashes(_px(trace(play, role)), Color(1.0, 0.86, 0.3), 1.5)
			"qb_toss":
				var rb_pos: Vector2 = spots[play.carrier]
				var out := -3.0 if play.aim_x < 0.0 else 3.0
				draw_dashed_line(_to_px(start), _to_px(rb_pos + Vector2(out, 0.3)), white, 1.5, 4.0)
			"kick":
				_path(PackedVector2Array([_to_px(start), _to_px(Vector2(start.x, Y_MAX - 1.0))]), Color(1.0, 0.86, 0.3), 2.5, true)

	var r := maxf(3.0, s * 0.62)
	if READ_SPOTS.has(play.option.get("read", "")):
		var at := _to_px(READ_SPOTS[play.option["read"]])
		var box := PackedVector2Array([at + Vector2(0, -r * 1.5), at + Vector2(r * 1.5, 0), at + Vector2(0, r * 1.5), at + Vector2(-r * 1.5, 0), at + Vector2(0, -r * 1.5)])
		draw_polyline(box, RUSH_COL, 2.0, true)
	for role: String in play.positions:
		var p := _to_px(spots[role])
		var col := white
		var a: Dictionary = play.assign.get(role, {})
		if a.get("type", "") == "route" and int(a.get("button", -1)) >= 0:
			col = FC.BUTTON_COLORS[int(a["button"])]
		if role == "C":
			draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), col)
		else:
			draw_circle(p, r, col)
		draw_arc(p, r, 0.0, TAU, 16, Color(0, 0, 0, 0.6), 1.0)


## The man in motion: a ring where he lines up and dashes to where he ends.
func _draw_motion() -> void:
	var col := Color(0.62, 0.90, 1.0)
	var from: Vector2 = play.positions[play.motion["role"]]
	var pts: Array[Vector2] = [from]
	pts.append_array(play.motion["path"])
	_dashes(_px(pts), col, 1.5)
	draw_arc(_to_px(from), maxf(3.0, _scale() * 0.62), 0.0, TAU, 16, col, 1.5)


func _px(pts: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in pts:
		out.append(_to_px(v))
	return out


func _dashes(pts: PackedVector2Array, col: Color, width: float) -> void:
	for i in range(1, pts.size()):
		draw_dashed_line(pts[i - 1], pts[i], col, width, 5.0)


## A block: the way he goes, with a bar across the end of it.
func _block(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	draw_polyline(pts, BLOCK_COL, 1.5, true)
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 2]).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_line(tip - side * 4.0, tip + side * 4.0, BLOCK_COL, 2.0)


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
			if String(a.get("match", "")) != "":
				# A match zone has a broken edge: he only plays it until he takes a man.
				for i in MATCH_DASHES:
					var from_a := TAU * float(i) / MATCH_DASHES
					draw_arc(_to_px(at), zr, from_a, from_a + TAU * 0.55 / MATCH_DASHES, 4, Color(col.r, col.g, col.b, 0.85), 1.5)
			else:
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
				# The receiver a match zone starts out reading.
				var rule := String(a.get("match", ""))
				var reads := "" if rule == "" else MatchReads.looked_at(rule, MatchReads.side_for((a["at"] as Vector2).x), ghost)
				if reads != "":
					draw_dashed_line(from, _to_px(ghost[reads]), Color(col.r, col.g, col.b, 0.6), 1.0, 2.5)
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
