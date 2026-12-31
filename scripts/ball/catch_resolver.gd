class_name CatchResolver
extends RefCounted
## Decides who gets a pass and what he does with it.
##
## Whoever gets his hands to the ball first makes the play on it. In flight
## that is whoever the ball reaches first (`can_touch`, `arrival_key`); when
## it comes down untouched it is whoever is nearest (`at_arrival`). A receiver
## catches it or drops it. A defender picks it off, knocks it down or misses,
## and a miss leaves the ball for the next man.

static var REACH := 1.8     # the furthest a ball can land from a man and still be stretched for
static var CONTEST := 2.2   # a defender this near the catch makes it harder
static var HANDS := 0.9     # how close the ball has to pass the man it was thrown to
static var HANDS_ATTACK := 1.3  # the same man coming back up the ball's path to meet it
static var HANDS_DEF := 0.7  # a defender, who has to find the ball first
static var HANDS_DEF_JUMP := 0.9 # a defender who has gone up for it
static var HANDS_DIVE := 1.5  # a receiver laid out for it
static var BEHIND_DEF := 0.85  # a defender gets a hand to one he is not square to more easily than a receiver catches it
static var BEHIND := 0.45   # the share of his reach a man has for a ball coming from behind him
static var PERFECT_BONUS := 0.015  # what calling a catch at the right moment adds to its chance
static var MISTIMED_COST := 0.03  # and what calling it far too early or too late takes away
static var TAP_TIME := 0.3      # a receiver this close (in seconds) to going out has to get his feet down
## The chance a big hit knocks out a ball that is not yet put away, by the catch that was called.
static var JAR_LOOSE := {FC.CATCH_NONE: 0.18, FC.CATCH_AGGRESSIVE: 0.22, FC.CATCH_RAC: 0.32, FC.CATCH_POSSESSION: 0.05}
static var JAR_PLAIN := 0.35    # the share of that for an ordinary tackle
static var CUT_REACH := 0.45  # how far from its path a defender can plan to take a ball
static var CUT_LATE := 0.12  # seconds behind the ball he may look to be and still try for it
static var REACH_TIME := 0.2  # he gets his hands up this long before the ball arrives
static var NEAR_PATH := 2.0  # a ball that will pass this close is coming his way
const CUT_STEP := 0.03      # seconds between the points on its path he considers
static var IN_HAND := 0.15  # a ball this fresh is still at the line: nobody can play it yet
static var CONTESTED_INT := 0.4  # share of a clean interception chance when the receiver is there too
static var CONTESTED_DEFLECT := 0.5
static var FIRST_BY := 0.25  # how much nearer a defender must be to beat the receiver to a landing ball
## Ball skills: what a defender does with a pass he gets to. An ordinary
## defensive back's rating, and what each point above or below it adds to his
## chance of catching one and of getting a hand on one.
static var BALL_PAR := 74.0
static var BALL_INT := 0.008
static var BALL_DEFLECT := 0.004
static var IN_FLIGHT_INT := 0.44  # an ordinary defensive back holds a ball that comes straight to him this often,
static var IN_FLIGHT_DEFLECT := 0.36 # and knocks it down this often when he does not
static var SWAT := 0.75         # a person's swat at one he has got to: how often it comes off
static var SWAT_CONTESTED := 0.6  # and with the receiver there too
static var FIRST_INT := 0.39    # first to a ball coming down beside the receiver: how often he catches it,
static var FIRST_ALONE := 0.5   # with nobody else near it,
static var FIRST_DEFLECT := 0.40  # and how often he knocks it away
static var DROPPED_INT := 0.26  # one the receiver could not hold: how often the man on him comes up with it
## A hit on a man still putting the ball away. Hitting counts for most of it
## and how well he was covered for the rest; an ordinary defensive back's mix
## of the two, and what each point either side of it is worth.
static var JAR_HIT := 0.6
static var JAR_PAR := 74.0
static var JAR_STEP := 0.035


## Where the ball is put. One that is high goes over a man between the passer
## and the receiver, and one that is low is out of reach of a man on the far
## side of him. Put the wrong way it is easier for him than one at the chest.
static var PLACED_BEST := 0.12  # what a defender's play on it is worth when it is put where he is not,
static var PLACED_WORST := 2.6  # and when it is put where he is
static var PLACED_TIGHT := 0.5  # yards: nobody can throw it past a man this close to him,
static var PLACED_ROOM := 1.1   # and it takes this much to do it as well as it can be done
static var PLACED_COST := 0.05  # a receiver holds on to fewer of them


## The share of his play on the ball that is left to a defender at `d_pos`,
## for a pass from `from` that was put `height` and comes down at `spot`.
static func placed_share(d_pos: Vector3, spot: Vector3, from: Vector3, height: int) -> float:
	if height == FC.LEVEL or from == Vector3.INF:
		return 1.0
	var off := Steering.flat(d_pos - spot)
	var dist := off.length()
	if dist < 0.01:
		return 1.0
	var beyond := off.dot(Steering.flat(spot - from).normalized()) / dist     # 1 on the far side, -1 on the near one
	var beaten := -beyond if height == FC.HIGH else beyond
	return lerpf(1.0, lerpf(PLACED_WORST, PLACED_BEST, (beaten + 1.0) * 0.5), clampf((dist - PLACED_TIGHT) / (PLACED_ROOM - PLACED_TIGHT), 0.0, 1.0))


## How close the ball has to come for a man to get his hands on it.
##   target     he is the man it was thrown to
##   attacking  and he is going up to get it (an aggressive catch)
##   ball_pos   where the ball is: a man reaches less far behind him than in
##              front. Left out, it is his reach in front.
static func hands(p: Player, target: bool, attacking: bool = false, ball_pos: Vector3 = Vector3.INF) -> float:
	var h := HANDS_DEF_JUMP if p.jump_t > 0.0 else HANDS_DEF
	if target:
		h = HANDS_ATTACK if attacking else HANDS
		if p.dive_t > 0.0:
			h = HANDS_DIVE
	if ball_pos != Vector3.INF:
		h *= facing_share(p.forward(), p.position, ball_pos, BEHIND if target else BEHIND_DEF)
	return h


## The share of his reach a man facing `fwd` has toward a ball at `ball_pos`:
## all of it in front and to the side, falling to BEHIND straight behind him.
static func facing_share(fwd: Vector3, pos: Vector3, ball_pos: Vector3, behind: float = BEHIND) -> float:
	var to := Steering.flat(ball_pos - pos)
	if to.length() < 0.05:
		return 1.0
	return lerpf(1.0, behind, clampf(-to.normalized().dot(fwd), 0.0, 1.0))


## True if the ball is somewhere this man's hands can get to. `h` is from
## `hands`. A man who has jumped also reaches higher (see Player.reach_height).
static func can_touch(p: Player, ball_pos: Vector3, h: float) -> bool:
	return ball_pos.y <= p.reach_height() and FieldGeo.hdist(p.position, ball_pos) <= h


## The same question about a man who will be at `pos` facing `fwd`, reaching
## `base` in front of him and `top` high.
static func touches(pos: Vector3, fwd: Vector3, base: float, top: float, ball_pos: Vector3, behind: float = BEHIND) -> bool:
	return ball_pos.y <= top and FieldGeo.hdist(pos, ball_pos) <= base * facing_share(fwd, pos, ball_pos, behind)


## Where a defender can get in front of a pass: the first point on its path,
## low enough to catch, that he can reach before the ball does, or failing
## that the one he would be least late to, if it is close. Returns
## {"point": Vector3, "time": seconds until the ball is there}, or an empty
## dictionary if it is out of his reach all the way.
static func cut_off(p: Player, ball: Ball) -> Dictionary:
	if ball.checked.has(p):
		return {}           # he has had his go at it
	if ball.height == FC.LOW and ball.target != null and Steering.flat(p.position - ball.target.position).dot(Steering.flat(ball.vel)) > 0.0:
		return {}           # it is down at the feet of a man who is in his way
	var left := ball.time_left()
	var s := maxf(IN_HAND - ball.t, 0.0)
	var best := {}
	var least := CUT_LATE
	while s <= left:
		var at := ball.point_in(s)
		if at.y <= Player.STAND_REACH:
			var to := Steering.flat(at - p.position)
			var short := to.limit_length(maxf(to.length() - CUT_REACH, 0.0))
			var late := p.time_to(short) - s
			if late < least:
				least = late
				best = {"point": Vector3(at.x, 0.0, at.z), "time": s}
				if late <= 0.0:
					return best
		s += CUT_STEP
	return best


## True if the rest of a pass goes close by where he is standing, low enough
## to play.
static func passes_near(p: Player, ball: Ball) -> bool:
	var left := ball.time_left()
	var s := 0.0
	while s <= left:
		var at := ball.point_in(s)
		if at.y <= Player.STAND_REACH and FieldGeo.hdist(p.position, at) < NEAR_PATH:
			return true
		s += CUT_STEP
	return false


## Where a pass will come to his hands in the next moment, or Vector3.INF if it will not.
static func about_to_arrive(p: Player, ball: Ball) -> Vector3:
	var left := minf(ball.time_left(), REACH_TIME)
	var s := 0.0
	while s <= left:
		var at := ball.point_in(s)
		if can_touch(p, at, HANDS_DEF_JUMP):
			return at
		s += CUT_STEP
	return Vector3.INF


## The velocity that gets him to a `cut_off` point with the ball, without
## running through it if he is there early.
static func cut_velocity(p: Player, cut: Dictionary) -> Vector3:
	var to := Steering.flat(cut["point"] - p.position)
	var dist := to.length()
	if dist < 0.15:
		return Vector3.ZERO
	var need := dist / maxf(cut["time"], 0.05) * 1.3
	return to / dist * minf(maxf(need, dist * 4.0), p.top_speed())


## Orders the men who can touch the ball on the same tick: the smaller the
## key, the sooner the ball got to him. `dir` is the ball's direction over the
## ground. A man further back up its path, or reaching further, is first.
static func arrival_key(p: Player, ball_pos: Vector3, dir: Vector3, h: float) -> float:
	var rel := Steering.flat(p.position - ball_pos)
	var along := rel.dot(dir)
	var side := (rel - dir * along).length()
	return along - sqrt(maxf(h * h - side * side, 0.0))


## How much harder the defenders around `spot` make a catch there.
static func pressure(spot: Vector3, defenders: Array[Player], height: int = FC.LEVEL, from: Vector3 = Vector3.INF) -> float:
	var pen := 0.0
	for d: Player in defenders:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if d.ball_play == FC.PLAY_RECEIVER:
			continue        # he is waiting to hit him, not fighting for the ball
		var dd := FieldGeo.hdist(d.position, spot)
		if dd >= CONTEST:
			continue
		var w := 1.0
		if d.ball_play == FC.PLAY_SWAT:
			w = 1.3
		elif d.ball_play == FC.PLAY_INT:
			w = 0.7         # eyes on the ball, not on the man
		w *= placed_share(d.position, spot, from, height)
		pen += (1.0 - dd / CONTEST) * (0.34 + (DefenderBrain.cover_skill(d) - 70) * 0.006) * w
	return pen


## The receiver's chance of holding on.
##   rd      how far the ball is from him
##   pen     from `pressure`
##   style   FC.CATCH_*
##   timing  how well that catch was called (CatchState.Grade): a mistimed
##           call is worth less of what its catch gives and takes
static func receiver_chance(recv: Player, rd: float, pen: float, style: int = FC.CATCH_NONE, timing: int = CatchState.Grade.NONE) -> float:
	var base := 0.52 + recv.data.catching * 0.0044
	var stretch := pow(rd / REACH, 2.0) * 0.3
	var share := CatchPlan.grade_share(timing)
	match style:
		FC.CATCH_AGGRESSIVE:
			base -= 0.04 * share            # a harder catch than it needs to be when nobody is there
			pen *= lerpf(1.0, 0.55, share)
		FC.CATCH_RAC:
			pen *= lerpf(1.0, 1.35, share)  # already looking upfield: fine in space, bad in a crowd
		FC.CATCH_POSSESSION:
			base += 0.06 * share
			pen *= lerpf(1.0, 0.75, share)
			stretch *= lerpf(1.0, 0.5, share)
	match timing:
		CatchState.Grade.PERFECT:
			base += PERFECT_BONUS
		CatchState.Grade.EARLY, CatchState.Grade.LATE:
			base -= MISTIMED_COST
	return clampf(base - stretch - pen, 0.03, 0.99)


## How near the dice have to fall to his chance for the ball to be bobbled
## rather than cleanly caught or cleanly dropped. Poor hands and a crowd make
## more of them.
static func bobble_band(recv: Player, pen: float) -> float:
	return 0.008 + (99 - recv.data.catching) * 0.0006 + pen * 0.03


## A catch near the edge of the field: {"out": he is already over the line,
## "tap": he is about to be, and has to get his feet down first, "chance":
## of doing that}.
static func feet_in(recv: Player, style: int, timing: int) -> Dictionary:
	var mx := FC.HALF_WIDTH - absf(recv.position.x)
	var mz := recv.position.z + FC.GOAL_Z + FC.END_DEPTH
	var out := {"out": mx < 0.05 or mz < 0.05, "tap": false, "chance": 1.0}
	if out["out"]:
		out["chance"] = 0.0
		return out
	var ox := recv.vel.x * signf(recv.position.x)
	var oz := -recv.vel.z
	var left := INF
	if ox > 0.5:
		left = minf(left, mx / ox)
	if oz > 0.5:
		left = minf(left, mz / oz)
	if left >= TAP_TIME:
		return out
	out["tap"] = true
	var c := 0.42 + 0.3 * clampf(left / TAP_TIME, 0.0, 1.0)
	c += (recv.data.catching - 75) * 0.006 + (recv.data.agility - 80) * 0.004
	match style:
		FC.CATCH_POSSESSION:
			c += 0.2            # the ball and his feet are all he is thinking about
		FC.CATCH_RAC:
			c -= 0.2            # he is looking upfield, and there is none
		FC.CATCH_AGGRESSIVE:
			c -= 0.05
	match timing:
		CatchState.Grade.PERFECT:
			c += 0.08
		CatchState.Grade.EARLY, CatchState.Grade.LATE:
			c -= 0.1
	out["chance"] = clampf(c, 0.05, 0.97)
	return out


## The chance a tackle that lands before the ball is put away knocks it out.
##   big_hit  a tackle a person chose to make as a hit
static func jar_chance(recv: Player, d: Player, style: int, big_hit: bool) -> float:
	var c: float = JAR_LOOSE[style]
	if not big_hit:
		c *= JAR_PLAIN
	c *= lerpf(1.35, 0.6, clampf((recv.data.catching - 60) / 39.0, 0.0, 1.0))
	c *= hit_factor(d)
	if d.hit_on_catch:
		c *= 1.0 + TIMED_HIT * timed(d)
	var st := recv.grab
	if st.bobble:
		c *= 1.7
	match st.kind:
		CatchState.Kind.ONE_HAND, CatchState.Kind.JUMP:
			c *= 1.25
	# The longer he has had it the tighter he has it.
	c *= 1.0 - 0.5 * clampf(st.t / maxf(st.secure + st.bobble_t, 0.05), 0.0, 1.0)
	return clampf(c, 0.0, 0.9)


## How much more or less often than an ordinary defensive back this man's hit
## knocks a ball out before it is put away.
static func hit_factor(d: Player) -> float:
	var hit := d.data.hit_power * JAR_HIT + DefenderBrain.cover_skill(d) * (1.0 - JAR_HIT)
	return clampf(1.0 + (hit - JAR_PAR) * JAR_STEP, 0.3, 2.2)


## What a person's timing adds to the play he called for: all of it for a
## perfect press, some for a good one, and nothing for one that was early or
## late. Holding the button from the throw on is early: it is worth what it
## always was.
static var TIMED_INT := 0.35  # that share more picks,
static var TIMED_SWAT := 0.12  # this much more of a chance to knock it down
static var TIMED_LEAP := 8.5  # yards a second he can change his way by as he leaves the ground,
static var TIMED_HIT := 0.6  # and that share more balls hit loose

static func timed(d: Player) -> float:
	match d.ball_timing:
		CatchState.Grade.PERFECT:
			return 1.0
		CatchState.Grade.GOOD:
			return 0.4
	return 0.0


## How far a defender's ball skills are above or below an ordinary defensive
## back's, in rating points.
static func ball_edge(d: Player) -> float:
	return d.data.ball_skills - BALL_PAR


## A defender the ball has reached on its way. Returns "", "deflect" or "interception".
##   contested  the receiver is right there going for it too, so the defender
##              has a hand in the way rather than a clean look at it
##   share      from `placed_share`
static func in_flight(d: Player, rng: RandomNumberGenerator, contested: bool = false, share: float = 1.0) -> String:
	var edge := ball_edge(d)
	var clean_int := maxf(0.03, IN_FLIGHT_INT + edge * BALL_INT)
	var p_int := clean_int
	var p_def := maxf(0.05, IN_FLIGHT_DEFLECT + edge * BALL_DEFLECT)
	if contested:
		p_int *= CONTESTED_INT
		p_def *= CONTESTED_DEFLECT
	# A person who called the right play and got there first loses less to
	# the receiver's hands than a defender who is only in the way.
	match d.ball_play:
		FC.PLAY_INT:
			p_int = minf(clean_int * 1.6 * (1.0 + TIMED_INT * timed(d)), 0.9) * (0.6 if contested else 1.0)
			p_def = 0.08
		FC.PLAY_SWAT:
			p_int = 0.0
			p_def = clampf((SWAT_CONTESTED if contested else SWAT) + edge * BALL_DEFLECT + TIMED_SWAT * timed(d), 0.2, 0.95)
		FC.PLAY_RECEIVER:
			return ""
	p_int *= share
	p_def *= share
	var r := rng.randf()
	if r < p_int:
		return "interception"
	if r < p_int + p_def:
		return "deflect"
	return ""


## The ball has come down (or the receiver has got his hands to it) at `spot`.
## Returns {"result": "catch" | "incomplete" | "interception", "by": Player or null,
## "reach": how far the receiver was from the ball, "chance": his catch
## probability, "first": whoever had the first play on it, "broken_by": the
## defender who knocked it away, or null if it was simply dropped or missed,
## "bobble": he did not take it or lose it cleanly}.
##   style       how the receiver is going for it (FC.CATCH_*)
##   played      men who have already had their go at this pass
##   recv_first  the ball reached the receiver before anyone else, however near they are
##   timing      how well the catch was called (CatchState.Grade)
##   height      where it was put (FC.LEVEL, HIGH or LOW), and `from`: where it was thrown from
static func at_arrival(recv: Player, spot: Vector3, defenders: Array[Player], rng: RandomNumberGenerator,
		style: int = FC.CATCH_NONE, played: Dictionary = {}, recv_first: bool = false, timing: int = CatchState.Grade.NONE,
		height: int = FC.LEVEL, from: Vector3 = Vector3.INF) -> Dictionary:
	var out := {"result": "incomplete", "by": null, "reach": -1.0, "chance": 0.0, "first": null, "broken_by": null, "bobble": false}
	if absf(spot.x) > FC.HALF_WIDTH - 0.15 or spot.z < -(FC.GOAL_Z + FC.END_DEPTH) + 0.15:
		return out

	var rd := INF
	if recv != null and recv.act == Player.Act.FREE:
		rd = FieldGeo.hdist(recv.position, spot)

	# The nearest defender who has not had his go at it yet.
	var best_def: Player = null
	var best_dd := INF
	for d: Player in defenders:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if played.has(d) or d.ball_play == FC.PLAY_RECEIVER:
			continue
		var dd := FieldGeo.hdist(d.position, spot)
		if dd < CONTEST and dd < best_dd:
			best_dd = dd
			best_def = d
	var best_c := 0.0 if best_def == null else 1.0 - best_dd / CONTEST
	var pen := pressure(spot, defenders, height, from)
	var share := 1.0 if best_def == null else placed_share(best_def.position, spot, from, height)
	best_c *= share
	var in_reach := rd <= REACH
	out["reach"] = rd

	# A defender who is clearly nearer the ball than the receiver plays it first.
	var def_first := not recv_first and best_def != null and best_dd <= REACH and best_dd + FIRST_BY / share < rd
	if def_first:
		out["first"] = best_def
		var res := _first_play(best_def, best_c, not in_reach, rng)
		if res != "":
			out["result"] = res
			out["by"] = best_def
			if res == "incomplete":
				out["broken_by"] = best_def
			return out
	elif in_reach:
		out["first"] = recv

	if in_reach:
		var p := receiver_chance(recv, rd, pen, style, timing) - (0.0 if height == FC.LEVEL else PLACED_COST)
		out["chance"] = p
		var roll := rng.randf()
		# A near thing either way is not clean: it is bobbled first.
		out["bobble"] = absf(roll - p) < bobble_band(recv, pen)
		if roll < p:
			out["result"] = "catch"
			out["by"] = recv
			return out
		if best_def != null and best_dd <= HANDS_ATTACK and roll < receiver_chance(recv, rd, 0.0, style, timing):
			out["broken_by"] = best_def     # he had it but for the man on him

	# Dropped, or nobody's: a defender who has not played it yet may come up with it.
	if best_def != null and not def_first:
		var edge := ball_edge(best_def)
		var p_int := best_c * maxf(0.02, DROPPED_INT + edge * BALL_INT * 0.5)
		if not in_reach:
			p_int = best_c * clampf(FIRST_ALONE + edge * BALL_INT, 0.05, 0.9)
		match best_def.ball_play:
			FC.PLAY_INT:
				p_int *= 1.6 * (1.0 + TIMED_INT * timed(best_def))
			FC.PLAY_SWAT:
				p_int = 0.0
		if rng.randf() < p_int:
			out["result"] = "interception"
			out["by"] = best_def
			out["broken_by"] = null
	return out


## A defender with the first go at a ball that is coming down. Returns "",
## "incomplete" (he knocked it away) or "interception". `alone` = the
## receiver is nowhere near it.
static func _first_play(d: Player, c: float, alone: bool, rng: RandomNumberGenerator) -> String:
	var edge := ball_edge(d)
	var p_int := c * (clampf(FIRST_ALONE + edge * BALL_INT, 0.05, 0.9) if alone else maxf(0.02, FIRST_INT + edge * BALL_INT * 0.75))
	var p_def := c * maxf(0.05, FIRST_DEFLECT + edge * BALL_DEFLECT)
	match d.ball_play:
		FC.PLAY_INT:
			p_int = minf(p_int * 1.6 * (1.0 + TIMED_INT * timed(d)), 0.95)
			p_def *= 0.3
		FC.PLAY_SWAT:
			p_int = 0.0
			p_def = c * minf(0.9 + TIMED_SWAT * timed(d), 1.0)
	var r := rng.randf()
	if r < p_int:
		return "interception"
	if r < p_int + p_def:
		return "incomplete"
	return ""
