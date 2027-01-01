class_name FaceShape
extends RefCounted
## The shape of a face, worked out from one or more views of it.
##
## A single picture is flat, and the detector only guesses at depth. Once the
## head has turned, how far each point slid says how far it sticks out, so every
## view is put together into one set of points that fits them all.
##
## Points are in centimetres on a head the size of the game's, x across the
## picture, y up and z towards the camera. A camera cannot tell a big head that
## is far away from a small one close by, so size itself means nothing here.

const EYES := [33, 133, 159, 145, 160, 158, 144, 153, 263, 362, 386, 374, 387, 385, 373, 380]
const BROWS := [70, 63, 105, 66, 107, 46, 53, 52, 65, 55, 300, 293, 334, 296, 336, 276, 283, 282, 295, 285]
const NOSE := [168, 6, 197, 195, 5, 4, 1, 2, 94, 98, 327, 129, 358, 64, 294, 193, 417, 122, 351, 196, 419, 236, 456, 45, 275, 97, 326]
const MOUTH := [61, 291, 0, 37, 267, 40, 270, 13, 14, 17, 84, 314, 91, 321]
const OVAL := [10, 109, 338, 67, 297, 103, 332, 54, 284, 21, 251, 127, 356, 234, 454, 93, 323, 132, 361, 58, 288, 172, 397, 136, 365, 150, 379, 149, 378, 176, 400, 148, 377, 152]
const FLESH := [151, 9, 8, 108, 337, 69, 299, 116, 345, 50, 280, 205, 425, 187, 411, 213, 433, 199, 175, 18, 171, 396]
const IRISES := [468, 469, 471, 473, 474, 476]

const ROUNDS := 24
## How far the detector's own idea of depth is trusted beside what is seen.
const DEPTH_TRUST := 0.06
## How far off somebody is taken to be when nothing says, in centimetres.
const FAR_OFF := 120.0
## How far apart two views have to be before they say anything about depth.
const TURNED := 15.0

static var used: PackedInt32Array = _used()

## One for each of `used`.
var points := PackedVector3Array()
## True when the head was seen from far enough round for depth to be measured.
var solid := false


## `lens` is how long the camera's lens is in pixels, or 0 when nobody knows.
static func from(views: Array[FaceFinder.Seen], lens := 0.0) -> FaceShape:
	var s := FaceShape.new()
	s._solve(views, lens)
	return s


## Where one of the detector's points ended up.
func at(id: int) -> Vector3:
	return points[used.find(id)]


static func _used() -> PackedInt32Array:
	var all := PackedInt32Array()
	for some: Array in [EYES, BROWS, NOSE, MOUTH, OVAL, FLESH, IRISES]:
		all.append_array(PackedInt32Array(some))
	return all


func _solve(views: Array[FaceFinder.Seen], lens: float) -> void:
	var n := used.size()
	var usual := FaceMeasures.usual_points()
	var seen: Array[PackedVector3Array] = []
	var ways: Array[Basis] = []
	var sizes := PackedFloat32Array()
	var moved := PackedVector3Array()
	var ahead := 0
	for v in views:
		var p := PackedVector3Array()
		for id in used:
			var at_: Vector3 = v.points[id]
			p.append(Vector3(at_.x, -at_.y, -at_.z))
		seen.append(p)
		ways.append(v.way)
		sizes.append(_size(p) / _size(usual))
		moved.append(_middle(p))
		if absf(v.turn) + absf(v.lift) < absf(views[ahead].turn) + absf(views[ahead].lift):
			ahead = seen.size() - 1
		for w in views:
			solid = solid or absf(v.turn - w.turn) > TURNED or absf(v.lift - w.lift) > TURNED
	# Start from the view that is most nearly straight on.
	points.resize(n)
	for j in n:
		points[j] = ways[ahead].transposed() * ((seen[ahead][j] - moved[ahead]) / sizes[ahead])
	for turn in ROUNDS:
		var sums: Array[Basis] = []
		var sides := PackedVector3Array()
		sums.resize(n)
		sides.resize(n)
		for j in n:
			sums[j] = Basis.from_scale(Vector3.ONE * 0.0001)
			sides[j] = points[j] * 0.0001
		for i in views.size():
			_place(i, seen[i], ways, sizes, moved, lens)
			var way := ways[i]
			var back := way.transposed()
			var trust := back * Basis.from_scale(Vector3(1.0, 1.0, DEPTH_TRUST)) * way
			var off := lens / sizes[i] if lens > 0.0 else FAR_OFF
			for j in n:
				var held := way * points[j]
				var w := _plain(held)
				var to := _flattened(seen[i][j], moved[i], sizes[i], held.z, off)
				to.z *= DEPTH_TRUST
				sums[j] = _plus(sums[j], trust, w)
				sides[j] += back * to * w
		for j in n:
			points[j] = sums[j].inverse() * sides[j]
		var middle := _middle(points)
		for j in n:
			points[j] -= middle
	_settle_on(usual)


## Moves one view's idea of how the head is held to fit the points better.
func _place(i: int, p: PackedVector3Array, ways: Array[Basis], sizes: PackedFloat32Array, moved: PackedVector3Array, lens: float) -> void:
	var off := lens / sizes[i] if lens > 0.0 else FAR_OFF
	var sum := 0.0
	var mine := Vector3.ZERO
	var theirs := Vector3.ZERO
	var held := PackedVector3Array()
	var to := PackedVector3Array()
	var weights := PackedFloat32Array()
	for j in p.size():
		held.append(ways[i] * points[j])
		weights.append(_plain(held[j]))
		to.append(_flattened(p[j], moved[i], sizes[i], held[j].z, off))
		sum += weights[j]
		mine += held[j] * weights[j]
		theirs += to[j] * weights[j]
	mine /= sum
	theirs /= sum
	var over := 0.0
	var under := 0.0
	var m := Basis.from_scale(Vector3.ONE * 0.000001)
	var side := Vector3.ZERO
	var trust := Vector3(1.0, 1.0, DEPTH_TRUST)
	for j in p.size():
		var a := held[j] - mine
		var b := to[j] - theirs
		over += weights[j] * (a.x * b.x + a.y * b.y)
		under += weights[j] * (a.x * a.x + a.y * a.y)
	var grown := over / under
	for j in p.size():
		var a := held[j] - mine
		var e := (to[j] - theirs) / grown - a
		# How each axis of a small turn w moves the point: w x a.
		var rows: Array[Vector3] = [Vector3(0.0, a.z, -a.y), Vector3(-a.z, 0.0, a.x), Vector3(a.y, -a.x, 0.0)]
		for r in 3:
			var w := weights[j] * trust[r]
			m = _plus(m, Basis(rows[r] * rows[r].x, rows[r] * rows[r].y, rows[r] * rows[r].z), w)
			side += rows[r] * e[r] * w
	var by := m.inverse() * side
	if by.length() > 0.00001:
		ways[i] = (Basis(by.normalized(), minf(by.length(), 0.2)) * ways[i]).orthonormalized()
	moved[i] += Vector3(theirs.x - mine.x, theirs.y - mine.y, theirs.z - mine.z) * sizes[i]
	sizes[i] *= grown


## A pixel as it would be without perspective: what is nearer the camera than
## the middle of the head was drawn too big, and is brought back in.
static func _flattened(p: Vector3, moved: Vector3, size: float, near: float, off: float) -> Vector3:
	var v := (p - moved) / size
	var by := 1.0 - clampf(near / off, -0.5, 0.5)
	return Vector3(v.x * by, v.y * by, v.z)


## How plainly a point can be seen: the far side of a turned head is guesswork.
static func _plain(held: Vector3) -> float:
	var out := Vector3(held.x, held.y * 0.5, held.z + 6.0).normalized()
	return 0.02 + smoothstep(0.05, 0.6, out.z)


## Turns, moves and sizes the points to lie as nearly as they can on the game's
## usual head, so that a height or a depth means the same on every face.
func _settle_on(usual: PackedVector3Array) -> void:
	var middle := _middle(usual)
	for again in 8:
		var mine := _middle(points)
		var over := 0.0
		var under := 0.0
		var m := Basis.from_scale(Vector3.ONE * 0.000001)
		var side := Vector3.ZERO
		for j in points.size():
			var a := points[j] - mine
			var b := usual[j] - middle
			over += a.dot(b)
			under += a.dot(a)
			m = _plus(m, Basis(Vector3(a.y * a.y + a.z * a.z, -a.x * a.y, -a.x * a.z), Vector3(-a.x * a.y, a.x * a.x + a.z * a.z, -a.y * a.z), Vector3(-a.x * a.z, -a.y * a.z, a.x * a.x + a.y * a.y)), 1.0)
			side += a.cross(b)
		var by := m.inverse() * side
		var way := Basis(by.normalized(), minf(by.length(), 0.3)) if by.length() > 0.00001 else Basis.IDENTITY
		for j in points.size():
			points[j] = way * (points[j] - mine) * (over / under) + middle


static func _plus(a: Basis, b: Basis, w: float) -> Basis:
	return Basis(a.x + b.x * w, a.y + b.y * w, a.z + b.z * w)


static func _middle(p: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for v in p:
		sum += v
	return sum / p.size()


## Across and up only, since a flat picture has nothing else to go on.
static func _size(p: PackedVector3Array) -> float:
	var middle := _middle(p)
	var sum := 0.0
	for v in p:
		sum += Vector2(v.x - middle.x, v.y - middle.y).length_squared()
	return sqrt(sum / p.size())


# ---- measures ----

## What is measured on a face, all in centimetres. `FaceMeasures` says what each
## of the game's dials does to them.
func measures() -> Dictionary:
	var m := {}
	# How wide the outline is, from the top of the forehead down to the chin.
	for pair: Array in [[67, 297], [54, 284], [21, 251], [127, 356], [234, 454], [93, 323], [132, 361], [58, 288], [172, 397], [136, 365], [150, 379], [149, 378], [176, 400], [148, 377]]:
		m["outline_%d" % pair[0]] = _across(pair)
	m.top = at(10).y
	m.chin = at(152).y
	m.jaw_corner = _up([58, 288])
	m.jaw_side = _up([150, 379])
	m.forehead_out = at(151).z
	m.forehead_top_out = at(10).z
	m.brow_ridge_out = at(9).z
	m.temple_out = _out([54, 284])
	m.jaw_out = _out([172, 397])
	m.cheekbone_out = _out([116, 345])
	m.cheekbone_wide = _across([116, 345])
	m.cheek_out = _out([50, 280])
	m.cheek_low_out = _out([205, 425])
	m.cheek_hollow_out = _out([187, 411])
	m.chin_out = at(199).z
	m.chin_under_out = at(152).z
	m.chin_top = at(18).y

	m.eye_apart = _across([133, 362])
	m.eye_outer = _across([33, 263])
	m.eye_up = _up([33, 133, 263, 362])
	m.eye_out = _out([33, 133, 263, 362])
	m.eye_inner_out = _out([133, 362])
	m.eye_lid_out = _out([159, 386])
	m.eye_under_out = _out([145, 374])
	m.eye_slant = _up([33, 263]) - _up([133, 362])
	m.eye_gap = _up([159, 386]) - _up([145, 374])
	m.eye_gap_inner = _up([158, 385]) - _up([153, 380])
	m.eye_gap_outer = _up([160, 387]) - _up([144, 373])
	m.iris = (at(469).distance_to(at(471)) + at(474).distance_to(at(476))) * 0.5

	m.brow_apart = _across([107, 336])
	m.brow_outer = _across([70, 300])
	m.brow_inner_up = _up([107, 336, 55, 285])
	m.brow_middle_up = _up([105, 334, 52, 282])
	m.brow_outer_up = _up([70, 300, 46, 276])
	m.brow_thick = _up([105, 334]) - _up([52, 282])
	m.brow_thick_inner = _up([66, 296]) - _up([65, 295])
	m.brow_out = _out([105, 334, 52, 282])
	m.brow_inner_out = _out([107, 336, 55, 285])
	m.brow_end_out = _out([70, 300, 46, 276])

	m.nose_root_out = at(168).z
	m.nose_bridge_out = at(6).z
	m.nose_middle_out = at(195).z
	m.nose_hump = at(197).z - (at(6).z + at(5).z) * 0.5
	m.nose_tip_out = at(1).z
	m.nose_tip_up = at(1).y
	m.nose_base_up = at(2).y
	m.nose_base_out = at(2).z
	m.nose_lift = at(4).y - at(94).y
	m.nose_wide = _across([129, 358])
	m.nose_wings = _across([64, 294])
	m.nose_low_wide = _across([98, 327])
	m.nose_tip_wide = _across([45, 275])
	m.nose_root_wide = _across([193, 417])
	m.nose_bridge_wide = _across([122, 351])
	m.nose_side_wide = _across([196, 419])
	m.nose_wing_up = _up([64, 294])
	m.nose_lean = at(4).x - (at(168).x + at(2).x) * 0.5
	m.nose_lean_middle = at(5).x - (at(168).x + at(2).x) * 0.5
	m.nose_lean_high = at(195).x - at(168).x
	m.nose_lean_low = at(2).x - (at(98).x + at(327).x) * 0.5

	m.mouth_wide = _across([61, 291])
	m.mouth_up = _up([61, 291])
	m.mouth_corner = _up([61, 291]) - (at(13).y + at(14).y) * 0.5
	m.lip_top = at(0).y
	m.lip_bottom = at(17).y
	m.upper_lip = at(0).y - at(13).y
	m.lower_lip = at(14).y - at(17).y
	m.lip_side = _up([40, 270]) - _up([91, 321])
	m.cupid = _up([37, 267]) - at(0).y
	m.lip_out = at(0).z
	m.lip_low_out = at(17).z
	m.mouth_corner_out = _out([61, 291])
	m.philtrum = at(2).y - at(0).y

	m.lean_chin = at(152).x - at(168).x
	m.lean_mouth = at(61).y - at(291).y
	m.lean_eyes = at(33).y - at(263).y
	m.lean_brows = at(105).y - at(334).y
	return m


func _across(pair: Array) -> float:
	return at(pair[1]).x - at(pair[0]).x


func _up(some: Array) -> float:
	var sum := 0.0
	for id: int in some:
		sum += at(id).y
	return sum / some.size()


func _out(some: Array) -> float:
	var sum := 0.0
	for id: int in some:
		sum += at(id).z
	return sum / some.size()
