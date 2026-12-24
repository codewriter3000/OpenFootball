class_name DbBreakDrill
extends Drill
## Reading the quarterback. The person gives ground in a backpedal until the
## quarterback's eyes and shoulders settle on a receiver, then has to beat the
## ball to him.
##
## What the quarterback does is a list of looks. His head can lie: on a
## look-off only the head turns, and on a pump fake the arm goes with it. His
## shoulders cannot. They turn once, to the man he is throwing to.

enum Look { AHEAD, OFF, PUMP, REAL }

const PLACES := [Vector2(-15.0, 11.0), Vector2(-7.0, 14.0), Vector2(7.0, 14.0), Vector2(15.0, 11.0)]
const ROLES := ["X", "H", "Y", "Z"]
const START := 7.0                       # how deep he starts
const GRACE := 0.7                       # seconds he pedals on his own before he has to do it himself
const SPARE := [0.60, 0.30, 0.15]        # seconds to react and still be there
const REAL_FROM := [1.1, 1.0, 0.9]       # when the look can come: between this
const REAL_TO := [1.8, 1.7, 1.6]         # and this, with no fakes
const FAKES := [0, 1, 2]                 # the most fakes before it
const FAKE_FOR := 0.42
const LOOK_LEAST := 0.25                  # he looks at him this long at least before it goes
const IN_TIME := 2.0                     # this close when the ball gets there is there
const WIDE := 0.55                       # a man further round than this (radians) is an outside one
const HEAD := [0.65, 1.2]                # how far his head turns to an inside and an outside man,
const SHOULDERS := [0.45, 0.95]          # and his shoulders: far enough apart to tell which
const PEDAL := 0.5                       # a pedal is mostly backward: this share of it at least

var target := 0
var looks: Array = []                    # [when, Look, index]
var look_at := 0.0                       # when the real one comes
var reaction := -1.0
var closest := -1.0
var _passer: DrillBrains.Passer
var _style: int = FC.TOUCH
var _seen := -1


func _init() -> void:
	id = "db_break"
	title = "DB break drill"
	about = "Four receivers, one of you. Backpedal with your eyes on the quarterback. When he looks at a receiver, plant and get there before the ball. His head can lie, on a look-off or a pump fake. His shoulders cannot: they turn to the man he is throwing to."
	reps = 10
	variants = [{"id": "reader", "name": "Defensive back", "defense": true,
		"goal": "Hold your backpedal until his shoulders turn, then sprint to that receiver. Going early does not count, and neither does giving up the pedal.",
		"controls": [["Start", "snap"], ["Backpedal (hold both)", "pedal"], ["Break: let go of it and run", "move"], ["Sprint", "sprint"], ["Ball in the air: intercept (hold)", "north"], ["  swat it down (hold)", "west"]]}]


func cpu_offense() -> InputProvider:
	_passer = DrillBrains.Passer.new()
	return _passer


func line_up(g: DrillMatch) -> void:
	reaction = -1.0
	closest = -1.0
	_seen = -1
	g.own_eyes = true
	var q := g.add_man("QB", true, Vector2(0.0, -5.0))
	DrillMatch.rate(q, ["throw_acc"], 12)
	g.qb = q
	g.play.qb_drop = -5.0
	g.ball.give(q)
	for i in ROLES.size():
		var r := g.add_man(ROLES[i], true, PLACES[i] + Vector2(g.rng.randf_range(-1.0, 1.0), g.rng.randf_range(-1.0, 1.0)))
		var to := q.position - r.position
		r.heading = atan2(-to.x, -to.z)
		r.rotation.y = r.heading
		r.brain = DrillBrains.SpotReceiver.new()
		g.receivers[i] = r
		g.eligible.append(r)
	g.me = g.add_man("FS", false, Vector2(0.0, START))
	var b := DefenderBrain.new()
	b.kind = DefenderBrain.Kind.ZONE
	b.landmark = g.me.position
	g.me.brain = b
	_plan(g)


## Draws up the rep: which fakes, when the real look comes, and how long after
## it the ball does.
func _plan(g: DrillMatch) -> void:
	target = g.rng.randi() % ROLES.size()
	looks = [[0.0, Look.AHEAD, -1]]
	var t := g.rng.randf_range(by_level(REAL_FROM), by_level(REAL_TO))
	var fakes: int = by_level(FAKES)
	if fakes > 0:
		fakes = g.rng.randi_range(0 if level == 1 else 1, fakes)
		t = g.rng.randf_range(GRACE + 0.1, GRACE + 0.5)
		for i in fakes:
			var at := (target + 1 + g.rng.randi() % (ROLES.size() - 1)) % ROLES.size()
			var kind := Look.PUMP if level >= 2 and g.rng.randf() < 0.5 else Look.OFF
			looks.append([t, kind, at])
			looks.append([t + FAKE_FOR, Look.AHEAD, -1])
			t += FAKE_FOR + g.rng.randf_range(0.25, 0.5)
	look_at = t
	looks.append([look_at, Look.REAL, target])
	# The ball gets there `SPARE` seconds after a man who broke at the look
	# would have, had he pedalled all along.
	var recv: Player = g.receivers[target]
	var deep := START + g.me.top_speed() * Player.STRAFE_SPEED * maxf(look_at - 0.25, 0.0)
	var from := FieldGeo.play_to_world(Vector2(0.0, deep), g.ball_x, g.los_z)
	var run := _run_time(g.me, from, recv.position)
	var flight := 0.0
	for s: int in [FC.BULLET, FC.TOUCH, FC.LOB]:
		_style = s
		flight = FieldGeo.hdist(g.qb.position, recv.position) / PassSolver.speed(s, g.qb.data.throw_power)
		if run + float(by_level(SPARE)) - flight <= 1.1:
			break
	_passer.at = target
	_passer.style = _style
	_passer.when = look_at + maxf(run + float(by_level(SPARE)) - flight, LOOK_LEAST)


## Seconds to get from a pedal at `from` to within reach of a man at `to`.
func _run_time(p: Player, from: Vector3, to: Vector3) -> float:
	var was := p.vel
	p.vel = Vector3(0.0, 0.0, -p.top_speed() * Player.STRAFE_SPEED)
	var way := Steering.flat(to - from)
	var t := p.time_to(way.limit_length(maxf(way.length() - IN_TIME, 0.0)))
	p.vel = was
	return t


func go(g: DrillMatch) -> void:
	g.to_passer()
	g.chaser = g.me
	g.chaser_manual = true
	g.chase_role = "FS"


## What the quarterback is doing now, as an entry of `looks`.
func looking(g: DrillMatch) -> Array:
	var now: Array = looks[0]
	for l: Array in looks:
		if g.time >= float(l[0]):
			now = l
	return now


## His head and shoulders. This is all there is to go by.
func before(g: DrillMatch, _dt: float) -> void:
	var q := g.qb
	if g.phase != FootballMatch.Phase.QB:
		return
	q.reading = true
	var l := looking(g)
	var at := looks.find(l)
	q.look_yaw = 0.0
	q.look_body = 0.0
	if int(l[1]) == Look.AHEAD:
		return
	var to := Steering.flat((g.receivers[int(l[2])] as Player).position - q.position)
	# More than he would need to: he is a small figure, and it has to be plain.
	var yaw := wrapf(atan2(-to.x, -to.z) - q.heading, -PI, PI)
	var wide := int(absf(yaw) > WIDE)
	q.look_yaw = float(HEAD[wide]) * signf(yaw)
	if int(l[1]) == Look.REAL:
		q.look_body = float(SHOULDERS[wide]) * signf(yaw)
	elif int(l[1]) == Look.PUMP and at != _seen:
		q.play_timed("pump", FAKE_FOR)
	_seen = at


## True while the person is doing as he was told: going back, square to the ball.
func pedalling(g: DrillMatch) -> bool:
	var w := g.me.want_vel
	return g.me.strafing and w.length() > 1.0 and -w.z >= w.length() * PEDAL


## He starts out in his pedal; there is a moment to get hold of it.
func blocks(g: DrillMatch, _dt: float) -> void:
	var me := g.me
	if g.time < GRACE and me.want_vel.length() < 1.0:
		me.strafing = true
		g._strafer = me
		me.want_vel = Vector3(0.0, 0.0, -me.top_speed() * Player.STRAFE_SPEED)
		me.face_dir = Vector3(0.0, 0.0, 1.0)


func after(g: DrillMatch, _dt: float) -> void:
	var me := g.me
	if g.time < look_at:
		if not pedalling(g):
			var l := looking(g)
			g.finish(_early(_why_early(g, int(l[1]))))
			return
	elif reaction < 0.0 and not pedalling(g) and me.want_vel.length() > 1.0:
		reaction = g.time - look_at
		me.plant(me.want_vel)
	var thrown := g.ball.state == Ball.S.PASS and g.ball.target != null
	if thrown or (reaction >= 0.0 and g.phase == FootballMatch.Phase.QB):
		# He may be there early, and go on through the spot to cut the ball
		# off: what counts is that he was there before it was.
		var away := FieldGeo.hdist(me.position, g.ball.land_point if thrown else (g.receivers[target] as Player).position)
		closest = away if closest < 0.0 else minf(closest, away)
	if g.pass_caught:
		g.finish(_result(g, "complete"))

func _why_early(g: DrillMatch, l: int) -> String:
	if g.me.want_vel.length() < 1.0 or (g.me.strafing and g.me.want_vel.z > -1.0):
		return "You stopped giving ground before he had looked at anybody"
	match l:
		Look.OFF:
			return "That was a look-off: his head turned and his shoulders did not"
		Look.PUMP:
			return "That was a pump fake: his shoulders never turned"
	return "You broke before he had looked at anybody"


func _early(why: String) -> DrillRep:
	var r := DrillRep.loss(0, "TOO EARLY", why)
	r.early = true
	return r


func whistle(g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	return _result(g, how)


func _result(g: DrillMatch, how: String) -> DrillRep:
	if reaction < 0.0:
		return DrillRep.loss(0, "NEVER BROKE", "He looked, his shoulders turned, and you were still backpedalling")
	var stats := {"reaction": reaction, "away": closest}
	var said := "Broke %.2f seconds after the look" % reaction
	var quick := clampf((0.75 - reaction) / 0.5, 0.0, 1.0)
	var played := how == "interception" or g.me.grab.result == "deflect" or g.me.timed_anim == "break_up"
	if how == "interception":
		return DrillRep.win(75.0 + 25.0 * quick, "INTERCEPTED", said, stats)
	if played:
		return DrillRep.win(70.0 + 25.0 * quick, "BROKEN UP", said, stats)
	if closest >= 0.0 and closest <= IN_TIME:
		return DrillRep.win(55.0 + 30.0 * quick, "THERE IN TIME", said, stats)
	return DrillRep.loss(20.0 * clampf(1.0 - (closest - IN_TIME) / 5.0, 0.0, 1.0), "TOO LATE", "%s, and %.1f yards short" % [said, closest - IN_TIME], stats)


func averages() -> Array:
	return [["Look to break", "reaction", "%.2f s"], ["Closest to the spot before the ball", "away", "%.1f yds"]]


## Only Rookie is told where he is looking.
func props(g: DrillMatch) -> Array[Dictionary]:
	if level == 0 and g.state == FootballMatch.State.LIVE and g.time >= look_at and g.phase == FootballMatch.Phase.QB:
		return [{"kind": "ring", "at": (g.receivers[target] as Player).position, "wide": 1.3}]
	return []


## Low and close behind the quarterback: he is what there is to watch.
func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(0.0, 0.0, g.los_z - 2.0), "back": 13.5, "height": 5.6, "ahead": -8.0}
