class_name DummyTackle
extends RefCounted
## A pass rusher taking the dummy down, once the rep has been decided. It says
## where the man and the dummy are at each moment; what his body does is a
## pose of its own in PlayerFigure ("sack_" and the name).

## The ways he can do it:
##   drive  wraps it up, runs it back off its feet and lands on it
##   dive   lays out for the bottom of it, and it comes down over the side
##   hit    a shoulder through the middle that sends it flying; he stays up
##   chop   an arm down across it on his way by, which spins it over
##   drag   takes hold of it high from the side and swings it down with him
const KINDS := ["drive", "dive", "hit", "chop", "drag"]
const LASTS := {"drive": 1.55, "dive": 1.35, "hit": 0.95, "chop": 0.9, "drag": 1.5}
const CLOSE := 0.14          # seconds to get from where he was to the dummy
const GETS_UP := 0.45        # the last of it, for one who went down
const AGAIN := 0.12          # how likely the one he did last time is, against any other
const RADIUS := 0.3          # of the dummy

var kind := "drive"
var t := 0.0
var way := Vector3.FORWARD   # the way he is going through it
var side := 1.0              # which shoulder: 1 = the dummy goes to his right
var from := Vector3.ZERO     # where he was when it began
var at := Vector3.ZERO       # and where the dummy was


## How likely each one is for a man arriving at `speed` yards a second, at an
## angle of `off` radians to the straight line to the dummy, from `away`.
static func odds(speed: float, off: float, away: float) -> Dictionary:
	var fast := clampf((speed - 3.0) / 4.5, 0.0, 1.0)
	var wide := clampf(off / 0.9, 0.0, 1.0)
	return {
		"drive": 1.1 - 0.6 * wide,
		"dive": 0.2 + 0.9 * fast * clampf(away / 1.1, 0.0, 1.0),
		"hit": 0.1 + 1.1 * fast * (1.0 - wide),
		"chop": 0.35 + 0.7 * wide,
		"drag": 0.25 + 1.0 * wide,
	}


static func pick(rng: RandomNumberGenerator, speed: float, off: float, away: float, last: String = "") -> String:
	var w := odds(speed, off, away)
	if w.has(last):
		w[last] *= AGAIN
	var total := 0.0
	for k: String in KINDS:
		total += w[k]
	var roll := rng.randf() * total
	for k: String in KINDS:
		roll -= w[k]
		if roll <= 0.0:
			return k
	return KINDS[0]


func start(man: Player, spot: Vector3, rng: RandomNumberGenerator, last: String = "") -> void:
	from = man.position
	at = spot
	var to := Steering.flat(spot - from)
	way = to.normalized() if to.length() > 0.05 else man.forward()
	var v := Steering.flat(man.vel)
	var off := absf(v.signed_angle_to(way, Vector3.UP)) if v.length() > 0.5 else 0.0
	side = signf(v.cross(way).y) if off > 0.1 else (1.0 if rng.randf() < 0.5 else -1.0)
	kind = pick(rng, v.length(), off, to.length(), last)
	man.release_block()
	man.play_side = side
	man.play_timed("sack_" + kind, LASTS[kind])


func over() -> bool:
	return t >= float(LASTS[kind])


static func _ease(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)


func _right() -> Vector3:
	return Vector3(-way.z, 0.0, way.x)


## Puts the man where he is now. He is not steered while this goes on.
func step(man: Player, dt: float) -> void:
	t += dt
	var c := _ease(t, 0.0, CLOSE)
	var r := _right() * side
	var to := at
	var turn := 0.0
	var rises := _ease(t, float(LASTS[kind]) - GETS_UP, float(LASTS[kind]) - 0.1)
	match kind:
		"drive":
			to = at - way * 0.55 + way * (1.5 * _ease(t, CLOSE, 0.62) + 0.75 * _ease(t, 0.5, 0.75)) + r * 0.75 * rises
		"dive":
			to = at - way * 0.85 + way * 0.75 * _ease(t, CLOSE, 0.45) - way * 0.3 * rises
		"hit":
			to = at - way * 0.6 + way * 1.3 * _ease(t, CLOSE, 0.6)
		"chop":
			# By it on the other side from the one it falls to.
			to = at - way * 0.35 - r * 0.62 + way * 1.7 * _ease(t, CLOSE, 0.7)
		"drag":
			to = at - way * 0.55 + (r * 0.55 - way * 0.35) * _ease(t, CLOSE, 0.6)
			turn = -side * 1.1 * _ease(t, CLOSE, 0.6)
	man.position = from.lerp(to, c)
	man.vel = Vector3.ZERO
	man.heading = atan2(-way.x, -way.z) + turn


## Where the dummy is and which way up.
func dummy() -> Transform3D:
	var u := t - CLOSE
	var r := _right() * side
	var fall := way              # the way it goes over
	var slid := Vector3.ZERO
	var tip := 0.0
	var spin := 0.0
	var up := 0.0
	match kind:
		"drive":
			slid = way * 1.5 * _ease(u, 0.0, 0.48)
			tip = 0.22 * _ease(u, 0.0, 0.12) + (PI / 2.0 - 0.22) * _ease(u, 0.22, 0.52)
			up = 0.16 * sin(PI * clampf(u / 0.42, 0.0, 1.0))
		"dive":
			fall = (r + way * 0.25).normalized()
			slid = way * 0.55 * _ease(u, 0.0, 0.3)
			tip = PI / 2.0 * _ease(u, 0.0, 0.5)
		"hit":
			slid = way * 2.9 * (1.0 - pow(1.0 - clampf(u / 0.75, 0.0, 1.0), 2.0))
			tip = PI / 2.0 * _ease(u, 0.0, 0.42)
			up = 0.55 * sin(PI * clampf(u / 0.45, 0.0, 1.0))
			spin = side * 0.7 * _ease(u, 0.0, 0.7)
		"chop":
			fall = (r + way * 0.5).normalized()
			slid = (r * 0.5 + way * 0.3) * _ease(u, 0.0, 0.5)
			tip = PI / 2.0 * _ease(u, 0.04, 0.6)
			spin = side * 2.4 * _ease(u, 0.0, 0.7)
		"drag":
			fall = (r - way * 0.1).normalized()
			slid = (r * 0.35 + way * 0.1) * _ease(u, 0.05, 0.5)
			tip = PI / 2.0 * _ease(u, 0.05, 0.55)
	var over_it := Basis(Vector3.UP.cross(fall).normalized(), tip)
	# It lies on its side, not half in the ground.
	return Transform3D(Basis(Vector3.UP, spin) * over_it, at + slid + Vector3.UP * (up + RADIUS * sin(tip)))
