class_name RushFront
extends RefCounted
## Gaps and techniques: where each rusher lines up on the offensive line, and
## which gap he is responsible for.
##
## Gaps are numbered outward from the ball, negative on the offense's left:
##   1 = A (center / guard)     2 = B (guard / tackle)
##   3 = C (outside the tackle) 4 = D (outside an attached tight end)
##
## Everything is worked out from the alignment, so a call made in the play
## designer gets gaps too. A `rush` assignment may name its own "gap".

const GAP_X := {1: 0.7, 2: 2.1, 3: 3.6, 4: 5.2}
const LETTERS := ["", "A", "B", "C", "D"]
const ON_LINE := 1.5             # this close to the ball he is a down rusher, not a blitzer
const NO_TIGHT_END := 2.0        # how much less a D gap appeals with nobody to line up outside of
const EDGE_GAP := 3


static func gap_x(gap: int) -> float:
	return signf(gap) * float(GAP_X[absi(gap)])


## "left B gap", as the offense sees it.
static func gap_name(gap: int) -> String:
	if gap == 0:
		return ""
	return "%s %s gap" % ["left" if gap < 0 else "right", LETTERS[absi(gap)]]


## A tight end (or anybody else) on the line right next to the tackle.
static func has_tight_end(side: float, off_positions: Dictionary) -> bool:
	for role: String in Formations.ELIGIBLE:
		if not off_positions.has(role):
			continue
		var v: Vector2 = off_positions[role]
		if Formations.on_line(v) and v.x * side > 0.0 and absf(v.x) <= Formations.ATTACHED_X:
			return true
	return false


## The usual number for a spot along the line: even is head up, odd is on a
## shoulder, and an "i" is the inside one. "" for a man off the ball.
static func technique(at: Vector2, off_positions: Dictionary) -> String:
	if at.y > ON_LINE:
		return ""
	var x := absf(at.x)
	for row: Array in [[0.3, "0"], [0.95, "1"], [1.25, "2i"], [1.6, "2"], [2.35, "3"], [2.65, "4i"], [2.95, "4"]]:
		if x < float(row[0]):
			return row[1]
	if has_tight_end(signf(at.x), off_positions):
		if x < 3.6:
			return "5"
		if x < 4.1:
			return "7"
		return "6" if x < 4.5 else "9"
	return "5" if x < 4.5 else "9"


## A gap and a technique for everybody who rushes:
## role -> {"gap": int, "tech": String}. Two men share a gap only when every
## gap is taken.
static func assign(spots: Dictionary, jobs: Dictionary, off_positions: Dictionary) -> Dictionary:
	var men: Array[String] = []
	var out := {}
	var used := {}
	for role: String in FC.DEF_ROLES:
		if jobs.get(role, {}).get("type", "") != "rush" or not spots.has(role):
			continue
		var gap: int = jobs[role].get("gap", 0)
		if gap != 0:
			out[role] = {"gap": gap}
			used[gap] = true
		else:
			men.append(role)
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
				if n == 4 and not has_tight_end(signf(gap), off_positions):
					cost += NO_TIGHT_END
				if used.has(gap):
					cost += 100.0
				if cost < best_cost:
					best_cost = cost
					best = gap
		used[best] = true
		out[role] = {"gap": best}
	# Nobody crosses a teammate to get to his gap.
	var by_x := men.duplicate()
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
