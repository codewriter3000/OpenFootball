class_name CatchAnim
extends RefCounted
## Everything a figure does about a pass: finding it, getting his hands to it,
## putting it away, and what it looks like when it gets away from him. It
## reads the man's CatchState and aims the figure's head, arms and body.
##
## Points here are in the figure's own space: -Z ahead of him, +X to his
## right, +Y up, measured from the ground under him.

const BALL_R := 0.11
const ARM := PlayerFigure.UPPER_ARM + PlayerFigure.FOREARM
const FADE := 9.0               # how fast a limb is given back to the pose underneath
const LEAN_MAX := 0.34          # yards the hips will shift to get the hands there
const COMFORT := 0.66           # how far in front of him he likes to take a ball he can wait for
const MEET_MAX := 0.45          # how much further than the first touch it may travel to get there

var arm: Array[float] = [0.0, 0.0]
var grip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var normal: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT]
var fingers: Array[Vector3] = [Vector3.UP, Vector3.UP]
var pole: Array[Vector3] = [Vector3(-0.7, -0.6, 0.35), Vector3(0.7, -0.6, 0.35)]
var look := 0.0
var look_pt := Vector3(0.0, 1.6, -6.0)
var twist := 0.0                # the torso turned toward the ball
var pitch := 0.0                # and bent toward it
var roll := 0.0
var lean := Vector3.ZERO        # the hips shifted toward it
var crouch := 0.0               # sunk for a low one
var rise := 0.0                 # up on his toes for a high one
var holding := false            # the ball is his, and is drawn at `anchor`
var anchor := Vector3.ZERO
var anchor_v := Vector3.ZERO
var hands_c := Vector3.ZERO     # where his hands are trying to be (they lag a bobbled ball)
var hands_v := Vector3.ZERO

var _phase: int = CatchState.Phase.NONE
var _off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     # each palm, from the ball, at the touch
var _fing: Array[Vector3] = [Vector3.UP, Vector3.UP]
var _from := Vector3.ZERO       # where the ball was when the tuck began
var _lat := Vector3.RIGHT
var _arrive := 0.0              # seconds the ball takes from the first touch to his palms
var _touch := Vector3.ZERO
var _meet := Vector3.ZERO
var _pin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     # where each foot is planted, on the field
var _pinned := false
var _held: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]     # how he was bent at the touch
var _held_lean := Vector3.ZERO
var _local := Vector3.ZERO      # the ball, from his chest's point of view
var _hands_local := Vector3.ZERO
const CHEST := Vector3(0.0, 0.32, -0.3)     # where a ball held to his chest sits, in his torso's space
const TAP_HOLD := 0.3           # seconds his feet stay down at the sideline
const LEG := PlayerFigure.THIGH + PlayerFigure.SHIN


func active(p: Player) -> bool:
	return p.grab.live() or arm[0] > 0.01 or arm[1] > 0.01 or look > 0.01 or absf(twist) > 0.01 \
		or lean.length() > 0.01 or crouch > 0.01 or rise > 0.01 or holding


func rest(_dt: float) -> void:
	_phase = CatchState.Phase.NONE


## The angle to turn to face a point on the ground plane (positive = left).
static func yaw_to(pt: Vector3) -> float:
	if Vector2(pt.x, pt.z).length() < 0.05:
		return 0.0
	return atan2(-pt.x, -pt.z)


func pose(f: PlayerFigure, p: Player, out: Dictionary, dt: float) -> void:
	var st := p.grab
	var ph := st.phase
	if ph != _phase:
		_enter(f, p, st, ph)
		_phase = ph
	var want_arm: Array[float] = [0.0, 0.0]
	var want_look := 0.0
	var want_twist := 0.0
	var want_pitch := 0.0
	var want_roll := 0.0
	var want_lean := Vector3.ZERO
	var want_crouch := 0.0
	var want_rise := 0.0
	var ball_now := anchor
	if st.ball != null and st.ball.state != Ball.S.HELD:
		ball_now = f.to_figure(st.ball.position)
	var down := p.act == Player.Act.DOWN or p.dive_t > 0.0

	match ph:
		CatchState.Phase.TRACK:
			if st.found:
				want_look = 1.0
				look_pt = ball_now
				want_twist = clampf(yaw_to(ball_now) * 0.28, -0.4, 0.4)
		CatchState.Phase.REACH:
			var u := 1.0 - clampf(st.eta / maxf(st.lead, 0.05), 0.0, 1.0)
			# Hands up and ready first, then out to the ball as it gets there.
			var k := FigureIK.ease(0.0, 0.4, u)
			var out_k := FigureIK.ease(0.38, 0.9, u)
			var b := f.dir_to_figure(st.rel)
			var v := f.dir_to_figure(st.vel - Steering.flat(p.vel))
			want_look = 1.0
			look_pt = ball_now
			var body := FigureIK.ease(0.0, 0.55, u)
			want_twist = clampf(yaw_to(b), -1.2, 1.2) * lerpf(0.28, _twist_share(st.kind), body)
			_aim(st, _comfort(st, b, v), v, twist)
			var chest := f.chest_at()
			for i in 2:
				if st.hand == 0 or (st.hand > 0) == (i == 1):
					want_arm[i] = k
				var ready := chest + (grip[i] - chest).limit_length(0.22) + Vector3(0.0, -0.14, 0.0)
				grip[i] = ready.lerp(grip[i], out_k)
			want_lean = _lean_for(f, want_arm) * k
			if p.dive_t > 0.0:
				want_lean = Vector3.ZERO
			# Bend to a low one, and lean the shoulders the way the ball is.
			want_crouch = clampf((1.05 - b.y) / 0.75, 0.0, 1.0) * k
			# A man waiting for it sits down a little, on the balls of his feet.
			var still := 1.0 - clampf(p.vel.length() / 3.0, 0.0, 1.0)
			if p.jump_t <= 0.0 and p.dive_t <= 0.0:
				want_crouch = maxf(want_crouch, 0.16 * still * FigureIK.ease(0.0, 0.5, u))
			want_rise = clampf((b.y - 2.05) / 0.3, 0.0, 1.0) * k
			want_pitch = (-0.5 * want_crouch + 0.12 * want_rise) + clampf(want_lean.z, -0.3, 0.3) * 0.9
			want_roll = clampf(-want_lean.x, -0.3, 0.3) * 0.9
		CatchState.Phase.SECURE:
			_secure(f, p, st, out, dt)
			for i in 2:
				want_arm[i] = 1.0
			if st.hand != 0 and st.t < st.secure * 0.35:
				want_arm[0 if st.hand > 0 else 1] = FigureIK.ease(0.0, st.secure * 0.35, st.t)
			want_look = 1.0 - FigureIK.ease(st.secure * 0.5, st.secure + st.bobble_t, st.t)
			look_pt = anchor
			# He straightens up as he brings it in, not before.
			var left := 1.0 - FigureIK.ease(0.15, 1.0, st.t / maxf(st.secure + st.bobble_t, 0.05))
			want_twist = _held[0] * left
			# The ball's weight goes through him: he gives at the knees as it lands.
			var give := FigureIK.bump(clampf(st.t / maxf(st.secure * 0.8, 0.08), 0.0, 1.0))
			want_crouch = _held[3] * left + (0.1 * give if p.jump_t <= 0.0 else 0.0)
			want_rise = _held[4] * left
			want_lean = _held_lean * left
			want_pitch = _held[1] * left
			want_roll = _held[2] * left
		CatchState.Phase.TUCK:
			_tuck(f, p, st, out)
		CatchState.Phase.LOST:
			_lost(st, ball_now, want_arm)
			want_look = 1.0 - FigureIK.ease(0.3, 0.55, st.t)
			look_pt = ball_now
		_:
			holding = false

	if ph == CatchState.Phase.TUCK:
		var u := clampf(st.t / maxf(st.tuck, 0.05), 0.0, 1.0)
		var c := 1 if st.carry_side > 0.0 else 0
		want_arm[c] = 1.0 - FigureIK.ease(0.35, 1.0, u)
		want_arm[1 - c] = 1.0 - FigureIK.ease(0.0, 0.6, u)

	# Weights follow what the timing asks for at once on the way in, and are
	# let go of gradually, so nothing snaps when a play on the ball ends.
	var step := FADE * dt
	for i in 2:
		arm[i] = want_arm[i] if want_arm[i] > arm[i] else move_toward(arm[i], want_arm[i], step)
	look = move_toward(look, want_look, step * 0.8)
	var ease_w := 1.0 - exp(-16.0 * dt)
	twist = lerpf(twist, want_twist, ease_w)
	pitch = lerpf(pitch, want_pitch, ease_w)
	roll = lerpf(roll, want_roll, ease_w)
	lean = lean.lerp(want_lean, ease_w)
	crouch = lerpf(crouch, want_crouch, ease_w)
	rise = lerpf(rise, want_rise, ease_w)

	if _pinned and ph == CatchState.Phase.SECURE and st.t < TAP_HOLD and not down:
		_toe_tap(f, p, st, out)
	if not down:
		out["torso_y"] += twist
		out["torso"] += pitch
		out["torso_z"] += roll
		out["hips_x"] += lean.x
		out["hips_z"] += lean.z
		# Sinking bends his knees rather than pushing his feet into the turf.
		out["hips_y"] -= 0.34 * crouch
		for n: String in PlayerFigure.LR:
			out[n + "h"] += 0.75 * crouch
			out[n + "k"] -= 1.5 * crouch
			out[n + "a"] += 0.6 * crouch - 0.55 * rise
		out["hips_y"] += 0.09 * rise
	for i in 2:
		f.arm_w[i] = arm[i]
		f.arm_at[i] = grip[i]
		f.arm_normal[i] = normal[i]
		f.arm_fingers[i] = fingers[i]
		f.arm_pole[i] = pole[i]
	f.look_w = look
	f.look_at_point = look_pt


## At the sideline: both feet stay down where they were while the rest of
## him carries on out of bounds, then drag after him on their toes.
func _toe_tap(f: PlayerFigure, _p: Player, st: CatchState, out: Dictionary) -> void:
	var w := 1.0 - FigureIK.ease(TAP_HOLD * 0.7, TAP_HOLD, st.t)
	var sink := FigureIK.ease(0.0, 0.08, st.t) * w
	out["hips_y"] -= 0.2 * sink
	out["torso"] -= 0.25 * sink
	for i in 2:
		var hip := f.global_transform * f.hip_at(i)
		hip.y -= 0.2 * sink
		var to := _pin[i] - hip
		var flat := Vector2(to.x, to.z)
		var most := sqrt(maxf(LEG * LEG * 0.96 - to.y * to.y, 0.01))
		if flat.length() > most:
			# As far as the leg goes: from here the toe drags.
			flat = flat.normalized() * most
			_pin[i] = Vector3(hip.x + flat.x, PlayerFigure.SOLE, hip.z + flat.y)
		f.leg_w[i] = w
		f.leg_at[i] = f.to_figure(_pin[i])
		out[PlayerFigure.LR[i] + "a"] = lerpf(out[PlayerFigure.LR[i] + "a"], -0.85, w)


## How much of the way round to the ball his shoulders turn.
func _twist_share(kind: int) -> float:
	match kind:
		CatchState.Kind.SHOULDER:
			return 0.22         # he keeps running: it is his head that turns
		CatchState.Kind.BACK:
			return 0.95
		CatchState.Kind.SWAT:
			return 0.5
	return 0.8


func _enter(f: PlayerFigure, p: Player, st: CatchState, ph: int) -> void:
	match ph:
		CatchState.Phase.SECURE:
			# The rules have it his at the first touch. On screen it flies on
			# the last few inches into his palms, which were waiting for it.
			var rel_v := f.dir_to_figure(st.touched_vel - Steering.flat(p.vel))
			_touch = f.to_figure(st.touched_at)
			_meet = _touch
			var n := 0
			var mid := Vector3.ZERO
			for i in 2:
				if arm[i] > 0.5:
					mid += f.palm_at[i]
					n += 1
			if n > 0:
				# Between his palms, where they really are.
				mid /= float(n)
				_meet = _touch + (mid - _touch).limit_length(MEET_MAX + 0.15)
			_arrive = clampf(_meet.distance_to(_touch) / maxf(rel_v.length(), 6.0), 0.0, 0.06)
			_held = [twist, pitch, roll, crouch, rise]
			_held_lean = lean
			anchor = _touch
			# His hands give with the ball rather than stopping it dead.
			var body_now := f.torso_of(f.cur).basis.inverse()
			anchor_v = body_now * (rel_v * 0.16).limit_length(3.0)
			if st.bobble:
				anchor_v = body_now * (f.dir_to_figure(st.touched_vel).normalized() * 0.5 + Vector3(0.25 * st.carry_side, 3.2, -0.5))
			hands_c = _meet
			hands_v = Vector3.ZERO
			_local = f.torso_of(f.cur).affine_inverse() * anchor
			_hands_local = f.torso_of(f.cur).affine_inverse() * hands_c
			holding = true
			_pinned = st.sideline and p.act != Player.Act.DOWN and p.jump_t <= 0.0
			for i in 2:
				_pin[i] = f.global_transform * f.ankle_at[i]
				_pin[i].y = PlayerFigure.SOLE
			for i in 2:
				_off[i] = grip[i] - _meet if arm[i] > 0.5 else Vector3(PlayerFigure.SIDES[i] * (BALL_R + 0.03), 0.0, 0.0)
				_off[i] = _off[i].limit_length(BALL_R + 0.06)
				_fing[i] = fingers[i] if arm[i] > 0.5 else Vector3(0.0, 0.5, -0.8)
		CatchState.Phase.TUCK:
			_from = _local
		CatchState.Phase.LOST:
			holding = false
		CatchState.Phase.NONE:
			holding = false


## Where each palm goes for a ball at `b` moving at `v`, and how it is turned.
func _aim(st: CatchState, b: Vector3, v: Vector3, turned: float) -> void:
	var vdir := v.normalized() if v.length() > 0.5 else Vector3(0.0, 0.0, 1.0)
	var torso_right := Vector3(cos(turned), 0.0, -sin(turned))
	# Level, and square to the way the ball is travelling.
	var lat := Vector3.UP.cross(vdir)
	if lat.length() < 0.25:
		lat = torso_right
	lat = lat.normalized()
	if lat.dot(torso_right) < 0.0:
		lat = -lat
	_lat = lat
	# Above the belt his thumbs are together and his fingers up; below it his
	# little fingers are together and they point down.
	var kh := clampf((b.y - 1.02) / 0.22, -1.0, 1.0)
	for i in 2:
		var s: float = PlayerFigure.SIDES[i]
		pole[i] = Vector3(s * 0.75, -0.55, 0.35)
		match st.kind:
			CatchState.Kind.SHOULDER:
				# A basket under a ball dropping in from behind him.
				grip[i] = b + lat * s * 0.11 + Vector3(0.0, -0.09, 0.0) + vdir * 0.03
				normal[i] = (Vector3.UP * 0.75 - vdir * 0.45 - lat * s * 0.35).normalized()
				fingers[i] = Vector3(vdir.x, 0.25, vdir.z)
				pole[i] = Vector3(s * 0.6, -0.75, 0.2)
			CatchState.Kind.LOW:
				grip[i] = b + lat * s * 0.10 + Vector3(0.0, -0.07, 0.0) + vdir * 0.05
				normal[i] = (Vector3.UP * 0.55 - vdir * 0.6 - lat * s * 0.35).normalized()
				fingers[i] = (Vector3.DOWN * 0.75 - Vector3(vdir.x, 0.0, vdir.z) * 0.6).normalized()
			CatchState.Kind.ONE_HAND, CatchState.Kind.SWAT:
				grip[i] = b + vdir * 0.09 + lat * s * 0.03
				normal[i] = -vdir
				fingers[i] = (Vector3.UP * (0.4 + 0.6 * maxf(kh, 0.0)) + lat * s * 0.7).normalized()
				pole[i] = Vector3(s * 0.9, -0.3, 0.2)
			_:
				grip[i] = b + lat * s * (BALL_R + 0.02) + vdir * 0.06
				normal[i] = (-lat * s * 0.62 - vdir * 0.78).normalized()
				fingers[i] = (Vector3.UP * kh + lat * s * (1.0 - absf(kh))).normalized()
				if b.y > 1.9:
					pole[i] = Vector3(s * 0.9, -0.2, -0.1)


## Where he would rather take a ball at `b`: closer in along its line, with
## his elbows bent, when the catch is one he can wait for.
func _comfort(st: CatchState, b: Vector3, v: Vector3) -> Vector3:
	match st.kind:
		CatchState.Kind.HANDS, CatchState.Kind.HIGH, CatchState.Kind.LOW, CatchState.Kind.BACK:
			pass
		_:
			return b
	var flat := Vector2(b.x, b.z)
	var way := Vector2(v.x, v.z)
	if flat.length() <= COMFORT or way.length() < 1.0 or v.length() < 1.0:
		return b
	var dir := v.normalized()
	var w := Vector2(dir.x, dir.z)
	# The first point along the ball's line that is as close as he likes,
	# or its nearest approach if it never is.
	var along := -flat.dot(w) / maxf(w.length_squared(), 0.01)
	if along <= 0.0:
		return b
	var near := (flat + w * along).length()
	var s := along
	if near < COMFORT:
		s = along - sqrt(COMFORT * COMFORT - near * near) / maxf(w.length(), 0.1)
	return b + dir * clampf(s, 0.0, MEET_MAX)


## How far, and which way, the hips have to go for the hands to get there.
func _lean_for(f: PlayerFigure, want: Array[float]) -> Vector3:
	var need := Vector3.ZERO
	for i in 2:
		if want[i] <= 0.0:
			continue
		var from := f.shoulder_at(i) - lean
		var to := grip[i] - from
		var over := to.length() - (ARM + 0.02)
		if over > 0.0:
			var push := to.normalized() * over
			if push.length() > need.length():
				need = push
	need.y = 0.0
	return need.limit_length(LEAN_MAX)


## The ball is his: it is drawn in from where he took it to his chest. Once
## it is in his hands it goes where his body goes, so it is kept relative to
## his chest: a man who is hit or falls takes it with him.
func _secure(f: PlayerFigure, p: Player, st: CatchState, out: Dictionary, dt: float) -> void:
	var body := f.torso_of(out)
	var chest := CHEST
	var total := st.secure + st.bobble_t
	if st.t < _arrive:
		anchor = _touch.lerp(_meet, st.t / _arrive)
		hands_c = _meet
		_local = body.affine_inverse() * anchor
		_hands_local = body.affine_inverse() * hands_c
	else:
		if st.bobble and st.t < st.bobble_t:
			# Not clean: it pops up off his hands and he has to find it again.
			anchor_v.y -= 9.0 * dt
			_local += anchor_v * dt
			var s := FigureIK.spring(_hands_local, hands_v, _local, 13.0, dt)
			_hands_local = s[0]
			hands_v = s[1]
		else:
			var s := FigureIK.spring(_local, anchor_v, chest, 4.6 / maxf(st.secure, 0.08), dt)
			_local = s[0]
			anchor_v = s[1]
			var h := FigureIK.spring(_hands_local, hands_v, _local, 30.0, dt)
			_hands_local = h[0]
			hands_v = h[1]
		anchor = body * _local
		hands_c = body * _hands_local
	var u := FigureIK.ease(st.bobble_t, total, st.t)
	for i in 2:
		var s: float = PlayerFigure.SIDES[i]
		var hug := body.basis * Vector3(s * (BALL_R + 0.02), -0.02, 0.03)
		var o := _off[i].lerp(hug, u)
		grip[i] = hands_c + o
		normal[i] = -o.normalized()
		fingers[i] = _fing[i].lerp(body.basis * Vector3(0.0, 0.35, -0.9), u).normalized()
		pole[i] = Vector3(s * 0.75, -0.6, 0.3)


## Into the carrying arm, and the other arm back to running.
func _tuck(f: PlayerFigure, _p: Player, st: CatchState, out: Dictionary) -> void:
	var u := FigureIK.ease(0.0, 1.0, clampf(st.t / maxf(st.tuck, 0.05), 0.0, 1.0))
	var c := 1 if st.carry_side > 0.0 else 0
	var socket := f.carry_point(c, out)
	var palm := f.palm_point(c, out)
	anchor = (f.torso_of(out) * _from).lerp(socket, u)
	holding = true
	for i in 2:
		var s: float = PlayerFigure.SIDES[i]
		if i == c:
			grip[i] = anchor + (palm - socket).lerp(Vector3(s * (BALL_R + 0.02), -0.02, 0.03), 1.0 - u)
			normal[i] = Vector3(-s, 0.2, 0.0).lerp(normal[i], 0.5).normalized()
		else:
			grip[i] = anchor + Vector3(s * (BALL_R + 0.02), -0.02, 0.03)
			normal[i] = Vector3(-s, 0.0, 0.0)
		fingers[i] = Vector3(0.0, 0.35, -0.9)


## It got away: his hands go after it for an instant, then he lets them drop.
func _lost(st: CatchState, ball_now: Vector3, want_arm: Array[float]) -> void:
	var chase := 0.12
	var gone := 0.34
	match st.result:
		"beaten", "miss":
			chase = 0.03
			gone = 0.24
		"deflect":
			chase = 0.02
			gone = 0.12
		"jarred":
			chase = 0.0
			gone = 0.05
	var w := 1.0 - FigureIK.ease(chase, gone, st.t)
	for i in 2:
		if st.hand != 0 and (st.hand > 0) != (i == 1):
			continue
		if arm[i] <= 0.01 and st.t > 0.05:
			continue
		var s: float = PlayerFigure.SIDES[i]
		if st.t <= chase:
			grip[i] = ball_now + _lat * s * (BALL_R + 0.03)
			normal[i] = (-_lat * s).normalized()
		want_arm[i] = w
