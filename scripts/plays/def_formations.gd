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
const BOX_DEPTH := 6.0       # a man this close to the line,
const BOX_HALF := 7.0        # and this close to the ball, is in the box
const BOX_MIN := 4           # fewer in the box than this,
const BOX_MAX := 9           # or more than this, is worth a warning

## Who plays up at the line in each built-in formation.
const BOXES := {
	"4-3 Base": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"4-3 Pressure": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"],
	"Prevent": ["DE1", "DT1", "DT2", "DE2"],
	"4-3 Over": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Under Front": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"3-4 Okie": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Nickel 4-2-5": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Dime 4-1-6": ["DE1", "DT1", "DT2", "DE2", "MLB"],
	"Bear 46": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"],
}

## The technique each man in the box lines up in (see RushFront), for a tight
## end on the offense's right. In the three oldest formations a man is drawn
## near his technique and lines up in it: the weak-side end, drawn wide of
## the tackle, comes in to his outside shoulder. The strong safety in the
## pressure formation has none, because he is over the tight end wherever
## that man goes. In the other formations each man is drawn exactly where his
## technique puts him against a tight end.
const TECHS := {
	"4-3 Base": {"DE1": "L5", "DT1": "L3", "DT2": "R2i", "DE2": "R9", "WLB": "L90", "MLB": "00", "SLB": "R90"},
	"4-3 Pressure": {"DE1": "L5", "DT1": "L3", "DT2": "R2i", "DE2": "R9", "WLB": "L90", "MLB": "L10", "SLB": "R50"},
	"Prevent": {"DE1": "L5", "DT1": "L3", "DT2": "R2i", "DE2": "R9"},
	"4-3 Over": {"DE1": "L5", "DT1": "L1", "DT2": "R3", "DE2": "R9", "WLB": "L30", "MLB": "R10", "SLB": "R50"},
	"Under Front": {"DE1": "L5", "DT1": "L3", "DT2": "R1", "DE2": "R5", "WLB": "L10", "MLB": "R30", "SLB": "R9"},
	"3-4 Okie": {"DE1": "L4", "DT1": "0", "DT2": "R4", "DE2": "R9", "WLB": "L9", "MLB": "L20", "SLB": "R30"},
	"Nickel 4-2-5": {"DE1": "L5", "DT1": "L3", "DT2": "R2i", "DE2": "R5", "WLB": "L20", "MLB": "R30"},
	"Dime 4-1-6": {"DE1": "L9", "DT1": "L3", "DT2": "R3", "DE2": "R9", "MLB": "00"},
	"Bear 46": {"DE1": "L5", "DT1": "L3", "DT2": "0", "DE2": "R3", "WLB": "R9", "MLB": "L10", "SLB": "R7", "SS": "L40"},
}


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


## The 4-3 set to the tight end: the tackle on his side is a 3 technique and
## the end lines up outside him, the other tackle shades the center, and the
## three linebackers stand behind the gaps that leaves.
static func over() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-3.3, 0.9)
	f["DT1"] = Vector2(-0.6, 0.9)
	f["DT2"] = Vector2(2.0, 0.9)
	f["DE2"] = Vector2(5.0, 0.9)
	f["WLB"] = Vector2(-2.1, 4.5)
	f["MLB"] = Vector2(0.7, 4.5)
	f["SLB"] = Vector2(3.6, 4.5)
	return f


## The 4-3 set the other way: the 3 technique away from the tight end, a
## shade on the center toward him, and the strong-side linebacker up on the
## line outside the tight end.
static func under() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-3.3, 0.9)
	f["DT1"] = Vector2(-2.0, 0.9)
	f["DT2"] = Vector2(0.6, 0.9)
	f["DE2"] = Vector2(3.3, 0.9)
	f["WLB"] = Vector2(-0.7, 4.5)
	f["MLB"] = Vector2(2.1, 4.5)
	f["SLB"] = Vector2(5.0, 1.0)
	return f


## Three down linemen head up on the center and the two tackles, an outside
## linebacker standing on each edge and two inside linebackers behind. The
## right end and the weak-side linebacker are the two on the edges.
static func okie() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-2.8, 0.9)
	f["DT1"] = Vector2(0.0, 0.9)
	f["DT2"] = Vector2(2.8, 0.9)
	f["DE2"] = Vector2(5.0, 1.0)
	f["WLB"] = Vector2(-4.8, 1.0)
	f["MLB"] = Vector2(-1.4, 4.5)
	f["SLB"] = Vector2(2.1, 4.5)
	return f


## Four down, two linebackers, five behind them. The same eleven men: the
## strong-side linebacker goes out over the slot receiver.
static func nickel() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-3.3, 0.9)
	f["DE2"] = Vector2(3.3, 0.9)
	f["WLB"] = Vector2(-1.4, 4.5)
	f["MLB"] = Vector2(2.1, 4.5)
	f["SLB"] = Vector2(-9.0, 5.0)
	f["FS"] = Vector2(-8.0, 13.0)
	f["SS"] = Vector2(8.0, 13.0)
	return f


## Four down, one linebacker, six behind them: both outside linebackers are
## out over the slots and the ends line up wide.
static func dime() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-4.8, 0.9)
	f["DT2"] = Vector2(2.0, 0.9)
	f["DE2"] = Vector2(5.0, 0.9)
	f["WLB"] = Vector2(-9.0, 5.0)
	f["MLB"] = Vector2(0.0, 4.5)
	f["SLB"] = Vector2(8.0, 5.0)
	f["CB1"] = Vector2(-18.0, 7.0)
	f["CB2"] = Vector2(18.0, 7.0)
	f["FS"] = Vector2(-9.0, 15.0)
	f["SS"] = Vector2(9.0, 15.0)
	return f


## Eight up: the center and both guards covered, two linebackers on the line
## either side of the tight end, the strong safety down at linebacker depth
## and the corners up tight. One safety is all there is behind it.
static func bear() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-3.3, 0.9)
	f["DT2"] = Vector2(0.0, 0.9)
	f["DE2"] = Vector2(2.0, 0.9)
	f["WLB"] = Vector2(5.0, 1.0)
	f["MLB"] = Vector2(-0.7, 4.5)
	f["SLB"] = Vector2(3.9, 1.0)
	f["SS"] = Vector2(-2.8, 4.5)
	f["FS"] = Vector2(0.0, 12.0)
	f["CB1"] = Vector2(-18.0, 2.5)
	f["CB2"] = Vector2(18.0, 2.5)
	return f


## Where everybody stands in each built-in formation, by its name, in the
## order they are offered.
static func built_in() -> Dictionary:
	return {
		"4-3 Base": base(), "4-3 Pressure": pressure(), "Prevent": prevent(),
		"4-3 Over": over(), "Under Front": under(), "3-4 Okie": okie(),
		"Nickel 4-2-5": nickel(), "Dime 4-1-6": dime(), "Bear 46": bear(),
	}


## A formation as it is kept: {"name", "positions", "box", "tech"}. The box is
## who plays up at the line (they stand where the formation puts them); "tech"
## gives a man in it a technique to line up in. Both may be left out: the box
## is then worked out from where everybody stands.
static func make(name: String, positions: Dictionary, box: Array = [], tech: Dictionary = {}) -> Dictionary:
	var f := {"name": name, "positions": positions.duplicate()}
	if not box.is_empty():
		f["box"] = _in_order(box)
	if not tech.is_empty():
		f["tech"] = tech.duplicate()
	return f


## The built-in formations in that shape, in the order they are offered. Each
## names its box and gives its techniques.
static func shaped() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all := built_in()
	for name: String in all:
		out.append(make(name, all[name], BOXES.get(name, []), TECHS.get(name, {})))
	return out


## One built-in formation in that shape; empty for a name that is not one.
static func built(name: String) -> Dictionary:
	var all := built_in()
	if not all.has(name):
		return {}
	return make(name, all[name], BOXES.get(name, []), TECHS.get(name, {}))


## Who is in the box when nobody has said: the four down linemen, and anybody
## else standing close to the line and close to the ball.
static func default_box(positions: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if role in FC.DL_ROLES:
			out.append(role)
		elif positions.has(role):
			var v: Vector2 = positions[role]
			if v.y <= BOX_DEPTH and absf(v.x) <= BOX_HALF:
				out.append(role)
	return out


## Who is in a formation's box: the men it names, or the ones worked out from
## where they stand. The down linemen always are.
static func box_of(formation: Dictionary) -> Array[String]:
	var named: Variant = formation.get("box")
	if not named is Array or (named as Array).is_empty():
		return default_box(formation.get("positions", {}))
	return _in_order((named as Array) + FC.DL_ROLES)


## A play moved onto another formation. The men in the new box line up where
## the formation puts them, in its techniques, and lose any place of their own.
## Anybody who was in the old box and is not in the new one goes to the
## formation's spot for him too. Everybody else stays exactly where the play
## had him.
##
## `old_box` empty means the box worked out from the play's own spots.
## Returns {"positions": all eleven, "box": the new box, "taken": who went to
## the formation's spot (a technique of his own goes with the old spot),
## "tech": the techniques the formation gives those men, "unplace": whose
## `place` is to be forgotten}.
static func rebox(play_positions: Dictionary, old_box: Array, formation: Dictionary) -> Dictionary:
	var spots: Dictionary = formation.get("positions", {})
	var gives: Dictionary = formation.get("tech", {}) if formation.get("tech") is Dictionary else {}
	var new_box := box_of(formation)
	var was: Array = old_box if not old_box.is_empty() else default_box(play_positions)
	var positions := {}
	var tech := {}
	var taken: Array[String] = []
	var unplace: Array[String] = []
	for role: String in FC.DEF_ROLES:
		var inside := role in new_box
		if (inside or role in was) and spots.has(role):
			positions[role] = spots[role]
			taken.append(role)
			if gives.has(role):
				tech[role] = gives[role]
		elif play_positions.has(role):
			positions[role] = play_positions[role]
		elif spots.has(role):
			positions[role] = spots[role]
		if inside:
			unplace.append(role)
	return {"positions": positions, "box": new_box, "taken": taken, "tech": tech, "unplace": unplace}


## Things about a formation that are worth a second look. None of them stops
## it being saved. `box` empty means the box worked out from the spots.
static func warnings(positions: Dictionary, box: Array = []) -> Array[String]:
	var out: Array[String] = []
	var n := box.size() if not box.is_empty() else default_box(positions).size()
	if n < BOX_MIN:
		out.append("Only %d in the box: there is nobody to stop a run up the middle." % n)
	elif n > BOX_MAX:
		out.append("%d in the box: that leaves %d to cover the whole field." % [n, FC.DEF_ROLES.size() - n])
	return out


## The defenders in `roles`, each once, in the order they are always listed.
static func _in_order(roles: Array) -> Array[String]:
	var out: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if role in roles:
			out.append(role)
	return out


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
