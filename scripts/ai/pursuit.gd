class_name PursuitBrain
extends Brain
## After a turnover: chase the man with the ball. Used by offensive players,
## who were never told how to tackle anybody.

var react := 0.35            # seconds before he realises what has happened
var seen := 0.0


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	seen += dt
	var c := g.carrier
	if c == null or seen < react:
		p.want_vel = p.vel * 0.5
		return
	var pt := Steering.intercept(p.position, p.top_speed(), c.position, c.vel, 2.2)
	var to := Steering.flat(pt - p.position)
	if to.length() < 0.05:
		to = Steering.flat(c.position - p.position)
	p.want_vel = to.normalized() * p.top_speed()
