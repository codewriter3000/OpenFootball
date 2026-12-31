class_name ReturnBlocks
extends RefCounted
## Blocking on a kick, from the moment it is in the air: the receiving team
## holds up the men running down under it. BlockSystem does the same for an
## offense at the line; here everybody is running, so a block is shorter, and
## the man being blocked is the one with somewhere to go.

static var ENGAGE := 1.1
static var BREAK := 2.4
static var HOLD := 2.0           # seconds an even match lasts,
static var KICKOFF_HOLD := 1.35  # and this many times as long on a kickoff, where he has seen him coming all the way
static var HOLD_STEP := 0.018    # and more or less for each point between them
static var BY := 0.1             # how often a man running down is past before he can be touched
static var SLOWED := 1.6         # yards a second he makes while he is held


static func update(g: FootballMatch, dt: float) -> void:
	for b: Player in g.defense:
		var wall := b.brain as KickBrains.Wall
		if wall == null or b.act != Player.Act.FREE:
			continue
		var c := b.engaged_with
		if c == null:
			c = wall.target
			if c == null or b.block_cd > 0.0 or c.act != Player.Act.FREE or c.engaged_with != null:
				continue
			if FieldGeo.hdist(b.position, c.position) > ENGAGE:
				continue
			if g.rng.randf() < BY:
				b.block_cd = 0.9
				continue
			b.engaged_with = c
			c.engaged_with = b
			hang_on(g, b)
		if c.act != Player.Act.FREE or FieldGeo.hdist(b.position, c.position) > BREAK:
			b.release_block()
			b.block_cd = 0.5
			continue
		c.shed_prog += dt / maxf(c.shed_time, 0.1)
		if c.shed_prog >= 1.0:
			b.release_block()
			b.block_cd = 1.2
			b.stun(0.25)
			continue
		c.want_vel = c.want_vel.limit_length(SLOWED)
		# He stays in front of him, between him and the ball.
		var to := g.ball.position if g.carrier == null else g.carrier.position
		var hold := c.position + Steering.flat(to - c.position).normalized() * 0.85
		b.want_vel = ((hold - b.position) * 9.0).limit_length(b.top_speed())
		b.face_dir = Steering.flat(c.position - b.position)


## The man `b` has hold of is his for as long as this comes out at.
static func hang_on(g: FootballMatch, b: Player) -> void:
	var c := b.engaged_with
	if b.helper != null:
		b.helper.release_block()
	c.shed_prog = 0.0
	c.shed_time = (KICKOFF_HOLD if g.drive.is_kickoff else 1.0) * clampf(HOLD + (b.data.strength + b.data.agility - c.data.block_shed - c.data.agility) * 0.5 * HOLD_STEP, 0.6, 3.0) * g.rng.randf_range(0.6, 1.5)


## Everybody lets go of everybody.
static func clear(g: FootballMatch) -> void:
	for p: Player in g.players:
		p.release_block()
		p.block_target = null
