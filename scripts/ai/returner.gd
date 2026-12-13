class_name ReturnerBrain
extends Brain
## A computer-controlled defender running an interception back: head for the
## far goal line and steer around whoever is coming.

func tick(p: Player, g: FootballMatch, _dt: float) -> void:
	p.face_dir = Vector3.ZERO
	var fwd := g.return_dir()
	var steer := Vector2(0.0, 1.0)
	for o: Player in g.tacklers():
		if o.act != Player.Act.FREE:
			continue
		var rel := o.position - p.position
		var ahead := rel.z * fwd
		var dist := Vector2(rel.x, rel.z).length()
		if ahead > -1.5 and dist < 9.0:
			var side := signf(-rel.x)
			if side == 0.0:
				side = 1.0
			steer.x += side * (1.0 if absf(rel.x) < 5.0 else 0.3) * 1.6 / maxf(dist, 1.0)
	if p.position.x > FC.HALF_WIDTH - 3.5:
		steer.x -= 0.7
	elif p.position.x < -FC.HALF_WIDTH + 3.5:
		steer.x += 0.7
	steer.x = clampf(steer.x, -1.2, 1.2)
	steer = steer.normalized()
	p.want_vel = Vector3(steer.x, 0.0, steer.y * fwd) * p.top_speed()
