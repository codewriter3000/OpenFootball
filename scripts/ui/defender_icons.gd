class_name DefenderIcons
extends ReceiverIcons
## The receiver's catch buttons and closing ring, for the man defending the
## pass: with the ball in the air, the three ways a person's defender can play
## it are shown over him, and the ring closes as it gets to him. Pressing in
## the green is a better play on it (see CatchResolver.timed).

## As [receiver-button index, word, FC.PLAY_*].
const PLAYS := [[3, "PICK", FC.PLAY_INT], [0, "SWAT", FC.PLAY_SWAT], [1, "HIT", FC.PLAY_RECEIVER]]


## The man to show it over, or null.
func _defending() -> Player:
	if game == null or game.state != FootballMatch.State.LIVE or game.phase != FootballMatch.Phase.AIR or game.returning:
		return null
	if game.ball.state != Ball.S.PASS or game.chase_provider() == null or (game.viewer != null and game.chase_provider() != game.viewer):
		return null
	var d := game.chaser
	if d == null or d.act != Player.Act.FREE or d.engaged_with != null or d.home_role in FC.DL_ROLES or game.ball.checked.has(d):
		return null
	return d


func _draw() -> void:
	if camera == null:
		return
	var d := _defending()
	if d == null:
		return
	# Over his head; under his feet when the passer is a person too, whose
	# receiver has the same thing over his.
	var under := game.is_human(game.input) and game.viewer == null
	var world := d.global_position + Vector3(0, 0.0 if under else 2.9, 0)
	if camera.is_position_behind(world):
		return
	var p := camera.unproject_position(world) + Vector2(0, 44 if under else 0)
	var h := game.chase_provider() as HumanInput
	var style := h.style() if h != null else Glyphs.Style.KEYBOARD
	for n in PLAYS.size():
		var c: Array = PLAYS[n]
		var at := p + Vector2((n - 1) * 46.0, 0)
		var chosen: bool = d.ball_play == c[2]
		var alpha := 1.0 if chosen or d.ball_play == FC.PLAY_NONE else 0.35
		if chosen:
			draw_arc(at, 17.0, 0.0, TAU, 28, Color(1, 1, 1), 3.0, true)
		_button(c[0], at, 12.0, style, alpha)
		_word(c[1], at + Vector2(0, -22), 11, Color(1, 1, 1, alpha))
	_draw_ring(p, d.ball_timing, CatchPlan.gets_to(d, game.ball))
