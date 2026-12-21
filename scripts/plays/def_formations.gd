class_name DefFormations
extends RefCounted
## Defensive alignments in the offense's play space: x is yards right of the
## ball as the offense sees it, y is yards across the line of scrimmage.
##
## A formation is only where the eleven stand before the snap. What each man
## does is a separate choice (see DefAssign); a man-to-man defender will also
## slide across to line up over his man.

const MIN_Y := 0.9           # the nearest anyone may be to the ball without being offside
const MAX_Y := 20.0          # still on the diagram
const MAX_X := 23.0
const MIN_GAP := 1.0


## Four down linemen, three linebackers, two corners, two deep safeties.
static func base() -> Dictionary:
	return {
		# Left to right as the offense sees it: a 5, a 3, a 2i and a 9 technique.
		"DE1": Vector2(-4.4, 0.9), "DT1": Vector2(-2.0, 0.9),
		"DT2": Vector2(1.1, 0.9), "DE2": Vector2(5.2, 0.9),
		"WLB": Vector2(-4.8, 4.6), "MLB": Vector2(0.0, 4.9), "SLB": Vector2(4.8, 4.6),
		"CB1": Vector2(-18.0, 6.0), "CB2": Vector2(18.0, 6.0),
		"FS": Vector2(-10.0, 14.0), "SS": Vector2(10.0, 14.0),
	}


## Two linebackers walked up into the gaps and one safety deep.
static func pressure() -> Dictionary:
	var f := base()
	f["MLB"] = Vector2(-0.4, 2.6)
	f["SLB"] = Vector2(3.6, 2.4)
	f["CB1"] = Vector2(-18.0, 2.5)
	f["CB2"] = Vector2(18.0, 2.5)
	f["FS"] = Vector2(0.5, 9.0)
	f["SS"] = Vector2(6.5, 5.0)
	return f


## Everybody off the ball, to keep the play in front.
static func prevent() -> Dictionary:
	var f := base()
	f["WLB"] = Vector2(-7.0, 7.0)
	f["MLB"] = Vector2(0.0, 8.0)
	f["SLB"] = Vector2(7.0, 7.0)
	f["CB1"] = Vector2(-18.0, 10.0)
	f["CB2"] = Vector2(18.0, 10.0)
	f["FS"] = Vector2(-9.0, 18.0)
	f["SS"] = Vector2(9.0, 18.0)
	return f


static func built_in() -> Dictionary:
	return {"4-3 Base": base(), "4-3 Pressure": pressure(), "Prevent": prevent()}


## The nearest legal spot to `pos`.
static func snap(_role: String, pos: Vector2) -> Vector2:
	return Vector2(
		snappedf(clampf(pos.x, -MAX_X, MAX_X), 0.1),
		snappedf(clampf(pos.y, MIN_Y, MAX_Y), 0.1))


## Plain-language problems with a formation; empty means it is legal.
static func validate(positions: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if not positions.has(role):
			errs.append("%s is missing." % role)
	if not errs.is_empty():
		return errs
	if positions.size() != FC.DEF_ROLES.size():
		errs.append("A defense needs exactly 11 players.")
		return errs
	for role: String in FC.DEF_ROLES:
		var p: Vector2 = positions[role]
		if p.y < MIN_Y - 0.01:
			errs.append("%s is offside." % role)
		elif p.y > MAX_Y + 0.01:
			errs.append("%s is too deep." % role)
		if absf(p.x) > MAX_X + 0.01:
			errs.append("%s is too close to the sideline." % role)
	for i in FC.DEF_ROLES.size():
		for j in range(i + 1, FC.DEF_ROLES.size()):
			var a: String = FC.DEF_ROLES[i]
			var b: String = FC.DEF_ROLES[j]
			if (positions[a] as Vector2).distance_to(positions[b]) < MIN_GAP - 0.01:
				errs.append("%s and %s are too close together." % [a, b])
	return errs
