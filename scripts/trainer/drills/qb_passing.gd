class_name QbPassingDrill
extends Drill
## Throwing: a range is called, a receiver runs a route to it, and what is
## scored is where the ball went and which pass was thrown.

const BANDS := ["SHORT", "MEDIUM", "DEEP"]
const ROUTES := [["slant", "hitch", "out_5", "drag"], ["curl", "in_10", "out_10", "comeback"], ["go", "skinny_post", "fat_post", "corner"]]
const TIME := [4.6, 3.9, 3.4]        # seconds to get rid of it, and
const DEEP_TIME := [0.4, 0.4, 0.4]   # this much longer for a deep one
const COVER := [0, -12, 4]           # how good the man on him is
const ON_THE_MONEY := 0.8            # yards from the receiver
const CATCHABLE := CatchResolver.REACH

var band := 0
var route := ""
var target := -1
var _bag: Array[int] = []
var _read := {}
var _style := -1
var _thrown_to := -1
var _miss := -1.0            # how far from the receiver the ball came down


func _init() -> void:
	id = "qb_passing"
	title = "QB passing"
	about = "A range is called and a receiver runs a route to it. Throw it to him with the right pass: a bullet through a small window, a touch pass over the first man, a lob to run under. From Starter on he is covered, and at All-Pro there is a second defender in the throwing lane and a second receiver who is not the one called."
	reps = 9
	variants = [{"id": "passer", "name": "Quarterback", "defense": false,
		"goal": "Throw to the receiver who is running to the range that was called. Set your feet, wait for his break, and pick the pass that fits.",
		"controls": [["Before the snap: see the routes (hold)", "routes"], ["Snap", "snap"], ["Throw", "throw"], ["  tap", "tap"], ["  press", "press"], ["  hold", "hold"], ["Step in the pocket", "pocket_step"], ["Move", "move"]]}]


func has_routes() -> bool:
	return true


func line_up(g: DrillMatch) -> void:
	if g.reps.is_empty():
		_bag = []
	if _bag.is_empty():
		_bag = [0, 1, 2]
		for i in 2:
			var j := g.rng.randi_range(i, 2)
			var was := _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = was
	band = _bag.pop_back()
	_read = {}
	_style = -1
	_thrown_to = -1
	_miss = -1.0
	var q := g.add_man("QB", true, Vector2(0.0, -5.0))
	DrillMatch.rate(q, ["throw_acc"], 8)
	g.qb = q
	g.me = q
	g.play.qb_drop = -7.0
	g.ball.give(q)
	var list: Array = ROUTES[band]
	route = list[g.rng.randi() % list.size()]
	var side := -1.0 if g.rng.randf() < 0.5 else 1.0
	var who := "X" if side < 0.0 else "Z"
	var recv := g.add_man(who, true, Vector2(side * g.rng.randf_range(9.0, 14.0), -0.8))
	recv.brain = g.send(recv, route, RouteLibrary.BUTTONS[who])
	target = RouteLibrary.BUTTONS[who]
	if level >= 1:
		var cb := g.add_man("CB1", false, Vector2(recv.position.x + side * -0.6, g.rng.randf_range(4.0, 6.5)))
		DrillMatch.rate(cb, ["man_coverage", "speed", "awareness", "ball_skills"], by_level(COVER))
		cb.brain = _cover(recv)
	if level >= 2:
		# A second man in the lane, under the route or over the top of it, and
		# a receiver on the other side going somewhere else.
		var depth: float = [4.0, 8.0, 14.0][band]
		var lb := g.add_man("MLB", false, Vector2(side * g.rng.randf_range(3.0, 6.0), depth))
		var z := DefenderBrain.new()
		z.kind = DefenderBrain.Kind.ZONE
		z.landmark = lb.position
		z.radius = 5.0
		lb.brain = z
		var other := "Z" if side < 0.0 else "X"
		var decoy := g.add_man(other, true, Vector2(-side * 12.0, -0.8))
		var away: Array = ROUTES[(band + 1 + g.rng.randi() % 2) % 3]
		decoy.brain = g.send(decoy, away[g.rng.randi() % away.size()], RouteLibrary.BUTTONS[other])


func _cover(recv: Player) -> DefenderBrain:
	var b := DefenderBrain.new()
	b.kind = DefenderBrain.Kind.MAN
	b.man = recv
	b.read_steps = 0.15
	return b


func go(g: DrillMatch) -> void:
	g.to_passer()


func limit() -> float:
	return float(by_level(TIME)) + (float(by_level(DEEP_TIME)) if band == 2 else 0.0)


## Looks at the field just before the match throws the ball, because it is as
## it was then that the choice has to be judged.
func before(g: DrillMatch, _dt: float) -> void:
	if g.phase != FootballMatch.Phase.QB:
		return
	_read = {}
	for i in g.receivers.size():
		if g.receivers[i] != null and (i == target or g.input.eyeing() == i):
			_read[i] = PassRead.read(g, g.receivers[i])


func after(g: DrillMatch, _dt: float) -> void:
	if g.pass_thrown and _thrown_to < 0:
		if g.ball.target == null:
			g.finish(DrillRep.loss(0, "THROWN AWAY", "There is nobody rushing you: find the receiver"))
			return
		_thrown_to = g.receivers.find(g.ball.target)
		_style = g.pass_style
	if g.phase == FootballMatch.Phase.QB and g.time > limit():
		g.finish(DrillRep.loss(0, "HELD IT TOO LONG", "The ball has to be out in %.1f seconds" % limit()))
	elif g.phase == FootballMatch.Phase.CARRIER:
		if g.pass_caught:
			g.finish(_graded(g, "complete"))
		else:
			g.finish(DrillRep.loss(0, "YOU CROSSED THE LINE", "Stay behind it and throw"))
	elif g.ball.state == Ball.S.PASS and g.ball.target != null:
		_miss = FieldGeo.hdist(g.ball.target.position + g.ball.target.vel * g.ball.time_left(), g.ball.land_point)


func whistle(g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	return _graded(g, "complete" if g.pass_caught else how)


func _graded(g: DrillMatch, how: String) -> DrillRep:
	if _thrown_to < 0:
		return DrillRep.loss(0, "NO THROW", "")
	if _thrown_to != target:
		return DrillRep.loss(10 if how == "complete" else 0, "WRONG RECEIVER", "The call was %s: that was the other man's route" % BANDS[band].to_lower())
	var r: Dictionary = _read.get(target, {})
	var verdict: int = PassRead.judge(r, _style) if not r.is_empty() else PassRead.Verdict.FINE
	var because := PassRead.because(r, _style) if not r.is_empty() else ""
	var near := clampf(1.0 - maxf(_miss - 0.3, 0.0) / 1.7, 0.0, 1.0)
	var stats := {"miss": _miss, "choice": 100.0 if verdict == PassRead.Verdict.RIGHT else (60.0 if verdict == PassRead.Verdict.FINE else 0.0)}
	var choice: float = [30.0, 18.0, 0.0][verdict]
	match how:
		"complete":
			return DrillRep.win(40.0 + 30.0 * near + choice, "COMPLETE" if near < 0.7 else "ON THE MONEY", because, stats)
		"interception":
			return DrillRep.loss(0, "INTERCEPTED", because if verdict == PassRead.Verdict.WRONG else "He was covered: wait for the break, or throw it sooner", stats)
	if g.incomplete_why != "":
		return DrillRep.loss(15.0 * near, "OUT OF BOUNDS", "Throw it before he runs out of room", stats)
	var st := g.ball.checked
	var touched: bool = st.size() > 0 and g.defense.any(func(d: Player) -> bool: return st.has(d) and d.grab.result == "deflect")
	if touched:
		return DrillRep.loss(10.0 * near, "BROKEN UP", because if verdict == PassRead.Verdict.WRONG else "Tight window: he got a hand to it", stats)
	if _miss <= ON_THE_MONEY and g.defense.is_empty():
		return DrillRep.win(30.0 + 30.0 * near + choice, "DROPPED", "A good ball: that one is on the receiver", stats)
	if _miss <= CATCHABLE:
		return DrillRep.loss(15.0 * near + choice * 0.5, "INCOMPLETE", "%.1f yards off him, with a man on him" % _miss if not g.defense.is_empty() else "%.1f yards off him" % _miss, stats)
	return DrillRep.loss(0, "OFF TARGET", "%.1f yards from him: let him make his break, and set your feet" % _miss, stats)


func averages() -> Array:
	return [["Average miss", "miss", "%.1f yds"], ["Choice of pass", "choice", "%.0f%%"]]


func call_out(_g: DrillMatch) -> String:
	return BANDS[band]


func view(g: DrillMatch) -> Dictionary:
	var f := Vector3(g.qb.position.x * 0.7, 0.0, g.qb.position.z - 6.0)
	if g.ball.state == Ball.S.PASS or g.ball.state == Ball.S.LOOSE or g.pass_caught:
		f = Vector3(g.ball.position.x, 0.0, g.ball.position.z)
		return {"focus": f, "back": 18.0, "height": 9.5, "ahead": -7.0}
	return {"focus": f, "back": 21.0, "height": 10.0, "ahead": -8.0}
