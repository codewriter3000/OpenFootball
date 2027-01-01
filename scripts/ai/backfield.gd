class_name PathBrain
extends Brain
## Follows a fixed list of points. Used for the scripted part of the
## backfield: the QB stepping to the mesh point and the back's path to the
## exchange. The user takes over the ball carrier once he has the ball.

static var CRAWL := 2.6          # yards a second through the exchange

## The same three things a play sets for each man below, for every play at once.
static var SPEED_FRAC := 1.0     # times the pace the play gives him, up to flat out
static var WAIT := 0.0           # seconds added to his wait after the snap
static var GATE := 0             # how many points further along his path he waits for the ball

var points: Array[Vector3] = []
var idx := 0
var speed_frac := 1.0
var keep_going := false
var wait := 0.0                  # seconds after the snap before he starts
var gate := 0                    # he slows down here until he has the ball (0 = nowhere)
var then: Blocker = null         # what he does at the end of the path
var face := Vector3.ZERO
var last_dir := Vector3(0, 0, -1)


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = face
	if g.time < wait + WAIT:
		p.want_vel = Vector3.ZERO
		return
	while idx < points.size() and FieldGeo.hdist(points[idx], p.position) < 0.6:
		idx += 1
	if gate > 0 and idx < points.size() and idx >= maxi(gate + GATE, 1) and not p.has_ball and g.waiting_on_exchange():
		# He is at the quarterback and the ball is not in his hands yet.
		p.want_vel = Steering.flat(points[idx] - p.position).normalized() * CRAWL
		return
	if idx < points.size():
		var to := Steering.flat(points[idx] - p.position)
		last_dir = to.normalized()
		p.want_vel = last_dir * p.top_speed() * minf(speed_frac * SPEED_FRAC, 1.0)
	elif keep_going:
		p.want_vel = last_dir * p.top_speed() * minf(speed_frac * SPEED_FRAC, 1.0)
	elif then != null:
		if then.mode == Blocker.Mode.PASS:
			# His fake is over and it is a pass: he is one of the protection now.
			then.set_point = p.position
			p.face_dir = Vector3.ZERO
			p.brain = then
		then.tick(p, g, dt)
	else:
		p.want_vel = Vector3.ZERO
