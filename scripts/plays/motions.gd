class_name Motions
extends RefCounted
## Pre-snap motion: the ways one man can move before the ball is snapped, where
## each of them takes him, and what is legal.
##
## Some end with him set in a new place. A jet or an orbit is timed: the ball is
## snapped as he gets to his spot, and he is still running.

const KINDS := ["across", "short", "return", "jet", "orbit", "extended", "step"]
const LABELS := {
	"across": "Across and set", "short": "Short", "return": "Out and back",
	"jet": "Jet", "orbit": "Orbit", "extended": "Extended", "step": "One step",
}
const HELP := {
	"across": "He crosses behind the line and sets on the other side.",
	"short": "He moves a few yards and sets.",
	"return": "He starts across, then comes back to where he was.",
	"jet": "He runs across at full speed, past the quarterback as the ball is snapped.",
	"orbit": "He loops round behind the quarterback as the ball is snapped.",
	"extended": "He leaves early and runs flat behind the deepest back, and is there as the ball is snapped.",
	"step": "He leaves a step before the ball is snapped, the way a halfback goes for a pitch.",
}
static var PACE := {"across": 0.72, "short": 0.55, "return": 0.65, "jet": 0.88, "orbit": 0.8, "extended": 0.8, "step": 0.6}
const ON_THE_MOVE := ["jet", "orbit", "extended", "step"]
static var CLEAR_X := 4.6        # inside this he is behind the line or in the backfield


## True when the ball is snapped with him still running.
static func is_timed(kind: String) -> bool:
	return kind in ON_THE_MOVE


## True when the designer lets you choose where he ends up.
static func has_spot(kind: String) -> bool:
	return kind in ["across", "short"]


## Who can go in motion from this formation: anybody off the line but the
## quarterback.
static func movers(positions: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for role: String in Formations.ELIGIBLE:
		if positions.has(role) and not Formations.on_line(positions[role]):
			out.append(role)
	return out


## Where he ends up if nobody says otherwise.
static func usual_x(kind: String, role: String, positions: Dictionary) -> float:
	var x: float = (positions[role] as Vector2).x
	var side := -1.0 if x < 0.0 else 1.0
	if kind == "across":
		return -side * maxf(absf(x), 7.0)
	if kind == "short":
		return x - side * 4.0 if absf(x) >= 8.0 else x + side * 4.0
	return x


## The motion as a play carries it. `x` is where he ends up, for the kinds that
## let you choose.
static func build(kind: String, role: String, positions: Dictionary, x: float = INF) -> Dictionary:
	var from: Vector2 = positions[role]
	var qb: Vector2 = positions["QB"]
	var side := -1.0 if from.x < 0.0 else 1.0
	if x == INF or not has_spot(kind):
		x = usual_x(kind, role, positions)
	x = clampf(x, -Formations.MAX_X, Formations.MAX_X)
	var path: Array[Vector2] = []
	match kind:
		"jet":
			path = [Vector2(side * 7.0, minf(from.y, -2.6)), Vector2(side * 3.6, _lane(qb) )]
			if absf(from.x) < 7.0:
				path.pop_front()
		"orbit":
			path = [Vector2(side * 5.5, qb.y - 0.8), Vector2(side * 1.0, qb.y - 2.4)]
			if absf(from.x) < 5.5:
				path.pop_front()
		"extended":
			# Behind whoever is deepest in the middle, still on the side he
			# came from.
			var back := qb.y - 1.6
			for other: String in Formations.ELIGIBLE:
				var at: Vector2 = positions.get(other, Vector2.ZERO)
				if other != role and absf(at.x) < 1.5:
					back = minf(back, at.y - 1.3)
			back = maxf(back, Formations.MAX_DEPTH)
			path = [Vector2(side * 4.4, lerpf(from.y, back, 0.7)), Vector2(side * 1.6, back)]
			if absf(from.x) < 4.4:
				path.pop_front()
		"step":
			path = [Vector2(from.x - side * 1.3, maxf(from.y - 0.2, Formations.MAX_DEPTH))]
		"return":
			path = [Vector2(from.x - side * 5.0, minf(from.y, Formations.OFF_Y) - 0.6), from]
		_:
			var y := from.y if absf(from.x) > CLEAR_X else Formations.OFF_Y
			if signf(x) != signf(from.x) and absf(from.x) > CLEAR_X and absf(x) > CLEAR_X:
				# All the way over: behind the line, in front of nobody.
				var deep := -3.4 if qb.y > -3.0 else -3.0
				path = [Vector2(side * CLEAR_X, deep), Vector2(-side * CLEAR_X, deep)]
			path.append(Vector2(x, y))
	return {"role": role, "kind": kind, "path": path}


## The lane a jet man takes: just in front of a quarterback in the gun, just
## behind one under center.
static func _lane(qb: Vector2) -> float:
	return qb.y + 1.0 if qb.y < -3.0 else qb.y - 1.5


## Plain-language problems with a motion; empty means it is legal.
static func check(motion: Dictionary, positions: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	if motion.is_empty():
		return errs
	var role: String = motion.get("role", "")
	var kind: String = motion.get("kind", "")
	if role not in Formations.ELIGIBLE or not positions.has(role) or kind not in KINDS:
		errs.append("Pick a player and a kind of motion.")
		return errs
	if Formations.on_line(positions[role]):
		errs.append("%s is on the line, so he cannot go in motion." % role)
		return errs
	var path: Array = motion.get("path", [])
	if path.is_empty():
		errs.append("%s's motion goes nowhere." % role)
		return errs
	var end: Vector2 = path[path.size() - 1]
	var before: Vector2 = positions[role] if path.size() < 2 else path[path.size() - 2]
	if is_timed(kind) and end.y > before.y + 0.01 and end.y - before.y > absf(end.x - before.x) * 0.5:
		errs.append("%s would be moving upfield at the snap." % role)
	if end.y > Formations.OFF_Y + 0.01:
		errs.append("%s has to end his motion off the line." % role)
	for other: String in positions:
		if other != role and (positions[other] as Vector2).distance_to(end) < Formations.MIN_GAP - 0.01 and not is_timed(kind):
			errs.append("%s would end his motion on top of %s." % [role, other])
	return errs
