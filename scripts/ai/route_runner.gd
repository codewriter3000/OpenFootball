class_name RouteRunner
extends Brain
## Runs a pass route, attacks the ball when targeted, and blocks downfield
## once a teammate has the ball past the line.

var points: Array[Vector3] = []
var idx := 0
var alt: Array[Vector3] = []  # the other ending of a route that depends on the defense
var read := ""               # and what makes him take it (see `_choose`)
var settle := false          # stop at the last point instead of running on
var settled := false
var settled_t := 0.0
var last_dir := Vector3(0, 0, -1)
var helper := Blocker.new()
var jam_t := 0.0             # seconds he is still held up by a jam at the line
var jam_side := 0.0          # and the way it is riding him: -1 left, 1 right

const READS := ["two_deep", "outside"]
## A defender this deep and this close to the middle is a safety playing deep,
## as far as a receiver reading the coverage can tell.
static var SAFETY_DEPTH := 8.5
static var SAFETY_WIDTH := 13.0
static var CUT_COST := 0.9   # yards lost in a 90 degree cut, for leading passes
## Route running: the rating at which a cut costs what it costs anybody, and how
## much of his speed each point above or below that is worth.
static var ROUTE_PAR := 85.0
static var ROUTE_STEP := 0.007
static var BLOCK_REACTION := 0.5  # seconds before a receiver turns into a blocker
static var TURN_TO_BALL := 0.5  # seconds before a pass arrives that a receiver who is not running squares up to it
static var IN_STRIDE := 0.45  # the share of his top speed above which he takes it on the run
static var JAM_PACE := 0.3   # the share of his top speed he makes with a defender's hands on him
static var JAM_RIDE := 0.8   # how far sideways a jam pushes him for each yard he gets upfield


func _init() -> void:
	helper.mode = Blocker.Mode.RUN


func cut_anim(_p: Player) -> String:
	return "cut"


## On his route it is his route running that counts; with the ball it is not.
func turn_skill(p: Player) -> float:
	return super(p) if p.has_ball else float(p.data.route_running)


func turn_loss(p: Player) -> float:
	if p.has_ball:
		return super(p)
	return clampf(Player.TURN_LOSS - (p.data.route_running - ROUTE_PAR) * ROUTE_STEP, 0.25, 0.65)


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	var ball := g.ball
	if read != "":
		_choose(p, g)

	# Ball in the air for me: go and get it.
	if ball.state == Ball.S.PASS and ball.target == p:
		var to := Steering.flat(ball.land_point - p.position)
		if to.length() < 0.2:
			p.want_vel = Vector3.ZERO
		else:
			p.want_vel = (to / maxf(ball.time_left(), 0.05)).limit_length(p.top_speed())
		# A man standing or slowing squares up to the ball. One on the run
		# keeps going the way he is going and turns his head and shoulders.
		# A man who has left his feet for it goes up facing it.
		if p.jump_t > 0.0 or (ball.time_left() < TURN_TO_BALL and p.vel.length() < p.top_speed() * IN_STRIDE):
			p.face_dir = Steering.flat(ball.position - p.position)
		return

	# A teammate is running with it: after a moment to see it, find someone to block.
	if g.block_for_runner() and g.carrier != p:
		if g.time > g.run_declared_at + BLOCK_REACTION:
			helper.tick(p, g, dt)
			return

	if jam_t > 0.0:
		# A defender has his hands on him: he fights through it, pushed off
		# the line he wanted, and picks his route up again from where it
		# leaves him.
		jam_t -= dt
		p.want_vel = (last_dir + Vector3(jam_side * JAM_RIDE, 0.0, 0.0)).normalized() * p.top_speed() * JAM_PACE
		return

	while idx < points.size() and FieldGeo.hdist(points[idx], p.position) < 0.7:
		idx += 1
	if idx < points.size():
		last_dir = Steering.flat(points[idx] - p.position).normalized()
		p.want_vel = last_dir * p.top_speed()
		return

	if not settled and not settle:
		# Keep running until the field runs out.
		var ahead := p.position + last_dir * 3.0
		if absf(ahead.x) > FC.HALF_WIDTH - 2.0 or ahead.z < -(FC.GOAL_Z + FC.END_DEPTH) + 2.0:
			settled = true
		else:
			p.want_vel = last_dir * p.top_speed()
			return
	settled = true
	settled_t += dt
	p.face_dir = Steering.flat(g.qb.position - p.position)
	p.want_vel = Vector3.ZERO
	if settled_t > 1.2:
		# Scramble drill: drift sideways away from the nearest defender.
		var near: Player = null
		var nd := 6.0
		for d: Player in g.defense:
			var dist := FieldGeo.hdist(d.position, p.position)
			if dist < nd:
				nd = dist
				near = d
		if near != null:
			var side := signf(p.position.x - near.position.x)
			if side == 0.0:
				side = 1.0
			if absf(p.position.x + side * 2.0) < FC.HALF_WIDTH - 2.0:
				p.want_vel = Vector3(side, 0, 0) * p.top_speed() * 0.35


## Makes up his mind between the two endings, once.
##   two_deep  as the ball is snapped: the other one if two men are deep
##   outside   at the break: the other one if the nearest defender is on the
##             side he was going to break to
func _choose(p: Player, g: FootballMatch) -> void:
	var other := false
	if read == "two_deep":
		var back := 0
		for d: Player in g.defense:
			if g.los_z - d.position.z >= SAFETY_DEPTH and absf(d.position.x - g.ball_x) <= SAFETY_WIDTH:
				back += 1
		other = back >= 2
	else:
		# The two are the same as far as the break, which is one short of the end.
		if idx < points.size() - 1:
			return
		var near: Player = null
		for d: Player in g.defense:
			if near == null or FieldGeo.hdist(d.position, p.position) < FieldGeo.hdist(near.position, p.position):
				near = d
		var out := signf(points[-1].x - p.position.x)
		other = near != null and (near.position.x - p.position.x) * out > 0.0
	if other:
		points = alt
	read = ""


## A defender has jammed him at the line: for `hold` seconds he is slowed and
## pushed toward `side`, and the jolt takes the speed he had off him.
func jam(p: Player, hold: float, side: float) -> void:
	jam_t = hold
	jam_side = side
	p.vel *= JAM_PACE


func predict(p: Player, t: float) -> Vector3:
	var pos := p.position
	var top := p.top_speed()
	# A jam costs him the ground he would have made while it lasts.
	t = maxf(t - jam_t * (1.0 - JAM_PACE), 0.0)
	# Distance he can cover: full speed, less what he loses getting up to
	# speed and what each cut still ahead of him costs.
	var sp := minf(p.vel.length(), top)
	var remaining := top * 0.98 * t - (top - sp) * (top - sp) / (2.0 * p.accel_rate())
	remaining = maxf(remaining, 0.0)
	var i := idx
	var dir := last_dir
	var cost := CUT_COST * turn_loss(p) / Player.TURN_LOSS + top * p.turn_delay()
	while i < points.size() and remaining > 0.0:
		var seg := Steering.flat(points[i] - pos)
		var d := seg.length()
		if d > 0.001:
			var nd := seg / d
			if i > idx:
				remaining -= cost * clampf(dir.angle_to(nd) / (PI * 0.5), 0.0, 1.5)
			dir = nd
		if d >= remaining:
			return pos + dir * maxf(remaining, 0.0)
		pos = points[i]
		remaining -= d
		i += 1
	if settle or settled:
		return pos
	return FieldGeo.clamp_to_field(pos + dir * maxf(remaining, 0.0), 2.0)
