class_name PursuitDrill
extends Drill
## A run to the outside, and one linebacker to run it down. Nobody blocks. It
## can be a pitch, a handoff or a receiver coming across for it, to either
## side. From Starter on nothing is what it looks like: the man with it may give
## it to a receiver coming back the other way, or only pretend to, or the
## quarterback may never have given it up at all. A fake is the same as the real
## thing, step for step, until the ball does not change hands.

enum How { PITCH, HANDOFF, JET }
enum Twist { NONE, REVERSE, FAKE, KEEP }

const NAMES := ["pitch", "handoff", "jet sweep"]
const GAIN := [9.0, 9.0, 8.0]            # yards past the line he may not be let to
## How often each of these happens; the rest are what they look like.
const REVERSES := [0.0, 0.25, 0.28]      # it comes back the other way,
const FAKES := [0.0, 0.25, 0.28]         # or looks as if it does and does not,
const KEEPS := [0.0, 0.15, 0.2]          # or the quarterback has kept it and is off the other way
const BOOTS := [0.0, 0.5, 0.6]          # and how often he runs off that way as if he had, when he has not
const SNEAKY := 10                       # how much quicker than himself the quarterback is, before TOUGHER
const TOUGHER := [-17, -8, -5]           # how much slower than himself the man with it is,
const VARIES := 5                        # give or take this much from rep to rep,
const TRICKS := [0.0, 0.3, 0.6]          # and how often he has a move to make
const DEEP := 5.5                        # where he stands
const SPLIT := 9.0                       # yards out that the two receivers line up,
const SPLIT_WIDER := 2.0                 # and up to this much more
const QB_AT := Vector2(0.0, -2.0)
const HB_AT := Vector2(0.0, -7.0)
const HAND := 1.7                        # near enough to hand it over
const STUCK_WITH_IT := 1.9               # seconds after the snap by which the quarterback has got rid of it, whatever happens
const CARRY_LEAST := 0.4                 # seconds that a man who is going to give it away runs with it first
const TOSS_AT := 0.3                     # seconds after the snap that a pitch goes
const MEET := Vector2(7.0, -6.0)         # where the ball changes hands on a reverse, on the side it started for
const LIMIT := 11.0
const IN_VIEW := 11.0                    # yards either side of the middle of the picture the ball may be
const DOWN := ["speed", "accel"]

var how: int = How.PITCH
var start := 1.0                          # which way it starts, -1 left or 1 right
var twist: int = Twist.NONE
var reverse: bool:                       # it does come back the other way
	get:
		return twist == Twist.REVERSE
var _hands: Array[Player] = []           # who has it, one after the other
var _next := 1                           # an index into them: who gets it next
var _last_t := 0.0                       # when it last changed hands
var _boots := false
var _runner: DrillBrains.EdgeRunner


func _init() -> void:
	id = "pursuit"
	title = "Pursuit"
	about = "An outside run, and you are the only one there to stop it. No one is blocking you: it is all about the angle. It might be a pitch, a handoff or a receiver coming across on a jet sweep, to the left or to the right. From Starter on it might be a reverse, or a fake one, or the quarterback might keep it himself. Watch the ball and not the men."
	reps = 10
	variants = [{"id": "linebacker", "name": "Linebacker", "defense": true,
		"goal": "Read where the ball is going, run to where he will be and not to where he is, and bring him down before he gets to the line on the field. When two of them come together, see who comes out of it with the ball before you turn.",
		"controls": [["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["Strafe (hold)", "strafe"], ["Sure tackle", "south"], ["Hard tackle", "hitstick"]]}]


func cpu_offense() -> InputProvider:
	_runner = DrillBrains.EdgeRunner.new()
	return _runner


## The way the man who ends up with it is running.
func goes() -> float:
	return -start if twist in [Twist.REVERSE, Twist.KEEP] else start


## In words: "handoff to the left", "jet sweep reverse to the right".
func play_name() -> String:
	var way := "to the right" if goes() > 0.0 else "to the left"
	match twist:
		Twist.KEEP:
			return "quarterback keeper off a fake %s %s" % [NAMES[how], way]
		Twist.REVERSE:
			return "%s reverse %s" % [NAMES[how], way]
		Twist.FAKE:
			return "%s with a fake reverse %s" % [NAMES[how], way]
	return "%s %s" % [NAMES[how], way]


## True when a receiver comes back for it, whether he gets it or not.
func comes_back() -> bool:
	return twist in [Twist.REVERSE, Twist.FAKE]


func line_up(g: DrillMatch) -> void:
	how = g.rng.randi() % 3
	start = -1.0 if g.rng.randf() < 0.5 else 1.0
	var roll := g.rng.randf()
	twist = Twist.NONE
	for t: Array in [[Twist.REVERSE, REVERSES], [Twist.FAKE, FAKES], [Twist.KEEP, KEEPS]]:
		if roll < float(by_level(t[1])):
			twist = t[0]
			break
		roll -= float(by_level(t[1]))
	_next = 1
	_last_t = 0.0
	g.own_eyes = true
	g.play.kind = "run"
	g.play.assign = {}
	var q := g.add_man("QB", true, QB_AT, "idle")
	g.qb = q
	g.ball.give(q)
	var hb := g.add_man("RB", true, HB_AT + Vector2(g.rng.randf_range(-0.6, 0.6), g.rng.randf_range(-0.6, 0.6)))
	g.rb = hb
	var wide := SPLIT + g.rng.randf_range(0.0, SPLIT_WIDER)
	var left := g.add_man("X", true, Vector2(-wide, -0.8))
	var right := g.add_man("Z", true, Vector2(wide, -0.8))
	_boots = g.rng.randf() < float(by_level(BOOTS))
	DrillMatch.rate(q, DOWN, SNEAKY)
	for p: Player in [q, hb, left, right]:
		DrillMatch.rate(p, DOWN, int(by_level(TOUGHER)) + g.rng.randi_range(-VARIES, VARIES))
		DrillMatch.rate(p, ["break_tackle"], by_level(TOUGHER))
	# The jet man comes from the far side, and whoever takes it back the other
	# way is the receiver it started toward.
	var jet := left if start > 0.0 else right
	var back := right if start > 0.0 else left
	_hands = [q, jet if how == How.JET else hb]
	if comes_back():
		_hands.append(back)
	g.me = g.add_man("MLB", false, Vector2(g.rng.randf_range(-0.8, 0.8), DEEP))
	DrillMatch.rate(g.me, ["tackle"], 8)
	_runner.side = goes()
	_runner.tricks = by_level(TRICKS)
	_runner.rng = g.rng


func _path(g: DrillMatch, p: Player, points: Array, wait: float = 0.0) -> void:
	var b := PathBrain.new()
	for v: Vector2 in points:
		b.points.append(FieldGeo.play_to_world(v, g.ball_x, g.los_z))
	b.keep_going = true
	b.wait = wait
	p.brain = b


func go(g: DrillMatch) -> void:
	g.phase = FootballMatch.Phase.QB
	g.user = null
	g.chaser = g.me
	g.chaser_manual = true
	g.chase_role = "MLB"
	var hb := g.rb
	var carry := _hands[1]
	var on := Vector2(MEET.x * start, MEET.y)
	match how:
		How.PITCH:
			_path(g, hb, [Vector2(start * 4.0, -7.0), on if comes_back() else Vector2(start * 9.0, -5.0)])
		How.HANDOFF:
			_path(g, hb, [Vector2(start * 0.6, -3.1), on if comes_back() else Vector2(start * 6.0, -3.6)])
		How.JET:
			_path(g, carry, [Vector2(start * 0.2, -3.2), on if comes_back() else Vector2(start * 7.0, -3.6)])
			_path(g, hb, [Vector2(-start * 2.0, -5.0), Vector2(-start * 6.0, -3.0)])       # a fake the other way
	for p: Player in g.offense:
		if p in _hands or p == hb:
			continue
		_path(g, p, [Vector2(p.position.x - g.ball_x, 12.0)])         # he runs off, and blocks nobody
	if comes_back():
		_path(g, _hands[2], [Vector2(start * (MEET.x + 2.0), -3.0), Vector2(start * MEET.x, MEET.y - 0.6), Vector2(-start * 3.0, MEET.y - 0.6)], _wait(g))


## Seconds the man coming back the other way holds still, so that the two of
## them get to where they meet together.
func _wait(g: DrillMatch) -> float:
	var one := _hands[1]
	var there := FieldGeo.play_to_world(Vector2(MEET.x * start, MEET.y), g.ball_x, g.los_z)
	var via := FieldGeo.play_to_world(Vector2(0.0, -3.2), g.ball_x, g.los_z) if how != How.PITCH else one.position
	var first := (FieldGeo.hdist(one.position, via) + FieldGeo.hdist(via, there)) / one.top_speed() + 0.7
	var two := _hands[2]
	return maxf(first - FieldGeo.hdist(two.position, there) / two.top_speed() - 0.6, 0.0)


## The ball goes from hand to hand as they come to each other.
func before(g: DrillMatch, _dt: float) -> void:
	if g.phase != FootballMatch.Phase.QB:
		return
	var ball := g.ball
	if ball.state == Ball.S.HOMING:
		if ball.t >= ball.T:
			_takes_it(g, ball.target)
		return
	if _next >= _hands.size():
		return
	var from := _hands[_next - 1]
	var to := _hands[_next]
	var apart := FieldGeo.hdist(from.position, to.position)
	if _next == 1:
		if how == How.PITCH:
			if g.time >= TOSS_AT:
				_gives(g, to, 0.42)
		elif apart < HAND or g.time > STUCK_WITH_IT:
			_gives(g, to, 0.08 + apart * 0.04)
		return
	# The reverse: in his hands as they go by, or tossed to him if they miss.
	var gone := (from.position.x - g.ball_x) * start > MEET.x + 1.0
	if g.time - _last_t > CARRY_LEAST and (apart < HAND or gone):
		if twist == Twist.FAKE:
			_next += 1
			g._set_carrier(from, true)
		else:
			_gives(g, to, 0.08 + apart * 0.04)


## From hand to hand, unless it is the quarterback and he is keeping it.
func _gives(g: DrillMatch, to: Player, seconds: float) -> void:
	if twist == Twist.KEEP:
		_next = _hands.size()
		g._set_carrier(g.qb, true)
		return
	if _next == 1 and _boots:
		_path(g, g.qb, [Vector2(-start * 4.0, -3.0), Vector2(-start * 9.0, 0.0)])
	g.ball.home_to(to, g.ball.position, seconds)


func _takes_it(g: DrillMatch, p: Player) -> void:
	_last_t = g.time
	_next += 1
	if _next < _hands.size():
		g.ball.give(p)           # he has only got it to give away again
		return
	g.ball.give(p)
	g._set_carrier(p, true)


func after(g: DrillMatch, _dt: float) -> void:
	var c := g.ball.holder
	if c == null:
		return
	if g.phase == FootballMatch.Phase.CARRIER and g.los_z - c.position.z >= float(by_level(GAIN)):
		g.finish(_away(g))
	elif g.time > LIMIT:
		g.finish(_stopped(g, c.position, "STRUNG OUT", "He never got round you"))


func whistle(g: DrillMatch, what: String, spot: Vector3) -> DrillRep:
	if g.los_z - spot.z >= float(by_level(GAIN)):
		return _away(g)
	if what == "oob":
		return _stopped(g, spot, "FORCED OUT", "You ran him out of bounds")
	return _stopped(g, spot, "TACKLED", "")


func _away(g: DrillMatch) -> DrillRep:
	var c := g.ball.holder
	var off := FieldGeo.hdist(c.position, g.me.position) if c != null else 0.0
	var tip: String = ["Run to where he is going to be", "See the ball change hands before you turn", "He never gave it up: stay with him until you see the ball go", "He never gave it up: see the ball leave his hands before you go"][twist]
	return DrillRep.loss(0, "HE GOT AWAY", "A %s: you were %.1f yards off him. %s" % [play_name(), off, tip], {"yards": by_level(GAIN)})


func _stopped(g: DrillMatch, spot: Vector3, title_: String, why: String) -> DrillRep:
	var yards := g.los_z - spot.z
	var got := "for %.0f" % yards if yards >= 0.5 else ("at the line" if yards > -0.5 else "%.0f behind the line" % -yards)
	var share := clampf((yards + 2.0) / (float(by_level(GAIN)) + 2.0), 0.0, 1.0)
	return DrillRep.win(100.0 - 40.0 * share, title_, (why + ", " if why != "" else "A %s, stopped " % play_name()) + got, {"yards": yards})


func averages() -> Array:
	return [["Yards allowed", "yards", "%.1f"]]


func props(g: DrillMatch) -> Array[Dictionary]:
	return [{"kind": "line", "at": Vector3(0.0, 0.0, g.los_z - float(by_level(GAIN))), "wide": FC.HALF_WIDTH * 2.0}]


func view(g: DrillMatch) -> Dictionary:
	# It goes with the person and not with the ball, which would give away who
	# has it, as long as the ball is well inside the picture.
	var x := clampf(g.me.position.x * 0.6 + g.ball_x * 0.4, g.ball.position.x - IN_VIEW, g.ball.position.x + IN_VIEW)
	return {"focus": Vector3(x, 0.0, g.los_z - 1.0), "back": 20.0, "height": 11.0, "ahead": -4.0}
