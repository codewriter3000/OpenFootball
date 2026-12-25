class_name JumpPrompt
extends ReceiverIcons
## Over the head of a man under a ball that is anybody's: the button to go up
## with, and a ring that closes as the ball comes down. It is the ring a
## receiver has, and pressing in the green means the same.

const NORTH := 3             # where that button is in FC.BUTTON_ACTIONS


func _draw() -> void:
	var g := game as DrillMatch
	if g == null or camera == null or g.me == null or g.state != FootballMatch.State.LIVE or g.ball.state != Ball.S.PASS:
		return
	var d := g.drill as DogfightDrill
	if d == null:
		return
	var world := g.me.global_position + Vector3(0, 2.9, 0)
	if camera.is_position_behind(world):
		return
	var h := g.you as HumanInput
	var p := camera.unproject_position(world)
	_button(NORTH, p, 14.0, h.style() if h != null else Glyphs.Style.KEYBOARD, 1.0)
	_word("JUMP", p + Vector2(0, -26), 14, Color.WHITE)
	_draw_ring(p, d.grade, d.due(g))
