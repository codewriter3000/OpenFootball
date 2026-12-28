class_name DbBreakDrill
extends Drill
## Reading the quarterback. The person backpedals to a spot marked on the
## field. The moment he is there the quarterback turns to a receiver, and he
## has to beat the ball to him.
##
## What the quarterback does is a list of looks. His head can lie: on a
## look-off only the head turns, and on a pump fake the arm goes with it: that
## is on the way back, before the spot. His shoulders cannot. They turn once,
## to the man he is throwing to.
##
## Going for a fake is not the end of it. The quarterback turns to his man
## there and then, and there is time to get back to him for somebody who
## brings the stick round and keeps his speed. Cutting straight back stops
## him dead (see Momentum), and that is too late.

enum Look { AHEAD, OFF, PUMP, REAL }

const PLACES := [Vector2(-15.0, 11.0), Vector2(-7.0, 14.0), Vector2(7.0, 14.0), Vector2(15.0, 11.0)]
const ROLES := ["X", "H", "Y", "Z"]
const START := 5.0                       # how deep he starts
const SPOT_FROM := [10.5, 11.5, 12.5]    # how deep the spot is: between this
const SPOT_TO := [12.0, 14.0, 15.5]      # and this
const AT_SPOT := 0.5                     # yards short of the middle of it that will do
const LANE := 2.5                        # he may drift this far to the side on his way
const ASTRAY := 0.25                     # going any other way than back for this long is breaking early
const GIVE_UP := 8.0                     # seconds to get there
const SPARE := [0.60, 0.25, 0.05]        # seconds to react and still be there
const BITTEN := [0.45, 0.24, 0.30]       # and this much more for somebody who has gone for a fake
const TURNS := 0.22                      # seconds after he has gone for it that the quarterback turns
const FOOLED := 1.2                      # a fake this many seconds old can still be what he went for
const BACK := deg_to_rad(60.0)           # running within this of the way to the receiver is having turned
const HANDS := [35, 20, 10]              # a catch is worth nothing to the person, so with him there it
const BALL := [20, 10, 4]               # has to be a hard one: worse hands, and a better man on them
const FAKES := [0, 1, 2]                 # the most fakes on the way
const FAKE_FOR := 0.42
const LOOK_LEAST := 0.25                  # he looks at him this long at least before it goes
const IN_TIME := 2.0                     # this close when the ball gets there is there
const WIDE := 0.55                       # a man further round than this (radians) is an outside one
const HEAD := [0.65, 1.2]                # how far his head turns to an inside and an outside man,
const SHOULDERS := [0.45, 0.95]          # and his shoulders: far enough apart to tell which
const PEDAL := 0.5                       # a pedal is mostly backward: this share of it at least

var target := 0
var looks: Array = []                    # [when, Look, index]; the real one is added when he gets to the spot
var look_at := INF                       # when that is
var spot := Vector3.ZERO
var _fakes: Array = []                   # [how far along the way back, Look, index]
var _astray := 0.0           # seconds he has been going somewhere else than back
var _furthest := 0.0                     # the deepest he has been, as a z
var reaction := -1.0
var closest := -1.0
var bit := ""                            # the fake he went for, in a few words, or ""
var momentum := Momentum.new()           # what turning back costs him, once he has
var _turn_at := INF
var _passer: DrillBrains.Passer
var _style: int = FC.TOUCH
var _seen := -1


func _init() -> void:
	id = "db_break"
	title = "DB break drill"
	about = "Four receivers, one of you. Backpedal to the spot marked on the field. The moment you are there the quarterback turns to a receiver: plant, get to that receiver before the ball, and do not let him catch it. On the harder levels he looks off or pump fakes on your way back, but his shoulders only turn once. Go for a fake and you can still get back: bring the stick round to keep your speed. Cut straight back and you stop dead."
	reps = 10
	variants = [{"id": "reader", "name": "Defensive back", "defense": true,
		"goal": "Backpedal to the marked spot. When you reach it, watch which receiver his shoulders turn to, and sprint there. Then swat it or pick it as the ring turns green: a catch is worth nothing.",
		"controls": [["Start", "snap"], ["Backpedal to the spot", "pedal"], ["Break to the receiver", "move"], ["Sprint", "sprint"], ["Ball in the air: intercept (hold)", "north"], ["  swat it down (hold)", "west"]]}]


func cpu_offense() -> InputProvider:
	_passer = DrillBrains.Passer.new()
	return _passer


func line_up(g: DrillMatch) -> void:
	reaction = -1.0
	closest = -1.0
	_seen = -1
	bit = ""
	momentum.clear()
	_turn_at = INF
	look_at = INF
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
		DrillMatch.rate(r, ["catching"], -int(by_level(HANDS)))
		g.receivers[i] = r
		g.eligible.append(r)
	g.me = g.add_man("FS", false, Vector2(0.0, START))
	DrillMatch.rate(g.me, ["ball_skills", "zone_coverage"], int(by_level(BALL)))
	var b := DefenderBrain.new()
	b.kind = DefenderBrain.Kind.ZONE
	b.landmark = g.me.position
	g.me.brain = b
	_furthest = g.me.position.z
	_astray = 0.0
	_plan(g)


## Draws up the rep: where the spot is, who the ball will go to, and which
## fakes there are on the way back.
func _plan(g: DrillMatch) -> void:
	target = g.rng.randi() % ROLES.size()
	looks = [[0.0, Look.AHEAD, -1]]
	_fakes = []
	spot = FieldGeo.play_to_world(Vector2(0.0, g.rng.randf_range(by_level(SPOT_FROM), by_level(SPOT_TO))), g.ball_x, g.los_z)
	_passer.at = target
	_passer.when = INF
	var n: int = by_level(FAKES)
	if n > 0:
		n = g.rng.randi_range(0 if level == 1 else 1, n)
	for i in n:
		var at := (target + 1 + g.rng.randi() % (ROLES.size() - 1)) % ROLES.size()
		var kind := Look.PUMP if level >= 2 and g.rng.randf() < 0.5 else Look.OFF
		_fakes.append([0.12 + 0.45 * i + g.rng.randf_range(0.0, 0.08), kind, at])


## How much of the way back to the spot he has gone, 0 to 1.
func _along(g: DrillMatch) -> float:
	return clampf((g.me.start_pos.z - g.me.position.z) / maxf(g.me.start_pos.z - spot.z, 0.1), 0.0, 1.0)


## He is there: the quarterback turns to his man. The ball gets there `SPARE`
## seconds after somebody would who broke at once.
func _turn(g: DrillMatch) -> void:
	look_at = g.time
	looks.append([look_at, Look.REAL, target])
	var recv: Player = g.receivers[target]
	var run := _run_time(g.me, g.me.position, recv.position) if bit == "" else Momentum.round_time(g.me, recv.position, IN_TIME)
	var spare := float(by_level(SPARE)) + (float(by_level(BITTEN)) if bit != "" else 0.0)
	var flight := 0.0
	for s: int in [FC.BULLET, FC.TOUCH, FC.LOB]:
		_style = s
		flight = FieldGeo.hdist(g.qb.position, recv.position) / PassSolver.speed(s, g.qb.data.throw_power)
		if run + spare - flight <= 1.1:
			break
	_passer.style = _style
	_passer.when = look_at + maxf(run + spare - flight, LOOK_LEAST)


## Seconds to get from a pedal at `from` to within reach of a man at `to`.
func _run_time(p: Player, from: Vector3, to: Vector3) -> float:
	var was := p.vel
	p.vel = Vector3(0.0, 0.0, -p.top_speed() * Player.STRAFE_SPEED)
	var way := Steering.flat(to - from)
	var t := p.time_to(way.limit_length(maxf(way.length() - IN_TIME, 0.0)))
	p.vel = was
	return t


func stays_up() -> bool:
	return true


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
	if look_at == INF:
		if g.time >= _turn_at or (bit == "" and g.me.position.z <= spot.z + AT_SPOT):
			_turn(g)
		elif bit != "":
			pass                 # he has him: he only has to look away
		elif not _fakes.is_empty() and _along(g) >= float(_fakes[0][0]):
			var f: Array = _fakes.pop_front()
			looks.append([g.time, f[1], f[2]])
			looks.append([g.time + FAKE_FOR, Look.AHEAD, -1])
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


## He goes back square to the quarterback without having to hold anything for
## it, until he breaks. Pushing the stick somewhere else is the break.
func blocks(g: DrillMatch, dt: float) -> void:
	var me := g.me
	if me.act != Player.Act.FREE:
		return
	if bit != "":
		var way := me.want_vel
		if reaction < 0.0 and look_at < INF and way.length() > 1.0 and way.angle_to(Steering.flat((g.receivers[target] as Player).position - me.position)) < BACK:
			reaction = g.time - look_at
		if g.ball.state != Ball.S.PASS or me.jump_t <= 0.0:
			momentum.apply(me, dt)
		return
	if reaction >= 0.0:
		return
	var w := me.want_vel
	if look_at < INF and w.length() > 1.0 and -w.z < w.length() * PEDAL:
		reaction = g.time - look_at
		me.strafing = false
		me.face_dir = Vector3.ZERO
		me.plant(w)
		return
	me.strafing = true
	g._strafer = me
	me.want_vel = w.limit_length(me.top_speed() * Player.STRAFE_SPEED)
	me.face_dir = Steering.flat(g.qb.position - me.position)


func after(g: DrillMatch, dt: float) -> void:
	var me := g.me
	if look_at == INF and bit != "":
		return
	if look_at == INF:
		_furthest = minf(_furthest, me.position.z)
		var w := me.want_vel
		_astray = _astray + dt if w.length() > 1.0 and -w.z < w.length() * PEDAL else 0.0
		if _astray > ASTRAY or absf(me.position.x - spot.x) > LANE or me.position.z > _furthest + 1.0:
			_gone(g)
		elif g.time > GIVE_UP:
			g.finish(DrillRep.loss(0, "NEVER GOT THERE", "Backpedal to the marked spot: he does not look at anybody until you are on it"))
		return
	var thrown := g.ball.state == Ball.S.PASS and g.ball.target != null
	if thrown or (reaction >= 0.0 and g.phase == FootballMatch.Phase.QB):
		# He may be there early, and go on through the spot to cut the ball
		# off: what counts is that he was there before it was.
		var away := FieldGeo.hdist(me.position, g.ball.land_point if thrown else (g.receivers[target] as Player).position)
		closest = away if closest < 0.0 else minf(closest, away)
	if g.pass_caught:
		g.finish(_result(g, "complete"))


## He is not going back any more. If there was a fake to go for, that is what
## he has done, and the quarterback turns to his man; if there was none, he has
## gone too early and it counts for nothing.
func _gone(g: DrillMatch) -> void:
	var l: int = Look.AHEAD
	for x: Array in looks:
		if int(x[1]) != Look.AHEAD and g.time - float(x[0]) < FOOLED:
			l = x[1]
	if l == Look.AHEAD:
		g.finish(_early("You broke before you got to the marked spot"))
		return
	bit = "a look-off: only his head turned" if l == Look.OFF else "a pump fake: his shoulders never turned"
	_fakes.clear()
	_turn_at = g.time + TURNS
	g.me.strafing = false
	g.me.face_dir = Vector3.ZERO


func _early(why: String) -> DrillRep:
	var r := DrillRep.loss(0, "TOO EARLY", why)
	r.early = true
	return r


func whistle(g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	return _result(g, how)


## The receiver he ran at, or -1: the one nearest to where he ended up, if he
## got anywhere near one.
func _went_to(g: DrillMatch) -> int:
	var best := -1
	var least := 6.0
	for i in ROLES.size():
		var away := FieldGeo.hdist(g.me.position, (g.receivers[i] as Player).start_pos)
		if away < least:
			least = away
			best = i
	return best


func _result(g: DrillMatch, how: String) -> DrillRep:
	if bit != "" and reaction < 0.0:
		return DrillRep.loss(0, "FOOLED", "That was %s. You never came back from it" % bit)
	if reaction < 0.0:
		return DrillRep.loss(0, "NEVER BROKE", "His shoulders turned the moment you got to the spot, and you did not go")
	var stats := {"reaction": reaction, "away": closest}
	if how in ["complete", "tackle", "td", "oob"]:
		# However good the break was, he caught it: going down in the same
		# instant does not change that.
		var gone := _went_to(g)
		if gone >= 0 and gone != target:
			return _wrong(stats)
		return DrillRep.loss(0, "HE CAUGHT IT", "You cut straight back and lost your speed: bring the stick round" if momentum.plants > 0 else "You were there: now play the ball as the ring closes" if closest >= 0.0 and closest <= IN_TIME else "Broke %.2f seconds after the look, and %.1f yards short" % [reaction, closest - IN_TIME], stats)
	var said := "Broke %.2f seconds after the look" % reaction
	var quick := clampf((0.75 - reaction) / 0.5, 0.0, 1.0)
	if bit != "":
		quick = 0.0              # it was won back, not won
		said = "You went for %s. You brought it round and kept your speed" % bit
		if momentum.plants > 0:
			said = "You cut straight back and lost your speed: bring the stick round"
	var played := how == "interception" or g.me.grab.result == "deflect" or g.me.timed_anim == "break_up"
	if how == "interception":
		return DrillRep.win(75.0 + 25.0 * quick, "INTERCEPTED", said, stats)
	if played:
		return DrillRep.win(70.0 + 25.0 * quick, "BROKEN UP", said, stats)
	if closest >= 0.0 and closest <= IN_TIME:
		return DrillRep.win(55.0 + 30.0 * quick, "THERE IN TIME", said, stats)
	var to := _went_to(g)
	if to >= 0 and to != target:
		return _wrong(stats)
	return DrillRep.loss(20.0 * clampf(1.0 - (closest - IN_TIME) / 5.0, 0.0, 1.0), "TOO LATE", "%s, and %.1f yards short" % [said, closest - IN_TIME], stats)


func _wrong(stats: Dictionary) -> DrillRep:
	return DrillRep.loss(0, "WRONG RECEIVER", "His shoulders turned to the %s one" % ["far left", "inside left", "inside right", "far right"][target], stats)


func averages() -> Array:
	return [["Look to break", "reaction", "%.2f s"], ["Closest to the receiver before the ball", "away", "%.1f yds"]]


func call_out(g: DrillMatch) -> String:
	return "BACK TO THE SPOT" if (look_at == INF and bit == "") or g.state == FootballMatch.State.PRE_SNAP else ""


## The spot, until he has got to it. After that only Rookie is told where the
## quarterback is looking.
func props(g: DrillMatch) -> Array[Dictionary]:
	if g.state == FootballMatch.State.PRE_SNAP or (g.state == FootballMatch.State.LIVE and look_at == INF and bit == ""):
		return [{"kind": "spot", "at": spot, "wide": LANE, "says": "BACKPEDAL TO HERE"}]
	if level == 0 and g.state == FootballMatch.State.LIVE and g.phase == FootballMatch.Phase.QB:
		return [{"kind": "ring", "at": (g.receivers[target] as Player).position, "wide": 1.3}]
	return []


## Low and close behind the quarterback: he is what there is to watch.
func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(0.0, 0.0, g.los_z - 2.0), "back": 13.5, "height": 5.6, "ahead": -8.0}
