class_name DrillBrains
extends RefCounted
## The few brains a drill needs that a game does not. Each is one of the
## game's own with a part of it changed.


## A blocker a person moves. His hands do the rest: he takes hold of a man he
## gets in front of, exactly as any blocker does (BlockSystem), and has to
## stay in front of him with his feet.
class HandBlocker extends Blocker:
	const SLIDE := 3.6           # yards a second he can work sideways with a man on him
	const FREE_PACE := 0.8       # share of his speed while he has nobody: a kick slide, not a run

	func _init() -> void:
		mode = Mode.PASS

	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		var ip := (g as DrillMatch).you
		var mv := ip.move_vector()
		var dir := Vector3(mv.x, 0.0, -mv.y).limit_length(1.0)
		var d := p.engaged_with
		if d == null:
			p.want_vel = dir * p.top_speed() * (1.0 if ip.sprint_held() else FREE_PACE)
			var near: Player = g.defense[0]
			p.face_dir = Steering.flat(near.position - p.position)
			return
		# He goes back as fast as he is pushed and no faster. Along the front of
		# his man he goes where the stick says.
		var off := Steering.flat(p.position - d.position)
		var out := off.normalized() if off.length() > 0.05 else Vector3(0, 0, 1)
		var pushed := maxf(d.vel.dot(out), 0.0)
		var close := (HOLD_AT - off.length()) * 6.0
		var along := dir - out * dir.dot(out)
		p.want_vel = out * (pushed + close) + along * SLIDE
		p.face_dir = -out


## A rusher with a plan: he starts for one shoulder of the blocker, and once
## there are hands on him he works one side and then the other.
class Rusher extends DefenderBrain:
	var way := 1.0               # the side he is working, -1 left or 1 right
	var switch_at := 0.8         # when he goes to the other
	var hold_for := Vector2(0.5, 1.1)    # and how long he stays with one: between these
	var working := false
	var rng: RandomNumberGenerator

	func _init() -> void:
		kind = Kind.RUSH

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		working = false
		if g.time >= switch_at:
			switch_at = g.time + rng.randf_range(hold_for.x, hold_for.y)
			way = -way
		super(p, g, dt)
		if p.engaged_with == null and p.position.z < g.los_z + 0.8:
			var gate := Vector3(g.ball_x + way * 1.7, 0.0, g.los_z + 1.6)
			p.want_vel = Steering.flat(gate - p.position).normalized() * p.top_speed()

	func _fight(p: Player, g: FootballMatch, _s: RunKeys.Sample) -> void:
		working = true
		var to := Steering.flat(g.qb.position - p.position).normalized()
		p.want_vel = to.rotated(Vector3.UP, way * 1.05) * p.top_speed()
		p.face_dir = to


## A rusher nobody blocks, coming at a quarterback who can see him. He looks
## where the quarterback is every so often and runs at that until he looks
## again, as a man in pursuit does, so a late step off the spot makes him miss.
class FreeRusher extends DefenderBrain:
	var look := 0.35             # seconds between looks
	var next := 0.0
	var aim := Vector3.ZERO

	func _init() -> void:
		kind = Kind.RUSH
		through = true

	func _rush(p: Player, g: FootballMatch) -> void:
		if g.time >= next:
			next = g.time + look
			aim = Steering.flat(g.qb.position - p.position).normalized()
		p.want_vel = aim * p.top_speed()


## Covers his man until his moment comes, then leaves him for somebody else's.
class Buster extends DefenderBrain:
	var bust_at := INF
	var to_man: Player

	func _init() -> void:
		kind = Kind.MAN

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		if g.time >= bust_at and to_man != null:
			man = to_man
		super(p, g, dt)


## Covers his man until his moment comes, and then loses him: he goes the wrong
## way for a while, and after that he is chasing.
class Beaten extends DefenderBrain:
	const WRONG_WAY := 0.4       # share of his speed he goes it at

	var lost_at := INF
	var lost_for := 0.8
	var _way := Vector3.ZERO

	func _init() -> void:
		kind = Kind.MAN

	func lost(now: float) -> bool:
		return now >= lost_at

	## The way his man's route goes from here: he has guessed the other one.
	func _heading() -> Vector3:
		var rr := man.brain as RouteRunner
		if rr != null and not rr.points.is_empty():
			var last := rr.points.size() - 1
			var leg := Steering.flat(rr.points[last] - (rr.points[last - 1] if last > 0 else man.position))
			if leg.length() > 0.1:
				return leg.normalized()
		return Vector3(0.0, 0.0, -1.0)

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		if lost(g.time) and g.time < lost_at + lost_for:
			if _way == Vector3.ZERO:
				_way = -_heading()
				p.plant(_way)
			p.want_vel = _way * p.top_speed() * WRONG_WAY
			p.face_dir = Vector3.ZERO
			return
		super(p, g, dt)


## Stands on his spot, facing the passer, and goes for a ball thrown to him.
class SpotReceiver extends RouteRunner:
	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		if g.ball.state == Ball.S.PASS and g.ball.target == p:
			super(p, g, dt)
			return
		p.want_vel = Vector3.ZERO
		p.face_dir = Steering.flat(g.qb.position - p.position)

	func predict(p: Player, _t: float) -> Vector3:
		return p.position


## The computer's quarterback: throws to one man at a time the drill sets.
class Passer extends InputProvider:
	var at := -1                 # who he is throwing to
	var style: int = FC.TOUCH
	var when := INF              # seconds after the snap
	var looks := -1              # who he is looking at meanwhile

	var _way := Vector2.ZERO
	var _carrying := false

	## Whoever catches it goes for the end zone, bending away from the man
	## chasing him and in from the sideline.
	func tick(g: FootballMatch, _dt: float) -> void:
		_carrying = g.phase == FootballMatch.Phase.CARRIER and g.carrier != null and g.pass_caught
		if not _carrying:
			return
		_way = upfield(g, g.carrier)

	## The way upfield for `c`, bending round anybody in front of him.
	static func upfield(g: FootballMatch, c: Player) -> Vector2:
		var x := 0.0
		for d: Player in g.defense:
			var off := Steering.flat(c.position - d.position)
			if d.act == Player.Act.FREE and off.z > -0.5 and off.length() < 6.0:
				# He is in front or alongside: go round him.
				x += signf(off.x if absf(off.x) > 0.05 else -c.position.x) * (6.0 - off.length()) * 0.3
		var edge := FC.HALF_WIDTH - 3.0
		if absf(c.position.x) > edge:
			x = -signf(c.position.x) * maxf((absf(c.position.x) - edge) * 0.5, 0.2)
		return Vector2(clampf(x, -1.5, 1.5), 1.0).normalized()

	func move_vector() -> Vector2:
		return _way if _carrying else Vector2.ZERO

	func sprint_held() -> bool:
		return _carrying

	func eyeing() -> int:
		return looks

	func throw_request(g: FootballMatch) -> Dictionary:
		if at < 0 or g.time < when:
			return {}
		when = INF
		return {"index": at, "power": 0.7, "style": style}


## Somebody running with the ball to the outside: round the end first, and
## then up the field, making whoever is there miss if he can.
class EdgeRunner extends InputProvider:
	const CORNER := 9.0          # how wide he goes before he turns up, in yards from the ball
	const MOVES_AT := 2.4        # how near the man has to be for him to try something

	var side := 1.0              # the side he is running to
	var tricks := 0.0            # how often he has a move in him
	var rng: RandomNumberGenerator
	var _way := Vector2.ZERO
	var _move: int = Player.Move.NONE
	var _tried := false

	func reset() -> void:
		_way = Vector2.ZERO
		_move = Player.Move.NONE
		_tried = false

	func tick(g: FootballMatch, _dt: float) -> void:
		_move = Player.Move.NONE
		if g.phase != FootballMatch.Phase.CARRIER or g.carrier == null:
			_way = Vector2.ZERO
			return
		var c := g.carrier
		var out := (c.position.x - g.ball_x) * side
		var turned := out >= CORNER or c.position.z < g.los_z - 1.0
		_way = Passer.upfield(g, c)
		if not turned:
			# Round the end, up a little more the nearer he is to it, or
			# inside a man who has beaten him to the corner.
			var there := false
			for d: Player in g.defense:
				there = there or (d.act == Player.Act.FREE and (d.position.x - c.position.x) * side > 0.5 and FieldGeo.hdist(d.position, c.position) < 4.5)
			if not there:
				_way = Vector2(side, clampf(0.1 + out / CORNER * 0.7, 0.1, 0.8)).normalized()
		for d: Player in g.defense:
			var off := d.position - c.position
			if not _tried and d.act == Player.Act.FREE and FieldGeo.hdist(d.position, c.position) < MOVES_AT:
				_tried = true
				if rng.randf() < tricks:
					_move = Player.Move.JUKE_L if off.x > 0.0 else Player.Move.JUKE_R

	func move_vector() -> Vector2:
		return _way

	func sprint_held() -> bool:
		return true

	func carrier_move() -> int:
		return _move
