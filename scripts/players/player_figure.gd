class_name PlayerFigure
extends Node3D
## A low-poly football player assembled from boxes and a sphere, animated in
## code. No art files. Forward is -Z. Sizes are in yards (a player is ~2 tall).
##
## A pose is a set of joint angles (KEYS). Angles named for a limb are
## rotations about X: positive swings a hanging limb forward. On top of the
## pose, an arm or a leg can be aimed: given a point for the hand or the foot,
## the two bones are bent to reach it (see FigureIK), and the head can be
## turned to look at a point. That is how hands go to the ball.

const HIP_Y := 0.97
const UPPER_ARM := 0.32
const FOREARM := 0.30
const PALM := 0.075              # from the wrist to the middle of the palm
const THIGH := 0.48
const SHIN := 0.40
const SOLE := 0.09               # the ankle's height off the ground with the foot flat
const SHOULDER_Y := 0.50         # above the waist
const WAIST_Y := 0.08            # above the hips
const NECK_Y := 0.62             # above the waist
const STRIDE := 0.95 * (THIGH + SHIN)    # yards a foot under him covers per radian of the run cycle
const SKIN := [
	Color(0.93, 0.76, 0.62), Color(0.78, 0.58, 0.42),
	Color(0.55, 0.38, 0.26), Color(0.36, 0.24, 0.16),
]
const KEYS := [
	"hips_y", "hips_pitch", "hips_roll", "torso",
	"lh", "rh", "lk", "rk", "ls", "rs", "lsz", "rsz", "le", "re", "head", "hands_in", "lhz", "rhz",
	# Joints the first figure did not have. All rest at zero.
	"hips_x", "hips_z", "hips_yaw", "torso_y", "torso_z", "head_x", "head_z",
	"lsy", "rsy", "la", "ra",
]
const SIDES := [-1.0, 1.0]       # left, right: the order of every pair below
const LR := ["l", "r"]

static var _meshes := {}
static var _mats := {}

var hips: Node3D
var torso: Node3D
var head: Node3D
var sh: Array[Node3D] = [null, null]
var el: Array[Node3D] = [null, null]
var hand: Array[Node3D] = [null, null]
var carry: Array[Node3D] = [null, null]     # where a ball tucked under that arm sits
var hip: Array[Node3D] = [null, null]
var knee: Array[Node3D] = [null, null]
var foot: Array[Node3D] = [null, null]
var ring: MeshInstance3D
var _ring_color := Color(1.0, 0.9, 0.2)
var bulk := 1.0

var phase := 0.0
var clock := 0.0
var cur := {}

# Aiming, set each tick by whatever wants a limb somewhere (the catch layer).
# Points and directions are in the figure's own space. A weight of 0 leaves
# the limb to the pose.
var arm_w: Array[float] = [0.0, 0.0]
var arm_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]         # the middle of the palm
var arm_normal: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]   # the way the palm faces
var arm_fingers: Array[Vector3] = [Vector3.UP, Vector3.UP]
var arm_pole: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]       # the way the elbow points (torso space)
var leg_w: Array[float] = [0.0, 0.0]
var leg_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]         # the ankle
var foot_flat: Array[float] = [0.0, 0.0]                          # 1 = sole level with the ground
var look_w := 0.0
var look_at_point := Vector3.ZERO
var catcher := CatchAnim.new()
var _down_t := 0.0                # seconds he has been on the ground this time
var _down_as := ""

# Where things ended up, in the figure's space, after the last pose was set.
var palm_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var ankle_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hips_t := Transform3D.IDENTITY
var _torso_t := Transform3D.IDENTITY


static func _mat(c: Color, unshaded: bool = false) -> StandardMaterial3D:
	var key := "%s%s" % [c.to_html(), "u" if unshaded else ""]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


static func _box(size: Vector3) -> Mesh:
	var key := "b%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func _sphere(r: float) -> Mesh:
	var key := "s%s" % r
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 16
		m.rings = 8
		_meshes[key] = m
	return _meshes[key]


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func build(team: TeamData, number: int, p_bulk: float, skin_idx: int) -> void:
	var jersey := _mat(team.jersey)
	var pants := _mat(team.pants)
	var helmet := _mat(team.helmet)
	var accent := _mat(team.accent)
	var trim := _mat(team.trim)
	var stripe := _mat(team.pants_stripe)
	var socks := _mat(team.socks)
	var skin := _mat(SKIN[skin_idx % SKIN.size()])
	var dark := _mat(Color(0.12, 0.12, 0.13))
	var white := _mat(Color(0.92, 0.92, 0.92))
	var w := p_bulk
	bulk = p_bulk

	hips = _pivot(self, Vector3(0, HIP_Y, 0))
	_part(hips, _box(Vector3(0.40 * w, 0.20, 0.25 * w)), pants, Vector3(0, 0.02, 0))

	torso = _pivot(hips, Vector3(0, 0.08, 0))
	_part(torso, _box(Vector3(0.44 * w, 0.52, 0.26 * w)), jersey, Vector3(0, 0.28, 0))
	_part(torso, _box(Vector3(0.66 * w, 0.17, 0.33 * w)), jersey, Vector3(0, 0.50, 0))
	_part(torso, _box(Vector3(0.12, 0.10, 0.12)), skin, Vector3(0, 0.62, 0))
	head = _pivot(torso, Vector3(0, 0.62, 0))
	_part(head, _sphere(0.165), helmet, Vector3(0, 0.16, -0.01))
	_part(head, _box(Vector3(0.045, 0.03, 0.30)), accent, Vector3(0, 0.315, -0.01))
	_part(head, _box(Vector3(0.20, 0.11, 0.05)), dark, Vector3(0, 0.12, -0.165))

	for i in 2:
		var side: float = SIDES[i]
		var s_piv := _pivot(torso, Vector3(0.37 * w * side, SHOULDER_Y, 0))
		_part(s_piv, _box(Vector3(0.13 * w, UPPER_ARM + 0.02, 0.13 * w)), jersey, Vector3(0, -UPPER_ARM * 0.5 + 0.01, 0))
		# Two stripes round the sleeve.
		_part(s_piv, _box(Vector3(0.14 * w, 0.035, 0.14 * w)), trim, Vector3(0, -0.20, 0))
		_part(s_piv, _box(Vector3(0.14 * w, 0.035, 0.14 * w)), trim, Vector3(0, -0.265, 0))
		var e_piv := _pivot(s_piv, Vector3(0, -UPPER_ARM, 0))
		_part(e_piv, _box(Vector3(0.105, FOREARM, 0.105)), skin, Vector3(0, -FOREARM * 0.5, 0))
		# A gloved hand: a flat palm facing the body's middle, and a thumb.
		var h_piv := _pivot(e_piv, Vector3(0, -FOREARM, 0))
		_part(h_piv, _box(Vector3(0.055, 0.15, 0.12)), white, Vector3(0, -PALM, 0))
		_part(h_piv, _box(Vector3(0.05, 0.07, 0.045)), white, Vector3(-0.03 * side, -0.045, -0.075))
		var hip_piv := _pivot(hips, Vector3(0.12 * w * side, 0, 0))
		_part(hip_piv, _box(Vector3(0.175 * w, THIGH, 0.19 * w)), pants, Vector3(0, -THIGH * 0.5, 0))
		# A stripe down the outside of the leg.
		_part(hip_piv, _box(Vector3(0.02, THIGH, 0.06)), stripe, Vector3(0.0885 * w * side, -THIGH * 0.5, 0))
		var k_piv := _pivot(hip_piv, Vector3(0, -THIGH, 0))
		_part(k_piv, _box(Vector3(0.13, SHIN, 0.14)), socks, Vector3(0, -SHIN * 0.5, 0))
		var f_piv := _pivot(k_piv, Vector3(0, -SHIN, 0))
		_part(f_piv, _box(Vector3(0.14, SOLE, 0.29)), dark, Vector3(0, -SOLE * 0.5, -0.05))
		sh[i] = s_piv
		el[i] = e_piv
		hand[i] = h_piv
		carry[i] = _pivot(e_piv, Vector3(-0.05 * side, -FOREARM, -0.08))
		hip[i] = hip_piv
		knee[i] = k_piv
		foot[i] = f_piv

	for back: bool in [false, true]:
		var lab := Label3D.new()
		lab.text = str(number)
		lab.font_size = 96
		lab.pixel_size = 0.0032
		lab.outline_size = 0
		lab.modulate = team.numbers
		lab.shaded = false
		lab.double_sided = false
		lab.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		lab.position = Vector3(0, 0.27, (0.132 if back else -0.132) * w)
		lab.rotation.y = 0.0 if back else PI
		torso.add_child(lab)

	var rm := TorusMesh.new()
	rm.inner_radius = 0.62
	rm.outer_radius = 0.76
	rm.rings = 24
	rm.ring_segments = 6
	ring = MeshInstance3D.new()
	ring.mesh = rm
	ring.material_override = _mat(Color(1.0, 0.9, 0.2), true)
	ring.scale = Vector3(1, 0.12, 1)
	ring.position = Vector3(0, 0.04, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)

	for k: String in KEYS:
		cur[k] = 0.0
	cur["hips_y"] = HIP_Y
	_apply(cur, 0.0)


func _blank() -> Dictionary:
	var t := {}
	for k: String in KEYS:
		t[k] = 0.0
	t["hips_y"] = HIP_Y
	return t


## Taking the dummy down (see DummyTackle, which moves him and it). Returns
## how fast the pose is taken up.
func _sack(t: Dictionary, p: Player, dt: float) -> float:
	var now := p.timed_total - p.timed_left
	var near := "r" if p.play_side > 0.0 else "l"
	var far := "l" if p.play_side > 0.0 else "r"
	if p.anim not in ["sack_hit", "sack_chop"] and p.timed_left < DummyTackle.GETS_UP:
		# Up off it: a knee under him, then standing.
		var up := 1.0 - p.timed_left / DummyTackle.GETS_UP
		t["hips_y"] = lerpf(0.55, HIP_Y, up)
		t["torso"] = lerpf(-0.9, -0.1, up)
		t[near + "h"] = lerpf(1.5, 0.0, up)
		t[near + "k"] = lerpf(-1.7, 0.0, up)
		t[far + "h"] = lerpf(0.1, 0.0, up)
		t[far + "k"] = lerpf(-1.5, 0.0, up)
		t["ls"] = lerpf(0.9, 0.1, up)
		t["rs"] = lerpf(0.9, 0.1, up)
		return 15.0
	match p.anim:
		"sack_drive":
			# Arms round it, head to the side, legs churning; then down on top.
			t["ls"] = 1.45
			t["rs"] = 1.45
			t["lsz"] = -0.15
			t["rsz"] = -0.15
			t["le"] = 0.75
			t["re"] = 0.75
			t["hands_in"] = 0.35
			t["head"] = -0.5 * p.play_side
			if now < 0.52:
				phase += dt * 15.0
				t["lh"] = sin(phase) * 0.85
				t["rh"] = -sin(phase) * 0.85
				t["lk"] = -0.45 - 0.5 * maxf(cos(phase), 0.0)
				t["rk"] = -0.45 - 0.5 * maxf(-cos(phase), 0.0)
				t["torso"] = -0.5
				t["hips_y"] = 0.82
			else:
				t["hips_pitch"] = -1.35
				t["hips_y"] = 0.74
				t["lk"] = -0.35
				t["rk"] = -0.1
			return 22.0
		"sack_dive":
			# Flat out at the foot of it, and he hangs on.
			t["hips_pitch"] = -1.4
			t["hips_y"] = 0.62 if now < 0.2 else 0.24
			t["ls"] = 2.75
			t["rs"] = 2.75
			t["le"] = 0.1 if now < 0.16 else 0.9
			t["re"] = 0.1 if now < 0.16 else 0.9
			t["hands_in"] = 0.0 if now < 0.16 else 0.45
			t["lk"] = -0.15 if now < 0.3 else -0.7
			t["rk"] = -0.3
			t["lh"] = 0.12
			t["rh"] = -0.12
			return 24.0
		"sack_hit":
			# Coiled, then up and through it off the near shoulder.
			if now < 0.12:
				t["hips_y"] = 0.72
				t["torso"] = -0.85
				t["torso_y"] = 0.5 * p.play_side
				t["lk"] = -0.9
				t["rk"] = -0.9
				t["lh"] = 0.7
				t["rh"] = 0.5
			else:
				var on := clampf((now - 0.12) / 0.5, 0.0, 1.0)
				t["hips_y"] = lerpf(0.9, HIP_Y, on)
				t["torso"] = lerpf(-0.45, 0.0, on)
				t["torso_y"] = lerpf(0.75, 0.0, on) * p.play_side
				t[near + "h"] = lerpf(1.0, 0.0, on)
				t[near + "k"] = lerpf(-0.9, 0.0, on)
				t[far + "h"] = lerpf(-0.6, 0.0, on)
			t[near + "s"] = 0.9
			t[near + "sz"] = 0.35
			t[near + "e"] = 2.0
			t[far + "s"] = -0.4
			t[far + "e"] = 1.2
			return 30.0
		"sack_chop":
			# The arm goes up as he comes and down across it as he goes by.
			phase += dt * 12.0
			var slow := clampf(p.timed_left / 0.7, 0.0, 1.0)
			t["lh"] = sin(phase) * 0.8 * slow
			t["rh"] = -sin(phase) * 0.8 * slow
			t["lk"] = -0.3 - 0.8 * maxf(cos(phase), 0.0) * slow
			t["rk"] = -0.3 - 0.8 * maxf(-cos(phase), 0.0) * slow
			t["hips_y"] = 0.9
			t[far + "s"] = 0.9
			t[far + "e"] = 1.2
			if now < 0.15:
				t[near + "s"] = 3.0
				t[near + "sz"] = 0.3
				t[near + "e"] = 0.5
				t["torso"] = 0.05
				t["torso_y"] = 0.35 * p.play_side
			else:
				t[near + "s"] = 0.65
				t[near + "sz"] = 0.45 if now < 0.4 else 0.1
				t[near + "e"] = 0.15
				t["torso"] = -0.65 * slow
				t["torso_y"] = -0.4 * p.play_side * slow
			return 28.0
		_:               # "sack_drag"
			# Hold of it high up, then he sits down and takes it round with him.
			t[near + "s"] = 1.9 if now < 0.4 else 1.3
			t[far + "s"] = 1.6 if now < 0.4 else 1.5
			t["le"] = 0.8
			t["re"] = 0.8
			t["hands_in"] = 0.3
			if now < 0.32:
				t["torso"] = -0.15
				t["torso_y"] = -0.5 * p.play_side
				t["hips_y"] = 0.86
				t["lh"] = 0.45
				t["rh"] = 0.25
				t["lk"] = -0.7
				t["rk"] = -0.7
			else:
				t["hips_roll"] = -0.95 * p.play_side
				t["hips_pitch"] = 0.35
				t["hips_y"] = 0.26
				t["torso"] = -0.35
				t[near + "h"] = 0.9
				t[near + "k"] = -1.1
				t[far + "h"] = 0.35
				t[far + "k"] = -0.5
			return 20.0


func _run_cycle(t: Dictionary, p: Player, dt: float, scale: float) -> void:
	var sp := p.vel.length()
	var amp := clampf(sp / 8.5, 0.0, 1.0) * scale
	# The stride is as long as the ground he covers in it, so the foot under
	# him stays where he put it instead of skating.
	var cadence := lerpf(7.0, 11.5, clampf(sp / 9.5, 0.0, 1.0))
	var reach := clampf(sp / (STRIDE * cadence), 0.0, 1.08) * scale
	if sp > 0.3:
		phase += dt * cadence
	var s := sin(phase)
	var c := cos(phase)
	var backwards := sp > 0.5 and p.vel.dot(p.forward()) < -0.3 * sp
	if backwards:
		amp *= 0.6
		reach = -reach * 0.8
	t["lh"] = s * 0.95 * reach
	t["rh"] = -s * 0.95 * reach
	t["lk"] = -(0.2 + 0.95 * maxf(0.0, c)) * amp - 0.06
	t["rk"] = -(0.2 + 0.95 * maxf(0.0, -c)) * amp - 0.06
	t["ls"] = -s * 0.8 * amp
	t["rs"] = s * 0.8 * amp
	t["le"] = 0.25 + 1.1 * amp
	t["re"] = 0.25 + 1.1 * amp
	t["torso"] = -0.06 if backwards else -0.08 - 0.26 * amp
	t["hips_y"] = HIP_Y - 0.05 * amp + absf(c) * 0.035 * amp
	if p.has_ball:
		# Tucked under the arm away from the nearest tackler.
		var arm := _carry(p)
		t[arm + "s"] = 0.45
		t[arm + "e"] = 1.95
		t[arm + "sz"] = -0.15


## The arm he carries the ball in: "l" or "r".
func _carry(p: Player) -> String:
	return "r" if p.grab.carry_side > 0.0 else "l"


## Hips down by `sink`, the foot away from where he is going out wide in the
## ground and the other coming up to step that way. `hold` fades it out.
func _plant_leg(t: Dictionary, side: float, hold: float, sink: float) -> void:
	var out := "l" if side > 0.0 else "r"
	var step := "r" if side > 0.0 else "l"
	t["hips_y"] = lerpf(t["hips_y"], HIP_Y - sink, hold)
	t[out + "h"] = lerpf(t[out + "h"], 0.45, hold)
	t[out + "k"] = lerpf(t[out + "k"], -1.05, hold)
	t[out + "hz"] = 0.42 * hold
	t[step + "h"] = lerpf(t[step + "h"], 1.05, hold)
	t[step + "k"] = lerpf(t[step + "k"], -1.75, hold)


## Short steps on bent knees, whether or not he is going anywhere.
func _read_feet(t: Dictionary, p: Player, quick: float, hips_y: float) -> void:
	var beat := sin(clock * quick)
	phase += p.vel.length() * 0.02
	t["hips_y"] = hips_y + 0.012 * absf(beat)
	t["lh"] = 0.55 + 0.22 * maxf(0.0, beat)
	t["rh"] = 0.55 + 0.22 * maxf(0.0, -beat)
	t["lk"] = -1.0 - 0.5 * maxf(0.0, beat)
	t["rk"] = -1.0 - 0.5 * maxf(0.0, -beat)
	t["lhz"] = 0.14
	t["rhz"] = 0.14


func tick(dt: float, p: Player) -> void:
	clock += dt
	ring.visible = p.selected
	if p.selected and _ring_color != p.ring_color:
		_ring_color = p.ring_color
		ring.material_override = _mat(_ring_color, true)
	var t := _blank()
	var spin_yaw := 0.0
	var rate := 16.0
	if p.act == Player.Act.DOWN:
		if _down_as != p.down_style:
			_down_as = p.down_style
			_down_t = 0.0
		_down_t += dt
	else:
		_down_as = ""
	match p.anim:
		"stance3":
			t["hips_y"] = 0.66
			t["torso"] = -1.0
			t["lh"] = 1.0
			t["rh"] = 0.75
			t["lk"] = -1.5
			t["rk"] = -1.3
			t["rs"] = 1.0
			t["ls"] = 0.5
			t["le"] = 1.3
		"stance2":
			t["hips_y"] = 0.84
			t["torso"] = -0.42
			t["lh"] = 0.55
			t["rh"] = 0.55
			t["lk"] = -0.95
			t["rk"] = -0.95
			t["ls"] = 0.55
			t["rs"] = 0.55
			t["le"] = 0.5
			t["re"] = 0.5
		"stance_qb":
			t["hips_y"] = 0.80
			t["torso"] = -0.5
			t["lh"] = 0.6
			t["rh"] = 0.6
			t["lk"] = -1.05
			t["rk"] = -1.05
			t["ls"] = 0.95
			t["rs"] = 0.95
			t["le"] = 0.35
			t["re"] = 0.35
		"block":
			_run_cycle(t, p, dt, 0.45)
			t["hips_y"] = 0.86
			t["torso"] = -0.3
			t["ls"] = 1.35
			t["rs"] = 1.35
			t["le"] = 0.35
			t["re"] = 0.35
		"read":
			# Going through his reads: ball up by his chest in both hands, knees
			# bent, feet never still, head turning from one man to the next.
			_run_cycle(t, p, dt, 0.5)
			var bounce := sin(clock * 11.0)
			var still := 1.0 - clampf(p.vel.length() / 2.0, 0.0, 1.0)
			t["hips_y"] = 0.90 + 0.015 * absf(bounce)
			t["lh"] += 0.28 + 0.16 * maxf(0.0, bounce) * still
			t["rh"] += 0.28 + 0.16 * maxf(0.0, -bounce) * still
			t["lk"] += -0.5 - 0.35 * maxf(0.0, bounce) * still
			t["rk"] += -0.5 - 0.35 * maxf(0.0, -bounce) * still
			t["torso"] = -0.1
			t["ls"] = 0.5
			t["rs"] = 0.5
			t["rsz"] = 0.0
			t["le"] = 1.5
			t["re"] = 1.5
			t["hands_in"] = 0.85     # both hands meet on the ball
			t["head"] = p.look_yaw - p.look_body
			t["torso_y"] = p.look_body
		"pump":
			# A pump fake: the arm comes up and starts forward, and he pulls it
			# back down. His head goes with it and his shoulders stay square.
			_run_cycle(t, p, dt, 0.5)
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			rate = 30.0
			t["hips_y"] = 0.90
			t["ls"] = 1.0
			t["le"] = 0.8
			t["head"] = p.look_yaw
			if u < 0.35:
				t["rs"] = 3.5
				t["re"] = 1.3
			elif u < 0.6:
				t["rs"] = 2.3
				t["re"] = 0.7
			else:
				t["rs"] = 0.6
				t["re"] = 1.5
		"throw":
			_run_cycle(t, p, dt, 0.5)
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			rate = 30.0
			t["torso_y"] = p.look_body
			t["ls"] = 1.1
			t["le"] = 0.6
			if u < 0.3:
				t["rs"] = 3.5
				t["re"] = 1.3
				t["torso"] = 0.12
			else:
				t["rs"] = 1.3
				t["re"] = 0.1
				t["torso"] = -0.3
		"kick", "punt":
			# The plant foot goes down, the leg comes back and then through it,
			# as high as his head on a punt.
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			var back := FigureIK.bump(clampf(u / 0.32, 0.0, 1.0))
			var through := FigureIK.ease(0.2, 0.5, u) * (1.0 - FigureIK.ease(0.75, 1.0, u))
			var high := 2.2 if p.anim == "punt" else 1.5
			rate = 32.0
			t["hips_y"] = HIP_Y - 0.06
			t["lh"] = 0.25 * back
			t["lk"] = -0.35
			t["rh"] = -0.95 * back + high * through
			t["rk"] = -1.7 * back - 0.15 * through
			t["torso"] = -0.25 * back + 0.25 * through
			t["torso_y"] = -0.35 * back + 0.3 * through
			t["ls"] = 0.9 + 0.8 * through
			t["lsz"] = 0.9
			t["rs"] = -0.5 * through
			t["rsz"] = 0.6
		"hold":
			# The holder: one knee down, arms out for the snap.
			t["hips_y"] = 0.52
			t["torso"] = -0.45
			t["lh"] = 1.45
			t["lk"] = -1.6
			t["rh"] = 0.0
			t["rk"] = -1.65
			t["ls"] = 1.1
			t["rs"] = 1.1
			t["le"] = 0.3
			t["re"] = 0.3
		"fair_catch":
			_run_cycle(t, p, dt, 0.8)
			t["rs"] = 3.05
			t["rsz"] = 0.45 * sin(clock * 13.0)
			t["re"] = 0.1
			t["ls"] = 0.5
			t["le"] = 1.0
		"spike":
			# Straight down at his feet.
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			rate = 34.0
			t["rs"] = lerpf(2.9, 0.4, FigureIK.ease(0.1, 0.5, u))
			t["re"] = 0.4
			t["torso"] = -0.45 * FigureIK.ease(0.1, 0.5, u)
			t["ls"] = 0.6
			t["le"] = 0.8
		"catch":
			_run_cycle(t, p, dt, 1.0)
			t["ls"] = 2.3
			t["rs"] = 2.3
			t["le"] = 0.4
			t["re"] = 0.4
			t["torso"] = -0.05
		"catch_high", "swat":
			# Off the ground for the ball. A moment to gather, a knee driven
			# up, and legs that give when he comes down. Where his hands go is
			# the catch layer's business; these arms are only where they start.
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			var sink := FigureIK.bump(clampf(u / (Player.JUMP_GATHER * 1.7), 0.0, 1.0))
			var lift := Player.lift_at(u)
			var landing := FigureIK.ease(0.86, 1.0, u)
			var height := 0.62
			if p.grab.live():
				height = clampf(p.grab.at.y - 1.75, 0.16, 0.95)
			rate = 30.0
			t["hips_y"] = HIP_Y - 0.17 * sink - 0.12 * landing + height * lift
			t["torso"] = 0.12 * lift - 0.3 * sink - 0.2 * landing
			t["lh"] = 0.55 * sink + 0.75 * lift + 0.45 * landing
			t["lk"] = -1.1 * sink - 1.25 * lift - 0.9 * landing
			t["rh"] = 0.55 * sink - 0.22 * lift + 0.45 * landing
			t["rk"] = -1.1 * sink - 0.35 * lift - 0.9 * landing
			t["la"] = 0.5 * sink - 0.55 * lift
			t["ra"] = 0.5 * sink - 0.7 * lift
			if p.anim == "catch_high":
				t["ls"] = lerpf(-0.6, 2.9, FigureIK.ease(0.05, 0.4, u))
				t["rs"] = t["ls"]
				t["le"] = 0.35
				t["re"] = 0.35
			else:
				t["rs"] = lerpf(-0.6, 3.1, FigureIK.ease(0.05, 0.4, u))
				t["re"] = 0.05
				t["ls"] = 0.7
				t["le"] = 0.9
		"reach":
			# Hands going out to meet the ball, the near one leading.
			_run_cycle(t, p, dt, 0.8)
			rate = 24.0
			var up := lerpf(1.35, 2.9, p.play_height)
			var near := "r" if p.play_side > 0.0 else "l"
			var far := "l" if p.play_side > 0.0 else "r"
			t[near + "s"] = up
			t[near + "sz"] = 0.25
			t[near + "e"] = 0.1
			t[far + "s"] = up * 0.8
			t[far + "e"] = 0.5
			t["torso"] = lerpf(-0.35, 0.05, p.play_height)
		"break_up":
			# Arm out at the ball, then chopped down across his body.
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			var near := "r" if p.play_side > 0.0 else "l"
			var far := "l" if p.play_side > 0.0 else "r"
			_run_cycle(t, p, dt, 0.5)
			rate = 34.0
			if u < 0.22:
				# Full stretch: off his toes for a high one, lunging at a low one.
				t[near + "s"] = lerpf(1.6, 3.1, p.play_height)
				t[near + "sz"] = 0.3
				t[near + "e"] = 0.0
				t[far + "s"] = 0.5
				t[far + "sz"] = 0.6
				t[far + "e"] = 0.7
				t["torso"] = lerpf(-0.5, 0.15, p.play_height)
				t["hips_y"] = lerpf(0.82, HIP_Y + 0.22, p.play_height)
			else:
				# Follow-through, easing out as he gathers himself.
				var ease_out := clampf((1.0 - u) / 0.4, 0.0, 1.0)
				t[near + "s"] = 0.75 * ease_out
				t[near + "sz"] = -0.65 * ease_out
				t[near + "e"] = 0.35
				t[far + "s"] = -0.5 * ease_out
				t[far + "sz"] = 0.5 * ease_out
				t[far + "e"] = 0.6
				t["torso"] = -0.6 * ease_out
				t["hips_y"] = lerpf(HIP_Y, 0.84, ease_out)
				t["hips_roll"] = 0.18 * p.play_side * ease_out
				rate = 22.0
			# Sinking bends his knees rather than pushing his feet into the turf.
			var sink := clampf((HIP_Y - t["hips_y"]) / 0.15, 0.0, 1.0)
			for leg: String in ["l", "r"]:
				t[leg + "h"] += 0.55 * sink
				t[leg + "k"] -= 1.0 * sink
		"catch_rac":
			# In stride: hands out in front, already leaning upfield.
			_run_cycle(t, p, dt, 1.0)
			t["ls"] = 1.5
			t["rs"] = 1.5
			t["le"] = 0.55
			t["re"] = 0.55
			t["torso"] = -0.3
		"catch_fall":
			# Both hands on it and down he goes: his knees give, then he
			# tips over on to the turf, curled round the ball.
			var a := _down_t if p.act == Player.Act.DOWN else 0.0
			var buckle := FigureIK.ease(0.0, 0.24, a)
			var tip := FigureIK.ease(0.14, 0.52, a)
			var side := 1.0 if p.grab.carry_side > 0.0 else -1.0
			rate = 30.0
			t["hips_y"] = lerpf(lerpf(HIP_Y, 0.56, buckle), 0.25, tip) + 0.03 * FigureIK.bump((a - 0.5) / 0.2)
			t["hips_pitch"] = lerpf(-0.2 * buckle, -1.32, tip)
			t["hips_roll"] = 0.42 * tip * side
			t["torso"] = lerpf(-0.5 * buckle, -0.1, tip)
			t["lh"] = lerpf(0.95 * buckle, 0.55, tip)
			t["rh"] = lerpf(0.75 * buckle, 0.3, tip)
			t["lk"] = lerpf(-1.7 * buckle, -1.0, tip)
			t["rk"] = lerpf(-1.5 * buckle, -0.6, tip)
			t["ls"] = 1.0
			t["rs"] = 1.0
			t["le"] = 1.9
			t["re"] = 1.9
			t["head_x"] = -0.3 * tip
		"lay_out":
			# Thrown flat out at a ball he could not run to.
			var u := 1.0 - p.dive_t / Player.DIVE_TIME
			var go := FigureIK.ease(0.0, 0.5, u)
			rate = 34.0
			t["hips_pitch"] = lerpf(-0.5, -1.4, go)
			t["hips_y"] = lerpf(0.82, 0.64, go) - 0.16 * FigureIK.ease(0.6, 1.0, u)
			t["torso"] = 0.14 * go
			t["ls"] = lerpf(1.3, 2.7, go)
			t["rs"] = t["ls"]
			t["le"] = 0.2
			t["re"] = 0.2
			t["lh"] = lerpf(-0.55, 0.12, go)
			t["lk"] = lerpf(-0.2, -0.2, go)
			t["rh"] = lerpf(0.95, -0.02, go)
			t["rk"] = lerpf(-1.5, -0.55, go)
			t["la"] = -0.7
			t["ra"] = -0.7
			t["head_x"] = 0.75 * go
		"catch_dive":
			# He comes down with it, slides, and rolls on to the ball.
			var a := _down_t
			var land := FigureIK.ease(0.0, 0.13, a)
			var settle := FigureIK.ease(0.16, 0.62, a)
			var side := 1.0 if p.grab.carry_side > 0.0 else -1.0
			rate = 34.0
			t["hips_pitch"] = lerpf(-1.4, -1.5, land)
			t["hips_y"] = lerpf(0.5, 0.2, land) + 0.035 * FigureIK.bump((a - 0.13) / 0.16)
			t["hips_roll"] = 0.6 * settle * side
			t["torso"] = lerpf(0.14, -0.12, settle)
			t["ls"] = lerpf(2.7, 1.15, settle)
			t["rs"] = t["ls"]
			t["le"] = lerpf(0.2, 1.85, settle)
			t["re"] = t["le"]
			t["lh"] = lerpf(0.12, 0.35, settle)
			t["lk"] = lerpf(-0.2, -0.75, settle)
			t["rh"] = 0.0
			t["rk"] = lerpf(-0.55, -0.3, settle)
			t["la"] = -0.7
			t["ra"] = -0.7
			t["head_x"] = lerpf(0.75, 0.1, settle)
		"dive_miss":
			# Flat on his front with nothing in his hands, then up again.
			var a := _down_t
			var land := FigureIK.ease(0.0, 0.13, a)
			var up := FigureIK.ease(0.5, 0.9, a)
			rate = 34.0
			t["hips_pitch"] = lerpf(lerpf(-1.4, -1.52, land), -0.8, up)
			t["hips_y"] = lerpf(lerpf(0.5, 0.2, land), 0.55, up) + 0.035 * FigureIK.bump((a - 0.13) / 0.16)
			t["ls"] = lerpf(lerpf(2.7, 2.45, land), 1.2, up)
			t["rs"] = t["ls"]
			t["le"] = lerpf(lerpf(0.2, 0.5, land), 1.2, up)
			t["re"] = t["le"]
			t["lh"] = lerpf(0.1, 1.2, up)
			t["lk"] = lerpf(-0.2, -1.7, up)
			t["rh"] = lerpf(0.0, 0.5, up)
			t["rk"] = lerpf(-0.4, -1.6, up)
			t["la"] = -0.7 * (1.0 - up)
			t["ra"] = -0.7 * (1.0 - up)
			t["head_x"] = lerpf(0.75, -0.2, land) * (1.0 - up)
		"strafe":
			# Square and low, weight on both feet, hands ready.
			_run_cycle(t, p, dt, 0.5)
			t["hips_y"] = 0.84
			t["hips_roll"] = sin(phase) * 0.07
			t["torso"] = -0.32
			t["ls"] = 0.55
			t["rs"] = 0.55
			t["lsz"] = 0.5
			t["rsz"] = 0.5
			t["le"] = 1.0
			t["re"] = 1.0
		"sidestep":
			# A hop to one side with the ball held high in both hands.
			_run_cycle(t, p, dt, 0.6)
			var right := Vector3(cos(p.heading), 0.0, -sin(p.heading))
			t["hips_roll"] = -0.4 * p.move_dir.dot(right)
			t["hips_y"] = 0.84
			t["ls"] = 1.5
			t["le"] = 1.5
			t["rs"] = 1.6
			t["re"] = 1.6
		"cut":
			# A receiver's cut: he sinks, sticks the outside foot in the ground
			# and comes out of it leaning the new way, arms still driving.
			_run_cycle(t, p, dt, 0.7)
			rate = 26.0
			var u := 1.0 - p.plant_left / Player.PLANT_TIME
			var hold := clampf((1.0 - u) / 0.6, 0.0, 1.0)
			if p.grab.live() and p.has_ball:
				hold *= 0.45        # turning upfield with a ball he is still putting away
			_plant_leg(t, p.plant_side, hold, 0.16 + 0.08 * p.plant_sharp)
			t["hips_roll"] = -lerpf(0.36, 0.14, p.plant_sharp) * p.plant_side * hold
			# Coming back to the ball he has to sit down to stop first.
			t["torso"] = lerpf(-0.42, lerpf(-0.30, -0.05, p.plant_sharp), hold)
			t["head"] = -0.7 * p.plant_side * hold
			if not p.has_ball or _carry(p) != "r":
				t["rs"] = 0.75 * p.plant_side
				t["re"] = 1.5
			if not p.has_ball or _carry(p) != "l":
				t["ls"] = -0.75 * p.plant_side
				t["le"] = 1.5
		"read_lb":
			# A linebacker's read steps: low and square, short quick steps in
			# place, hands ready in front of him.
			_read_feet(t, p, 13.0, 0.88)
			t["torso"] = -0.42
			t["ls"] = 0.75
			t["rs"] = 0.75
			t["lsz"] = 0.3
			t["rsz"] = 0.3
			t["le"] = 1.25
			t["re"] = 1.25
		"read_db":
			# A defensive back's: a pedal, weight over his toes, arms pumping.
			_read_feet(t, p, 16.0, 0.90)
			var pump := sin(clock * 16.0)
			t["torso"] = -0.34
			t["ls"] = 0.25 - 0.45 * pump
			t["rs"] = 0.25 + 0.45 * pump
			t["le"] = 1.5
			t["re"] = 1.5
		"break_lb":
			# Out of his stance and downhill: a hard first step, pads low, the
			# near arm ripping through as if there were a blocker there.
			_run_cycle(t, p, dt, 0.9)
			rate = 24.0
			var u := 1.0 - p.plant_left / Player.PLANT_TIME
			var hold := clampf((1.0 - u) / 0.55, 0.0, 1.0)
			_plant_leg(t, p.plant_side, hold, 0.17)
			t["hips_roll"] = -0.2 * p.plant_side * hold
			t["torso"] = lerpf(-0.45, -0.68, hold)
			var near := "r" if p.plant_side > 0.0 else "l"
			var far := "l" if p.plant_side > 0.0 else "r"
			t[near + "s"] = lerpf(1.3, -0.5, hold)
			t[near + "e"] = 1.3
			t[far + "s"] = 0.9 * hold
			t[far + "e"] = 1.1
		"break_db":
			# Out of the pedal: the back foot sticks behind him, hips open to
			# where he is going, and he drives off it.
			_run_cycle(t, p, dt, 0.9)
			rate = 28.0
			var u := 1.0 - p.plant_left / Player.PLANT_TIME
			var hold := clampf((1.0 - u) / 0.6, 0.0, 1.0)
			_plant_leg(t, p.plant_side, hold, 0.13)
			var back := "l" if p.plant_side > 0.0 else "r"
			t[back + "h"] = lerpf(t[back + "h"], -0.35, hold)
			t[back + "k"] = lerpf(t[back + "k"], -0.55, hold)
			t["hips_roll"] = -0.28 * p.plant_side * hold
			t["torso"] = lerpf(-0.36, -0.52, hold)
			t["ls"] = 0.8 * p.plant_side
			t["rs"] = -0.8 * p.plant_side
			t["le"] = 1.6
			t["re"] = 1.6
		"wrap":
			# Breaking down to tackle: low, arms wide.
			_run_cycle(t, p, dt, 0.8)
			t["hips_y"] = 0.80
			t["torso"] = -0.55
			t["ls"] = 1.4
			t["rs"] = 1.4
			t["lsz"] = 0.6
			t["rsz"] = 0.6
			t["le"] = 0.5
			t["re"] = 0.5
		"hit":
			# Through the runner shoulder first.
			t["hips_pitch"] = -1.15
			t["hips_y"] = 0.5
			t["ls"] = 1.1
			t["rs"] = 1.1
			t["le"] = 1.5
			t["re"] = 1.5
			t["lk"] = -0.4
			t["rk"] = -0.1
		"sack_drive", "sack_dive", "sack_hit", "sack_chop", "sack_drag":
			rate = _sack(t, p, dt)
		"juke_l", "juke_r":
			_run_cycle(t, p, dt, 1.0)
			t["hips_roll"] = 0.38 if p.anim == "juke_l" else -0.38
			t["hips_y"] = 0.86
		"spin":
			_run_cycle(t, p, dt, 0.8)
			var total: float = Player.MOVE_TIME[Player.Move.SPIN]
			spin_yaw = (1.0 - clampf(p.move_t / total, 0.0, 1.0)) * TAU
			t["hips_y"] = 0.88
		"truck":
			_run_cycle(t, p, dt, 1.0)
			t["torso"] = -0.8
			t["ls"] = 1.2
			t["le"] = 1.6
			t["hips_y"] = 0.86
		"dive", "tackle":
			t["hips_pitch"] = -1.4
			t["hips_y"] = 0.42
			t["ls"] = 2.7
			t["rs"] = 2.7
			t["lk"] = -0.2
			t["rk"] = -0.2
			if p.has_ball:
				t[_carry(p) + "s"] = 0.5
				t[_carry(p) + "e"] = 1.9
		"down_front":
			t["hips_pitch"] = -1.5
			t["hips_y"] = 0.2
			t["ls"] = 2.4
			t["rs"] = 0.4
			t["re"] = 1.6
			t["lk"] = -0.3
			rate = 11.0
		"down_back":
			t["hips_pitch"] = 1.45
			t["hips_y"] = 0.2
			t["lsz"] = 1.0
			t["rsz"] = 1.0
			t["rk"] = -0.7
			rate = 11.0
		"stumble":
			_run_cycle(t, p, dt, 0.6)
			t["torso"] = -0.95
			t["hips_y"] = 0.74
			t["ls"] = 1.2
			t["rs"] = 0.9
		"celebrate":
			t["ls"] = 3.0
			t["rs"] = 3.0
			t["lsz"] = 0.3
			t["rsz"] = 0.3
			t["hips_y"] = HIP_Y + absf(sin(clock * 7.0)) * 0.28
			if p.has_ball:
				t[_carry(p) + "e"] = 0.2
		_:
			_run_cycle(t, p, dt, 1.0)

	var w := 1.0 - exp(-rate * dt)
	for k: String in KEYS:
		cur[k] = lerpf(cur[k], t[k], w)
	# The catch layer works on a copy: what it adds is eased by its own
	# timing, and must not leak into the pose underneath.
	for i in 2:
		arm_w[i] = 0.0
		leg_w[i] = 0.0
		foot_flat[i] = 0.0
	look_w = 0.0
	var out := cur
	if catcher.active(p):
		out = cur.duplicate()
		catcher.pose(self, p, out, dt)
	else:
		catcher.rest(dt)
	_apply(out, spin_yaw)


## Where the ball is drawn when this man has it.
func ball_world(p: Player) -> Vector3:
	if catcher.holding:
		return global_transform * catcher.anchor
	return carry[1 if p.grab.carry_side > 0.0 else 0].global_position


## Where pose `v` puts the torso, in the figure's space.
func torso_of(v: Dictionary) -> Transform3D:
	var hips_t := Transform3D(
		Basis.from_euler(Vector3(v["hips_pitch"], v["hips_yaw"], v["hips_roll"])),
		Vector3(v["hips_x"], v["hips_y"], v["hips_z"]))
	return hips_t * Transform3D(Basis.from_euler(Vector3(v["torso"], v["torso_y"], v["torso_z"])), Vector3(0.0, WAIST_Y, 0.0))


## The forearm of arm `i` under pose `v`, with nothing aimed, in the figure's space.
func _forearm(i: int, v: Dictionary) -> Transform3D:
	var side: float = SIDES[i]
	var n: String = LR[i]
	var hips_t := Transform3D(
		Basis.from_euler(Vector3(v["hips_pitch"], v["hips_yaw"], v["hips_roll"])),
		Vector3(v["hips_x"], v["hips_y"], v["hips_z"]))
	var torso_t := hips_t * Transform3D(Basis.from_euler(Vector3(v["torso"], v["torso_y"], v["torso_z"])), Vector3(0.0, WAIST_Y, 0.0))
	var s_b := Basis.from_euler(Vector3(v[n + "s"], side * (v["hands_in"] + v[n + "sy"]), side * v[n + "sz"]))
	return torso_t * Transform3D(s_b, Vector3(0.37 * bulk * side, SHOULDER_Y, 0.0)) * Transform3D(Basis(Vector3.RIGHT, v[n + "e"]), Vector3(0.0, -UPPER_ARM, 0.0))


## Where a ball carried in arm `i` sits under pose `v`.
func carry_point(i: int, v: Dictionary) -> Vector3:
	return _forearm(i, v) * Vector3(-0.05 * SIDES[i], -FOREARM, -0.08)


## Where the palm of arm `i` is under pose `v`.
func palm_point(i: int, v: Dictionary) -> Vector3:
	return _forearm(i, v) * Vector3(0.0, -FOREARM - PALM, 0.0)


## A point on the field, in the figure's own space.
func to_figure(world: Vector3) -> Vector3:
	return global_transform.affine_inverse() * world


## A direction on the field, in the figure's own space.
func dir_to_figure(world: Vector3) -> Vector3:
	return global_transform.basis.inverse() * world


## Where the ball sits when both hands have it: between the palms.
func between_palms() -> Vector3:
	return global_transform * ((palm_at[0] + palm_at[1]) * 0.5)


func palm_world(i: int) -> Vector3:
	return global_transform * palm_at[i]


## The hip joint of leg `i`, in the figure's space, as the last pose left it.
func hip_at(i: int) -> Vector3:
	return _hips_t * Vector3(0.12 * bulk * SIDES[i], 0.0, 0.0)


## The shoulder joint, in the figure's space, as the last pose left it.
func shoulder_at(i: int) -> Vector3:
	return _torso_t * Vector3(0.37 * bulk * SIDES[i], SHOULDER_Y, 0.0)


func chest_at() -> Vector3:
	return _torso_t * Vector3(0.0, 0.36, -0.16 * bulk)


## Sets every joint from a pose, then bends the limbs that are being aimed.
func _apply(v: Dictionary, spin_yaw: float) -> void:
	_hips_t = Transform3D(
		Basis.from_euler(Vector3(v["hips_pitch"], spin_yaw + v["hips_yaw"], v["hips_roll"])),
		Vector3(v["hips_x"], v["hips_y"], v["hips_z"]))
	hips.transform = _hips_t
	var torso_b := Basis.from_euler(Vector3(v["torso"], v["torso_y"], v["torso_z"]))
	torso.basis = torso_b
	_torso_t = _hips_t * Transform3D(torso_b, Vector3(0.0, WAIST_Y, 0.0))

	var head_b := Basis.from_euler(Vector3(v["head_x"], v["head"], v["head_z"]))
	if look_w > 0.001:
		var to := _torso_t.affine_inverse() * look_at_point - Vector3(0.0, NECK_Y + 0.16, 0.0)
		var yaw := clampf(atan2(-to.x, -to.z), -1.45, 1.45)
		var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 1.0)
		head_b = Basis(Quaternion(head_b).slerp(Quaternion(Basis.from_euler(Vector3(pitch, yaw, 0.0))), look_w))
	head.basis = head_b

	for i in 2:
		var side: float = SIDES[i]
		var n: String = LR[i]
		# Arms.
		var s_at := Vector3(0.37 * bulk * side, SHOULDER_Y, 0.0)
		var s_b := Basis.from_euler(Vector3(v[n + "s"], side * (v["hands_in"] + v[n + "sy"]), side * v[n + "sz"]))
		var bend: float = v[n + "e"]
		var h_b := Basis.IDENTITY
		if arm_w[i] > 0.001:
			var aw := clampf(arm_w[i], 0.0, 1.0)
			var want := FigureIK.hand_basis(arm_normal[i], arm_fingers[i], side)
			# The wrist is behind the palm, back along the fingers.
			var wrist := arm_at[i] + want.y * PALM
			var inv := _torso_t.affine_inverse()
			var sol := FigureIK.two_bone(s_at, inv * wrist, UPPER_ARM, FOREARM, arm_pole[i], false)
			s_b = Basis(Quaternion(s_b).slerp(Quaternion(sol[0] as Basis), aw))
			bend = lerpf(bend, sol[1], aw)
			var fore := _torso_t.basis * s_b * Basis(Vector3.RIGHT, bend)
			var local := fore.inverse() * want
			h_b = Basis(Quaternion.IDENTITY.slerp(Quaternion(local.orthonormalized()), aw))
		sh[i].basis = s_b
		el[i].rotation = Vector3(bend, 0.0, 0.0)
		hand[i].basis = h_b
		var arm_t := _torso_t * Transform3D(s_b, s_at)
		var fore_t := arm_t * Transform3D(Basis(Vector3.RIGHT, bend), Vector3(0.0, -UPPER_ARM, 0.0))
		palm_at[i] = fore_t * Transform3D(h_b, Vector3(0.0, -FOREARM, 0.0)) * Vector3(0.0, -PALM, 0.0)

		# Legs.
		var hip_at := Vector3(0.12 * bulk * side, 0.0, 0.0)
		var hip_b := Basis.from_euler(Vector3(v[n + "h"], 0.0, side * v[n + "hz"]))
		var fold: float = v[n + "k"]
		var ankle: float = v[n + "a"]
		var foot_b := Basis(Vector3.RIGHT, ankle)
		if leg_w[i] > 0.001:
			var lw := clampf(leg_w[i], 0.0, 1.0)
			var inv_h := _hips_t.affine_inverse()
			var sol := FigureIK.two_bone(hip_at, inv_h * leg_at[i], THIGH, SHIN, Vector3(0.12 * side, 0.0, -1.0), true)
			hip_b = Basis(Quaternion(hip_b).slerp(Quaternion(sol[0] as Basis), lw))
			fold = lerpf(fold, sol[1], lw)
		var shin_b := _hips_t.basis * hip_b * Basis(Vector3.RIGHT, fold)
		if foot_flat[i] > 0.001:
			# Level with the ground and pointing the way the figure faces.
			var level := shin_b.inverse() * Basis(Vector3.UP, spin_yaw + v["hips_yaw"])
			foot_b = Basis(Quaternion(foot_b).slerp(Quaternion(level.orthonormalized()), clampf(foot_flat[i], 0.0, 1.0)))
		hip[i].basis = hip_b
		knee[i].rotation = Vector3(fold, 0.0, 0.0)
		foot[i].basis = foot_b
		ankle_at[i] = _hips_t * Transform3D(hip_b, hip_at) * Transform3D(Basis(Vector3.RIGHT, fold), Vector3(0.0, -THIGH, 0.0)) * Vector3(0.0, -SHIN, 0.0)
