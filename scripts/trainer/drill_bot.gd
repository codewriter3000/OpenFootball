class_name DrillBot
extends BotInput
## Somebody to do the drills when nobody is at the controls: for the tests and
## for a self-running demo. It has the same buttons as a person and presses
## them `react` seconds late; one that is `idle` starts the reps and does
## nothing else.

const BRINGS_ROUND := 9.0    # radians a second

var react := 0.25
var idle := false
var dodge_at := 1.4          # how near it lets a rusher come before it steps out of his way
var walk_at := 5.0           # and how near before it starts to move off the spot
var fooled := 0.0            # how often it goes for a fake in the break drill
var rounds := true           # it brings the stick round to change its mind, and does not throw it across
var always_put := 99         # throwing: every pass goes here (FC.LEVEL, HIGH or LOW), or 99 to read it

var _shed := false
var _strafe := false
var _on_ball: int = FC.PLAY_NONE
var _tackle: int = FC.TACKLE_NONE
var _flicked := Vector2.ZERO
var _pocket := Vector2.ZERO
var _seen: Array = []        # [time, position of the man it watches]
var _tap_t := 0.0
var _bites := false
var _way := Vector3.ZERO     # where its stick is, while it brings it round
var _dt := 0.0
var _off := 0.0              # how far out it is with a sidestep this rep, in yards


func _init(p_react: float = 0.25, p_idle: bool = false) -> void:
	react = p_react
	idle = p_idle


func manual_defense() -> bool:
	return true

func snap_pressed() -> bool:
	return true

func shed_pressed() -> bool:
	return _shed

func strafe_held() -> bool:
	return _strafe

func ball_play_held() -> int:
	return _on_ball

func tackle_pressed() -> int:
	return _tackle

func flick() -> Vector2:
	return _flicked

func pocket_vector() -> Vector2:
	return _pocket


func kick_pressed(g: FootballMatch) -> bool:
	return not idle and super(g)

func kick_aim(g: FootballMatch) -> float:
	return 0.0 if idle else super(g)


## Lines up a kick in one of the kicking drills. How near the middle of the
## bar it stops the marker goes by how quick its hands are.
func _line_up_kick(m: DrillMatch) -> void:
	var k := _kicks()
	if k.planned(m):
		return
	k.plan(m)
	k.err *= 0.45 + react
	if m.drill.id != "coffin_corner":
		return                   # it reads the wind as the computer's kicker does
	# Out of bounds a few yards short of the goal line, on the nearer side.
	var side := 1.0 if m.ball_x > 0.0 else -1.0
	var from := m.kicking.spot()
	var to := Vector3(side * FC.HALF_WIDTH, 0.0, -FC.GOAL_Z + 4.0) - from
	var t: Dictionary = KickResolver.PUNTS["punt"]
	k.aim = atan2(to.x, -to.z)
	k.power = clampf((to.length() + 1.0 - float(t["far"][0])) / (float(t["far"][1]) - float(t["far"][0])) + rng.randfn(0.0, 0.03 + react * 0.05), 0.2, 1.0)


func reset() -> void:
	super()
	_seen.clear()
	_way = Vector3.ZERO
	_tap_t = 0.0
	_bites = rng.randf() < fooled
	_off = rng.randf_range(-1.0, 1.0) * react


func tick(g: FootballMatch, dt: float) -> void:
	_mv = Vector2.ZERO
	_sprint = false
	_throw = {}
	_move = Player.Move.NONE
	_away = false
	_catch = FC.CATCH_NONE
	_shed = false
	_strafe = false
	_on_ball = FC.PLAY_NONE
	_tackle = FC.TACKLE_NONE
	_flicked = Vector2.ZERO
	_pocket = Vector2.ZERO
	_dt = dt
	var m := g as DrillMatch
	if m != null and m.kicking != null and not idle:
		_line_up_kick(m)
	if idle or m == null or m.state != FootballMatch.State.LIVE or m.me == null:
		return
	_tap_t -= dt
	match m.drill.id:
		"oklahoma":
			if m.drill.on_defense():
				_get_him(m, m.rb)
			elif m.phase == FootballMatch.Phase.CARRIER:
				_carrier(m, dt)
		"pass_protection":
			if m.drill.on_defense():
				_rush_passer(m)
			else:
				_stay_in_front(m)
		"pass_defense":
			_cover(m)
		"qb_passing":
			_pass(m)
		"pocket":
			_hang_in(m)
		"db_break":
			_read_him(m)
		"defending_seams":
			_read_seams(m)
		"pursuit":
			_run_him_down(m)
		"jump_ball":
			_go_up(m)


func _to(way: Vector3) -> void:
	_mv = Vector2(way.x, -way.z).limit_length(1.0)


## The same with a man at speed under it: the stick comes round to `way` over a
## moment, unless this one throws it straight there.
func _bend(way: Vector3) -> void:
	way = Steering.flat(way)
	if way.length() < 0.05:
		return
	if rounds and _way.length() > 0.5:
		way = _way.normalized().rotated(Vector3.UP, clampf(_way.signed_angle_to(way, Vector3.UP), -BRINGS_ROUND * _dt, BRINGS_ROUND * _dt))
	_way = way.normalized()
	_to(_way)


## Where somebody was `react` seconds ago.
func _saw(g: DrillMatch, p: Player) -> Vector3:
	_seen.append([g.time, p.position])
	while _seen.size() > 1 and float(_seen[1][0]) <= g.time - react:
		_seen.pop_front()
	return _seen[0][1]


func _get_him(g: DrillMatch, c: Player) -> void:
	var at := _saw(g, c) + c.vel * 0.25
	_to(Steering.flat(at - g.me.position).normalized())
	_sprint = FieldGeo.hdist(at, g.me.position) > 2.5
	if g.me.engaged_with != null:
		_tap()
	elif FieldGeo.hdist(c.position, g.me.position) < 1.5:
		_tackle = FC.TACKLE_CONSERVATIVE


## In the middle until it sees his head turn, and then to whoever he is looking
## at, a little ahead of him.
func _read_seams(g: DrillMatch) -> void:
	var d: DefendingSeamsDrill = g.drill
	var at := -1
	for l: Array in d.looks:
		if g.time >= float(l[0]) + react:
			at = l[1]
	if at < 0:
		return
	var r: Player = g.receivers[at]
	_sprint = true
	if g.ball.state == Ball.S.PASS and FieldGeo.hdist(g.me.position, g.ball.land_point) < 3.5 and CatchPlan.gets_to(g.me, g.ball) < 0.33:
		_on_ball = FC.PLAY_SWAT
		return
	var to := r.position + r.vel * 1.1
	if g.ball.state == Ball.S.PASS and at == d.target and g.ball.t > react:
		var cut := CatchResolver.cut_off(g.me, g.ball)
		to = cut["point"] if not cut.is_empty() else g.ball.land_point
	var way := Steering.flat(to - g.me.position)
	if way.length() > 0.4:
		_bend(way)


## To where he will be when it gets there, going by where it last saw him. A
## man running wide is going to turn up the field, so it stays in front of that.
func _run_him_down(g: DrillMatch) -> void:
	var c := g.ball.holder
	if c == null or (c == g.qb and g.phase != FootballMatch.Phase.CARRIER):
		return
	var at := _saw(g, c) + c.vel * react * 0.7
	var going := c.vel
	going.z = minf(going.z, -c.top_speed() * 0.45)
	var pace := g.me.top_speed() * 0.92
	var to := at
	for i in range(1, 40):
		var t := i * 0.08
		to = at + going * t
		if FieldGeo.hdist(to, g.me.position) <= pace * t:
			break
	_to(Steering.flat(to - g.me.position).normalized())
	_sprint = true
	if FieldGeo.hdist(c.position, g.me.position) < 1.6:
		_tackle = FC.TACKLE_CONSERVATIVE


## Under it, and up when it is time, a little out by how quick it is.
func _go_up(g: DrillMatch) -> void:
	var d: DogfightDrill = g.drill
	if g.time < react:
		return
	var way := Steering.flat(d.lands - g.me.position)
	_sprint = way.length() > 1.0
	_to(way * 2.0)
	if d.due(g) <= DogfightDrill.JUMP_LEAD + _off * 0.4:
		_catch = FC.CATCH_AGGRESSIVE


func _tap() -> void:
	if _tap_t <= 0.0:
		_tap_t = 0.12 + react * 0.8
		_shed = true


func _rush_passer(g: DrillMatch) -> void:
	var o: Player = g.off_by_role["LT"]
	var at := g.qb.position
	_sprint = true
	if g.me.engaged_with != null:
		_tap()
	elif g.me.position.z < o.position.z:
		at = o.position + Vector3(1.4 if g.me.position.x >= o.position.x else -1.4, 0.0, 0.4)
	_to(Steering.flat(at - g.me.position).normalized())


func _stay_in_front(g: DrillMatch) -> void:
	var d := _saw(g, g.def_by_role["DE1"])
	var at := d + Steering.flat(g.qb.position - d).normalized() * 1.0
	if g.me.engaged_with == null:
		at.z = maxf(at.z, g.los_z + 1.6)
	_to(Steering.flat(at - g.me.position) * 3.0)


func _cover(g: DrillMatch) -> void:
	var p: DrillBrains.Passer = g.input
	var r: Player = g.receivers[p.at]
	if g.pass_caught:
		_get_him(g, r)
		return
	var at := _saw(g, r) + r.vel * minf(react, 0.2)
	if g.ball.state == Ball.S.PASS:
		if g.ball.t < react:
			return
		if CatchPlan.gets_to(g.me, g.ball) < 0.33:
			_on_ball = FC.PLAY_INT if g.ball.checked.is_empty() and FieldGeo.hdist(g.me.position, r.position) > 1.0 else FC.PLAY_SWAT
			return
		# To where the ball can be got to, until the ring is in the green.
		var cut := CatchResolver.cut_off(g.me, g.ball)
		_sprint = true
		_to(Steering.flat((cut["point"] if not cut.is_empty() else g.ball.land_point) - g.me.position) * 2.0)
		return
	# Under him in a zone, over him in man, a yard to the inside either way.
	at += Vector3(-signf(r.position.x) * 0.6, 0.0, 1.0 if g.me.role == "MLB" else -0.8)
	if g.me.role != "MLB":
		# He keeps a cushion until the receiver has made his break.
		var rr := r.brain as RouteRunner
		if rr.idx < rr.points.size() - 1 or rr.points.size() == 1:
			at.z = minf(at.z - 1.6, g.los_z - 5.5)
	_sprint = true
	_to(Steering.flat(at - g.me.position) * 1.5)


## Finds the man whose defender has lost him, `react` seconds behind what is
## going on, and throws to him. With time nearly up it throws to whoever has
## the most room.
func _pass(g: DrillMatch) -> void:
	if g.phase != FootballMatch.Phase.QB:
		return
	var d: QbPassingDrill = g.drill
	var room := {}
	for i: int in [d.target, d.covered]:
		var r: Player = g.receivers[i]
		var near := INF
		for x: Player in g.defense:
			near = minf(near, FieldGeo.hdist(r.position, x.position))
		room[i] = near
	_seen.append([g.time, room])
	while _seen.size() > 1 and float(_seen[1][0]) <= g.time - react:
		_seen.pop_front()
	var saw: Dictionary = _seen[0][1]
	var best: int = d.target if float(saw[d.target]) >= float(saw[d.covered]) else d.covered
	# Until the breaks a gap is only the cushion they line up with, and a man
	# who stops needs longer to get back to where the ball will be.
	if d.broke_at() < 0.0 or g.time < d.broke_at() + maxf(react, 0.9 if d.route in d.STOPS else 0.35) or (float(saw[best]) < float(d.by_level(d.WINDOW)) and g.time < d.limit() - 0.25):
		return
	var style := int(PassRead.read(g, g.receivers[best])["best"])
	if rng.randf() < react * 0.7:
		style = rng.randi() % 3
	var put := int(PassRead.place(g, g.receivers[best])["best"])
	if rng.randf() < react * 0.7:
		put = rng.randi_range(-1, 1)
	_throw = {"index": best, "power": 0.7, "style": style, "height": put if always_put == 99 else always_put}


func _hang_in(g: DrillMatch) -> void:
	if g.phase != FootballMatch.Phase.QB:
		return
	var d: PocketDrill = g.drill
	var near: Player = null
	var nd := walk_at
	for x: Player in g.defense:
		if x.act != Player.Act.FREE or x.brain is DrillBrains.Buster or x.vel.length() < 1.0:
			continue
		var dist := FieldGeo.hdist(x.position, g.me.position)
		if dist < nd:
			nd = dist
			near = x
	if near != null:
		# Across his path, to the side there is more room.
		var way := near.vel.normalized() if near.vel.length() > 1.0 else Steering.flat(g.me.position - near.position).normalized()
		var side := Vector3(-way.z, 0.0, way.x)
		if side.dot(g.me.position - Vector3(0.0, 0.0, g.los_z + 6.0)) > 0.0:
			side = -side
		_pocket = Vector2(side.x, -side.z)
		if g.me.move_cd <= 0.0 and nd < dodge_at + _off:
			_flicked = _pocket
	if g.time >= maxf(d.open_at + 0.45, PocketDrill.HOLD) + react:
		_throw = {"index": d.open_man, "power": 0.7, "style": FC.BULLET}


func _read_him(g: DrillMatch) -> void:
	var d: DbBreakDrill = g.drill
	var to := d.target
	var from := d.look_at + react
	if react < 0.0 and g.time > 0.3:
		from = 0.0           # one who does not wait to be on the spot
	if _bites:
		for l: Array in d.looks:
			if int(l[1]) in [DbBreakDrill.Look.OFF, DbBreakDrill.Look.PUMP]:
				from = l[0] + react
				to = l[2]
				break
	if d.bit != "":
		# It has been had. It sees that once he turns, and goes back for the real one.
		if g.time >= d.look_at + react:
			to = d.target
	elif g.time < from:
		_mv = Vector2(0, 1)
		return
	var r: Player = g.receivers[to]
	_sprint = true
	if g.ball.state == Ball.S.PASS and FieldGeo.hdist(g.me.position, r.position) < 3.0 \
			and CatchPlan.gets_to(g.me, g.ball) < 0.33:
		# In the green of the ring over his head.
		_on_ball = FC.PLAY_SWAT
	else:
		# In front of him, where the ball has to come past.
		var front := r.position + Steering.flat(g.qb.position - r.position).normalized() * 1.0
		var way := Steering.flat(front - g.me.position)
		if way.length() > 0.4:
			if d.bit != "" or _bites:
				_bend(way)
			else:
				_to(way * 2.0)
