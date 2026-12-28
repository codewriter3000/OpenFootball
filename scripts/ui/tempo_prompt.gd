class_name TempoPrompt
extends Control
## Just after a play, the two things the offense can hold a button for instead
## of huddling, each with a ring that fills while it is held. Only the ones
## that are allowed at that moment are shown, and only to a person.

const RADIUS := 17.0
const GAP := 230.0
const NAMES := {"no_huddle": ["No huddle", "north"], "spike": ["Spike it", "east"]}

var game: FootballMatch


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


## What can be asked for now, in the order it is shown.
func offers() -> Array[String]:
	var out: Array[String] = []
	if game == null or not game.is_human(game.input) or game.skipping() or game.hides_offense():
		return out
	if game.can_hurry():
		out.append("no_huddle")
	if game.can_spike():
		out.append("spike")
	return out


func _draw() -> void:
	var list := offers()
	if list.is_empty():
		return
	var human := game.input as HumanInput
	var style := human.style() if human != null else Glyphs.Style.KEYBOARD
	var font := ThemeDB.fallback_font
	var at := Vector2(size.x * 0.5 - GAP * list.size() * 0.5 + 30.0, size.y - 78.0)
	for what: String in list:
		var button := Glyphs.label(NAMES[what][1], style)
		draw_circle(at, RADIUS + 4.0, Color(0.03, 0.05, 0.09, 0.8))
		draw_arc(at, RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.3), 3.0, true)
		if game.asking == what:
			var full := clampf(game.asked_for / FootballMatch.TEMPO_HOLD, 0.0, 1.0)
			draw_arc(at, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * full, 40, Color(1.0, 0.86, 0.3), 5.0, true)
		var fs := 17 if button.length() < 3 else 11
		var wide := font.get_string_size(button, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, at + Vector2(-wide * 0.5, fs * 0.36), button, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var text := "Hold: %s" % NAMES[what][0]
		draw_string_outline(font, at + Vector2(RADIUS + 12.0, 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, 0.85))
		draw_string(font, at + Vector2(RADIUS + 12.0, 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
		at.x += GAP
