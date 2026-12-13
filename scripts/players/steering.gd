class_name Steering
extends RefCounted
## Small movement helpers shared by the AI.

## Point where a chaser moving at `speed` can meet a target moving at a
## constant velocity. Falls back to leading the target by `max_t` seconds.
static func intercept(from: Vector3, speed: float, target: Vector3, target_vel: Vector3, max_t: float = 2.5) -> Vector3:
	var d := target - from
	d.y = 0.0
	var v := Vector3(target_vel.x, 0.0, target_vel.z)
	var a := v.dot(v) - speed * speed
	var b := 2.0 * d.dot(v)
	var c := d.dot(d)
	var t := max_t
	if absf(a) < 0.0001:
		if absf(b) > 0.0001:
			var t1 := -c / b
			if t1 > 0.0:
				t = t1
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var sq := sqrt(disc)
			var r1 := (-b - sq) / (2.0 * a)
			var r2 := (-b + sq) / (2.0 * a)
			var best := INF
			if r1 > 0.0:
				best = r1
			if r2 > 0.0 and r2 < best:
				best = r2
			if best < INF:
				t = best
	t = clampf(t, 0.0, max_t)
	return Vector3(target.x + v.x * t, 0.0, target.z + v.z * t)


## Velocity that heads for `to` at up to `speed`, easing off on arrival.
static func arrive(from: Vector3, to: Vector3, speed: float, gain: float = 4.0) -> Vector3:
	var d := to - from
	d.y = 0.0
	return (d * gain).limit_length(speed)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
