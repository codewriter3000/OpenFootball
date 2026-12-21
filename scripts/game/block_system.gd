class_name BlockSystem
extends RefCounted
## Blocking rules: who picks up whom on a run, when a block is engaged, the
## push contest while it lasts, and when the defender sheds it. Who has whom on
## a pass is up to PassProtection.

const ENGAGE_DIST := 1.15
const BREAK_DIST := 2.3
const PASS_HOLD := 2.0           # seconds an even match lasts on a pass, and how
const PASS_DRIVE := 1.3          # fast the rusher walks his blocker back meanwhile
const CLEAN_WIN := 0.16           # how often a rusher simply beats his man at once
const STALLED := 0.5             # this far through a block a rusher changes his move


## Run plays: hand each run blocker a defender at the snap. Blockers nearest
## the point of attack choose first.
static func assign_run(g: FootballMatch) -> void:
	var blockers: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b != null and b.mode == Blocker.Mode.RUN:
			blockers.append(o)
	blockers.sort_custom(func(a: Player, b: Player) -> bool:
		return absf(a.position.x - g.ball_x - g.run_aim_x) < absf(b.position.x - g.ball_x - g.run_aim_x))
	var taken := {}
	for o: Player in blockers:
		var best: Player = null
		var bd := 9.0
		for d: Player in g.defense:
			if taken.has(d) or d.position.z < g.los_z - 7.0:
				continue
			var dist := FieldGeo.hdist(o.position, d.position)
			if dist < bd:
				bd = dist
				best = d
		if best != null:
			taken[best] = true
			o.block_target = best


static func update(g: FootballMatch, dt: float) -> void:
	if g.returning:
		return
	var run_ctx := g.is_run_context()
	if not run_ctx:
		g.pass_assign_t -= dt
		if g.pass_assign_t <= 0.0:
			g.pass_assign_t = 0.2
			g.protection.update(g)

	# New engagements.
	for o: Player in g.offense:
		var d := o.block_target
		if d == null or o.engaged_with != null or o.act != Player.Act.FREE or o.block_cd > 0.0:
			continue
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if FieldGeo.hdist(o.position, d.position) < ENGAGE_DIST:
			_engage(o, d, run_ctx, g)

	# Ongoing contests.
	var carrier := g.carrier
	for d: Player in g.defense:
		var b := d.engaged_with
		if b == null:
			continue
		if b.act != Player.Act.FREE or d.act != Player.Act.FREE or FieldGeo.hdist(b.position, d.position) > BREAK_DIST:
			d.release_block()
			continue
		if d.eng_run != run_ctx:
			d.eng_run = run_ctx
			d.shed_time = _roll_shed(b, d, run_ctx, g)
		var rate := 1.0
		if run_ctx:
			var adv := b.data.run_block - shed_skill(d)
			d.eng_speed = clampf(1.2 - adv * 0.03, 0.3, 2.5)
			var aim_x := g.ball_x + g.run_aim_x
			if carrier != null:
				aim_x = carrier.position.x
				var dc := FieldGeo.hdist(d.position, carrier.position)
				if dc < 2.5:
					rate = 2.0
				if carrier.position.z < d.position.z - 3.0:
					rate = 4.0      # the ball is already past him
			var side := signf(d.position.x - aim_x)
			if side == 0.0:
				side = 1.0
			d.eng_push = Vector3(side * 0.6, 0.0, -0.8).normalized() * clampf(0.9 + adv * 0.04, 0.0, 2.0)
		else:
			var adv := b.data.pass_block - d.data.pass_rush
			d.eng_speed = clampf(PASS_DRIVE - adv * 0.035, 0.25, 2.6)
			d.eng_push = Vector3.ZERO
			var db := d.brain as DefenderBrain
			if db != null and db.kind == DefenderBrain.Kind.RUSH:
				d.eng_speed *= DefenderBrain.DRIVE[db.rush]
				if d.shed_prog > STALLED and not db.countered:
					# The first move has not worked: try another.
					var was := move_factor(b, d, db.rush)
					db.counter(d, b)
					d.shed_time *= move_factor(b, d, db.rush) / was
		d.shed_prog += dt * rate / d.shed_time
		if d.shed_prog >= 1.0:
			_shed(d, b)


## How well a defender gets off a run block: power for linemen, tackling
## technique for everyone else, whichever is better.
static func shed_skill(d: Player) -> float:
	return maxf(d.data.tackle, (d.data.strength + d.data.pass_rush) * 0.5)


static func _engage(o: Player, d: Player, run_ctx: bool, g: FootballMatch) -> void:
	o.engaged_with = d
	d.engaged_with = o
	d.eng_run = run_ctx
	d.shed_prog = 0.0
	d.shed_time = _roll_shed(o, d, run_ctx, g)
	d.eng_push = Vector3.ZERO


static func _roll_shed(o: Player, d: Player, run_ctx: bool, g: FootballMatch) -> float:
	var rng := g.rng
	if run_ctx:
		var adv := o.data.run_block - shed_skill(d)
		return clampf(2.8 + adv * 0.05, 0.7, 5.0) * rng.randf_range(0.55, 1.5)
	var padv := o.data.pass_block - d.data.pass_rush
	var t := clampf(PASS_HOLD + padv * 0.06, 1.0, 6.0) * rng.randf_range(0.5, 1.5)
	if rng.randf() < CLEAN_WIN:
		t *= 0.35            # beaten off the ball
	var db := d.brain as DefenderBrain
	if db != null and db.kind == DefenderBrain.Kind.RUSH:
		t *= move_factor(o, d, db.rush)
	if d.chipped_t > 0.0:
		t *= 1.3
	return t * leverage(o, d, g) * g.protection.grip(o, d, g)


## How square the blocker is between his man and the quarterback, as a factor
## on how long he can hold him.
static func leverage(o: Player, d: Player, g: FootballMatch) -> float:
	var way := Steering.flat(g.qb.position - d.position).normalized()
	var at := Steering.flat(o.position - d.position).normalized()
	return lerpf(0.65, 1.1, clampf((way.dot(at) + 0.1) / 0.9, 0.0, 1.0))


## How a pass-rush move does against this blocker: below 1 he gets off sooner.
static func move_factor(o: Player, d: Player, move: int) -> float:
	var r := DefenderBrain.rush_skill(d, move)
	var b := 0.0
	match move:
		DefenderBrain.Rush.BULL:
			b = o.data.strength
		DefenderBrain.Rush.SPEED:
			b = o.data.agility + 20.0
		DefenderBrain.Rush.SWIM:
			b = (o.data.agility + o.data.pass_block) * 0.5 + 8.0
		_:
			b = (o.data.strength + o.data.pass_block) * 0.5
	return clampf(1.0 - (r - b) * 0.012, 0.7, 1.3)


static func _shed(d: Player, b: Player) -> void:
	d.release_block()
	b.block_target = null
	b.block_cd = 1.5
	b.stun(0.45)
