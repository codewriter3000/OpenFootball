class_name FigureIK
extends RefCounted
## The geometry behind a figure's aimed limbs: a two-bone solve for an arm or
## a leg, and the small curves the catch animation is timed with. No state.


## Bends a two-bone limb so its end reaches `target`.
##   origin  where the limb hangs from, in its parent's space
##   target  where its end should go, in the same space (pulled in if out of reach)
##   a, b    the lengths of the upper and lower bone
##   pole    the way the joint between them should point (an elbow down and
##           out, a knee forward)
##   leg     a knee folds the other way from an elbow
## Returns [basis of the upper bone in the parent's space, the angle of the
## lower joint about its own X axis, where the end actually is].
static func two_bone(origin: Vector3, target: Vector3, a: float, b: float, pole: Vector3, leg: bool) -> Array:
	var to := target - origin
	var len := to.length()
	var dir := to / len if len > 0.0001 else Vector3.DOWN
	var d := clampf(len, absf(a - b) + 0.01, a + b - 0.004)
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var perp := pole - dir * pole.dot(dir)
	if perp.length() < 0.001:
		perp = dir.cross(Vector3.RIGHT)
		if perp.length() < 0.001:
			perp = dir.cross(Vector3.FORWARD)
	perp = perp.normalized()
	var u := dir * cos_a + perp * sin_a
	var joint := origin + u * a
	var end := origin + dir * d
	var v := (end - joint).normalized()
	var w := v - u * v.dot(u)
	w = -perp if w.length() < 0.001 else w.normalized()
	# A hanging bone lies along -Y. A positive turn about X swings the lower
	# bone toward -Z (an elbow); a negative one toward +Z (a knee).
	var z := w if leg else -w
	var y := -u
	var x := y.cross(z).normalized()
	z = x.cross(y).normalized()
	var bend := acos(clampf(u.dot(v), -1.0, 1.0))
	return [Basis(x, y, z), -bend if leg else bend, end]


## A basis for a hand: fingers along `fingers`, the palm facing `normal`.
## `side` is -1 for a left hand and 1 for a right. In the hand's own space the
## fingers lie along -Y and the palm faces the body's middle (+X for a left
## hand, -X for a right).
static func hand_basis(normal: Vector3, fingers: Vector3, side: float) -> Basis:
	var n := normal.normalized()
	var f := fingers - n * fingers.dot(n)
	if f.length() < 0.001:
		f = n.cross(Vector3.UP)
		if f.length() < 0.001:
			f = n.cross(Vector3.RIGHT)
	f = f.normalized()
	var x := n * -side
	var y := -f
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## 0 below `a`, 1 above `b`, smooth in between. Works with a > b too.
static func ease(a: float, b: float, v: float) -> float:
	if is_equal_approx(a, b):
		return 0.0 if v < a else 1.0
	var u := clampf((v - a) / (b - a), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## Up to 1 and back down again over 0..1, with a longer tail than a sine.
static func bump(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return sin(u * PI)


## A spring toward `to` that does not overshoot. Returns [value, speed].
static func spring(value: Vector3, speed: Vector3, to: Vector3, stiff: float, dt: float) -> Array:
	var omega := stiff
	var x := value - to
	var e := exp(-omega * dt)
	var tmp := (speed + x * omega) * dt
	var new_speed := (speed - tmp * omega) * e
	return [to + (x + tmp) * e, new_speed]
