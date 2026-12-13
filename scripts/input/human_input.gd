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
## button has been held long enough to be a bullet.

const BULLET_HOLD := 0.26

var prefix := ""
var device := InputSetup.DEV_ANY     # see InputSetup; decides whose events count
var label := ""                      # "P1" / "P2" in a two-player game
var using_gamepad := false
var last_pad := 0                    # the pad most recently used, for button names
var _hold: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]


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


## The prefixed name of one of this player's actions.
func act(action: String) -> String:
	return prefix + action


## Which set of button names to show this player.
func style() -> int:
	if not using_gamepad:
		return Glyphs.Style.KEYBOARD
	return Glyphs.pad_style(last_pad)


func tick(_g: FootballMatch, dt: float) -> void:
	for i in _hold.size():
		if _hold[i] >= 0.0:
			_hold[i] += dt


func reset() -> void:
	for i in _hold.size():
		_hold[i] = -1.0


func move_vector() -> Vector2:
	return Input.get_vector(prefix + "move_left", prefix + "move_right", prefix + "move_down", prefix + "move_up")


func sprint_held() -> bool:
	return Input.is_action_pressed(prefix + "sprint")


func snap_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "snap")


func confirm_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "confirm")


func show_art_held() -> bool:
	return Input.is_action_pressed(prefix + "show_art")


func throw_request(_g: FootballMatch) -> Dictionary:
	for i in _hold.size():
		var action: String = prefix + FC.BUTTON_ACTIONS[i]
		if Input.is_action_just_pressed(action):
			_hold[i] = 0.0
		elif _hold[i] >= 0.0:
			if not Input.is_action_pressed(action):
				var power := clampf(_hold[i] / BULLET_HOLD, 0.0, 0.95)
				_hold[i] = -1.0
				return {"index": i, "power": power}
			if _hold[i] >= BULLET_HOLD:
				_hold[i] = -1.0
				return {"index": i, "power": 1.0}
	return {}


func throw_away_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "throw_away")


func carrier_move() -> int:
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


# ------------------------------------------------------------------ defense

func manual_defense() -> bool:
	return true


func switch_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "btn_east")


func cycle_defender() -> int:
	return int(Input.is_action_just_pressed(prefix + "designer_next")) - int(Input.is_action_just_pressed(prefix + "designer_prev"))


func dive_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "btn_west")


func shed_pressed() -> bool:
	return Input.is_action_just_pressed(prefix + "btn_south")


func ball_hawk_held() -> bool:
	return Input.is_action_pressed(prefix + "btn_north")
