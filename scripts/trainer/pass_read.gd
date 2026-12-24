class_name PassRead
extends RefCounted
## Was that the right pass? For each of the three it works out how long after
## the ball the first defender would get to it, from where everybody stands
## and how they are moving, with the match's own ball flight and the same
## reach a defender is given there.

const SAFE := 0.35           # seconds: a ball nobody gets within this of is as good as open
const CLOSE_CALL := 0.14     # this little between two passes and either will do
const STYLES := [FC.LOB, FC.TOUCH, FC.BULLET]
const NAMES := ["lob", "touch pass", "bullet"]
## With nobody near it the distance decides: what each pass is worth to a man
## this many yards off, as [up to, lob, touch, bullet].
const RANGES := [[12.0, 0.0, 0.18, 0.30], [23.0, 0.05, 0.30, 0.22], [99.0, 0.30, 0.24, 0.0]]

enum Verdict { RIGHT, FINE, WRONG }


## Judges a throw to `recv` as things stand: {"values": [lob, touch, bullet],
## "margins": the same three in seconds, "best": the best one, "dist"}.
static func read(g: FootballMatch, recv: Player) -> Dictionary:
	var from := g.qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0)
	var values: Array[float] = []
	var margins: Array[float] = []
	var best := 0
	var dist := 0.0
	for style: int in STYLES:
		var sol := g.solve_pass(recv, style)
		var to: Vector3 = sol["point"]
		var time: float = sol["time"]
		dist = FieldGeo.hdist(from, to)
		var m := SAFE
		for d: Player in g.defense:
			if d.act == Player.Act.FREE and d.engaged_with == null:
				m = minf(m, margin(d, from, to, time))
		if dist > PassSolver.max_range(g.qb.data.throw_power):
			m -= 1.0
		margins.append(m)
		var row: Array = RANGES[0]
		for r: Array in RANGES:
			row = r
			if dist <= float(r[0]):
				break
		values.append(m + float(row[1 + style]))
		if values[style] > values[best]:
			best = style
	return {"values": values, "margins": margins, "best": best, "dist": dist}


## Seconds between the ball going by and this defender being able to get to
## its path. Less than nothing means he can be there first.
static func margin(d: Player, from: Vector3, to: Vector3, time: float) -> float:
	var up := (to.y - from.y + 0.5 * FC.GRAVITY * time * time) / time
	var react := 0.18
	var brain := d.brain as DefenderBrain
	if brain != null:
		react = brain.break_time(d)
	var least := INF
	var s := CatchResolver.IN_HAND
	while s <= time + 0.001:
		var at := from.lerp(to, s / time)
		at.y = from.y + up * s - 0.5 * FC.GRAVITY * s * s
		if at.y <= Player.STAND_REACH:
			var way := Steering.flat(at - d.position)
			# He carries on as he was until he has seen it thrown.
			way -= d.vel * minf(react, s)
			least = minf(least, react + d.time_to(way.limit_length(maxf(way.length() - CatchResolver.HANDS_DEF, 0.0))) - s)
		s += 0.05
	return least


static func judge(r: Dictionary, style: int) -> int:
	var short: float = r["values"][r["best"]] - r["values"][style]
	if style == int(r["best"]) or short <= 0.02:
		return Verdict.RIGHT
	return Verdict.FINE if short <= CLOSE_CALL else Verdict.WRONG


## Why the best pass was the best, in a few words.
static func because(r: Dictionary, style: int) -> String:
	var best := int(r["best"])
	if judge(r, style) != Verdict.WRONG:
		return "The %s was a good choice" % NAMES[style]
	var m: Array[float] = r["margins"]
	if m[best] > m[style] + 0.05:
		if best < style:
			return "A defender was in the way of a %s: a %s goes over him" % [NAMES[style], NAMES[best]]
		return "A %s gave the defender time to get there: throw a %s" % [NAMES[style], NAMES[best]]
	if float(r["dist"]) < 12.0:
		return "It is a short throw: a %s gets there sooner" % NAMES[best]
	return "From that far off a %s is easier to run under" % NAMES[best]
