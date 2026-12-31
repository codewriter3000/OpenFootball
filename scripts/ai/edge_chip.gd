class_name EdgeChip
extends ChipRelease
## The Tom call: a tight end or back knocks the edge rusher on his side off
## his path, then goes out on his route. It is a bump, not a block, so the
## tackle still has the man, and has him easier.

static var CONTACT := 1.35
static var GIVE_UP := 0.9        # seconds he will spend looking for him
static var SLOWED := 0.6         # seconds the rusher is out of stride

var way := 1.0                   # the side he chips on


func _init() -> void:
	mode = Blocker.Mode.CHIP
	left = GIVE_UP


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	left -= dt
	var targeted := g.ball.state == Ball.S.PASS and g.ball.target == p
	var man := PassProtection.edge(g, way)
	if man != null and left > 0.0 and not targeted:
		if FieldGeo.hdist(p.position, man.position) > CONTACT:
			p.want_vel = Steering.flat(man.position + man.vel * 0.1 - p.position).normalized() * p.top_speed()
			p.face_dir = Vector3.ZERO
			return
		man.chipped_t = SLOWED
		man.vel *= 0.3
		if man.engaged_with != null:
			man.shed_prog = maxf(0.0, man.shed_prog - 0.25)
		p.vel *= 0.6
		g._note("%s chips %s" % [p.role, man.role])
	p.block_target = null
	p.brain = route
	route.tick(p, g, dt)
