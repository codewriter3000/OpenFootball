class_name NetSession
extends Node
## Plays one game between two machines. Each runs the whole match. All that
## goes between them is what the two people did on each tick (NetFrame), and
## neither match takes a tick until it has both people's: they stay in step
## because they are given the same thing, from the same start.
##
## So that nobody has to wait for the network on every tick, what a person
## does now counts a few ticks from now (`delay`), which gives it time to get
## there. When something is late the match stands still until it comes.
##
## The host is player one of the pair. He says how the game is set up, and
## sends a Checkpoint at every huddle, which the guest's match is held to.
##
## This class knows nothing about sockets: whoever owns it sends what comes
## out of `outgoing` and puts what arrives into `receive`. It relies on every
## message arriving once and in order (see NetClient).

signal outgoing(message: PackedByteArray)
signal ready_to_start(config: Dictionary)      # {seed, quarter, host_team, delay}
signal failed(why: String)

enum Msg { HELLO = 1, PING, PONG, START, FRAME, CHECK }

const DT := 1.0 / 60.0
const PROTOCOL := 1              # the relay's: docs/online/server-prompt.md
const PINGS := 8
const LEAST_DELAY := 2
const MOST_DELAY := 18           # ticks: with more than 300 ms to go, it stands still now and then instead
const SPARE := 2                 # ticks over what the network seems to need
const KEEP := 900                # ticks of input kept to play again after a checkpoint
const AHEAD := 600               # more than this ahead of the match, a frame is nonsense
const MAX_BOOK := 1 << 20        # bytes of a playbook's text,
const MAX_PACKED := 128 * 1024   # and of the same compressed
const QUARTERS := [60.0, 900.0]  # seconds: the least and the most

var host := false
var settings := {"quarter": 300.0, "host_team": 0}      # what the host has chosen
var my_book := ""                # the text of this person's playbook file
var their_book := ""
var delay := 4
var game: FootballMatch
var pad: HumanInput              # the device at this machine
var mine: NetInput
var theirs: NetInput
var muted := false               # a menu is up: his buttons are not for the game
var tick := 0                    # the next one the match will take
var stalled := 0                 # how many times running it could not
var fixes := 0                   # how often the guest has had to take the host's checkpoint
var waiting := false             # something is on before the game: hears the other side, but takes no ticks
var manual := false              # tests call `advance` themselves
var before_tick := Callable()    # called first on every tick: fetches what has arrived

var _heard := false              # their hello has come
var _started := false
var _pings := {}                 # number -> when it was sent, in microseconds
var _trips: Array[float] = []    # how long each took to come back, in milliseconds
var _ping_n := 0
var _my_frames := {}             # tick -> NetFrame
var _their_frames := {}
var _sent_to := 0                # frames have been sent for every tick before this
var _late_presses := 0           # pressed while the match stood still
var _checks := {}                # tick -> the host's checkpoint, until the guest gets there
var _my_checks := {}             # tick -> the guest's own
var _settled := false            # this tick ended at a moment a checkpoint can be taken


## Two games can only be played together if this is the same for both.
static func compat() -> String:
	var v := Engine.get_version_info()
	return "%s/%d.%d.%d" % [ProjectSettings.get_setting("application/config/version", "0"), v["major"], v["minor"], v["patch"]]


# ------------------------------------------------------------------ before the game

## The two have been put together: say hello, and see how far away he is.
func open(as_host: bool) -> void:
	host = as_host
	var text := my_book.to_utf8_buffer()
	var packed := text.compress(FileAccess.COMPRESSION_GZIP) if not text.is_empty() else PackedByteArray()
	if text.size() > MAX_BOOK or packed.size() > MAX_PACKED:
		push_warning("Your playbook is too big to take to an online game, so you have the built-in plays only.")
		my_book = ""
		packed = PackedByteArray()
	_send(Msg.HELLO, packed)
	if host:
		_ping()


func _ping() -> void:
	_ping_n += 1
	_pings[_ping_n] = Time.get_ticks_usec()
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, _ping_n)
	_send(Msg.PING, b)


func _send(kind: int, body: PackedByteArray) -> void:
	var b := PackedByteArray([kind])
	b.append_array(body)
	outgoing.emit(b)


func _fail(why: String) -> void:
	failed.emit(why)


func receive(b: PackedByteArray) -> void:
	if b.is_empty():
		return
	match b[0]:
		Msg.HELLO:
			_hear_hello(b.slice(1))
		Msg.PING:
			_send(Msg.PONG, b.slice(1))
		Msg.PONG:
			_hear_pong(b)
		Msg.START:
			_hear_start(b.slice(1))
		Msg.FRAME:
			_hear_frame(b)
		Msg.CHECK:
			if not host and b.size() > 5 and b.size() <= Checkpoint.MAX_BYTES:
				var at := b.decode_u32(1)
				if at < tick + AHEAD:
					_checks[at] = b.slice(5)
					_compare()


func _hear_hello(packed: PackedByteArray) -> void:
	if _heard:
		return
	if packed.size() > MAX_PACKED:
		_fail("The other player's playbook could not be read.")
		return
	if not packed.is_empty():
		their_book = packed.decompress_dynamic(MAX_BOOK, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		if their_book == "":
			_fail("The other player's playbook could not be read.")
			return
	_heard = true
	_try_start()


func _hear_pong(b: PackedByteArray) -> void:
	if b.size() != 5 or not _pings.has(b.decode_u32(1)):
		return
	var n := b.decode_u32(1)
	_trips.append((Time.get_ticks_usec() - int(_pings[n])) / 1000.0)
	_pings.erase(n)
	if _trips.size() < PINGS:
		_ping()
	else:
		_try_start()


## The delay that hides a trip there and back of this many milliseconds.
static func delay_for(trips: Array[float]) -> int:
	var sorted := trips.duplicate()
	sorted.sort()
	# One of the slower ones: the network has to keep up most of the time.
	var usual: float = sorted[int(sorted.size() * 0.75)] if not sorted.is_empty() else 0.0
	return clampi(ceili(usual * 0.5 / (DT * 1000.0)) + SPARE, LEAST_DELAY, MOST_DELAY)


func _try_start() -> void:
	if not host or _started or not _heard or _trips.size() < PINGS:
		return
	_started = true
	var c := {
		"seed": randi(), "quarter": float(settings["quarter"]), "host_team": int(settings["host_team"]),
		"delay": delay_for(_trips),
	}
	_send(Msg.START, var_to_bytes(c))
	delay = c["delay"]
	ready_to_start.emit(c)


func _hear_start(b: PackedByteArray) -> void:
	if host or _started:
		return
	var c: Variant = bytes_to_var(b) if b.size() < 1024 else null
	if not _heard or not c is Dictionary or not (c.get("seed") is int and c.get("quarter") is float and c.get("host_team") is int and c.get("delay") is int) \
			or not (c["quarter"] >= QUARTERS[0] and c["quarter"] <= QUARTERS[1]) or c["host_team"] not in [0, 1] \
			or c["delay"] < LEAST_DELAY or c["delay"] > MOST_DELAY:
		_fail("The other player's game sent settings that make no sense.")
		return
	_started = true
	delay = c["delay"]
	ready_to_start.emit(c)


## Makes the match both machines are going to play, not yet in the tree.
func make_match(c: Dictionary) -> FootballMatch:
	game = FootballMatch.new()
	game.name = "Match"
	game.manual_step = true
	game.rng.seed = c["seed"]
	game.teams = Teams.both(game.rng)
	game.rules = GameState.new(c["quarter"], game.rng.randi() % 2)
	mine = NetInput.new()
	mine.take_book(my_book)
	mine.device_input = pad
	theirs = NetInput.new()
	theirs.take_book(their_book)
	theirs.tint = Color(0.3, 0.85, 1.0)
	var my_team: int = c["host_team"] if host else 1 - int(c["host_team"])
	game.controllers[my_team] = mine
	game.controllers[1 - my_team] = theirs
	game.viewer = mine
	game.state_changed.connect(func(_s: int) -> void: _settled = true)
	return game


# ------------------------------------------------------------------ the game

func _physics_process(_dt: float) -> void:
	if manual or game == null or not game.is_inside_tree():
		return
	if before_tick.is_valid():
		before_tick.call()
	if game != null and not manual and not waiting:       # what arrived may have ended it
		advance(NetFrame.read(pad) if pad != null and not muted else NetFrame.new())


## One tick of real time: sends what the person is doing, and moves the match
## on by a tick if it can be. False while it has to wait.
func advance(now: NetFrame) -> bool:
	if _sent_to <= tick + delay:
		now.pressed |= _late_presses
		_late_presses = 0
		mine.post(now)
		if _sent_to == 0:
			# Nobody can have done anything yet on the first few ticks.
			while _sent_to < delay:
				_say(NetFrame.new())
		_say(now)
	else:
		_late_presses |= now.pressed      # do not lose a tap to a hiccup
	if not _their_frames.has(tick):
		stalled += 1
		return false
	stalled = 0
	_step()
	_compare()
	return true


func _say(f: NetFrame) -> void:
	_my_frames[_sent_to] = f
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, _sent_to)
	b.append_array(f.to_bytes())
	_send(Msg.FRAME, b)
	_sent_to += 1


func _hear_frame(b: PackedByteArray) -> void:
	if b.size() < 5:
		return
	var at := b.decode_u32(1)
	var f := NetFrame.from_bytes(b, 5)
	if f == null or at < tick or at > tick + AHEAD or _their_frames.has(at):
		return
	_their_frames[at] = f


func _step() -> void:
	mine.take(_my_frames[tick])
	theirs.take(_their_frames[tick])
	_settled = false
	game.step(DT)
	if _settled and Checkpoint.can_take(game):
		var c := Checkpoint.take(game)
		if host:
			var b := PackedByteArray()
			b.resize(4)
			b.encode_u32(0, tick)
			b.append_array(c)
			_send(Msg.CHECK, b)
		else:
			_my_checks[tick] = c
	tick += 1
	_my_frames.erase(tick - KEEP)
	_their_frames.erase(tick - KEEP)


## The guest: holds his match to the host's checkpoints. When one is not what
## he had at that moment he goes back to it and plays what came after again.
func _compare() -> void:
	if game == null or _checks.is_empty():
		return
	var due: Array = _checks.keys().filter(func(t: int) -> bool: return t < tick)
	if due.is_empty():
		return
	due.sort()
	for at: int in due:
		var theirs_then: PackedByteArray = _checks[at]
		_checks.erase(at)
		if _my_checks.get(at) == theirs_then:
			continue
		_go_back_to(at, theirs_then)
	var last: int = due.back()
	for at: int in _my_checks.keys():
		if at <= last:
			_my_checks.erase(at)


func _go_back_to(at: int, c: PackedByteArray) -> void:
	var now := tick
	if at + 1 < now and not (_my_frames.has(at + 1) and _their_frames.has(at + 1)):
		return           # too long ago; the next one will do
	if not Checkpoint.restore(game, c):
		push_warning("A checkpoint from the host could not be used.")
		return
	fixes += 1
	for t: int in _my_checks.keys():
		if t > at:
			_my_checks.erase(t)
	tick = at + 1
	while tick < now:
		_step()
