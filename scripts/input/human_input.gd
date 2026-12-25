class_name HumanInput
extends InputProvider
## Keyboard and gamepad control for one person.
##
## `prefix` picks the set of input actions to read. With "" it is the shared
## set that listens to the keyboard and every gamepad (one player). In a
## two-player game each person gets "p1_" or "p2_", bound to their own device
## by InputSetup.bind_player.
##
## Passing: tap a receiver's button for a lob, hold it for a bullet, anything
## in between is a touch pass. The ball leaves on release, or as soon as the
## button has been held long enough to be a bullet. Where the match allows it,
## holding the high or the low button as it leaves puts it up high or down low.
##
## The right stick is for small, quick things: held, the passer walks about
## the pocket; flicked, he sidesteps, or on defense throws himself at the
## runner. Q and E stand in for a flick left and right on the keyboard.
##
## Before the snap the bumpers (Q and E) open the two quick menus for calls at
## the line; see LineMenu. The ball cannot be snapped while one is open.

const FLICK_REST := 0.3          # the stick counts as at rest inside this
const FLICK_FULL := 0.8          # and as thrown over outside this
const FLICK_TIME := 0.12         # rest to full in this long is a flick, not a push

var prefix := ""
var device := InputSetup.DEV_ANY     # see InputSetup; decides whose events count
var label := ""                      # "P1" / "P2" in a two-player game
var using_gamepad := false
var last_pad := 0                    # the pad most recently used, for button names
var menu := LineMenu.new()           # the quick menus at the line
var _menu_press := false             # a menu has used this tick's button press
var _keep := false                   # told, since the snap, to keep it on an option
var _keep_press := false             # that has used this tick's button press
var _hold: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _flick := Vector2.ZERO
var _rs_moving := 99.0               # seconds since the right stick left centre
var _rs_armed := false               # it has been back to centre since the last flick
var _buzz := 0.0                     # how strong the controller's vibration is now
var _buzz_until := 0                 # and when it stops (Time.get_ticks_msec)


func _ready() -> void:
	if device >= 0:
		using_gamepad = true
		last_pad = device


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5):
		if (device == InputSetup.DEV_ANY and InputSetup.hears(e)) or device == e.device:
			using_gamepad = true
			last_pad = e.device
	elif e is InputEventKey:
		if device == InputSetup.DEV_ANY or device == InputSetup.DEV_KEYBOARD:
			using_gamepad = false


## Shakes the controller in his hands: a short tap for a bump, a longer thump
## for a hit. A bump never cuts a harder hit short. Nothing on the keyboard.
func felt_contact(strength: float) -> void:
	if not using_gamepad:
		return
	var now := Time.get_ticks_msec()
	strength = clampf(strength, 0.0, 1.0)
	if now < _buzz_until and strength <= _buzz:
		return
	var seconds := lerpf(0.08, 0.35, strength)
	_buzz = strength
	_buzz_until = now + int(seconds * 1000.0)
	Input.start_joy_vibration(last_pad, lerpf(0.25, 0.8, strength), clampf((strength - 0.3) / 0.7, 0.0, 1.0), seconds)


## The prefixed name of one of this player's actions.
func act(action: String) -> String:
	return prefix + action


## Which set of button names to show this player.
func style() -> int:
	if not using_gamepad:
		return Glyphs.Style.KEYBOARD
	return Glyphs.pad_style(last_pad)


func tick(g: FootballMatch, dt: float) -> void:
	_menu_press = false
	# One press any time from the snap to the handoff. The button also snaps the
	# ball, so the press that did that does not count, however long it is held.
	_keep_press = g.input == self and g.can_keep() and _pressed("keep")
	_keep = _keep or _keep_press
	if g.state != FootballMatch.State.PRE_SNAP:
		menu.close()
	for i in _hold.size():
		if _hold[i] >= 0.0:
			_hold[i] += dt
	_flick = _read_flick(pocket_vector(), dt)
	if _flick == Vector2.ZERO and not using_gamepad:
		_flick.x = float(Input.is_action_just_pressed(prefix + "juke_right")) - float(Input.is_action_just_pressed(prefix + "juke_left"))


func reset() -> void:
	menu.close()
	_keep = false
	_keep_press = false
	for i in _hold.size():
		_hold[i] = -1.0
	_flick = Vector2.ZERO
	_rs_armed = false
	_rs_moving = 99.0


## Tells a flick of the right stick from a push. Fed the stick once a tick;
## returns the direction on the tick a flick completes, else zero.
func _read_flick(stick: Vector2, dt: float) -> Vector2:
	var m := stick.length()
	if m < FLICK_REST:
		_rs_armed = true
		_rs_moving = 0.0
		return Vector2.ZERO
	_rs_moving += dt
	if not _rs_armed:
		return Vector2.ZERO
	if m >= FLICK_FULL:
		_rs_armed = false
		return stick / m if _rs_moving <= FLICK_TIME + dt else Vector2.ZERO
	if _rs_moving > FLICK_TIME + dt:
		_rs_armed = false        # too slow: he is walking, not flicking
	return Vector2.ZERO


## How far through the hold a receiver's button is: 0 just pressed, 1 a
## bullet. -1 when it is not being held.
func hold_fraction(index: int) -> float:
	if _hold[index] < 0.0:
		return -1.0
	return clampf(_hold[index] / PassTuning.bullet_from, 0.0, 1.0)


## The pass a hold of this length throws (see PassTuning).
static func style_for_hold(seconds: float) -> int:
	return PassTuning.style_for_hold(seconds)


func move_vector() -> Vector2:
	return Input.get_vector(prefix + "move_left", prefix + "move_right", prefix + "move_down", prefix + "move_up")


func sprint_held() -> bool:
	return Input.is_action_pressed(prefix + "sprint")


func snap_pressed() -> bool:
	return not _menu_press and menu.open == LineMenu.Open.NONE and _pressed("snap")


func _pressed(action: String) -> bool:
	return Input.is_action_just_pressed(prefix + action)


func eyeing() -> int:
	for i in _hold.size():
		if _hold[i] >= 0.0:
			return i
	return -1


func line_call(g: FootballMatch) -> Dictionary:
	if not g.can_call():
		return {}
	if menu.open == LineMenu.Open.NONE:
		if _pressed("designer_prev"):
			menu.show_protection()
			_menu_press = true
		elif _pressed("designer_next"):
			menu.show_hot()
			_menu_press = true
		elif _pressed("throw_away"):
			return {"kind": "joker"}
		return {}
	# Whatever is pressed now is for the menu: the same button may snap the ball.
	_menu_press = true
	if menu.open == LineMenu.Open.PROTECTION:
		if _pressed("btn_east") or _pressed("designer_prev"):
			menu.close()
			return {}
		if _pressed("designer_next"):
			menu.show_hot()
			return {}
	else:
		if _pressed("designer_prev"):
			menu.close()
			return {}
		if menu.receiver < 0:
			for i in FC.BUTTON_ACTIONS.size():
				if _pressed(FC.BUTTON_ACTIONS[i]):
					menu.receiver = i
					break
			return {}
		if _pressed("btn_south"):
			return menu.press("south", g.play.play_action)
	for way: String in ["left", "right", "up", "down"]:
		if _pressed("move_" + way):
			return menu.press(way, g.play.play_action)
	return {}


func flip_pressed() -> bool:
	return menu.open == LineMenu.Open.NONE and not _menu_press and _pressed("flip")


func at_menu() -> bool:
	return menu.open != LineMenu.Open.NONE or ratings_held()


func keep_called() -> bool:
	return _keep


func pitch_pressed() -> bool:
	return _pressed("pitch")


func confirm_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "confirm")


func show_art_held() -> bool:
	return Input.is_action_pressed(prefix + "show_art")


## Not while a quick menu is open: the same button picks a receiver there.
func ratings_held() -> bool:
	return menu.open == LineMenu.Open.NONE and Input.is_action_pressed(prefix + "ratings")


func throw_request(g: FootballMatch) -> Dictionary:
	for i in _hold.size():
		if g.receivers[i] == null:
			continue        # nobody has this button, and it may mean something else
		var action: String = prefix + FC.BUTTON_ACTIONS[i]
		if Input.is_action_just_pressed(action):
			_hold[i] = 0.0
		elif _hold[i] >= 0.0:
			if not Input.is_action_pressed(action):
				var style := style_for_hold(_hold[i])
				_hold[i] = -1.0
				return {"index": i, "power": 0.2 if style == FC.LOB else 0.7, "style": style, "height": pass_height()}
			if _hold[i] >= PassTuning.bullet_from:
				_hold[i] = -1.0
				return {"index": i, "power": 1.0, "style": FC.BULLET, "height": pass_height()}
	return {}


## Held as the ball leaves his hand. Both at once is neither.
func pass_height() -> int:
	return int(Input.is_action_pressed(prefix + "pass_high")) * FC.HIGH + int(Input.is_action_pressed(prefix + "pass_low")) * FC.LOW


func throw_away_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "throw_away")


func carrier_move() -> int:
	if _keep_press:
		return Player.Move.NONE        # the same button lowers his shoulder
	if Input.is_action_just_pressed(prefix + "juke_left"):
		return Player.Move.JUKE_L
	if Input.is_action_just_pressed(prefix + "juke_right"):
		return Player.Move.JUKE_R
	if Input.is_action_just_pressed(prefix + "btn_east"):
		return Player.Move.SPIN
	if Input.is_action_just_pressed(prefix + "btn_south"):
		return Player.Move.TRUCK
	if Input.is_action_just_pressed(prefix + "btn_west"):
		return Player.Move.DIVE
	return Player.Move.NONE


func pocket_vector() -> Vector2:
	return Input.get_vector(prefix + "rs_left", prefix + "rs_right", prefix + "rs_down", prefix + "rs_up")


func has_right_stick() -> bool:
	return using_gamepad


func flick() -> Vector2:
	return _flick


func catch_pressed() -> int:
	if Input.is_action_just_pressed(prefix + "btn_north"):
		return FC.CATCH_AGGRESSIVE
	if Input.is_action_just_pressed(prefix + "btn_west"):
		return FC.CATCH_RAC
	if Input.is_action_just_pressed(prefix + "btn_south"):
		return FC.CATCH_POSSESSION
	return FC.CATCH_NONE


func tempo_held(_g: FootballMatch) -> String:
	if Input.is_action_pressed(prefix + "btn_north"):
		return "no_huddle"
	if Input.is_action_pressed(prefix + "btn_east"):
		return "spike"
	return ""


func timeout_pressed(_g: FootballMatch) -> bool:
	return _pressed("timeout")


# ------------------------------------------------------------------ kicks

func kick_aim(_g: FootballMatch) -> float:
	return move_vector().x


func kick_pressed(_g: FootballMatch) -> bool:
	return _pressed("snap")


func fake_pressed() -> String:
	if _pressed("designer_prev"):
		return "run"
	return "pass" if _pressed("designer_next") else ""


func fair_catch_pressed() -> bool:
	return _pressed("btn_north")


func knee_pressed() -> bool:
	return _pressed("btn_west")


# ------------------------------------------------------------------ defense

func manual_defense() -> bool:
	return true


func switch_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "btn_east")


func cycle_defender() -> int:
	return int(Input.is_action_just_pressed(prefix + "designer_next")) - int(Input.is_action_just_pressed(prefix + "designer_prev"))


func shed_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "btn_south")


func strafe_held() -> bool:
	return Input.is_action_pressed(prefix + "strafe")


func ball_play_held() -> int:
	if Input.is_action_pressed(prefix + "btn_north"):
		return FC.PLAY_INT
	if Input.is_action_pressed(prefix + "btn_west"):
		return FC.PLAY_SWAT
	if Input.is_action_pressed(prefix + "btn_south"):
		return FC.PLAY_RECEIVER
	return FC.PLAY_NONE


func tackle_pressed() -> int:
	if Input.is_action_just_pressed(prefix + "btn_west") or (using_gamepad and _flick != Vector2.ZERO):
		return FC.TACKLE_AGGRESSIVE
	if Input.is_action_just_pressed(prefix + "btn_south"):
		return FC.TACKLE_CONSERVATIVE
	return FC.TACKLE_NONE
