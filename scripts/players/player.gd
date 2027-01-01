class_name Player
extends Node3D
## One of the 22 players. Movement is custom (no physics bodies): a brain or
## the user sets `want_vel`, and `integrate` moves the player toward it within
## what his ratings allow. The match calls `integrate` once per simulation tick.

enum Act { STANCE, FREE, STUNNED, DOWN }
enum Move { NONE, JUKE_L, JUKE_R, SPIN, TRUCK, DIVE, SIDESTEP }

static var MOVE_TIME := {
	Move.JUKE_L: 0.34, Move.JUKE_R: 0.34, Move.SPIN: 0.46, Move.TRUCK: 0.5, Move.DIVE: 0.38,
	Move.SIDESTEP: 0.28,
}
static var MOVE_COOLDOWN := {
	Move.JUKE_L: 0.85, Move.JUKE_R: 0.85, Move.SPIN: 1.2, Move.TRUCK: 1.0, Move.DIVE: 9.0,
	Move.SIDESTEP: 0.7,
}
static var DODGE_TIME := 0.55    # seconds from the start of a sidestep that a rusher has to reach for him
static var STAND_REACH := 2.6     # how high he can get his hands, in yards
static var JUMP_REACH := 3.2
static var JUMP_TIME := 0.5
static var JUMP_GATHER := 0.14    # the share of a jump spent getting off the ground
static var GATHER_BRAKE := 22.0   # yards a second, each second, that securing a catch takes off him
static var DIVE_TIME := 0.42      # a receiver laid out for a pass
static var WRAP_TIME := 0.5
static var STRAFE_SPEED := 0.62   # share of top speed while shuffling
static var STRAFE_SPRINT := 0.82
static var READ_QUICK := 0.55     # how slowly a reading passer gets moving
static var TURN_ANGLE := 0.5      # radians: a sharper change of direction than this is a cut
static var TURN_DELAY_BEST := 0.02  # seconds before the best player acts on one,
static var TURN_DELAY_WORST := 0.12  # and the worst
static var TURN_LOSS := 0.4       # the share of his speed a right-angle turn costs
static var PLANT_TIME := 0.32     # how long the planted foot of a cut or break shows
static var STRAFE_QUICK := 2.2    # how much faster he changes direction when square

var data: PlayerData
var team: TeamData
var role := ""
var home_role := ""               # his own; `role` can be a teammate's for one snap
var visiting := false            # on for another defensive grouping, in a place that is not his kind of man's
var is_offense := true
## A defender with his hand in the dirt: within RushFront.ON_LINE of the ball
## when it is snapped, whatever his position is called. A linebacker walked up
## onto the line is down; a lineman who has backed off it is not.
var down := false

var vel := Vector3.ZERO
var want_vel := Vector3.ZERO
var face_dir := Vector3.ZERO      # zero = face the direction of travel
var heading := 0.0
var start_pos := Vector3.ZERO

var act: int = Act.STANCE
var stun_t := 0.0
var down_style := "down_front"
var stance := "stance2"

# Blocking
var engaged_with: Player = null
var helper: Player = null         # defender: a second blocker on him as well
var eng_speed := 1.0              # defender: how fast he can still drive forward
var eng_push := Vector3.ZERO      # defender: where the blocker is moving him
var eng_lev := 0.0                # defender: how far he has the side of the block his fit wants, from -1 (walled off from it) to 1
var eng_run := false
var shed_time := 3.0
var shed_prog := 0.0
var block_target: Player = null
var block_cd := 0.0
var chipped_t := 0.0              # rusher: knocked off his path by a chip
var rocked := false               # blocker: a hitter has already knocked him back on this play

var brain: Brain = null
var has_ball := false
var move: int = Move.NONE
var move_t := 0.0
var move_cd := 0.0
var move_dir := Vector3.ZERO      # which way a sidestep goes
var dodge_left := 0.0             # and how long the man it was away from is still off balance
var tackle_cd := 0.0
var lunge_t := 0.0                # a user's dive tackle in progress
var lunge_cd := 0.0
var wrap_t := 0.0                 # a user's wrap-up tackle in progress
var wrap_cd := 0.0
var hit_on_catch := false         # this wrap was timed for the catch
var jump_t := 0.0                 # off the ground, going up for the ball
var jump_cd := 0.0
var dive_t := 0.0                 # laid out for a pass, with no say in where he goes
var gather := 1.0                 # the share of his top speed he can hold while he secures a catch
var land_slow := 1.0              # what is left of his speed when he comes down from a jump
var strafing := false             # square to the ball, shuffling
var reading := false              # a passer set in the pocket, going through his reads
var quick_feet := false          # he is on small steps in the pocket: they are quick for all that
var heeded := Vector3.ZERO        # the velocity he is acting on: `want_vel`, a moment late in a cut
var turn_t := 0.0                 # how long he has been asked to go another way
var cuts := 0                     # how many times he has cut on this play
var ball_play: int = FC.PLAY_NONE # what a user has told him to do about a pass
var ball_timing: int = CatchState.Grade.NONE    # and how well that was timed (CatchState.Grade)

# Presentation
var ring_color := Color(1.0, 0.9, 0.2)
var anim := "idle"
var timed_anim := ""
var timed_left := 0.0
var timed_total := 0.0
var celebrate := false
var steps := ""                   # "read_lb" or "read_db" while he takes his read steps
var plant_anim := ""              # a cut or a break: the foot goes in the ground
var plant_left := 0.0
var plant_side := 1.0             # the way he is going out of it: -1 left, 1 right
var plant_sharp := 0.0            # how hard a turn: 0 a bend, 1 straight back
var play_side := 1.0              # the hand he plays a pass with: -1 left, 1 right
var play_height := 0.0            # how high he plays it: 0 at the waist, 1 overhead
var look_dir := Vector3.ZERO      # where he keeps facing while he knocks it away
var look_yaw := 0.0               # a reading passer: how far his head is turned
var look_body := 0.0              # and his shoulders, which only a drill turns
var selected := false
var figure: PlayerFigure = null
var grab := CatchState.new()      # his play on a pass (the rules write it, the figure shows it)


func setup(p_data: PlayerData, p_role: String, offense: bool, p_team: TeamData, visual: bool) -> void:
	data = p_data
	role = p_role
	home_role = p_role
	is_offense = offense
	down = not offense and p_role in FC.DL_ROLES      # until he lines up somewhere else
	team = p_team
	name = "%s_%s" % ["Off" if offense else "Def", p_role]
	brain = Brain.new()
	if visual:
		figure = PlayerFigure.new()
		add_child(figure)
		figure.build(team, data.number, bulk_of(role), data.skin, data.looks())


## How big a man is drawn, by the place he plays.
static func bulk_of(p_role: String) -> float:
	if p_role in FC.OL_ROLES or p_role in ["DT1", "DT2"]:
		return 1.22
	if p_role in DefPersonnel.BENCH:
		return {"DT": 1.22, "DE": 1.1, "LB": 1.1}.get(Ratings.ROLE_POS[p_role], 1.0)
	return 1.1 if p_role in ["DE1", "DE2", "Y", "TE2", "TE3", "TE4", "TE5", "RB2", "RB4", "WLB", "MLB", "SLB"] else 1.0


## Puts a different man in this spot (the kicker coming on for the quarterback).
func redress(p_data: PlayerData, from_role: String = "QB") -> void:
	if data == p_data:
		return
	data = p_data
	if figure != null:
		remove_child(figure)
		figure.queue_free()
		figure = PlayerFigure.new()
		add_child(figure)
		figure.build(team, data.number, bulk_of(from_role), data.skin, data.looks())


func top_speed() -> float:
	return 4.6 + data.speed * 0.061


func accel_rate() -> float:
	return 5.0 + data.accel * 0.09


## Roughly how long he needs to cover `to`, given the way he is moving now.
func time_to(to: Vector3) -> float:
	var dist := Vector2(to.x, to.z).length()
	if dist < 0.01:
		return 0.0
	var dir := Vector3(to.x, 0.0, to.z) / dist
	var top := top_speed()
	var rate := accel_rate()
	var along := clampf(vel.dot(dir), -top, top)
	# Momentum across the line has to be killed or turned first.
	var t := (vel - dir * along).length() / rate * 0.5
	if vel.length() > 1.5 and vel.angle_to(dir) > TURN_ANGLE:
		t += turn_delay()
	if along < 0.0:
		dist += along * along / (2.0 * rate)
		t += -along / rate
		along = 0.0
	var run_up := (top * top - along * along) / (2.0 * rate)
	if dist <= run_up:
		return t + (sqrt(along * along + 2.0 * rate * dist) - along) / rate
	return t + (top - along) / rate + (dist - run_up) / top


## Seconds between being told to go another way and doing it. The better his
## agility and awareness, or his route running on a route, the shorter.
func turn_delay() -> float:
	var skill := brain.turn_skill(self) if brain != null else (data.agility + data.awareness) * 0.5
	return lerpf(TURN_DELAY_WORST, TURN_DELAY_BEST, clampf((skill - 45.0) / 54.0, 0.0, 1.0))


## What he is trying to do this tick. A man on the move who is suddenly asked
## to go another way carries on as he was for a moment first. Moves he makes on
## purpose, a shuffle and a man tied up with a blocker are not held up.
func _heed(dt: float) -> Vector3:
	var free := engaged_with == null and not strafing and move == Move.NONE and lunge_t <= 0.0 and jump_t <= 0.0
	if free and vel.length() > 1.5 and heeded.length() > 1.0 and want_vel.length() > 1.0:
		var ang := heeded.angle_to(want_vel)
		if ang > TURN_ANGLE:
			if turn_t <= 0.0:
				cuts += 1
				plant(want_vel)
			turn_t += dt
			if turn_t < turn_delay():
				return heeded
	turn_t = 0.0
	heeded = want_vel
	return want_vel


## Shows him putting a foot in the ground to go toward `way`.
func plant(way: Vector3) -> void:
	if plant_left > 0.0 or brain == null:
		return
	var named := brain.cut_anim(self)
	if named == "":
		return
	var from := vel if vel.length() > 1.0 else forward()
	plant_anim = named
	plant_left = PLANT_TIME
	plant_side = -1.0 if way.dot(Vector3(cos(heading), 0.0, -sin(heading))) < 0.0 else 1.0
	plant_sharp = clampf(from.angle_to(way) / PI, 0.0, 1.0)


func forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


func reset_for_play(pos: Vector3, face: float, p_stance: String) -> void:
	position = pos
	start_pos = pos
	heading = face
	rotation.y = face
	vel = Vector3.ZERO
	want_vel = Vector3.ZERO
	face_dir = Vector3.ZERO
	act = Act.STANCE
	stance = p_stance
	stun_t = 0.0
	engaged_with = null
	helper = null
	eng_push = Vector3.ZERO
	eng_lev = 0.0
	block_target = null
	block_cd = 0.0
	chipped_t = 0.0
	rocked = false
	reading = false
	quick_feet = false
	dodge_left = 0.0
	look_yaw = 0.0
	look_body = 0.0
	has_ball = false
	move = Move.NONE
	move_t = 0.0
	move_cd = 0.0
	tackle_cd = 0.0
	move_dir = Vector3.ZERO
	lunge_t = 0.0
	lunge_cd = 0.0
	wrap_t = 0.0
	wrap_cd = 0.0
	hit_on_catch = false
	jump_t = 0.0
	jump_cd = 0.0
	dive_t = 0.0
	gather = 1.0
	land_slow = 1.0
	grab.clear()
	strafing = false
	ball_play = FC.PLAY_NONE
	ball_timing = CatchState.Grade.NONE
	heeded = Vector3.ZERO
	turn_t = 0.0
	cuts = 0
	steps = ""
	plant_anim = ""
	plant_left = 0.0
	timed_anim = ""
	timed_left = 0.0
	celebrate = false
	look_dir = Vector3.ZERO
	selected = false


func release_block() -> void:
	if engaged_with != null:
		var other := engaged_with
		engaged_with = null
		if other.engaged_with == self:
			other.engaged_with = other.helper        # the second man, if there is one, has him now
			other.helper = null
		elif other.helper == self:
			other.helper = null
	if helper != null:
		helper.engaged_with = null
		helper = null
	eng_push = Vector3.ZERO
	eng_lev = 0.0


func stun(t: float) -> void:
	if act == Act.DOWN:
		return
	release_block()
	act = Act.STUNNED
	stun_t = t
	lunge_t = 0.0
	wrap_t = 0.0
	jump_t = 0.0


func knock_down(t: float, style: String) -> void:
	release_block()
	act = Act.DOWN
	reading = false
	stun_t = t
	down_style = style
	move = Move.NONE
	lunge_t = 0.0
	wrap_t = 0.0
	jump_t = 0.0
	dive_t = 0.0
	want_vel = Vector3.ZERO


func play_timed(anim_name: String, t: float) -> void:
	timed_anim = anim_name
	timed_left = t
	timed_total = t


## `dir` is only for a sidestep: which way to hop.
func start_move(mv: int, dir: Vector3 = Vector3.ZERO) -> void:
	if mv == Move.NONE or move_cd > 0.0 or move != Move.NONE:
		return
	if mv == Move.SIDESTEP:
		var d := Vector3(dir.x, 0.0, dir.z)
		if d.length() < 0.1:
			return
		move_dir = d.normalized()
		dodge_left = DODGE_TIME
	move = mv
	move_t = MOVE_TIME[mv]
	move_cd = MOVE_COOLDOWN[mv]
	match mv:
		Move.DIVE:
			var go := vel.normalized() if vel.length() > 1.0 else forward()
			vel = go * maxf(vel.length(), 6.5)


## A defender leaving his feet for a tackle. He covers ground and reaches
## further, and ends up on the turf if he does not get there.
func start_lunge(dir: Vector3) -> void:
	if lunge_cd > 0.0 or lunge_t > 0.0 or act != Act.FREE or engaged_with != null:
		return
	lunge_t = 0.36
	lunge_cd = 1.6
	wrap_t = 0.0            # a dive takes over from a wrap-up
	hit_on_catch = false
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.1:
		d = forward()
	vel = d.normalized() * maxf(vel.length(), top_speed() * 1.05)
	play_timed("dive", 0.36)


## A defender squaring up to wrap the runner: a short, sure tackle. If he
## does not get there he is only off balance, not on the ground.
func start_wrap() -> void:
	if wrap_cd > 0.0 or wrap_t > 0.0 or lunge_t > 0.0 or act != Act.FREE or engaged_with != null:
		return
	wrap_t = WRAP_TIME
	wrap_cd = 0.9
	hit_on_catch = false
	play_timed("wrap", WRAP_TIME)


## Going up for the ball. He can reach higher while he is in the air, and
## cannot change direction until he lands.
func start_jump(anim_name: String) -> void:
	if jump_cd > 0.0 or jump_t > 0.0 or act != Act.FREE or engaged_with != null:
		return
	jump_t = JUMP_TIME
	jump_cd = 1.2
	play_timed(anim_name, JUMP_TIME)


## Which hand he plays a ball at `at` with, and how high. Only for show.
func _aim_hands(at: Vector3) -> void:
	var right := Vector3(cos(heading), 0.0, -sin(heading))
	play_side = -1.0 if (at - position).dot(right) < 0.0 else 1.0
	play_height = clampf((at.y - 1.1) / 1.2, 0.0, 1.0)


## Getting his hands up for a ball that is nearly on him.
func reach_for(at: Vector3) -> void:
	if timed_left > 0.0 and timed_anim != "reach":
		return
	_aim_hands(at)
	play_timed("reach", 0.2)


## Knocking a pass away. `from` is the way the ball was travelling. Returns
## the way his hand sends it.
func break_up_pass(at: Vector3, from: Vector3) -> Vector3:
	var back := Vector3(-from.x, 0.0, -from.z)
	if back.length() > 0.1:
		look_dir = back.normalized()
		heading = atan2(-look_dir.x, -look_dir.z)
	_aim_hands(at)
	play_timed("break_up", 0.6)
	# Across his body and down, a little back the way it came.
	var right := Vector3(cos(heading), 0.0, -sin(heading))
	return right * -play_side * 4.5 + look_dir * 1.5 + Vector3(0.0, lerpf(1.2, -2.0, play_height), 0.0)


## How high he can get his hands right now.
func reach_height() -> float:
	return STAND_REACH + (JUMP_REACH - STAND_REACH) * jump_lift()


## How far through a jump he is off the ground: 0 on it, 1 at the top.
func jump_lift() -> float:
	if jump_t <= 0.0:
		return 0.0
	return lift_at(1.0 - jump_t / JUMP_TIME)


## The same for a jump that is `u` of the way through (0..1): a moment to
## gather, then up and down.
static func lift_at(u: float) -> float:
	if u <= JUMP_GATHER or u >= 1.0:
		return 0.0
	return sin((u - JUMP_GATHER) / (1.0 - JUMP_GATHER) * PI)


## How high he will be able to reach `s` seconds from now. `will_jump` = he
## means to go up for it and can be trusted to time it.
func reach_in(s: float, will_jump: bool) -> float:
	if jump_t > 0.0:
		var u := 1.0 - (jump_t - s) / JUMP_TIME
		return STAND_REACH + (JUMP_REACH - STAND_REACH) * lift_at(u)
	return JUMP_REACH if will_jump else STAND_REACH


func right_dir() -> Vector3:
	return Vector3(cos(heading), 0.0, -sin(heading))


## A receiver throwing himself at a ball he cannot run to. `to` is where it
## is coming down.
func start_catch_dive(to: Vector3) -> void:
	if dive_t > 0.0 or jump_t > 0.0 or act != Act.FREE:
		return
	var way := Vector3(to.x - position.x, 0.0, to.z - position.z)
	if way.length() < 0.1:
		way = forward()
	way = way.normalized()
	dive_t = DIVE_TIME
	vel = (vel + way * 4.5).limit_length(maxf(vel.length(), top_speed() * 0.92))
	heading = atan2(-way.x, -way.z)


## True while a juke, spin or sidestep can still make a tackler miss.
func evading() -> bool:
	if move == Move.JUKE_L or move == Move.JUKE_R:
		return move_t > 0.06
	if move == Move.SIDESTEP:
		return move_t > 0.03
	return move == Move.SPIN


func integrate(dt: float) -> void:
	move_cd = maxf(0.0, move_cd - dt)
	dodge_left = maxf(0.0, dodge_left - dt)
	tackle_cd = maxf(0.0, tackle_cd - dt)
	block_cd = maxf(0.0, block_cd - dt)
	chipped_t = maxf(0.0, chipped_t - dt)
	lunge_cd = maxf(0.0, lunge_cd - dt)
	wrap_cd = maxf(0.0, wrap_cd - dt)
	wrap_t = maxf(0.0, wrap_t - dt)
	jump_cd = maxf(0.0, jump_cd - dt)
	if jump_t > 0.0 and jump_t <= dt:
		vel *= land_slow            # he is down again
		land_slow = 1.0
	jump_t = maxf(0.0, jump_t - dt)
	if dive_t > 0.0 and dive_t <= dt and act == Act.FREE and not has_ball:
		dive_t = 0.0
		knock_down(0.9, "dive_miss")    # laid out and came up with nothing
	dive_t = maxf(0.0, dive_t - dt)
	_step_grab(dt)
	timed_left = maxf(0.0, timed_left - dt)
	plant_left = maxf(0.0, plant_left - dt)
	if move != Move.NONE and move != Move.DIVE:
		move_t -= dt
		if move_t <= 0.0:
			move = Move.NONE
	elif move == Move.DIVE:
		move_t -= dt

	match act:
		Act.STANCE:
			vel = Vector3.ZERO
		Act.DOWN:
			vel = vel.move_toward(Vector3.ZERO, 16.0 * dt)
			position += vel * dt
			stun_t -= dt
			if stun_t <= 0.0:
				act = Act.FREE
		Act.STUNNED:
			vel = vel.move_toward(Vector3.ZERO, 9.0 * dt)
			position += vel * dt
			stun_t -= dt
			if stun_t <= 0.0:
				act = Act.FREE
		Act.FREE:
			_integrate_free(dt)
			if lunge_t > 0.0:
				lunge_t -= dt
				if lunge_t <= 0.0:
					knock_down(0.9, "tackle")      # he missed

	position.y = 0.0
	rotation.y = heading


func _integrate_free(dt: float) -> void:
	var target := _heed(dt)
	if move == Move.DIVE or lunge_t > 0.0 or jump_t > 0.0 or dive_t > 0.0:
		target = vel
	elif move == Move.SIDESTEP:
		target *= 0.6
	elif move == Move.SPIN:
		target *= 0.86
	elif move == Move.TRUCK:
		target *= 0.92
	elif move == Move.JUKE_L or move == Move.JUKE_R:
		target *= 0.85
	if engaged_with != null and not is_offense:
		target = want_vel.limit_length(eng_speed) + eng_push
	if gather < 1.0:
		# Putting a catch away costs him pace until it is done.
		if securing():
			# The step comes off him as the ball lands in his hands, over a
			# few strides rather than in one frame.
			var cap := top_speed() * gather
			target = target.limit_length(cap)
			if vel.length() > cap:
				vel = vel.move_toward(vel.limit_length(cap), GATHER_BRAKE * dt)
		else:
			gather = 1.0

	# Momentum: at speed a player turns his velocity toward where he wants
	# to go (quicker with agility) and loses pace in the cut. From a crawl,
	# or when asked to reverse, he simply brakes and accelerates.
	var rate := accel_rate()
	if reading and not quick_feet:
		rate *= READ_QUICK
	var sp := vel.length()
	var tl := target.length()
	if strafing and engaged_with == null and lunge_t <= 0.0 and jump_t <= 0.0:
		# Square to the play, weight on both feet: no turn to make.
		vel = vel.move_toward(target, rate * STRAFE_QUICK * dt)
	elif sp < 1.5 or tl < 0.3:
		if tl < 0.1:
			rate *= 1.7
		vel = vel.move_toward(target, rate * dt)
	else:
		var cur := vel / sp
		var want := target / tl
		var ang := cur.signed_angle_to(want, Vector3.UP)
		if absf(ang) > 2.3:
			vel = vel.move_toward(target, rate * 1.5 * dt)
		else:
			var turn_rate := 2.5 + data.agility * 0.065
			cur = cur.rotated(Vector3.UP, clampf(ang, -turn_rate * dt, turn_rate * dt))
			var sharp := clampf(absf(ang) / (PI * 0.5), 0.0, 1.0)
			var loss := brain.turn_loss(self) if brain != null else TURN_LOSS
			sp = move_toward(sp, tl * (1.0 - loss * sharp), rate * dt)
			vel = cur * sp
	position += vel * dt

	if move == Move.JUKE_L or move == Move.JUKE_R:
		# The side-step itself: a quick lateral hop that fades out.
		var side := -1.0 if move == Move.JUKE_L else 1.0
		var total: float = MOVE_TIME[move]
		position.x += side * (4.5 + data.agility * 0.03) * clampf(move_t / total, 0.0, 1.0) * dt
	elif move == Move.SIDESTEP:
		var hop: float = MOVE_TIME[move]
		position += move_dir * (12.0 + data.agility * 0.03) * clampf(move_t / hop, 0.0, 1.0) * dt

	var fd := look_dir if timed_anim == "break_up" and timed_left > 0.0 else face_dir
	if fd.length_squared() < 0.01 and vel.length() > 0.7:
		fd = vel
	if fd.length_squared() >= 0.01:
		# A man still putting the ball away comes round with it, not ahead of it.
		var quick := 12.0
		if securing():
			quick *= clampf((grab.t / maxf(grab.secure + grab.bobble_t, 0.05) - 0.25) / 0.75, 0.08, 1.0)
		heading = lerp_angle(heading, atan2(-fd.x, -fd.z), 1.0 - exp(-quick * dt))


## His play on a pass moves on by itself once he has touched the ball.
func _step_grab(dt: float) -> void:
	if grab.phase == CatchState.Phase.NONE:
		return
	grab.t += dt
	match grab.phase:
		CatchState.Phase.SECURE:
			if grab.t >= grab.secure + grab.bobble_t:
				grab.set_phase(CatchState.Phase.TUCK)
		CatchState.Phase.TUCK:
			if grab.t >= grab.tuck:
				grab.set_phase(CatchState.Phase.NONE)
		CatchState.Phase.LOST:
			if grab.t >= 0.6:
				grab.set_phase(CatchState.Phase.NONE)


## True until a ball he has just caught is put away: a hit can still jar it loose.
func securing() -> bool:
	return grab.phase == CatchState.Phase.SECURE


func current_anim() -> String:
	if act == Act.DOWN:
		return down_style
	if act == Act.STUNNED:
		return "stumble"
	if dive_t > 0.0:
		return "lay_out"
	if celebrate:
		return "celebrate"
	match move:
		Move.JUKE_L:
			return "juke_l"
		Move.JUKE_R:
			return "juke_r"
		Move.SPIN:
			return "spin"
		Move.TRUCK:
			return "truck"
		Move.DIVE:
			return "dive"
		Move.SIDESTEP:
			return "sidestep"
	if timed_left > 0.0:
		return timed_anim
	if act == Act.STANCE:
		return stance
	if engaged_with != null:
		return "block"
	if strafing:
		return "strafe"
	if reading:
		return "read"
	if plant_left > 0.0:
		return plant_anim
	if steps != "":
		return steps
	return "run"


func _process(dt: float) -> void:
	if figure != null:
		anim = current_anim()
		figure.tick(dt, self)
