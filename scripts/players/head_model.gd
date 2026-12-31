class_name HeadModel
extends Node3D
## A man's head: his face, ears and neck, and his hair and beard. It is drawn
## from his PlayerLook alone. Every head shares the same few meshes, which are
## only grids; the shape is worked out in head.gdshaderinc, so a new face costs
## nothing but numbers. Only for show: the play never looks at it.
##
## The middle of the head is the origin and he faces -Z.

const CM := 1.0 / 91.44
const JAW := 0.78           # JAW in head.gdshaderinc
## Out to where each version of the head is drawn, in yards.
const NEAR := 7.0
const MIDDLE := 26.0

const EXPRESSIONS := ["smile", "furrow", "squint", "brows", "open"]

static var _shaders := {}
static var _meshes := {}

var look: PlayerLook
## smile, furrow, squint, brows and open, as they are drawn at this moment.
var mood := {"smile": 0.0, "furrow": 0.0, "squint": 0.0, "brows": 0.0, "open": 0.0}
var bare_headed := false

var _faces: Array[MeshInstance3D] = []
var _skin: ShaderMaterial
var _hair: ShaderMaterial
var _beard: ShaderMaterial
var _tails: ShaderMaterial
var _hair_near: MeshInstance3D
var _hair_far: MeshInstance3D
var _beard_near: MeshInstance3D
var _beard_far: MeshInstance3D
var _tail: MeshInstance3D
var _which := 0.0
var _alive := 1.0


func _init() -> void:
	_skin = _material("head")
	_hair = _material("hair")
	_beard = _material("hair")
	_beard.set_shader_parameter("on_face", true)
	_tails = _material("locks")
	_faces = [_add(face_mesh(132, 128), _skin, 0.0, NEAR), _add(face_mesh(60, 52), _skin, NEAR, MIDDLE), _add(face_mesh(28, 24), _skin, MIDDLE, 0.0)]
	_hair_near = _add(shell_mesh(64, 34, 22, false), _hair, 0.0, NEAR)
	_hair_far = _add(shell_mesh(30, 16, 8, false), _hair, NEAR, 0.0)
	_beard_near = _add(shell_mesh(64, 40, 20, true), _beard, 0.0, NEAR)
	_beard_far = _add(shell_mesh(30, 18, 5, true), _beard, NEAR, MIDDLE)
	_tail = _add(null, _tails, 0.0, 0.0)
	for one: MeshInstance3D in [_hair_near, _hair_far, _beard_near, _beard_far]:
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add(mesh: Mesh, mat: Material, from: float, to: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.visibility_range_begin = from
	m.visibility_range_end = to
	m.custom_aabb = AABB(Vector3(-0.3, -0.75, -0.3), Vector3(0.6, 1.1, 0.7))
	add_child(m)
	return m


static func _material(named: String) -> ShaderMaterial:
	if not _shaders.has(named):
		_shaders[named] = load("res://scripts/players/%s.gdshader" % named)
	var m := ShaderMaterial.new()
	m.shader = _shaders[named]
	return m


## Draws nothing but the finest version, however far off: for close-ups.
func always_near() -> void:
	for one: MeshInstance3D in [_faces[0], _hair_near, _beard_near]:
		one.visibility_range_end = 0.0
	for one: MeshInstance3D in [_faces[1], _faces[2], _hair_far, _beard_far]:
		one.queue_free()
	_faces = [_faces[0]]
	_hair_far = null
	_beard_far = null


## Gives him this face. `team_colour` is for what is worn in his team's colour,
## `which` sets one man's blinking apart from the next man's.
func wear(p_look: PlayerLook, team_colour: Color = Color.WHITE, which: int = 0) -> void:
	look = p_look
	_which = float(posmod(which, 997)) * 0.173
	var dials := PackedFloat32Array()
	for id: String in PlayerLook.FACE:
		dials.append(look.part(id))
	for m: ShaderMaterial in [_skin, _hair, _beard, _tails]:
		m.set_shader_parameter("dial", dials)
		m.set_shader_parameter("hair_style", look.pick("hair_style"))
		m.set_shader_parameter("beard_style", look.pick("beard_style"))
	for id: String in ["skin_colour", "eye_colour", "brow_colour", "lip_colour", "beard_colour", "hair_colour", "ink_colour"]:
		_skin.set_shader_parameter(id, look.colour(id))
	for id: String in ["brow_style", "scar", "mole", "neck_ink", "face_ink", "eye_black", "nose_strip"]:
		_skin.set_shader_parameter(id, look.pick(id))
	var cloth := {"white": Color(0.92, 0.92, 0.92), "dark": Color(0.05, 0.05, 0.06), "team": team_colour}
	_skin.set_shader_parameter("guard", look.choice("mouthguard") != "none")
	_skin.set_shader_parameter("guard_colour", cloth.get(look.choice("mouthguard"), Color.WHITE))
	_skin.set_shader_parameter("band_colour", cloth.get(look.choice("headband"), Color.WHITE))
	for m: ShaderMaterial in [_hair, _tails]:
		m.set_shader_parameter("colour", look.colour("hair_colour"))
		m.set_shader_parameter("tips", look.colour("hair_tips"))
	_beard.set_shader_parameter("colour", look.colour("beard_colour"))
	_beard.set_shader_parameter("tips", look.colour("beard_colour"))
	_tail.mesh = tail_mesh(look.choice("hair_style"), look.dial("hair_length"))
	show_hair(bare_headed)
	_express()


## With his helmet off, or on.
func show_hair(bare: bool) -> void:
	bare_headed = bare
	if look == null:
		return
	var style := look.choice("hair_style")
	var hair := bare and style != "shaved"
	var beard := not look.choice("beard_style") in ["none", "stubble"]
	_hair_near.visible = hair
	_beard_near.visible = beard
	if _hair_far != null:
		_hair_far.visible = hair
		_beard_far.visible = beard
	# A bun is under the helmet; the rest hangs out of the back of it.
	_tail.visible = _tail.mesh != null and (bare or style != "bun")
	_skin.set_shader_parameter("bare_headed", bare)
	_skin.set_shader_parameter("band", bare and look.choice("headband") != "none")


## Each of EXPRESSIONS that `to` names goes there; the rest stay.
func express(to: Dictionary) -> void:
	var moved := false
	for id: String in to:
		if absf(mood[id] - to[id]) > 0.004:
			mood[id] = to[id]
			moved = true
	if moved:
		_express()


func _express() -> void:
	var face := Vector4(mood["smile"], mood["furrow"], mood["squint"], mood["brows"])
	var life := Vector4(mood["open"], _alive, _which, 0.0)
	for m: ShaderMaterial in [_skin, _hair, _beard]:
		m.set_shader_parameter("mood", face)
		m.set_shader_parameter("life", life)


## Whether he blinks and looks about.
func set_alive(on: bool) -> void:
	_alive = 1.0 if on else 0.0
	_express()


# ---------------------------------------------------------------- meshes ---

## How far round the head column `t` is, 0 to 1: closer together on the face.
static func _round(t: float) -> float:
	var x := t * 2.0 - 1.0
	return signf(x) * PI * lerpf(absf(x), pow(absf(x), 2.4), 0.72)


## How far down row `t` is: closer together from the brow to the chin.
static func _down(t: float) -> float:
	if t < 0.14:
		return t / 0.14 * 0.26
	if t < 0.90:
		return lerpf(0.26, 0.80, (t - 0.14) / 0.76)
	return lerpf(0.80, 1.0, (t - 0.90) / 0.10)


static func _grid(st: SurfaceTool, cols: int, rows: int, top: float, bottom: float, half: float, colour: Color) -> void:
	var base: int = st.get_meta("count", 0)
	for j in rows + 1:
		var v := maxf(lerpf(top, bottom, float(j) / rows) if half < PI else _down(float(j) / rows), 0.004)
		for i in cols + 1:
			st.set_color(colour)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(clampf(_round(float(i) / cols), -half, half) if half >= PI else lerpf(-half, half, float(i) / cols), v))
			st.add_vertex(Vector3.ZERO)
	for j in rows:
		for i in cols:
			var a := base + j * (cols + 1) + i
			var b := a + cols + 1
			for k: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(k)
	st.set_meta("count", base + (rows + 1) * (cols + 1))


static func face_mesh(cols: int, rows: int) -> ArrayMesh:
	var key := "face %d %d" % [cols, rows]
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_grid(st, cols, rows, 0.0, 1.0, PI, Color(0, 0, 0))
		var fine := clampi(cols / 5, 8, 26)
		_ear(st, fine * 2, fine, 0.0)
		_ear(st, fine * 2, fine, 1.0)
		_meshes[key] = st.commit()
	return _meshes[key]


## The outside of an ear: x out from the head, y up, z back, in centimetres.
## `r` is 0 in the middle and 1 at the rim, going on to 2 down the back of it.
static func _ear_at(r: float, th: float) -> Vector3:
	var s := sin(th)
	var c := cos(th)          # up
	var wide := 1.62 * (1.0 + 0.16 * c) * (0.86 if c < -0.5 else 1.0)
	wide = lerpf(1.62 * (1.0 + 0.16 * c), 1.15, smoothstep(-0.3, -1.0, c))
	var rr := r if r <= 1.0 else 1.0 - (r - 1.0) * 0.9
	var middle := Vector2(lerpf(1.35, 1.75, rr), lerpf(-0.35, 0.0, rr))
	var y := middle.y + rr * 3.05 * c
	var z := middle.x + rr * wide * s
	var back := smoothstep(-0.6, 0.3, s)
	var out := 0.0
	if r <= 1.0:
		var bowl := -0.62 * (1.0 - smoothstep(0.25, 0.60, r))
		var inner := 0.34 * exp(-pow((r - 0.64) / 0.09, 2.0)) * back * smoothstep(-1.0, -0.4, c)
		var dip := -0.14 * exp(-pow((r - 0.80) / 0.07, 2.0)) * smoothstep(-0.8, -0.2, c)
		var rim := 0.30 * exp(-pow((r - 0.93) / 0.06, 2.0)) * smoothstep(-0.95, -0.3, c)
		var flap := 0.45 * exp(-pow((r - 0.55) / 0.14, 2.0)) * exp(-pow((s + 1.0) / 0.25, 2.0))
		out = bowl + inner + dip + rim + flap + 0.22 * smoothstep(-0.55, -1.0, c)
	else:
		out = -0.85 * sin((r - 1.0) * PI * 0.5) - 0.05
	return Vector3(out + 0.50, y, z)


static func _ear(st: SurfaceTool, seg: int, rings: int, side: float) -> void:
	var base: int = st.get_meta("count", 0)
	var total := rings + 4
	for j in total + 1:
		var r := float(j) / rings if j <= rings else 1.0 + float(j - rings) / 4.0
		r = maxf(r, 0.001)
		for i in seg + 1:
			var th := TAU * float(i) / seg
			var p := _ear_at(r, th)
			var e := 0.02
			var n := (_ear_at(r, th + e) - _ear_at(r, th - e)).cross(_ear_at(minf(r + e, 2.0), th) - _ear_at(maxf(r - e, 0.0005), th))
			if n.length() < 0.000001:
				n = Vector3.RIGHT
			n = n.normalized()
			var hollow := clampf(1.0 + (p.x - 0.52) * 0.85, 0.40, 1.0) if r <= 1.0 else 0.85
			st.set_color(Color(1.0, side, hollow))
			st.set_normal(n)
			st.set_uv(Vector2(0.0, 0.5))
			st.add_vertex(p)
	for j in total:
		for i in seg:
			var a := base + j * (seg + 1) + i
			var b := a + seg + 1
			var quad: Array = [a, a + 1, b, a + 1, b + 1, b] if side > 0.5 else [a, b, a + 1, a + 1, b, b + 1]
			for k: int in quad:
				st.add_index(k)
	st.set_meta("count", base + (total + 1) * (seg + 1))


## The head's grid over and over, for hair to grow through.
static func shell_mesh(cols: int, rows: int, layers: int, beard: bool) -> ArrayMesh:
	var key := "shell %d %d %d %s" % [cols, rows, layers, beard]
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in layers:
			var at := Color((k + 0.6) / float(layers), 0, 0)
			if beard:
				_grid(st, cols, rows, 0.42, JAW + 0.11, 1.62, at)
			else:
				_grid(st, cols, rows, 0.0, 0.74, 3.1415, at)
		_meshes[key] = st.commit()
	return _meshes[key]


## What hangs: locs, braids, long hair, a tail or a bun. In yards.
static func tail_mesh(style: String, length: int) -> ArrayMesh:
	if not style in ["locs", "braids", "long", "ponytail", "bun"]:
		return null
	var key := "tail %s %d" % [style, length / 10]
	if _meshes.has(key):
		return _meshes[key]
	var long := float(length / 10) / 10.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	if style == "bun":
		for k in 5:
			var path: Array[Vector3] = []
			for i in 13:
				var a := TAU * i / 12.0 + k * 1.3
				path.append(Vector3(cos(a) * 2.1, 3.0 + sin(a) * 2.1 + k * 0.3, -11.6 - 0.35 * k + sin(a * 2.0) * 0.4))
			_lock(st, path, 1.25, 1.25, 10, k * 0.17)
	elif style == "ponytail":
		for k in 16:
			var a := TAU * k / 16.0
			var off := Vector3(cos(a), sin(a) * 0.8, 0) * (1.1 if k % 2 == 0 else 0.6)
			var path: Array[Vector3] = [Vector3(0, 3.6, -9.2), Vector3(0, 3.9, -11.0) + off * 0.5]
			var drop := (9.0 + 20.0 * long) * rng.randf_range(0.88, 1.05)
			for i in 7:
				var t := (i + 1) / 7.0
				path.append(Vector3(0, 3.6 - drop * t, -12.2 - 1.2 * sin(t * PI * 0.8)) + off * (1.3 - 0.7 * t))
			_lock(st, path, 0.75, 0.2, 7, rng.randf())
	else:
		var count: int = {"locs": 34, "braids": 46, "long": 90}[style]
		var thick: float = {"locs": 0.52, "braids": 0.36, "long": 0.62}[style]
		for k in count:
			var t := (k + 0.5) / count * 2.0 - 1.0
			# From behind one ear round the back to the other.
			var a := PI + t * 1.38 + rng.randf_range(-0.04, 0.04)
			var y := 1.5 - 4.2 * float(k % 3) / 2.0 + rng.randf_range(-0.4, 0.4)
			var out := Vector3(sin(a), 0, cos(a))
			var from := out * Vector3(7.6, 0, 8.6) + Vector3(0, y, -0.6)
			var drop := (6.0 + 21.0 * long) * rng.randf_range(0.82, 1.08) + y
			var sway := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			var path: Array[Vector3] = [from - out * 0.9 + Vector3(0, 0.8, 0)]
			for i in 7:
				var s := i / 6.0
				var low := y - drop * s
				# In at the neck, then out over the shoulders.
				var wide := lerpf(1.10, 0.92, smoothstep(0.0, 0.5, s)) + 0.30 * smoothstep(-10.0, -19.0, low)
				path.append(Vector3(from.x * wide, low, from.z * wide - 0.8 * s) + sway * s)
			_lock(st, path, thick * rng.randf_range(0.85, 1.15), thick * (0.75 if style != "long" else 0.3), 6, rng.randf())
	_meshes[key] = st.commit()
	return _meshes[key]


static func _lock(st: SurfaceTool, path: Array[Vector3], r0: float, r1: float, seg: int, which: float) -> void:
	var base: int = st.get_meta("count", 0)
	var gone := 0.0
	for j in path.size():
		var along := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		var side := along.cross(Vector3(0.13, 0.05, 1.0)).normalized()
		var up := side.cross(along)
		var t := float(j) / (path.size() - 1)
		var r := lerpf(r0, r1, t) * (0.55 if j == path.size() - 1 else 1.0)
		if j > 0:
			gone += path[j].distance_to(path[j - 1])
		for i in seg + 1:
			var a := TAU * i / seg
			var n := side * cos(a) + up * sin(a)
			var p := path[j] + n * r
			st.set_color(Color(t, which, 0))
			st.set_normal(Vector3(n.x, n.y, -n.z))
			st.set_uv(Vector2(float(i) / seg, gone))
			st.add_vertex(Vector3(p.x, p.y, -p.z) * CM)
	for j in path.size() - 1:
		for i in seg:
			var a := base + j * (seg + 1) + i
			var b := a + seg + 1
			for k: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(k)
	st.set_meta("count", base + path.size() * (seg + 1))
