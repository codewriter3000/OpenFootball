class_name NetInput
extends HumanInput
## One person in an online game, on his own machine and on the other one. It
## answers everything HumanInput does, by the same rules, but out of the
## NetFrame that NetSession puts in `frame` before each tick and never from a
## device. Both teams have one on both machines, so the two matches cannot
## tell who is sitting where.

var frame := NetFrame.new()
var device_input: HumanInput = null      # the real device, when this is the person at this machine
var book := CustomPlaybook.new("")       # the plays he has made
var offense := {}                        # id -> every play he can call,
var defense := {}                        # and every defensive call
var outbox := {}                         # a call on its way into the next frame: {id, flipped}
var _chew_wish := false                  # he has asked to chew the clock; goes out with his next call
var _turned := {}                        # id -> the same play the other way round
var _sent := false                       # it is in a frame, but the match has not come to that yet


func _ready() -> void:
	set_process_input(false)


func _input(_e: InputEvent) -> void:
	pass


## Takes his playbook, as the text of its file. Both machines make his plays
## out of this same text, his own as well.
func take_book(text: String) -> void:
	book.load_text(text)
	for p: PlayData in OffensePlaybook.with_saved(book.play_data()) + OffensePlaybook.special_teams().values():
		offense[p.id] = p
	for d: DefPlayData in DefensePlaybook.with_saved(book.def_play_data()) + DefensePlaybook.special_teams().values():
		defense[d.id] = d


func take(f: NetFrame) -> void:
	frame = f
	using_gamepad = f.pad
	if f.play != "":
		_sent = false
		chewing = f.chew


# ------------------------------------------------------------------ the device

func _pressed(action: String) -> bool:
	return frame.pressed & NetFrame.bit(action) != 0


func _held(action: String) -> bool:
	return frame.held & NetFrame.bit(action) != 0


func _stick(which: String) -> Vector2:
	return frame.stick(which)


## The buttons are named after what is in his hands now, not a moment ago.
func style() -> int:
	return device_input.style() if device_input != null else super()


func felt_contact(strength: float) -> void:
	if device_input != null:
		device_input.felt_contact(strength)


# ------------------------------------------------------------------ calling plays

func choose_play(_g: FootballMatch, p: PlayData) -> void:
	outbox = {"id": p.id, "flipped": p.flipped}


func choose_defense(_g: FootballMatch, d: DefPlayData) -> void:
	outbox = {"id": d.id, "flipped": false}


func wants_chew() -> bool:
	return _chew_wish


func set_chew(on: bool) -> void:
	_chew_wish = on


func has_chosen() -> bool:
	return _sent or not outbox.is_empty()


## Moves a call that is waiting into the frame that is about to be sent.
func post(f: NetFrame) -> void:
	if outbox.is_empty():
		return
	f.play = outbox["id"]
	f.flipped = outbox["flipped"]
	f.chew = _chew_wish
	outbox = {}
	_sent = true


func pick_play(_g: FootballMatch) -> PlayData:
	return play_of(frame.play, frame.flipped) if frame.play != "" else null


func pick_defense(_g: FootballMatch) -> DefPlayData:
	return defense.get(frame.play)


## His play with this id, one way round or the other, or null.
func play_of(id: String, flipped: bool) -> PlayData:
	var p: PlayData = offense.get(id)
	if p == null or p.flipped == flipped:
		return p
	if not _turned.has(id):
		_turned[id] = p.mirrored()
	return _turned[id]


## Whether this very play came from play_of.
func owns_play(p: PlayData) -> bool:
	return p != null and (offense.get(p.id) == p or _turned.get(p.id) == p)


func owns_defense(d: DefPlayData) -> bool:
	return d != null and defense.get(d.id) == d


# ------------------------------------------------------------------ checkpoints

## What he is in the middle of that lasts from one play to the next.
func habits() -> Dictionary:
	return {"hold": PackedFloat64Array(_hold), "rs_moving": _rs_moving, "rs_armed": _rs_armed, "keep": _keep, "chewing": chewing}


func set_habits(d: Dictionary) -> void:
	_hold.assign(Array(d["hold"] as PackedFloat64Array))
	_rs_moving = d["rs_moving"]
	_rs_armed = d["rs_armed"]
	_keep = d["keep"]
	chewing = d["chewing"]
	menu.close()
