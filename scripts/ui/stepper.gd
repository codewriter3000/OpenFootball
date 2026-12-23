class_name Stepper
extends Button
## One line of a form with a list of choices: "◀  Hole: Right B gap  ▶". Left
## and right (keys, D-pad or stick) go through them, and so does clicking the
## left or right half. Enter or (A) goes to the next one.

signal chosen(id: Variant)

var caption := ""
var choices: Array = []          # [[id, label], ...]
var at := -1                     # which one; -1 when the value is none of them
var _back := false               # this press was a click on the left half
var _stick := 0


func _init(p_caption: String = "") -> void:
	caption = p_caption
	custom_minimum_size.y = 32
	clip_text = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Shows these choices with `now` picked. Says nothing: only a person does that.
func offer(list: Array, now: Variant) -> void:
	choices = list
	at = -1
	for i in choices.size():
		if typeof(choices[i][0]) == typeof(now) and choices[i][0] == now:
			at = i
	_show()


func value() -> Variant:
	return choices[at][0] if at >= 0 else null


func step(by: int) -> void:
	if choices.is_empty():
		return
	at = posmod((at if at >= 0 else (-1 if by > 0 else 0)) + by, choices.size())
	_show()
	chosen.emit(choices[at][0])


func _show() -> void:
	var says: String = choices[at][1] if at >= 0 else "?"
	text = "◀  %s: %s  ▶" % [caption, says] if caption != "" else "◀  %s  ▶" % says
	tooltip_text = says


func _pressed() -> void:
	step(-1 if _back else 1)
	_back = false


func _gui_input(e: InputEvent) -> void:
	if not InputSetup.hears(e):
		return
	if e is InputEventMouseButton:
		_back = (e as InputEventMouseButton).position.x < size.x * 0.5
		return
	if e is InputEventJoypadMotion:
		if e.axis != JOY_AXIS_LEFT_X:
			return
		# A held stick sends many events: one step each time it is pushed over.
		var way := int(signf(e.axis_value)) if absf(e.axis_value) > 0.5 else 0
		if way != 0 and way != _stick:
			step(way)
		_stick = way
		accept_event()
		return
	for dir: Array in [["ui_left", -1], ["ui_right", 1]]:
		if e.is_action_pressed(dir[0], true):
			_back = false
			step(dir[1])
			accept_event()
