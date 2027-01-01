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
	"46 Pro": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"46 Swim": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"46 Sink": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"46 Stack": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "FS", "SS"],
	"46 Nickel": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Buffalo Nickel": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"46 Goal Line": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"],
	"46 Bear": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bear 3 Sam": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bear 9": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "FS"],
	"Bama Base": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama Tite": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama Under": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama Split": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama Green": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama 40": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama 40 Point": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama 49": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Bama Flex": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Bama Even": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Bama Okie": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Bama Dime": ["DE1", "DT1", "DT2", "DE2", "MLB"],
	"Bama Dime Odd": ["DE1", "DT1", "DT2", "DE2", "MLB"],
	"Bama Nickel Base": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB"],
	"Bama Hippo": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"],
	"Bama Hippo Diamond": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "CB1", "SS"],
	"Bama Elephant": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "FS", "SS"],
	"Wis Tight Eagle": ["DE1", "DT1", "DT2", "DE2", "MLB", "SLB"],
	"Wis Split Eagle": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB"],
	"Wis Bear": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "SS"],
	"Wis Cobra": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SS"],
	"Wis Goal Line": ["DE1", "DT1", "DT2", "DE2", "MLB", "FS", "SS"],
	"Wis Badger 33": ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "CB1", "SS"],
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
	"46 Pro": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L9", "MLB": "00", "SLB": "R9"},
	"46 Swim": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L40", "MLB": "00", "SLB": "R40"},
	"46 Sink": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L40", "MLB": "00", "SLB": "R9"},
	"46 Stack": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L9", "MLB": "R10", "SLB": "R40", "FS": "L20", "SS": "R9"},
	"46 Nickel": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L30", "MLB": "R30"},
	"Buffalo Nickel": {"DE1": "L5", "DT1": "L2", "DT2": "R2", "DE2": "R5", "WLB": "L30", "MLB": "R30"},
	"46 Goal Line": {"DE1": "L4", "DT1": "L2i", "DT2": "R2i", "DE2": "R4", "WLB": "L9", "MLB": "L20", "SLB": "R9", "SS": "R20"},
	"46 Bear": {"DE1": "L3", "DT1": "0", "DT2": "R3", "DE2": "R9", "WLB": "L9", "MLB": "L40", "SLB": "R40"},
	"Bear 3 Sam": {"DE1": "L3", "DT1": "0", "DT2": "R3", "DE2": "R9", "WLB": "L9", "MLB": "00", "SLB": "L5"},
	"Bear 9": {"DE1": "L3", "DT1": "0", "DT2": "R3", "DE2": "R9", "WLB": "L9", "MLB": "L40", "SLB": "R40", "FS": "00"},
	"Bama Base": {"DE1": "L5", "DT1": "0", "DT2": "R5", "DE2": "R9", "WLB": "L9", "MLB": "L30", "SLB": "R30"},
	"Bama Tite": {"DE1": "L4i", "DT1": "0", "DT2": "R4i", "DE2": "R9", "WLB": "L9", "MLB": "L20", "SLB": "R20"},
	"Bama Under": {"DE1": "L3", "DT1": "R1", "DT2": "R5", "DE2": "R9", "WLB": "L9", "MLB": "L10", "SLB": "R30"},
	"Bama Split": {"DE1": "L3", "DT1": "0", "DT2": "R5", "DE2": "R9", "WLB": "L9", "MLB": "L30", "SLB": "R30"},
	"Bama Green": {"DE1": "L5", "DT1": "L3", "DT2": "R1", "DE2": "R5", "WLB": "L30", "MLB": "R30", "SLB": "R9"},
	"Bama 40": {"DE1": "L5", "DT1": "L2i", "DT2": "R3", "DE2": "R6", "WLB": "L40", "MLB": "R10", "SLB": "R50"},
	"Bama 40 Point": {"DE1": "L5", "DT1": "L2i", "DT2": "R3", "DE2": "R9", "WLB": "L10", "MLB": "R40", "SLB": "R7"},
	"Bama 49": {"DE1": "L9", "DT1": "L2i", "DT2": "R3", "DE2": "R9", "WLB": "L40", "MLB": "R10", "SLB": "R40"},
	"Bama Flex": {"DE1": "L5", "DT1": "L2i", "DT2": "R3", "DE2": "R6", "WLB": "R40", "MLB": "L20"},
	"Bama Even": {"DE1": "L5", "DT1": "L2i", "DT2": "R2i", "DE2": "R9", "WLB": "R50", "MLB": "L20"},
	"Bama Okie": {"DE1": "L5", "DT1": "L1", "DT2": "R3", "DE2": "R9", "WLB": "R40", "MLB": "L30"},
	"Bama Dime": {"DE1": "L5", "DT1": "L2i", "DT2": "R3", "DE2": "R5", "MLB": "R30"},
	"Bama Dime Odd": {"DE1": "L4i", "DT1": "0", "DT2": "R4i", "DE2": "R20", "MLB": "L20"},
	"Bama Nickel Base": {"DE1": "L5", "DT1": "0", "DT2": "R5", "DE2": "R9", "WLB": "R20", "MLB": "L20"},
	"Bama Hippo": {"DE1": "L5", "DT1": "L2i", "DT2": "R2i", "DE2": "R5", "WLB": "L9", "MLB": "R30", "SLB": "R9", "SS": "L30"},
	"Bama Hippo Diamond": {"DE1": "L3", "DT1": "0", "DT2": "R3", "DE2": "R9", "WLB": "L9", "MLB": "R40", "SLB": "R7", "CB1": "L5", "SS": "L40"},
	"Bama Elephant": {"DE1": "L9", "DT1": "L3", "DT2": "R3", "DE2": "R9", "WLB": "L5", "MLB": "R10", "SLB": "R7", "FS": "0", "SS": "R50"},
	"Wis Tight Eagle": {"DE1": "L5", "DT1": "L1", "DT2": "R3", "DE2": "R6", "MLB": "L20", "SLB": "R20"},
	"Wis Split Eagle": {"DE1": "L5", "DT1": "L3", "DT2": "R1", "DE2": "R5", "WLB": "L30", "MLB": "R30", "SLB": "R9"},
	"Wis Bear": {"DE1": "L3", "DT1": "0", "DT2": "R3", "DE2": "R9", "WLB": "L5", "MLB": "L40", "SLB": "R7", "SS": "R40"},
	"Wis Cobra": {"DE1": "L9", "DT1": "L4i", "DT2": "R4i", "DE2": "R9", "WLB": "L30", "MLB": "R30", "SS": "0"},
	"Wis Goal Line": {"DE1": "L9", "DT1": "L4i", "DT2": "R4i", "DE2": "R9", "MLB": "00", "FS": "0", "SS": "R50"},
	"Wis Badger 33": {"DE1": "L9", "DT1": "L3", "DT2": "0", "DE2": "R3", "WLB": "L5", "MLB": "L30", "SLB": "R7", "CB1": "R9", "SS": "R30"},
}


## Where a grouping lines up before anybody has been moved (see DefPersonnel):
## the front everybody knows it by if there is one, or else a plain one. The
## linemen are on the line with whoever stands in for one, the linebackers in a
## row behind them, and the backs outside, deep and then over the slots.
static func start(group: String) -> Dictionary:
	match group if DefPersonnel.known(group) else DefPersonnel.USUAL:
		"4-3-4": return base()
		"3-4-4": return okie()
		"4-2-5": return nickel()
		"4-1-6": return dime()
	var kinds := {}
	for role: String in FC.DEF_ROLES:
		kinds[role] = DefPersonnel.kind(group, role)
	var out := {}
	var line: Array = ["DE1", "DT1"]
	line.append_array(FC.DEF_ROLES.filter(func(r: String) -> bool: return kinds[r] == "DL" and r not in FC.DL_ROLES))
	line.append_array(["DT2", "DE2"])
	var gap := minf(2.4, 17.0 / (line.size() - 1))
	for i in line.size():
		var x := (i - (line.size() - 1) / 2.0) * gap
		var down: bool = kinds[line[i]] == "DL"
		# A man who stands up on the end of the line stands a little wider.
		if not down and i in [0, line.size() - 1]:
			x += 0.8 * signf(x)
		out[line[i]] = Vector2(x, MIN_Y if down else 1.0)
	var row := ["CB1", "FS", "WLB", "MLB", "SLB", "SS", "CB2"].filter(
		func(r: String) -> bool: return kinds[r] == "LB" and not out.has(r))
	for i in row.size():
		out[row[i]] = Vector2((i - (row.size() - 1) / 2.0) * minf(3.5, 16.0 / maxi(1, row.size() - 1)), 4.5)
	var alone: bool = kinds["FS"] != "DB" or kinds["SS"] != "DB"
	var usual := {
		"CB1": Vector2(-18.0, 6.0), "CB2": Vector2(18.0, 6.0),
		"FS": Vector2(0.0 if alone else -10.0, 14.0), "SS": Vector2(0.0 if alone else 10.0, 14.0),
	}
	var slots := [Vector2(-9.0, 5.0), Vector2(9.0, 5.0), Vector2(0.0, 8.0)]
	for role: String in ["CB1", "CB2", "FS", "SS", "SLB", "WLB", "MLB"]:
		if not out.has(role):
			out[role] = usual[role] if usual.has(role) else slots.pop_front()
	return out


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


# ------------------------------------------------------------------ the 1985 Chicago Bears' fronts

## The Bears' 4-3: tackles head up on the guards, both outside linebackers up
## on the line outside the ends, and the strong safety down on the tight end's
## side.
static func pro_46() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-3.3, 0.9)
	f["DT1"] = Vector2(-1.4, 0.9)
	f["DT2"] = Vector2(1.4, 0.9)
	f["DE2"] = Vector2(3.3, 0.9)
	f["WLB"] = Vector2(-4.8, 1.0)
	f["MLB"] = Vector2(0.0, 4.5)
	f["SLB"] = Vector2(5.0, 1.0)
	f["FS"] = Vector2(-5.0, 12.0)
	f["SS"] = Vector2(8.0, 6.0)
	return f


## The same four down with both outside linebackers back over the tackles.
static func swim_46() -> Dictionary:
	var f := pro_46()
	f["WLB"] = Vector2(-2.8, 4.5)
	f["SLB"] = Vector2(2.8, 4.5)
	return f


## Only the weak-side linebacker back: the strong-side one is on the tight end.
static func sink_46() -> Dictionary:
	var f := pro_46()
	f["WLB"] = Vector2(-2.8, 4.5)
	return f


## The strong safety on the line over the tight end and the free safety in
## with the linebackers. The corners are all there is deep.
static func stack_46() -> Dictionary:
	var f := pro_46()
	f["SS"] = Vector2(5.0, 1.0)
	f["SLB"] = Vector2(2.8, 4.5)
	f["MLB"] = Vector2(0.7, 4.5)
	f["FS"] = Vector2(-1.4, 4.5)
	f["CB1"] = Vector2(-16.0, 9.0)
	f["CB2"] = Vector2(16.0, 9.0)
	return f


## The Bears' nickel: the extra back and the free safety both deep, and the
## strong safety up near the line.
static func nickel_46() -> Dictionary:
	var f := pro_46()
	f["WLB"] = Vector2(-2.1, 4.5)
	f["MLB"] = Vector2(2.1, 4.5)
	f["SLB"] = Vector2(-10.0, 13.0)
	f["FS"] = Vector2(10.0, 13.0)
	f["SS"] = Vector2(8.0, 5.0)
	return f


## The nickel with one man deep: the extra back and the strong safety are both
## up near the line, one on each side, and either can come off the edge.
static func buffalo() -> Dictionary:
	var f := nickel_46()
	f["SLB"] = Vector2(-7.5, 3.5)
	f["SS"] = Vector2(7.5, 3.5)
	f["FS"] = Vector2(0.0, 13.0)
	return f


## Seven on the line and two linebackers right behind them, for a yard to go.
## The free safety is the man outside the tight end.
static func goal_line_46() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-2.8, 0.9)
	f["DT1"] = Vector2(-1.1, 0.9)
	f["DT2"] = Vector2(1.1, 0.9)
	f["DE2"] = Vector2(2.8, 0.9)
	f["WLB"] = Vector2(-4.8, 1.0)
	f["SLB"] = Vector2(5.0, 1.0)
	f["MLB"] = Vector2(-1.4, 4.5)
	f["SS"] = Vector2(1.4, 4.5)
	f["FS"] = Vector2(6.6, 1.2)
	f["CB1"] = Vector2(-16.0, 2.0)
	f["CB2"] = Vector2(16.0, 2.0)
	return f


## The 46 as the Bears ran it with four linebackers: the center and both guards
## covered, an outside linebacker on each end of the line, and two more over
## the tackles. The strong safety has the tight end.
static func bear_46() -> Dictionary:
	var f := base()
	f["DE1"] = Vector2(-2.0, 0.9)
	f["DT1"] = Vector2(0.0, 0.9)
	f["DT2"] = Vector2(2.0, 0.9)
	f["DE2"] = Vector2(5.0, 1.0)
	f["WLB"] = Vector2(-4.8, 1.0)
	f["MLB"] = Vector2(-2.8, 4.5)
	f["SLB"] = Vector2(2.8, 4.5)
	f["SS"] = Vector2(6.0, 4.5)
	f["FS"] = Vector2(0.0, 12.0)
	f["CB1"] = Vector2(-18.0, 2.5)
	f["CB2"] = Vector2(18.0, 2.5)
	return f


## The same line with one inside linebacker up in it on the weak side and the
## other alone behind the nose.
static func bear_3_sam() -> Dictionary:
	var f := bear_46()
	f["MLB"] = Vector2(0.0, 4.5)
	f["SLB"] = Vector2(-3.3, 1.0)
	f["SS"] = Vector2(8.0, 6.0)
	return f


## The same line with the free safety stacked right behind the nose.
static func bear_9() -> Dictionary:
	var f := bear_46()
	f["FS"] = Vector2(0.0, 4.5)
	f["SS"] = Vector2(6.5, 6.0)
	return f


# ------------------------------------------------------------------ the 2008 Alabama fronts

## The men in each of Alabama's fronts who are up on the line on their feet,
## and where everybody stands who has no technique there: the corners, the
## safeties, and a back who is out over a slot receiver. What each front is,
## and who is who in it, is in AlabamaPlaybook.
const BAMA_UP := {
	"Bama Base": ["DE2", "WLB"], "Bama Tite": ["DE2", "WLB"], "Bama Under": ["DE2", "WLB"], "Bama Split": ["DE2", "WLB"],
	"Bama Green": ["SLB"], "Bama 40": [], "Bama 40 Point": ["SLB"], "Bama 49": [],
	"Bama Flex": [], "Bama Even": [], "Bama Okie": ["DE2"], "Bama Dime": [], "Bama Dime Odd": [],
	"Bama Nickel Base": ["DE2"], "Bama Hippo": ["SLB", "WLB"], "Bama Hippo Diamond": ["SLB", "WLB", "CB1"],
	"Bama Elephant": ["SLB", "WLB"],
}
const BAMA_TWO_DEEP := {"CB1": Vector2(-18.0, 6.0), "CB2": Vector2(18.0, 6.0), "FS": Vector2(-8.0, 12.0), "SS": Vector2(8.0, 12.0)}
## With an extra back on, the strong safety is over the slot receiver's side
## and the free safety over the tight end's.
const BAMA_SUB := {"SLB": Vector2(-9.0, 5.0), "SS": Vector2(-8.0, 12.0), "FS": Vector2(8.0, 12.0)}
const BAMA_REST := {
	"Bama Flex": BAMA_SUB, "Bama Even": BAMA_SUB, "Bama Okie": BAMA_SUB, "Bama Nickel Base": BAMA_SUB,
	"Bama Dime": {"SLB": Vector2(9.0, 5.0), "WLB": Vector2(-9.0, 5.0)},
	"Bama Dime Odd": {"SLB": Vector2(-9.0, 5.0), "WLB": Vector2(9.0, 5.0), "SS": Vector2(-8.0, 12.0), "FS": Vector2(8.0, 12.0)},
	"Bama Hippo": {"CB1": Vector2(-8.0, 12.0), "FS": Vector2(7.5, 9.0)},
	"Bama Hippo Diamond": {"FS": Vector2(0.0, 10.0), "CB2": Vector2(18.0, 2.5)},
	"Bama Elephant": {"CB1": Vector2(-3.6, 4.5), "CB2": Vector2(18.0, 2.5)},
}


## Where a technique stands against a tight end on the offense's right, at
## this depth: "R3" is 2 yards right of the ball.
static func tech_spot(tech: String, y: float) -> Vector2:
	var t := RushFront.bare(tech)
	var side := float(RushFront.named_side(tech))
	var x: float = RushFront.TECH_X[t] if RushFront.TECH_X.has(t) else RushFront.OFF_TECH_X[t]
	# There is no tight end on the left to line up on: a 9 there is a wide 9.
	if side < 0.0 and t == "9":
		x = RushFront.WIDE_NINE_X
	return Vector2(side * x, y)


## One of Alabama's fronts: every man in its box where his technique stands.
static func bama(name: String) -> Dictionary:
	var f := {}
	var tech: Dictionary = TECHS[name]
	for role: String in tech:
		var down := RushFront.is_down(tech[role])
		f[role] = tech_spot(tech[role], (1.0 if role in BAMA_UP[name] else 0.9) if down else 4.5)
	for role: String in BAMA_REST.get(name, {}):
		f[role] = BAMA_REST[name][role]
	for role: String in BAMA_TWO_DEEP:
		if not f.has(role):
			f[role] = BAMA_TWO_DEEP[role]
	return f


# ------------------------------------------------------------------ the 1998 Wisconsin fronts

## The men in each of Wisconsin's fronts who are up on the line on their feet,
## and where everybody stands who has no technique there. What each front is,
## and who is who in it, is in WisconsinPlaybook.
const WIS_UP := {
	"Wis Tight Eagle": [], "Wis Split Eagle": ["SLB"], "Wis Bear": ["SLB", "WLB"],
	"Wis Cobra": [], "Wis Goal Line": [], "Wis Badger 33": ["WLB", "SLB", "CB1"],
}
const WIS_REST := {
	"Wis Tight Eagle": {"WLB": Vector2(-7.1, 4.0), "SS": Vector2(7.3, 4.0), "CB1": Vector2(-18.0, 7.0), "CB2": Vector2(18.0, 7.0), "FS": Vector2(3.0, 11.0)},
	"Wis Split Eagle": {"CB1": Vector2(-18.0, 7.0), "CB2": Vector2(18.0, 7.0), "SS": Vector2(-8.0, 10.0), "FS": Vector2(6.0, 10.0)},
	"Wis Bear": {"CB1": Vector2(-18.0, 8.0), "CB2": Vector2(18.0, 8.0), "FS": Vector2(2.0, 12.0)},
	"Wis Cobra": {"SLB": Vector2(7.3, 4.0), "CB1": Vector2(-7.3, 4.0), "CB2": Vector2(17.0, 10.0), "FS": Vector2(-0.8, 10.0)},
	"Wis Goal Line": {"WLB": Vector2(-7.1, 1.4), "SLB": Vector2(7.1, 1.4), "CB1": Vector2(-3.6, 4.5), "CB2": Vector2(18.0, 2.5)},
	"Wis Badger 33": {"FS": Vector2(0.0, 7.0), "CB2": Vector2(18.0, 4.0)},
}


## One of Wisconsin's fronts: every man in its box where his technique stands.
static func wisconsin(name: String) -> Dictionary:
	var f := {}
	var tech: Dictionary = TECHS[name]
	for role: String in tech:
		var down := RushFront.is_down(tech[role])
		f[role] = tech_spot(tech[role], (1.0 if role in WIS_UP[name] else 0.9) if down else 4.5)
	for role: String in WIS_REST[name]:
		f[role] = WIS_REST[name][role]
	return f


## Where everybody stands in each built-in formation, by its name, in the
## order they are offered.
static func built_in() -> Dictionary:
	var out := {
		"4-3 Base": base(), "4-3 Pressure": pressure(), "Prevent": prevent(),
		"4-3 Over": over(), "Under Front": under(), "3-4 Okie": okie(),
		"Nickel 4-2-5": nickel(), "Dime 4-1-6": dime(), "Bear 46": bear(),
		"46 Pro": pro_46(), "46 Swim": swim_46(), "46 Sink": sink_46(), "46 Stack": stack_46(),
		"46 Nickel": nickel_46(), "Buffalo Nickel": buffalo(), "46 Goal Line": goal_line_46(),
		"46 Bear": bear_46(), "Bear 3 Sam": bear_3_sam(), "Bear 9": bear_9(),
	}
	for name: String in BAMA_UP:
		out[name] = bama(name)
	for name: String in WIS_UP:
		out[name] = wisconsin(name)
	return out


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
