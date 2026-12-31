class_name PitchBrain
extends Brain
## The pitch man on an option: he keeps outside the quarterback and a step or
## two behind him, so there is always somebody to pitch it to. If it is never
## pitched he finds somebody to block.

static var WIDE := 4.0
static var BEHIND := 2.0
static var TOO_LATE := 6.0   # yards past the line at which he gives up on it

var side := 1.0
var helper := Blocker.new()


func _init() -> void:
	helper.mode = Blocker.Mode.RUN


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	if g.pitch_to == p:
		# It is on its way: run on under it.
		p.want_vel = Vector3(side * 0.95, 0.0, -0.3).normalized() * p.top_speed()
		return
	var q := g.qb
	if g.carrier != null and (g.carrier != q or q.position.z < g.los_z - TOO_LATE):
		helper.tick(p, g, dt)
		return
	var spot := q.position + Vector3(side * WIDE, 0.0, BEHIND)
	# Room to work with near the sideline, and never in front of the ball.
	spot.x = clampf(spot.x, -FC.HALF_WIDTH + 1.5, FC.HALF_WIDTH - 1.5)
	p.want_vel = (q.vel + (spot - p.position) * 3.0)
	p.want_vel.y = 0.0
	p.want_vel = p.want_vel.limit_length(p.top_speed())


func predict(p: Player, t: float) -> Vector3:
	return p.position + p.vel * t
