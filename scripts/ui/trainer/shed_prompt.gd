class_name ShedPrompt
extends ReceiverIcons
## The button that gets him off a block, over the head of the man the person
## is playing: faint until there are hands on him, then lit and beating, with
## a ring round it that fills as he works free.

const LIT := Color(1.0, 0.86, 0.3)
const SOUTH := 1             # where that button is in FC.BUTTON_ACTIONS


func _draw() -> void:
	var g := game as DrillMatch
	if g == null or camera == null or g.me == null or not g.drill.sheds():
		return
	var ready := g.state == FootballMatch.State.PRE_SNAP and g.begun
	if not ready and g.state != FootballMatch.State.LIVE:
		return
	var world := g.me.global_position + Vector3(0, 2.6, 0)
	if camera.is_position_behind(world):
		return
	var h := g.you as HumanInput
	var style := h.style() if h != null else Glyphs.Style.KEYBOARD
	var p := camera.unproject_position(world) + Vector2(0, -26)
	if g.me.engaged_with == null:
		_button(SOUTH, p, 14.0, style, 0.45)
		_word("tap it when you are blocked", p + Vector2(0, -28), 13, Color(1, 1, 1, 0.6))
		return
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.025)
	_button(SOUTH, p, 20.0 + 4.0 * beat, style, 1.0)
	draw_arc(p, 32.0, 0.0, TAU, 40, Color(0, 0, 0, 0.6), 8.0, true)
	draw_arc(p, 32.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(g.me.shed_prog, 0.0, 1.0), 40, LIT, 6.0, true)
	_word("TAP %s TO GET OFF THE BLOCK" % Glyphs.label("south", style).to_upper(), p + Vector2(0, -50), 20, LIT)
