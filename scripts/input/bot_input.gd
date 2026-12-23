class_name BotInput
extends InputProvider
## A simple automatic player. It is not meant to be clever: it reads the
## field roughly the way a competent person would, so headless simulations
## produce football-like numbers and the game can demo itself.

const FLIPS := 0.5          # how many of its plays it runs the other way
const HANG := 0.5           # seconds in the air before a defender can run under it

var rng := RandomNumberGenerator.new()
var think := 0.0            # seconds to linger in menus (0 for headless runs)

var _mv := Vector2.ZERO
var _sprint := false
var _throw := {}
var _move := Player.Move.NONE
var _snap := false
var _away := false
var _decide_t := 0.0
var _move_t := 0.0
var _scramble := 0.0        # 0 = in the pocket, otherwise the side to run to
var _catch: int = FC.CATCH_NONE
var _catch_called := false
var _press_at := -1.0           # seconds before the ball arrives that he will call the catch
var _line_called := false
var _option := false        # keep it at the handoff, or pitch it now
var _read := false          # it has made its read on this play


func reset() -> void:
	_scramble = 0.0
	_decide_t = 0.0
	_move_t = 0.0
	_catch_called = false
	_press_at = -1.0
	_line_called = false
	_option = false
	_read = false


func tick(g: FootballMatch, dt: float) -> void:
	_mv = Vector2.ZERO
	_sprint = false
	_throw = {}
	_move = Player.Move.NONE
	_snap = false
	_away = false
	_catch = FC.CATCH_NONE
	match g.state:
		FootballMatch.State.PRE_SNAP:
			_snap = g.input == self and g.state_t > 0.7 + think
		FootballMatch.State.LIVE:
			if g.phase == FootballMatch.Phase.AIR and g.input == self:
				_call_catch(g)
			if g.phase == FootballMatch.Phase.OPTION and g.input == self:
				_read_option(g)
				return
			if g.user == null or g.ball_provider() != self:
				return
			if g.phase == FootballMatch.Phase.QB and g.kept:
				_keeper(g)
			elif g.phase == FootballMatch.Phase.QB:
				_qb(g, dt)
			elif g.phase == FootballMatch.Phase.CARRIER:
				_carrier(g, dt)


func move_vector() -> Vector2:
	return _mv

func sprint_held() -> bool:
	return _sprint

func snap_pressed() -> bool:
	return _snap

func confirm_pressed() -> bool:
	return true

func keep_called() -> bool:
	return _option

func pitch_pressed() -> bool:
	return _option

func throw_request(_g: FootballMatch) -> Dictionary:
	return _throw

func throw_away_pressed() -> bool:
	return _away

func carrier_move() -> int:
	return _move

func catch_pressed() -> int:
	return _catch

## Somebody split out is running something short, to throw to against a blitz.
func _has_outlet(g: FootballMatch) -> bool:
	for role: String in RouteLibrary.RECEIVERS:
		var a: Dictionary = g.play.assign[role]
		if a["type"] == "route" and not RouteLibrary.is_attached(role, g.play.positions):
			var pts: Array = a["points"]
			if (pts[pts.size() - 1] as Vector2).y < 7.0:
				return true
	return false


## Once, after a look at the front: keep people in against a crowd when there is
## nobody to throw to quickly, or slide to the side with more of them. He goes by where they stand, not what they do.
func line_call(g: FootballMatch) -> Dictionary:
	if _line_called or g.state_t < 0.4 or not g.can_call():
		return {}
	_line_called = true
	var up := 0
	var lean := 0
	for d: Player in g.defense:
		var x := d.position.x - g.ball_x
		if g.los_z - d.position.z > PassProtection.SHOWN_DEPTH or absf(x) > 6.5:
			continue
		up += 1
		if absf(x) > 0.5:
			lean += int(signf(x))
	if up >= 6 and not _has_outlet(g):
		return {"kind": "protection", "id": "stay"}
	if absi(lean) >= 2 and g.protection.roll == 0.0:
		return {"kind": "protection", "id": "slide_left" if lean < 0 else "slide_right"}
	return {}


func pick_play(g: FootballMatch) -> PlayData:
	if g.state_t < think:
		return null
	var p: PlayData = null
	if g.rules != null:
		p = PlayCaller.pick_offense(g.cpu_plays, g.specials, g.drive, g.rules, rng)
	else:
		p = g.plays[rng.randi() % g.plays.size()]
	return p.mirrored() if not p.is_kick() and rng.randf() < FLIPS else p


func pick_defense(g: FootballMatch) -> DefPlayData:
	if g.state_t < think:
		return null
	return PlayCaller.pick_defense(g.def_plays, g.def_team.scheme, g.drive, rng)


## With the ball in the back's stomach: looks at the man he is reading, and at
## the last moment decides. He gets it wrong now and then, less often the more
## aware he is.
func _read_option(g: FootballMatch) -> void:
	if _read or g.ride_at < 0.0 or g.time < g.ride_at + FootballMatch.RIDE - 0.08:
		return
	_read = true
	var kind: String = g.play.option["kind"]
	var man := g.reader
	var wrong := rng.randf() < (99 - g.qb.data.awareness) * 0.006
	var at_back := false        # the man being read has gone for the back
	if man != null:
		var b := man.brain as DefenderBrain
		if b != null and b.option_key and man != g.chaser:
			at_back = not b.plays_qb and g.time > b.shows_at
		elif b != null and b.kind == DefenderBrain.Kind.RUSH:
			at_back = man.vel.dot(Steering.flat(g.runner.position - man.position).normalized()) > 1.6
		else:
			at_back = man.vel.z > 1.2 or g.los_z - man.position.z < 3.2
	if wrong:
		at_back = not at_back
	if g.play.can_throw() and at_back:
		var pick := _open_man(g, 3.1)
		if pick >= 0:
			_throw = {"index": pick, "power": 1.0}
			return
	_option = kind != "rpo" and at_back


## The most open man he could throw to right now, or -1.
func _open_man(g: FootballMatch, need: float) -> int:
	var best := -1
	var most := need
	for i in g.receivers.size():
		var r: Player = g.receivers[i]
		if r == null or r.act != Player.Act.FREE:
			continue
		var sol := g.solve_pass(r, FC.BULLET)
		var pt: Vector3 = sol["point"]
		if absf(pt.x) > FC.HALF_WIDTH - 1.0 or pt.z < -(FC.GOAL_Z + FC.END_DEPTH) + 1.0 or g.los_z - pt.z > 14.0:
			continue
		var open := _openness(g, g.qb.position, pt, sol["time"])
		if open > most:
			most = open
			best = i
	return best


## An RPO he has kept: round the end, throwing if somebody comes open.
func _keeper(g: FootballMatch) -> void:
	_follow_path(g, g.qb)
	if rng.randf() < 0.15:
		var pick := _open_man(g, 3.2)
		if pick >= 0:
			_throw = {"index": pick, "power": 1.0}


## Along the path a run was drawn up on, until he is through the hole.
func _follow_path(g: FootballMatch, c: Player) -> bool:
	var pb := c.brain as PathBrain
	if pb == null or not g.play.guided:
		return false
	while pb.idx < pb.points.size() and FieldGeo.hdist(pb.points[pb.idx], c.position) < 0.9:
		pb.idx += 1
	while pb.idx < pb.points.size() - 1 and pb.points[pb.idx].z > c.position.z + 0.5:
		pb.idx += 1             # already past it
	if pb.idx >= pb.points.size() - 1:
		return false
	var to := Steering.flat(pb.points[pb.idx] - c.position).normalized()
	_mv = Vector2(to.x, -to.z)
	_sprint = not _wait_for_it(g, c)
	if not _sprint:
		_mv *= 0.75
	return true


## Somebody is still on his way round to lead through the hole or open it.
func _wait_for_it(g: FootballMatch, c: Player) -> bool:
	if c.position.z < g.los_z + 0.8:
		return false
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b != null and b.job.get("block", "") in ["pull", "kick", "trap", "lead"] and not b.path.is_empty() and o.engaged_with == null:
			if absf(o.position.x - g.ball_x - g.run_aim_x) < 5.0:
				return true
	return false


func _qb(g: FootballMatch, dt: float) -> void:
	var qb := g.qb
	var t := g.time
	var nearest: Player = null
	var nd := 99.0
	for d: Player in g.defense:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		var dist := FieldGeo.hdist(d.position, qb.position)
		if dist < nd:
			nd = dist
			nearest = d
	var pressure := nd < 3.2

	if _scramble != 0.0:
		_mv = Vector2(_scramble * 0.55, 1.0).normalized()
		_sprint = true
	if t < 1.3 and not pressure:
		return
	_decide_t -= dt
	if _decide_t > 0.0:
		return
	_decide_t = 0.12

	var need := 2.8
	if pressure or t > 3.2 or _scramble != 0.0:
		need = 2.6
	var best := -1
	var best_score := -INF
	var best_depth := 0.0
	for i in g.receivers.size():
		var r: Player = g.receivers[i]
		if r == null or r.act != Player.Act.FREE:
			continue
		if r.brain is ChipRelease:
			continue        # still blocking
		var rr := r.brain as RouteRunner
		if rr != null and rr.idx < mini(1, rr.points.size()) and t < 2.0:
			continue        # has not made his break yet
		var sol := g.solve_pass(r, FC.BULLET)
		var pt: Vector3 = sol["point"]
		var ft: float = sol["time"]
		if absf(pt.x) > FC.HALF_WIDTH - 1.0 or pt.z < -(FC.GOAL_Z + FC.END_DEPTH) + 1.0:
			continue        # would be thrown out of bounds
		var open := _openness(g, qb.position, pt, ft)
		var depth := g.los_z - pt.z
		var score := open + depth * 0.07
		var wanted := need
		if depth < 5.0 and t < 2.3 and not pressure:
			wanted += 2.0       # look downfield before taking the check-down
		if open > wanted and score > best_score:
			best_score = score
			best = i
			best_depth = depth
	if best >= 0:
		var power := 1.0
		if best_depth > 24.0:
			power = 0.2
		elif best_depth > 13.0:
			power = 0.6
		_throw = {"index": best, "power": power}
		return

	if _scramble == 0.0 and (t > 4.2 or (pressure and t > 1.6)):
		if rng.randf() < 0.45:
			_away = true
		else:
			var side := 1.0
			if nearest != null:
				side = signf(qb.position.x - nearest.position.x)
			if side == 0.0:
				side = 1.0
			_scramble = side
	elif _scramble != 0.0 and t > 6.0:
		_away = true


## Just before the ball gets there, tells the receiver how to go for it: up
## for a deep ball in a crowd, down with it if that is enough for the first
## down, in stride when there is room to run.
func _call_catch(g: FootballMatch) -> void:
	var ball := g.ball
	if _catch_called or ball.state != Ball.S.PASS or ball.target == null:
		return
	var recv := ball.target
	if _press_at < 0.0:
		# He means to call it in the middle of the window. How near he gets
		# is down to the receiver's feel for the ball.
		var feel := clampf((recv.data.awareness - 50) / 49.0, 0.0, 1.0)
		var off := (g.rng.randf() + g.rng.randf() - 1.0) * lerpf(0.3, 0.1, feel)
		_press_at = clampf((CatchPlan.PERFECT_FROM + CatchPlan.PERFECT_TO) * 0.5 + off, 0.03, 0.8)
	var left := recv.grab.eta if recv.grab.ball == ball and recv.grab.eta < 50.0 else ball.time_left()
	if left > _press_at:
		return
	_catch_called = true
	_press_at = -1.0
	var spot := ball.land_point
	var near := 99.0
	for d: Player in g.defense:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		near = minf(near, FieldGeo.hdist(d.position + d.vel * ball.time_left() * 0.5, spot))
	var gain := g.los_z - spot.z
	if near < 1.6:
		if gain > 15.0:
			_catch = FC.CATCH_AGGRESSIVE
		elif spot.z <= -FC.GOAL_Z or (not g.drive.goal_to_go() and gain >= g.drive.to_go() + 0.5):
			_catch = FC.CATCH_POSSESSION
	elif near > 3.5:
		_catch = FC.CATCH_RAC


## Yards of separation the receiver should have when the ball arrives,
## reduced if a defender is sitting in the throwing lane.
func _openness(g: FootballMatch, from: Vector3, pt: Vector3, ft: float) -> float:
	var open := 99.0
	var lane := Steering.flat(pt - from)
	var lane_len := lane.length()
	var lane_dir := lane / maxf(lane_len, 0.01)
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN or d.engaged_with != null:
			continue
		var dp := d.position + d.vel * ft * 0.5
		# On a ball that hangs he has time to see it and run to where it is
		# coming down, so a man who looks far away may not be.
		var gains := maxf(ft - HANG, 0.0) * d.top_speed() * 0.8
		open = minf(open, FieldGeo.hdist(dp, pt) - gains)
		var rel := Steering.flat(d.position - from)
		var along := rel.dot(lane_dir)
		if along > 3.0 and along < lane_len - 1.0:
			# He will step in front of it: allow for the ground he can make
			# up once he has seen it, before the ball is past him.
			var sees := maxf(ft * along / lane_len - 0.2, 0.0)
			var off := (rel - lane_dir * along).length()
			off -= minf(0.5 * d.accel_rate() * sees * sees, d.top_speed() * sees)
			open = minf(open, off * 1.6)
	return open


func _carrier(g: FootballMatch, dt: float) -> void:
	var c := g.user
	var steer := Vector2(0, 1)
	var nearest: Player = null
	var nd := 99.0
	for d: Player in g.defense:
		if d.act != Player.Act.FREE:
			continue
		var blocked := d.engaged_with != null
		var rel := d.position - c.position
		var dist := Vector2(rel.x, rel.z).length()
		if rel.z < 1.5 and dist < 9.0:
			var side := signf(-rel.x)
			if side == 0.0:
				side = 1.0
			var weight := 1.0 if absf(rel.x) < 5.0 else 0.3
			if blocked:
				weight *= 0.6 if dist < 3.5 else 0.0    # just avoid brushing past him
			steer.x += side * weight * 1.6 / maxf(dist, 1.0)
		if blocked:
			continue
		if dist < nd:
			nd = dist
			nearest = d
	if c.position.x > FC.HALF_WIDTH - 3.5:
		steer.x -= 0.7
	elif c.position.x < -FC.HALF_WIDTH + 3.5:
		steer.x += 0.7
	steer.x = clampf(steer.x, -1.2, 1.2)
	if g.can_pitch() and not _option:
		# He makes the end commit to him, then gets rid of it.
		var man: Player = g.off_by_role[g.play.option["pitch"]]
		var open := 99.0
		for d: Player in g.defense:
			if d.act == Player.Act.FREE and d.engaged_with == null:
				open = minf(open, FieldGeo.hdist(d.position, man.position))
		_option = nearest != null and nd < 2.5 and nearest.position.z < c.position.z + 1.0 and open > nd + 0.3
	if not (nd > 1.8 and _follow_path(g, c)):
		_mv = steer.normalized()
		_sprint = true

	_move_t -= dt
	if nearest != null and nd < 2.0 and _move_t <= 0.0 and c.move_cd <= 0.0:
		_move_t = 0.35
		var r := rng.randf()
		if r < 0.25:
			_move = Player.Move.JUKE_L if nearest.position.x > c.position.x else Player.Move.JUKE_R
		elif r < 0.35:
			_move = Player.Move.SPIN
		elif r < 0.45:
			_move = Player.Move.TRUCK
