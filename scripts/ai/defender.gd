class_name DefenderBrain
extends Brain
## Every defender: pass rush, man coverage or zone coverage, plus the shared
## reactions (break on a thrown ball, come up against the run, pursue).

enum Kind { RUSH, MAN, ZONE }

var kind: int = Kind.RUSH
var man: Player = null
var landmark := Vector3.ZERO
var deep := false
var radius := 6.0
var rush_side := 0.0

var read_delay := 0.4        # seconds to recognise a real run
var bite_until := -1.0       # play action: fooled until this time
var seen_vel := Vector3.ZERO
var air_t := 0.0


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	var ball := g.ball
	var holder := ball.holder

	if p.engaged_with != null:
		# Fight through the block toward the ball.
		var tgt := g.protect_point()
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
		if air_t >= react:
			var mine := kind == Kind.MAN and man == ball.target
			var reach := 3.0 + p.top_speed() * ball.time_left()
			if mine or FieldGeo.hdist(p.position, ball.land_point) < reach:
				var to := Steering.flat(ball.land_point - p.position)
				p.want_vel = to.normalized() * p.top_speed() if to.length() > 0.3 else Vector3.ZERO
				return
	else:
		air_t = 0.0

	# 2. Somebody is running with it.
	if holder != null and holder.is_offense and g.run_declared_at >= 0.0:
		var delay := 0.15 if g.run_declared_fast else read_delay
		if g.time >= g.run_declared_at + delay:
			_pursue(p, holder)
			return

	# 3. Play-action: step up as if it were a run.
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


func _pursue(p: Player, tgt: Player) -> void:
	var pt := Steering.intercept(p.position, p.top_speed(), tgt.position, tgt.vel, 2.2)
	var to := Steering.flat(pt - p.position)
	if to.length() < 0.05:
		to = Steering.flat(tgt.position - p.position)
	p.want_vel = to.normalized() * p.top_speed()


func _rush(p: Player, g: FootballMatch) -> void:
	var holder := g.ball.holder
	var tgt := g.qb.position
	if holder != null and holder.is_offense:
		tgt = holder.position
	if g.time < 0.45 and rush_side != 0.0:
		# Edge rushers take a wider first step.
		tgt = Vector3(p.start_pos.x + rush_side * 1.6, 0.0, g.los_z + 3.0)
	p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()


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
		if best != null:
			var to_qb := Steering.flat(g.qb.position - best.position).normalized()
			var cover := best.position + best.vel * 0.3 + to_qb * 1.4
			var off := Steering.flat(cover - landmark)
			tgt = landmark + (off * 0.9).limit_length(radius * 0.75)
	tgt = FieldGeo.clamp_to_field(tgt, 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * 0.93, 3.0)
	p.face_dir = Steering.flat(g.qb.position - p.position)
