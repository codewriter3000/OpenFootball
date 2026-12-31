class_name FigureMesh
extends RefCounted
## The shapes a player is made of, worked out in code. Each part is a lofted
## skin: rings of points, joined up and smoothed. A part is one mesh with one
## material, whatever it is made of: every point carries the number of the
## material it belongs to (S), and the shader looks the colour up. So the same
## meshes serve every team, and a man costs one draw call a joint.
##
## In the vertex colour: r = which material, g = how much light reaches it,
## b = 1 on the front of the body. UV is measured from whatever is drawn on the
## part: yards from the middle of the chest for the number, and stripe widths
## from the middle of the stripe for the helmet and the trousers.

## The materials. The order is the shader's (player.gdshader).
enum S { JERSEY, NUMBERED, PANTS, HELMET, TRIM, SOCKS, SKIN, GLOVE, SHOE, MASK, BELT, SOLE, WHITE, ARM, EYE, BAND, TOWEL }

const HEAD_Y := 0.155            # the middle of the helmet above the neck joint

static var _cache := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()


## The face masks a helmet can have, in the order of PlayerLook's list.
const MASKS := ["standard", "open", "two bars", "cage", "bull cage"]


## A part by name, for a man of this bulk. `side` is -1 for left, 1 for right.
## `shape` is for a man with sizes of his own: the torso's is [chest, belly,
## waist, neck], and the hips' and the towel's [waist, belly].
static func part(what: String, w: float, side: float = 1.0, shape: Array = []) -> ArrayMesh:
	var key := "%s %.3f %d" % [what, w, int(side)]
	if not shape.is_empty():
		key += str(shape)
	if not _cache.has(key):
		var b := FigureMesh.new()
		match what:
			"hips": b._hips.callv([w] + (shape if shape.size() == 2 else [w, w]))
			"towel": b._towel.callv([w] + (shape if shape.size() == 2 else [w, w]))
			"torso": b._torso.callv([w] + (shape if shape.size() == 4 else [w, w, w, 1.0]))
			"head":
				b._shell()
				b._face()
				b._strap()
				b._mask("standard")
			"visor": b._visor()
			"upper_arm": b._upper_arm(w, side)
			"forearm": b._forearm(w, side)
			"hand": b._hand(side)
			"thigh": b._thigh(w, side)
			"shin": b._shin(w)
			"foot": b._foot()
			_:
				if what.begins_with("helmet "):
					b._shell()
					b._strap()
					b._mask(what.trim_prefix("helmet "))
		_cache[key] = b._commit()
	return _cache[key]


## One ring of a loft: how far along, half-widths, which material the skin
## from here to the next ring is, where the middle is, and the light on it.
static func _r(at: float, rx: float, rz: float, slot: int, cx: float = 0.0, cz: float = 0.0, light: float = 1.0) -> Array:
	return [at, rx, rz, slot, cx, cz, light]


func _commit() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Skins the rings, running along -Y (or whatever `t` turns -Y into). `square`
## is 2 for an oval and more for a flatter-sided shape. The seam is on the
## inside, so that `mid`, the angle the stripe runs down, is unbroken.
func _loft(rings: Array, seg: int, t: Transform3D = Transform3D.IDENTITY, square: float = 2.0, mid: float = 0.0, stripe: float = 1.0) -> void:
	var rows := rings.size()
	var pts: Array[PackedVector3Array] = []
	var p := 2.0 / square
	for ring: Array in rings:
		var row := PackedVector3Array()
		for k in seg + 1:
			var ang := mid - PI + TAU * k / seg
			var c := cos(ang)
			var s := sin(ang)
			row.append(Vector3(
				ring[4] + ring[1] * signf(c) * pow(absf(c), p), ring[0],
				ring[5] + ring[2] * signf(s) * pow(absf(s), p)))
		pts.append(row)
	var normals: Array[PackedVector3Array] = []
	for j in rows:
		var row := PackedVector3Array()
		for k in seg + 1:
			var before := pts[j][(k - 1) if k > 0 else seg - 1]
			var after := pts[j][(k + 1) if k < seg else 1]
			var along := pts[mini(j + 1, rows - 1)][k] - pts[maxi(j - 1, 0)][k]
			var n := (after - before).cross(along)
			if n.length_squared() < 1e-12:
				n = Vector3(0, pts[j][k].y - pts[rows / 2][k].y, 0)
			row.append(n.normalized())
		normals.append(row)
	# Which way round the rings were listed decides which way is out.
	var out := 0.0
	for j in rows:
		var mid_at := Vector3(rings[j][4], rings[j][0], rings[j][5])
		for k in seg:
			out += normals[j][k].dot(pts[j][k] - mid_at)
	var flip := out < 0.0
	for j in rows - 1:
		var base := _v.size()
		for jj: int in [j, j + 1]:
			for k in seg + 1:
				var ang := -PI + TAU * k / seg
				var at := pts[jj][k]
				var n := normals[jj][k]
				if absf(rings[jj][1]) < 0.002:        # closed to a point
					n = Vector3(0, signf(rings[jj][0] - rings[rows / 2][0]), 0)
				elif flip:
					n = -n
				_v.append(t * at)
				_n.append((t.basis * n).normalized())
				_c.append(Color8(rings[j][3], int(rings[jj][6] * 255.0), 255 if at.z < 0.0 else 0))
				_uv.append(Vector2(at.x, at.y) if rings[j][3] == S.NUMBERED else Vector2(_from_stripe(ang, stripe), at.y))
		for k in seg:
			var a := base + k
			var b := a + seg + 1
			if flip:
				_i.append_array([a, a + 1, b, a + 1, b + 1, b])
			else:
				_i.append_array([a, b, a + 1, a + 1, b, b + 1])


## How many stripe widths this is from a stripe down the loft. A minus width
## is one down each side, and nought is none.
static func _from_stripe(ang: float, stripe: float) -> float:
	if stripe == 0.0:
		return 9.0
	if stripe < 0.0:
		return minf(absf(ang), PI - absf(ang)) / -stripe
	return ang / stripe


## A round lump.
func _ball(at: Vector3, r: Vector3, slot: int, light: float = 1.0, seg: int = 10, rows: int = 6) -> void:
	var rings := []
	for j in rows + 1:
		var a := PI * j / rows
		rings.append(_r(cos(a) * r.y, maxf(sin(a), 0.001) * r.x, maxf(sin(a), 0.001) * r.z, slot, 0.0, 0.0, light))
	_loft(rings, seg, Transform3D(Basis.IDENTITY, at))


## A round bar through these points.
func _tube(path: Array[Vector3], r: float, slot: int, light: float = 1.0, seg: int = 6) -> void:
	var base := _v.size()
	for j in path.size():
		var dir := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		var u := dir.cross(Vector3.UP if absf(dir.y) < 0.8 else Vector3.RIGHT).normalized()
		var v := dir.cross(u)
		for k in seg:
			var a := TAU * k / seg
			var n := u * cos(a) + v * sin(a)
			_v.append(path[j] + n * r)
			_n.append(n)
			_c.append(Color8(slot, int(light * 255.0), 0))
			_uv.append(Vector2(9, 9))
	for j in path.size() - 1:
		for k in seg:
			var a := base + j * seg + k
			var b := base + j * seg + (k + 1) % seg
			_i.append_array([a, a + seg, b, b, a + seg, b + seg])


# --------------------------------------------------------------- the parts

func _hips(w: float, waist: float, belly: float) -> void:
	var lower := lerpf(waist, belly, 0.5)
	_loft([
		_r(0.115, 0.001, 0.001, S.PANTS),
		_r(0.110, 0.13 * waist, 0.09 * lower, S.PANTS),
		_r(0.098, 0.186 * waist, 0.133 * lower, S.BELT),
		_r(0.066, 0.190 * waist, 0.137 * lower, S.PANTS, 0, 0, 0.8),
		_r(0.050, 0.188 * waist, 0.137 * lower, S.PANTS),
		_r(0.0, 0.200 * lerpf(w, waist, 0.25), 0.152 * w, S.PANTS, 0, 0.012),
		_r(-0.06, 0.202 * w, 0.156 * w, S.PANTS, 0, 0.018, 0.95),
		_r(-0.12, 0.165 * w, 0.130 * w, S.PANTS, 0, 0.014, 0.7),
		_r(-0.155, 0.09 * w, 0.08 * w, S.PANTS, 0, 0.0, 0.5),
		_r(-0.165, 0.001, 0.001, S.PANTS, 0, 0, 0.5),
	], 24, Transform3D.IDENTITY, 2.3, 0.0, -0.17)


## A towel tucked into the front of the belt.
func _towel(w: float, waist: float, belly: float) -> void:
	var z := -0.150 * maxf(w, lerpf(waist, belly, 0.5))
	_loft([
		_r(0.098, 0.022, 0.004, S.TOWEL, 0, z + 0.010),
		_r(0.070, 0.027, 0.007, S.TOWEL, 0, z),
		_r(0.010, 0.034, 0.008, S.TOWEL, 0.002, z - 0.002),
		_r(-0.060, 0.038, 0.007, S.TOWEL, 0.004, z + 0.002, 0.95),
		_r(-0.125, 0.040, 0.005, S.TOWEL, 0.003, z + 0.008, 0.85),
		_r(-0.126, 0.001, 0.001, S.TOWEL, 0.003, z + 0.008, 0.8),
	], 14, Transform3D.IDENTITY, 3.0)


## The shirt, tucked in at the bottom, over the chest plate of the pads. `w` is
## the shoulders; the rest of him has sizes of its own.
func _torso(w: float, chest: float, belly: float, waist: float, neck: float) -> void:
	var lower := lerpf(waist, belly, 0.5)
	var up := minf(chest, w * 1.12)          # the chest stays inside the shoulders
	var out := (chest - belly) * 0.05        # a belly hangs in front
	_loft([
		_r(-0.11, 0.10 * waist, 0.07 * lower, S.JERSEY, 0, 0, 0.5),
		_r(-0.05, 0.170 * waist, 0.118 * lower, S.JERSEY, 0, 0, 0.6),
		_r(0.012, 0.186 * waist, 0.130 * lower, S.NUMBERED, 0, 0, 0.72),
		_r(0.045, 0.196 * waist, 0.139 * lerpf(lower, belly, 0.5), S.NUMBERED, 0, out * 0.5, 0.95),
		_r(0.12, 0.197 * waist, 0.138 * belly, S.NUMBERED, 0, out),
		_r(0.21, 0.207 * lerpf(waist, up, 0.4), 0.144 * lerpf(belly, chest, 0.3), S.NUMBERED, 0, out * 0.7),
		_r(0.30, 0.225 * up, 0.155 * chest, S.NUMBERED),
		_r(0.375, 0.243 * up, 0.167 * chest, S.NUMBERED),
		_r(0.43, 0.262 * up, 0.176 * chest, S.NUMBERED),
		_r(0.49, 0.298 * w, 0.176 * lerpf(w, chest, 0.6), S.JERSEY),
		_r(0.54, 0.296 * w, 0.163 * w, S.JERSEY),
		_r(0.578, 0.225 * w, 0.142 * w, S.JERSEY),
		_r(0.602, 0.135 * w, 0.118 * w, S.TRIM, 0, 0, 0.9),
		_r(0.620, 0.102 * w, 0.100 * w, S.JERSEY, 0, 0, 0.6),
		_r(0.600, 0.070, 0.070, S.JERSEY, 0, 0, 0.3),
	], 32, Transform3D.IDENTITY, 2.7)
	# The caps of the pads, out over the shoulders.
	for side: float in [-1.0, 1.0]:
		var tilt := Transform3D(Basis(Vector3.BACK, -0.26 * side), Vector3(0.285 * w * side, 0.515, 0.0))
		_loft([
			_r(0.082, 0.001, 0.001, S.JERSEY),
			_r(0.078, 0.060 * w, 0.070 * w, S.JERSEY),
			_r(0.060, 0.115 * w, 0.125 * w, S.JERSEY),
			_r(0.028, 0.150 * w, 0.158 * w, S.JERSEY),
			_r(-0.012, 0.162 * w, 0.170 * w, S.JERSEY),
			_r(-0.045, 0.158 * w, 0.164 * w, S.JERSEY, 0, 0, 0.9),
			_r(-0.060, 0.140 * w, 0.146 * w, S.JERSEY, 0, 0, 0.6),
			_r(-0.050, 0.08 * w, 0.08 * w, S.JERSEY, 0, 0, 0.4),
			_r(-0.048, 0.001, 0.001, S.JERSEY, 0, 0, 0.4),
		], 20, tilt, 2.3)
	_loft([
		_r(0.72 if neck >= 1.0 else 0.60, 0.058 * neck, 0.062 * neck, S.SKIN, 0, -0.005, 0.5),
		_r(0.62 if neck >= 1.0 else 0.59, 0.062 * neck, 0.066 * neck, S.SKIN, 0, 0.0, 0.6),
		_r(0.56, 0.085, 0.085, S.SKIN, 0, 0.0, 0.5),
	], 12)


## How far down from the crown the shell comes (0 to PI), this far round from
## the middle of the face. High over the brow, then down round the jaw.
static func _rim(a: float) -> float:
	return lerpf(1.36, 2.34, smoothstep(0.86, 1.22, absf(a)))


func _shell() -> void:
	var c := Vector3(0, HEAD_Y, 0.0)
	# The shell. The columns are bunched round the edge of the face opening.
	var cols: Array[float] = []
	for k in 8:
		cols.append(-PI + (PI - 1.32) * k / 8.0)
	for k in 7:
		cols.append(-1.32 + 0.52 * k / 7.0)
	for k in 9:
		cols.append(-0.80 + 1.60 * k / 9.0)
	for k in 7:
		cols.append(0.80 + 0.52 * k / 7.0)
	for k in 9:
		cols.append(1.32 + (PI - 1.32) * k / 8.0)
	var rows := 14
	var base := _v.size()
	for j in rows + 3:
		for a: float in cols:
			var pol := _rim(a) * minf(float(j) / rows, 1.0)
			var d := Vector3(sin(pol) * sin(a), cos(pol), -sin(pol) * cos(a))
			var r := Vector3(0.138, 0.158, 0.176)
			# Fuller at the back, and drawn in at the jaw.
			if d.z > 0.0:
				r.z = 0.168
			var at := d * r
			if at.y < -0.05:
				at.x *= 1.0 + (at.y + 0.05) * 0.9
			var n := (d / r).normalized()
			var slot := S.HELMET
			if j > rows:                                # the lip, then the padding
				at *= 0.955 if j == rows + 1 else 0.84
				n = (-d * 0.3 + Vector3(0, -1, 0)).normalized()
				slot = S.MASK
			_v.append(c + at)
			_n.append(n)
			_c.append(Color8(slot, 255 if j <= rows else 90, 0))
			_uv.append(Vector2(at.x / 0.021, at.y))
	var across := cols.size()
	for j in rows + 2:
		for k in across - 1:
			var a := base + j * across + k
			_i.append_array([a, a + across, a + 1, a + 1, a + across, a + across + 1])
	# Ear holes, and the bolts the mask hangs from.
	for side: float in [-1.0, 1.0]:
		_ball(c + Vector3(0.1335 * side, -0.035, 0.004), Vector3(0.006, 0.020, 0.020), S.MASK, 0.35, 10, 4)
		_ball(c + Vector3(0.121 * side, 0.030, -0.098), Vector3(0.012, 0.011, 0.011), S.MASK, 1.0, 6, 4)


## The plain face of a statue. A player has a HeadModel.
func _face() -> void:
	var c := Vector3(0, HEAD_Y, 0.0)
	_loft([
		_r(0.10, 0.001, 0.001, S.SKIN, 0, -0.03, 0.4),
		_r(0.085, 0.085, 0.095, S.SKIN, 0, -0.03, 0.45),
		_r(0.045, 0.108, 0.122, S.SKIN, 0, -0.03, 0.6),
		_r(0.000, 0.110, 0.122, S.SKIN, 0, -0.03, 0.75),
		_r(-0.045, 0.103, 0.120, S.SKIN, 0, -0.03, 0.8),
		_r(-0.090, 0.080, 0.108, S.SKIN, 0, -0.03, 0.8),
		_r(-0.122, 0.048, 0.078, S.SKIN, 0, -0.04, 0.7),
		_r(-0.132, 0.001, 0.001, S.SKIN, 0, -0.04, 0.6),
	], 16, Transform3D(Basis.IDENTITY, c))
	_ball(c + Vector3(0, -0.022, -0.155), Vector3(0.014, 0.024, 0.018), S.SKIN, 0.85, 8, 5)
	_ball(c + Vector3(0, -0.068, -0.143), Vector3(0.028, 0.008, 0.010), S.SKIN, 0.45, 8, 4)
	for side: float in [-1.0, 1.0]:
		_ball(c + Vector3(0.040 * side, 0.008, -0.137), Vector3(0.016, 0.009, 0.010), S.WHITE, 0.8, 8, 4)
		_ball(c + Vector3(0.039 * side, 0.008, -0.1455), Vector3(0.007, 0.0075, 0.004), S.EYE, 0.8, 6, 4)
		_ball(c + Vector3(0.042 * side, 0.030, -0.140), Vector3(0.022, 0.005, 0.008), S.EYE, 0.5, 6, 4)


func _strap() -> void:
	var c := Vector3(0, HEAD_Y, 0.0)
	for side: float in [-1.0, 1.0]:
		_tube([c + Vector3(0.122 * side, -0.055, -0.040), c + Vector3(0.090 * side, -0.092, -0.105),
			c + Vector3(0.030 * side, -0.112, -0.146)], 0.008, S.WHITE, 0.9, 5)
	_ball(c + Vector3(0, -0.108, -0.140), Vector3(0.036, 0.024, 0.022), S.WHITE, 0.95, 10, 5)


## The mask: bars round the front, and uprights between them.
func _mask(style: String) -> void:
	var c := Vector3(0, HEAD_Y, 0.0)
	var bar := func(y: float, wide: float, out: float, back: float) -> void:
		var path: Array[Vector3] = []
		for k in 13:
			var a := lerpf(-1.0, 1.0, k / 12.0) * 1.5
			path.append(c + Vector3(sin(a) * wide, y + 0.012 * (1.0 - cos(a)), -back - cos(a) * out))
		_tube(path, 0.0078, S.MASK)
	match style:
		"two bars":
			bar.call(-0.082, 0.118, 0.140, 0.078)
			bar.call(-0.114, 0.103, 0.129, 0.067)
		"open":
			bar.call(-0.072, 0.120, 0.142, 0.080)
			bar.call(-0.112, 0.104, 0.130, 0.068)
		_:
			bar.call(-0.030, 0.128, 0.145, 0.085)
			bar.call(-0.072, 0.120, 0.142, 0.080)
			bar.call(-0.112, 0.104, 0.130, 0.068)
	if style == "cage" or style == "bull cage":
		bar.call(-0.051, 0.124, 0.144, 0.083)
		_tube([c + Vector3(0, -0.028, -0.230), c + Vector3(0, -0.072, -0.223), c + Vector3(0, -0.112, -0.199)], 0.0070, S.MASK)
	if style == "bull cage":
		bar.call(0.004, 0.130, 0.143, 0.086)
		_tube([c + Vector3(0, 0.078, -0.160), c + Vector3(0, 0.045, -0.208), c + Vector3(0, 0.004, -0.229),
			c + Vector3(0, -0.030, -0.230)], 0.0075, S.MASK)
	for side: float in [-1.0, 1.0]:
		if style != "two bars":
			var top := -0.070 if style == "open" else -0.028
			_tube([c + Vector3(0.036 * side, top, -0.216 if style == "open" else -0.222), c + Vector3(0.036 * side, -0.074, -0.216),
				c + Vector3(0.034 * side, -0.112, -0.192)], 0.0075, S.MASK)
		_tube([c + Vector3(0.119 * side, 0.032, -0.098), c + Vector3(0.127 * side, -0.018, -0.095),
			c + Vector3(0.117 * side, -0.060, -0.092), c + Vector3(0.102 * side, -0.100, -0.080)], 0.0078, S.MASK)


## A curved clear shield behind the top bar, for a material of its own.
func _visor() -> void:
	var c := Vector3(0, HEAD_Y, 0.0)
	var rows := 5
	var cols := 18
	for j in rows + 1:
		var t := float(j) / rows
		for k in cols + 1:
			var a := lerpf(-1.12, 1.12, float(k) / cols)
			var wide := lerpf(0.128, 0.126, t)
			var deep := lerpf(0.176, 0.214, t)
			_v.append(c + Vector3(sin(a) * wide, lerpf(0.040, -0.040, t), -cos(a) * deep))
			_n.append(Vector3(sin(a) / wide, 2.5, -cos(a) / deep).normalized())
			_c.append(Color.WHITE)
			_uv.append(Vector2(float(k) / cols, t))
	for j in rows:
		for k in cols:
			var a := j * (cols + 1) + k
			_i.append_array([a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2])


## Marks the bare arm drawn so far with whose side it is and which half of the
## arm, for the ink: blue is 1 on the right arm, and alpha 1 above the elbow.
func _mark_arm(side: float, upper: bool) -> void:
	for k in _c.size():
		if roundi(_c[k].r * 255.0) == S.ARM:
			_c[k].b = 1.0 if side > 0.0 else 0.0
			_c[k].a = 1.0 if upper else 0.0


func _upper_arm(w: float, side: float) -> void:
	var len := PlayerFigure.UPPER_ARM
	# The arm inside the sleeve.
	_loft([
		_r(-0.12, 0.050 * w, 0.054 * w, S.ARM, 0, 0, 0.35),
		_r(-0.20, 0.056 * w, 0.062 * w, S.ARM, 0, -0.004, 0.55),
		_r(-0.245, 0.055 * w, 0.060 * w, S.ARM, 0, -0.004, 0.95),
		_r(-0.29, 0.048 * w, 0.050 * w, S.ARM),
		_r(-len, 0.045 * w, 0.046 * w, S.ARM),
		_r(-len - 0.03, 0.036 * w, 0.036 * w, S.ARM),
		_r(-len - 0.046, 0.001, 0.001, S.ARM),
	], 14)
	_mark_arm(side, true)
	var lean := 0.010 * side
	_loft([
		_r(0.062, 0.001, 0.001, S.JERSEY, -lean),
		_r(0.055, 0.050 * w, 0.055 * w, S.JERSEY, -lean),
		_r(0.022, 0.083 * w, 0.092 * w, S.JERSEY, 0, 0, 0.75),
		_r(-0.030, 0.088 * w, 0.100 * w, S.JERSEY, 0, 0, 0.7),
		_r(-0.090, 0.083 * w, 0.095 * w, S.JERSEY, lean * 0.5),
		_r(-0.135, 0.079 * w, 0.090 * w, S.TRIM, lean * 0.5),
		_r(-0.158, 0.078 * w, 0.088 * w, S.JERSEY, lean * 0.5),
		_r(-0.176, 0.077 * w, 0.087 * w, S.TRIM, lean * 0.5),
		_r(-0.199, 0.076 * w, 0.086 * w, S.JERSEY, lean * 0.5),
		_r(-0.222, 0.075 * w, 0.085 * w, S.JERSEY, lean * 0.5, 0, 0.9),
		_r(-0.218, 0.064 * w, 0.072 * w, S.JERSEY, lean * 0.5, 0, 0.45),
		_r(-0.17, 0.052 * w, 0.056 * w, S.JERSEY, 0, 0, 0.3),
	], 18)


func _forearm(w: float, side: float) -> void:
	var len := PlayerFigure.FOREARM
	var u := lerpf(1.0, w, 0.6)
	_loft([
		_r(0.045, 0.001, 0.001, S.ARM),
		_r(0.032, 0.034 * u, 0.034 * u, S.ARM),
		_r(0.0, 0.046 * u, 0.047 * u, S.ARM),
		_r(-0.05, 0.052 * u, 0.055 * u, S.ARM),
		_r(-0.10, 0.050 * u, 0.054 * u, S.ARM),
		_r(-0.18, 0.039 * u, 0.044 * u, S.ARM),
		_r(-0.235, 0.033 * u, 0.038 * u, S.BAND),
		_r(-0.238, 0.037 * u, 0.042 * u, S.BAND),
		_r(-0.268, 0.036 * u, 0.042 * u, S.GLOVE),
		_r(-0.272, 0.040, 0.046, S.GLOVE),
		_r(-len - 0.012, 0.031, 0.040, S.GLOVE),
	], 14)
	_mark_arm(side, false)


## A palm along -Y that faces the middle of the body, four fingers curled a
## little round whatever it might be holding, and a thumb.
func _hand(side: float) -> void:
	var on := -side                 # the way the palm faces
	_loft([
		_r(0.012, 0.024, 0.032, S.GLOVE),
		_r(-0.025, 0.026, 0.046, S.GLOVE),
		_r(-0.060, 0.026, 0.053, S.GLOVE),
		_r(-0.090, 0.022, 0.052, S.GLOVE),
		_r(-0.102, 0.012, 0.044, S.GLOVE, 0, 0, 0.8),
		_r(-0.104, 0.001, 0.001, S.GLOVE, 0, 0, 0.8),
	], 14, Transform3D.IDENTITY, 2.5)
	var lengths := [0.060, 0.070, 0.066, 0.050]
	for f in 4:
		var z := -0.039 + f * 0.026
		var long: float = lengths[f]
		var root := Vector3(0, -0.090, z)
		var mid := root + Vector3(0.006 * on, -long * 0.5, (z) * 0.10)
		var tip := root + Vector3(0.026 * on, -long * 0.97, (z) * 0.16)
		_tube([root, mid, tip], 0.0122, S.GLOVE, 0.95, 6)
		_ball(tip, Vector3(0.0125, 0.014, 0.0125), S.GLOVE, 1.0, 6, 4)
	var base := Vector3(0.006 * on, -0.028, -0.036)
	var tip := Vector3(0.030 * on, -0.088, -0.086)
	_tube([base, Vector3(0.018 * on, -0.052, -0.072), tip], 0.0145, S.GLOVE, 0.95, 6)
	_ball(tip, Vector3(0.0145, 0.0155, 0.0145), S.GLOVE, 1.0, 6, 4)


func _thigh(w: float, side: float) -> void:
	var len := PlayerFigure.THIGH
	_loft([
		_r(0.085, 0.001, 0.001, S.PANTS),
		_r(0.07, 0.055 * w, 0.075 * w, S.PANTS, 0.01 * side),
		_r(0.025, 0.088 * w, 0.115 * w, S.PANTS, 0.004 * side, 0.004),
		_r(-0.05, 0.099 * w, 0.123 * w, S.PANTS, 0.0, 0.004, 0.95),
		_r(-0.14, 0.098 * w, 0.120 * w, S.PANTS, 0.0, -0.006),
		_r(-0.23, 0.092 * w, 0.112 * w, S.PANTS, 0.0, -0.010),
		_r(-0.32, 0.081 * w, 0.096 * w, S.PANTS, 0.0, -0.006),
		_r(-0.40, 0.070 * w, 0.080 * w, S.PANTS),
		_r(-len, 0.066 * w, 0.071 * w, S.PANTS),
		_r(-len - 0.045, 0.050 * w, 0.053 * w, S.PANTS),
		_r(-len - 0.066, 0.001, 0.001, S.PANTS),
	], 20, Transform3D.IDENTITY, 2.15, 0.0 if side > 0.0 else PI, 0.27)


func _shin(w: float) -> void:
	var len := PlayerFigure.SHIN
	var u := lerpf(1.0, w, 0.7)
	# The bottom of the trousers, with the knee pad in it.
	_loft([
		_r(0.066, 0.001, 0.001, S.PANTS),
		_r(0.050, 0.046 * w, 0.050 * w, S.PANTS),
		_r(0.010, 0.066 * w, 0.071 * w, S.PANTS, 0, -0.003),
		_r(-0.040, 0.068 * u, 0.074 * u, S.PANTS, 0, -0.002),
		_r(-0.078, 0.066 * u, 0.070 * u, S.PANTS, 0, 0.002),
		_r(-0.090, 0.063 * u, 0.068 * u, S.PANTS, 0, 0.004, 0.8),
		_r(-0.084, 0.050 * u, 0.055 * u, S.PANTS, 0, 0.004, 0.4),
	], 18, Transform3D.IDENTITY, 2.0, PI * 0.5, 0.0)
	_loft([
		_r(0.045, 0.001, 0.001, S.PANTS, 0, 0),
		_r(0.036, 0.030 * u, 0.012, S.PANTS),
		_r(0.0, 0.044 * u, 0.022, S.PANTS),
		_r(-0.036, 0.032 * u, 0.012, S.PANTS),
		_r(-0.048, 0.001, 0.001, S.PANTS),
	], 12, Transform3D(Basis.IDENTITY, Vector3(0, -0.012, -0.064 * u)), 2.6, PI * 0.5, 0.0)
	# The calf, in its sock.
	_loft([
		_r(-0.060, 0.050 * u, 0.055 * u, S.SOCKS, 0, 0.004, 0.4),
		_r(-0.095, 0.056 * u, 0.062 * u, S.SOCKS, 0, 0.010, 0.7),
		_r(-0.135, 0.058 * u, 0.067 * u, S.SOCKS, 0, 0.015),
		_r(-0.190, 0.054 * u, 0.063 * u, S.SOCKS, 0, 0.014),
		_r(-0.260, 0.043 * u, 0.050 * u, S.SOCKS, 0, 0.007),
		_r(-0.315, 0.036, 0.042, S.WHITE, 0, 0.003),
		_r(-0.318, 0.040, 0.047, S.WHITE, 0, 0.003),
		_r(-0.350, 0.040, 0.048, S.WHITE, 0, 0.003, 0.9),
		_r(-len - 0.02, 0.040, 0.052, S.WHITE, 0, 0.0, 0.7),
	], 16)


## A low-cut boot, lofted from the heel to the toe, on a moulded sole.
func _foot() -> void:
	var sole := PlayerFigure.SOLE
	# _loft runs along Y: this lays it down, heel at +Z.
	var lie := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO)
	var up := func(at: float, wide: float, top: float, bottom: float, slot: int, light: float = 1.0) -> Array:
		return _r(at, wide, (top - bottom) * 0.5, slot, 0.0, -(top + bottom) * 0.5, light)
	_loft([
		up.call(0.088, 0.001, -0.045, -0.047, S.SHOE),
		up.call(0.084, 0.028, -0.020, -0.072, S.SHOE),
		up.call(0.062, 0.042, 0.012, -0.078, S.SHOE),
		up.call(0.020, 0.044, 0.024, -0.078, S.SHOE),
		up.call(-0.030, 0.046, 0.014, -0.078, S.SHOE),
		up.call(-0.075, 0.051, -0.012, -0.078, S.SHOE),
		up.call(-0.125, 0.055, -0.030, -0.078, S.SHOE),
		up.call(-0.170, 0.049, -0.042, -0.078, S.SHOE),
		up.call(-0.200, 0.030, -0.053, -0.076, S.SHOE),
		up.call(-0.210, 0.001, -0.064, -0.066, S.SHOE),
	], 14, lie, 2.4)
	_loft([
		up.call(0.092, 0.001, -0.074, -0.076, S.SOLE),
		up.call(0.086, 0.034, -0.066, -sole + 0.004, S.SOLE),
		up.call(0.050, 0.047, -0.068, -sole, S.SOLE),
		up.call(-0.030, 0.047, -0.070, -sole, S.SOLE),
		up.call(-0.120, 0.060, -0.070, -sole, S.SOLE),
		up.call(-0.180, 0.050, -0.066, -sole + 0.004, S.SOLE),
		up.call(-0.212, 0.026, -0.062, -sole + 0.012, S.SOLE),
		up.call(-0.219, 0.001, -0.072, -0.074, S.SOLE),
	], 14, lie, 3.0)
	# The laces.
	for k in 4:
		var z := -0.022 - k * 0.022
		var y := 0.018 - k * 0.0125
		_tube([Vector3(-0.022, y - 0.006, z), Vector3(0, y, z), Vector3(0.022, y - 0.006, z)], 0.004, S.WHITE, 0.95, 4)
