class_name PlayerFigure
extends Node3D
## A low-poly football player assembled from boxes and a sphere, animated in
## code. No art files. Forward is -Z. Sizes are in yards (a player is ~2 tall).
##
## Joint angles are rotations about X: positive swings a hanging limb forward.

const HIP_Y := 0.97
const SKIN := [
	Color(0.93, 0.76, 0.62), Color(0.78, 0.58, 0.42),
	Color(0.55, 0.38, 0.26), Color(0.36, 0.24, 0.16),
]
const KEYS := [
	"hips_y", "hips_pitch", "hips_roll", "torso",
	"lh", "rh", "lk", "rk", "ls", "rs", "lsz", "rsz", "le", "re", "head", "hands_in", "lhz", "rhz",
]

static var _meshes := {}
static var _mats := {}

var hips: Node3D
var torso: Node3D
var head: Node3D
var l_hip: Node3D
var r_hip: Node3D
var l_knee: Node3D
var r_knee: Node3D
var l_sh: Node3D
var r_sh: Node3D
var l_el: Node3D
var r_el: Node3D
var hand_r: Node3D
var ring: MeshInstance3D
var _ring_color := Color(1.0, 0.9, 0.2)

var phase := 0.0
var clock := 0.0
var cur := {}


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


func build(team: TeamData, number: int, bulk: float, skin_idx: int) -> void:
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
	var w := bulk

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

	for side: float in [-1.0, 1.0]:
		var sh := _pivot(torso, Vector3(0.37 * w * side, 0.50, 0))
		_part(sh, _box(Vector3(0.13 * w, 0.32, 0.13 * w)), jersey, Vector3(0, -0.14, 0))
		# Two stripes round the sleeve.
		_part(sh, _box(Vector3(0.14 * w, 0.035, 0.14 * w)), trim, Vector3(0, -0.20, 0))
		_part(sh, _box(Vector3(0.14 * w, 0.035, 0.14 * w)), trim, Vector3(0, -0.265, 0))
		var el := _pivot(sh, Vector3(0, -0.30, 0))
		_part(el, _box(Vector3(0.105, 0.28, 0.105)), skin, Vector3(0, -0.14, 0))
		_part(el, _box(Vector3(0.11, 0.10, 0.11)), white, Vector3(0, -0.31, 0))
		var hip := _pivot(hips, Vector3(0.12 * w * side, 0, 0))
		_part(hip, _box(Vector3(0.175 * w, 0.48, 0.19 * w)), pants, Vector3(0, -0.24, 0))
		# A stripe down the outside of the leg.
		_part(hip, _box(Vector3(0.02, 0.48, 0.06)), stripe, Vector3(0.0885 * w * side, -0.24, 0))
		var knee := _pivot(hip, Vector3(0, -0.48, 0))
		_part(knee, _box(Vector3(0.13, 0.40, 0.14)), socks, Vector3(0, -0.20, 0))
		_part(knee, _box(Vector3(0.14, 0.09, 0.29)), dark, Vector3(0, -0.445, -0.05))
		if side < 0.0:
			l_sh = sh
			l_el = el
			l_hip = hip
			l_knee = knee
		else:
			r_sh = sh
			r_el = el
			r_hip = hip
			r_knee = knee
			hand_r = _pivot(el, Vector3(-0.05, -0.30, -0.08))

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
	_apply(0.0)


func _blank() -> Dictionary:
	var t := {}
	for k: String in KEYS:
		t[k] = 0.0
	t["hips_y"] = HIP_Y
	return t


func _run_cycle(t: Dictionary, p: Player, dt: float, scale: float) -> void:
	var sp := p.vel.length()
	var amp := clampf(sp / 8.5, 0.0, 1.0) * scale
	if sp > 0.3:
		phase += dt * (3.0 + sp * 1.15)
	var s := sin(phase)
	var c := cos(phase)
	var backwards := sp > 0.5 and p.vel.dot(p.forward()) < -0.3 * sp
	if backwards:
		amp *= 0.6
	t["lh"] = s * 0.95 * amp
	t["rh"] = -s * 0.95 * amp
	t["lk"] = -(0.2 + 0.95 * maxf(0.0, c)) * amp - 0.06
	t["rk"] = -(0.2 + 0.95 * maxf(0.0, -c)) * amp - 0.06
	t["ls"] = -s * 0.8 * amp
	t["rs"] = s * 0.8 * amp
	t["le"] = 0.25 + 1.1 * amp
	t["re"] = 0.25 + 1.1 * amp
	t["torso"] = -0.06 if backwards else -0.08 - 0.26 * amp
	t["hips_y"] = HIP_Y - 0.05 * amp + absf(c) * 0.035 * amp
	if p.has_ball:
		t["rs"] = 0.45
		t["re"] = 1.95
		t["rsz"] = -0.15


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
			t["head"] = p.look_yaw
		"throw":
			_run_cycle(t, p, dt, 0.5)
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			rate = 30.0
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
		"catch":
			_run_cycle(t, p, dt, 1.0)
			t["ls"] = 2.3
			t["rs"] = 2.3
			t["le"] = 0.4
			t["re"] = 0.4
			t["torso"] = -0.05
		"catch_high", "swat":
			# Off the ground for the ball: both hands for a catch, one to bat it.
			var u := 1.0 - p.timed_left / maxf(p.timed_total, 0.01)
			var lift := sin(clampf(u, 0.0, 1.0) * PI)
			rate = 26.0
			t["hips_y"] = HIP_Y + 0.55 * lift
			t["torso"] = 0.14
			t["lh"] = 0.3
			t["rh"] = -0.25
			t["lk"] = -0.8 * lift
			t["rk"] = -0.3 * lift
			if p.anim == "catch_high":
				t["ls"] = 3.0
				t["rs"] = 3.0
				t["le"] = 0.15
				t["re"] = 0.15
			else:
				t["rs"] = 3.1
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
			if p.act == Player.Act.DOWN:
				# On the turf, curled round the ball.
				t["hips_pitch"] = -1.3
				t["hips_roll"] = 0.35
				t["hips_y"] = 0.26
				t["ls"] = 1.0
				t["rs"] = 1.0
				t["le"] = 1.9
				t["re"] = 1.9
				t["lk"] = -0.3
				t["rk"] = -0.15
				rate = 11.0
			else:
				# Going down with it: arms closing, knees giving way.
				_run_cycle(t, p, dt, 0.5)
				t["hips_y"] = 0.72
				t["torso"] = -0.55
				t["ls"] = 1.5
				t["rs"] = 1.5
				t["le"] = 1.4
				t["re"] = 1.4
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
			_plant_leg(t, p.plant_side, hold, 0.16 + 0.08 * p.plant_sharp)
			t["hips_roll"] = -lerpf(0.36, 0.14, p.plant_sharp) * p.plant_side * hold
			# Coming back to the ball he has to sit down to stop first.
			t["torso"] = lerpf(-0.42, lerpf(-0.30, -0.05, p.plant_sharp), hold)
			t["head"] = -0.7 * p.plant_side * hold
			if not p.has_ball:
				t["rs"] = 0.75 * p.plant_side
				t["re"] = 1.5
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
				t["rs"] = 0.5
				t["re"] = 1.9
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
				t["re"] = 0.2
		_:
			_run_cycle(t, p, dt, 1.0)

	var w := 1.0 - exp(-rate * dt)
	for k: String in KEYS:
		cur[k] = lerpf(cur[k], t[k], w)
	_apply(spin_yaw)


func _apply(spin_yaw: float) -> void:
	hips.position.y = cur["hips_y"]
	hips.rotation = Vector3(cur["hips_pitch"], spin_yaw, cur["hips_roll"])
	torso.rotation.x = cur["torso"]
	head.rotation.y = cur["head"]
	l_hip.rotation = Vector3(cur["lh"], 0.0, -cur["lhz"])
	r_hip.rotation = Vector3(cur["rh"], 0.0, cur["rhz"])
	l_knee.rotation.x = cur["lk"]
	r_knee.rotation.x = cur["rk"]
	l_sh.rotation = Vector3(cur["ls"], -cur["hands_in"], -cur["lsz"])
	r_sh.rotation = Vector3(cur["rs"], cur["hands_in"], cur["rsz"])
	l_el.rotation.x = cur["le"]
	r_el.rotation.x = cur["re"]
