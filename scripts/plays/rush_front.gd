class_name RushFront
extends RefCounted
## Gaps and techniques: where each rusher lines up on the offensive line, and
## which gap he is responsible for.
##
## Gaps are numbered outward from the ball, negative on the offense's left:
##   1 = A (center / guard)     2 = B (guard / tackle)
##   3 = C (outside the tackle) 4 = D (outside an attached tight end)
##
## A technique is the usual number for a spot along the line: even is head up
## on a blocker, odd is on a shoulder, and an "i" is the inside one. A
## linebacker off the ball has the same number with a nought after it. A call
## may say "R3" or "L2i" to put a man on one side; a bare "3" means the side he
## already stands on.
##
## A man who is given a technique lines up in it (see `spot`). For anybody
## else everything is worked out from where he stands, so a call made in the
## play designer gets gaps too. A `rush` assignment may name its own "gap".
## The gaps a call names are drawn against a tight end: on a side that has
## none there is no D gap, and the men sent outside the tackle there close in
## (see `assign`).

const GAP_X := {1: 0.7, 2: 2.1, 3: 3.6, 4: 5.2}
const LETTERS := ["", "A", "B", "C", "D"]
const WIDE_GAP := 5              # outside everybody: where a corner comes from. Nobody is given it by where he stands
static var WIDE_X := 8.0
static var ON_LINE := 1.5        # this close to the ball he is a down rusher, not a blitzer
static var NO_TIGHT_END := 2.0   # how much less a D gap appeals with nobody to line up outside of
const EDGE_GAP := 3
const OUTSIDE_GAP := 4           # the D gap: it is only there with a tight end to be outside of

## Where each technique stands, in yards from the ball, against a line whose
## guards are 1.4 out, tackles 2.8 and tight end 4.3. A shade is half a man
## outside his blocker or a third of one inside him. The 7, 6 and 9 go with the
## tight end wherever he really is (see TIGHT_END_SHADE).
const TECH_X := {"0": 0.0, "1": 0.6, "2i": 1.1, "2": 1.4, "3": 2.0, "4i": 2.5, "4": 2.8, "5": 3.3, "7": 3.9, "6": 4.3, "9": 5.0}
## The gap a man in each technique plays, counted out from the ball.
const TECH_GAP := {"0": 1, "1": 1, "2i": 1, "2": 1, "3": 2, "4i": 2, "4": 2, "5": 3, "7": 3, "6": 3, "9": 4}
## A man head up on a blocker has a gap on either side of him.
const TWO_GAP := ["0", "2", "4", "6"]
## The same for a linebacker off the ball: over the center, in the A gap, over
## the guard, in the B gap, over the tackle, in the C gap, and outside the
## tight end. That last one goes with the tight end as a 9 does.
const OFF_TECH_X := {"00": 0.0, "10": 0.7, "20": 1.4, "30": 2.1, "40": 2.8, "50": 3.6, "90": 5.0}
const OFF_GAP := {"00": 1, "10": 1, "20": 1, "30": 2, "40": 3, "50": 3, "90": 4}
const OFF_EDGE := "90"           # the linebacker's technique that lines up on the tight end
static var OFF_EDGE_FROM := 4.2  # a linebacker this far out or further is in it
## How far from the tight end the three techniques that line up on him stand:
## inside shoulder, head up, outside shoulder.
const TIGHT_END_SHADE := {"7": -0.4, "6": 0.0, "9": 0.7}
static var TIGHT_END_X := 4.3    # where a tight end usually is; the numbers in `technique` are for him there
static var LINE_Y := 0.9         # how far off the ball a man with his hand down is
static var STAND_UP_Y := 1.0     # and a man on the line standing up
static var OFF_DEPTH := 4.5      # how deep a linebacker stands when the play has not said
static var OFF_WIDE := 7.0       # further out than this he is no linebacker in the box
static var WIDE_NINE_X := 4.8    # a 9 technique with no tight end to line up on
static var MIN_GAP := 1.0        # two men nearer than this are on one spot,
static var CROWD_STEP := 1.0     # and the second to arrive moves this far out
const CROWD_TRIES := 8


static func gap_x(gap: int) -> float:
	if absi(gap) >= WIDE_GAP:
		return signf(gap) * WIDE_X
	return signf(gap) * float(GAP_X[absi(gap)])


## "left B gap", as the offense sees it.
static func gap_name(gap: int) -> String:
	if gap == 0:
		return ""
	var side := "left" if gap < 0 else "right"
	if absi(gap) >= LETTERS.size():
		return "wide %s side" % side
	return "%s %s gap" % [side, LETTERS[absi(gap)]]


## A tight end (or anybody else) on the line right next to the tackle.
static func has_tight_end(side: float, off_positions: Dictionary) -> bool:
	for role: String in Formations.ELIGIBLE:
		if not off_positions.has(role):
			continue
		var v: Vector2 = off_positions[role]
		if Formations.on_line(v) and v.x * side > 0.0 and absf(v.x) <= Formations.ATTACHED_X:
			return true
	return false


## How far from the ball the tight end on one side is, or 0 with none there.
## With two men who could be him it is the one next to the tackle.
static func tight_end_x(side: float, off_positions: Dictionary) -> float:
	var best := 0.0
	for role: String in Formations.ELIGIBLE:
		if not off_positions.has(role):
			continue
		var v: Vector2 = off_positions[role]
		if Formations.on_line(v) and v.x * side > 0.0 and absf(v.x) <= Formations.ATTACHED_X:
			if best == 0.0 or absf(v.x) < best:
				best = absf(v.x)
	return best


## The usual number for a spot along the line: even is head up, odd is on a
## shoulder, and an "i" is the inside one. "" for a man off the ball.
static func technique(at: Vector2, off_positions: Dictionary) -> String:
	if at.y > ON_LINE:
		return ""
	var x := absf(at.x)
	for row: Array in [[0.3, "0"], [0.95, "1"], [1.25, "2i"], [1.6, "2"], [2.35, "3"], [2.65, "4i"], [2.95, "4"]]:
		if x < float(row[0]):
			return row[1]
	var te := tight_end_x(signf(at.x), off_positions)
	if te > 0.0:
		# The numbers are for a tight end in the usual place, and go with him
		# when he is not. The 5 stays on the tackle, so the line between a 5
		# and a 7 moves half as far as the tight end does.
		var shift := te - TIGHT_END_X
		if absf(shift) < 0.01:
			shift = 0.0
		if x < 3.6 + shift * 0.5:
			return "5"
		if x < 4.1 + shift:
			return "7"
		return "6" if x < 4.5 + shift else "9"
	return "5" if x < 4.5 else "9"


## The same for a linebacker: "30" for a man off the ball where a 3 technique
## would be on it. "" for a man on the line, or one too wide to be called a
## linebacker in the box.
static func off_technique(at: Vector2) -> String:
	if at.y <= ON_LINE or absf(at.x) > OFF_WIDE:
		return ""
	var x := absf(at.x)
	for row: Array in [[0.35, "00"], [1.05, "10"], [1.75, "20"], [2.45, "30"], [3.2, "40"], [OFF_EDGE_FROM, "50"]]:
		if x < float(row[0]):
			return row[1]
	return OFF_EDGE


# ------------------------------------------------------------------ a technique as it is written

## True for a technique a man can be lined up in: "3", "L2i", "R30".
static func is_technique(v: Variant) -> bool:
	if not v is String:
		return false
	var t := bare(v)
	return TECH_X.has(t) or OFF_TECH_X.has(t)


## A technique without the side in front of it: "3" for "R3".
static func bare(tech: String) -> String:
	if tech.begins_with("L") or tech.begins_with("R"):
		return tech.substr(1)
	return tech


## The side a technique names: -1 for "L3", 1 for "R3", 0 for a bare "3".
static func named_side(tech: String) -> int:
	if tech.begins_with("L"):
		return -1
	return 1 if tech.begins_with("R") else 0


## The side a man with this technique lines up on: the one it names, or else
## the one he stands on. A man right over the ball with no side named is
## counted on the offense's right.
static func side_of(tech: String, at: Vector2) -> float:
	var named := named_side(tech)
	if named != 0:
		return float(named)
	return -1.0 if at.x < 0.0 else 1.0


## True for a technique on the line, false for a linebacker's.
static func is_down(tech: String) -> bool:
	return TECH_X.has(bare(tech))


## The gap a man in a technique plays when nobody has given him another, on
## the side he lines up on. With no tight end a 9 has no D gap to play: he
## takes the C gap, outside the tackle. So does a linebacker in a 90.
static func default_gap(tech: String, side: float = 1.0, tight_end: bool = true) -> int:
	var t := bare(tech)
	var named := named_side(tech)
	var way := named if named != 0 else (-1 if side < 0.0 else 1)
	if not tight_end and (t == "9" or t == OFF_EDGE):
		return way * EDGE_GAP
	if OFF_TECH_X.has(t):
		return way * int(OFF_GAP[t])
	if not TECH_X.has(t):
		return 0
	return way * int(TECH_GAP[t])


## Where a man lines up in a technique.
##
## `side` is the side of the ball he is to be on (-1 the offense's left, 1 its
## right; 0 takes the one the technique names, or else the one he stands on).
## `at` is where the play has him: a down technique keeps his depth if he is
## already on the line, a linebacker's if he is already off it. `who` is his
## name for anything that has to be said, and `taken` (role -> spot) is
## everybody already stood, whom he may not stand on top of.
##
## Returns {"at": the spot, "tech": the technique he is really in there,
## "note": something the player should be told, or ""}.
##
## The 7, 6 and 9 line up on the tight end where he really is, and so does a
## linebacker's 90. With no tight end on that side there is nobody to line up
## on: a 7 or a 6 lines up as a 5, outside the tackle, a 9 as a wide 9 and a 90
## as a wide 90, and the note says so. A man who would stand on somebody
## already there moves out a yard, and the note says that.
static func spot(tech: String, side: float, at: Vector2, off_positions: Dictionary, who: String = "", taken: Dictionary = {}) -> Dictionary:
	var t := bare(tech)
	if not is_technique(tech):
		return {"at": at, "tech": "", "note": ""}
	var way := side if side != 0.0 else side_of(tech, at)
	var name := who if who != "" else "he"
	var note := ""
	var x := 0.0
	var y := at.y
	var down := TECH_X.has(t)
	if not down:
		x = float(OFF_TECH_X[t])
		if at.y <= ON_LINE:
			y = OFF_DEPTH
		if t == OFF_EDGE:
			var te := tight_end_x(way, off_positions)
			if te > 0.0:
				x = te + float(TIGHT_END_SHADE["9"])
			else:
				x = WIDE_NINE_X
				note = "No tight end on the %s: %s lines up as a wide 90." % ["left" if way < 0.0 else "right", name]
	else:
		x = float(TECH_X[t])
		if at.y > ON_LINE:
			y = LINE_Y
		if TIGHT_END_SHADE.has(t):
			var te := tight_end_x(way, off_positions)
			if te > 0.0:
				x = te + float(TIGHT_END_SHADE[t])
			else:
				var wide := t == "9"
				x = WIDE_NINE_X if wide else float(TECH_X["5"])
				note = "No tight end on the %s: %s lines up as a %s." % ["left" if way < 0.0 else "right", name, "wide 9" if wide else "5"]
				t = "9" if wide else "5"
	var v := Vector2(way * x, y)
	# Somebody is already there: out he goes, a yard at a time.
	var moved := ""
	for i in CROWD_TRIES:
		var crowd := ""
		for other: String in taken:
			if other != who and v.distance_to(taken[other]) < MIN_GAP - 0.01:
				crowd = other
				break
		if crowd == "":
			break
		if moved == "":
			moved = crowd
		v.x += (way if way != 0.0 else 1.0) * CROWD_STEP
	if moved != "":
		t = technique(v, off_positions) if down else off_technique(v)
		var crowded := "%s has no room beside %s: he lines up a yard further out." % [who if who != "" else "He", moved]
		note = crowded if note == "" else note + " " + crowded
	return {"at": v, "tech": t, "note": note}


# ------------------------------------------------------------------ who has which gap

## A gap and a technique for everybody who rushes:
## role -> {"gap": int, "tech": String, "auto": bool}. "auto" is true for a
## gap worked out from where he stands and false for one the call gave him.
## Two men who are left to themselves share a gap only when every gap is taken.
##
## The gaps a call gives are drawn against a tight end. On a side with none
## the men it sends outside the tackle close in (see `_close_edge`), and each
## of those says so with "closed": true.
static func assign(spots: Dictionary, jobs: Dictionary, off_positions: Dictionary) -> Dictionary:
	var men: Array[String] = []
	var out := {}
	var used := {}
	for role: String in FC.DEF_ROLES:
		if jobs.get(role, {}).get("type", "") != "rush" or not spots.has(role):
			continue
		var gap: int = jobs[role].get("gap", 0)
		if gap != 0:
			out[role] = {"gap": gap, "auto": false}
			used[gap] = true
		else:
			men.append(role)
	for side: int in [-1, 1]:
		if not has_tight_end(float(side), off_positions):
			_close_edge(out, used, jobs, side)
	# Down rushers choose first, then blitzers, each from the inside out.
	men.sort_custom(func(a: String, b: String) -> bool:
		var va: Vector2 = spots[a]
		var vb: Vector2 = spots[b]
		if (va.y <= ON_LINE) != (vb.y <= ON_LINE):
			return va.y <= ON_LINE
		return absf(va.x) < absf(vb.x))
	for role: String in men:
		var x: float = (spots[role] as Vector2).x
		var best := 0
		var best_cost := INF
		for n: int in GAP_X:
			for gap: int in [-n, n]:
				var cost := absf(x - gap_x(gap))
				if n == OUTSIDE_GAP and not has_tight_end(signf(gap), off_positions):
					cost += NO_TIGHT_END
				if used.has(gap):
					cost += 100.0
				if cost < best_cost:
					best_cost = cost
					best = gap
		used[best] = true
		out[role] = {"gap": best, "auto": true}
	# Nobody crosses a teammate to get to his gap. A man on a stunt is meant
	# to cross: he keeps the gap he has.
	var by_x: Array[String] = []
	for role: String in men:
		if not jobs[role].has("stunt"):
			by_x.append(role)
	by_x.sort_custom(func(a: String, b: String) -> bool: return (spots[a] as Vector2).x < (spots[b] as Vector2).x)
	var gaps: Array[int] = []
	for role: String in by_x:
		gaps.append(out[role]["gap"])
	gaps.sort()
	for i in by_x.size():
		out[by_x[i]]["gap"] = gaps[i]
	for role: String in out:
		out[role]["tech"] = technique(spots[role], off_positions)
	return out


## With no tight end on a side there is nothing outside the tackle there but
## the C gap. A man the call sends through the D gap comes round the tackle
## instead; a man it sends through the C gap goes inside the tackle to make
## room for him, if nobody has that gap already. With no room, everybody keeps
## the gap he was given. A man on a stunt goes where he is sent, whatever is
## there.
static func _close_edge(out: Dictionary, used: Dictionary, jobs: Dictionary, side: int) -> void:
	var wide := _sent_through(out, jobs, side * OUTSIDE_GAP)
	if wide == "":
		return
	if used.has(side * EDGE_GAP):
		var inner := _sent_through(out, jobs, side * EDGE_GAP)
		var inside := side * (EDGE_GAP - 1)
		if inner == "" or used.has(inside):
			return
		out[inner]["gap"] = inside
		out[inner]["closed"] = true
		used[inside] = true
	out[wide]["gap"] = side * EDGE_GAP
	out[wide]["closed"] = true
	used[side * EDGE_GAP] = true
	used.erase(side * OUTSIDE_GAP)


## The man the call sends through a gap who is not on a stunt, or "".
static func _sent_through(out: Dictionary, jobs: Dictionary, gap: int) -> String:
	for role: String in FC.DEF_ROLES:
		if out.has(role) and int(out[role]["gap"]) == gap and not (jobs[role] as Dictionary).has("stunt"):
			return role
	return ""


## What is worth a second look in a front (the answer `assign` gave): two men
## the call itself sends through one gap. Men left to find their own gap never
## double up while there is one free, so they are not mentioned.
static func problems(front: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var by_gap := {}
	for role: String in FC.DEF_ROLES:
		if not front.has(role) or front[role].get("auto", true):
			continue
		var gap := int(front[role].get("gap", 0))
		if gap == 0:
			continue
		if by_gap.has(gap):
			out.append("%s and %s are both sent through the %s." % [by_gap[gap], role, gap_name(gap)])
		else:
			by_gap[gap] = role
	return out
