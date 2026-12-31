class_name ChipRelease
extends Blocker
## Bump and release: a back who helps in pass protection for a moment, then
## slips out on his route. He goes early if the ball is thrown to him.

var route: RouteRunner
static var LEFT := 1.0       # seconds he blocks before he slips out

var left := LEFT             # seconds of blocking still to do


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	left -= dt
	var targeted := g.ball.state == Ball.S.PASS and g.ball.target == p
	if left > 0.0 and not targeted:
		super.tick(p, g, dt)
		return
	p.release_block()
	p.block_target = null
	p.brain = route
	route.tick(p, g, dt)


func predict(p: Player, t: float) -> Vector3:
	if t <= left:
		return p.position
	return route.predict(p, t - maxf(left, 0.0))
