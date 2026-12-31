class_name CatchPlan
extends RefCounted
## Works out, while a pass is still in the air, where and when it will reach a
## man's hands and what kind of catch that calls for. It asks the same
## question the rules ask on the tick it happens (CatchResolver.touches), so
## what a man gets ready for is what he gets.

const STEP := 1.0 / 60.0
static var DEF_HORIZON := 0.4   # seconds ahead a defender sees the ball coming to his hands
static var WIDE := 0.5          # yards off the ball's path before he has to reach across for it
static var ONE_HAND := 1.0      # and before only one hand will get there
static var DIVE_FROM := 1.5    # a ball landing this far from him has to be dived for
static var DIVE_REACH := 2.5    # and further than this is not worth leaving his feet
static var DIVE_LEAD := 0.3     # seconds before it lands that he leaves them
static var HEAD_HIGH := 2.05    # above this it is over his head
static var LOW := 0.85          # below this it is at his knees
static var JUMP_LEAD := 0.30    # seconds before the ball arrives a timed jump starts
static var FREEZE := 0.07       # this close to the touch he no longer changes his mind

# When a called catch is pressed, in seconds before the ball gets to his hands.
static var PERFECT_FROM := 0.38
static var PERFECT_TO := 0.20
static var GOOD_FROM := 0.60
static var GOOD_TO := 0.10


## Where he will be in `s` seconds, as near as anyone can tell.
static func where(p: Player, s: float) -> Vector3:
	return p.position + Steering.flat(p.vel) * s


## The first moment the ball comes within his hands in the next `horizon`
## seconds: {"eta", "at": the ball then, "pos": him then}, or {} if it will not.
##   base      how far he reaches (CatchResolver.hands, without the ball's bearing)
##   jumping   he will be off the ground for it
static func meet(p: Player, ball: Ball, base: float, jumping: bool, horizon: float, behind: float = CatchResolver.BEHIND) -> Dictionary:
	var left := minf(ball.time_left(), horizon)
	var fwd := p.forward()
	var s := 0.0
	while s <= left + 0.0001:
		var b := ball.point_in(s)
		var pos := where(p, s)
		if CatchResolver.touches(pos, fwd, base, p.reach_in(s, jumping), b, behind):
			return {"eta": s, "at": b, "pos": pos}
		s += STEP
	return {}


## The velocity a defender leaves the ground with to get his hands to the
## ball: the one he has, changed by `most` at the outside. He goes for the
## first place on its way that he can get to like that, or failing that the
## one he would come nearest to.
static func leap(d: Player, ball: Ball, most: float) -> Vector3:
	var left := minf(ball.time_left(), Player.JUMP_TIME)
	var now := Steering.flat(d.vel)
	var best := now
	var least := INF
	var s := STEP
	while s <= left + 0.0001:
		var b := ball.point_in(s)
		if b.y <= d.reach_in(s, true):
			var more := Steering.flat(b - d.position) / s - now
			var need := maxf(more.length() - CatchResolver.HANDS_DEF * 0.6 / s, 0.0)
			if need < least:
				least = need
				best = now + more.normalized() * minf(need, most)
				if need <= most:
					break
		s += STEP
	return best.limit_length(maxf(d.top_speed(), now.length()))


## Seconds until a defender who goes up for this ball could have his hands on
## it, or until it comes down if it is not coming his way.
static func gets_to(d: Player, ball: Ball) -> float:
	var m := meet(d, ball, CatchResolver.hands(d, false), true, 9.0, CatchResolver.BEHIND_DEF)
	return m["eta"] if not m.is_empty() else ball.time_left()


## Seconds after the throw before he has found the ball in the air.
static func locate_time(p: Player) -> float:
	return 0.10 + (99 - p.data.awareness) * 0.004


## How a press `left` seconds before the ball arrives is graded.
static func grade(left: float) -> int:
	if left > GOOD_FROM:
		return CatchState.Grade.EARLY
	if left < GOOD_TO:
		return CatchState.Grade.LATE
	if left <= PERFECT_FROM and left >= PERFECT_TO:
		return CatchState.Grade.PERFECT
	return CatchState.Grade.GOOD


## How much of a called catch's effect a grade is worth: 1 is the catch as it
## has always been, less than that falls back toward an ordinary catch.
static func grade_share(g: int) -> float:
	match g:
		CatchState.Grade.EARLY, CatchState.Grade.LATE:
			return 0.45
	return 1.0


## The plan for the man the pass was thrown to. Called every tick it is in the air.
##   style    the catch that has been called (FC.CATCH_*)
static func plan_receiver(p: Player, ball: Ball, style: int) -> void:
	var st := p.grab
	if st.ball != ball or not st.target or st.phase == CatchState.Phase.NONE or st.phase > CatchState.Phase.REACH:
		st.clear()
		st.ball = ball
		st.target = true
		st.set_phase(CatchState.Phase.TRACK)
	st.style = style
	st.found = ball.t >= locate_time(p)
	var attacking := style == FC.CATCH_AGGRESSIVE
	var up := attacking or ball.height == FC.HIGH      # a high one has to be gone up for
	var base := CatchResolver.hands(p, true, attacking)
	if p.dive_t > 0.0:
		base = CatchResolver.HANDS_DIVE
	var m := meet(p, ball, base, up or p.jump_t > 0.0, 9.0)
	var miss := 0.0
	if m.is_empty():
		# It never comes to his hands: he plays it where it comes down.
		var left := ball.time_left()
		var pos := where(p, left)
		m = {"eta": left, "at": ball.land_point, "pos": pos}
		miss = FieldGeo.hdist(pos, ball.land_point)
	st.eta = m["eta"]
	st.at = m["at"]
	st.rel = st.at - (m["pos"] as Vector3)
	st.miss = miss
	st.vel = ball.vel + Vector3(0.0, -FC.GRAVITY * st.eta, 0.0)
	if st.phase == CatchState.Phase.TRACK or st.eta > FREEZE:
		st.kind = kind_for(p, st, up)
		st.hand = 0
		if st.kind == CatchState.Kind.ONE_HAND:
			st.hand = 1 if st.rel.dot(p.right_dir()) >= 0.0 else -1
		st.body = st.kind == CatchState.Kind.HANDS and p.data.catching < 70 and st.at.y > 0.95 and st.at.y < 1.7
		st.lead = lead_for(st.kind, p.data.catching)
		st.secure = secure_for(st.kind, p.data.catching, style, st.grade)
	if st.phase == CatchState.Phase.TRACK and st.found and st.eta <= st.lead:
		st.set_phase(CatchState.Phase.REACH)


## The plan for a defender who may get a hand to it. `can` is false for a man
## who is out of it (blocked, down, has had his go, playing the receiver).
static func plan_defender(d: Player, ball: Ball, can: bool, recv: Player) -> void:
	var st := d.grab
	if st.phase > CatchState.Phase.REACH and st.ball == ball:
		return                  # he has touched it: that is being played out
	var m := {}
	if can:
		m = meet(d, ball, CatchResolver.hands(d, false), d.jump_t > 0.0, DEF_HORIZON, CatchResolver.BEHIND_DEF)
	if m.is_empty():
		if st.ball == ball and st.phase != CatchState.Phase.NONE:
			st.clear()
		return
	if st.ball != ball or st.phase == CatchState.Phase.NONE:
		st.clear()
		st.ball = ball
		st.set_phase(CatchState.Phase.REACH)
		st.found = true
	st.eta = m["eta"]
	st.at = m["at"]
	st.rel = st.at - (m["pos"] as Vector3)
	st.vel = ball.vel + Vector3(0.0, -FC.GRAVITY * st.eta, 0.0)
	st.rival = recv
	if st.eta > FREEZE or st.kind == CatchState.Kind.NONE:
		# A man told to swat it, or one who is only getting a hand in, uses one
		# arm; one going for the ball goes with both.
		var picking := d.ball_play == FC.PLAY_INT or (d.ball_play == FC.PLAY_NONE and DefenderBrain.cover_skill(d) >= 80)
		if picking:
			st.kind = CatchState.Kind.JUMP if d.jump_t > 0.0 else (CatchState.Kind.HIGH if st.at.y > HEAD_HIGH else (CatchState.Kind.LOW if st.at.y < LOW else CatchState.Kind.HANDS))
			st.hand = 0
		else:
			st.kind = CatchState.Kind.SWAT
			st.hand = 1 if st.rel.dot(d.right_dir()) >= 0.0 else -1
		st.secure = secure_for(CatchState.Kind.HANDS, d.data.catching, FC.CATCH_NONE, CatchState.Grade.NONE)


## The catch the ball's flight asks of him.
static func kind_for(p: Player, st: CatchState, attacking: bool) -> int:
	if p.dive_t > 0.0:
		return CatchState.Kind.DIVE
	if attacking or p.jump_t > 0.0:
		return CatchState.Kind.JUMP
	var h := st.at.y
	if st.miss > DIVE_FROM:
		return CatchState.Kind.DIVE
	if st.miss > 0.0 and FieldGeo.hdist(Vector3.ZERO, st.rel) > CatchResolver.HANDS + 0.3 and h >= 1.0:
		return CatchState.Kind.ONE_HAND
	if st.ball != null and st.ball.height == FC.LOW and h < LOW:
		return CatchState.Kind.LOW
	var fwd := p.forward()
	var flat := Steering.flat(st.rel)
	var way := Steering.flat(st.vel)
	way = way.normalized() if way.length() > 0.1 else -fwd
	var moving := p.vel.length() > p.top_speed() * 0.45
	# How far off the ball's own line he is: a ball coming straight at him
	# is not wide however far away he takes it.
	var across := flat - way * flat.dot(way)
	var off := across.length()
	if off > ONE_HAND and h >= 1.0:
		return CatchState.Kind.ONE_HAND
	if h > HEAD_HIGH:
		return CatchState.Kind.HIGH
	if moving and way.dot(fwd) > 0.6:
		return CatchState.Kind.SHOULDER
	if h < LOW:
		return CatchState.Kind.LOW
	if off > WIDE:
		if moving and across.dot(fwd) < -0.3 * off:
			return CatchState.Kind.BACK
		return CatchState.Kind.SIDE
	return CatchState.Kind.HANDS


## Seconds before the touch his hands start for it. Good hands are ready
## early and show it late; poor ones are simply late.
static func lead_for(kind: int, catching: int) -> float:
	var base := 0.36
	match kind:
		CatchState.Kind.LOW, CatchState.Kind.HIGH, CatchState.Kind.BACK:
			base = 0.42
		CatchState.Kind.SIDE, CatchState.Kind.ONE_HAND:
			base = 0.36
		CatchState.Kind.SHOULDER:
			base = 0.30
		CatchState.Kind.JUMP, CatchState.Kind.DIVE:
			base = 0.42
	return base * lerpf(0.78, 1.06, clampf((catching - 55) / 44.0, 0.0, 1.0))


## Seconds from the touch to having the ball put away. Until then a hit can
## still knock it out.
static func secure_for(kind: int, catching: int, style: int, timing: int) -> float:
	var base := 0.22
	match kind:
		CatchState.Kind.LOW, CatchState.Kind.HIGH, CatchState.Kind.SIDE, CatchState.Kind.BACK:
			base = 0.28
		CatchState.Kind.SHOULDER:
			base = 0.26
		CatchState.Kind.JUMP:
			base = 0.32
		CatchState.Kind.ONE_HAND, CatchState.Kind.DIVE:
			base = 0.40
	base *= lerpf(1.45, 0.7, clampf((catching - 55) / 44.0, 0.0, 1.0))
	match style:
		FC.CATCH_RAC:
			base *= 0.9
		FC.CATCH_POSSESSION:
			base *= 0.8
	match timing:
		CatchState.Grade.PERFECT:
			base *= 0.8
		CatchState.Grade.EARLY, CatchState.Grade.LATE:
			base *= 1.25
	return base
