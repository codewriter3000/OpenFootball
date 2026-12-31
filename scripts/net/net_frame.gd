class_name NetFrame
extends RefCounted
## What one person's hands were doing on one tick of an online game, and the
## play he called on it if he did. This is all that crosses the network while
## the ball is in play; see NetSession.
##
## The sticks are rounded to whole numbers before anybody uses them, on the
## machine they were read on as well: both matches have to be given exactly
## the same thing.

## The actions a match can ask about. The place in this list is the bit, so
## both players need the same list; NetSession.compat sees to that.
const ACTIONS: Array[String] = [
	"move_left", "move_right", "move_up", "move_down", "sprint",
	"btn_west", "btn_south", "btn_east", "btn_north", "btn_rb",
	"snap", "confirm", "juke_left", "juke_right", "show_art", "ratings", "flip", "keep", "pitch",
	"pass_high", "pass_low", "strafe", "throw_away", "designer_prev", "designer_next", "timeout",
]
const STEPS := 127.0             # a stick pushed all the way
const SIZE := 13                 # bytes, without a call
const MAX_CALL := 200            # and the longest id one may have, in bytes
const PAD := 1
const CALL := 2
const FLIPPED := 4
const CHEW := 8

static var _bits := {}

var held := 0
var pressed := 0
var move := Vector2i.ZERO
var rs := Vector2i.ZERO
var pad := false                 # he is on a gamepad
var play := ""                   # the id of the play or the defense he has called
var flipped := false             # and whether he wants it the other way round
var chew := false                # and whether he is chewing the clock


static func bit(action: String) -> int:
	if _bits.is_empty():
		for i in ACTIONS.size():
			_bits[ACTIONS[i]] = 1 << i
	return _bits.get(action, 0)


## Reads a device as it is this tick.
static func read(from: HumanInput) -> NetFrame:
	var f := NetFrame.new()
	for a: String in ACTIONS:
		if from._held(a):
			f.held |= bit(a)
		if from._pressed(a):
			f.pressed |= bit(a)
	f.move = _whole(from._stick("move"))
	f.rs = _whole(from._stick("rs"))
	f.pad = from.using_gamepad
	return f


static func _whole(v: Vector2) -> Vector2i:
	return Vector2i(roundi(clampf(v.x, -1.0, 1.0) * STEPS), roundi(clampf(v.y, -1.0, 1.0) * STEPS))


func stick(which: String) -> Vector2:
	return (Vector2(move if which == "move" else rs) / STEPS).limit_length(1.0)


func to_bytes() -> PackedByteArray:
	var id := play.to_utf8_buffer()
	var b := PackedByteArray()
	b.resize(SIZE)
	b[0] = (PAD if pad else 0) | (CALL if play != "" else 0) | (FLIPPED if flipped else 0) | (CHEW if chew else 0)
	b.encode_u32(1, held)
	b.encode_u32(5, pressed)
	b.encode_s8(9, move.x)
	b.encode_s8(10, move.y)
	b.encode_s8(11, rs.x)
	b.encode_s8(12, rs.y)
	b.append_array(id)
	return b


## The frame in `b` from byte `at` to its end, or null if it is not one.
static func from_bytes(b: PackedByteArray, at: int = 0) -> NetFrame:
	var more := b.size() - at - SIZE
	if more < 0 or more > MAX_CALL:
		return null
	var f := NetFrame.new()
	var flags := b[at]
	if (flags & CALL != 0) != (more > 0):
		return null
	f.pad = flags & PAD != 0
	f.flipped = flags & FLIPPED != 0
	f.chew = flags & CHEW != 0
	f.held = b.decode_u32(at + 1)
	f.pressed = b.decode_u32(at + 5)
	f.move = Vector2i(b.decode_s8(at + 9), b.decode_s8(at + 10))
	f.rs = Vector2i(b.decode_s8(at + 11), b.decode_s8(at + 12))
	if more > 0:
		f.play = b.slice(at + SIZE).get_string_from_utf8()
	return f
