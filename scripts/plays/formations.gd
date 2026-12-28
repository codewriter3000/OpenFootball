class_name Formations
extends RefCounted
## Offensive formations in play space. Seven players are on the line
## (y = LINE_Y); everyone else is at least a yard deeper.
##
## Receiver roles keep the same side in every formation so defensive
## matchups can refer to them by name:
##   X  split end, left      H  slot, left
##   Z  flanker, right       Y  tight end / slot, right

const LINE_Y := -0.7
const OFF_Y := -1.6

# Limits for formations made in the designer.
const MAX_X := 22.0          # still in bounds with the ball on either hash
const MAX_DEPTH := -8.5
const QB_MIN_Y := -7.0
const QB_MAX_Y := -1.8       # under centre
const MIN_GAP := 1.0
const ATTACHED_X := 5.5      # this close to the ball he is part of the line or backfield
## The men each formation is run with, where they are not the usual ones (see
## Personnel).
const PERSONNEL := {"Ace": "12", "I-Form": "21", "Spread": "10"}
## The formations that came later. A play saved before a file said whose
## formation it was in cannot have meant one of these.
const LATER := ["Ace", "I-Form", "Spread"]
const ELIGIBLE := ["X", "H", "Z", "Y", "RB"]


static func _line() -> Dictionary:
	return {
		"LT": Vector2(-2.8, LINE_Y),
		"LG": Vector2(-1.4, LINE_Y),
		"C": Vector2(0.0, LINE_Y),
		"RG": Vector2(1.4, LINE_Y),
		"RT": Vector2(2.8, LINE_Y),
	}


## QB under centre, one back, tight end right, three wide.
static func singleback() -> Dictionary:
	var f := _line()
	f["Y"] = Vector2(4.3, LINE_Y)
	f["X"] = Vector2(-18.0, LINE_Y)
	f["H"] = Vector2(-10.0, OFF_Y)
	f["Z"] = Vector2(17.0, OFF_Y)
	f["QB"] = Vector2(0.0, -1.8)
	f["RB"] = Vector2(0.0, -6.5)
	return f


## QB five yards deep, back beside him, two receivers each side.
static func shotgun() -> Dictionary:
	var f := _line()
	f["X"] = Vector2(-18.0, LINE_Y)
	f["Z"] = Vector2(18.0, LINE_Y)
	f["H"] = Vector2(-9.0, OFF_Y)
	f["Y"] = Vector2(9.0, OFF_Y)
	f["QB"] = Vector2(0.0, -5.0)
	f["RB"] = Vector2(1.8, -5.0)
	return f


## Under centre with a tight end on each side of the line.
static func ace() -> Dictionary:
	var f := singleback()
	f["H"] = Vector2(-4.4, OFF_Y)
	return f


## Under centre with one back in front of the other.
static func i_form() -> Dictionary:
	var f := singleback()
	f["H"] = Vector2(0.0, -4.4)
	f["RB"] = Vector2(0.0, -7.2)
	return f


## Out of the gun with four receivers, as wide as the field allows.
static func spread() -> Dictionary:
	var f := shotgun()
	f["X"] = Vector2(-20.0, LINE_Y)
	f["Z"] = Vector2(20.0, LINE_Y)
	f["H"] = Vector2(-11.0, OFF_Y)
	f["Y"] = Vector2(11.0, OFF_Y)
	f["RB"] = Vector2(-1.8, -5.0)
	return f


static func built_in() -> Dictionary:
	return {"Singleback": singleback(), "Shotgun": shotgun(), "Ace": ace(), "I-Form": i_form(), "Spread": spread()}


static func on_line(pos: Vector2) -> bool:
	return pos.y >= -1.0


## The nearest spot to `pos` this player may be dragged to: linemen do not
## move, the QB only moves back and forth, everyone else is either on the line
## or clearly off it.
static func snap(role: String, pos: Vector2) -> Vector2:
	if role in FC.OL_ROLES:
		return _line()[role]
	if role == "QB":
		return Vector2(0.0, snappedf(clampf(pos.y, QB_MIN_Y, QB_MAX_Y), 0.1))
	var x := snappedf(clampf(pos.x, -MAX_X, MAX_X), 0.1)
	if pos.y > (LINE_Y + OFF_Y) * 0.5:
		return Vector2(x, LINE_Y)
	return Vector2(x, snappedf(clampf(pos.y, MAX_DEPTH, OFF_Y), 0.1))


## Plain-language problems with a formation; empty means it is legal.
static func validate(positions: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for role: String in FC.OFF_ROLES:
		if not positions.has(role):
			errs.append("%s is missing." % role)
	if not errs.is_empty():
		return errs
	if positions.size() != FC.OFF_ROLES.size():
		errs.append("A formation needs exactly 11 players.")
		return errs

	var line := _line()
	for role: String in line:
		if not (positions[role] as Vector2).is_equal_approx(line[role]):
			errs.append("%s has to stay in the offensive line." % role)
	var qb: Vector2 = positions["QB"]
	if absf(qb.x) > 0.01 or qb.y > QB_MAX_Y + 0.01 or qb.y < QB_MIN_Y - 0.01:
		errs.append("The QB has to be behind the center, at most 7 yards deep.")

	var left: Array[String] = []
	var right: Array[String] = []
	for role: String in ELIGIBLE:
		var p: Vector2 = positions[role]
		if absf(p.x) > MAX_X + 0.01:
			errs.append("%s is too close to the sideline." % role)
		if p.y > -0.2:
			errs.append("%s is offside." % role)
		elif p.y < MAX_DEPTH - 0.01:
			errs.append("%s is too deep." % role)
		elif on_line(p):
			if absf(p.x) < (line["RT"] as Vector2).x:
				errs.append("%s cannot line up inside the offensive line." % role)
			elif p.x < 0.0:
				left.append(role)
			else:
				right.append(role)
	for side: Array in [["left", left], ["right", right]]:
		var who: Array[String] = side[1]
		if who.is_empty():
			errs.append("Put one receiver on the line on the %s." % side[0])
		elif who.size() > 1:
			errs.append("Only one receiver can be on the line on the %s (%s are)." % [side[0], " and ".join(who)])

	for i in FC.OFF_ROLES.size():
		for j in range(i + 1, FC.OFF_ROLES.size()):
			var a: String = FC.OFF_ROLES[i]
			var b: String = FC.OFF_ROLES[j]
			if (positions[a] as Vector2).distance_to(positions[b]) < MIN_GAP - 0.01:
				errs.append("%s and %s are too close together." % [a, b])
	return errs
