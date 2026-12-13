class_name BlockSystem
extends RefCounted
## Blocking rules: who picks up whom, when a block is engaged, the push
## contest while it lasts, and when the defender sheds it.

const ENGAGE_DIST := 1.15
const BREAK_DIST := 2.3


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


## Pass plays: the most dangerous free rushers each get the nearest free blocker.
static func assign_pass(g: FootballMatch) -> void:
	var blockers: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b == null or b.mode != Blocker.Mode.PASS:
			continue
		if o.act != Player.Act.FREE or o.engaged_with != null or o.block_cd > 0.0:
			continue
		o.block_target = null
		blockers.append(o)
	if blockers.is_empty():
		return
	var rushers: Array[Player] = []
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN or d.engaged_with != null:
			continue
		var db := d.brain as DefenderBrain
		var rushing := db != null and db.kind == DefenderBrain.Kind.RUSH
		if rushing or d.position.z > g.los_z - 0.3:
			rushers.append(d)
	var qb_pos := g.qb.position
	rushers.sort_custom(func(a: Player, b: Player) -> bool:
		return FieldGeo.hdist(a.position, qb_pos) < FieldGeo.hdist(b.position, qb_pos))
	for d: Player in rushers:
		var best := -1
		var bd := 8.0
		for i in blockers.size():
			var dist := FieldGeo.hdist(blockers[i].position, d.position)
			if dist < bd:
				bd = dist
				best = i
		if best >= 0:
			blockers[best].block_target = d
			blockers.remove_at(best)
			if blockers.is_empty():
				return


static func update(g: FootballMatch, dt: float) -> void:
	if g.returning:
		return
	var run_ctx := g.is_run_context()
	if not run_ctx:
		g.pass_assign_t -= dt
		if g.pass_assign_t <= 0.0:
			g.pass_assign_t = 0.2
			assign_pass(g)

	# New engagements.
	for o: Player in g.offense:
		var d := o.block_target
		if d == null or o.engaged_with != null or o.act != Player.Act.FREE or o.block_cd > 0.0:
			continue
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if FieldGeo.hdist(o.position, d.position) < ENGAGE_DIST:
			_engage(o, d, run_ctx, g.rng)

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
			d.shed_time = _roll_shed(b, d, run_ctx, g.rng)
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
			d.eng_speed = clampf(1.1 - adv * 0.035, 0.25, 2.6)
			d.eng_push = Vector3.ZERO
		d.shed_prog += dt * rate / d.shed_time
		if d.shed_prog >= 1.0:
			_shed(d, b)


## How well a defender gets off a run block: power for linemen, tackling
## technique for everyone else, whichever is better.
static func shed_skill(d: Player) -> float:
	return maxf(d.data.tackle, (d.data.strength + d.data.pass_rush) * 0.5)


static func _engage(o: Player, d: Player, run_ctx: bool, rng: RandomNumberGenerator) -> void:
	o.engaged_with = d
	d.engaged_with = o
	d.eng_run = run_ctx
	d.shed_prog = 0.0
	d.shed_time = _roll_shed(o, d, run_ctx, rng)
	d.eng_push = Vector3.ZERO


static func _roll_shed(o: Player, d: Player, run_ctx: bool, rng: RandomNumberGenerator) -> float:
	if run_ctx:
		var adv := o.data.run_block - shed_skill(d)
		return clampf(2.8 + adv * 0.05, 0.7, 5.0) * rng.randf_range(0.55, 1.5)
	var padv := o.data.pass_block - d.data.pass_rush
	return clampf(2.8 + padv * 0.07, 1.2, 7.0) * rng.randf_range(0.55, 1.5)


static func _shed(d: Player, b: Player) -> void:
	d.release_block()
	b.block_target = null
	b.block_cd = 1.5
	b.stun(0.45)
