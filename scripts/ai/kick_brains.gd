class_name KickBrains
extends RefCounted
## What everybody does once a kick is in the air. The kicking side runs down
## under it in lanes and closes on the ball; the receiving side drops back,
## turns and blocks for the man who has it; and a ball on the ground that
## either side may have is fallen on.


## Down the field after a kick, in his own lane, until he is near enough to go
## for the ball.
class Cover extends Brain:
	const LANE_UNTIL := 15.0     # yards from the ball at which he leaves his lane
	const ROOM := 1.9            # he may not touch a man who is waiting to catch it

	var lane := 0.0              # where he runs, in yards across the field
	var wait := 0.0              # seconds before he sets off
	var last := false            # the kicker, who hangs back in case it gets past everybody
	var look := 0.0
	var aim := Vector3.ZERO

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		p.face_dir = Vector3.ZERO
		var k := g.kicking
		var top := p.top_speed()
		wait -= dt
		if wait > 0.0:
			p.want_vel = Vector3.ZERO
			return
		if g.returning and g.carrier != null:
			var c := g.carrier
			look -= dt
			if last and c.position.z < p.position.z - 12.0:
				p.want_vel = Steering.arrive(p.position, Vector3(c.position.x * 0.8, 0.0, p.position.z), top * 0.7)
				p.face_dir = Vector3(0, 0, -1)
				return
			var far := FieldGeo.hdist(p.position, c.position)
			if look <= 0.0 or far < 4.0:
				look = 0.1 + (99 - p.data.pursuit) * 0.003
				aim = Steering.intercept(p.position, top, c.position, c.vel, 2.0)
				if far > LANE_UNTIL:
					# Still in his lane: down it, squeezing toward the ball.
					aim.x = lerpf(lane, aim.x, clampf(1.0 - (far - LANE_UNTIL) / 22.0, 0.15, 1.0))
				elif absf(lane) > 14.0 and signf(lane) * (p.position.x - c.position.x) > 0.0 and far > 5.0:
					aim.x += signf(lane) * 2.0        # the outside man keeps him inside
			var to := Steering.flat(aim - p.position)
			if to.length() < 0.3:
				to = Steering.flat(c.position - p.position)
			p.want_vel = to.normalized() * top
			return
		var land := g.ball.land_point if g.ball.landed == 0 else g.ball.position
		var off := Steering.flat(land - p.position)
		var goal := Vector3(lane, 0.0, land.z)
		if last:
			goal.z = maxf(land.z + 22.0, g.los_z - 14.0)
		if off.length() < LANE_UNTIL and not last:
			goal = land
		if g.ball.landed > 0:
			goal = g.ball.position + g.ball.vel * clampf(off.length() / top, 0.0, 0.6)
			if k.is_punt() and goal.z < -FC.GOAL_Z + 0.6:
				goal.z = -FC.GOAL_Z + 0.6        # he gets between it and the goal line
		elif k.catcher != null and FieldGeo.hdist(p.position, k.catcher.position) < ROOM + 0.8:
			var away := Steering.flat(p.position - k.catcher.position).normalized()
			goal = k.catcher.position + away * ROOM
			p.want_vel = Steering.arrive(p.position, goal, top * 0.6)
			p.face_dir = Steering.flat(k.catcher.position - p.position)
			return
		elif off.length() < ROOM + 1.0:
			p.want_vel = Vector3.ZERO
			return
		p.want_vel = Steering.arrive(p.position, FieldGeo.clamp_to_field(goal, 0.6), top, 8.0)


## Back under the kick.
class Under extends Brain:
	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		var top := p.top_speed()
		p.face_dir = Vector3(0, 0, 1)
		var ball := g.ball
		if ball.state != Ball.S.KICK or (g.kicking.lets_it_go and g.kicking.stage == KickPlay.Stage.AWAY):
			# He wants no part of it: well out of the way.
			var away := Steering.flat(p.position - ball.land_point)
			p.want_vel = away.normalized() * top * 0.6 if away.length() < 7.0 else Vector3.ZERO
			return
		var at := ball.falls_at(1.3)
		var to: Vector3 = at["at"]
		if ball.landed > 0:
			to = ball.position + ball.vel * 0.25
		var gap := FieldGeo.hdist(p.position, to)
		if gap > 6.0:
			p.face_dir = Vector3.ZERO
		p.want_vel = Steering.arrive(p.position, to, top, 7.0)


## In front of the return: back to where the wall is to be, then the nearest
## man who could get to the ball.
class Wall extends Brain:
	var target: Player = null
	var jams := false            # he has a man to hold up before the ball is even kicked
	var spot := Vector3.ZERO     # where he sets up before he looks for anybody
	var look := 0.0

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		p.face_dir = Vector3.ZERO
		if p.engaged_with != null:
			return
		look -= dt
		var home := g.carrier.position if g.carrier != null and g.returning else g.ball.land_point
		if jams and target != null and g.kicking.stage == KickPlay.Stage.HELD:
			home = target.position + Vector3(0, 0, -8.0)
		elif look <= 0.0:
			look = 0.2
			target = _pick(p, g, home)
		var top := p.top_speed()
		if target != null:
			# In his way rather than at him.
			var to := Steering.flat(home - target.position).normalized()
			var meet := target.position + target.vel * 0.25 + to * 1.0
			p.want_vel = Steering.flat(meet - p.position).normalized() * top
			return
		var goal := spot if g.carrier == null else home + Vector3(clampf(p.position.x - home.x, -6.0, 6.0), 0.0, 8.0)
		p.want_vel = Steering.arrive(p.position, FieldGeo.clamp_to_field(goal, 1.0), top, 5.0)
		if g.carrier == null and FieldGeo.hdist(p.position, goal) < 3.0:
			p.face_dir = Vector3(0, 0, 1)

	func _pick(p: Player, g: FootballMatch, home: Vector3) -> Player:
		var best: Player = null
		var least := 15.0
		for o: Player in g.offense:
			if o.act != Player.Act.FREE or (o.engaged_with != null and o.engaged_with != p):
				continue
			if o.position.z < home.z - 2.0:
				continue         # already past the ball
			var gap := FieldGeo.hdist(o.position, p.position)
			var danger := FieldGeo.hdist(o.position, home)
			var score := gap + danger * 0.12
			for other: Player in g.defense:
				var w := other.brain as Wall
				if other != p and w != null and w.target == o:
					score += 6.0         # somebody has him already
			if score < least:
				least = score
				best = o
		return best


## To a ball anybody may have.
class Loose extends Brain:
	var wait := 0.0              # seconds before he sees what it is

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		p.face_dir = Vector3.ZERO
		wait -= dt
		if wait > 0.0:
			p.want_vel = Vector3(0, 0, -1) * p.top_speed() * 0.7
			return
		var to := g.ball.position + Steering.flat(g.ball.vel) * 0.2
		if g.kicking != null and g.kicking.stage == KickPlay.Stage.AWAY and g.ball.landed == 0:
			to = g.ball.land_point
		p.want_vel = Steering.flat(to - p.position).normalized() * p.top_speed()


## The kicker at a kickoff: up to the ball, and through it.
class RunUp extends Brain:
	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		p.face_dir = Vector3.ZERO
		p.want_vel = Steering.flat(g.kicking.spot() + Vector3(-0.25, 0, 0.3) - p.position).normalized() * p.top_speed() * 0.85
