class_name DefAssign
extends RefCounted
## The jobs a defender can be given in the play designer: rush the passer,
## cover one receiver man to man, or drop to a named zone.

const RUSH := "rush"
const MAN_PREFIX := "man_"
const MAN_TARGETS := ["X", "H", "Z", "Y", "RB"]

## Zone id -> [label, landmark in play space, deep?, radius in yards, and for a
## deep zone that has a floor, the furthest downfield he will carry a receiver].
const ZONES := {
	"deep_third_left": ["Deep third left", Vector2(-17.5, 15.0), true, 9.0],
	"deep_third_mid": ["Deep third middle", Vector2(0.0, 16.0), true, 9.0],
	"deep_third_right": ["Deep third right", Vector2(17.5, 15.0), true, 9.0],
	"deep_half_left": ["Deep half left", Vector2(-12.5, 16.0), true, 13.0],
	"deep_half_right": ["Deep half right", Vector2(12.5, 16.0), true, 13.0],
	"flat_left": ["Flat left", Vector2(-16.0, 5.0), false, 7.0],
	"flat_right": ["Flat right", Vector2(16.0, 5.0), false, 7.0],
	"hook_left": ["Hook left", Vector2(-7.0, 7.5), false, 6.0],
	"hook_right": ["Hook right", Vector2(7.0, 7.5), false, 6.0],
	"vhook_left": ["Vertical hook left", Vector2(-6.0, 7.5), false, 6.0],
	"vhook_right": ["Vertical hook right", Vector2(6.0, 7.5), false, 6.0],
	"hook_mid": ["Middle hook", Vector2(0.0, 9.5), false, 6.0],
	"hook_mid_short": ["Short middle", Vector2(0.0, 5.5), false, 6.0],
	"deep_mid_hole": ["Deep middle hole", Vector2(0.0, 14.0), true, 9.5, 20.0],
}
## Hooks that go with a slot receiver who runs straight up through them.
const CARRY := ["vhook_left", "vhook_right"]


## Every choice, in the order the designer lists them.
static func ids() -> Array[String]:
	var out: Array[String] = [RUSH]
	for t: String in MAN_TARGETS:
		out.append(MAN_PREFIX + t)
	for z: String in ZONES:
		out.append(z)
	return out


static func is_valid(id: String) -> bool:
	return id == RUSH or ZONES.has(id) or man_target(id) != ""


## The receiver a man-to-man id covers, or "" if it is not one.
static func man_target(id: String) -> String:
	if not id.begins_with(MAN_PREFIX):
		return ""
	var t := id.trim_prefix(MAN_PREFIX)
	return t if t in MAN_TARGETS else ""


static func label(id: String) -> String:
	if id == RUSH:
		return "Rush"
	var t := man_target(id)
	if t != "":
		return "Man on %s" % t
	if ZONES.has(id):
		return ZONES[id][0]
	return id


## The DefPlayData assignment for a choice.
static func build(id: String) -> Dictionary:
	var t := man_target(id)
	if t != "":
		return {"type": "man", "target": t}
	if ZONES.has(id):
		var z: Array = ZONES[id]
		var a := {"type": "zone", "at": z[1], "deep": z[2], "radius": z[3]}
		if z.size() > 4:
			a["max_depth"] = z[4]
		if id in CARRY:
			a["carry"] = true
		return a
	return {"type": "rush"}


## The same job on the other side of the field: the left hook for the right
## one, and so on. A job that has no side (the rush, a man, the middle) is its
## own other side.
static func other_side(id: String) -> String:
	for pair: Array in [["_left", "_right"], ["_right", "_left"]]:
		if id.ends_with(pair[0]):
			var over: String = id.trim_suffix(pair[0]) + pair[1]
			return over if ZONES.has(over) else id
	return id


## The plain zone whose landmark is nearest to where a man stands: what he is
## given when the job he was saved with is not one this version knows. The
## zones with rules of their own (a vertical hook, the deep middle hole) are
## never handed out this way.
static func nearest_zone(spot: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id: String in ZONES:
		var z: Array = ZONES[id]
		if id in CARRY or z.size() > 4:
			continue
		var d := spot.distance_to(z[1])
		if d < best_d:
			best_d = d
			best = id
	return best


## "4 rush · 5 man · 2 zone" for a set of assignment dictionaries.
static func summary(assign: Dictionary) -> String:
	var n := {"rush": 0, "man": 0, "zone": 0}
	for role: String in assign:
		var kind: String = assign[role].get("type", "")
		if n.has(kind):
			n[kind] += 1
	var parts: Array[String] = []
	for kind: String in ["rush", "man", "zone"]:
		if n[kind] > 0:
			parts.append("%d %s" % [n[kind], kind])
	return " · ".join(parts)
