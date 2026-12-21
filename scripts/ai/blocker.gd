class_name Blocker
extends Brain
## Moves a blocker to his man and keeps him between that man and whoever he
## is protecting. Engaging, the push contest and shedding live in BlockSystem.

enum Mode { PASS, RUN, STALK, CHIP }

var mode: int = Mode.PASS
var set_point := Vector3.ZERO
var search_t := 0.0
var pulling := false         # boot: the guard who gets out in front of the quarterback


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	if p.engaged_with != null:
		_hold(p, g)
		return

	var run_ctx := mode != Mode.PASS or (g.phase == FootballMatch.Phase.CARRIER and g.carrier != g.qb)
	var tgt := p.block_target
	if tgt != null and (tgt.act == Player.Act.DOWN or (tgt.engaged_with != null and tgt.engaged_with != p)):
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
			p.want_vel = Steering.flat(aim - p.position).normalized() * p.top_speed()
			p.face_dir = Vector3.ZERO
		else:
			# Nobody to hit: lead the way upfield.
			var lead := Vector3(g.run_aim_x, 0.0, p.position.z - 4.0)
			if g.carrier != null:
				lead = g.carrier.position + Vector3(0, 0, -5.0)
			p.want_vel = Steering.arrive(p.position, lead, p.top_speed() * 0.7)
			p.face_dir = Vector3.ZERO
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


func _hold(p: Player, g: FootballMatch) -> void:
	var d := p.engaged_with
	var anchor := g.protect_point()
	var dirp := Steering.flat(anchor - d.position)
	if dirp.length() < 0.01:
		dirp = Vector3(0, 0, 1)
	var hold := d.position + dirp.normalized() * 0.86
	p.want_vel = ((hold - p.position) * 10.0).limit_length(p.top_speed())
	p.face_dir = Steering.flat(d.position - p.position)


func _find(p: Player, g: FootballMatch) -> Player:
	var best: Player = null
	var best_score := 9.0
	if mode == Mode.STALK:
		best_score = 14.0
	var anchor := g.protect_point()
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN or d.engaged_with != null:
			continue
		if _taken(p, d, g):
			continue
		var score := FieldGeo.hdist(d.position, p.position)
		# Prefer defenders who are actually a threat to the ball.
		score += FieldGeo.hdist(d.position, anchor) * 0.15
		if score < best_score:
			best_score = score
			best = d
	return best


func _taken(p: Player, d: Player, g: FootballMatch) -> bool:
	for o: Player in g.offense:
		if o != p and o.block_target == d and o.engaged_with == null:
			if FieldGeo.hdist(o.position, d.position) < FieldGeo.hdist(p.position, d.position):
				return true
	return false
