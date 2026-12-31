class_name Ball
extends Node3D
## The football. `position` is the logical position used by the rules; the
## mesh is a child that gets snapped to the carrier's hand for display.

enum S { DEAD, HELD, HOMING, PASS, LOOSE, KICK }

var state: int = S.DEAD
var holder: Player = null
var vel := Vector3.ZERO
var t := 0.0
var T := 0.0
var from := Vector3.ZERO
var land_point := Vector3.ZERO
var target: Player = null       # intended receiver (PASS) or recipient (HOMING)
var thrower: Player = null
var height: int = FC.LEVEL      # where a pass was put: FC.LEVEL, HIGH or LOW
var landed := 0                 # a kicked ball: how many times it has come down
var wind := Vector3.ZERO        # and what the wind does to it until it first comes down (Wind.push)
var keep := 0.4                 # and the share of its pace it kept the last time
var checked := {}               # defenders who already had a play on this pass

var mesh: MeshInstance3D = null
var marker: MeshInstance3D = null
var _spin := 0.0
var _drawn_for: Player = null   # whose hands it is being drawn in
var _slip := Vector3.ZERO       # how far from his grip it was when he got it
var _slip_t := 0.0
var _drawn_at := Vector3.INF    # where it was drawn last frame

const SHAPE := Vector3(1.0, 1.0, 1.7)
static var GRIP_TIME := 0.07    # seconds to bring it from where it was to his grip


func setup(visual: bool) -> void:
	name = "Ball"
	if not visual:
		return
	mesh = MeshInstance3D.new()
	mesh.mesh = _shape()
	mesh.scale = SHAPE
	process_priority = 10       # after the players, so their hands are where they will be drawn
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ball/football.gdshader")
	mesh.material_override = mat
	add_child(mesh)

	var rm := TorusMesh.new()
	rm.inner_radius = 0.75
	rm.outer_radius = 0.95
	rm.rings = 24
	rm.ring_segments = 6
	marker = MeshInstance3D.new()
	marker.mesh = rm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 1, 1, 0.75)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = mm
	marker.scale = Vector3(1, 0.1, 1)
	marker.top_level = true
	marker.visible = false
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)


## A football before SHAPE stretches it: as long as it is wide, with its ends
## drawn in to points.
static func _shape() -> ArrayMesh:
	const R := 0.125
	const ROUND := 24
	const LONG := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LONG + 1:
		var a := PI * i / LONG
		var z := -cos(a)
		var r := pow(sin(a), 1.45)
		var slope := 1.45 * pow(maxf(sin(a), 0.0001), 0.45) * cos(a)      # of r, against a
		for j in ROUND + 1:
			var b := TAU * j / ROUND
			var out := Vector3(sin(b), cos(b), 0.0)
			st.set_normal((out * maxf(sin(a), 0.02) - Vector3(0, 0, slope)).normalized())
			st.add_vertex((out * r + Vector3(0, 0, z)) * R)
	for i in LONG:
		for j in ROUND:
			var k := i * (ROUND + 1) + j
			for v: int in [k, k + 1, k + ROUND + 1, k + 1, k + ROUND + 2, k + ROUND + 1]:
				st.add_index(v)
	return st.commit()


func _clear_holder() -> void:
	if holder != null:
		holder.has_ball = false
	holder = null


func give(p: Player) -> void:
	_clear_holder()
	holder = p
	p.has_ball = true
	state = S.HELD
	target = null
	vel = Vector3.ZERO
	position = p.position + Vector3(0, 1.2, 0)


func place(pos: Vector3) -> void:
	_clear_holder()
	state = S.DEAD
	target = null
	vel = Vector3.ZERO
	position = pos


## A short, guaranteed exchange (snap or pitch) that tracks its recipient.
func home_to(p: Player, from_pos: Vector3, time: float) -> void:
	_clear_holder()
	state = S.HOMING
	target = p
	from = from_pos
	position = from_pos
	t = 0.0
	T = maxf(time, 0.05)


## A forward pass on a ballistic arc that lands on `to` after `time` seconds.
func throw_pass(from_pos: Vector3, to: Vector3, time: float, recv: Player, by: Player, put: int = FC.LEVEL) -> void:
	_clear_holder()
	state = S.PASS
	position = from_pos
	from = from_pos
	land_point = to
	t = 0.0
	T = maxf(time, 0.1)
	vel = Vector3(
		(to.x - from_pos.x) / T,
		(to.y - from_pos.y + 0.5 * FC.GRAVITY * T * T) / T,
		(to.z - from_pos.z) / T)
	target = recv
	thrower = by
	height = put
	checked = {}


## A kicked ball, or one that has been knocked loose from a kick. It flies,
## bounces and rolls until somebody has it. Whoever is running the kick
## changes `keep` and turns `vel` after a bounce: a football never comes up
## the way it went down. `blown` is the push of the wind.
func kick(from_pos: Vector3, how: Vector3, blown: Vector3 = Vector3.ZERO) -> void:
	_clear_holder()
	state = S.KICK
	target = null
	thrower = null
	position = from_pos
	from = from_pos
	vel = how
	t = 0.0
	T = 60.0
	landed = 0
	checked = {}
	wind = blown
	land_point = falls_at(0.13)["at"]


## Where and when a ball in the air comes down to height `y`: {"at", "in"}.
func falls_at(y: float) -> Dictionary:
	var up := maxf(position.y - y, 0.0)
	var left := (vel.y + sqrt(vel.y * vel.y + 2.0 * FC.GRAVITY * up)) / FC.GRAVITY
	left = maxf(left, 0.0)
	var at := position + vel * left + wind * (0.5 * left * left)
	return {"at": Vector3(at.x, y, at.z), "in": left}


func go_loose() -> void:
	_clear_holder()
	state = S.LOOSE
	target = null


func time_left() -> float:
	return maxf(T - t, 0.0)


## Where a pass will be `ahead` seconds from now.
func point_in(ahead: float) -> Vector3:
	return position + vel * ahead + Vector3(0.0, -0.5 * FC.GRAVITY * ahead * ahead, 0.0)


func step(dt: float) -> void:
	match state:
		S.HELD:
			position = holder.position + Vector3(0, 1.2, 0)
		S.HOMING:
			t += dt
			var u := clampf(t / T, 0.0, 1.0)
			var dst := target.position + Vector3(0, 1.2, 0)
			position = from.lerp(dst, u) + Vector3(0, sin(u * PI) * 0.35, 0)
		S.PASS:
			t += dt
			vel.y -= FC.GRAVITY * dt
			position += vel * dt
		S.KICK:
			t += dt
			if position.y <= 0.14 and absf(vel.y) < 0.6:
				# Rolling: it slows down, end over end.
				position.y = 0.13
				vel = Vector3(vel.x, 0.0, vel.z).move_toward(Vector3.ZERO, 5.5 * dt)
				position += vel * dt
				return
			vel.y -= FC.GRAVITY * dt
			vel += wind * dt
			position += vel * dt
			if position.y <= 0.13 and vel.y < 0.0:
				position.y = 0.13
				landed += 1
				wind = Vector3.ZERO
				vel = Vector3(vel.x * keep, -vel.y * 0.45 if vel.y < -2.2 else 0.0, vel.z * keep)
				land_point = falls_at(0.13)["at"]
		S.LOOSE:
			vel.y -= FC.GRAVITY * dt
			position += vel * dt
			if position.y <= 0.13:
				position.y = 0.13
				vel = Vector3(vel.x * 0.35, 0.0, vel.z * 0.35)
				if vel.length() < 0.5:
					vel = Vector3.ZERO


func _process(dt: float) -> void:
	if mesh == null:
		return
	marker.visible = (state == S.PASS and target != null) or (state == S.KICK and landed == 0 and T - t > 0.0 and land_point.distance_to(from) > 12.0)
	if marker.visible:
		marker.global_position = Vector3(land_point.x, 0.05, land_point.z)
	if state == S.HELD and holder != null and holder.figure != null:
		# In his hands. It is brought there from wherever it was last drawn
		# over a few frames, so it never jumps into a grip.
		var want := holder.figure.ball_world(holder)
		if _drawn_for != holder:
			_drawn_for = holder
			_slip = (_drawn_at - want) if _drawn_at != Vector3.INF else Vector3.ZERO
			_slip_t = 1.0
		_slip_t = maxf(0.0, _slip_t - dt / GRIP_TIME)
		mesh.global_position = want + _slip * (_slip_t * _slip_t)
		_drawn_at = mesh.global_position
		var held := Quaternion(Vector3.UP, holder.heading)
		mesh.global_basis = Basis(mesh.global_basis.orthonormalized().get_rotation_quaternion().slerp(held, 1.0 - exp(-14.0 * dt))).scaled(SHAPE)
		return
	_drawn_for = null
	mesh.position = Vector3.ZERO
	if state == S.KICK and vel.length() > 0.5:
		# End over end.
		_spin += dt * clampf(vel.length(), 3.0, 16.0)
		mesh.basis = Basis(Vector3.UP, atan2(-vel.x, -vel.z)) * Basis(Vector3.RIGHT, -_spin)
		mesh.scale = SHAPE
	elif (state == S.PASS or state == S.LOOSE) and vel.length() > 1.0:
		_spin += dt * 22.0
		var dir := vel.normalized()
		if absf(dir.y) < 0.98:
			mesh.look_at(global_position + dir, Vector3.UP)
			mesh.rotate_object_local(Vector3(0, 0, 1), _spin)
	elif state == S.DEAD:
		mesh.rotation = Vector3.ZERO
	_drawn_at = mesh.global_position
