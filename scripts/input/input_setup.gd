class_name InputSetup
extends RefCounted
## Registers the game's input actions (keyboard and gamepad) at startup.
## Kept in code so the bindings are easy to read and diff in one place.
##
## There is one shared set of actions that listens to the keyboard and to
## every gamepad: menus use it, and so does a one-player game. A two-player
## game adds a private copy per person ("p1_snap", "p2_snap", ...) that only
## listens to that person's device; see `bind_player`.

const DEV_ANY := -2              # the keyboard and every gamepad
const DEV_KEYBOARD := -1
const ALL_PADS := -1             # Godot's own "any device" value for an event

## Every action, as [name, keys, pad buttons, pad axes as [axis, direction], deadzone].
const ACTIONS := [
	["move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]], 0.3],
	["move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]], 0.3],
	["move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]], 0.3],
	["move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]], 0.3],
	["sprint", [KEY_SHIFT], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], 0.3],
	["btn_west", [KEY_J], [JOY_BUTTON_X], [], 0.3],
	["btn_south", [KEY_K], [JOY_BUTTON_A], [], 0.3],
	["btn_east", [KEY_L], [JOY_BUTTON_B], [], 0.3],
	["btn_north", [KEY_I], [JOY_BUTTON_Y], [], 0.3],
	["btn_rb", [KEY_O], [JOY_BUTTON_RIGHT_SHOULDER], [], 0.3],
	["snap", [KEY_SPACE, KEY_K], [JOY_BUTTON_A], [], 0.3],
	["confirm", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_K], [JOY_BUTTON_A], [], 0.3],
	["juke_left", [KEY_Q], [], [[JOY_AXIS_RIGHT_X, -1.0]], 0.5],
	["juke_right", [KEY_E], [], [[JOY_AXIS_RIGHT_X, 1.0]], 0.5],
	["show_art", [KEY_TAB], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], 0.3],
	["ratings", [KEY_V], [JOY_BUTTON_Y], [], 0.3],
	["flip", [KEY_T], [JOY_BUTTON_X], [], 0.3],
	["keep", [KEY_F], [JOY_BUTTON_A], [], 0.3],
	["pitch", [KEY_F], [JOY_BUTTON_LEFT_SHOULDER], [], 0.3],
	["pass_high", [KEY_SPACE], [JOY_BUTTON_LEFT_SHOULDER], [], 0.3],
	["pass_low", [KEY_CTRL], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], 0.3],
	["strafe", [KEY_SPACE], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], 0.3],
	["rs_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]], 0.2],
	["rs_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]], 0.2],
	["rs_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]], 0.2],
	["rs_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]], 0.2],
	["throw_away", [KEY_R], [JOY_BUTTON_RIGHT_STICK], [], 0.3],
	["designer", [KEY_F], [JOY_BUTTON_Y], [], 0.3],
	["designer_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER], [], 0.3],
	["designer_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER], [], 0.3],
	["pause", [KEY_ESCAPE], [JOY_BUTTON_START], [], 0.3],
	["timeout", [KEY_BACKSPACE], [JOY_BUTTON_BACK], [], 0.3],
	["retry", [KEY_BACKSPACE], [JOY_BUTTON_BACK], [], 0.3],
]


## The gamepads the shared actions listen to. ALL_PADS except in automated
## tests, which set one made-up id with `listen_to_one_pad` so that a real
## controller plugged into the machine cannot join in.
static var shared_pad := ALL_PADS


static func ensure() -> void:
	if InputMap.has_action("btn_west"):
		return
	_register("", DEV_ANY)
	# Godot's own menu actions have no gamepad button for "press" or "back".
	InputMap.action_add_event("ui_accept", _btn(JOY_BUTTON_A, shared_pad))
	InputMap.action_add_event("ui_cancel", _btn(JOY_BUTTON_B, shared_pad))


## For automated tests: from now on only gamepad `id` works the menus and the
## shared actions. Real controllers are ignored unless a player is bound to one.
static func listen_to_one_pad(id: int) -> void:
	shared_pad = id
	if InputMap.has_action("btn_west"):
		_register("", DEV_ANY)
	for action: StringName in InputMap.get_actions():
		if not String(action).begins_with("ui_"):
			continue
		for e: InputEvent in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
				var mine := e.duplicate() as InputEvent
				mine.device = id
				InputMap.action_add_event(action, mine)


## False for a gamepad event that `listen_to_one_pad` has shut out.
static func hears(e: InputEvent) -> bool:
	if shared_pad == ALL_PADS or not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return true
	return e.device == shared_pad


## The action prefix for a player slot (1 or 2).
static func prefix(slot: int) -> String:
	return "p%d_" % slot


## Gives a player a private set of actions that only `device` can trigger:
## DEV_KEYBOARD, DEV_ANY, or a gamepad id from Input.get_connected_joypads().
static func bind_player(slot: int, device: int) -> String:
	ensure()
	var pre := prefix(slot)
	_register(pre, device)
	return pre


static func _register(pre: String, device: int) -> void:
	for a: Array in ACTIONS:
		var action: String = pre + a[0]
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, a[4])
		if device == DEV_ANY or device == DEV_KEYBOARD:
			for k: Key in a[1]:
				InputMap.action_add_event(action, _key(k))
		if device != DEV_KEYBOARD:
			var pad := shared_pad if device == DEV_ANY else device
			for b: JoyButton in a[2]:
				InputMap.action_add_event(action, _btn(b, pad))
			for ax: Array in a[3]:
				InputMap.action_add_event(action, _axis(ax[0], ax[1], pad))


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _btn(b: JoyButton, device: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = device
	return e


static func _axis(a: JoyAxis, v: float, device: int) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = device
	return e
