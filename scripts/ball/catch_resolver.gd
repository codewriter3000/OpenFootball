class_name CatchResolver
extends RefCounted
## Decides who gets a pass and what he does with it.
##
## Whoever gets his hands to the ball first makes the play on it. In flight
## that is whoever the ball reaches first (`can_touch`, `arrival_key`); when
## it comes down untouched it is whoever is nearest (`at_arrival`). A receiver
## catches it or drops it. A defender picks it off, knocks it down or misses,
## and a miss leaves the ball for the next man.

const REACH := 1.8          # the furthest a ball can land from a man and still be stretched for
const CONTEST := 2.2        # a defender this near the catch makes it harder
const HANDS := 0.9          # how close the ball has to pass the man it was thrown to
const HANDS_ATTACK := 1.3   # the same man coming back up the ball's path to meet it
const HANDS_DEF := 0.7      # a defender, who has to find the ball first
const HANDS_DEF_JUMP := 0.9 # a defender who has gone up for it
const CUT_REACH := 0.45     # how far from its path a defender can plan to take a ball
const CUT_LATE := 0.12      # seconds behind the ball he may look to be and still try for it
const REACH_TIME := 0.2     # he gets his hands up this long before the ball arrives
const NEAR_PATH := 2.0      # a ball that will pass this close is coming his way
const CUT_STEP := 0.03      # seconds between the points on its path he considers
const IN_HAND := 0.15       # a ball this fresh is still at the line: nobody can play it yet
const CONTESTED_INT := 0.4  # share of a clean interception chance when the receiver is there too
const CONTESTED_DEFLECT := 0.5
const FIRST_BY := 0.25      # how much nearer a defender must be to beat the receiver to a landing ball


## How close the ball has to come for a man to get his hands on it.
##   target     he is the man it was thrown to
##   attacking  and he is going up to get it (an aggressive catch)
static func hands(p: Player, target: bool, attacking: bool = false) -> float:
	if target:
		return HANDS_ATTACK if attacking else HANDS
	return HANDS_DEF_JUMP if p.jump_t > 0.0 else HANDS_DEF


## True if the ball is somewhere this man's hands can get to. `h` is from
## `hands`. A man who has jumped also reaches higher (see Player.reach_height).
static func can_touch(p: Player, ball_pos: Vector3, h: float) -> bool:
	return ball_pos.y <= p.reach_height() and FieldGeo.hdist(p.position, ball_pos) <= h


## Where a defender can get in front of a pass: the first point on its path,
## low enough to catch, that he can reach before the ball does, or failing
## that the one he would be least late to, if it is close. Returns
## {"point": Vector3, "time": seconds until the ball is there}, or an empty
## dictionary if it is out of his reach all the way.
static func cut_off(p: Player, ball: Ball) -> Dictionary:
	if ball.checked.has(p):
		return {}           # he has had his go at it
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
static func pressure(spot: Vector3, defenders: Array[Player]) -> float:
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
		pen += (1.0 - dd / CONTEST) * (0.34 + (DefenderBrain.cover_skill(d) - 70) * 0.006) * w
	return pen


## The receiver's chance of holding on.
##   rd     how far the ball is from him
##   pen    from `pressure`
##   style  FC.CATCH_*
static func receiver_chance(recv: Player, rd: float, pen: float, style: int = FC.CATCH_NONE) -> float:
	var base := 0.52 + recv.data.catching * 0.0044
	var stretch := pow(rd / REACH, 2.0) * 0.3
	match style:
		FC.CATCH_AGGRESSIVE:
			base -= 0.04        # a harder catch than it needs to be when nobody is there
			pen *= 0.55
		FC.CATCH_RAC:
			pen *= 1.35         # already looking upfield: fine in space, bad in a crowd
		FC.CATCH_POSSESSION:
			base += 0.06
			pen *= 0.75
			stretch *= 0.5
	return clampf(base - stretch - pen, 0.03, 0.99)


## A defender the ball has reached on its way. Returns "", "deflect" or "interception".
##   contested  the receiver is right there going for it too, so the defender
##              has a hand in the way rather than a clean look at it
static func in_flight(d: Player, rng: RandomNumberGenerator, contested: bool = false) -> String:
	var clean_int := maxf(0.03, 0.24 + (DefenderBrain.cover_skill(d) - 60) * 0.008)
	var p_int := clean_int
	var p_def := 0.36
	if contested:
		p_int *= CONTESTED_INT
		p_def *= CONTESTED_DEFLECT
	# A person who called the right play and got there first loses less to
	# the receiver's hands than a defender who is only in the way.
	match d.ball_play:
		FC.PLAY_INT:
			p_int = minf(clean_int * 1.6, 0.9) * (0.6 if contested else 1.0)
			p_def = 0.08
		FC.PLAY_SWAT:
			p_int = 0.0
			p_def = 0.6 if contested else 0.75
		FC.PLAY_RECEIVER:
			return ""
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
## defender who knocked it away, or null if it was simply dropped or missed}.
##   style       how the receiver is going for it (FC.CATCH_*)
##   played      men who have already had their go at this pass
##   recv_first  the ball reached the receiver before anyone else, however near they are
static func at_arrival(recv: Player, spot: Vector3, defenders: Array[Player], rng: RandomNumberGenerator,
		style: int = FC.CATCH_NONE, played: Dictionary = {}, recv_first: bool = false) -> Dictionary:
	var out := {"result": "incomplete", "by": null, "reach": -1.0, "chance": 0.0, "first": null, "broken_by": null}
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
	var pen := pressure(spot, defenders)
	var in_reach := rd <= REACH
	out["reach"] = rd

	# A defender who is clearly nearer the ball than the receiver plays it first.
	var def_first := not recv_first and best_def != null and best_dd <= REACH and best_dd + FIRST_BY < rd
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
		var p := receiver_chance(recv, rd, pen, style)
		out["chance"] = p
		var roll := rng.randf()
		if roll < p:
			out["result"] = "catch"
			out["by"] = recv
			return out
		if best_def != null and best_dd <= HANDS_ATTACK and roll < receiver_chance(recv, rd, 0.0, style):
			out["broken_by"] = best_def     # he had it but for the man on him

	# Dropped, or nobody's: a defender who has not played it yet may come up with it.
	if best_def != null and not def_first:
		var p_int := best_c * (0.20 + (DefenderBrain.cover_skill(best_def) - 70) * 0.004)
		if not in_reach:
			p_int = best_c * 0.5
		match best_def.ball_play:
			FC.PLAY_INT:
				p_int *= 1.6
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
	var p_int := c * (0.5 if alone else 0.30 + (DefenderBrain.cover_skill(d) - 70) * 0.006)
	var p_def := c * 0.40
	match d.ball_play:
		FC.PLAY_INT:
			p_int = minf(p_int * 1.6, 0.95)
			p_def *= 0.3
		FC.PLAY_SWAT:
			p_int = 0.0
			p_def = c * 0.9
	var r := rng.randf()
	if r < p_int:
		return "interception"
	if r < p_int + p_def:
		return "incomplete"
	return ""
