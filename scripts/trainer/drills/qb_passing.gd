class_name QbPassingDrill
extends Drill
## Throwing: two receivers against two defenders. One of the receivers is
## always the one to throw to, and nobody says which: wide open for a Rookie,
## poorly covered for a Starter, and well covered with a small window for an
## All-Pro. An All-Pro Runner-Up has the All-Pro's defenders, and is shown who
## it is. What is scored is whether the ball went to him, how near him, which
## pass was thrown, and whether it was put high, low or at his chest.

## A level only this drill has. It comes just before All-Pro, and being past the
## end of every list below it is played with the last of each, All-Pro's.
const RUNNER_UP := 3
const BANDS := ["SHORT", "MEDIUM", "DEEP"]       # how far down the field the open man's route goes
const ROUTES := [["slant", "hitch", "out_5", "drag"], ["curl", "in_10", "out_10", "comeback"], ["go", "skinny_post", "fat_post", "corner"]]
const TURNS_BACK := ["curl", "comeback"]  # nobody can stay on a man who runs one: not for the covered one
const STOPS := ["hitch", "curl", "comeback"]
const TIME := [4.6, 3.8, 3.2]        # seconds to get rid of it, and
const DEEP_TIME := [0.4, 0.4, 0.4]   # this much longer for a deep one
const COVER := [18, 18, 18]          # how much better than himself the man who is not beaten is,
const BEATEN := [-22, -8, 4]         # and the one who is
const LOST_FOR := 1.15               # seconds that one goes the wrong way at Rookie,
const LOST_EARLY := 0.35             # from this long before the break his man makes
const LATE := [0.0, 0.3, 0.1]        # at the others he only sees the break this late,
const LOOSE := [0.0, 2.3, 1.35]      # and stays this many yards off him: on the near side of him or on the far one
const NEAR := 0.35                   # how often it is the near one. He drifts to it as the ball comes, so not half
const WINDOW := [3.4, 1.9, 1.1]      # what there is to look for: this many yards between them
const RUNS_ON := 1.1                 # when a route with no break in it is as good as broken
const TIGHT := [0.9, 0.9, 0.8]       # yards off his man that the other one plays
const CUSHION := [[4.0, 6.0], [2.5, 4.0], [1.5, 3.0]]  # how far off the defenders line up, between these
const LUCKY := 40.0                  # points for one that got through to the man who was covered

var band := 0
var route := ""
var target := -1             # the man who comes open
var covered := -1            # and the one who does not
var _bag: Array[int] = []
var _read := {}
var _style := -1
var _thrown_to := -1
var _miss := -1.0            # how far from the receiver the ball came down
var _broke_at := -1.0        # when the open man made his break
var _beaten: DefenderBrain
var _place := {}             # where a pass to the target ought to be put, as it was when it was thrown


func _init() -> void:
	id = "qb_passing"
	title = "QB passing"
	about = "Two receivers against two defenders. One of the receivers is always the one to throw to, a different one from rep to rep: find him and hit him with the right pass, a bullet through a small window, a touch pass over a man, a lob to run under. Any of them can be put high or low. At Rookie he is wide open. At Starter he is covered, but poorly. At All-Pro he is covered well, and there is only a small window to put it in. All-Pro Runner-Up is the same, with a ring on the grass under the receiver who has the window."
	reps = 9
	variants = [{"id": "passer", "name": "Quarterback", "defense": false,
		"goal": "One of the two has the better of his man as he makes his break. Watch the defenders. If the man on him is in front, between you and him, throw it high, over his hands. If the man is behind him, throw it low, where only your receiver can get it.",
		"controls": [["Before the snap: see the routes (hold)", "routes"], ["Snap", "snap"], ["Throw", "throw"], ["  tap", "tap"], ["  press", "press"], ["  hold", "hold"], ["High pass (hold as you throw)", "pass_high"], ["Low pass (hold as you throw)", "pass_low"], ["Step in the pocket", "pocket_step"], ["Move", "move"]]}]


func levels() -> Array[int]:
	return [0, 1, RUNNER_UP, 2]


func level_name(of: int = level) -> String:
	return "All-Pro Runner-Up" if of == RUNNER_UP else super(of)


func has_routes() -> bool:
	return true


func auto_catch() -> bool:
	return true


func places() -> bool:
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
	_place = {}
	_style = -1
	_thrown_to = -1
	_miss = -1.0
	_broke_at = -1.0
	var q := g.add_man("QB", true, Vector2(0.0, -5.0))
	DrillMatch.rate(q, ["throw_acc"], 8)
	g.qb = q
	g.me = q
	g.play.qb_drop = -7.0
	g.ball.give(q)
	var list: Array = ROUTES[band]
	route = list[g.rng.randi() % list.size()]
	var side := -1.0 if g.rng.randf() < 0.5 else 1.0
	# Everybody is on the field before anybody is given his route: what a man
	# may run goes by where the others are.
	var open := _receiver(g, side)
	var other := _receiver(g, -side)
	open.brain = g.send(open, route, RouteLibrary.BUTTONS[open.role])
	var any: Array = ROUTES[g.rng.randi() % 3].filter(func(r: String) -> bool: return r not in TURNS_BACK)
	other.brain = g.send(other, any[g.rng.randi() % any.size()], RouteLibrary.BUTTONS[other.role])
	target = RouteLibrary.BUTTONS[open.role]
	covered = RouteLibrary.BUTTONS[other.role]
	var cushion: Array = by_level(CUSHION)
	var loser := _defender(g, open, g.rng.randf_range(cushion[0], cushion[1]))
	DrillMatch.rate(loser, ["man_coverage", "speed", "awareness", "ball_skills"], by_level(BEATEN))
	if level == 0:
		var lost := DrillBrains.Beaten.new()
		lost.lost_for = LOST_FOR
		_beaten = lost
	else:
		var loose := Blanket.new()
		loose.off = by_level(LOOSE)
		loose.late = by_level(LATE)
		loose.near_side = g.rng.randf() < NEAR
		if route in STOPS:
			loose.near_side = false      # over the top of him, or he would run by when he stops
			loose.late = 0.0
		_beaten = loose
	_beaten.man = open
	_beaten.read_steps = 0.15
	loser.brain = _beaten
	var winner := _defender(g, other, g.rng.randf_range(cushion[0], cushion[1]))
	DrillMatch.rate(winner, ["man_coverage", "speed", "accel", "agility", "awareness", "ball_skills"], by_level(COVER))
	var blanket := Blanket.new()
	blanket.man = other
	blanket.off = by_level(TIGHT)
	winner.brain = blanket


## A man who knows the route, and stays `off` yards from his receiver all the
## way through it, on the side toward the passer or on the far one. Close
## enough, and quick enough to see the break, nobody gets away from him.
class Blanket extends DefenderBrain:
	const LEAD_LEAST := 0.45     # seconds ahead of his man that he plays,
	const LEAD_MOST := 0.6       # more of them the further off he is
	const HIP := 1.0             # yards: a man told to stay this close is on his hip,
	const OVER := 1.5            # one this close and on the far side of him has only to go up,
	const PAST := 0.4            # and gets this far past where a high ball is coming down

	var off := 1.0
	var near_side := true        # between the receiver and the passer
	var late := 0.0              # seconds before he sees the break,
	var lost_at := INF           # which his man made at this moment

	func _init() -> void:
		kind = Kind.MAN

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		if g.ball.state == Ball.S.PASS or not man.brain is RouteRunner:
			super(p, g, dt)
			if (off < HIP or (off < OVER and not near_side)) and g.ball.height == FC.HIGH and g.ball.target == man:
				# He is on his man's hip, or already behind him: he gets to where
				# a high one comes down as it does, not before it, and goes up
				# with him.
				var past := Steering.flat(g.ball.vel).normalized() * PAST
				p.want_vel = (Steering.flat(g.ball.land_point + past - p.position) / maxf(g.ball.time_left(), 0.12)).limit_length(p.top_speed())
				p.face_dir = Steering.flat(g.ball.position - p.position)
			return
		if g.time >= lost_at and g.time < lost_at + late:
			return               # still going the way his man was
		var to := Steering.flat(g.qb.position - man.position).normalized() * (1.0 if near_side else -1.0)
		var lead := clampf(FieldGeo.hdist(p.position, man.position) / 8.0, LEAD_LEAST, LEAD_MOST)
		var at := (man.brain as RouteRunner).predict(man, lead) + to * off
		p.want_vel = (Steering.flat(at - p.position) / lead).limit_length(p.top_speed())
		p.face_dir = Vector3.ZERO if p.want_vel.length() > 2.0 else Steering.flat(g.qb.position - p.position)


func _receiver(g: DrillMatch, side: float) -> Player:
	var role := "X" if side < 0.0 else "Z"
	var at := Vector2(side * g.rng.randf_range(9.0, 14.0), -0.8)
	g.play.positions[role] = at
	return g.add_man(role, true, at)


## The man across from a receiver, a little to his inside.
func _defender(g: DrillMatch, r: Player, deep: float) -> Player:
	var side := signf(r.position.x)
	return g.add_man("CB1" if side < 0.0 else "CB2", false, Vector2(r.position.x - side * 0.5, deep))


func go(g: DrillMatch) -> void:
	g.to_passer()


## When the man to throw to made his break, or -1.
func broke_at() -> float:
	return _broke_at


func limit() -> float:
	return float(by_level(TIME)) + (float(by_level(DEEP_TIME)) if band == 2 else 0.0)


## The beaten man goes the wrong way as his receiver breaks, or is late to see it.
func _lose_him(g: DrillMatch) -> void:
	if _broke_at >= 0.0:
		return
	var rr := (g.receivers[target] as Player).brain as RouteRunner
	if rr == null:
		return
	var last := rr.points.size() - 1
	var early := LOST_EARLY if level == 0 else 0.0
	var broke := g.time >= RUNS_ON - early
	if last > 0:
		var to_go := FieldGeo.hdist((g.receivers[target] as Player).position, rr.points[last - 1])
		broke = rr.idx >= last or (rr.idx == last - 1 and g.time > 0.4 and to_go < (g.receivers[target] as Player).vel.length() * early)
	if broke:
		_broke_at = g.time
		_beaten.set("lost_at", g.time)


## Looks at the field just before the match throws the ball, because it is as
## it was then that the choice has to be judged.
func before(g: DrillMatch, _dt: float) -> void:
	_lose_him(g)
	if g.phase != FootballMatch.Phase.QB:
		return
	_read = {}
	for i in g.receivers.size():
		if g.receivers[i] != null and (i in [target, covered]):
			_read[i] = PassRead.read(g, g.receivers[i])
	_place = PassRead.place(g, g.receivers[target])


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
		var free: String = by_level(["The man on the %s was open: his defender had lost him", "The man on the %s was the one: his defender was a step behind him", "The man on the %s had the window: the other was covered tighter"])
		free = free % ("left" if (g.receivers[target] as Player).start_pos.x < 0.0 else "right")
		if how == "complete":
			return DrillRep.win(LUCKY, "COMPLETE", "Into coverage, and you got away with it. " + free)
		return DrillRep.loss(0, "INTERCEPTED" if how == "interception" else "COVERED", free)
	var r: Dictionary = _read.get(target, {})
	var verdict: int = PassRead.judge(r, _style) if not r.is_empty() else PassRead.Verdict.FINE
	var put := PassRead.judge_place(_place, g.ball.height) if not _place.is_empty() else PassRead.Verdict.FINE
	# One thing at a time: how high it was if that was wrong, or if it was what did it.
	var because := PassRead.because_place(_place, g.ball.height) if not _place.is_empty() else ""
	if because == "" or (put != PassRead.Verdict.WRONG and verdict == PassRead.Verdict.WRONG):
		because = PassRead.because(r, _style) if not r.is_empty() else ""
	var poor := verdict == PassRead.Verdict.WRONG or put == PassRead.Verdict.WRONG
	var near := clampf(1.0 - maxf(_miss - 0.3, 0.0) / 1.7, 0.0, 1.0)
	var stats := {"miss": _miss, "choice": [100.0, 60.0, 0.0][verdict], "place": [100.0, 60.0, 0.0][put]}
	var choice: float = [18.0, 11.0, 0.0][verdict] + [12.0, 7.0, 0.0][put]
	match how:
		"complete":
			return DrillRep.win(40.0 + 30.0 * near + choice, "COMPLETE" if near < 0.7 else "ON THE MONEY", because, stats)
		"interception":
			return DrillRep.loss(0, "INTERCEPTED", because if poor else "His man had got back to him: throw it sooner" if _broke_at >= 0.0 else "He was not open yet: wait for the break", stats)
	if g.incomplete_why != "":
		return DrillRep.loss(15.0 * near, "OUT OF BOUNDS", "Throw it before he runs out of room", stats)
	var st := g.ball.checked
	var touched: bool = st.size() > 0 and g.defense.any(func(d: Player) -> bool: return st.has(d) and d.grab.result == "deflect")
	if touched:
		return DrillRep.loss(10.0 * near, "BROKEN UP", because if poor else "Tight window: he got a hand to it", stats)
	if _miss <= CatchResolver.REACH:
		return DrillRep.loss(15.0 * near + choice * 0.5, "INCOMPLETE", "%.1f yards off him, with a man on him" % _miss if not g.defense.is_empty() else "%.1f yards off him" % _miss, stats)
	return DrillRep.loss(0, "OFF TARGET", "%.1f yards from him: let him make his break, and set your feet" % _miss, stats)


func averages() -> Array:
	return [["Average miss", "miss", "%.1f yds"], ["Choice of pass", "choice", "%.0f%%"], ["High, low or level", "place", "%.0f%%"]]


func call_out(g: DrillMatch) -> String:
	return by_level(["FIND THE OPEN MAN", "FIND THE OPEN MAN", "FIND THE WINDOW", "HIT THE WINDOW"]) if g.state == FootballMatch.State.PRE_SNAP else ""


## A Runner-Up is shown who has the window, from the snap until he throws. When
## to throw it, and which pass, is still for him to see.
func props(g: DrillMatch) -> Array[Dictionary]:
	if level == RUNNER_UP and g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.QB:
		return [{"kind": "ring", "at": (g.receivers[target] as Player).position, "wide": 1.5, "thick": 0.4}]
	return []


func view(g: DrillMatch) -> Dictionary:
	var f := Vector3(g.qb.position.x * 0.7, 0.0, g.qb.position.z - 6.0)
	if g.ball.state == Ball.S.PASS or g.ball.state == Ball.S.LOOSE or g.pass_caught:
		f = Vector3(g.ball.position.x, 0.0, g.ball.position.z)
		return {"focus": f, "back": 18.0, "height": 9.5, "ahead": -7.0}
	return {"focus": f, "back": 21.0, "height": 10.0, "ahead": -8.0}
