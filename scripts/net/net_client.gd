class_name NetClient
extends Node
## The connection to the relay server: finds the other player, then carries
## messages to and from him. The protocol is in docs/online/server-prompt.md.
##
## Every message to the other player has a number, and the last few thousand
## are kept. When the connection is lost during a game this connects again by
## itself, and both ends send again whatever did not arrive. So whoever uses
## `message` sees each one once and in order, or is told with `closed` that
## the game is over.

signal welcomed                          # connected, and may host, join or queue
signal hosting(code: String)
signal queued
signal matched(as_host: bool)
signal message(body: PackedByteArray)
signal refused(code: String)             # the server would not: see SAYS
signal peer_dropped(seconds: int)
signal peer_back
signal dropped                           # this end has lost the server during a game, and is trying again
signal back
signal closed(reason: String)            # the room or the game is over
signal offline(why: String)              # there is no connection any more

enum State { OFF, CONNECTING, GREETING, IDLE, WAITING, MATCHED, RESUMING }

const PROTOCOL := 1
const PATH := "/ws"
const CONNECT_FOR := 10.0        # seconds to get through before giving up
const RETRY := 1.0               # and between tries when a game is waiting
const HEARTBEAT := 5.0
const LINGER := 0.5              # seconds between the last word and hanging up: a close that comes with it can swallow it
const BUFFER := 1 << 21          # bytes: room for everything that is kept, all at once
const MOST_PACKETS := 8192
const KEEP := 4096               # messages kept to send again,
const KEEP_BYTES := 1 << 20      # and how much of them at most

## What to tell the person, for each error code and each reason.
const SAYS := {
	"room_not_found": "There is no game with that code. Check it, or ask for a new one.",
	"version_mismatch": "You and the other player have different versions of the game.",
	"unsupported_protocol": "This version of the game is too old or too new for the server.",
	"server_full": "The server is full. Try again in a little while.",
	"rate_limited": "The server closed the connection.",
	"too_many_attempts": "Too many wrong codes. Wait a minute and try again.",
	"peer_left": "The other player left the game.",
	"peer_lost": "The other player lost their connection and did not come back.",
	"expired": "Nobody joined in time, so the game was closed.",
	"lost": "The connection was lost for too long to go on with the game.",
	"no_match": "The connection was lost for too long to go on with the game.",
	"server_shutdown": "The server is restarting. Try again in a few minutes.",
	"left": "You left the game.",
}

var state: int = State.OFF
var url := ""
var compat := ""
var grace := 30

var _ws: WebSocketPeer = null
var _parting: Array = []         # connections being hung up on, as [socket, seconds left]
var _since := 0.0                # seconds in this state
var _token := ""
var _out: Array[PackedByteArray] = []    # sent, and kept: whole frames, numbers and all
var _out_bytes := 0
var _out_n := 0                  # the number of the last one
var _in_n := 0                   # and of the last one received
var _down_for := 0.0             # how long a game has been without its connection
var _greeted := false            # hello has been said on this connection
var _resume_ok := false          # the server has said where it had got to


## What to say about an error code or a reason.
static func words(code: String) -> String:
	return SAYS.get(code, "The game was closed by the server (%s)." % code)


## The address as it has to be, from what somebody typed: "" if it is none.
## A name on its own is a real server, so it has to be a safe connection; a
## computer in the house has no certificate, and does not need one.
static func tidy_url(typed: String) -> String:
	var t := typed.strip_edges()
	for w: Array in [["https://", "wss://"], ["http://", "ws://"]]:
		if t.begins_with(w[0]):
			t = w[1] + t.trim_prefix(w[0])
	if t == "" or t.contains(" "):
		return ""
	if not t.contains("://"):
		var name := t.get_slice("/", 0).get_slice(":", 0)
		var near := name == "localhost" or name.is_valid_ip_address()
		t = ("ws://" if near else "wss://") + t
	if not (t.begins_with("ws://") or t.begins_with("wss://")):
		return ""
	var rest := t.get_slice("://", 1).trim_suffix("/")
	if rest == "" or rest.begins_with("/"):
		return ""
	return t.get_slice("://", 0) + "://" + (rest if rest.contains("/") else rest + PATH)


func in_game() -> bool:
	return state in [State.MATCHED, State.RESUMING]


func open(to: String, p_compat: String) -> void:
	_drop()
	url = to
	compat = p_compat
	_connect(State.CONNECTING)


func host() -> void:
	_tell({"t": "create"})


func join(code: String) -> void:
	_tell({"t": "join", "code": code})


func quick() -> void:
	_tell({"t": "quick"})


func cancel() -> void:
	_tell({"t": "cancel"})


## Ends the game for both, or stops trying to get back to it.
func leave() -> void:
	if state == State.MATCHED:
		_tell({"t": "leave"})
	elif state == State.RESUMING:
		_drop()
		_forget()
		closed.emit("left")


## Hangs up.
func shut() -> void:
	if state == State.MATCHED:
		_tell({"t": "leave"})
	_drop()
	_forget()


func _exit_tree() -> void:
	shut()
	for p: Array in _parting:
		(p[0] as WebSocketPeer).close()
		(p[0] as WebSocketPeer).poll()
	_parting.clear()


func send(body: PackedByteArray) -> void:
	if not in_game():
		return
	_out_n += 1
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, _out_n)
	b.append_array(body)
	_out.append(b)
	_out_bytes += b.size()
	while _out.size() > KEEP or _out_bytes > KEEP_BYTES:
		_out_bytes -= _out[0].size()
		_out.pop_front()
	if state == State.MATCHED:
		_ws.send(b)


# ------------------------------------------------------------------ the socket

func _process(dt: float) -> void:
	for p: Array in _parting.duplicate():
		(p[0] as WebSocketPeer).poll()
		p[1] -= dt
		if p[1] <= 0.0 or (p[0] as WebSocketPeer).get_ready_state() == WebSocketPeer.STATE_CLOSED:
			(p[0] as WebSocketPeer).close()
			(p[0] as WebSocketPeer).poll()
			_parting.erase(p)
	if state == State.OFF:
		return
	_since += dt
	if state == State.RESUMING:
		_down_for += dt
	poll()
	if state in [State.CONNECTING, State.GREETING] and _since > CONNECT_FOR:
		_hung_up()
	elif state == State.RESUMING:
		if _down_for > grace:
			_drop()
			_forget()
			closed.emit("lost")
		elif _ws == null and _since > RETRY or _since > CONNECT_FOR:
			_connect(State.RESUMING)


## Takes in whatever has arrived. The game calls this right before a tick, so
## that nothing waits for the next frame to be drawn.
func poll() -> void:
	if _ws == null:
		return
	_ws.poll()
	while _ws != null and _ws.get_available_packet_count() > 0:
		var b := _ws.get_packet()
		if _ws.was_string_packet():
			_hear(JSON.parse_string(b.get_string_from_utf8()))
		else:
			_receive(b)
	if _ws == null:
		return
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if state == State.CONNECTING:
				_greet(State.GREETING)
			elif state == State.RESUMING and not _greeted:
				_greet(State.RESUMING)
		WebSocketPeer.STATE_CLOSED:
			_hung_up()


func _greet(next: int) -> void:
	_greeted = true
	state = next
	_ws.set_no_delay(true)
	_tell({"t": "hello", "protocol": PROTOCOL, "compat": compat})


func _connect(next: int) -> void:
	state = next
	_since = 0.0
	_greeted = false
	_resume_ok = false
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = BUFFER
	_ws.outbound_buffer_size = BUFFER
	_ws.max_queued_packets = MOST_PACKETS
	_ws.heartbeat_interval = HEARTBEAT
	if _ws.connect_to_url(url) != OK:
		_hung_up()


func _drop() -> void:
	if _ws != null:
		_parting.append([_ws, LINGER])
	_ws = null
	state = State.OFF


func _forget() -> void:
	_token = ""
	_out.clear()
	_out_bytes = 0
	_out_n = 0
	_in_n = 0
	_down_for = 0.0


## The connection has gone. During a game that is not the end of it.
func _hung_up() -> void:
	var was := state
	if _ws != null:
		_ws.close()
	_ws = null
	_since = 0.0
	if was == State.MATCHED:
		state = State.RESUMING
		_down_for = 0.0
		_since = RETRY           # the first try is made at once
		dropped.emit()
	elif was != State.RESUMING:
		state = State.OFF
		offline.emit("Could not reach the server." if was == State.CONNECTING else "The connection to the server was lost.")


func _tell(m: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(m))


func _receive(b: PackedByteArray) -> void:
	if b.size() < 4 or not in_game() or (state == State.RESUMING and not _resume_ok):
		return
	var n := b.decode_u32(0)
	if n <= _in_n:
		return
	if n != _in_n + 1:
		_hung_up()               # something is missing: ask for it again
		return
	_in_n = n
	message.emit(b.slice(4))


func _hear(m: Variant) -> void:
	if not m is Dictionary or not m.get("t") is String:
		return
	match m["t"]:
		"welcome":
			if state == State.RESUMING:
				_tell({"t": "resume", "token": _token, "last_seq": _in_n})
			else:
				state = State.IDLE
				welcomed.emit()
		"room":
			state = State.WAITING
			hosting.emit(str(m.get("code", "")))
		"queued":
			state = State.WAITING
			queued.emit()
		"idle":
			state = State.IDLE
		"matched":
			_forget()
			_token = str(m.get("token", ""))
			grace = clampi(int(m["grace"]), 5, 300) if m.get("grace") is float else 30
			state = State.MATCHED
			matched.emit(m.get("role") == "host")
		"resumed":
			_resume(int(m["last_seq"]) if m.get("last_seq") is float else 0)
		"peer_dropped":
			peer_dropped.emit(int(m["grace"]) if m.get("grace") is float else grace)
		"peer_back":
			peer_back.emit()
		"closed":
			state = State.IDLE
			_forget()
			closed.emit(str(m.get("reason", "")))
		"error":
			_hear_error(str(m.get("code", "")))


func _hear_error(code: String) -> void:
	if state == State.RESUMING:
		if code == "no_match":
			state = State.IDLE
			_forget()
			closed.emit(code)
		return
	refused.emit(code)


func _resume(got: int) -> void:
	if state != State.RESUMING:
		return
	if _out_n - got > _out.size():
		_tell({"t": "leave"})    # it needs something that is not kept any more
		state = State.IDLE
		_forget()
		closed.emit("lost")
		return
	_resume_ok = true
	state = State.MATCHED
	_since = 0.0
	for b: PackedByteArray in _out.slice(_out.size() - (_out_n - got)):
		_ws.send(b)
	back.emit()
