class_name PocketDrill
extends Drill
## Pocket awareness: nobody blocks. Rushers come one after another from any
## side, behind him included, while he waits for a receiver to come open.

## Where a rusher can come from: play space, from the quarterback's spot.
const FROM := [Vector2(-5.5, 6.0), Vector2(5.5, 6.0), Vector2(0.0, 7.5), Vector2(-8.0, 1.0), Vector2(8.0, 1.0), Vector2(-5.0, -6.0), Vector2(5.0, -6.0), Vector2(0.0, -7.5)]
const BEHIND := 5            # from here on they come from behind him
const RUSHERS := [2, 3, 4]
const FIRST := [1.0, 0.85, 0.7]          # when the first of them sets off,
const GAP := [1.5, 1.2, 0.95]          # and how long after him each of the others
const PACE := [-34, -26, -17]            # how much slower than a game's rusher he is
const LOOK := [0.5, 0.4, 0.3]             # how often he looks again at where the quarterback is
const OPEN_FROM := [1.5, 1.8, 2.1]       # when somebody comes open: between this
const OPEN_TO := [2.2, 2.7, 3.2]         # and this
const QUICK := [25, 18, 10]              # and how much better than himself the quarterback is
const COVER := [-4, 2, 8]
const LIMIT := 6.5
const SPOT_Y := -6.0
const NEAR := 2.4                        # a rusher who came this close and did not get him was avoided

var open_man := -1
var open_at := 0.0
var dodged := 0
var _start: Array[float] = []
var _near := {}
var _thrown_at := -1.0
var _to := -1


func _init() -> void:
	id = "pocket"
	title = "QB pocket awareness"
	about = "Rushers come at you from every side, one after another, and nobody blocks them. Every receiver is covered until one of them comes open, and it is not the same one twice. Watch the rush and the field together."
	variants = [{"id": "passer", "name": "Quarterback", "defense": false,
		"goal": "Stay on your feet until somebody comes open, then hit him. Small steps to move off the spot, and a sidestep away from the man who is about to get you.",
		"controls": [["Snap", "snap"], ["Step in the pocket", "pocket_step"], ["Sidestep", "flick"], ["Escape", "move"], ["Throw", "throw"], ["Throw it away", "away"]]}]


func has_routes() -> bool:
	return true


func auto_catch() -> bool:
	return true


func line_up(g: DrillMatch) -> void:
	dodged = 0
	_near = {}
	_start = []
	_thrown_at = -1.0
	_to = -1
	var q := g.add_man("QB", true, Vector2(0.0, SPOT_Y))
	DrillMatch.rate(q, ["throw_acc", "agility"], by_level(QUICK))
	g.qb = q
	g.me = q
	g.play.qb_drop = SPOT_Y
	g.ball.give(q)
	# Three receivers with a man on each. They run something short enough to
	# be in the picture and stop.
	var places := {"X": Vector2(-13.0, -0.8), "Y": Vector2(4.5, -0.8), "Z": Vector2(14.0, -0.8)}
	var men: Array[String] = []
	men.assign(["X", "Z"] if level == 0 else ["X", "Y", "Z"])
	var covers: Array[Player] = []
	for i in men.size():
		var role := men[i]
		var r := g.add_man(role, true, places[role])
		r.brain = g.send(r, ["curl", "hitch", "curl"][i] if role != "Y" else "hitch", RouteLibrary.BUTTONS[role])
		var cb := g.add_man(["CB1", "SS", "CB2"][i], false, Vector2(r.position.x, 3.0))
		DrillMatch.rate(cb, ["man_coverage", "speed", "awareness", "ball_skills"], by_level(COVER))
		var b := DrillBrains.Buster.new()
		b.man = r
		b.read_steps = 0.1
		cb.brain = b
		covers.append(cb)
	var free := g.rng.randi() % men.size()
	open_man = RouteLibrary.BUTTONS[men[free]]
	open_at = g.rng.randf_range(by_level(OPEN_FROM), by_level(OPEN_TO))
	var leaves := covers[free].brain as DrillBrains.Buster
	leaves.bust_at = open_at
	leaves.to_man = g.receivers[RouteLibrary.BUTTONS[men[(free + 1) % men.size()]]]
	# The rush. From Starter on somebody always comes from behind.
	var from: Array[int] = []
	var n: int = by_level(RUSHERS)
	while from.size() < n:
		var k := g.rng.randi() % FROM.size()
		if level > 0 and from.is_empty():
			k = g.rng.randi_range(BEHIND, FROM.size() - 1)
		if k not in from:
			from.append(k)
	for i in range(n - 1, 0, -1):
		var j := g.rng.randi() % (i + 1)
		var was := from[i]
		from[i] = from[j]
		from[j] = was
	for i in n:
		var at: Vector2 = FROM[from[i]] + Vector2(0.0, SPOT_Y)
		var role: String = FC.DL_ROLES[i]
		var d := g.add_man(role, false, at, "stance3" if at.y > SPOT_Y else "stance2")
		d.heading = atan2(-(q.position.x - d.position.x), -(q.position.z - d.position.z))
		d.rotation.y = d.heading
		DrillMatch.rate(d, ["speed", "accel"], by_level(PACE))
		_start.append(float(by_level(FIRST)) + i * float(by_level(GAP)))


func go(g: DrillMatch) -> void:
	g.to_passer()


func before(g: DrillMatch, _dt: float) -> void:
	for i in _start.size():
		var d: Player = g.def_by_role[FC.DL_ROLES[i]]
		if g.time >= _start[i] and not d.brain is DefenderBrain:
			var b := DrillBrains.FreeRusher.new()
			b.look = by_level(LOOK)
			d.brain = b


func after(g: DrillMatch, _dt: float) -> void:
	for i in _start.size():
		var d: Player = g.def_by_role[FC.DL_ROLES[i]]
		var away := FieldGeo.hdist(d.position, g.qb.position)
		if away < NEAR and not _near.has(d) and _thrown_at < 0.0:
			_near[d] = false
		elif _near.get(d, true) == false and (away > NEAR + 0.6 or d.act == Player.Act.DOWN):
			_near[d] = true
			dodged += 1
	if g.pass_thrown and _thrown_at < 0.0:
		_thrown_at = g.time
		_to = g.receivers.find(g.ball.target) if g.ball.target != null else -1
	if g.phase == FootballMatch.Phase.CARRIER:
		if g.pass_caught:
			g.finish(_result(g, "complete"))
		else:
			g.finish(DrillRep.loss(_lived(g) * 0.5, "YOU LEFT THE POCKET", "The rush is beaten with small steps: stay behind the line and throw", _stats(g)))
	elif g.time > LIMIT and _thrown_at < 0.0:
		g.finish(DrillRep.loss(_lived(g), "HELD IT TOO LONG", "%s was open from %.1f seconds" % [_name(g, open_man), open_at], _stats(g)))


func whistle(g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	if _thrown_at < 0.0:
		var by: Player = null
		for d: Player in g.defense:
			if by == null or FieldGeo.hdist(d.position, g.qb.position) < FieldGeo.hdist(by.position, g.qb.position):
				by = d
		var off := by.position - g.qb.position if by != null else Vector3.ZERO
		var side := "from behind" if off.z > absf(off.x) else ("from your right" if off.x > absf(off.z) else ("from your left" if -off.x > absf(off.z) else "from the front"))
		var late := g.time > open_at + 0.6
		return DrillRep.loss(_lived(g), "SACKED", "He came %s after %.1f seconds%s" % [side, g.time, ", with %s open" % _name(g, open_man) if late else ""], _stats(g))
	return _result(g, how)


## Up to 40 points for time on his feet and rushers beaten.
func _lived(g: DrillMatch) -> float:
	var t := _thrown_at if _thrown_at >= 0.0 else g.time
	return minf(clampf(t / open_at, 0.0, 1.0) * 28.0 + dodged * 6.0, 40.0)


func _stats(g: DrillMatch) -> Dictionary:
	return {"time": _thrown_at if _thrown_at >= 0.0 else g.time, "dodged": float(dodged)}


func _name(g: DrillMatch, i: int) -> String:
	var r: Player = g.receivers[i]
	return "the man on the left" if r.start_pos.x < -8.0 else ("the man on the right" if r.start_pos.x > 8.0 else "the man in the middle")


func _result(g: DrillMatch, how: String) -> DrillRep:
	var stats := _stats(g)
	stats["complete"] = 100.0 if how == "complete" else 0.0
	if how == "complete":
		var quick := clampf(1.0 - (_thrown_at - open_at) / 1.8, 0.0, 1.0) if _to == open_man else 0.4
		return DrillRep.win(35.0 + _lived(g) + 25.0 * quick, "COMPLETE", "Out in %.1f seconds, with %s beaten" % [_thrown_at, "%d rusher%s" % [dodged, "" if dodged == 1 else "s"]] if _to == open_man else "Into coverage, and you got away with it", stats)
	if _to < 0:
		return DrillRep.loss(_lived(g) * 0.6, "THROWN AWAY", "Better than a sack, but %s was the one to find" % _name(g, open_man), stats)
	var early := _thrown_at < open_at
	if how == "interception":
		return DrillRep.loss(0, "INTERCEPTED", "He was still covered: %s came open later" % _name(g, open_man) if early or _to != open_man else "He was open, but you threw it late", stats)
	return DrillRep.loss(_lived(g) * 0.6, "INCOMPLETE", "He was still covered" if early or _to != open_man else "He was open: set your feet before you throw", stats)


func averages() -> Array:
	return [["Time in the pocket", "time", "%.1f s"], ["Rushers beaten a rep", "dodged", "%.1f"], ["Completions", "complete", "%.0f%%"]]


## High and well back, so that a man coming from behind is in the picture.
func view(g: DrillMatch) -> Dictionary:
	if g.ball.state == Ball.S.PASS or g.ball.state == Ball.S.LOOSE or g.pass_caught:
		return {"focus": Vector3(g.ball.position.x, 0.0, g.ball.position.z), "back": 19.0, "height": 11.0, "ahead": -6.0}
	return {"focus": Vector3(g.qb.position.x * 0.6, 0.0, g.los_z - 1.0), "back": 25.0, "height": 14.5, "ahead": -2.5}
