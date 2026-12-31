class_name CreatorRow
extends Control
## One line of the player creator: a dial, a choice, a colour, something to
## type, or something to press. Left and right change it; Enter or a click on
## the value types it.

signal moved(value: Variant)     # he has been changed
signal refused(why: String)      # what was typed could not be used

const HEIGHT := 36
const TRACK := 170.0
const VALUE := 84.0
const HOLD := 0.35               # how long a direction is held before it repeats
const AGAIN := 0.045
const AGAIN_PICK := 0.16         # choices go by slower, to be read

var kind := "dial"               # dial, choice, colour, text, action
var id := ""
var title := ""
var says := ""
var value: Variant = 0
var usual: Variant = null        # marked on the track; null for no mark
var low := 0.0
var high := 100.0
var by := 1.0                    # how far left and right move a dial
var fine := 1.0                  # what dragging snaps to
var options: Array = []          # choices, or swatches as hex
var labels: Array = []           # how the choices are shown, when not by name
var longest := 12
var show_value := Callable()     # value -> String
var read_value := Callable()     # String -> value, NAN if it is no good
var draws_name := Callable()     # for text: the next one when left or right is pressed

var _box: LineEdit
var _way := 0
var _held_before := false
var _wait := 0.0
var _drag := false


func _ready() -> void:
	custom_minimum_size.y = HEIGHT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL
	tooltip_text = says
	focus_entered.connect(_come_to)
	focus_exited.connect(_let_go)
	set_process(false)


func shown() -> String:
	if show_value.is_valid():
		return show_value.call(value)
	match kind:
		"dial":
			return "%d" % roundi(value)
		"choice":
			if labels.is_empty():
				var said := str(value)
				return said.left(1).to_upper() + said.substr(1)
			return str(labels[maxi(options.find(value), 0)])
		"colour":
			return "#" + str(value)
	return str(value)


## What is there now, without telling anyone.
func take(v: Variant) -> void:
	if typeof(v) != typeof(value) or v != value:
		value = v
		queue_redraw()


func set_to(v: Variant) -> void:
	if kind == "dial":
		v = clampf(v, low, high)
		if is_equal_approx(v, value):
			return
	elif v == value:
		return
	value = v
	queue_redraw()
	moved.emit(v)


func step(way: int) -> void:
	match kind:
		"dial":
			# On to the next whole step, so a typed 53 goes to 55 and not 58.
			var to := (floorf(value / by + 0.001) + 1.0) * by if way > 0 else (ceilf(value / by - 0.001) - 1.0) * by
			set_to(to)
		"choice":
			if not options.is_empty():
				set_to(options[posmod(options.find(value) + way, options.size())])
		"colour":
			var i := options.find(value)
			set_to(options[(0 if way > 0 else options.size() - 1) if i < 0 else posmod(i + way, options.size())])
		"text":
			if draws_name.is_valid():
				set_to(draws_name.call())


func typing() -> bool:
	return _box != null


func type() -> void:
	if _box != null or kind in ["choice", "action"]:
		return
	grab_focus()
	_box = LineEdit.new()
	_box.text = shown()
	_box.alignment = HORIZONTAL_ALIGNMENT_LEFT if kind == "text" else HORIZONTAL_ALIGNMENT_RIGHT
	_box.max_length = longest
	add_child(_box)
	var r := _value_rect()
	_box.position = r.position
	_box.size = r.size
	_box.text_submitted.connect(func(_t: String) -> void: finish(true))
	_box.focus_exited.connect(finish.bind(true))
	_box.grab_focus()
	_box.edit()
	_box.select_all()


func finish(keep: bool) -> void:
	if _box == null:
		return
	var box := _box
	_box = null                  # taking the focus off it comes back here
	var said := box.text.strip_edges()
	var had := box.has_focus()
	box.queue_free()
	if had:
		grab_focus()
	if keep and said != shown():
		match kind:
			"dial":
				var v: float = read_value.call(said) if read_value.is_valid() else (float(said.replace(",", ".")) if said.replace(",", ".").is_valid_float() else NAN)
				if not is_finite(v):
					refused.emit("\"%s\" is not something %s can be set to." % [said, title.to_lower()])
				else:
					if v < low - 0.001 or v > high + 0.001:
						refused.emit("%s goes from %s to %s." % [title, _as_shown(low), _as_shown(high)])
					set_to(v)
			"colour":
				if said.is_valid_html_color():
					set_to(Color.html(said).to_html(false))
				else:
					refused.emit("\"%s\" is not a colour. Type six digits such as a8714c." % said)
			_:
				if said != "":
					set_to(said)
	queue_redraw()


func _as_shown(v: float) -> String:
	return show_value.call(v) if show_value.is_valid() else "%d" % roundi(v)


func _value_rect() -> Rect2:
	var wide := VALUE
	if kind == "text":
		wide = TRACK + VALUE + 12.0
	return Rect2(size.x - wide - 8.0, 4.0, wide, size.y - 8.0)


func _track_rect() -> Rect2:
	if kind == "choice":
		return Rect2(size.x - TRACK - VALUE - 20.0, 0.0, TRACK + VALUE + 12.0, size.y)
	return Rect2(size.x - VALUE - TRACK - 28.0, 0.0, TRACK, size.y)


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
	_wait -= dt
	if _way != 0 and _wait <= 0.0:
		_wait = AGAIN if kind == "dial" else AGAIN_PICK
		step(_way)


func _gui_input(e: InputEvent) -> void:
	if not InputSetup.hears(e):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = false
		if e.pressed:
			grab_focus()
			_click(e.position)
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
		if kind == "action":
			moved.emit(true)
		elif kind in ["choice"]:
			step(1)
		elif e is InputEventKey:  # there is nothing to type with on a controller
			type()
		accept_event()


func _click(at: Vector2) -> void:
	var t := _track_rect()
	match kind:
		"action":
			moved.emit(true)
		"choice":
			if t.has_point(at):
				step(-1 if at.x < t.position.x + t.size.x * 0.35 else 1)
		"colour":
			if _value_rect().has_point(at):
				type()
			elif t.has_point(at):
				set_to(options[clampi(int((at.x - t.position.x) / t.size.x * options.size()), 0, options.size() - 1)])
		_:
			if _value_rect().has_point(at):
				type()
			elif kind == "dial" and t.grow_individual(10, 0, 10, 0).has_point(at):
				_drag = true
				_drag_to(at.x)


func _drag_to(x: float) -> void:
	var t := _track_rect()
	set_to(snappedf(lerpf(low, high, clampf((x - t.position.x) / t.size.x, 0.0, 1.0)), fine))


func _share(v: float) -> float:
	return clampf((v - low) / maxf(high - low, 0.001), 0.0, 1.0)


func _draw() -> void:
	var on := has_focus() or _box != null
	var own: bool = usual != null and (absf(value - usual) > 0.05 if kind == "dial" else value != usual)
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(Look.CRIMSON, 0.42) if on else Color(Look.RAISED, 0.5))
	if on:
		draw_rect(r.grow(-0.5), Look.CRIMSON_EDGE, false, 1.0)
	if own:
		draw_rect(Rect2(0, 0, 4, size.y), Look.GOLD)
	var fs := 16
	var mid := size.y / 2.0
	var base := mid + (Look.strong.get_ascent(fs) - Look.strong.get_descent(fs)) / 2.0
	var t := _track_rect()
	var v := _value_rect()
	var ink: Color = Look.GOLD if own else Look.WHITE
	var room := (v.position.x if kind == "text" else t.position.x) - 24.0
	draw_string(Look.strong, Vector2(14, base), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0 if kind == "action" else room, fs, Look.WHITE)
	match kind:
		"dial":
			var here := t.position.x + t.size.x * _share(value)
			draw_rect(Rect2(t.position.x, mid - 2.0, t.size.x, 4.0), Look.LINE)
			if usual != null:
				var from := t.position.x + t.size.x * _share(usual)
				draw_rect(Rect2(minf(here, from), mid - 2.0, absf(here - from), 4.0), Look.GOLD)
				draw_rect(Rect2(from - 1.0, mid - 7.0, 2.0, 14.0), Look.SOFT)
			draw_circle(Vector2(here, mid), 7.0, ink, true, -1.0, true)
		"choice":
			draw_rect(t.grow_individual(0, -4, 0, -4), Color(Look.NAVY, 0.7))
			draw_string(Look.strong, Vector2(t.position.x + 22, base), shown(), HORIZONTAL_ALIGNMENT_CENTER, t.size.x - 44.0, fs, ink)
			for side: float in [-1.0, 1.0]:
				var tip := Vector2(t.position.x + 8 if side < 0 else t.end.x - 8, mid)
				draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 7, -6), tip + Vector2(-side * 7, 6)]), Look.WHITE if on else Look.DIM)
		"colour":
			var wide := t.size.x / options.size()
			for i in options.size():
				var box := Rect2(t.position.x + wide * i, 8.0, wide - 1.0, size.y - 16.0)
				if options[i] == value:
					draw_rect(Rect2(box.position.x - 2, 3.0, box.size.x + 4, size.y - 6.0), Look.WHITE)
				draw_rect(box, Color.html(options[i]))
	if kind in ["dial", "text", "colour"] and _box == null:
		draw_rect(v, Color(Look.NAVY, 0.7))
		if kind == "colour":
			draw_rect(Rect2(v.position.x, v.position.y, 8, v.size.y), Color.html(value))
		if kind == "text":
			draw_string(Look.heavy, Vector2(v.position.x + 10, base), shown(), HORIZONTAL_ALIGNMENT_LEFT, v.size.x - 16.0, fs, ink)
		else:
			draw_string(Look.heavy, Vector2(v.position.x, base), shown(), HORIZONTAL_ALIGNMENT_RIGHT, v.size.x - 8.0, fs if kind == "dial" else 14, ink)
