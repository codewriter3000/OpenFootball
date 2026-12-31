class_name CodeEntry
extends Button
## A place to put in the code of somebody's game: typed, pasted, or picked
## letter by letter with a controller (up and down for the letter, left and
## right for the place, A when it is right).

signal entered(code: String)

const LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      # no I, L, O, 0 or 1: they look alike
const LENGTH := 6

var code := ""                   # what is in so far
var _picking := ""               # the letter showing at the end, not settled yet
var _stick := Vector2i.ZERO


func _init() -> void:
	custom_minimum_size = Vector2(0, 84)
	add_theme_font_size_override("font_size", 44)
	add_theme_font_override("font", Look.heavy)
	add_theme_stylebox_override("focus", Look.box(Look.RAISED, 4, Look.CRIMSON_EDGE, 2))
	_show()


## The code in some text, or "" if there is none.
static func clean(text: String) -> String:
	var out := ""
	for c: String in text.to_upper():
		if LETTERS.contains(c):
			out += c
		elif c not in [" ", "-", "\n", "\r", "\t"]:
			return ""
	return out.left(LENGTH)


func whole() -> String:
	return code + _picking


func _show() -> void:
	var marks: Array[String] = []
	for i in LENGTH:
		marks.append(whole()[i] if i < whole().length() else "_")
	text = "  ".join(marks)


func _pressed() -> void:
	if whole().length() == LENGTH:
		entered.emit(whole())


func turn(by: int) -> void:
	if code.length() >= LENGTH:
		_picking = code.right(1)
		code = code.left(-1)
	var at := LETTERS.find(_picking) if _picking != "" else (-1 if by > 0 else 0)
	_picking = LETTERS[posmod(at + by, LETTERS.length())]
	_show()


func move(by: int) -> void:
	if by > 0 and _picking != "":
		code += _picking
		_picking = ""
	elif by < 0:
		if _picking != "":
			_picking = ""
		else:
			code = code.left(-1)
	_show()


func _gui_input(e: InputEvent) -> void:
	if not InputSetup.hears(e):
		return
	if e is InputEventKey and e.pressed:
		var k := e as InputEventKey
		if k.is_command_or_control_pressed() and k.keycode == KEY_V:
			code = clean(DisplayServer.clipboard_get())
			_picking = ""
		elif k.keycode == KEY_BACKSPACE:
			move(-1)
		elif k.unicode > 32 and not k.is_command_or_control_pressed():
			var c := clean(char(k.unicode))
			if c != "" and whole().length() <= LENGTH and code.length() < LENGTH:
				code += c
				_picking = ""
		elif not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			return               # the button's own press
		elif k.keycode not in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE]:
			return
		if k.keycode in [KEY_LEFT, KEY_RIGHT]:
			move(1 if k.keycode == KEY_RIGHT else -1)
		elif k.keycode in [KEY_UP, KEY_DOWN]:
			return               # to the next button, as everywhere
		_show()
		accept_event()
	elif e is InputEventJoypadButton and e.pressed:
		match (e as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: turn(1)
			JOY_BUTTON_DPAD_DOWN: turn(-1)
			JOY_BUTTON_DPAD_RIGHT: move(1)
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_X: move(-1)
			_: return
		accept_event()
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		# One step each time the stick is pushed over.
		var way := int(signf(e.axis_value)) if absf(e.axis_value) > 0.6 else 0
		if e.axis == JOY_AXIS_LEFT_X:
			if way != 0 and way != _stick.x:
				move(way)
			_stick.x = way
		else:
			if way != 0 and way != _stick.y:
				turn(-way)
			_stick.y = way
		accept_event()
