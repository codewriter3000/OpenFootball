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
	"out_8": "8-yard out", "out_12": "12-yard out", "out_15": "15-yard out", "out_20": "20-yard out",
	"hook_14": "14-yard hook", "weave": "Weave and hook", "seam": "Seam", "deep_cross": "Deep cross",
	"deep_post": "Post at 5 yards", "angle_flag": "Angle flag", "waggle": "Waggle flag", "late_drag": "Block, then drag",
	"slide_left": "Slide left", "slide_right": "Slide right", "fly_left": "Flare and up left",
	"fly_right": "Flare and up right", "cross_left": "Cross left", "cross_right": "Cross right",
	"screen_left": "Screen left", "screen_right": "Screen right",
	"in_12": "12-yard in", "in_15": "15-yard in", "ins_post": "Inside, then post", "ins_corner": "Inside, then corner",
	"middle": "Inside, then in", "mills": "Post at 15 yards", "cov2_post": "Bend to the middle",
	"kresser": "Stick and cross", "shake": "Curl and slant", "under": "Hitch and under",
	"zig_out": "Zig out", "zig_in": "Zig in", "out_up": "Out and up", "stay": "Stay", "margie": "Receiver screen",
	"delay": "Block, then delay", "near_spot": "Near spot", "mid_spot": "Middle spot", "far_spot": "Far spot",
	"deep_spot": "Deep middle spot", "curl_corner": "Read: curl or corner", "middle_post": "Read: in or post",
	"hook_left": "Hook left", "hook_right": "Hook right", "graydog_left": "Through, then left",
	"graydog_right": "Through, then right", "back_post": "Up the middle, deep", "back_option": "Read: in or out",
	"screen_middle": "Screen middle",
	"sluggo": "Slant and go", "hitch_go": "Hitch and go", "hitch_8": "8-yard hitch", "hook_18": "18-yard hook",
	"comeback_18": "18-yard comeback", "seam_read": "Read: seam or post", "choice": "Read: out or in",
	BLOCK: "Pass block",
}
const COMMON := [
	"in_5", "in_10", "out_5", "out_10", "slant", "curl", "go",
	"crosser", "drag", "corner", "skinny_post", "fat_post", "hitch", "snag",
	"out_8", "out_12", "out_15", "out_20", "hook_14", "weave", "seam", "deep_cross", "deep_post", "angle_flag", "waggle",
	"in_12", "in_15", "ins_post", "ins_corner", "middle", "mills", "cov2_post", "kresser", "shake", "under",
	"zig_out", "zig_in", "out_up", "stay", "margie", "mid_spot", "far_spot", "deep_spot", "curl_corner", "middle_post",
	"sluggo", "hitch_go", "hitch_8", "hook_18", "seam_read", "choice",
]
const WIDEOUT_ONLY := ["comeback", "fade", "comeback_18"]
const INSIDE_ONLY := ["wheel", "flat", "bubble", "late_drag", "delay", "near_spot"]
const BACK := [
	"swing_left", "swing_right", "flat_left", "flat_right", "go",
	"corner", "angle", "bump", "curl", "wheel",
	"slide_left", "slide_right", "fly_left", "fly_right", "cross_left", "cross_right", "screen_left", "screen_right",
	"hook_left", "hook_right", "graydog_left", "graydog_right", "back_post", "back_option", "screen_middle",
]
## The ones that start from the backfield whoever runs them.
const BACK_ONLY := [
	"swing_left", "swing_right", "flat_left", "flat_right", "angle",
	"slide_left", "slide_right", "fly_left", "fly_right", "cross_left", "cross_right", "screen_left", "screen_right",
	"hook_left", "hook_right", "graydog_left", "graydog_right", "back_post", "back_option", "screen_middle",
]
## Routes that begin with a block, and how long it lasts, as CHIP_TIME.
const HELD := {"bump": CHIP_TIME, "late_drag": 0.7, "slide_left": 0.6, "slide_right": 0.6, "screen_left": 0.9, "screen_right": 0.9,
	"delay": 0.9, "hook_left": 0.6, "hook_right": 0.6, "screen_middle": 0.9}
## What a quarterback can change a route to at the line.
const HOT := ["go", "slant", "out_5", "flat", "hitch"]
const HOT_LABELS := {"go": "Go", "slant": "Slant", "out_5": "Out", "flat": "Flat", "hitch": "Hitch"}
const SETTLES := ["curl", "hitch", "snag", "comeback", "bump", "hook_14", "weave", "screen_left", "screen_right",
	"stay", "margie", "delay", "near_spot", "mid_spot", "far_spot", "deep_spot", "hook_left", "hook_right", "screen_middle",
	"hitch_8", "hook_18", "comeback_18"]
## Places over the ball that a man goes to and sits down in, wherever he comes
## from: yards from it to his own side, and yards deep.
const SPOTS := {"near_spot": Vector2(2.8, 6.0), "mid_spot": Vector2(0.0, 6.0), "far_spot": Vector2(-4.5, 6.5), "deep_spot": Vector2(0.0, 14.0)}
## Routes with two endings: what he runs, what he runs instead, and what makes
## him change his mind (see RouteRunner.READS).
const READS := {
	"curl_corner": ["curl", "corner", "two_deep"],
	"middle_post": ["middle", "ins_post", "two_deep"],
	"back_option": ["back_out", "back_in", "outside"],
	"seam_read": ["seam", "cov2_post", "two_deep"],
	"choice": ["choice_out", "choice_in", "outside"],
}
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
		Kind.BACK when not is_attached(role, positions):
			# Split out, he is one more receiver.
			out.assign(BACK)
			for id: String in COMMON + WIDEOUT_ONLY + INSIDE_ONLY:
				if id not in out:
					out.append(id)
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
	if READS.has(id):
		var ways: Array = READS[id]
		var first := build(ways[0], role, positions, button)
		first["alt"] = build(ways[1], role, positions, button)["points"]
		first["read"] = ways[2]
		first["route"] = id
		return first
	var pos: Vector2 = positions[role]
	var a: Dictionary
	if SPOTS.has(id) and (role != "RB" or not is_attached(role, positions)):
		a = Routes.absolute(_to_spot(SPOTS[id], pos), true, button)
	elif role == "RB" and (is_attached(role, positions) or id not in COMMON + INSIDE_ONLY + WIDEOUT_ONLY):
		a = Routes.absolute(_back_points(id, pos, _back_side(positions)), id in SETTLES, button)
	elif role != "RB" and (id in BACK_ONLY or id in ["back_in", "back_out"]):
		a = Routes.absolute(_back_points(id, pos, signf(pos.x) if absf(pos.x) > 0.3 else 1.0), id in SETTLES, button)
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
	if HELD.has(id):
		a["chip"] = HELD[id]
	return a


## The way to one of the SPOTS: under the linebackers when it is close, up the
## field first when it is deep.
static func _to_spot(spot: Vector2, pos: Vector2) -> Array:
	var s := -1.0 if pos.x <= 0.0 else 1.0
	var out: Array = []
	if absf(pos.x) < 3.8 and not Formations.on_line(pos):
		out.append(Vector2(s * 4.8, -1.8))
	var from := maxf(absf(pos.x), 4.3)
	out.append(Vector2(s * (from - 1.5), 9.0 if spot.y > 10.0 else 2.5))
	out.append(Vector2(s * spot.x, spot.y))
	return out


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
		"drag", "late_drag": return Routes.drag()
		"out_8": return Routes.out(8.0)
		"out_12": return Routes.out(12.0)
		"out_15": return Routes.out(15.0)
		"out_20": return Routes.out(20.0)
		"hook_14": return Routes.curl(14.0)
		"weave": return Routes.weave()
		"seam": return Routes.seam()
		"deep_cross": return Routes.deep_cross()
		"deep_post": return Routes.deep_post()
		"angle_flag": return Routes.angle_flag()
		"waggle": return Routes.waggle()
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
		"in_12": return Routes.cross_in(12.0)
		"in_15": return Routes.cross_in(15.0)
		"ins_post": return Routes.ins_post()
		"ins_corner": return Routes.ins_corner()
		"middle": return Routes.middle()
		"mills": return Routes.mills()
		"cov2_post": return Routes.cov2_post()
		"kresser": return Routes.kresser()
		"shake": return Routes.shake()
		"under": return Routes.under()
		"zig_out": return Routes.zig(1.0)
		"zig_in": return Routes.zig(-1.0)
		"out_up": return Routes.out_up()
		"stay": return Routes.stay()
		"margie": return Routes.margie()
		"delay": return Routes.delay()
		"sluggo": return Routes.sluggo()
		"hitch_go": return Routes.hitch_go()
		"hitch_8": return Routes.hitch_8()
		"hook_18": return Routes.curl(18.0)
		"comeback_18": return Routes.comeback_18()
		"choice_out": return Routes.out(7.0)
		"choice_in": return Routes.cross_in(7.0)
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
		"slide_left": return _back_flat(pos, -1.0)
		"slide_right": return _back_flat(pos, 1.0)
		"fly_left": return _fly(pos, -1.0)
		"fly_right": return _fly(pos, 1.0)
		"cross_left": return [Vector2(5.2, -1.8), Vector2(5.0, 2.5), Vector2(-4.0, 9.0), Vector2(-17.0, 13.0)]
		"cross_right": return [Vector2(-5.2, -1.8), Vector2(-5.0, 2.5), Vector2(4.0, 9.0), Vector2(17.0, 13.0)]
		"screen_left": return [Vector2(-5.5, -3.6), Vector2(-8.5, -2.6)]
		"screen_right": return [Vector2(5.5, -3.6), Vector2(8.5, -2.6)]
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
		"hook_left": return _hook(-1.0)
		"hook_right": return _hook(1.0)
		"graydog_left": return _graydog(-1.0)
		"graydog_right": return _graydog(1.0)
		"back_post": return [Vector2(s * 4.8, -1.8), Vector2(s * 3.5, 8.0), Vector2(s * 1.0, 18.0), Vector2(0.0, 45.0)]
		"back_out": return [Vector2(s * 4.8, -1.8), Vector2(s * 4.8, 5.0), Vector2(s * 12.0, 5.3)]
		"back_in": return [Vector2(s * 4.8, -1.8), Vector2(s * 4.8, 5.0), Vector2(-s * 5.0, 5.5)]
		"screen_middle": return [Vector2(s * 1.5, -5.2), Vector2(s * 0.5, -2.6)]
		# Hot routes only: not on the designer's list for a back.
		"flat": return _back_flat(pos, s)
		"slant": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 1.5), Vector2(-s * 1.0, 7.0)]
		"out_5": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 5.0), Vector2(s * 13.5, 5.3)]
		"hitch": return [Vector2(s * 5.0, -1.8), Vector2(s * 5.5, 5.8), Vector2(s * 4.9, 4.7)]
	return [Vector2(s * 5.0, -2.0), Vector2(s * 6.0, 3.0), Vector2(s * 6.0, 45.0)]


## Out round the tackle and turns in to the ball five yards up.
static func _hook(d: float) -> Array:
	return [Vector2(d * 5.0, -1.8), Vector2(d * 4.5, 5.8), Vector2(d * 3.6, 5.0)]


## Up as if to hook, then flat out to the side.
static func _graydog(d: float) -> Array:
	return [Vector2(d * 4.8, -1.8), Vector2(d * 4.5, 5.0), Vector2(d * 14.0, 5.8)]


static func _swing(pos: Vector2, d: float) -> Array:
	return [Vector2(pos.x + d * 4.0, pos.y - 0.3), Vector2(pos.x + d * 9.0, pos.y * 0.6), Vector2(pos.x + d * 13.0, 0.5)]


static func _fly(pos: Vector2, d: float) -> Array:
	var gate := maxf(6.0, pos.x * d + 2.0)
	return [Vector2(d * gate, -2.6), Vector2(d * (gate + 3.0), 1.0), Vector2(d * (gate + 4.0), 45.0)]


static func _back_flat(pos: Vector2, d: float) -> Array:
	var gate := maxf(5.0, pos.x * d + 2.0)
	return [Vector2(d * gate, -2.2), Vector2(d * (gate + 6.0), 2.0)]
