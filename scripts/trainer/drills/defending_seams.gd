class_name DefendingSeamsDrill
extends Drill
## One safety in the middle of the field and two receivers running up it, one
## on either side of him. The quarterback looks at one of them and throws to
## him, or looks at one until the safety goes and then comes back to the other.
##
## He can get back to the other one if he bends his run round. If he cuts
## straight across he stops dead, and the ball is over him (see Momentum).

const SEAM := 7.0                        # yards either side of the middle that they run up,
const SEAM_WIDER := 1.2                  # and up to this much more
const DEEP := 13.0                       # how deep he starts
const LOOK_FROM := 0.7                   # the first look comes between this long after the snap
const LOOK_TO := 1.15                    # and this
const COMES_BACK := [0.3, 0.55, 0.7]     # how often he goes on to the other one
const GONE := 1.5                        # yards he has gone toward the first by then,
const HELD_LEAST := 0.35                 # or this long at least that he has looked there,
const HELD_MOST := 0.8                   # and this long at most
const SPARE := [0.72, 0.45, 0.26]        # seconds to react and still be there,
const ROUNDED := [0.28, 0.14, 0.06]      # and this much more after the second look
const LOOK_LEAST := 0.25                 # he looks at him this long at least before it goes
const FLIGHT_MOST := 3.2                 # seconds from the look to the ball: he does not hold it for ever
const IN_TIME := 2.0                     # this close when the ball gets there is there
const TOUGHER := [-24, -12, -2]          # the receivers' legs
const HANDS := [35, 28, 14]              # and hands: worse than their own, with him there
const BALL := [20, 15, 5]                # and he is a better man on the ball
const LIMIT := 9.0
const BACK := deg_to_rad(60.0)           # running within this of the way to him is having gone
const HEAD := 1.0                        # how far the quarterback's head turns to one of them, in radians,
const SHOULDERS := 0.7                   # and his shoulders

var target := 1                          # who gets it, as an index into the receivers
var first := 1                           # and who is looked at first
var looks: Array = []                    # [when, index]
var look_at := INF                       # when he looked at the man he throws to
var momentum := Momentum.new()
var reaction := -1.0
var closest := -1.0
var _first_at := 1.0
var _passer: DrillBrains.Passer


func _init() -> void:
	id = "defending_seams"
	title = "Defending Seams"
	about = "You are the free safety, alone in the middle of the field, and both slot receivers are running straight up it, one on either side of you. Watch the quarterback: he looks at one and throws it there. Sometimes he looks at one and then comes back to the other. Bring your run round to get back: cut straight across and you lose your speed, and the ball is gone."
	reps = 10
	variants = [{"id": "safety", "name": "Free safety", "defense": true,
		"goal": "Stay deep in the middle until his eyes go to one of them, then go. If he turns to the other one, bring the stick round in a curve and keep running. Get there before the ball, then swat it or pick it as the ring turns green.",
		"controls": [["Start", "snap"], ["Move: bring it round to turn at speed", "move"], ["Sprint", "sprint"], ["Strafe (hold)", "strafe"], ["Ball in the air: intercept (hold)", "north"], ["  swat it down (hold)", "west"]]}]


func cpu_offense() -> InputProvider:
	_passer = DrillBrains.Passer.new()
	return _passer


func stays_up() -> bool:
	return true


## True when he looks at one and throws to the other.
func comes_back() -> bool:
	return target != first


func line_up(g: DrillMatch) -> void:
	reaction = -1.0
	closest = -1.0
	look_at = INF
	looks = []
	momentum.clear()
	g.own_eyes = true
	var q := g.add_man("QB", true, Vector2(0.0, -5.0))
	DrillMatch.rate(q, ["throw_acc"], 12)
	g.qb = q
	g.play.qb_drop = -7.0
	g.ball.give(q)
	for role: String in ["H", "Y"]:
		var side := -1.0 if role == "H" else 1.0
		var r := g.add_man(role, true, Vector2(side * (SEAM + g.rng.randf_range(0.0, SEAM_WIDER)), -0.8))
		DrillMatch.rate(r, ["speed", "accel"], by_level(TOUGHER))
		DrillMatch.rate(r, ["catching"], -int(by_level(HANDS)))
		r.brain = g.send(r, "go", RouteLibrary.BUTTONS[role])
	g.me = g.add_man("FS", false, Vector2(0.0, DEEP))
	DrillMatch.rate(g.me, ["ball_skills", "zone_coverage"], by_level(BALL))
	var b := DefenderBrain.new()
	b.kind = DefenderBrain.Kind.ZONE
	b.landmark = g.me.position
	g.me.brain = b
	var both := [RouteLibrary.BUTTONS["H"], RouteLibrary.BUTTONS["Y"]]
	first = both[g.rng.randi() % 2]
	target = first
	if g.rng.randf() < float(by_level(COMES_BACK)):
		target = both[1 - both.find(first)]
	_first_at = g.rng.randf_range(LOOK_FROM, LOOK_TO)
	_passer.at = target
	_passer.when = INF


func go(g: DrillMatch) -> void:
	g.to_passer()
	g.chaser = g.me
	g.chaser_manual = true
	g.chase_role = "FS"


## Who he is looking at, or -1.
func looking_at() -> int:
	return int(looks[-1][1]) if not looks.is_empty() else -1


func before(g: DrillMatch, _dt: float) -> void:
	if g.phase != FootballMatch.Phase.QB:
		return
	if looks.is_empty():
		if g.time >= _first_at:
			_look(g, first)
	elif look_at == INF:
		# He holds him there until he has gone for it.
		var r: Player = g.receivers[first]
		var went := (g.me.position.x - g.me.start_pos.x) * signf(r.position.x)
		var held := g.time - float(looks[0][0])
		if held >= HELD_MOST or (held >= HELD_LEAST and went >= GONE):
			_look(g, target)
	var q := g.qb
	q.reading = true
	var at := looking_at()
	q.look_yaw = 0.0
	q.look_body = 0.0
	if at >= 0:
		# More than he would need to: he is a small figure, and it has to be plain.
		var side := -signf((g.receivers[at] as Player).position.x)
		q.look_yaw = HEAD * side
		q.look_body = SHOULDERS * side


func _look(g: DrillMatch, at: int) -> void:
	looks.append([g.time, at])
	if at == target:
		_aim(g)


## This is the one. The ball gets there `SPARE` seconds after somebody would
## who went at once, bending his run if he was going the other way.
func _aim(g: DrillMatch) -> void:
	look_at = g.time
	var r: Player = g.receivers[target]
	var spare := float(by_level(SPARE)) + (float(by_level(ROUNDED)) if comes_back() else 0.0)
	var due := 1.2
	for i in 6:
		due = minf(Momentum.round_time(g.me, _will_be(r, due), IN_TIME) + spare, FLIGHT_MOST)
	var flight := 0.0
	for s: int in [FC.LOB, FC.TOUCH, FC.BULLET]:
		_passer.style = s
		flight = FieldGeo.hdist(g.qb.position, _will_be(r, due)) / PassSolver.speed(s, g.qb.data.throw_power)
		if flight <= due - LOOK_LEAST:
			break
	_passer.when = look_at + maxf(due - flight, LOOK_LEAST)


static func _will_be(r: Player, seconds: float) -> Vector3:
	return r.position + Vector3(0.0, 0.0, -r.top_speed() * seconds)


func blocks(g: DrillMatch, dt: float) -> void:
	var me := g.me
	if me.act != Player.Act.FREE:
		return
	if reaction < 0.0 and look_at < INF and me.want_vel.length() > 1.0:
		var way := Steering.flat(_will_be(g.receivers[target], 0.8) - me.position)
		if me.want_vel.angle_to(way) < BACK:
			reaction = g.time - look_at
	if not me.strafing and me.jump_t <= 0.0:
		momentum.apply(me, dt)


func after(g: DrillMatch, _dt: float) -> void:
	if g.ball.state == Ball.S.PASS and g.ball.target != null:
		var away := FieldGeo.hdist(g.me.position, g.ball.land_point)
		closest = away if closest < 0.0 else minf(closest, away)
	if g.pass_caught:
		g.finish(_result("complete", g))
	elif g.time > LIMIT:
		g.finish(_result("incomplete", g))


func whistle(g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	return _result("complete" if g.pass_caught and how != "interception" else how, g)


func _result(how: String, g: DrillMatch) -> DrillRep:
	var stats := {"away": closest}
	if reaction >= 0.0:
		stats["reaction"] = reaction
	var cut := momentum.plants > 0
	var said := "He came back to the other one, and you brought your run round" if comes_back() else "You went where his eyes went"
	var there := closest >= 0.0 and closest <= IN_TIME
	var played := g.me.grab.result == "deflect" or g.me.timed_anim == "break_up"
	var more := 5.0 if comes_back() else 0.0
	if how == "interception":
		return DrillRep.win(95.0 + more, "INTERCEPTED", said, stats)
	if how != "complete" and played:
		return DrillRep.win(85.0 + more, "BROKEN UP", said, stats)
	if how != "complete" and there:
		return DrillRep.win(65.0 + more, "THERE IN TIME", said, stats)
	var side := "left" if target == RouteLibrary.BUTTONS["H"] else "right"
	var why := "%.1f yards short" % maxf(closest - IN_TIME, 0.0)
	if cut:
		why = "You cut straight across and lost your speed: bring the stick round"
	elif reaction < 0.0:
		why = "He looked to the %s one and threw it there, and you never went" % side
	elif there:
		why = "You were there: now play the ball as the ring closes"
	elif comes_back():
		why = "He came back to the %s one: go the moment his head turns" % side
	return DrillRep.loss(0, "HE CAUGHT IT" if how == "complete" else "TOO LATE", why, stats)


func averages() -> Array:
	return [["Look to break", "reaction", "%.2f s"], ["Closest to the receiver before the ball", "away", "%.1f yds"]]


## Rookie is shown who he is looking at.
func props(g: DrillMatch) -> Array[Dictionary]:
	if level == 0 and g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.QB and looking_at() >= 0:
		return [{"kind": "ring", "at": (g.receivers[looking_at()] as Player).position, "wide": 1.3}]
	return []


## Behind the quarterback, who is what there is to watch, and then on the ball.
func view(g: DrillMatch) -> Dictionary:
	if g.ball.state == Ball.S.PASS or g.ball.state == Ball.S.LOOSE or g.pass_caught:
		return {"focus": Vector3(g.ball.land_point.x * 0.5, 0.0, lerpf(g.me.position.z, g.ball.land_point.z, 0.5)), "back": 19.0, "height": 10.0, "ahead": -6.0}
	# From far enough behind the quarterback that all of him is in the picture
	# when he has dropped back: he is the one to watch.
	return {"focus": Vector3(0.0, 0.0, g.los_z - 3.0), "back": 20.5, "height": 6.6, "ahead": -5.0}
