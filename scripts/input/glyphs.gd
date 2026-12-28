class_name Glyphs
extends RefCounted
## What each control is called on the device in a player's hands: a key, an
## Xbox button or a PlayStation button.
##
## Godot maps both kinds of pad onto the same button numbers (the bottom face
## button is always JOY_BUTTON_A), so only the names differ, never the bindings.

enum Style { KEYBOARD, XBOX, PLAYSTATION }

const SONY_VENDOR := 0x054C
const SONY_NAMES := ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"]

## [keyboard, Xbox, PlayStation] for each named control.
const NAMES := {
	"south": ["K", "A", "Cross"],
	"east": ["L", "B", "Circle"],
	"west": ["J", "X", "Square"],
	"north": ["I", "Y", "Triangle"],
	"rb": ["O", "RB", "R1"],
	"lb": ["Q", "LB", "L1"],
	"rb_line": ["E", "RB", "R1"],          # RB before the snap is a different key from the throw button
	"bumpers": ["Q / E", "LB / RB", "L1 / R1"],
	"sprint": ["Shift", "RT", "R2"],
	"art": ["Tab", "LT", "L2"],
	"ratings": ["V", "Y", "Triangle"],
	"flip": ["T", "X", "Square"],
	"keep": ["F", "A", "Cross"],
	"pitch": ["F", "LB", "L1"],
	"move": ["WASD / arrows", "Left stick", "Left stick"],
	"juke": ["Q / E", "Right stick", "Right stick"],
	"pocket": ["Q / E", "Right stick", "Right stick"],
	"pocket_step": ["WASD / arrows (no sprint)", "Right stick", "Right stick"],
	"pocket_walk": ["WASD / arrows", "Right stick", "Right stick"],     # where he cannot run
	"routes": ["Shift", "RT", "R2"],       # before a drill's snap, where there is nobody to sprint
	"flick": ["Q / E", "Flick right stick", "Flick right stick"],
	"strafe": ["Space", "LT", "L2"],
	"hitstick": ["J", "X / flick right stick", "Square / flick right stick"],
	"away": ["R", "Click right stick", "R3"],
	"snap": ["Space", "A", "Cross"],
	"confirm": ["Enter", "A", "Cross"],
	"back": ["Esc", "B", "Circle"],
	"designer": ["F", "Y", "Triangle"],
	"pause": ["Esc", "Start", "Options"],
	"timeout": ["Backspace", "View", "Create"],
	"retry": ["Backspace", "View", "Create"],
	"throw": ["J  K  L  I  O", "X  A  B  Y  RB", "Square  Cross  Circle  Triangle  R1"],
	"tap": ["tap: lob", "tap: lob", "tap: lob"],
	"press": ["press: touch pass", "press: touch pass", "press: touch pass"],
	"hold": ["hold: bullet", "hold: bullet", "hold: bullet"],
	"pass_high": ["Space", "LB", "L1"],
	"pass_low": ["Ctrl", "LT", "L2"],
	"pedal": ["W or up arrow", "Left stick up", "Left stick up"],
}
## The five receiver buttons in FC.BUTTON_ACTIONS order.
const RECEIVER := ["west", "south", "east", "north", "rb"]


static func style_name(style: int) -> String:
	return ["Keyboard", "Xbox controller", "PlayStation controller"][style]


## Xbox or PlayStation, from what the pad says it is.
static func pad_style(device: int) -> int:
	if is_sony(Input.get_joy_name(device), Input.get_joy_info(device)):
		return Style.PLAYSTATION
	return Style.XBOX


static func is_sony(joy_name: String, info: Dictionary = {}) -> bool:
	if int(info.get("vendor_id", 0)) == SONY_VENDOR:
		return true
	var n := joy_name.to_lower()
	for s: String in SONY_NAMES:
		if n.contains(s):
			return true
	return false


static func style_for(device: int) -> int:
	if device == InputSetup.DEV_KEYBOARD:
		return Style.KEYBOARD
	return pad_style(maxi(device, 0))


static func label(control: String, style: int) -> String:
	var row: Array = NAMES.get(control, [control, control, control])
	return row[clampi(style, 0, 2)]


## The name of a receiver's button (index 0-4).
static func receiver(index: int, style: int) -> String:
	return label(RECEIVER[index], style)
