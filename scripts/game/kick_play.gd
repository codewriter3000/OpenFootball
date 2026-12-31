class_name KickPlay
extends RefCounted
## One kick, from the moment the teams line up for it until the ball is dead.
## The match makes one for every play from a kicking formation and hands it the
## ball while its phase is KICK. Everything about a kick that is not true of
## other plays is here: the meter and the aim, the block, the flight and the
## bounce, who may touch it, and what the end of it means.
##
## It starts out HELD (or on a tee), goes AWAY off the foot, and is LOOSE when
## it has been blocked or dropped and either side may have it. Once somebody
## has it under his arm it is an ordinary run: a return for the receivers, or a
## carry for the kicking side if it was blocked behind the line.

enum Stage { READY, HELD, AWAY, LOOSE, RUN, DONE }

const POSTS_Z := -(FC.GOAL_Z + FC.END_DEPTH)
static var HOLD := 1.2           # seconds from the snap until a place kick is down and spun
static var SWING := 0.16         # from the last press to the ball leaving the foot
static var AIM_RATE := 0.5       # radians a second the aim turns
static var AIM_MOST := {"place": 0.4, "drop": 0.4, "punt": 0.75, "pooch": 0.75, "rugby": 0.75, "deep": 0.45, "squib": 0.5, "onside": 0.9}
static var LONG_FROM := 28.0     # a try at goal gets harder from here on,
static var LONG_STEP := 0.035    # by this much a yard,
static var VERY_LONG := 50.0     # and three times that beyond here
static var DROP_HARD := 1.35
static var RUGBY_HARD := 1.15
static var TOO_LATE := 2.3       # seconds after the snap from which the holder is just a man with the ball
static var SET_OFF := 0.95       # seconds before the cover on a kickoff is on its way
static var FREE_AT := 10.0       # yards a kickoff has to go before the kicking side may have it

## Getting a hand on it. It is luck: any kick somebody is rushing can be
## blocked, and none of them often. What makes it likelier is a rusher who is
## clearly better than the man in front of him, and most of all one with
## nobody in front of him.
static var BLOCK_LUCK := {"punt": 0.003, "goal": 0.005}  # the chance with nobody outmatched,
static var BLOCK_CLEAR := 8.0    # a rusher this many rating points better than his blocker is a mismatch,
static var BLOCK_STEP := {"punt": 0.0008, "goal": 0.0005}  # and each point past that is worth this much more
static var BLOCK_EDGE := 30.0    # but no more points than this, for any one man
static var BLOCK_FREE := 38.0    # how many points better it counts as if nobody has him
static var BLOCK_MOST := 0.25
static var BLOCK_ROOM := 7.0     # yards from the ball's way out: a man further off is not rushing it
static var BLOCK_ARMS := 2.7     # how high he gets his hands,
static var BLOCK_PACE := 24.0    # and how fast the ball gets to them, in yards a second

## Fielding it.
static var HANDS := 1.15         # yards from the returner a ball can be caught at,
static var HANDS_HIGH := 2.3     # and how high
static var MUFF := 0.014         # how often a ball that is simply caught is dropped,
static var MUFF_HANDS := 0.0006  # more for each point of catching under 80,
static var MUFF_CROWD := 0.025   # and with somebody on top of him who has not signalled
static var MUFF_BOUNCE := 0.05   # and off a bounce
static var CROWD := 2.0
static var LET_GO := 7.0         # a punt coming down inside this is left to bounce,
static var KNEEL := -1.5         # and a kickoff caught this deep in the end zone is not brought out
static var FAIR_ROOM := -0.3     # a computer's returner signals when the first man gets there within this of the ball

## A ball on the ground.
static var GRAB := 0.95          # how near a man has to be to fall on it,
static var GRAB_AGAIN := 0.25    # how long before he can try again,
static var SURPRISED := 0.92     # seconds before a team that did not expect an onside kick goes for it
static var GRAB_CHANCE := 0.5    # and how often he comes up with it
static var SCOOP_ROOM := 3.2     # with nobody nearer than this he picks it up and runs
static var DOWNED_NEAR := 1.0    # a punt is downed by a man this close to it

var g: FootballMatch
var how := ""                    # PlayData.how
var fake := false                # it only looks like a kick
var seems: PlayData              # the kick it is, or looks like
var crossed := Vector2.INF       # a try at goal: where it crossed the line of the posts
var stage: int = Stage.READY
var meter: KickMeter
var aim := 0.0                   # radians right of where it would go by itself
var kicker: Player = null        # whose foot it is
var returner: Player = null      # who is back for it
var catcher: Player = null       # the same, for as long as he means to catch it
var lets_it_go := false
var fair := false                # he has waved for a fair catch
var fair_t := 0.0                # and this long ago
var from := Vector3.ZERO         # where it was kicked
var away_t := 0.0                # seconds since then
var distance := 0.0              # a try at goal: yards from the kick to the posts
var blocked_by: Player = null
var touched := false             # the receiving side has touched it: anybody may have it
var muffed := false
var doink := false               # it hit an upright or the bar
var verdict := ""                # a try at goal: "good", "wide" or "short"
var fielded := NAN               # yard line it was picked up at, in the kicking side's yards
var hang := 0.0
var ending := ""                 # how it finished: see PlayResult.ending
var _hand: Player = null         # it is on its way into this man's hands,
var _hand_at := 0.0              # and gets there this long after it was kicked
var _swing := -1.0
var _keep: Array = [0.0, 0.0]
var _bounces := 0
var _grab_cd := {}               # who has just missed it, and until when
var _old := {}                   # what everybody was doing before the ball came loose
var _was := Vector3.ZERO
var _came_out := false           # the man returning it has been out of his end zone
var _coming := false             # the kicker is on his way to a ball on the ground


func _init(game: FootballMatch) -> void:
	g = game
	how = g.play.how
	fake = not g.play.is_kick()
	seems = g.play
	if fake:
		seems = g.specials["punt" if g.play.unit == "punt" else ("pat" if g.drive.is_try else "field_goal")]
	kicker = g.off_by_role["RB" if g.play.unit == "fg" else "QB"]
	meter = KickMeter.new(kicker.data.kick_acc, difficulty())
	if g.def_play.unit in ["punt_return", "punt_block", "punt_safe", "kick_return", "hands"]:
		returner = g.def_by_role[SpecialTeams.RETURNER]


func is_punt() -> bool:
	return seems.kind == "punt"


func is_kickoff() -> bool:
	return seems.kind == "kickoff"


## True for a kick at the posts.
func at_goal() -> bool:
	return seems.kind in ["field_goal", "pat"]


## Held on the ground for him, or on a tee.
func placed() -> bool:
	return how == "place" or is_kickoff()


## True while there is a meter to show: before the kick, and for a moment after.
func shows_meter() -> bool:
	return stage in [Stage.READY, Stage.HELD] or (stage == Stage.AWAY and away_t < 1.0)


## True once his leg is on its way through it.
func swinging() -> bool:
	return stage == Stage.HELD and _swing >= 0.0


## True while the side with the ball is still aiming.
func aiming() -> bool:
	return stage in [Stage.READY, Stage.HELD] and not meter.done()


# ------------------------------------------------------------------ the aim

## Where the ball is, or will be, when it is kicked.
func spot() -> Vector3:
	if stage == Stage.AWAY or stage == Stage.LOOSE or stage == Stage.DONE:
		return from
	if g.play.teed:
		return Vector3(g.ball_x, 0.13, g.los_z)
	if how == "place":
		return Vector3(g.ball_x, 0.13, g.los_z + KickResolver.SPOT)
	return kicker.position + Vector3(0.0, 0.45, -0.5)


## The way it is aimed: 0 straight upfield, positive to the right. A try at
## goal starts out aimed between the posts.
func yaw() -> float:
	if at_goal():
		var at := spot()
		return atan2(-at.x, at.z - POSTS_Z) + aim
	return g.play.aim + aim


## How hard this one is to hit cleanly, for the meter: 1 is a short place kick.
## The longer a try at goal the harder he has to go at it.
func difficulty() -> float:
	if at_goal():
		var far := KickResolver.kick_length(g.drive.ball_on, g.play.free)
		var hard := 1.0 + maxf(far - LONG_FROM, 0.0) * LONG_STEP + maxf(far - VERY_LONG, 0.0) * LONG_STEP * 2.0
		return hard * (DROP_HARD if how == "drop" else 1.0)
	return RUGBY_HARD if how == "rugby" else 1.0


func power_needed() -> float:
	if not at_goal():
		return -1.0
	return KickResolver.power_in(kicker.data, spot(), yaw() - aim, how == "drop", g.wind.push())


func turn(by: float, dt: float) -> void:
	var most: float = AIM_MOST.get(how, 0.4)
	aim = clampf(aim + by * AIM_RATE * dt, -most, most)


# ------------------------------------------------------------------ the kick

## The ball is snapped, or the kicker starts for a ball that is already down.
func begin() -> void:
	stage = Stage.HELD
	if placed():
		meter.press()
	if is_punt() and g.def_play.id == "special.punt_return":
		# The two on the outside are held up from the first step.
		for d: Player in g.defense:
			var job: Dictionary = g.def_play.assign.get(d.role, {})
			if job.get("type", "") == "man" and d != g.chaser:
				var w := KickBrains.Wall.new()
				w.target = g.off_by_role[job["target"]]
				w.jams = true
				d.brain = w


## Each tick that the match's phase is KICK.
func step(dt: float) -> void:
	match stage:
		Stage.HELD:
			_step_held(dt)
		Stage.AWAY:
			_step_away(dt)
		Stage.LOOSE:
			_step_loose(dt)


func _step_held(dt: float) -> void:
	var has := g.ball.state == Ball.S.HELD or g.play.teed
	if aiming() and not g.play.moves:
		turn(g.input.kick_aim(g), dt)
	if g.play.moves and has and kicker.position.z < g.los_z - 0.4:
		# Over the line with it: he has kept it, and it is a run.
		stage = Stage.DONE
		g.keep_kick()
		return
	if g.input.kick_pressed(g) and (placed() or has) and not meter.done():
		meter.press()
	meter.tick(dt)
	if placed() and meter.stage >= KickMeter.Stage.ACCURACY and not _coming:
		_coming = true
		kicker.brain = KickBrains.RunUp.new()
	if not meter.done() or not has:
		return
	if _swing < 0.0:
		if placed():
			if g.time < (0.0 if g.play.teed else HOLD) or FieldGeo.hdist(kicker.position, spot()) > 1.1:
				return
		_swing = 0.0
		kicker.play_timed("kick" if placed() else "punt", 0.6)
	_swing += dt
	if _swing >= SWING:
		_kick()


func _kick() -> void:
	from = spot()
	var miss := meter.miss()
	var hit := yaw()
	var v := Vector3.ZERO
	if at_goal():
		distance = from.z - POSTS_Z
		v = KickResolver.place_kick(kicker.data, from, hit, meter.power, miss, how == "drop")
	else:
		var out := KickResolver.long_kick(kicker.data, how, from, hit, meter.power, miss)
		v = out["vel"]
		_keep = out["keep"]
	stage = Stage.AWAY
	away_t = 0.0
	_was = from
	_hand = _who_blocks()
	if _hand != null:
		_into_his_hands(_hand)
		return
	g.ball.kick(from, v, g.wind.push())
	g.ball.keep = lerpf(_keep[0], _keep[1], g.rng.randf())
	g._note("%s kicked: power %.2f, off by %.2f, coming down at %s" % [how, meter.power, miss, g.ball.land_point])
	g.kicked.emit()
	if not at_goal():
		_send_everybody()


## The ball is in the air: the kicking side goes after it, and the others turn
## to block for the man underneath it.
func _send_everybody() -> void:
	var ball := g.ball
	var land := ball.land_point
	for p: Player in g.players:
		if not p.is_offense and p.engaged_with != null and p.act == Player.Act.FREE and g.def_play.unit == "punt_return":
			# He was being blocked: now it is he who does not let go.
			ReturnBlocks.hang_on(g, p)
			continue
		if p.is_offense and p.engaged_with != null and p.engaged_with.engaged_with == p and g.def_play.unit == "punt_return":
			p.block_target = null
			continue
		p.release_block()
		p.block_target = null
	var lanes: Array[Player] = []
	for o: Player in g.offense:
		if o != kicker:
			lanes.append(o)
	lanes.sort_custom(func(a: Player, b: Player) -> bool: return a.position.x < b.position.x)
	for i in lanes.size():
		var c := KickBrains.Cover.new()
		c.wait = SET_OFF if is_kickoff() and how != "onside" else 0.0
		c.lane = clampf(lerpf(-19.0, 19.0, float(i) / maxf(lanes.size() - 1, 1)) + land.x * 0.35, -23.0, 23.0)
		lanes[i].brain = c
	var back := KickBrains.Cover.new()      # the kicker is the last man
	back.lane = land.x * 0.5
	back.last = true
	kicker.brain = back
	if returner == null or returner.act != Player.Act.FREE:
		# Nobody was sent back for it: whoever is nearest goes.
		returner = null
		for d: Player in g.defense:
			if d.act == Player.Act.FREE and (returner == null or FieldGeo.hdist(d.position, land) < FieldGeo.hdist(returner.position, land)):
				returner = d
	var short := is_kickoff() and how != "deep"
	var near: Array[Player] = g.defense.duplicate()
	near.sort_custom(func(a: Player, b: Player) -> bool: return FieldGeo.hdist(a.position, land) < FieldGeo.hdist(b.position, land))
	for i in near.size():
		var d := near[i]
		if d == returner:
			d.brain = KickBrains.Under.new()
		elif short and i < 5:
			var l := KickBrains.Loose.new()
			if g.def_play.unit != "hands" and how == "onside":
				l.wait = SURPRISED      # they were on their way back to block
			d.brain = l
		else:
			var w := KickBrains.Wall.new()
			w.spot = FieldGeo.clamp_to_field(Vector3(lerpf(d.position.x, land.x, 0.55), 0.0, minf(land.z + 13.0 + (i % 3) * 5.0, g.los_z - 2.0)), 2.0)
			d.brain = w
	catcher = returner
	_judge()
	g.under_kick(returner)


## The returner, as soon as he can see where it is going: whether it is one to
## leave alone. A person who is steering him decides for himself.
func _judge() -> void:
	var to_goal := g.ball.land_point.z + FC.GOAL_Z
	lets_it_go = false
	if is_punt():
		lets_it_go = to_goal < LET_GO
	elif is_kickoff():
		lets_it_go = to_goal < -FC.END_DEPTH + 0.5
	if absf(g.ball.land_point.x) > FC.HALF_WIDTH + 0.5:
		lets_it_go = true
	catcher = null if lets_it_go else returner


func _steered() -> bool:
	return returner != null and g.chaser == returner and g.chaser_manual


# ------------------------------------------------------------- in the air

func _step_away(dt: float) -> void:
	away_t += dt
	var ball := g.ball
	if _hand != null:
		if away_t >= _hand_at:
			_blocked()
		return
	if at_goal():
		_watch_posts()
		_was = ball.position
		return
	if ball.landed != _bounces:
		_bounce()
	if fair:
		fair_t += dt
	hang = away_t if ball.landed == 0 else hang
	if _out_of_bounds() or _in_the_end_zone():
		return
	if returner != null and not (lets_it_go and not _steered()):
		catcher = returner
		if ball.landed == 0 and not fair and not g.is_human(g.def_input):
			_think_fair()
	if _field_it(dt):
		return
	if is_punt():
		_down_it()
	elif _may_recover():
		_scramble()
	if stage == Stage.AWAY and ball.vel.length() < 0.3 and ball.landed > 0:
		if is_punt() or not _may_recover():
			_finish("downed", ball.position)
	_was = ball.position


## A football comes up off the ground any way it likes.
func _bounce() -> void:
	var ball := g.ball
	_bounces = ball.landed
	ball.keep = lerpf(_keep[0], _keep[1], g.rng.randf())
	var side := g.rng.randf_range(-0.45, 0.45)
	ball.vel = ball.vel.rotated(Vector3.UP, side)
	if how == "onside" and _bounces <= 2:
		# Driven into the ground so that it hops up.
		ball.vel.y = g.rng.randf_range(2.5, 6.5)
	elif how == "squib" and _bounces <= 4:
		ball.vel.y = maxf(ball.vel.y, g.rng.randf_range(0.8, 2.8))
	ball.land_point = ball.falls_at(0.13)["at"]


## The men who could block this kick, and by how many rating points past an
## even match each has the better of whoever is on him: [Player, points].
func mismatches() -> Array:
	var out: Array = []
	if g.play.teed or g.play.free:
		return out
	for d: Player in g.defense:
		var job: Dictionary = g.def_play.assign.get(d.role, {}) if g.def_play != null else {}
		if job.get("type", "") != "rush" or d.act != Player.Act.FREE:
			continue
		if d.position.z > from.z + 1.0 or absf(d.position.x - from.x) > BLOCK_ROOM:
			continue
		out.append([d, clampf(_better(d) - BLOCK_CLEAR, 0.0, BLOCK_EDGE)])
	return out


## How much better a rusher is than the man in front of him.
func _better(d: Player) -> float:
	var o := d.engaged_with
	if o == null:
		for p: Player in g.offense:
			if p.block_target == d and p.act == Player.Act.FREE:
				o = p
	if o == null:
		return BLOCK_FREE
	# Men who are not linemen have not been taught to do it, but they are strong.
	return BlockSystem.pass_skill(d) - maxf(o.data.pass_block, o.data.strength - 8.0)


## The chance that this kick is blocked, for the men rushing it.
func block_chance(men: Array) -> float:
	if men.is_empty():
		return 0.0
	var what := "punt" if is_punt() else "goal"
	var c: float = BLOCK_LUCK[what]
	for m: Array in men:
		c += float(m[1]) * float(BLOCK_STEP[what])
	return minf(c, BLOCK_MOST)


## Rolls for it as the ball leaves the foot: the man who blocks it, or null.
## The bigger a man's mismatch the likelier it is him.
func _who_blocks() -> Player:
	var men := mismatches()
	if g.rng.randf() >= block_chance(men):
		return null
	var total := 0.0
	for m: Array in men:
		total += 1.0 + float(m[1])
	var r := g.rng.randf() * total
	for m: Array in men:
		r -= 1.0 + float(m[1])
		if r <= 0.0:
			return m[0]
	return men[-1][0]


## Off the foot and straight into a man's hands.
func _into_his_hands(d: Player) -> void:
	var up := Vector3(0.0, BLOCK_ARMS, 0.0)
	_hand_at = maxf(from.distance_to(d.position + up) / BLOCK_PACE, 0.05)
	var at := d.position + Steering.flat(d.vel) * _hand_at + up
	var v := (at - from) / _hand_at
	v.y += 0.5 * FC.GRAVITY * _hand_at
	d.play_timed("swat", _hand_at + 0.35)
	d.start_jump("swat")
	g.ball.kick(from, v)
	g.kicked.emit()


func _blocked() -> void:
	blocked_by = _hand
	_hand = null
	g._note("%s blocks it" % blocked_by.role)
	_come_loose(g.ball.position, Vector3(g.rng.randf_range(-3.5, 3.5), g.rng.randf_range(1.5, 4.0), g.rng.randf_range(1.0, 6.0)))


## The ball is anybody's.
func _come_loose(at: Vector3, out: Vector3) -> void:
	stage = Stage.LOOSE
	_grab_cd.clear()
	_keep = [0.3, 0.6]
	g.ball.kick(at, out)
	g.ball.keep = 0.4
	_bounces = 0
	catcher = null
	g.kicked.emit()
	if g.drive.is_try:
		_finish("no_good", at)       # a try is over as soon as it is blocked
		return
	for side: Array[Player] in [g.offense, g.defense]:
		var near := side.duplicate()
		near.sort_custom(func(a: Player, b: Player) -> bool: return FieldGeo.hdist(a.position, at) < FieldGeo.hdist(b.position, at))
		for i in near.size():
			var p: Player = near[i]
			if not _old.has(p):
				_old[p] = p.brain
			if i < 5:
				p.release_block()
				p.brain = KickBrains.Loose.new()


func _watch_posts() -> void:
	var ball := g.ball
	if ball.position.z <= POSTS_Z and _was.z > POSTS_Z:
		var u := (_was.z - POSTS_Z) / maxf(_was.z - ball.position.z, 0.001)
		var x := lerpf(_was.x, ball.position.x, u)
		var y := lerpf(_was.y, ball.position.y, u)
		crossed = Vector2(x, y)
		verdict = KickResolver.at_the_posts(x, y)
		if verdict in ["post", "bar"]:
			doink = true
			# In off it or out off it, by which side of the middle of it he hit.
			var inside := absf(x) < KickResolver.POST_HALF if verdict == "post" else y > KickResolver.BAR_HEIGHT
			verdict = "good" if inside else ("wide" if absf(absf(x) - KickResolver.POST_HALF) <= KickResolver.POST_THICK else "short")
			if inside:
				ball.vel = Vector3(ball.vel.x * -0.3, ball.vel.y * 0.4, ball.vel.z * 0.35)
			else:
				ball.vel = Vector3(signf(x) * 3.0, ball.vel.y * 0.3, -ball.vel.z * 0.3)
		_finish("good" if verdict == "good" else "no_good", ball.position)
	elif ball.landed > 0 or absf(ball.position.x) > FC.HALF_WIDTH + 12.0:
		verdict = "short" if ball.landed > 0 else "wide"
		_finish("no_good", ball.position)


func _out_of_bounds() -> bool:
	var ball := g.ball
	if absf(ball.position.x) < FC.HALF_WIDTH:
		return false
	var u := clampf((FC.HALF_WIDTH - absf(_was.x)) / maxf(absf(ball.position.x) - absf(_was.x), 0.001), 0.0, 1.0)
	var at := _was.lerp(ball.position, u)
	if at.z <= -FC.GOAL_Z:
		_finish("touchback", at)
	else:
		_finish("oob", at)
	return true


## A kick nobody has touched is dead once it is over the goal line and on the
## ground, or out of the back.
func _in_the_end_zone() -> bool:
	var at := g.ball.position
	if (g.ball.landed > 0 and at.z <= -FC.GOAL_Z) or at.z <= POSTS_Z:
		_finish("touchback", at)
		return true
	return false


## True when somebody running down under it will be on the returner as it gets
## to him.
func _think_fair() -> void:
	var left: float = g.ball.falls_at(1.3)["in"]
	if left > 1.0 or is_kickoff():
		return
	for o: Player in g.offense:
		if o.act != Player.Act.FREE or o.engaged_with != null:
			continue
		var there := FieldGeo.hdist(o.position, g.ball.land_point) / o.top_speed()
		if there < left + FAIR_ROOM:
			signal_fair()
			return


## He waves his arm: nobody may touch him, and he may not run.
func signal_fair() -> void:
	if fair or stage != Stage.AWAY or g.ball.landed > 0 or not (is_punt() or is_kickoff()) or returner == null:
		return
	fair = true
	returner.play_timed("fair_catch", 1.0)
	g._note("%s waves for a fair catch" % returner.role)


## The receiving side getting its hands on a kick. True when that has moved
## the play on to something else.
func _field_it(_dt: float) -> bool:
	var ball := g.ball
	for d: Player in g.defense:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if d != returner and not (d.brain is KickBrains.Loose):
			continue
		if d == returner and catcher == null:
			continue
		if ball.position.y > HANDS_HIGH or ball.vel.y > 1.0 or FieldGeo.hdist(d.position, ball.position) > HANDS:
			continue
		if ball.landed == 0 and ball.position.y > 1.5 and ball.vel.y < 0.0:
			continue             # he lets it come down to him
		if g.time < float(_grab_cd.get(d, 0.0)):
			continue
		var near := INF
		for o: Player in g.offense:
			if o.act == Player.Act.FREE:
				near = minf(near, FieldGeo.hdist(o.position, d.position))
		var drop := MUFF + maxf(80 - d.data.catching, 0.0) * MUFF_HANDS
		if near < CROWD and not fair:
			drop += MUFF_CROWD
		if ball.landed > 0:
			drop += MUFF_BOUNCE
		if how == "onside":
			drop += 0.26         # it comes at him fast, with company
		touched = true
		if g.rng.randf() < drop:
			muffed = true
			g._note("%s drops it (%.3f)" % [d.role, drop])
			d.play_timed("stumble", 0.3)
			_come_loose(ball.position, Vector3(g.rng.randf_range(-2.5, 2.5), 2.2, g.rng.randf_range(-1.0, 3.5)))
			_grab_cd[d] = g.time + 0.5
			return true
		_caught(d, near)
		return true
	return false


func _caught(d: Player, near: float) -> void:
	fielded = FieldGeo.yards_from_z(d.position.z)
	g.ball.give(d)
	d.play_timed("catch", 0.25)
	if fair:
		_finish("fair", d.position)
	elif (is_kickoff() and how == "onside") or (g.ball.landed > 0 and near < 1.5 and d != returner):
		_finish("down", d.position)      # he falls on it
	elif is_kickoff() and not g.is_human(g.def_input) and d.position.z < -FC.GOAL_Z + KNEEL:
		_finish("touchback", d.position)
	else:
		stage = Stage.RUN
		_came_out = d.position.z > -FC.GOAL_Z
		g.start_return(d)


## True once the kicking side may have a kickoff.
func _may_recover() -> bool:
	return is_kickoff() and (touched or from.z - g.ball.position.z >= FREE_AT)


## A punt is over when one of the kicking side has it.
func _down_it() -> void:
	var ball := g.ball
	if ball.landed == 0 or ball.position.y > 1.6:
		return
	for o: Player in g.offense:
		if o.act != Player.Act.FREE or FieldGeo.hdist(o.position, ball.position) > DOWNED_NEAR:
			continue
		# He lets it roll while it is rolling his way.
		var on := -ball.vel.z
		var left := ball.position.z + FC.GOAL_Z
		if on > 1.5 and left > 4.0 and left > on * 0.6:
			continue
		_finish("downed", ball.position)
		return


# --------------------------------------------------------- a ball on the ground

func _step_loose(dt: float) -> void:
	away_t += dt
	var ball := g.ball
	if ball.landed != _bounces:
		_bounces = ball.landed
		ball.keep = lerpf(_keep[0], _keep[1], g.rng.randf())
		ball.vel = ball.vel.rotated(Vector3.UP, g.rng.randf_range(-0.7, 0.7))
	if absf(ball.position.x) >= FC.HALF_WIDTH or absf(ball.position.z) >= -POSTS_Z:
		var at := ball.position
		at.x = clampf(at.x, -FC.HALF_WIDTH, FC.HALF_WIDTH)
		if at.z >= FC.GOAL_Z:
			_finish("own_safety", at)
		elif at.z <= -FC.GOAL_Z:
			_finish("touchback", at)
		elif blocked_by != null and not touched and at.z >= g.los_z:
			_finish("dead_behind", at)
		else:
			_finish("oob", at)
		return
	_scramble()


## Whoever is on top of it tries to come up with it, nearest first.
func _scramble() -> void:
	var ball := g.ball
	if ball.position.y > 1.3:
		return
	var by: Player = null
	var least := GRAB
	for p: Player in g.players:
		if p.act != Player.Act.FREE or g.time < float(_grab_cd.get(p, 0.0)):
			continue
		var gap := FieldGeo.hdist(p.position, ball.position)
		if gap < least:
			least = gap
			by = p
	if by == null:
		return
	_grab_cd[by] = g.time + GRAB_AGAIN
	if g.rng.randf() > GRAB_CHANCE + (by.data.catching + by.data.agility - 130) * 0.002:
		ball.vel += Vector3(g.rng.randf_range(-2.0, 2.0), 1.6, g.rng.randf_range(-2.0, 2.0))
		return
	_recover(by)


func _recover(p: Player) -> void:
	var foe := INF
	for o: Player in g.players:
		if o.is_offense != p.is_offense and o.act == Player.Act.FREE:
			foe = minf(foe, FieldGeo.hdist(o.position, p.position))
	g.ball.give(p)
	g._note("%s has it at the %.0f" % [p.role, FieldGeo.yards_from_z(p.position.z)])
	if not is_nan(fielded):
		pass
	else:
		fielded = FieldGeo.yards_from_z(p.position.z)
	var clear := foe > SCOOP_ROOM
	if p.is_offense:
		if blocked_by != null and not touched and p.position.z >= g.los_z:
			# Blocked behind the line: it is still his side's down, and he can run.
			if clear:
				stage = Stage.RUN
				_put_back()
				g.pick_up(p)
			else:
				_finish("dead_behind", p.position)
			return
		# Past the line the kicking side may have it only if the others have
		# touched it, or it is a kickoff; and nobody may run with it.
		_finish("recovered" if touched or is_kickoff() else "downed", p.position)
		return
	touched = true
	if p.position.z <= -FC.GOAL_Z and not clear:
		_finish("touchback", p.position)
	elif clear or p.position.z >= FC.GOAL_Z:
		stage = Stage.RUN
		_came_out = p.position.z > -FC.GOAL_Z
		g.start_return(p)
	else:
		_finish("down", p.position)


func _put_back() -> void:
	for p: Player in _old:
		p.brain = _old[p]
	_old.clear()


# ------------------------------------------------------------- the end of it

func _finish(what: String, at: Vector3) -> void:
	ending = what
	g._end_play("kick", at)


## The returner goes down on one knee in his own end zone.
func kneel() -> bool:
	if stage != Stage.RUN or not g.returning or _came_out or g.carrier == null or g.carrier.position.z > -FC.GOAL_Z:
		return false
	_finish("touchback", g.carrier.position)
	return true


## Each tick of a return.
func watch_return() -> void:
	if g.returning and g.carrier != null and g.carrier.position.z > -FC.GOAL_Z + 0.5:
		_came_out = true


## Fills in the result of the play. False when it ended as an ordinary down:
## the kicker was brought down with it, or his side fell on a blocked one.
func fill(res: PlayResult, end: String, at: Vector3) -> bool:
	res.blocked = blocked_by != null
	res.muffed = muffed
	res.fair = fair and ending == "fair"
	res.hang = hang
	var held := stage in [Stage.READY, Stage.HELD] or (stage == Stage.DONE and ending == "")      # or he kept it
	if held or ending == "dead_behind" or (stage == Stage.RUN and not g.returning):
		return false
	res.type = g.play.kind
	res.end_yards = FieldGeo.yards_from_z(at.z)
	res.end_x = at.x
	if at_goal():
		res.kick_dist = distance
		res.good = ending == "good"
		if ending in ["good", "no_good"]:
			res.how = "kick"
			res.ending = ending
			res.end_yards = g.drive.ball_on
			return true
	elif g.ball.landed == 0 and is_nan(fielded):
		res.kick_dist = minf(res.end_yards, 100.0) - g.drive.ball_on
	else:
		res.kick_dist = minf(fielded if not is_nan(fielded) else res.end_yards, 100.0) - g.drive.ball_on
	res.how = "kick"
	if ending != "":
		res.ending = ending
		if ending == "own_safety":
			res.end_yards = 0.0
		return true
	# It was run back.
	res.returned = true
	res.return_yards = fielded - res.end_yards
	res.ending = "return"
	res.how = end
	if end == "td":
		res.ending = "return_td"
		res.end_yards = 0.0
	elif res.end_yards >= 100.0:
		res.ending = "return_safety" if _came_out else "touchback"
	return true


## The banner: [title, subtitle].
func words(res: PlayResult) -> Array[String]:
	var yards := int(floor(res.kick_dist + 0.5))
	var back := int(floor(res.return_yards + 0.5))
	var who := g.ball.holder.data.last_name() if g.ball.holder != null else ""
	var name := {"punt": "PUNT", "kickoff": "KICKOFF"}.get(g.play.kind, "FIELD GOAL") as String
	var out: Array[String] = [name, "%d yards" % yards]
	match res.ending:
		"good":
			out.assign(["EXTRA POINT IS GOOD", ""] if g.play.kind == "pat" else ["FIELD GOAL IS GOOD", "%d yards" % yards])
			if doink:
				out[1] = "In off the upright!"
		"no_good":
			out = ["NO GOOD", "%d yards" % yards]
			if blocked_by != null:
				out = ["BLOCKED!", "%s gets a hand on it" % blocked_by.data.last_name()]
			elif doink:
				out[1] = "Off the upright, from %d" % yards
			elif verdict == "wide":
				out[1] = "Wide %s, from %d" % ["right" if g.ball.position.x > 0.0 else "left", yards]
			elif verdict == "short":
				out[1] = "Short, from %d" % yards
		"touchback":
			out[1] = "Touchback"
		"fair":
			out = ["FAIR CATCH", "%s, after a kick of %d" % [who, yards]]
		"downed":
			out[1] = "%d yards, downed at the %s" % [yards, FieldGeo.yard_line_text(res.end_yards)]
		"oob":
			out[1] = "Out of bounds at the %s" % FieldGeo.yard_line_text(res.end_yards)
		"recovered":
			out = ["ONSIDE KICK RECOVERED!" if how == "onside" else "MUFFED!", "%s ball" % g.off_team.nickname]
		"down":
			out[1] = "%s falls on it" % who
		"return":
			out[1] = "%d yards, %s brings it back %d" % [yards, who, back]
		"return_td":
			out = ["RETURNED FOR A TOUCHDOWN!", "%s goes %d yards" % [who, back]]
		"own_safety", "return_safety":
			out = ["SAFETY", ""]
	if blocked_by != null and res.ending in ["return", "return_td", "down", "oob", "own_safety", "touchback", "downed"]:
		out = ["BLOCKED!", "%s gets a hand on it" % blocked_by.data.last_name()]
		if res.ending == "return_td":
			out[1] = "%s takes it in" % who
	return out
