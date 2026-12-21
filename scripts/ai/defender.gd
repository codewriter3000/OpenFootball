class_name DefenderBrain
extends Brain
## Every defender: pass rush, man coverage or zone coverage, plus the shared
## reactions (break on a thrown ball, come up against the run, pursue).

enum Kind { RUSH, MAN, ZONE }
## Pass-rush moves: through him, around him, over him, under him.
enum Rush { BULL, SPEED, SWIM, RIP }

const RUSH_NAMES := ["bull rush", "speed rush", "swim move", "rip move"]
## How hard each move drives a blocker back while he is tied up with him.
const DRIVE := {Rush.BULL: 1.35, Rush.SPEED: 0.9, Rush.SWIM: 0.85, Rush.RIP: 1.05}

## Yards beyond what he can cover before the ball lands that a deep zone
## defender still breaks from: if he cannot play the ball he is there to tackle.
const DEEP_BREAK := 8.0

var kind: int = Kind.RUSH
var man: Player = null
var landmark := Vector3.ZERO
var deep := false
var radius := 6.0
var max_depth := 0.0         # deep zone only: how far downfield he will go (0 = no limit)
var gap := 0                 # rush only: the gap he is responsible for (RushFront)
var tech := ""               # rush only: where he lines up on the line
var rush: int = Rush.BULL    # rush only: the move he is using
var countered := false       # he has already gone to a second move
var through := false         # he is past the line
var zone_empty := false      # short zone only: nobody is in it to cover
var contain_delay := 0.4     # seconds to see that the quarterback is loose

var read_delay := 0.4        # seconds to recognise a real run
var bite_until := -1.0       # play action: fooled until this time
var seen_vel := Vector3.ZERO
var air_t := 0.0
var breaking := false        # deep zone only: he has committed to this pass


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	var ball := g.ball
	var holder := ball.holder

	if p.engaged_with != null:
		# Fight through the block toward the ball.
		var tgt := g.protect_point()
		if kind == Kind.RUSH and gap != 0 and not g.is_run_context():
			tgt += _lane(p, g)
		p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()
		p.face_dir = p.want_vel
		return

	# 1. Ball in the air.
	if ball.state == Ball.S.PASS:
		air_t += dt
		var react := 0.10 + (99 - p.data.awareness) * 0.006
		if kind == Kind.RUSH:
			p.want_vel = Steering.arrive(p.position, ball.land_point, p.top_speed() * 0.7)
			return
		if air_t < react and kind == Kind.ZONE and CatchResolver.passes_near(p, ball):
			# He is looking right at a throw coming his way: he holds his
			# ground while he reads it, rather than run out of its path.
			p.want_vel = Vector3.ZERO
			p.face_dir = Steering.flat(ball.position - p.position)
			return
		if air_t >= react:
			# Get in front of it if he can; otherwise go where it is coming down.
			var cut := CatchResolver.cut_off(p, ball)
			if not cut.is_empty():
				breaking = kind == Kind.ZONE and deep
				p.want_vel = CatchResolver.cut_velocity(p, cut)
				p.face_dir = Steering.flat(ball.position - p.position)
				return
			var mine := kind == Kind.MAN and man == ball.target
			var reach := 3.0 + p.top_speed() * ball.time_left()
			var deep_zone := kind == Kind.ZONE and deep
			if deep_zone:
				reach += DEEP_BREAK
			if mine or breaking or FieldGeo.hdist(p.position, ball.land_point) < reach:
				breaking = deep_zone
				var to := Steering.flat(ball.land_point - p.position)
				p.want_vel = to.normalized() * p.top_speed() if to.length() > 0.3 else Vector3.ZERO
				return
	else:
		air_t = 0.0
		breaking = false

	# 2. Somebody is running with it.
	if holder != null and holder.is_offense and g.run_declared_at >= 0.0:
		var delay := 0.15 if g.run_declared_fast else read_delay
		if g.time >= g.run_declared_at + delay:
			_pursue(p, holder)
			return

	# 3. Play-action: step up as if it were a run.
	if g.time < bite_until and kind == Kind.RUSH:
		# He squeezes down the line after the back he thinks has it.
		var at := Vector3(lerpf(p.start_pos.x, g.ball_x, 0.5), 0.0, g.los_z + 0.5)
		p.want_vel = Steering.arrive(p.position, at, p.top_speed() * 0.7)
		return
	if g.time < bite_until:
		var up := Vector3(p.position.x * 0.8 + g.ball_x * 0.2, 0.0, g.los_z - 1.5)
		p.want_vel = Steering.arrive(p.position, up, p.top_speed() * 0.6)
		p.face_dir = Vector3(0, 0, 1)
		return

	# 4. The assignment.
	match kind:
		Kind.RUSH:
			_rush(p, g)
		Kind.MAN:
			_man(p, g, dt)
		Kind.ZONE:
			_zone(p, g)


## True for a short-zone defender with nobody in his zone: he is free to come
## up on a quarterback who has broken the pocket.
func can_contain() -> bool:
	return kind == Kind.ZONE and not deep and zone_empty


## The quarterback is loose and this man has nobody to cover: creep up to the
## line on his side of it and mirror him, so there is nowhere to run. The
## nearest man squares him up; the rest squeeze the space either side.
func _contain(p: Player, g: FootballMatch) -> void:
	var q := g.qb
	var spy := g.contain_spy == p
	var x := q.position.x + q.vel.x * 0.3
	if not spy:
		x = lerpf(landmark.x, q.position.x, 0.55)
	var tgt := FieldGeo.clamp_to_field(Vector3(x, 0.0, g.los_z - (1.5 if spy else 3.5)), 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * (0.8 if spy else 0.6), 3.0)
	p.face_dir = Steering.flat(q.position - p.position)


func _pursue(p: Player, tgt: Player) -> void:
	var pt := Steering.intercept(p.position, p.top_speed(), tgt.position, tgt.vel, 2.2)
	var to := Steering.flat(pt - p.position)
	if to.length() < 0.05:
		to = Steering.flat(tgt.position - p.position)
	p.want_vel = to.normalized() * p.top_speed()


## Through his gap first, then to the quarterback.
func _rush(p: Player, g: FootballMatch) -> void:
	var holder := g.ball.holder
	var tgt := g.qb.position
	if holder != null and holder.is_offense:
		tgt = holder.position
	if g.play.kind != "pass":
		# The line is coming at him, not setting back: he plays the run, with
		# a wider first step from the edge.
		if g.time < 0.45 and tech != "" and absi(gap) >= RushFront.EDGE_GAP:
			tgt = Vector3(p.start_pos.x + signf(gap) * 1.6, 0.0, g.los_z + 3.0)
		p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()
		return
	var top := p.top_speed() * (0.45 if p.chipped_t > 0.0 else 1.0)
	if p.position.z > g.los_z + 0.6:
		through = true
	if gap != 0 and not through and not g.qb_scrambling():
		var gate := Vector3(g.ball_x + RushFront.gap_x(gap), 0.0, g.los_z + 1.2)
		if absi(gap) >= RushFront.EDGE_GAP:
			gate.x += signf(gap) * 0.8       # around the corner, not into the tackle
			gate.z += 0.8
		p.want_vel = Steering.flat(gate - p.position).normalized() * top
		return
	p.want_vel = Steering.flat(tgt + _lane(p, g) - p.position).normalized() * top


## Which shoulder of the quarterback he is aiming at. An edge rusher keeps
## outside him so he cannot get round the corner; a bull rush goes straight
## through the middle.
func _lane(p: Player, g: FootballMatch) -> Vector3:
	if g.qb_scrambling() or FieldGeo.hdist(p.position, g.qb.position) < 2.5:
		return Vector3.ZERO
	var off := 0.0
	if absi(gap) >= RushFront.EDGE_GAP:
		off = 0.9
	elif rush != Rush.BULL:
		off = 0.4
	return Vector3(signf(gap) * off, 0.0, 0.0)


## His rating for a move.
static func rush_skill(p: Player, move: int) -> float:
	var d := p.data
	match move:
		Rush.BULL:
			return d.strength
		Rush.SPEED:
			return (d.speed + d.accel) * 0.5
		Rush.SWIM:
			return (d.agility + d.pass_rush) * 0.5
	return (d.strength + d.pass_rush) * 0.5


## Picks the move he starts with: what he is good at, given where he lines up.
func choose_rush(p: Player, rng: RandomNumberGenerator) -> void:
	var edge := absi(gap) >= RushFront.EDGE_GAP
	var best := -INF
	for move: int in [Rush.BULL, Rush.SPEED, Rush.SWIM, Rush.RIP]:
		var s := rush_skill(p, move) + rng.randf() * 18.0
		if move == Rush.SPEED:
			s += 4.0 if edge else -25.0
		elif move == Rush.BULL and edge:
			s -= 6.0
		elif move == Rush.SWIM and tech in ["1", "3", "5", "9"]:
			s += 4.0             # he already has a shoulder to get over
		if s > best:
			best = s
			rush = move


## His move has stalled: the one that suits this blocker best of the others.
func counter(p: Player, blocker: Player) -> void:
	countered = true
	var was := rush
	var best := INF
	for move: int in [Rush.BULL, Rush.SPEED, Rush.SWIM, Rush.RIP]:
		if move == was or (move == Rush.SPEED and absi(gap) < RushFront.EDGE_GAP):
			continue
		var f := BlockSystem.move_factor(blocker, p, move)
		if f < best:
			best = f
			rush = move


func _man(p: Player, g: FootballMatch, dt: float) -> void:
	var r := man
	if r == null:
		_zone(p, g)
		return
	# The defender reads his man's movement with a lag; cuts create separation.
	var lag := 0.10 + (99 - p.data.coverage) * 0.007
	seen_vel = seen_vel.lerp(r.vel, clampf(dt / lag, 0.0, 1.0))
	var pred := r.position + seen_vel * 0.3
	var inside := signf(g.ball_x - r.position.x) * 0.5
	var desired := pred + Vector3(inside, 0.0, -1.0)
	if r.position.z > g.los_z - 0.5:
		# He has not released yet: wait on the defensive side of the line.
		desired.z = minf(desired.z, g.los_z - 3.0)
	desired = FieldGeo.clamp_to_field(desired, 0.5)
	if p.position.z < pred.z - 2.2:
		# Still have a cushion: mirror him and give ground.
		var dx := desired.x - p.position.x
		var closing := maxf(0.0, -seen_vel.z)
		var top := p.top_speed()
		p.want_vel = Vector3(clampf(dx * 4.0, -top, top), 0.0, -closing * 0.55)
		p.face_dir = Vector3(0, 0, 1)
	else:
		p.want_vel = Steering.arrive(p.position, desired, p.top_speed(), 5.0)


func _zone(p: Player, g: FootballMatch) -> void:
	var tgt := landmark
	if deep:
		# Stay deeper than the deepest threat in this part of the field.
		var deepest: Player = null
		for r: Player in g.eligible:
			if absf(r.position.x - landmark.x) > radius:
				continue
			if r.position.z > g.los_z - 5.0:
				continue
			if deepest == null or r.position.z < deepest.position.z:
				deepest = r
		if deepest != null:
			var lim := radius * 0.5
			tgt.x = clampf(lerpf(landmark.x, deepest.position.x, 0.5), landmark.x - lim, landmark.x + lim)
			tgt.z = minf(landmark.z, deepest.position.z + deepest.vel.z * 0.3 - 3.0)
			if max_depth > 0.0:
				# He carries him so far and hands him on to the safeties.
				tgt.z = maxf(tgt.z, g.los_z - max_depth)
	else:
		# Sit underneath whichever route is heading into this zone, without
		# being dragged out of it by a receiver who is only passing through.
		var best: Player = null
		var bd := radius
		for r: Player in g.eligible:
			if r.position.z > g.los_z - 0.5:
				continue
			var d := FieldGeo.hdist(r.position + r.vel * 0.5, landmark)
			if d < bd:
				bd = d
				best = r
		zone_empty = best == null
		if best != null:
			var to_qb := Steering.flat(g.qb.position - best.position).normalized()
			var cover := best.position + best.vel * 0.3 + to_qb * 1.4
			var off := Steering.flat(cover - landmark)
			tgt = landmark + (off * 0.9).limit_length(radius * 0.75)
		elif g.qb_scrambling() and g.time >= g.scramble_t + contain_delay:
			_contain(p, g)
			return
	tgt = FieldGeo.clamp_to_field(tgt, 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * 0.93, 3.0)
	p.face_dir = Steering.flat(g.qb.position - p.position)
