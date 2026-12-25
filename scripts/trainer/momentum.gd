class_name Momentum
extends RefCounted
## What a man running flat out can do about a change of mind. Bring the stick
## round and he bends his run and keeps most of his pace. Throw it straight
## over to the other side and he has to put a foot in the ground, stop, and
## start again from nothing.
##
## Only for the drills that teach it: elsewhere a cut costs what it does in
## Player.

const FAST := 3.6                # yards a second: any slower and he has nothing to lose
const SHARP := deg_to_rad(75.0)  # the stick this far ahead of the way he has been told to go is a cut
const FOLLOW := 11.0             # radians a second: a stick brought round no faster than about this is a bend
const ROUND_RATE := 5.0          # radians a second: how fast a man at speed bends his run
const STUCK := 0.75              # seconds he is stopped by a cut
const BRAKE := 26.0              # yards a second, each second, that it takes off him

var plants := 0                  # how many times he has been stopped
var stuck := 0.0                 # seconds left of this one
var _asked := Vector3.ZERO       # the way he has been going, by the stick


func clear() -> void:
	plants = 0
	stuck = 0.0
	_asked = Vector3.ZERO


## Seconds for a man who may be running somewhere else to get within `near` of
## `to`, bending his run round to it and not cutting back.
static func round_time(p: Player, to: Vector3, near: float) -> float:
	var way := Steering.flat(to - p.position)
	var left := maxf(way.length() - near, 0.0)
	var speed := p.vel.length()
	if speed < FAST or left <= 0.0:
		return p.time_to(way.limit_length(left))
	# While he comes round he gains nothing on it, and he loses some pace.
	return absf(p.vel.signed_angle_to(way, Vector3.UP)) / ROUND_RATE + left / lerpf(p.top_speed(), speed, 0.5)


## Once a tick, when it is known where he wants to go and before he moves.
func apply(p: Player, dt: float) -> void:
	var want := p.want_vel
	if stuck > 0.0:
		stuck -= dt
		p.vel = p.vel.move_toward(Vector3.ZERO, BRAKE * dt)
		p.want_vel = Vector3.ZERO
		_asked = want
		return
	if want.length() < 1.0:
		return               # hands off for a moment: he has not been told to go another way
	if p.vel.length() < FAST or _asked.length() < 0.5:
		_asked = want
		return
	var off := _asked.signed_angle_to(want, Vector3.UP)
	if absf(off) > SHARP:
		plants += 1
		stuck = STUCK
		p.plant(want)
		p.want_vel = Vector3.ZERO
		return
	_asked = _asked.normalized().rotated(Vector3.UP, clampf(off, -FOLLOW * dt, FOLLOW * dt)) * want.length()
