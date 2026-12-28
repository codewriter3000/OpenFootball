extends SceneTree
## A small stand-in for the relay server, for trying online games on one
## machine or at home, and for the tests. It speaks the protocol in
## docs/online/server-prompt.md but has none of its limits or protections: do
## not put it on the internet.
##
##   godot --headless -s tests/stub_relay.gd -- --port=8080
##
## Then start the game twice with `-- --server=localhost:8080`.
##
## For the tests: --cut=N hangs up on the guest, without a word, each time N
## more messages have gone through (at most --cuts=N times), and --late=MS holds
## every message back that long.

const LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"

class Conn:
	var tcp: StreamPeerTCP
	var ws := WebSocketPeer.new()
	var compat := ""
	var greeted := false
	var room := ""
	var queued := false
	var side: Seat = null

	func tell(m: Dictionary) -> void:
		ws.send_text(JSON.stringify(m))

	func idle() -> bool:
		return greeted and room == "" and not queued and side == null

## One player's place in a match.
class Seat:
	var conn: Conn = null
	var other: Seat = null
	var token := ""
	var host := false
	var got := 0                 # the highest number received from him
	var kept: Array[PackedByteArray] = []    # everything sent to him
	var gone := 0.0              # seconds left to come back, when he has dropped

var server := TCPServer.new()
var conns: Array[Conn] = []
var sides := {}                  # token -> Seat
var late := 0
var cut := 0
var cuts := 1000
var held: Array = []             # [when, Seat, frame]
var passed := 0


func _initialize() -> void:
	var port := 8080
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.trim_prefix("--port="))
		elif a.begins_with("--cut="):
			cut = int(a.trim_prefix("--cut="))
		elif a.begins_with("--cuts="):
			cuts = int(a.trim_prefix("--cuts="))
		elif a.begins_with("--late="):
			late = int(a.trim_prefix("--late="))
	Engine.max_fps = 1000
	if server.listen(port) != OK:
		print("RELAY could not listen on port %d" % port)
		quit(1)
		return
	print("RELAY on port %d" % port)


func _process(dt: float) -> bool:
	while server.is_connection_available():
		var c := Conn.new()
		c.tcp = server.take_connection()
		c.tcp.set_no_delay(true)
		c.ws.inbound_buffer_size = 1 << 21
		c.ws.outbound_buffer_size = 1 << 21
		c.ws.max_queued_packets = 8192
		c.ws.accept_stream(c.tcp)
		conns.append(c)
	for c: Conn in conns.duplicate():
		c.ws.poll()
		while c.ws.get_available_packet_count() > 0:      # what came before a close still counts
			var b := c.ws.get_packet()
			if c.ws.was_string_packet():
				_control(c, JSON.parse_string(b.get_string_from_utf8()))
			else:
				_match_message(c, b)
		if c.ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_lost(c)
	while not held.is_empty() and held[0][0] <= Time.get_ticks_msec():
		var h: Array = held.pop_front()
		_deliver(h[1], h[2])
	for s: Seat in sides.values():
		if s.conn == null:
			s.gone -= dt
			if s.gone <= 0.0:
				_end(s, "peer_lost", "peer_lost")
				break
	return false


func _lost(c: Conn) -> void:
	conns.erase(c)
	if c.side != null and c.side.conn == c:
		c.side.conn = null
		c.side.gone = 30.0
		if c.side.other.conn != null:
			c.side.other.conn.tell({"t": "peer_dropped", "grace": 30})


func _end(s: Seat, his: String, others: String) -> void:
	for x: Array in [[s, his], [s.other, others]]:
		var side: Seat = x[0]
		sides.erase(side.token)
		if side.conn != null:
			side.conn.side = null
			side.conn.tell({"t": "closed", "reason": x[1]})
	held = held.filter(func(h: Array) -> bool: return h[1] != s and h[1] != s.other)
	var o := s.other
	s.other = null
	o.other = null


func _pair(host: Conn, guest: Conn) -> void:
	var a := Seat.new()
	var b := Seat.new()
	a.other = b
	b.other = a
	a.host = true
	for x: Array in [[a, host], [b, guest]]:
		var s: Seat = x[0]
		s.conn = x[1]
		s.token = Crypto.new().generate_random_bytes(16).hex_encode()
		sides[s.token] = s
		s.conn.side = s
		s.conn.room = ""
		s.conn.queued = false
		s.conn.tell({"t": "matched", "role": "host" if s.host else "guest", "token": s.token, "grace": 30})


func _control(c: Conn, m: Variant) -> void:
	if not m is Dictionary or not m.get("t") is String:
		c.tell({"t": "error", "code": "bad_message", "message": ""})
		c.ws.close()
		return
	match m["t"]:
		"hello":
			c.greeted = true
			c.compat = str(m.get("compat"))
			c.tell({"t": "welcome", "protocol": 1})
		"create" when c.idle():
			for i in 6:
				c.room += LETTERS[randi() % LETTERS.length()]
			print("ROOM %s" % c.room)
			c.tell({"t": "room", "code": c.room})
		"join" when c.idle():
			for h: Conn in conns:
				if h.room != "" and h.room == str(m.get("code")).to_upper():
					if h.compat != c.compat:
						c.tell({"t": "error", "code": "version_mismatch", "message": ""})
					else:
						_pair(h, c)
					return
			c.tell({"t": "error", "code": "room_not_found", "message": ""})
		"quick" when c.idle():
			for h: Conn in conns:
				if h.queued and h.compat == c.compat:
					_pair(h, c)
					return
			c.queued = true
			c.tell({"t": "queued"})
		"cancel":
			if c.room != "" or c.queued:
				c.room = ""
				c.queued = false
				c.tell({"t": "idle"})
		"leave":
			if c.side != null:
				_end(c.side, "left", "peer_left")
		"resume" when c.idle():
			var s: Seat = sides.get(str(m.get("token")))
			if s == null:
				c.tell({"t": "error", "code": "no_match", "message": ""})
				return
			if s.conn != null:
				s.conn.side = null
				s.conn.ws.close(4001)
			elif s.other.conn != null:
				s.other.conn.tell({"t": "peer_back"})
			s.conn = c
			c.side = s
			c.tell({"t": "resumed", "last_seq": s.got})
			for b: PackedByteArray in s.kept.slice(int(m.get("last_seq", 0))):
				c.ws.send(b)
			print("RESUMED %s" % ("host" if s.host else "guest"))
		_:
			c.tell({"t": "error", "code": "bad_state", "message": ""})


func _match_message(c: Conn, b: PackedByteArray) -> void:
	var s := c.side
	if s == null or b.size() < 4 or b.decode_u32(0) <= s.got:
		return
	if b.decode_u32(0) != s.got + 1:
		print("GAP after %d" % s.got)
		_end(s, "bad_seq", "bad_seq")
		return
	s.got += 1
	if late > 0:
		held.append([Time.get_ticks_msec() + late, s.other, b])
	else:
		_deliver(s.other, b)
	passed += 1
	if cut > 0 and passed % cut == 0 and cuts > 0:
		var guest := s.other if s.host else s
		if guest.conn != null:
			cuts -= 1
			print("CUT after %d messages" % passed)
			guest.conn.tcp.disconnect_from_host()


func _deliver(to: Seat, b: PackedByteArray) -> void:
	to.kept.append(b)
	if to.conn != null:
		to.conn.ws.send(b)
