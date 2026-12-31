class_name FitSteer
extends RefCounted
## Where a defender goes against a run, for each kind of run fit (RunFits),
## and how he fights a block while he plays it.
##
## Everything here goes by what the defender himself has seen: the picture of
## the play as it was a moment ago (RunKeys), and the man he takes to be
## running with the ball (DefenderBrain.runner), who may only be a back
## faking it. Until there is such a man "the ball" is the back, wherever he
## was in that picture. Nothing here knows what was called.
##
## Sides are the offense's: -1 is its left, 1 its right.

const K := RunFits.Kind

static var LINE_FIT := 0.6       # yards across the line a man on it sets himself in his gap,
static var BLITZ_FIT := 1.0      # and a man who came from off the ball: level with the linemen's heels
static var LB_FIT := 1.0         # yards his own side of the line a linebacker fills his gap at,
static var LB_SCRAPE := 2.0      # and scrapes over the top at, coming from the side the run left
static var SQUEEZE := 1.0        # yards a lineman closes down the line when the run goes away
static var SPILL_IN := 0.75      # yards an end closes down inside to spill a man pulling his way,
static var BOX_UP := 0.5         # and how much further upfield he sets himself to box him
static var LB_FLOW := 0.6        # the share of his speed a man off the ball shuffles at before he has seen who has it
static var CUTBACK_LAG := 1.5    # yards behind the back a man from the backside stays, for the cutback
static var FAST_SLIDE := 0.75    # yards a gap man slides for each yard the back gets outside the tackle
static var GAP_HALF := 1.0       # how far either side of his gap he will go for a runner still behind the line,
static var TWO_GAPS := 3.0       # until the runner is this far along the line from it,
static var AT_LINE := 0.5        # or this close to crossing it,
static var CLOSE := 2.5          # or this near him
static var LINE_CLOSE := 5.0     # (a man on the line goes for one he has seen inside this)
static var ACROSS := 1.0         # a runner this far past the line is through: the fits are over
static var TWO_GAP_READ := 5.0   # a man playing two gaps picks one when the back is this near,
static var TWO_GAP_SIDE := 0.5   # and this far to one side of the blocker he is on
static var TRIGGER_DIST := 6.0   # a force man goes for a runner he has seen inside this
static var FORCE_LEV := 1.0      # yards outside the ball the force man keeps,
static var FORCE_OUT := 1.0      # how far outside the last gap he sets the edge,
static var FORCE_BLOCKER := 0.8  # how far outside the widest blocker near him,
static var FORCE_NEAR := 5.0     # and how near that blocker has to be
static var FORCE_UP := 1.0       # the nearest the line he sets it, in yards his own side of it,
static var FORCE_BACK := 2.5     # and the furthest back, for a man coming from depth
static var FORCE_FROM := 0.3     # which is this share of how deep he started
static var FOLD_HOLD := 0.35     # seconds a force man stays home when the run goes away, at his best,
static var FOLD_HOLD_STEP := 0.006  # and longer for each point of play recognition short of 99
static var FOLD_DEPTH := 3.0     # yards off the line a fold player comes back along it at
static var FOLD_IN := 1.0        # and how far inside the ball he stays
static var CUTBACK_DEPTH := 2.5
static var BCR_DEPTH := 1.5      # yards into the backfield the end away from a run holds,
static var BCR_PACE := 0.6       # at no more than this share of his speed,
static var BCR_T := 0.35         # for this long after he has seen the ball go away, at his best,
static var BCR_T_STEP := 0.006   # and longer for each point of play recognition short of 99
static var BCR_KEEPS := 1.0      # a quarterback this far to his side of the ball, with it, is his
static var BITE_SLIDE := 0.5     # an end who bites goes this share of the way down the line to the ball
static var BITE_PACE := 0.7
static var ALLEY_IN := 1.0       # yards inside the ball a man filling the alley comes up at
static var DEEP_OVER := 3.0      # yards downfield of a runner a deep man keeps,
static var DEEP_CLOSE := 6.0     # until he is this near him
static var KEY_BLOCKS := 0.25    # seconds his receiver has to look like a blocker before a man in coverage leaves him
static var CRACK_IN := 2.5       # a receiver who has come this far inside to block has cracked down on somebody
static var SHOULDER := 0.9       # yards to the side of a blocker's middle that his shoulder is
static var PRESS := 1.0          # and how far past the blocker, into the backfield, he tries to drive that shoulder
static var MEET := 2.5           # a blocker coming for him inside this is taken on with the right shoulder
static var FIGHT_TO_BALL := 3.0  # tied up with a blocker, he goes for a runner inside this whatever his fit
static var GAVE := 0.1           # a lineman this far behind where he lined up has given ground,
static var SET_MEN := 3          # and with this many of the five like that, or set, the line is pass blocking
static var HEAD_UP := 1.0        # a man this close to the ball along the line belongs to neither side
static var SETTLE := 1.0         # this near his spot he turns to face the ball


## True when the line has set to pass block as far as anybody can see: of the
## five in the middle, not counting pullers, this many have set or been
## walked back off the ball. It says so even when some of them fired out
## first, which is what a run fake looks like once it is over.
static func line_has_set(keys: RunKeys, s: RunKeys.Sample) -> bool:
	var n := 0
	for k in mini(s.hat.size(), keys.slot.size()):
		if absi(keys.slot[k]) > 2 or s.pull[k] != 0:
			continue
		if s.hat[k] == RunKeys.Hat.HIGH or s.fwd[k] < -GAVE:
			n += 1
	return n >= SET_MEN


## Where the ball is as far as he knows: the man he has seen with it, or
## else the back as he was a moment ago.
static func ball_at(b: DefenderBrain, s: RunKeys.Sample) -> Vector3:
	if b.runner != null:
		return b.runner.position
	return Vector3(s.back_x, 0.0, s.back_z)


## And where across the field it is heading.
static func aim_x(b: DefenderBrain, s: RunKeys.Sample) -> float:
	if b.runner != null:
		return b.runner.position.x + b.runner.vel.x * 0.4
	return s.point_x


## The side of the ball he plays on: his fit's, else his gap's, else where he
## lined up. 0 for a man in the middle.
static func my_side(p: Player, b: DefenderBrain, g: FootballMatch) -> int:
	var side := int(b.fit.get("side", 0))
	if side == 0:
		side = signi(int(b.fit.get("gap", 0)))
	if side == 0:
		var off := p.start_pos.x - g.ball_x
		side = 0 if absf(off) < HEAD_UP else (1 if off > 0.0 else -1)
	return side


## How long a force man stays home when he sees the run go away from him.
static func fold_hold(p: Player) -> float:
	return FOLD_HOLD + (99 - p.data.play_recognition) * FOLD_HOLD_STEP


## And how long the end away from a run holds once he has seen who has it.
static func bcr_hold(p: Player) -> float:
	return BCR_T + (99 - p.data.play_recognition) * BCR_T_STEP


## Plays his fit against the run he believes he is seeing. False when the fit
## leaves him at the job the call gave him for now: a deep man, a man still
## covering a receiver, a safety whose receiver has not shown him run yet.
static func play(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample) -> bool:
	var fit := b.fit
	var kind := int(fit.get("kind", K.NONE))
	var side := my_side(p, b, g)
	var c := b.runner
	var across := c != null and c.position.z < g.los_z - ACROSS
	if kind == K.MAN_FIRST:
		# He covers his man until that man blocks.
		if b.key_blocks < KEY_BLOCKS and not across:
			return false
		kind = int(fit.get("then", K.NONE))
		if kind == K.NONE and b.key_man != null and (b.key_man.start_pos.x - b.key_man.position.x) * side > CRACK_IN:
			kind = K.FORCE        # his man has cracked down inside: he is the outside now
	var away := b.belief_side != 0 and side != 0 and b.belief_side != side
	var other := int(fit.get("away", K.NONE))
	if away and other != K.NONE and kind != K.NONE:
		if kind == K.FORCE and not b.sure and g.time < b.side_t + fold_hold(p):
			# The force stays home a moment: it may be coming back.
			_go(p, Vector3(p.position.x, 0.0, p.position.z), 0.0, ball_at(b, s))
			return true
		kind = other
	match kind:
		K.GAP, K.TWO_GAP:
			_gap(p, b, g, s, kind, side)
		K.FORCE:
			_force(p, b, g, s, side, away)
		K.FOLD:
			_fold(p, b, g, s)
		K.CUTBACK:
			_cutback(p, b, g, s)
		K.BCR:
			_bcr(p, b, g, s, side)
		K.ALLEY:
			return _alley(p, b, g, s)
		K.DEEP:
			return _deep(p, b, g)
		_:
			if c == null:
				return false
			b.chase(p, c, g, away)
	return true


## A man with a gap. On the line he sets himself in it and closes down when
## the run goes away. Off the ball he fills it when the run comes his way,
## sliding with a back who is running wide; from the side the run has left he
## comes over no faster than the back, so a cutback runs into him. Either
## stays in his gap for a runner still behind the line.
static func _gap(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample, kind: int, side: int) -> void:
	var keys := g.keys
	var gap := int(b.fit.get("gap", 0))
	var gap2 := int(b.fit.get("gap2", 0))
	var flow := b.belief_side
	var aim := aim_x(b, s)
	var ball := ball_at(b, s)
	var up_front := p.down or b.kind == DefenderBrain.Kind.RUSH or int(b.fit.get("cls", RunFits.Cls.BOX)) == RunFits.Cls.LINE
	var gx := keys.gap_x_now(gap, s)
	if kind == K.TWO_GAP and (gap2 != 0 or gap == 0):
		# Two gaps: he sits between them until the back has picked one.
		var other := keys.gap_x_now(gap2, s) if gap2 != 0 else gx
		if gap != 0 and gap2 != 0 and not up_front:
			# Off the ball the first is his own: he only leaves it for a ball in the second.
			if absf(aim - other) + TWO_GAP_SIDE < absf(aim - gx) and FieldGeo.hdist(ball, p.position) < TWO_GAP_READ * 2.0:
				gx = other
		else:
			var mid := (gx + other) * 0.5
			if gap == 0 or gap2 == 0:
				mid = gx
				gx = keys.gap_x_now(-1, s)
				other = keys.gap_x_now(1, s)
			if FieldGeo.hdist(ball, p.position) < TWO_GAP_READ and absf(aim - mid) > TWO_GAP_SIDE:
				gx = gx if absf(aim - gx) <= absf(aim - other) else other
			else:
				gx = mid
	var playside := flow == 0 or side == 0 or side == flow
	var at := Vector3(gx, 0.0, g.los_z)
	var top := p.top_speed()
	var j := keys.def_index(p)
	if up_front:
		at.z = g.los_z + (LINE_FIT if p.down else BLITZ_FIT)
		if not playside:
			at.x += flow * SQUEEZE
		elif side != 0 and s.pull_side == side and absi(gap) >= RushFront.EDGE_GAP and j >= 0 and j < s.block_by.size() and s.block_by[j] < 0:
			# Nobody on him at the end of the line and a lineman pulling his
			# way: it is coming for him. To spill it he closes down inside,
			# so it finds him in the hole; to box it he stays out where he
			# lined up, whatever the men inside him have done, and gets
			# upfield.
			match int(b.fit.get("take", RunFits.Take.DENT)):
				RunFits.Take.SPILL:
					at.x -= side * SPILL_IN
				RunFits.Take.BOX:
					at.x = side * maxf(side * at.x, side * p.start_pos.x)
					at.z += BOX_UP
	elif playside:
		at.z = g.los_z - LB_FIT
		if flow != 0 and s.flow_shape == RunKeys.Flow.FAST:
			# The back is out of the box, so he is too.
			at.x += flow * maxf(0.0, (aim - keys.gap_x_now(flow * RushFront.EDGE_GAP, s)) * flow) * FAST_SLIDE
	else:
		# Over the top, never past the back's inside hip. With a puller
		# leading that way the man next to the ball goes with it all the way.
		var lagx := aim - flow * (0.0 if s.pull_side == flow and absi(gap) <= 1 else CUTBACK_LAG)
		at.x = maxf(gx, lagx) if flow > 0 else minf(gx, lagx)
		at.z = g.los_z - LB_SCRAPE
	var c := b.runner
	if c != null and (b.sure or up_front):
		var near := FieldGeo.hdist(p.position, c.position) < (LINE_CLOSE if up_front else CLOSE)
		if near or c.position.z < g.los_z + AT_LINE or absf(c.position.x - gx) > TWO_GAPS:
			b.chase(p, c, g, not playside)
			return
		b.run_state = DefenderBrain.RunState.TRIGGER
		at.x = clampf(c.position.x + c.vel.x * 0.3, at.x - GAP_HALF, at.x + GAP_HALF)
	elif not up_front:
		# How far he commits before he has seen the ball in a runner's hands
		# is his own nerve, and he gets there at a shuffle: always from the
		# side the play has left, where a boot or a cutback would come back
		# to, and on the side it goes to unless the back is running wide or
		# coming straight downhill.
		at.z = lerpf(minf(p.start_pos.z, at.z), at.z, b.step_share)
		if not playside or (s.flow_shape != RunKeys.Flow.FAST and s.flow_shape != RunKeys.Flow.TIGHT):
			top *= LB_FLOW
	# A blocker coming for him is taken on with the shoulder his fit calls
	# for: by a man off the ball whoever it is, by a man on the line when it
	# is somebody who has come round to turn him out.
	if j >= 0 and j < s.block_by.size() and (not up_front or keys.kicked(p, s)):
		var o := keys.man(s.block_by[j])
		if o != null and o.engaged_with == null and FieldGeo.hdist(o.position, p.position) < MEET:
			var sh := shoulder(p, b, g, s, o)
			if sh > 0:
				at.x = maxf(at.x, o.position.x + SHOULDER * 0.5)
			elif sh < 0:
				at.x = minf(at.x, o.position.x - SHOULDER * 0.5)
	_go(p, at, top, ball)


## The force. He sets the edge outside the last gap and outside the widest
## blocker near him, and keeps outside the ball whatever it does, so the run
## has to turn back in to the men coming from inside. He never crosses to the
## inside of it; once it is outside him anyway he can only chase.
static func _force(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample, side: int, away: bool) -> void:
	var keys := g.keys
	var c := b.runner
	var ball := ball_at(b, s)
	if side == 0:
		side = 1 if p.position.x >= ball.x else -1
	if c != null and (away or (p.position.x - c.position.x) * side < 0.0 or c.position.z < p.position.z - ACROSS):
		b.chase(p, c, g, away)
		return
	var aim := aim_x(b, s)
	var out := maxf(side * aim + FORCE_LEV, side * keys.gap_x_now(side * RushFront.OUTSIDE_GAP, s) + FORCE_OUT)
	# The widest man blocking near him: he keeps that man inside him too.
	for o: Player in g.offense:
		if o == c or o == g.qb or FieldGeo.hdist(o.position, p.position) > FORCE_NEAR:
			continue
		if o.engaged_with != null or keys.blocking_look(o, s) or keys.line_index(o) >= 0:
			out = maxf(out, side * o.position.x + FORCE_BLOCKER)
	var depth := clampf((g.los_z - p.start_pos.z) * FORCE_FROM, FORCE_UP, FORCE_BACK)
	var at := Vector3(side * out, 0.0, g.los_z - depth)
	if c != null and FieldGeo.hdist(p.position, c.position) < TRIGGER_DIST:
		# He has him in front of him: the outside shoulder, and close.
		b.run_state = DefenderBrain.RunState.TRIGGER
		at = Vector3(c.position.x + c.vel.x * 0.25 + side * FORCE_LEV * 0.7, 0.0, c.position.z + c.vel.z * 0.25)
		at.z = minf(at.z, g.los_z + BLITZ_FIT)
	_go(p, at, p.top_speed(), ball)


## How fast a man comes across from the side a run has left: at a shuffle
## until he has seen the ball in a runner's hands, because what goes away
## from him may yet come back.
static func slow_play(p: Player, b: DefenderBrain) -> float:
	return p.top_speed() * (1.0 if b.sure else LB_FLOW)


## A man with no gap of his own on the side the run has left: back along the
## line behind it, inside the ball, into the first gap that is open.
static func _fold(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample) -> void:
	var c := b.runner
	var flow := b.belief_side
	if c != null and (c.position.z < g.los_z + AT_LINE or FieldGeo.hdist(p.position, c.position) < CLOSE):
		b.chase(p, c, g, true)
		return
	var aim := aim_x(b, s)
	var gap := int(b.fit.get("gap", 0))
	var x := aim - flow * FOLD_IN
	if gap != 0:
		var gx := g.keys.gap_x_now(gap, s)
		x = gx if flow == 0 else (maxf(gx, x) if flow > 0 else minf(gx, x))
	elif flow == 0:
		x = p.position.x
	_go(p, Vector3(x, 0.0, g.los_z - FOLD_DEPTH), slow_play(p, b), ball_at(b, s))


## The cutback man trails the back's inside hip, and does not cross the ball
## until it has crossed the line.
static func _cutback(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample) -> void:
	var c := b.runner
	var flow := b.belief_side
	if c != null and (c.position.z < g.los_z + AT_LINE or FieldGeo.hdist(p.position, c.position) < CLOSE):
		b.chase(p, c, g, true)
		return
	var x := aim_x(b, s) - flow * CUTBACK_LAG
	if flow == 0:
		x = lerpf(p.position.x, aim_x(b, s), 0.5)
	_go(p, Vector3(x, 0.0, g.los_z - CUTBACK_DEPTH), slow_play(p, b), ball_at(b, s))


## The end away from the run: boot, counter, reverse. He holds where he lined
## up, no deeper than the ball, until he has seen the ball go away and stay
## away; a quarterback who comes out his way with it is his. One who goes by
## the back before anything else chases the back down the line instead.
static func _bcr(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample, side: int) -> void:
	var c := b.runner
	var ball := ball_at(b, s)
	if c != null:
		if c == g.qb and (c.position.x - g.ball_x) * side > -BCR_KEEPS:
			# Kept, and coming his way: outside him, and close.
			var at := Vector3(c.position.x + c.vel.x * 0.25 + side * FORCE_LEV * 0.7, 0.0, c.position.z + c.vel.z * 0.25)
			_go(p, at, p.top_speed(), ball)
			return
		if g.time >= b.runner_t + bcr_hold(p) or c.position.z < g.los_z + AT_LINE:
			b.chase(p, c, g, true)
			return
	elif b.trusts_back:
		var down := Vector3(lerpf(p.start_pos.x, ball.x, BITE_SLIDE), 0.0, g.los_z + LINE_FIT)
		_go(p, down, p.top_speed() * BITE_PACE, ball)
		return
	var hold := Vector3(p.start_pos.x, 0.0, clampf(ball.z, g.los_z, g.los_z + BCR_DEPTH))
	_go(p, hold, p.top_speed() * BCR_PACE, ball)


## A safety with the alley: he comes down inside the force, from the inside
## out, once his receiver has shown him run by blocking; one with nobody to
## watch comes when he has seen the ball in a runner's hands, and not for a
## back who has only gone to the quarterback for it: the middle of the field
## is his until then. He comes all the way to the line while the ball is
## behind it, and straight at a runner who is across. False until then.
static func _alley(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample) -> bool:
	var c := b.runner if b.sure else null
	if c == null and (b.key_man == null or b.key_blocks <= 0.0):
		return false
	var ball := ball_at(b, s)
	if c != null and (FieldGeo.hdist(p.position, c.position) < DEEP_CLOSE or c.position.z < g.los_z):
		# Across the line, or right there: he goes and meets it.
		b.chase(p, c, g)
		return true
	var at := Vector3(aim_x(b, s) - b.belief_side * ALLEY_IN, 0.0, g.los_z - LB_FIT)
	_go(p, at, p.top_speed(), ball)
	return true


## A deep man stays deep until the ball is across the line, then keeps
## himself downfield of it until he is close enough to go and get it.
static func _deep(p: Player, b: DefenderBrain, g: FootballMatch) -> bool:
	var c := b.runner
	if c == null or c.position.z > g.los_z - AT_LINE:
		return false
	if FieldGeo.hdist(p.position, c.position) < DEEP_CLOSE or c.position.z < p.position.z + DEEP_OVER:
		b.chase(p, c, g)
		return true
	var at := Vector3(c.position.x + c.vel.x * 0.6, 0.0, c.position.z - DEEP_OVER)
	_go(p, at, p.top_speed(), c.position)
	return true


## Which shoulder of a blocker he wants: 1 the one on the offense's right, -1
## its left, 0 square on him. A force man takes the outside one. A man with a
## gap takes the one his gap is on; but a blocker who has come round for him
## (a puller, a lead back, a trapper) he takes on as the call says: inside
## half to spill it, outside half to box it. A man playing two gaps stays
## square until the back picks one. Anybody else takes the ball's side.
static func shoulder(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample, o: Player) -> int:
	var fit := b.fit
	var kind := int(fit.get("kind", K.NONE))
	var side := my_side(p, b, g)
	var aim := aim_x(b, s)
	var inside := _sign(aim - o.position.x)
	if kind == K.FORCE or (kind == K.MAN_FIRST and int(fit.get("then", K.NONE)) == K.FORCE):
		return side if side != 0 else -inside
	if b.belief_side != 0 and side != 0 and b.belief_side != side and int(fit.get("away", K.NONE)) == K.BCR:
		return side
	if kind != K.GAP and kind != K.TWO_GAP:
		return inside
	if g.keys.kicked(p, s):
		# His inside half is the one nearer the middle of the formation,
		# wherever the back happens to be heading at this moment.
		var middle := _sign(g.ball_x - o.position.x)
		if middle == 0:
			middle = -side
		match int(fit.get("take", RunFits.Take.DENT)):
			RunFits.Take.SPILL:
				return middle
			RunFits.Take.BOX:
				return -middle
	var gap := int(fit.get("gap", 0))
	if kind == K.TWO_GAP and p.down:
		if FieldGeo.hdist(ball_at(b, s), p.position) < TWO_GAP_READ and absf(aim - o.position.x) > TWO_GAP_SIDE:
			return inside
		return 0
	return _sign(g.keys.gap_x_now(gap, s) - o.position.x)


## Tied up with a blocker on a run. He fights across to the ball, as far as
## he knows where it is, unless two men have him, when he digs in. The force,
## the end away from the run and a man told to spill or box a blocker who has
## come round for him are the exceptions: they have a side of the play to
## keep, so they work to that shoulder of the block (see `shoulder`) and
## press it back, and only come off it for a ball on that side, right there,
## or already by them. Against a reach such a man runs flat along the
## line so he is not hooked; against a man coming down on him he squeezes
## down with it. Which shoulder his fit wants is kept in `lev_side` either
## way.
static func fight(p: Player, b: DefenderBrain, g: FootballMatch, s: RunKeys.Sample) -> void:
	var o := p.engaged_with
	var top := p.top_speed()
	var sh := shoulder(p, b, g, s, o)
	b.lev_side = sh
	b.anchors = false
	b.run_state = DefenderBrain.RunState.FIT
	var ball := ball_at(b, s)
	var by := b.runner != null and ball.z < p.position.z - ACROSS
	# A man who has to keep one side of the play whatever happens (the force,
	# the end away from it) only comes off his shoulder for a ball on that side.
	var kind := int(b.fit.get("kind", K.NONE))
	var side := my_side(p, b, g)
	var keeps := kind == K.FORCE or (kind == K.MAN_FIRST and int(b.fit.get("then", K.NONE)) == K.FORCE)
	if (kind == K.GAP or kind == K.TWO_GAP) and int(b.fit.get("take", RunFits.Take.DENT)) != RunFits.Take.DENT and g.keys.kicked(p, s):
		keeps = true         # told how to take on a man who comes round for him: that half is his
	if b.belief_side != 0 and side != 0 and b.belief_side != side and int(b.fit.get("away", K.NONE)) == K.BCR:
		keeps = not b.sure or g.time < b.runner_t + bcr_hold(p)
	var his := not keeps or sh == 0 or (aim_x(b, s) - o.position.x) * sh >= 0.0
	var doubled := g.keys.block_on(p, s) == RunKeys.Block.DOUBLE
	if by or ((his or FieldGeo.hdist(p.position, ball) < FIGHT_TO_BALL) and not doubled):
		if b.runner != null:
			b.run_state = DefenderBrain.RunState.TRIGGER
		p.want_vel = Steering.flat(ball - p.position).normalized() * top
		p.face_dir = p.want_vel
		return
	var at := o.position + Vector3(sh * SHOULDER, 0.0, PRESS)
	match g.keys.block_on(p, s):
		RunKeys.Block.REACH:
			var way := g.keys.block_side(p, s)
			if way != 0:
				sh = way
				b.lev_side = sh
			at = Vector3(o.position.x + sh * SHOULDER, 0.0, p.position.z)
		RunKeys.Block.DOWN:
			at.z = p.position.z
		RunKeys.Block.DOUBLE:
			b.anchors = true
			at = p.position + Vector3(sh * 0.5, 0.0, 1.0)
	var to := Steering.flat(at - p.position)
	if to.length() < 0.05:
		to = Vector3(0, 0, 1)
	p.want_vel = to.normalized() * top
	p.face_dir = Steering.flat(o.position - p.position)


static func _go(p: Player, at: Vector3, speed: float, look: Vector3) -> void:
	p.want_vel = Steering.arrive(p.position, FieldGeo.clamp_to_field(at, 0.5), speed, 6.0)
	if FieldGeo.hdist(p.position, at) < SETTLE:
		p.face_dir = Steering.flat(look - p.position)


static func _sign(x: float) -> int:
	return 1 if x > 0.0 else (-1 if x < 0.0 else 0)
