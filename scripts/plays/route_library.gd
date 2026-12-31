class_name RouteLibrary
extends RefCounted
## The named routes offered by the play designer, who may run each one, and
## how each is drawn up from a given alignment.
##
## What a player may run depends on where he lines up, not on his roster
## position. The running back is the exception: he always has the back's list.

enum Kind { WIDEOUT, INSIDE, BACK }

const BLOCK := "pass_block"
const BUTTONS := {"X": 0, "H": 1, "Z": 2, "Y": 3, "RB": 4}
const RECEIVERS := ["X", "H", "Z", "Y"]
const CHIP_TIME := 1.0           # bump and release: how long he blocks, as a share of ChipRelease.LEFT
const EDGE_X := 23.5             # keeps diagrams and routes off the sideline

const LABELS := {
	"in_5": "5-yard in", "in_10": "10-yard in", "out_5": "5-yard out", "out_10": "10-yard out",
	"slant": "Slant", "curl": "Curl", "go": "Go", "crosser": "Crosser", "drag": "Drag",
	"corner": "Corner", "skinny_post": "Skinny post", "fat_post": "Fat post", "hitch": "Hitch", "snag": "Snag",
	"comeback": "Comeback", "fade": "Goalline fade", "wheel": "Wheel", "flat": "Flat", "bubble": "Bubble",
	"swing_left": "Swing left", "swing_right": "Swing right", "flat_left": "Flat left",
	"flat_right": "Flat right", "angle": "Angle", "bump": "Bump and release",
	BLOCK: "Pass block",
}
const COMMON := [
	"in_5", "in_10", "out_5", "out_10", "slant", "curl", "go",
	"crosser", "drag", "corner", "skinny_post", "fat_post", "hitch", "snag",
]
const WIDEOUT_ONLY := ["comeback", "fade"]
const INSIDE_ONLY := ["wheel", "flat", "bubble"]
const BACK := [
	"swing_left", "swing_right", "flat_left", "flat_right", "go",
	"corner", "angle", "bump", "curl", "wheel",
]
## What a quarterback can change a route to at the line.
const HOT := ["go", "slant", "out_5", "flat", "hitch"]
const HOT_LABELS := {"go": "Go", "slant": "Slant", "out_5": "Out", "flat": "Flat", "hitch": "Hitch"}
const SETTLES := ["curl", "hitch", "snag", "comeback", "bump"]
## Routes that have changed their name: what a saved playbook may still call them.
const RENAMED := {"spot_curl": "hitch"}


static func label(id: String) -> String:
	return LABELS.get(id, id)


## Today's id for a route, given whatever name it was saved under.
static func current_id(id: String) -> String:
	return RENAMED.get(id, id)


static func kind_label(kind: int) -> String:
	return ["Wideout", "Slot / tight end", "Running back"][kind]


## Close enough to the ball to be part of the line or the backfield.
static func is_attached(role: String, positions: Dictionary) -> bool:
	return absf((positions[role] as Vector2).x) <= Formations.ATTACHED_X


## The widest receiver on each side is a wideout, unless he is attached to the
## formation like a tight end. Everyone inside him is a slot or tight end.
static func receiver_kind(role: String, positions: Dictionary) -> int:
	if role == "RB":
		return Kind.BACK
	if is_attached(role, positions):
		return Kind.INSIDE
	var me: Vector2 = positions[role]
	for other: String in RECEIVERS:
		if other == role:
			continue
		var o: Vector2 = positions[other]
		if signf(o.x) != signf(me.x):
			continue
		# Stacked on the same spot across the field: the front man is the wideout.
		if absf(o.x) > absf(me.x) or (is_equal_approx(o.x, me.x) and o.y > me.y):
			return Kind.INSIDE
	return Kind.WIDEOUT


## Route ids this player may be given. Blocking is listed last when he is
## close enough to help in protection.
static func allowed(role: String, positions: Dictionary) -> Array[String]:
	var out: Array[String] = []
	match receiver_kind(role, positions):
		Kind.WIDEOUT:
			out.assign(COMMON + WIDEOUT_ONLY)
		Kind.INSIDE:
			out.assign(COMMON + INSIDE_ONLY)
		Kind.BACK:
			out.assign(BACK)
	if is_attached(role, positions):
		out.append(BLOCK)
	return out


## The PlayData assignment for a route run from this alignment.
static func build(id: String, role: String, positions: Dictionary, button: int) -> Dictionary:
	if id == BLOCK:
		return {"type": "pass_block"}
	var pos: Vector2 = positions[role]
	var a: Dictionary
	if role == "RB" and (is_attached(role, positions) or id not in COMMON + INSIDE_ONLY):
		a = Routes.absolute(_back_points(id, pos, _back_side(positions)), id in SETTLES, button)
	elif absf(pos.x) < 3.8 and not Formations.on_line(pos):
		# In the backfield: get around the tackle before starting the route.
		var gate := Vector2(4.8 if pos.x > 0.0 else -4.8, -1.8)
		a = Routes.assign(gate, shape(id), id in SETTLES, button)
		(a["points"] as Array).push_front(gate)
	else:
		a = Routes.assign(pos, shape(id), id in SETTLES, button)
	var pts: Array[Vector2] = a["points"]
	for i in pts.size():
		pts[i].x = clampf(pts[i].x, -EDGE_X, EDGE_X)
	a["route"] = id
	if id == "bump":
		a["chip"] = CHIP_TIME
	return a


## Receiver routes as (inside, depth) shapes; see Routes.
static func shape(id: String) -> Array:
	match id:
		"in_5": return Routes.cross_in(5.0)
		"in_10": return Routes.cross_in(10.0)
		"out_5": return Routes.out(5.0)
		"out_10": return Routes.out(10.0)
		"slant": return Routes.slant()
		"curl": return Routes.curl()
		"crosser": return Routes.crosser()
		"drag": return Routes.drag()
		"corner": return Routes.corner()
		"skinny_post": return Routes.skinny_post()
		"fat_post": return Routes.fat_post()
		"hitch": return Routes.hitch()
		"snag": return Routes.snag()
		"comeback": return Routes.comeback()
		"fade": return Routes.fade()
		"wheel": return Routes.wheel()
		"flat": return Routes.flat()
		"bubble": return Routes.bubble()
	return Routes.go()


## Which way a back goes when the route does not say: the side he is on, or
## from directly behind the ball, the side with fewer receivers.
static func _back_side(positions: Dictionary) -> float:
	var x: float = (positions["RB"] as Vector2).x
	if absf(x) > 0.3:
		return signf(x)
	var lean := 0.0
	for role: String in RECEIVERS:
		lean += signf((positions[role] as Vector2).x)
	return -1.0 if lean > 0.0 else 1.0


## A back's routes in play space. They go around the tackle, not through him.
static func _back_points(id: String, pos: Vector2, s: float) -> Array:
	match id:
		"swing_left": return _swing(pos, -1.0)
		"swing_right": return _swing(pos, 1.0)
		"flat_left": return _back_flat(pos, -1.0)
		"flat_right": return _back_flat(pos, 1.0)
		"corner": return [Vector2(s * 5.0, -2.0), Vector2(s * 5.5, 8.0), Vector2(s * 13.0, 19.0)]
		"curl": return [Vector2(s * 5.0, -2.0), Vector2(s * 5.5, 7.2), Vector2(s * 4.5, 6.0)]
		"wheel": return [Vector2(s * 7.0, -2.5), Vector2(s * 12.5, 0.5), Vector2(s * 15.0, 5.0), Vector2(s * 15.5, 45.0)]
		"angle":
			if absf(pos.x) > Formations.ATTACHED_X:
				return [Vector2(pos.x + s, 1.5), Vector2(pos.x - s * 8.0, 7.0)]
			return [Vector2(s * 5.0, -1.8), Vector2(s * 6.5, 1.5), Vector2(-s * 1.5, 7.5)]
		"bump":
			if absf(pos.x) > Formations.ATTACHED_X:
				return [Vector2(pos.x, 5.0), Vector2(pos.x - s, 4.0)]
			return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 4.0)]
		# Hot routes only: not on the designer's list for a back.
		"flat": return _back_flat(pos, s)
		"slant": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 1.5), Vector2(-s * 1.0, 7.0)]
		"out_5": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 5.0), Vector2(s * 13.5, 5.3)]
		"hitch": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 5.8), Vector2(s * 4.9, 4.7)]
	return [Vector2(s * 5.0, -2.0), Vector2(s * 6.0, 3.0), Vector2(s * 6.0, 45.0)]


static func _swing(pos: Vector2, d: float) -> Array:
	return [Vector2(pos.x + d * 4.0, pos.y - 0.3), Vector2(pos.x + d * 9.0, pos.y * 0.6), Vector2(pos.x + d * 13.0, 0.5)]


static func _back_flat(pos: Vector2, d: float) -> Array:
	var gate := maxf(5.0, pos.x * d + 2.0)
	return [Vector2(d * gate, -2.2), Vector2(d * (gate + 6.0), 2.0)]
