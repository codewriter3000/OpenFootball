class_name BlockSystem
extends RefCounted
## Blocking rules: who picks up whom on a run, when a block is engaged, the
## push contest while it lasts, and when the defender sheds it. Who has whom on
## a pass is up to PassProtection.

static var ENGAGE_DIST := 1.15
static var BREAK_DIST := 2.3
static var PASS_HOLD := 2.0      # seconds an even match lasts on a pass, and how
static var PASS_DRIVE := 1.3     # fast the rusher walks his blocker back meanwhile
static var CLEAN_WIN := 0.16      # how often a rusher simply beats his man at once
static var KICK_LEAST := 0.55     # in front of a kick a block lasts this much of that,
static var KICK_MOST := 2.6      # up to this much,
static var PUNT_HOLD := 0.6      # and less in front of a punter, with more room to get round in
static var JOIN_DIST := 1.5      # a double team: how close the second man has to be
static var DOUBLE_HELP := 16.0   # and what an ordinary one is worth, in rating points
static var SLIP := 0.10          # how often an even match gets by a lineman who comes to him
static var OVER_TOP := 0.2       # and more often when everybody can see it is going wide
static var RPO_HOLD := 0.9       # linemen who may not go downfield cannot stay on a man as long
static var CUT_DOWN := 1.3       # seconds on the ground after a cut block
static var STALLED := 0.5        # this far through a block a rusher changes his move
static var SHED_SKILL := 0.7     # how much of getting off a block is the knack of it; the rest is strength
static var WEAK_TO_MOVE := 0.012  # how much less a blocker holds for each point a move finds him short
static var MEET_SPEED := 4.0     # yards a second a man off the ball closes at to rock a blocker back,
static var HIT_STUN := 0.008     # seconds the blocker is rocked for each point of hitting over his strength,
static var HIT_STUN_MIN := 0.05  # the least that is worth the name,
static var HIT_STUN_MAX := 0.3   # and the most
static var RUN_HOLD := 2.8       # seconds an even match lasts on a run when a lineman or a back has him,
static var SPACE_HOLD := 1.0     # when the man he has is off the line, with room to work in,
static var SPACE_STEP := 0.03    # (and what each rating point between them adds to that)
static var STALK_HOLD := 0.9     # and when it is a receiver out wide, who only has to get in the way
static var STALK_STEP := 0.03    # (and what each rating point between the two is worth to him)
static var DOUBLED := 0.35       # how fast a man with two blockers on him gets off, next to one with a single blocker
## Leverage: which side of his blocker a defender is on. This far to one side
## of the blocker's middle he has that side outright. A man on the side his
## fit wants gets off the block quicker, by up to LEV_QUICK; one walled off
## from it slower, down to LEV_SLOW.
static var LEV_FULL := 0.6
static var LEV_SLOW := 0.6
static var LEV_QUICK := 1.3
## A defender has the ball's side of a block when his blocker is not between
## the two of them: the way to the blocker and the way to the ball are at
## least this far apart (the cosine of the angle between them).
static var BALL_SIDE := 0.5
static var NEAR_BALL := 2.5      # with the ball this close on his side of the block he gets off it
static var NEAR_RATE := 2.0      # this many times faster,
static var BALL_PAST := 3.0      # and with it this far by him
static var PAST_RATE := 4.0      # this many
static var LOST_PUSH := 0.35     # how much a blocker who has lost the ball's side can still turn his man away from it
## A double team. What the man in the middle of it has to hold his ground
## with is mostly strength, and the rest the knack of playing a block; while
## he digs in and does nothing else the two of them move him only this share
## as far. When he gets off it the second blocker is this long finding
## anybody else.
static var ANCHOR_STRENGTH := 0.6
static var ANCHOR_HOLD := 0.6
static var HELPER_CD := 0.8
## A blocker who has come round from along the line (a pulling guard, a
## trapper, a back kicking out) and is met by a man who saw him coming: he is
## stood up for this long, and longer for each point the defender hits harder
## than the blocker is strong. One who was not seen gets his block as he likes.
## A man on the line coming down inside this fast (yards a second) when the
## blocker gets to him is spilling it.
static var MEET_DOWN := 4.2
static var MEET_STUN := 0.1
static var MEET_STEP := 0.004


## Run plays: hand each run blocker a defender at the snap. Blockers nearest
## the point of attack choose first.
static func assign_run(g: FootballMatch) -> void:
	var blockers: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b != null and b.mode == Blocker.Mode.RUN and b.job.is_empty():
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
		if d.act != Player.Act.FREE:
			continue
		var ob := o.brain as Blocker
		if d.engaged_with != null:
			if ob != null and ob.joins and d.helper == null and FieldGeo.hdist(o.position, d.position) < JOIN_DIST:
				o.engaged_with = d
				d.helper = o
			continue
		if FieldGeo.hdist(o.position, d.position) < ENGAGE_DIST:
			if ob != null and ob.low:
				_cut(o, d, g)
			elif ob != null and not ob.job.is_empty() and can_slip(d) and g.rng.randf() < slip_chance(o, d) + (OVER_TOP if g.keys.now().flow_shape == RunKeys.Flow.FAST else 0.0):
				# He gets by before the blocker can put his hands on him.
				o.block_cd = 1.2
				o.stun(0.2)
				g._note("%s slips %s" % [d.role, o.role])
			elif run_ctx and not o.rocked and _meet_puller(o, d, g):
				pass        # stood up: he gets his hands on him when he has his feet again
			elif jolt(o, d) > 0.0:
				# A hitter coming downhill meets him first: the blocker is on his
				# heels for a moment before he can get his hands on anybody.
				o.rocked = true
				o.stun(jolt(o, d))
				g._note("%s rocks %s back" % [d.role, o.role])
			else:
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
		if d.helper != null and (d.helper.act != Player.Act.FREE or FieldGeo.hdist(d.helper.position, d.position) > BREAK_DIST):
			d.helper.release_block()
		if d.eng_run != run_ctx:
			d.eng_run = run_ctx
			d.shed_time = _roll_shed(b, d, run_ctx, g)
		var rate := 1.0
		var db := d.brain as DefenderBrain
		if run_ctx:
			var adv := b.data.run_block - shed_skill(d)
			var most := 2.0
			var dug := 1.0
			d.eng_speed = clampf(1.2 - adv * 0.03, 0.3, 2.5)
			d.eng_lev = lev(d, b, db.lev_side if db != null else 0)
			if d.helper != null:
				# Two men on him: he goes backward, and he is not getting off.
				# What he has against it is his anchor.
				adv = b.data.run_block - anchor(d) + DOUBLE_HELP + ((d.helper.data.run_block + d.helper.data.strength) * 0.5 - 70.0) * 0.4
				d.eng_speed *= 0.3
				rate = DOUBLED
				most = 3.0
				if db != null and db.anchors:
					dug = ANCHOR_HOLD
			var aim_x := g.ball_x + g.run_aim_x
			var turn := 1.0
			if carrier != null:
				aim_x = carrier.position.x
				# Only a man with the ball's side of the block can throw his
				# blocker off because the ball is there: one who is walled off
				# from it, with the blocker's body between him and where it
				# is going by, has to get round him first.
				var has := lev(d, b, 1 if carrier.position.x >= b.position.x else -1) > 0.0
				var past := carrier.position.z < d.position.z - BALL_PAST and ball_side(d, carrier)
				if has or past:
					turn = LOST_PUSH
				if has and FieldGeo.hdist(d.position, carrier.position) < NEAR_BALL:
					rate = NEAR_RATE
				if past:
					rate = PAST_RATE      # the ball is already by him, and nobody is in his way
				if d.helper != null:
					rate *= 0.5
			rate *= lev_rate(d.eng_lev)
			var side := signf(d.position.x - aim_x)
			if side == 0.0:
				side = 1.0
			d.eng_push = Vector3(side * 0.6 * turn, 0.0, -0.8).normalized() * clampf(0.9 + adv * 0.04, 0.0, most) * dug
		else:
			var adv := b.data.pass_block - pass_skill(d)
			d.eng_speed = clampf(PASS_DRIVE - adv * 0.035, 0.25, 2.6)
			d.eng_push = Vector3.ZERO
			d.eng_lev = 0.0
			if db != null and db.kind == DefenderBrain.Kind.RUSH:
				d.eng_speed *= DefenderBrain.DRIVE[db.rush]
				if d.shed_prog > STALLED and not db.countered:
					# The first move has not worked: try another.
					var was := hold(b, d, db.rush)
					db.counter(d, b)
					d.shed_time *= hold(b, d, db.rush) / was
		d.shed_prog += dt * rate / d.shed_time
		if d.shed_prog >= 1.0:
			_shed(d, b, g)


## A man playing the line of scrimmage as far as a blocker is concerned: he
## was down on it at the snap and his run fit is a lineman's. A corner pressed
## up on a receiver is not one, however close to the line he stands.
static func on_line(d: Player) -> bool:
	if not d.down:
		return false
	var db := d.brain as DefenderBrain
	return db == null or db.fit.is_empty() or int(db.fit.get("cls", RunFits.Cls.LINE)) == RunFits.Cls.LINE


## True for a defender who is coming through a gap whatever happens: a rusher,
## or a man a stunt has sent. He means to run into whoever is there.
static func attacks_gap(d: Player) -> bool:
	var db := d.brain as DefenderBrain
	return db != null and (db.kind == DefenderBrain.Kind.RUSH or String(db.fit.get("src", "")) == "stunt")


## True for a man who can get out of a blocker's way at all (see slip_chance).
static func can_slip(d: Player) -> bool:
	return not on_line(d) and not attacks_gap(d)


## How far a defender has one side of his blocker, from -1 (he is `LEV_FULL`
## or more to the other side of him) to 1. `side` is the side his fit wants:
## -1 the offense's left, 1 its right, 0 for a man who wants neither. It goes
## by where the two of them stand and nothing else.
static func lev(d: Player, b: Player, side: int) -> float:
	return clampf((d.position.x - b.position.x) * side / LEV_FULL, -1.0, 1.0)


## What that leverage does to how fast he gets off the block.
static func lev_rate(l: float) -> float:
	return lerpf(1.0, LEV_QUICK, l) if l >= 0.0 else lerpf(1.0, LEV_SLOW, -l)


## True when a defender who is being blocked has the ball's side of it: no
## blocker on him is between him and the man with the ball.
static func ball_side(d: Player, c: Player) -> bool:
	var to := Steering.flat(c.position - d.position)
	if to.length() < 0.01:
		return true
	to = to.normalized()
	for b: Player in [d.engaged_with, d.helper]:
		if b != null and Steering.flat(b.position - d.position).normalized().dot(to) > BALL_SIDE:
			return false
	return true


## What a man has to hold his ground with against two blockers.
static func anchor(d: Player) -> float:
	return d.data.strength * ANCHOR_STRENGTH + d.data.block_shed * (1.0 - ANCHOR_STRENGTH)


## A blocker who has come round meets his man. A defender who saw him coming
## takes him on with the half his fit calls for, and stands him up for a
## moment, the longer the harder he hits: inside the blocker he has spilled
## it, and the run has to go round the pile; outside him he has boxed it, and
## the run is turned back in. One who never saw him is simply blocked. True
## when the blocker was stood up, so he has no hold of anybody yet.
static func _meet_puller(o: Player, d: Player, g: FootballMatch) -> bool:
	var db := d.brain as DefenderBrain
	if db == null or db.fit.is_empty():
		return false
	var j := g.keys.def_index(d)
	var now := g.keys.now()
	if j < 0 or not g.keys.kicked(d, now) or g.keys.man(now.block_by[j]) != o:
		return false         # an ordinary block: nobody has come round for him
	# He saw it if the picture he goes by had this man coming for him, or
	# had him pulling out of the line at all.
	var s := g.keys.at(g.time - db.lag)
	var k := g.keys.line_index(o)
	var seen := (k >= 0 and k < s.pull.size() and s.pull[k] != 0) or (g.keys.kicked(d, s) and j < s.block_by.size() and g.keys.man(s.block_by[j]) == o)
	if not seen:
		g._note("%s never saw %s coming" % [d.role, o.role])
		return false
	# A man on the line spills it by coming down inside at him and boxes it
	# by sitting where he is; a man off the ball has spilled it if he is
	# inside the blocker when they meet.
	var inside := (d.position.x - o.position.x) * signf(g.ball_x - o.position.x) > 0.0
	if on_line(d):
		inside = d.vel.x * signf(g.ball_x - d.position.x) > MEET_DOWN
	g._note("%s meets %s and %s it" % [d.role, o.role, "spills" if inside else "boxes"])
	o.rocked = true
	o.stun(maxf(MEET_STUN + maxf(0.0, d.data.hit_power - o.data.strength) * MEET_STEP, jolt(o, d)))
	return true


## A man off the line who sees a blocker coming can get out of his way. A man
## playing the line has nowhere to go and cannot, nor can one who is coming
## through a gap whoever is in it, nor one already being held.
static func slip_chance(o: Player, d: Player) -> float:
	if not can_slip(d):
		return 0.0
	var quick := (d.data.agility + d.data.awareness) * 0.5
	var feet := (o.data.footwork if o.role in FC.OL_ROLES else o.data.agility) * 0.5 + o.data.run_block * 0.5
	var wide := 0.0 if o.role in FC.OL_ROLES else (0.08 if o.role == "Y" else 0.2)
	return clampf(SLIP + wide + (quick - feet) * 0.008, 0.08, 0.65)


## Going at a man's legs. Either he goes down or the blocker does nothing but
## get in his way; the blocker is on the ground in any case.
static func _cut(o: Player, d: Player, g: FootballMatch) -> void:
	var made := g.rng.randf() < cut_chance(o, d)
	g._note("%s cuts %s: %s" % [o.role, d.role, "down he goes" if made else "missed"])
	if made:
		d.knock_down(CUT_DOWN, "down_front")
	else:
		d.stun(0.12)
	o.block_target = null
	o.knock_down(CUT_DOWN, "tackle")


## A quick, sound blocker against a man who is slow with his feet.
static func cut_chance(o: Player, d: Player) -> float:
	var feet := d.data.footwork if on_line(d) else d.data.agility
	return clampf(0.55 + ((o.data.run_block + o.data.agility) * 0.5 - feet) * 0.01, 0.2, 0.85)


## How well a defender gets off a block: mostly his hands and the knack of
## it, and the strength to throw a man aside.
static func shed_skill(d: Player) -> float:
	return d.data.block_shed * SHED_SKILL + d.data.strength * (1.0 - SHED_SKILL)


## What a defender has against a pass block: a rusher's skill with the move he
## is using, and for anybody else his way of getting off any block.
static func pass_skill(d: Player) -> float:
	var db := d.brain as DefenderBrain
	if db != null and db.kind == DefenderBrain.Kind.RUSH:
		return DefenderBrain.rush_skill(d, db.rush)
	return shed_skill(d)


## Seconds a blocker is rocked back when a man from off the ball meets him at
## speed and hits harder than the blocker is strong. Once a play for each
## blocker; nothing when the two only lean into each other.
static func jolt(o: Player, d: Player) -> float:
	if on_line(d) or o.rocked:
		return 0.0
	var way := Steering.flat(o.position - d.position).normalized()
	if (d.vel - o.vel).dot(way) < MEET_SPEED:
		return 0.0
	var t := (d.data.hit_power - o.data.strength) * HIT_STUN
	return minf(t, HIT_STUN_MAX) if t >= HIT_STUN_MIN else 0.0


static func _engage(o: Player, d: Player, run_ctx: bool, g: FootballMatch) -> void:
	if run_ctx and kicks_out(o) and not o.rocked:
		_collide(o, d)
	o.engaged_with = d
	d.engaged_with = o
	d.eng_run = run_ctx
	d.shed_prog = 0.0
	d.shed_time = _roll_shed(o, d, run_ctx, g)
	d.eng_push = Vector3.ZERO
	d.eng_lev = 0.0


## True for a man whose block is to come round and kick out the end.
static func kicks_out(o: Player) -> bool:
	var b := o.brain as Blocker
	return b != null and b.job.get("block", "") in ["kick", "sift"]


## The two of them run into each other from a distance and at full speed, so
## they stop each other: from there they go on together. Without it a fullback
## and an end coming down inside at him ran right through each other, and the
## end was past the block and in the backfield before anybody had hold of him.
## Not for a blocker who has been stood up already (_meet_puller, jolt): that
## was the hit, and what the end made of it is his.
static func _collide(o: Player, d: Player) -> void:
	var both := (o.vel + d.vel) * 0.5
	o.vel = both
	d.vel = both


static func _roll_shed(o: Player, d: Player, run_ctx: bool, g: FootballMatch) -> float:
	var rng := g.rng
	if run_ctx:
		var adv := o.data.run_block - shed_skill(d)
		var held := clampf(RUN_HOLD + adv * 0.05, 0.7, 5.0)
		var ob := o.brain as Blocker
		if ob != null and ob.mode == Blocker.Mode.STALK:
			held = clampf(STALK_HOLD + adv * STALK_STEP, 0.5, 2.6)
		elif not on_line(d):
			held = clampf(SPACE_HOLD + adv * SPACE_STEP, 0.6, 3.4)
		held *= rng.randf_range(0.55, 1.5)
		return held * RPO_HOLD if g.play.kind == "rpo" else held
	if g.play.is_kick():
		# Shoulder to shoulder, with nothing to do but not be moved.
		return even_hold(o.data.pass_block - pass_skill(d)) * rng.randf_range(KICK_LEAST, KICK_MOST) * (PUNT_HOLD if g.play.kind == "punt" else 1.0)
	var t := even_hold(o.data.pass_block - pass_skill(d)) * rng.randf_range(0.5, 1.5)
	if rng.randf() < CLEAN_WIN:
		t *= 0.35            # beaten off the ball
	var db := d.brain as DefenderBrain
	if db != null and db.kind == DefenderBrain.Kind.RUSH:
		t *= move_factor(o, db.rush)
	if d.chipped_t > 0.0:
		t *= 1.3
	return t * leverage(o, d, g) * g.protection.grip(o, d, g)


## How square the blocker is between his man and the quarterback, as a factor
## on how long he can hold him.
static func leverage(o: Player, d: Player, g: FootballMatch) -> float:
	var way := Steering.flat(g.qb.position - d.position).normalized()
	var at := Steering.flat(o.position - d.position).normalized()
	return lerpf(0.65, 1.1, clampf((way.dot(at) + 0.1) / 0.9, 0.0, 1.0))


## Seconds a pass block lasts on average when the blocker is `padv` rating
## points better than the rusher.
static func even_hold(padv: float) -> float:
	return clampf(PASS_HOLD + padv * 0.06, 1.0, 6.0)


## What a blocker has to stop each pass-rush move with: his strength against
## power, his feet against a man going round or over him.
static func answer_to(o: Player, move: int) -> float:
	var lineman := o.role in FC.OL_ROLES
	match move:
		DefenderBrain.Rush.BULL:
			return o.data.strength
		DefenderBrain.Rush.SPEED:
			return o.data.footwork - 6.0 if lineman else o.data.agility + 20.0
		DefenderBrain.Rush.SWIM:
			return (o.data.footwork + o.data.pass_block) * 0.5 - 5.0 if lineman else (o.data.agility + o.data.pass_block) * 0.5 + 8.0
	return (o.data.strength + o.data.pass_block) * 0.5


## How weak this blocker is to a pass-rush move, as a factor on how long he
## holds anybody who uses it: below 1 the move finds him short of what he has
## as a pass blocker, above 1 it runs into the best of him. How good the
## rusher is at the move is counted separately (see `hold`).
static func move_factor(o: Player, move: int) -> float:
	return clampf(1.0 - (o.data.pass_block - answer_to(o, move)) * WEAK_TO_MOVE, 0.7, 1.3)


## Seconds this blocker can expect to hold this rusher if he uses `move`: the
## rusher's skill with it against the blocker's pass blocking, and how well
## the move suits the blocker.
static func hold(o: Player, d: Player, move: int) -> float:
	return even_hold(o.data.pass_block - DefenderBrain.rush_skill(d, move)) * move_factor(o, move)


## He is off the block, to whichever side of it he was on. The man who had
## him is left behind for a moment, and a second man who was helping has to
## find somebody else.
static func _shed(d: Player, b: Player, g: FootballMatch) -> void:
	var second := d.helper
	g._note("%s sheds %s to the offense's %s" % [d.role, b.role, "right" if d.position.x > b.position.x else "left"])
	d.release_block()
	b.block_target = null
	b.block_cd = 1.5
	b.stun(0.45)
	if second != null:
		second.release_block()
		second.block_target = null
		second.block_cd = maxf(second.block_cd, HELPER_CD)
