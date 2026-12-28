class_name PocketDrill
extends Drill
## Pocket awareness: nobody blocks. Rushers come one after another from any
## side, behind him included, while he waits for a receiver to come open.

## Where a rusher can come from: play space, from the quarterback's spot.
const FROM := [Vector2(-5.5, 6.0), Vector2(5.5, 6.0), Vector2(0.0, 7.5), Vector2(-8.0, 1.0), Vector2(8.0, 1.0), Vector2(-5.0, -6.0), Vector2(5.0, -6.0), Vector2(0.0, -7.5)]
const BEHIND := 5            # from here on they come from behind him
const HOLD := 3.0            # seconds he has to keep the ball before he may throw it
## What the receivers run: [role, yards right of the ball, route]. Half the
## time it is run to the other side. The first few are the ones Rookie sees.
const CONCEPTS := [
	{"name": "Curls", "men": [["X", -13.0, "curl"], ["Y", 6.0, "hitch"], ["Z", 14.0, "comeback"]]},
	{"name": "Smash", "men": [["X", -14.0, "hitch"], ["H", -7.0, "corner"], ["Z", 13.0, "curl"]]},
	{"name": "Levels", "men": [["X", -14.0, "in_5"], ["H", -8.0, "in_10"], ["Z", 13.0, "comeback"]]},
	{"name": "Snag", "men": [["Z", 14.0, "snag"], ["Y", 7.0, "corner"], ["X", -13.0, "in_10"]]},
	{"name": "Flood", "men": [["Z", 13.0, "corner"], ["Y", 6.0, "out_10"], ["X", -13.0, "crosser"]]},
	{"name": "Dagger", "men": [["X", -13.0, "in_10"], ["H", -7.0, "skinny_post"], ["Z", 13.0, "curl"]]},
	{"name": "Scissors", "men": [["Z", 14.0, "fat_post"], ["Y", 7.0, "corner"], ["X", -13.0, "curl"]]},
	{"name": "Post and wheel", "men": [["X", -13.0, "skinny_post"], ["H", -7.0, "wheel"], ["Z", 13.0, "in_10"]]},
	{"name": "Mesh", "men": [["X", -9.0, "drag"], ["Y", 7.0, "drag"], ["Z", 14.0, "comeback"]]},
]
const KNOWS := [4, 6, 9]                 # how many of them each level draws from
const CLEARS := ["skinny_post", "wheel"]  # these pull the cover off the others: after three seconds they are out of reach
const OTHER_SIDE := {"X": "Z", "Z": "X", "H": "Y", "Y": "H"}
const RUSHERS := [2, 3, 4]
const FIRST := [2.4, 1.8, 1.5]          # when the first of them sets off,
const GAP := [1.8, 1.6, 1.5]          # and how long after him each of the others
const PACE := [-36, -28, -22]            # how much slower than a game's rusher he is
const LOOK := [0.5, 0.4, 0.3]             # how often he looks again at where the quarterback is
const OPEN_FROM := [2.8, 3.1, 3.4]       # when somebody comes open: between this
const OPEN_TO := [3.3, 3.9, 4.5]         # and this
const QUICK := [25, 18, 10]              # and how much better than himself the quarterback is
const COVER := [-4, 2, 8]
const LIMIT := 8.0
const STAY := 0.8                        # yards behind the line that he is held at
const SPOT_Y := -6.0
const NEAR := 2.4                        # a rusher who came this close and did not get him was avoided

var concept := -1            # an index into CONCEPTS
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
	about = "Rushers come at you from every side, one after another, and nobody blocks them. You have to hold the ball for three seconds. The receivers run a different concept every time, all of them covered until one comes open. Look at the routes before the snap, then watch the rush and the field together. There is no scrambling: your feet are on the right stick."
	variants = [{"id": "passer", "name": "Quarterback", "defense": false,
		"goal": "Stay on your feet for three seconds, find the man who comes open, and hit him. Small steps on the right stick to move off the spot, and a flick of it to sidestep the man who is about to get you. You cannot run.",
		"controls": [["Before the snap: see the routes (hold)", "routes"], ["Snap", "snap"], ["Move in the pocket", "pocket_walk"], ["Sidestep", "flick"], ["Throw", "throw"], ["Throw it away", "away"]]}]


func has_routes() -> bool:
	return true


func auto_catch() -> bool:
	return true


func scrambles() -> bool:
	return false


func may_throw(g: DrillMatch) -> bool:
	return g.time >= HOLD


## Another one than last time.
func _pick_concept(g: DrillMatch) -> void:
	var n: int = by_level(KNOWS)
	var next := g.rng.randi() % n
	if next == concept:
		next = (next + 1 + g.rng.randi() % (n - 1)) % n
	concept = next


## The countdown to when he may throw, and that he may.
func call_out(g: DrillMatch) -> String:
	if g.state == FootballMatch.State.PRE_SNAP:
		return (CONCEPTS[concept]["name"] as String).to_upper()
	if g.phase != FootballMatch.Phase.QB:
		return ""
	if g.time < HOLD:
		return "HOLD IT  %.1f" % (HOLD - g.time)
	return "THROW" if g.time < HOLD + 1.0 else ""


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
	_pick_concept(g)
	var c: Dictionary = CONCEPTS[concept]
	g.play.name = c["name"]
	var flip := -1.0 if g.rng.randf() < 0.5 else 1.0
	var men: Array[String] = []
	var covers: Array[Player] = []
	# Everybody is on the field before anybody is given his route: what a man
	# may run goes by where the others are.
	for m: Array in c["men"]:
		var role: String = m[0] if flip > 0.0 else OTHER_SIDE[m[0]]
		g.add_man(role, true, Vector2(float(m[1]) * flip, -0.8))
		g.play.positions[role] = Vector2(float(m[1]) * flip, -0.8)
		men.append(role)
	for i in men.size():
		var r: Player = g.off_by_role[men[i]]
		r.brain = g.send(r, c["men"][i][2], RouteLibrary.BUTTONS[men[i]])
		var cb := g.add_man(["CB1", "SS", "CB2"][i], false, Vector2(r.position.x, 3.0))
		DrillMatch.rate(cb, ["man_coverage", "speed", "awareness", "ball_skills"], by_level(COVER))
		var b := DrillBrains.Buster.new()
		b.man = r
		b.read_steps = 0.1
		cb.brain = b
		covers.append(cb)
	var free := g.rng.randi() % men.size()
	while c["men"][free][2] in CLEARS:
		free = (free + 1) % men.size()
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


## He stays behind the line, whatever he does with his feet.
func blocks(g: DrillMatch, _dt: float) -> void:
	if g.phase == FootballMatch.Phase.QB and g.qb.position.z < g.los_z + STAY:
		g.qb.position.z = g.los_z + STAY
		g.qb.vel.z = maxf(g.qb.vel.z, 0.0)
		g.qb.want_vel.z = maxf(g.qb.want_vel.z, 0.0)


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
		g.finish(_result(g, "complete"))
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
	# He can be tackled the moment he has it: it is a catch all the same.
	return _result(g, "complete" if g.pass_caught and how != "incomplete" else how)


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
	if g.incomplete_why != "":
		return DrillRep.loss(_lived(g) * 0.6, "OUT OF BOUNDS", "He ran out of room before it got there", stats)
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
