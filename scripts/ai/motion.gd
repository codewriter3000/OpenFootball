class_name PreSnap
extends RefCounted
## Everybody who moves before the snap: a formation shifting over when the play
## is flipped at the line, a man in motion, and the defenders who go with him.
##
## Players are in their stance until something here sends them somewhere, and go
## back into it when they get there.

static var WAIT := 1.0           # seconds after lining up before the man goes
static var SETTLE := 0.2         # a man who has come to a stop has to be set this long
static var HERE := 0.3
static var HURRY := 0.95         # share of top speed the offense shifts at
static var SLIDE := 1.2          # yards a zone defense leans toward the motion

var game: FootballMatch
var going := {}                  # Player -> Array[Vector3], the points still ahead of him
var pace := {}                   # Player -> share of top speed
var man: Player = null           # the man in motion
var started := false             # he has gone
var on_mark := false             # a timed motion: he is at the spot this very tick
var stopped := false             # his motion is over and he is standing still
var set_t := 0.0                 # how long everybody has been still
var _follows := {}               # Player -> how he lines up over the man in motion


func _init(g: FootballMatch) -> void:
	game = g
	if g.play != null and not g.play.motion.is_empty():
		man = g.off_by_role[g.play.motion["role"]]


## Sends somebody somewhere, in world space.
func send(p: Player, points: Array[Vector3], speed: float) -> void:
	if points.is_empty():
		return
	if FieldGeo.hdist(p.position, points[points.size() - 1]) < 0.05 and points.size() == 1:
		return
	going[p] = points
	pace[p] = speed
	p.act = Player.Act.FREE


## The points on the way to `to`, going round the back of the linemen rather
## than through them.
func way_across(from: Vector3, to: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var a := from.x - game.ball_x
	var b := to.x - game.ball_x
	if absf(b - a) > 2.0 and (a * b < 0.0 or absf(a) < 5.0 or absf(b) < 5.0):
		var qb: Vector2 = game.play.positions["QB"]
		var deep := maxf(from.z, to.z) - game.los_z
		var lane := 3.3
		if deep > 3.5:
			lane = -qb.y + 1.7         # a back goes round behind the quarterback
			pts.append(Vector3(game.ball_x, 0.0, game.los_z + lane))
		else:
			var s := signf(b - a)
			for x: float in [-4.6 * s, 4.6 * s]:
				if (x - a) * s > 0.5 and (b - x) * s > 0.5:
					pts.append(Vector3(game.ball_x + x, 0.0, game.los_z + lane))
	pts.append(to)
	return pts


func busy() -> bool:
	return not going.is_empty()


## True when the ball may be snapped: everybody is set, or the man in motion has
## just reached the spot it is timed for.
func ready() -> bool:
	if man != null and not started:
		return false
	if man != null and not stopped:
		return on_mark
	for p: Player in going:
		if p.is_offense:
			return false
	return set_t >= SETTLE or man == null


func step(dt: float, wanted: bool, held: bool) -> void:
	on_mark = false
	var shifting := false
	for p: Player in going:
		if p.is_offense:
			shifting = true
	if man != null and not started and not shifting and (wanted or (game.state_t > WAIT and not held)):
		_start()
	for p: Player in _follows:
		_follow(p)
	for p: Player in going.keys():
		_walk(p, dt)
	set_t = 0.0 if _moving() else set_t + dt


func _moving() -> bool:
	for p: Player in going:
		if p.is_offense:
			return true
	return false


func _start() -> void:
	started = true
	set_t = 0.0
	var m := game.play.motion
	var pts: Array[Vector3] = []
	for v: Vector2 in m["path"]:
		pts.append(FieldGeo.play_to_world(v, game.ball_x, game.los_z))
	send(man, pts, Motions.PACE[m["kind"]])
	_answer()


## The defense's answer. Whoever has him man to man goes with him; a zone
## defense only leans over.
func _answer() -> void:
	var before := game.def_play.resolve(game.play)
	var over := game.play.copy()
	over.positions = game.play.at_snap()
	over.motion = {}
	var after := game.def_play.resolve(over)
	var way := (over.positions[man.role] as Vector2).x - (game.play.positions[man.role] as Vector2).x
	for role: String in game.def_play.assign:
		var d: Player = game.def_by_role[role]
		var job: Dictionary = game.def_play.assign[role]
		if d.role in FC.DL_ROLES or d == game.chaser and game.chaser_manual:
			continue
		if job["type"] == "man" and job["target"] == man.role:
			if man != game.rb or absf((over.positions[man.role] as Vector2).x) > Formations.ATTACHED_X:
				_follows[d] = job
			continue
		var to: Vector2 = after[role]
		if job["type"] == "zone" and absf(way) > 6.0 and role not in ["CB1", "CB2"]:
			to.x += signf(way) * SLIDE
		if to.distance_to(before[role]) > 0.4:
			var pts: Array[Vector3] = [_def_spot(to)]
			send(d, pts, 0.6)
	# The line-up they are walking to has its own run fits.
	game._fit_defense(after, over.positions)


func _def_spot(v: Vector2) -> Vector3:
	var wp := FieldGeo.clamp_to_field(Vector3(game.ball_x + v.x, 0.0, game.los_z - v.y), 1.5)
	wp.z = minf(wp.z, game.los_z - 0.8)
	return wp


## He mirrors the man in motion from his own side of the ball.
func _follow(d: Player) -> void:
	var align: Dictionary = game.def_play.align.get(d.role, {})
	var x := man.position.x - game.ball_x
	var depth := float(align.get("depth", maxf(game.los_z - d.position.z, 3.5)))
	if absf(x) < Motions.CLEAR_X:
		depth = maxf(depth, 5.5)          # behind the linebackers, not through them
	var pts: Array[Vector3] = [_def_spot(Vector2(x - signf(x) * float(align.get("shade", 0.5)), depth))]
	if FieldGeo.hdist(d.position, pts[0]) > HERE:
		send(d, pts, 0.85)


func _walk(p: Player, dt: float) -> void:
	var pts: Array = going[p]
	while pts.size() > 1 and FieldGeo.hdist(p.position, pts[0]) < 0.8:
		pts.pop_front()
	var to: Vector3 = pts[0]
	var gap := FieldGeo.hdist(p.position, to)
	var timed: bool = p == man and started and Motions.is_timed(game.play.motion["kind"])
	if pts.size() == 1 and gap < (0.6 if timed else HERE):
		if timed:
			# Snapped on this tick he keeps running; see `missed_mark`.
			on_mark = true
			going.erase(p)
			pace.erase(p)
			return
		arrive(p, to)
		return
	var top := p.top_speed() * float(pace[p])
	p.face_dir = Vector3.ZERO
	p.want_vel = Steering.flat(to - p.position).normalized() * top
	if pts.size() == 1 and not timed:
		p.want_vel = p.want_vel.limit_length(maxf(gap * 4.0, 1.2))
	p.integrate(dt)


## Called when the tick on which he was at his spot went by without a snap: he
## pulls up there and gets set.
func missed_mark() -> void:
	if on_mark:
		stopped = true
		on_mark = false
		var path: Array = game.play.motion["path"]
		arrive(man, FieldGeo.play_to_world(path[path.size() - 1], game.ball_x, game.los_z))


func arrive(p: Player, at: Vector3) -> void:
	going.erase(p)
	pace.erase(p)
	p.position = at
	p.start_pos = at
	p.vel = Vector3.ZERO
	p.want_vel = Vector3.ZERO
	p.heeded = Vector3.ZERO
	p.act = Player.Act.STANCE
	p.heading = 0.0 if p.is_offense else PI
	p.rotation.y = p.heading
	if p == man and started:
		stopped = true
