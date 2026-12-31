class_name SliderRow
extends Control
## One custom slider: its name, the track, and its value, which can be typed.
##
## Left and right (keys, D-pad or stick) move it a step at a time and keep going
## while they are held. The mouse drags the track, and a click on the value
## types a new one, as Enter does. A notch on the track is the standard value.

signal moved                     # the value has changed
signal refused(why: String)      # what was typed could not be used

const HEIGHT := 38.0
const TRACK := 230.0             # how long the track is, in pixels
const VALUE := 92.0              # and how wide the box with the value
const HOLD := 0.35               # seconds before a held direction repeats
const AGAIN := 0.045             # and between the steps after that

var dial: Tuning.Dial
var _box: LineEdit
var _way := 0                    # the direction that is held
var _held_before := false        # left or right was down already when the cursor came here
var _wait := 0.0
var _drag := false


static func make(d: Tuning.Dial) -> SliderRow:
	var r := SliderRow.new()
	r.dial = d
	r.custom_minimum_size = Vector2(0, HEIGHT)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.focus_mode = Control.FOCUS_ALL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.focus_entered.connect(r._come_to)
	r.focus_exited.connect(r._let_go)
	return r


func _ready() -> void:
	set_process(false)           # only while a direction is held


## Moves to the next step up (1) or down (-1), however far off a step it is.
func step(way: int) -> void:
	var at := Tuning.value(dial) / dial.step
	set_to((floorf(at + 0.0001) + 1.0 if way > 0 else ceilf(at - 0.0001) - 1.0) * dial.step)


func set_to(v: float) -> void:
	var old := Tuning.value(dial)
	Tuning.put(dial, v)
	queue_redraw()
	if Tuning.value(dial) != old:
		moved.emit()


func typing() -> bool:
	return _box != null


func type() -> void:
	if _box != null:
		return
	grab_focus()
	_box = LineEdit.new()
	_box.text = dial.show(Tuning.value(dial))
	_box.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box.max_length = 12
	add_child(_box)
	var r := _value_rect()
	_box.position = r.position
	_box.size = r.size
	_box.text_submitted.connect(func(_t: String) -> void: finish(true))
	_box.focus_exited.connect(finish.bind(true))
	_box.grab_focus()
	_box.edit()
	_box.select_all()


## Done typing: takes the number, or leaves the slider as it was.
func finish(take: bool) -> void:
	if _box == null:
		return
	var box := _box
	_box = null                  # taking the focus off it comes back here
	var said := box.text.strip_edges().replace(",", ".")
	var had := box.has_focus()
	box.queue_free()
	if had:
		grab_focus()
	if take and said != dial.show(Tuning.value(dial)):
		if said.is_valid_float() and is_finite(said.to_float()):
			var v := said.to_float()
			set_to(v)
			if v < dial.low or v > dial.high:
				refused.emit("%s goes from %s to %s." % [dial.title(), dial.show(dial.low), dial.show(dial.high)])
		else:
			refused.emit("\"%s\" is not a number." % said)
	queue_redraw()


func _track_rect() -> Rect2:
	return Rect2(size.x - VALUE - 26.0 - TRACK, 0, TRACK, size.y)


func _value_rect() -> Rect2:
	return Rect2(size.x - VALUE - 6.0, 4, VALUE, size.y - 8.0)


## A direction that is still held from getting here does not move the slider.
func _come_to() -> void:
	_held_before = Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right")
	queue_redraw()


func _let_go() -> void:
	_way = 0
	_drag = false
	set_process(false)
	queue_redraw()


func _push(way: int) -> void:
	if way == 0:
		_held_before = false
	if way == _way or _held_before:
		return
	_way = way
	_wait = HOLD
	set_process(way != 0)
	if way != 0:
		step(way)


func _process(dt: float) -> void:
	if _way == 0:
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = AGAIN
		step(_way)


func _gui_input(e: InputEvent) -> void:
	if not InputSetup.hears(e):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = false
		if e.pressed:
			grab_focus()
			if _value_rect().has_point(e.position):
				type()
			elif _track_rect().grow_individual(10, 0, 10, 0).has_point(e.position):
				_drag = true
				_drag_to(e.position.x)
		accept_event()
	elif e is InputEventMouseMotion:
		if _drag:
			_drag_to(e.position.x)
			accept_event()
	elif e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_LEFT_X:
			_push(int(signf(e.axis_value)) if absf(e.axis_value) > 0.5 else 0)
			accept_event()
	elif e.is_action("ui_left") or e.is_action("ui_right"):
		var way := -1 if e.is_action("ui_left") else 1
		if e.is_pressed():
			_push(way)
		elif way == _way or _held_before:
			_push(0)
		accept_event()
	elif e.is_action_pressed("ui_accept"):
		# There is nothing to type with on a controller.
		if e is InputEventKey:
			type()
		accept_event()


func _drag_to(x: float) -> void:
	var t := _track_rect()
	var v := lerpf(dial.low, dial.high, clampf((x - t.position.x) / t.size.x, 0.0, 1.0))
	set_to(snappedf(v, dial.step))


func _draw() -> void:
	var on := has_focus() or _box != null
	var own := not Tuning.is_standard(dial)
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(Look.CRIMSON, 0.42) if on else Color(Look.RAISED, 0.5))
	if on:
		draw_rect(r.grow(-0.5), Look.CRIMSON_EDGE, false, 1.0)
	if own:
		draw_rect(Rect2(0, 0, 4, size.y), Look.GOLD)
	var fs := 17
	var base := size.y / 2.0 + (Look.strong.get_ascent(fs) - Look.strong.get_descent(fs)) / 2.0
	var t := _track_rect()
	draw_string(Look.strong, Vector2(16, base), dial.title(), HORIZONTAL_ALIGNMENT_LEFT, t.position.x - 34.0, fs, Look.WHITE)

	var mid := size.y / 2.0
	var from := Vector2(t.position.x, mid)
	var here := t.position.x + t.size.x * _share(Tuning.value(dial))
	var usual := t.position.x + t.size.x * _share(dial.standard)
	draw_rect(Rect2(from.x, mid - 2.0, t.size.x, 4.0), Look.LINE)
	draw_rect(Rect2(minf(here, usual), mid - 2.0, absf(here - usual), 4.0), Look.GOLD)
	draw_rect(Rect2(usual - 1.0, mid - 7.0, 2.0, 14.0), Look.SOFT)
	draw_circle(Vector2(here, mid), 7.5, Look.GOLD if own else Look.WHITE, true, -1.0, true)
	if _box == null:
		var v := _value_rect()
		draw_rect(v, Color(Look.NAVY, 0.7))
		draw_string(Look.heavy, Vector2(v.position.x, base), dial.show(Tuning.value(dial)), HORIZONTAL_ALIGNMENT_RIGHT, v.size.x - 10.0, fs, Look.GOLD if own else Look.WHITE)


func _share(v: float) -> float:
	return clampf(inverse_lerp(dial.low, dial.high, v), 0.0, 1.0)
