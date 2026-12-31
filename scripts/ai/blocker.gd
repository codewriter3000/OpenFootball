class_name Blocker
extends Brain
## Moves a blocker to his man and keeps him between that man and whoever he
## is protecting. Engaging, the push contest and shedding live in BlockSystem.

static var COMBO_TIME := 0.7  # seconds a combo stays on the lineman before one of them climbs
static var RPO_DOWNFIELD := 3.0
## Play action: the line comes off the ball as it would to block the run
## being faked, for this long at most, before it sets to pass block. Each
## lineman takes his step this far along the line, the way the run would go,
## and this far across it.
static var SELL_TIME := 0.35
static var SELL_ALONG := 0.6
static var SELL_FIRE := 0.5
## A run blocker with his hands on a man cannot run round him to stay between
## him and the ball: he works his feet round, this many yards a second in an
## even match, and more or less for each point his feet and his blocking are
## better than the defender's quickness and his hands. So the side of a block
## a defender has won, or lined up on, stays his until the blocker has earned
## it back.
static var HOLD_AT := 0.86   # how far from his man's middle a blocker keeps his own
static var WORK_ROUND := 1.6
static var WORK_STEP := 0.02
static var WORK_LEAST := 0.5
static var WORK_MOST := 3.0
static var HOLE_BEHIND := 3.0  # before the ball is handed off he shields the hole from this far behind the line
static var CLIMB_SLOW := 0.3  # seconds a man coming off a double team is still getting clear of it,
static var CLIMB_PACE := 0.5  # at this share of his speed

enum Mode { PASS, RUN, STALK, CHIP }

var mode: int = Mode.PASS
var set_point := Vector3.ZERO
var search_t := 0.0
## Set by RunScheme for a block drawn up in a play (a RunBlocks job).
var job := {}
var toward := 0.0               # the way the block goes, -1 left or 1 right
var path: Array[Vector3] = []       # the way round to his man
var hold_until := 0.0        # he sets back before this
var seal := 0.0              # the side of his man he wants to be on
var low := false             # he goes at his legs
var joins := false           # he helps with a man a teammate already has
var on_t := 0.0              # how long he has been on his man
var last_man: Player = null
var pulling := false         # boot: the guard who gets out in front of the quarterback
var sell_until := 0.0        # play action: he fires out as if to run block before this
var sell_way := 0.0          # and this is the way the run he is selling would go, -1 left or 1 right
var slow_until := -1.0       # he is still getting clear of a double team before this


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	if g.time < sell_until:
		# The run fake: off the ball with the run step, into whoever is in
		# front of him, before he sets.
		if p.engaged_with != null:
			on_t += dt
			last_man = p.engaged_with
		var out := p.start_pos + Vector3(sell_way * SELL_ALONG, 0.0, -SELL_FIRE)
		p.want_vel = Steering.arrive(p.position, out, p.top_speed(), 8.0)
		p.face_dir = Vector3(0, 0, -1)
		return
	if p.engaged_with != null:
		on_t += dt
		last_man = p.engaged_with
		if _moves_on(p, g):
			p.release_block()
			p.block_target = null
			p.block_cd = 0.15
			search_t = 0.0
			joins = false
			slow_until = g.time + CLIMB_SLOW
		else:
			_hold(p, g, dt)
			return
	else:
		on_t = 0.0

	if not job.is_empty() and _on_the_way(p, g):
		_stay_behind_the_line(p, g)
		return

	var run_ctx := mode != Mode.PASS or (g.phase == FootballMatch.Phase.CARRIER and g.carrier != g.qb)
	var tgt := p.block_target
	if tgt != null and (tgt.act == Player.Act.DOWN or (tgt.engaged_with != null and tgt.engaged_with != p and not (joins and tgt.helper == null))):
		p.block_target = null
		tgt = null

	if run_ctx:
		if tgt == null:
			search_t -= dt
			if search_t <= 0.0:
				search_t = 0.25
				p.block_target = _find(p, g)
				tgt = p.block_target
		if tgt != null:
			var aim := tgt.position + tgt.vel * 0.2
			if seal != 0.0 or not job.is_empty() and job["block"] in ["reach", "scoop"]:
				aim.x += (seal if seal != 0.0 else toward) * 0.5
			p.want_vel = Steering.flat(aim - p.position).normalized() * p.top_speed() * (CLIMB_PACE if g.time < slow_until else 1.0)
			p.face_dir = Vector3.ZERO
		else:
			# Nobody to hit: lead the way upfield.
			var lead := Vector3(g.run_aim_x, 0.0, p.position.z - 4.0)
			if g.carrier != null:
				lead = g.carrier.position + Vector3(0, 0, -5.0)
			p.want_vel = Steering.arrive(p.position, lead, p.top_speed() * 0.7)
			p.face_dir = Vector3.ZERO
		_stay_behind_the_line(p, g)
		return

	# Pass protection. PassProtection hands out the rushers.
	var qb_pos := g.qb.position
	if pulling and tgt != null and absf(tgt.position.x - p.position.x) > 2.0:
		# Down the line behind his teammates before he turns on his man.
		var lane := Vector3(tgt.position.x, 0.0, maxf(tgt.position.z, g.los_z + 2.2))
		p.want_vel = Steering.flat(lane - p.position).normalized() * p.top_speed()
		p.face_dir = Vector3.ZERO
		return
	if tgt != null:
		var to_qb := Steering.flat(qb_pos - tgt.position)
		var aim := tgt.position + to_qb.normalized() * 1.0
		aim.z = maxf(aim.z, g.los_z + 0.3)
		p.want_vel = Steering.arrive(p.position, aim, p.top_speed() * 0.8, 6.0)
		p.face_dir = Steering.flat(tgt.position - p.position)
	else:
		p.want_vel = Steering.arrive(p.position, set_point, p.top_speed() * 0.5)
		p.face_dir = Vector3(0, 0, -1)


## The part of a drawn-up block before he looks for contact: setting back, or
## following his path. False once that is over.
func _on_the_way(p: Player, g: FootballMatch) -> bool:
	if g.time < hold_until:
		var d := p.block_target
		if job["block"] == "draw" and d != null and d.act == Player.Act.FREE and d.position.z > g.los_z - 1.5:
			# Just as he would on a pass: between him and the quarterback.
			var at := d.position + Steering.flat(g.qb.position - d.position).normalized()
			p.want_vel = Steering.arrive(p.position, at, p.top_speed() * 0.8, 6.0)
			p.face_dir = Steering.flat(d.position - p.position)
			return true
		p.want_vel = Steering.arrive(p.position, set_point, p.top_speed() * 0.6)
		p.face_dir = Vector3(0, 0, -1)
		return true
	if path.is_empty():
		return false
	# He starts his turn before he gets to the corner.
	if FieldGeo.hdist(p.position, path[0]) < (1.1 if path.size() > 1 and p.vel.length() > 3.0 else 0.75):
		path.pop_front()
		if path.is_empty():
			return false
	# Somebody has come through in front of him: that is his man now.
	for d: Player in g.defense:
		if d.act == Player.Act.FREE and d.engaged_with == null and not _hands_off(d, g) and d.position.z > g.los_z - 0.8:
			if FieldGeo.hdist(d.position, p.position) < 1.5 and path.size() < 3 and not _taken(p, d, g):
				path.clear()
				p.block_target = d
				return false
	p.want_vel = Steering.flat(path[0] - p.position).normalized() * p.top_speed()
	p.face_dir = Vector3.ZERO
	return true


## True when he is done with the man he is on: a combo has him under control
## and a linebacker is next, or the runner is past and he is to climb.
func _moves_on(p: Player, g: FootballMatch) -> bool:
	if job.is_empty():
		return false
	var d := p.engaged_with
	if job["block"] == "combo" and joins:
		return on_t > COMBO_TIME and (d.helper != null or d.engaged_with != p)
	if job["then"] == "climb" and g.carrier != null:
		return on_t > 0.5 and g.carrier.position.z < d.position.z - 1.0
	return false


## The man an option play is reading is not to be touched until it is settled
## who has the ball, nor wasted a block on while he is still being fooled.
static func _hands_off(d: Player, g: FootballMatch) -> bool:
	if d != g.reader:
		return false
	return g.option_open() or (d.brain is DefenderBrain and (d.brain as DefenderBrain).fooled(d, g))


## On an RPO nobody may be far downfield while it could still be thrown.
func _stay_behind_the_line(p: Player, g: FootballMatch) -> void:
	if g.play.kind != "rpo" or p.role not in FC.OL_ROLES or g.phase == FootballMatch.Phase.CARRIER:
		return
	if p.position.z < g.los_z - RPO_DOWNFIELD + 0.6:
		p.want_vel.z = maxf(p.want_vel.z, 0.0)


## How fast a run blocker can work round the man he has hold of, in yards a
## second.
static func work_round(p: Player, d: Player) -> float:
	var feet := (p.data.footwork if p.role in FC.OL_ROLES else p.data.agility) * 0.5 + p.data.run_block * 0.5
	var his := (d.data.agility + d.data.block_shed) * 0.5
	return clampf(WORK_ROUND + (feet - his) * WORK_STEP, WORK_LEAST, WORK_MOST)


func _hold(p: Player, g: FootballMatch, dt: float) -> void:
	var d := p.engaged_with
	var anchor := g.protect_point()
	if d.eng_run and g.carrier == null and mode != Mode.PASS:
		# Nobody has the ball yet: it is the hole he is keeping his man out of.
		anchor = Vector3(g.ball_x + g.run_aim_x, 0.0, g.los_z + HOLE_BEHIND)
	var dirp := Steering.flat(anchor - d.position)
	if dirp.length() < 0.01:
		dirp = Vector3(0, 0, 1)
	var from := Steering.flat(p.position - d.position)
	if d.eng_run and d.engaged_with == p and from.length() > 0.2:
		# Round him by as much as his feet can manage, and no more.
		var most := work_round(p, d) / HOLD_AT * dt
		dirp = from.rotated(Vector3.UP, clampf(from.signed_angle_to(dirp, Vector3.UP), -most, most))
	var hold := d.position + dirp.normalized() * HOLD_AT
	if d.engaged_with != p:
		# The second man on him: shoulder to shoulder with the first, wherever
		# the first has got to.
		var first := Steering.flat(d.engaged_with.position - d.position) if d.engaged_with != null else Vector3.ZERO
		if d.eng_run and first.length() > 0.2:
			dirp = first
		var beside := Vector3(-dirp.z, 0.0, dirp.x).normalized()
		if beside.dot(p.position - d.position) < 0.0:
			beside = -beside
		hold = d.position + dirp.normalized() * 0.55 + beside * 0.8
	p.want_vel = ((hold - p.position) * 10.0).limit_length(p.top_speed())
	p.face_dir = Steering.flat(d.position - p.position)


func _find(p: Player, g: FootballMatch) -> Player:
	var best: Player = null
	var then: String = job.get("then", "look")
	if then == "stay" and last_man != null and last_man.act == Player.Act.FREE and last_man.engaged_with == null:
		return last_man
	var best_score := 9.0
	if mode == Mode.STALK:
		best_score = 14.0
	var anchor := g.protect_point()
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN or d.engaged_with != null:
			continue
		if _taken(p, d, g) or _hands_off(d, g):
			continue
		if job.get("block", "") == "stalk" and d.role in FC.DL_ROLES:
			continue            # his man is the one covering him
		var score := FieldGeo.hdist(d.position, p.position)
		# Prefer defenders who are actually a threat to the ball.
		score += FieldGeo.hdist(d.position, anchor) * 0.15
		if d.role in FC.DL_ROLES and (then == "climb" or job.get("block", "") in ["combo", "climb", "leave"]):
			score += 5.0
		if score < best_score:
			best_score = score
			best = d
	return best


func _taken(p: Player, d: Player, g: FootballMatch) -> bool:
	for o: Player in g.offense:
		if o != p and o.block_target == d and o.engaged_with == null and o.act == Player.Act.FREE and o.block_cd <= 0.0:
			if FieldGeo.hdist(o.position, d.position) < FieldGeo.hdist(p.position, d.position):
				return true
	return false
