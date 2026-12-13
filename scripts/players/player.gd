class_name Player
extends Node3D
## One of the 22 players. Movement is custom (no physics bodies): a brain or
## the user sets `want_vel`, and `integrate` moves the player toward it within
## what his ratings allow. The match calls `integrate` once per simulation tick.

enum Act { STANCE, FREE, STUNNED, DOWN }
enum Move { NONE, JUKE_L, JUKE_R, SPIN, TRUCK, DIVE }

const MOVE_TIME := {
	Move.JUKE_L: 0.34, Move.JUKE_R: 0.34, Move.SPIN: 0.46, Move.TRUCK: 0.5, Move.DIVE: 0.38,
}
const MOVE_COOLDOWN := {
	Move.JUKE_L: 0.85, Move.JUKE_R: 0.85, Move.SPIN: 1.2, Move.TRUCK: 1.0, Move.DIVE: 9.0,
}

var data: PlayerData
var team: TeamData
var role := ""
var is_offense := true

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
var eng_speed := 1.0              # defender: how fast he can still drive forward
var eng_push := Vector3.ZERO      # defender: where the blocker is moving him
var eng_run := false
var shed_time := 3.0
var shed_prog := 0.0
var block_target: Player = null
var block_cd := 0.0

var brain: Brain = null
var has_ball := false
var move: int = Move.NONE
var move_t := 0.0
var move_cd := 0.0
var tackle_cd := 0.0
var lunge_t := 0.0                # a user's dive tackle in progress
var lunge_cd := 0.0

# Presentation
var ring_color := Color(1.0, 0.9, 0.2)
var anim := "idle"
var timed_anim := ""
var timed_left := 0.0
var timed_total := 0.0
var celebrate := false
var selected := false
var figure: PlayerFigure = null


func setup(p_data: PlayerData, p_role: String, offense: bool, p_team: TeamData, visual: bool) -> void:
	data = p_data
	role = p_role
	is_offense = offense
	team = p_team
	name = "%s_%s" % ["Off" if offense else "Def", p_role]
	brain = Brain.new()
	if visual:
		figure = PlayerFigure.new()
		add_child(figure)
		var bulk := 1.0
		if role in FC.OL_ROLES or role in ["DT1", "DT2"]:
			bulk = 1.22
		elif role in ["DE1", "DE2", "Y", "WLB", "MLB", "SLB"]:
			bulk = 1.1
		figure.build(team, data.number, bulk, data.skin)


## Puts a different man in this spot (the kicker coming on for the quarterback).
func redress(p_data: PlayerData) -> void:
	if data == p_data:
		return
	data = p_data
	if figure != null:
		remove_child(figure)
		figure.queue_free()
		figure = PlayerFigure.new()
		add_child(figure)
		figure.build(team, data.number, 1.0, data.skin)


func top_speed() -> float:
	return 4.6 + data.speed * 0.061


func accel_rate() -> float:
	return 5.0 + data.accel * 0.09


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
	eng_push = Vector3.ZERO
	block_target = null
	block_cd = 0.0
	has_ball = false
	move = Move.NONE
	move_t = 0.0
	move_cd = 0.0
	tackle_cd = 0.0
	lunge_t = 0.0
	lunge_cd = 0.0
	timed_anim = ""
	timed_left = 0.0
	celebrate = false
	selected = false


func release_block() -> void:
	if engaged_with != null:
		var other := engaged_with
		engaged_with = null
		if other.engaged_with == self:
			other.engaged_with = null
	eng_push = Vector3.ZERO


func stun(t: float) -> void:
	if act == Act.DOWN:
		return
	release_block()
	act = Act.STUNNED
	stun_t = t
	lunge_t = 0.0


func knock_down(t: float, style: String) -> void:
	release_block()
	act = Act.DOWN
	stun_t = t
	down_style = style
	move = Move.NONE
	lunge_t = 0.0
	want_vel = Vector3.ZERO


func play_timed(anim_name: String, t: float) -> void:
	timed_anim = anim_name
	timed_left = t
	timed_total = t


func start_move(mv: int) -> void:
	if mv == Move.NONE or move_cd > 0.0 or move != Move.NONE:
		return
	move = mv
	move_t = MOVE_TIME[mv]
	move_cd = MOVE_COOLDOWN[mv]
	match mv:
		Move.DIVE:
			var dir := vel.normalized() if vel.length() > 1.0 else forward()
			vel = dir * maxf(vel.length(), 6.5)


## A defender leaving his feet for a tackle. He covers ground and reaches
## further, and ends up on the turf if he does not get there.
func start_lunge(dir: Vector3) -> void:
	if lunge_cd > 0.0 or lunge_t > 0.0 or act != Act.FREE or engaged_with != null:
		return
	lunge_t = 0.36
	lunge_cd = 1.6
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.1:
		d = forward()
	vel = d.normalized() * maxf(vel.length(), top_speed() * 1.05)
	play_timed("dive", 0.36)


## True while a juke or spin can still make a tackler miss.
func evading() -> bool:
	if move == Move.JUKE_L or move == Move.JUKE_R:
		return move_t > 0.06
	return move == Move.SPIN


func integrate(dt: float) -> void:
	move_cd = maxf(0.0, move_cd - dt)
	tackle_cd = maxf(0.0, tackle_cd - dt)
	block_cd = maxf(0.0, block_cd - dt)
	lunge_cd = maxf(0.0, lunge_cd - dt)
	timed_left = maxf(0.0, timed_left - dt)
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
	var target := want_vel
	if move == Move.DIVE or lunge_t > 0.0:
		target = vel
	elif move == Move.SPIN:
		target *= 0.86
	elif move == Move.TRUCK:
		target *= 0.92
	elif move == Move.JUKE_L or move == Move.JUKE_R:
		target *= 0.85
	if engaged_with != null and not is_offense:
		target = want_vel.limit_length(eng_speed) + eng_push

	# Momentum: at speed a player turns his velocity toward where he wants
	# to go (quicker with agility) and loses pace in the cut. From a crawl,
	# or when asked to reverse, he simply brakes and accelerates.
	var rate := accel_rate()
	var sp := vel.length()
	var tl := target.length()
	if sp < 1.5 or tl < 0.3:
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
			sp = move_toward(sp, tl * (1.0 - 0.4 * sharp), rate * dt)
			vel = cur * sp
	position += vel * dt

	if move == Move.JUKE_L or move == Move.JUKE_R:
		# The side-step itself: a quick lateral hop that fades out.
		var side := -1.0 if move == Move.JUKE_L else 1.0
		var total: float = MOVE_TIME[move]
		position.x += side * (4.5 + data.agility * 0.03) * clampf(move_t / total, 0.0, 1.0) * dt

	var fd := face_dir
	if fd.length_squared() < 0.01 and vel.length() > 0.7:
		fd = vel
	if fd.length_squared() >= 0.01:
		heading = lerp_angle(heading, atan2(-fd.x, -fd.z), 1.0 - exp(-12.0 * dt))


func current_anim() -> String:
	if act == Act.DOWN:
		return down_style
	if act == Act.STUNNED:
		return "stumble"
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
	if timed_left > 0.0:
		return timed_anim
	if act == Act.STANCE:
		return stance
	if engaged_with != null:
		return "block"
	return "run"


func _process(dt: float) -> void:
	if figure != null:
		anim = current_anim()
		figure.tick(dt, self)
