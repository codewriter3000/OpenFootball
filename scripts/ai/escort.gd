class_name EscortBrain
extends Brain
## After a turnover: a teammate of the man with the ball. He gets between the
## runner and the nearest chaser, and leads the way when nobody is close.

func tick(p: Player, g: FootballMatch, _dt: float) -> void:
	p.face_dir = Vector3.ZERO
	var c := g.carrier
	if c == null:
		p.want_vel = Vector3.ZERO
		return
	var threat: Player = null
	var td := 14.0
	for o: Player in g.tacklers():
		if o.act != Player.Act.FREE:
			continue
		var d := FieldGeo.hdist(o.position, c.position)
		# Only worth it if this escort can get there first.
		if d < td and FieldGeo.hdist(p.position, o.position) < d + 6.0:
			td = d
			threat = o
	var aim := c.position + Vector3(signf(p.position.x - c.position.x + 0.01) * 2.5, 0.0, g.return_dir() * 5.0)
	if threat != null:
		aim = threat.position.lerp(c.position, 0.3)
	p.want_vel = Steering.arrive(p.position, FieldGeo.clamp_to_field(aim, 1.0), p.top_speed(), 5.0)
