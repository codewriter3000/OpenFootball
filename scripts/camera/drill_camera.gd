class_name DrillCamera
extends GameCamera
## The game's camera, told by the drill where to look from. It looks the way
## it does in a game, so that the stick means the same in both, unless the
## drill turns it to face something and there is nobody to run about.

var turn := 0.0


func _process(dt: float) -> void:
	var g := game as DrillMatch
	if g == null or g.ball == null:
		return
	if g.state == FootballMatch.State.POST_PLAY or g.state == FootballMatch.State.GAME_OVER:
		return             # hold the picture the rep ended on
	var v := g.drill.view(g)
	if g.state == FootballMatch.State.PRE_SNAP and g.state_t < 0.05:
		_first = true      # the men have been put back: cut, do not glide
	var w := 1.0 if _first else 1.0 - exp(-4.0 * dt)
	_first = false
	focus = focus.lerp(v["focus"], w)
	back = lerpf(back, v["back"], w)
	height = lerpf(height, v["height"], w)
	ahead = lerpf(ahead, v["ahead"], w)
	turn = lerp_angle(turn, float(v.get("turn", 0.0)), w)
	var round := Basis(Vector3.UP, -turn)
	position = focus + round * Vector3(0.0, height, back)
	look_at(focus + round * Vector3(0.0, 1.0, ahead), Vector3.UP)
