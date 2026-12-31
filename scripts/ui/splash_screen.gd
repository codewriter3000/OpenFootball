class_name SplashScreen
extends Control
## What the game opens with, over the fanfare: the lights come up on the
## stadium, and the name lands on the two big notes. Any key, button or click
## cuts it short.
##
## Godot shows a still picture (assets/boot_splash.png) while the engine
## starts, and cannot play a sound over it. That picture is the first frame of
## this screen, so the one turns into the other without a jump. After changing
## how the first frame looks, make it again with tools/art/boot_splash.gd.

signal finished                        # time for the menu, which shows through from here on
signal pressed(event: InputEvent)      # what cut it short

const FANFARE := "res://sfx/888837__silverillusionist__victory-fanfare-sky-hound-enhanced.wav"
# When things happen, in seconds into the fanfare. These are its notes.
const SWELL := 0.8                     # the sound comes up from nothing over this long
const RISE := 1.5                      # the mark makes room for the name
const OPEN := 1.86
const FOOTBALL := 2.78
const LENGTH := 4.5                    # it has died away
const FADE := 0.45
const MARK := 184.0
const GAP := 30.0                      # between the two words

var t := -1.0                          # seconds into the fanfare; before 0 it is the boot picture
var leaving := false
var sound: AudioStreamPlayer
var _started := 0
var _stadium: TextureRect
var _dim: ColorRect
var _flash: ColorRect
var _rule: ColorRect
var _mark: Control
var _words: Array[Label] = []


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(Look.NAVY)
	_stadium = TextureRect.new()
	_stadium.texture = load(Look.ART + "bowl.webp")
	_stadium.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stadium.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stadium.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stadium.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stadium)
	_dim = _fill(Look.NAVY)
	_flash = _fill(Color.WHITE)
	_rule = ColorRect.new()
	_rule.color = Look.CRIMSON
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rule)
	for word: String in ["OPEN", "FOOTBALL"]:
		var l := Look.label(word, 108, Color.WHITE, Look.display)
		l.add_theme_color_override("font_shadow_color", Color(Look.NAVY, 0.7))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 4)
		l.add_theme_constant_override("shadow_outline_size", 14)
		add_child(l)
		_words.append(l)
	_mark = MenuShell.mark(MARK)
	_mark.size = Vector2(MARK, MARK)
	_mark.pivot_offset = _mark.size / 2.0
	add_child(_mark)
	for c: Node in _mark.find_children("*", "Control", true, false) + [_mark]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	sound = AudioStreamPlayer.new()
	sound.stream = load(FANFARE)
	sound.volume_linear = 0.0
	add_child(sound)
	resized.connect(func() -> void: show_at(t))
	show_at(t)


func _fill(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Goes by the clock and not by adding up frames, so a slow frame while the
## game is still warming up cannot leave the picture behind the sound.
func _process(_delta: float) -> void:
	if leaving:
		return
	if _started == 0:
		_started = Time.get_ticks_msec()
		sound.play()
	t = (Time.get_ticks_msec() - _started) / 1000.0
	sound.volume_linear = clampf(t / SWELL, 0.0, 1.0)
	show_at(t)
	if t >= LENGTH:
		leave()


func _input(e: InputEvent) -> void:
	if leaving or not is_press(e):
		return
	get_viewport().set_input_as_handled()
	pressed.emit(e)
	leave()


## A real press: not a key held down since before, nor one that belongs to
## the computer rather than the game (Alt+Tab, volume).
static func is_press(e: InputEvent) -> bool:
	if not e.is_pressed() or e.is_echo():
		return false
	if e is InputEventKey:
		if e.alt_pressed or e.ctrl_pressed or e.meta_pressed:
			return false
		return e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_BACKSPACE, KEY_TAB] \
			or (e.keycode >= KEY_SPACE and e.keycode < KEY_SPECIAL)
	if e is InputEventJoypadButton:
		return InputSetup.hears(e)
	return e is InputEventMouseButton or e is InputEventScreenTouch


## Fades out over the menu, and takes what is left of the sound with it.
func leave() -> void:
	if leaving:
		return
	leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, FADE)
	tw.tween_property(sound, "volume_linear", 0.0, FADE)
	tw.chain().tween_callback(queue_free)


## Everything where it is `at` seconds into the fanfare.
func show_at(at: float) -> void:
	var mid := size / 2.0
	var lights := _ease(at, 0.0, 0.5)
	_stadium.modulate.a = lights
	_stadium.pivot_offset = mid
	_stadium.scale = Vector2.ONE * lerpf(1.10, 1.0, _ease(at, 0.0, LENGTH + FADE))
	_dim.color.a = lerpf(0.2, 0.62, _ease(at, RISE, FOOTBALL))
	_flash.color.a = 0.5 * _hit(at, 0.0, 0.5) + 0.12 * _hit(at, OPEN, 0.3) + 0.22 * _hit(at, FOOTBALL, 0.4)

	_mark.position = mid - _mark.size / 2.0 - Vector2(0, 96.0 * _ease(at, RISE, OPEN))
	_mark.scale = Vector2.ONE * (1.0 + 0.10 * _hit(at, 0.0, 0.35))

	var wide := _words[0].get_minimum_size().x + GAP + _words[1].get_minimum_size().x
	var left := mid.x - wide / 2.0
	for i: int in 2:
		var l := _words[i]
		var lands: float = [OPEN, FOOTBALL][i]
		l.size = l.get_minimum_size()
		l.position = Vector2(left, mid.y + 14.0)
		l.pivot_offset = l.size / 2.0
		# It comes down just ahead of the note and is there when it sounds.
		var down := clampf((at - lands + 0.14) / 0.14, 0.0, 1.0)
		l.modulate.a = down
		l.scale = Vector2.ONE * lerpf(1.7, 1.0, down * down)
		left += l.size.x + GAP
	var drawn := wide * _ease(at, FOOTBALL, FOOTBALL + 0.5)
	_rule.size = Vector2(drawn, 7.0)
	_rule.position = Vector2(mid.x - drawn / 2.0, mid.y + 164.0)


## 0 before `from`, 1 after `to`, slowing down on the way.
static func _ease(at: float, from: float, to: float) -> float:
	return 1.0 - pow(1.0 - clampf((at - from) / (to - from), 0.0, 1.0), 3.0)


## 1 on the note, dying away over `over` seconds.
static func _hit(at: float, note: float, over: float) -> float:
	return pow(1.0 - (at - note) / over, 2.0) if at >= note and at < note + over else 0.0
