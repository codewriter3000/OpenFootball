class_name PathBrain
extends Brain
## Follows a fixed list of points. Used for the scripted part of the
## backfield: the QB stepping to the mesh point and the back's path to the
## exchange. The user takes over the ball carrier once he has the ball.

var points: Array[Vector3] = []
var idx := 0
var speed_frac := 1.0
var keep_going := false
var face := Vector3.ZERO
var last_dir := Vector3(0, 0, -1)


func tick(p: Player, _g: FootballMatch, _dt: float) -> void:
	p.face_dir = face
	while idx < points.size() and FieldGeo.hdist(points[idx], p.position) < 0.6:
		idx += 1
	if idx < points.size():
		var to := Steering.flat(points[idx] - p.position)
		last_dir = to.normalized()
		p.want_vel = last_dir * p.top_speed() * speed_frac
	elif keep_going:
		p.want_vel = last_dir * p.top_speed() * speed_frac
	else:
		p.want_vel = Vector3.ZERO
