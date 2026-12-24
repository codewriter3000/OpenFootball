class_name KickCaller
extends RefCounted
## The computer with a kick to make: which way to aim it, how hard to hit the
## meter, and how near the middle of it he gets. It presses the same buttons a
## person does, and how well is down to the kicker.

const SPREAD_BEST := 0.112       # how far from the middle of the accuracy bar the best kicker stops it, typically,
const SPREAD_STEP := 0.0052      # and more for each point of accuracy short of 99
const SPREAD_HARD := 0.8         # and more the quicker the marker goes
const POWER_SPREAD := 0.022
const LEG_ROOM := 0.12           # it hits a try at goal this much harder than it has to
const RUGBY_KICK := 1.15         # seconds after the snap that a punter on the run kicks it,
const RUGBY_KEEP := 7.0          # unless nobody is within this many yards of where he is going

var rng: RandomNumberGenerator
var power := 0.9
var err := 0.0
var aim := 0.0
var keep := false                # a punter on the run has seen room to go
var _for: KickPlay = null
var _snapped := 0.0


func _init(p_rng: RandomNumberGenerator) -> void:
	rng = p_rng


## True when he has made up his mind about the kick being lined up.
func planned(g: FootballMatch) -> bool:
	return _for == g.kicking


## Makes up his mind once for each kick.
func plan(g: FootballMatch) -> void:
	var k := g.kicking
	if k == _for:
		return
	_for = k
	keep = false
	var acc := k.kicker.data.kick_acc
	err = rng.randfn(0.0, (SPREAD_BEST + (99 - acc) * SPREAD_STEP) * pow(k.difficulty(), SPREAD_HARD))
	aim = 0.0
	var room := 100.0 - g.drive.ball_on
	match k.how:
		"place", "drop":
			power = clampf(k.power_needed() + LEG_ROOM, 0.35, 1.0)
		"punt", "rugby":
			power = 0.92
			_aim_punt(g, k, room)
		"pooch":
			_aim_punt(g, k, room)
		"deep":
			power = rng.randf_range(0.68, 0.92)
			aim = rng.randf_range(-0.12, 0.12)
		"squib":
			power = rng.randf_range(0.7, 0.92)
			aim = rng.randf_range(-0.15, 0.15)
		"onside":
			power = rng.randf_range(0.45, 0.8)
			aim = rng.randf_range(-0.1, 0.1)
	power = clampf(power + rng.randfn(0.0, POWER_SPREAD), 0.15, 1.0)


## Away from the middle of the field, and with less behind it when there is
## less room: it wants the ball to come down eight yards or so short of the
## goal line.
func _aim_punt(g: FootballMatch, k: KickPlay, room: float) -> void:
	var t: Dictionary = KickResolver.PUNTS[k.how]
	var from := k.spot().z - g.los_z
	var least: float = t["far"][0]
	var most: float = float(t["far"][1]) + (k.kicker.data.kick_power - 85) * float(t["leg"])
	var want := from + room - 8.0
	power = clampf((want - least) / (most - least), 0.2, 0.92)
	var side := signf(g.ball_x) if absf(g.ball_x) > 0.5 else (1.0 if rng.randf() < 0.5 else -1.0)
	var wide := side * 15.0 - g.ball_x
	aim = clampf(atan2(wide, lerpf(least, most, power)), -0.4, 0.4)


## Which way to turn the aim this tick.
func turning(g: FootballMatch) -> float:
	var k := g.kicking
	var off := aim - k.aim
	return clampf(off / (KickPlay.AIM_RATE / 60.0), -1.0, 1.0) if absf(off) > 0.002 else 0.0


## Whether he presses the button now.
func presses(g: FootballMatch) -> bool:
	var k := g.kicking
	var m := k.meter
	match m.stage:
		KickMeter.Stage.WAIT:
			if g.ball.state != Ball.S.HELD:
				return false
			if k.how != "rugby":
				return true
			return not keep and g.time > RUGBY_KICK
		KickMeter.Stage.POWER:
			return m.at >= power - 0.014
		KickMeter.Stage.ACCURACY:
			return m.at >= err - 0.018
	return false


## A punter on the run: right, and up through the line if nobody is there.
func run(g: FootballMatch) -> Vector2:
	if g.kicking.how != "rugby":
		return Vector2.ZERO
	var at := g.qb.position
	if g.kicking.meter.stage == KickMeter.Stage.WAIT and g.time > 0.9 and not keep:
		var near := INF
		var goal := Vector3(at.x + 6.0, 0.0, g.los_z - 3.0)
		for d: Player in g.defense:
			if d.act == Player.Act.FREE and d.engaged_with == null:
				near = minf(near, FieldGeo.hdist(d.position, goal))
		keep = near > RUGBY_KEEP and g.drive.to_go() < 9.0
	return Vector2(0.55, 1.0).normalized() if keep else Vector2(1.0, 0.3).normalized()
