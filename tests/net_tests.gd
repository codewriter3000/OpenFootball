extends SceneTree
## Tests for online games. Two whole sessions are joined by a link that is
## late by a different amount every time, both people press buttons at random,
## and the two matches have to be the same on every tick. No window or server
## needed; the server side of it is in online_smoke.gd.
##
##   godot --headless -s tests/net_tests.gd
##   godot --headless -s tests/net_tests.gd -- --only=test_games_stay_in_step --seed=5 --games=1
##
## Exits non-zero if anything fails.

const TESTS: Array[String] = [
	"test_frames", "test_bad_frames", "test_messages_are_checked", "test_bad_checkpoints", "test_delay",
	"test_taps_survive_a_stall", "test_books_are_exchanged", "test_what_the_defense_sees", "test_urls",
	"test_a_checkpoint_is_the_whole_state", "test_a_guest_who_drifts_is_put_right", "test_games_stay_in_step",
]

var _checks := 0
var _failures: Array[String] = []
var _current := ""
var _seed := 1
var _games := 2


func _initialize() -> void:
	var only: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only.assign(Array(a.trim_prefix("--only=").split(",", false)))
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--games="):
			_games = int(a.trim_prefix("--games="))
	InputSetup.ensure()
	var ran := 0
	for t: String in TESTS:
		if only.is_empty() or t in only:
			_current = t
			ran += 1
			var began := Time.get_ticks_msec()
			call(t)
			print("%s %.1f s" % [t, (Time.get_ticks_msec() - began) / 1000.0])
	if ran < maxi(only.size(), 1):
		_failures.append("no test of one of those names")
	print("%d checks, %d failed" % [_checks, _failures.size()])
	for f: String in _failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failures.append("%s: %s" % [_current, what])


# ------------------------------------------------------------------ two machines

## Somebody pressing buttons, sensibly enough for a game to go somewhere.
class Hands:
	var rng := RandomNumberGenerator.new()
	var stick := Vector2i.ZERO
	var held := 0

	func frame(s: NetSession) -> NetFrame:
		var f := NetFrame.new()
		var g := s.game
		var me := s.mine
		if g.state == FootballMatch.State.PLAY_CALL:
			if g.state_t > 0.5 and not me.has_chosen() and rng.randf() < 0.1:
				_choose(g, me)
			if rng.randf() < 0.002:
				f.pressed |= NetFrame.bit("timeout")
			return f
		if rng.randf() < 0.06:
			stick = Vector2i(rng.randi_range(-127, 127), rng.randi_range(-40, 127))
		if rng.randf() < 0.05:
			held = 0
			for a: String in NetFrame.ACTIONS:
				if rng.randf() < 0.12:
					held |= NetFrame.bit(a)
					f.pressed |= NetFrame.bit(a)
		f.held = held
		f.move = stick
		f.rs = Vector2i(rng.randi_range(-127, 127), 0) if rng.randf() < 0.02 else Vector2i.ZERO
		f.pad = rng.randf() < 0.5
		if g.state != FootballMatch.State.LIVE and rng.randf() < 0.05:
			f.pressed |= NetFrame.bit("snap") | NetFrame.bit("confirm")
		elif g.kicking != null and rng.randf() < 0.08:
			f.pressed |= NetFrame.bit("snap")
		return f

	func _choose(g: FootballMatch, me: NetInput) -> void:
		if g.input == me and g.pending_play == null:
			var kicks := g.offered_specials()
			var list: Array[PlayData] = kicks if g.only_kicks() or (not kicks.is_empty() and rng.randf() < 0.7) else g.allowed_plays(g.plays)
			var p := list[rng.randi() % list.size()]
			me.choose_play(g, p.mirrored() if rng.randf() < 0.5 else p)
		elif g.def_input == me and g.pending_play != null:
			var against := g.offered_against()
			var calls: Array[DefPlayData] = against if not against.is_empty() and g.pending_play.unit != "" else g.allowed_calls(g.user_def_plays)
			me.choose_defense(g, calls[rng.randi() % calls.size()])


## Two sessions and the wire between them.
class Pair:
	var tree: SceneTree
	var ends: Array[NetSession] = []
	var hands: Array[Hands] = []
	var wires: Array = [[], []]          # what is on its way to each: [when, message]
	var now := 0
	var late := RandomNumberGenerator.new()
	var worst := 0                       # ticks a message takes at most
	var prints: Array[Dictionary] = [{}, {}]
	var why := ""
	var hiccup := 0.0                    # how often one of the machines misses a tick

	func _init(p_tree: SceneTree, seed_value: int, p_worst: int, quarter: float, books: Array[String] = ["", ""]) -> void:
		tree = p_tree
		worst = p_worst
		late.seed = seed_value
		for i in 2:
			var s := NetSession.new()
			s.manual = true
			s.my_book = books[i]
			s.settings = {"quarter": quarter, "host_team": seed_value % 2}
			s.outgoing.connect(_post.bind(1 - i))
			s.failed.connect(func(w: String) -> void: why = w)
			s.ready_to_start.connect(_begin.bind(s, seed_value))
			ends.append(s)
			var h := Hands.new()
			h.rng.seed = seed_value * 10 + i
			hands.append(h)
		for i in 2:
			ends[i].open(i == 0)

	func _post(m: PackedByteArray, to: int) -> void:
		var last: int = wires[to].back()[0] if not wires[to].is_empty() else 0
		wires[to].append([maxi(last, now + late.randi_range(0, worst)), m])      # late, but in order

	func _begin(c: Dictionary, s: NetSession, seed_value: int) -> void:
		c = c.duplicate()
		c["seed"] = seed_value * 7919
		s.delay = maxi(2, worst - 1)     # not always enough: some messages have to be waited for
		var g := s.make_match(c)
		g.visual = false
		g.break_time = 0.2
		g.post_time = 0.3
		tree.root.add_child(g)
		g.setup()
		g.plays.assign(s.mine.offense.values().filter(func(p: PlayData) -> bool: return not p.is_special() and p.unit == ""))

	func deliver() -> void:
		for i in 2:
			while not wires[i].is_empty() and wires[i][0][0] <= now:
				ends[i].receive(wires[i].pop_front()[1])

	## One tick of real time on both machines.
	func run(record: bool = true) -> void:
		now += 1
		deliver()
		for i in 2:
			var s := ends[i]
			if s.game == null or late.randf() < hiccup:
				continue
			if s.advance(hands[i].frame(s)) and record:
				prints[i][s.tick] = Checkpoint.fingerprint(s.game)

	func over() -> bool:
		return ends.all(func(s: NetSession) -> bool: return s.game != null and s.game.state == FootballMatch.State.GAME_OVER)

	## The first tick on which the two were not the same, or -1.
	func first_difference(from: int = 0) -> int:
		var ticks: Array = prints[0].keys()
		for t: int in ticks:
			if t >= from and prints[1].has(t) and prints[0][t] != prints[1][t]:
				return t
		return -1

	func done() -> void:
		for s: NetSession in ends:
			if s.game != null:
				tree.root.remove_child(s.game)
				s.game.free()
			s.free()


func _pair(seed_value: int, worst: int, quarter: float, books: Array[String] = ["", ""]) -> Pair:
	var p := Pair.new(self, seed_value, worst, quarter, books)
	for n in 400:
		if p.ends[0].game != null and p.ends[1].game != null:
			break
		p.now += 1
		p.deliver()
	return p


# ------------------------------------------------------------------ messages

func test_frames() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for n in 300:
		var f := NetFrame.new()
		f.held = rng.randi() & 0x3ffffff
		f.pressed = rng.randi() & 0x3ffffff
		f.move = Vector2i(rng.randi_range(-127, 127), rng.randi_range(-127, 127))
		f.rs = Vector2i(rng.randi_range(-127, 127), rng.randi_range(-127, 127))
		f.pad = rng.randf() < 0.5
		f.play = ["", "own:Trips Left/Smash é", "special.punt"][n % 3]
		f.flipped = f.play != "" and rng.randf() < 0.5
		f.chew = rng.randf() < 0.5
		var b := f.to_bytes()
		var back := NetFrame.from_bytes(b)
		_ok(back != null and back.to_bytes() == b and back.play == f.play and back.move == f.move and back.rs == f.rs and back.held == f.held and back.pressed == f.pressed and back.pad == f.pad and back.flipped == f.flipped and back.chew == f.chew, "a frame arrives as it was sent")
	_ok(NetFrame.ACTIONS.size() <= 32, "there is a bit for every action")
	var known: Array = InputSetup.ACTIONS.map(func(a: Array) -> String: return a[0])
	for a: String in NetFrame.ACTIONS:
		_ok(a in known, "%s is a real action" % a)
	var f := NetFrame.new()
	f.move = Vector2i(127, 127)
	_ok(f.stick("move").length() <= 1.0001, "a stick is never pushed further than all the way")
	# Every device question HumanInput asks has to have a bit.
	var re := RegEx.create_from_string("_(?:pressed|held)\\(\"(\\w+)\"\\)")
	for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://scripts/input/human_input.gd")):
		_ok(m.get_string(1) in NetFrame.ACTIONS, "%s is sent" % m.get_string(1))
	for a: String in FC.BUTTON_ACTIONS:
		_ok(a in NetFrame.ACTIONS, "%s is sent" % a)


func test_bad_frames() -> void:
	_ok(NetFrame.from_bytes(PackedByteArray()) == null, "nothing is not a frame")
	var b := NetFrame.new().to_bytes()
	_ok(NetFrame.from_bytes(b.slice(0, 12)) == null, "nor is half of one")
	b.append(65)
	_ok(NetFrame.from_bytes(b) == null, "nor one with something after it that it does not mention")
	b = NetFrame.new().to_bytes()
	b[0] = NetFrame.CALL
	_ok(NetFrame.from_bytes(b) == null, "nor one that promises a call and has none")
	b.resize(NetFrame.SIZE + NetFrame.MAX_CALL + 1)
	_ok(NetFrame.from_bytes(b) == null, "nor one with a call as long as your arm")
	for p: Variant in OffensePlaybook.for_people() + DefensePlaybook.for_people():
		_ok(String(p.id).to_utf8_buffer().size() <= NetFrame.MAX_CALL, "%s fits in a frame" % p.id)
	# The longest a play of one's own can be called.
	var long := CustomPlaybook.key("own", "W".repeat(CustomPlaybook.MAX_NAME), "W".repeat(CustomPlaybook.MAX_NAME))
	_ok((CustomPlaybook.OWN_ID + long).length() * 3 <= NetFrame.MAX_CALL, "and so does any made in the designer (%d letters)" % long.length())


## Whatever arrives, nothing breaks and the match stands.
func test_messages_are_checked() -> void:
	var p := _pair(3, 1, 60.0)
	for n in 300:
		p.run()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for s: NetSession in p.ends:
		var tick := s.tick
		var before := Checkpoint.fingerprint(s.game)
		for n in 2000:
			var junk := PackedByteArray([rng.randi_range(0, 8)])
			for k in rng.randi_range(0, 40):
				junk.append(rng.randi() & 255)
			s.receive(junk)
		s.receive(PackedByteArray())
		_ok(s.tick == tick and Checkpoint.fingerprint(s.game) == before, "junk does not move the match")
		_ok(s._their_frames.size() < NetSession.KEEP + NetSession.AHEAD, "and does not pile up")
	p.done()
	for bad: Variant in [null, 7, {}, {"seed": 1, "quarter": 300.0, "host_team": 2, "delay": 4}, {"seed": 1, "quarter": NAN, "host_team": 0, "delay": 4},
			{"seed": 1, "quarter": 1e9, "host_team": 0, "delay": 4}, {"seed": 1, "quarter": 300.0, "host_team": 0, "delay": 4000}, {"seed": "x", "quarter": 300.0, "host_team": 0, "delay": 4}]:
		var s := NetSession.new()
		var said: Array[String] = []
		s.failed.connect(func(w: String) -> void: said.append(w))
		s.ready_to_start.connect(func(_c: Dictionary) -> void: said.append("started"))
		s.open(false)
		s.receive(PackedByteArray([NetSession.Msg.HELLO]))
		s.receive(PackedByteArray([NetSession.Msg.START]) + var_to_bytes(bad))
		_ok(said.size() == 1 and said[0] != "started", "a game is not started with %s" % [bad])
		s.free()
	var bomb := PackedByteArray()
	bomb.resize(20 << 20)
	var s := NetSession.new()
	var said: Array[String] = []
	s.failed.connect(func(w: String) -> void: said.append(w))
	s.receive(PackedByteArray([NetSession.Msg.HELLO]) + bomb.compress(FileAccess.COMPRESSION_GZIP))
	_ok(said.size() == 1 and s.their_book == "", "a playbook that unpacks to twenty megabytes is refused")
	s.free()


func test_bad_checkpoints() -> void:
	var p := _pair(5, 1, 60.0)
	var g := p.ends[0].game
	var good := Checkpoint.take(g)
	var d: Dictionary = bytes_to_var(good)
	var before := Checkpoint.fingerprint(g)
	var changes: Array = [["poss", 5], ["poss", "0"], ["state", FootballMatch.State.LIVE], ["mph", INF], ["chase_role", "QB"], ["last_play", [0]], ["last_def", [7, "x"]], ["habits", []]]
	for c: Array in changes:
		var e := d.duplicate(true)
		e[c[0]] = c[1]
		_ok(not Checkpoint.restore(g, var_to_bytes(e)), "%s cannot be %s" % c)
	for c: Array in [["rules", "clock", NAN], ["rules", "score", [1]], ["rules", "timeouts", [1, "a"]], ["rules", "quarter", -3], ["rules", "_pending", {"kind": "drive"}],
			["rules", "_pending", {"kind": "drive", "team": 4, "ball_on": 20.0, "ball_x": 0.0, "why": ""}], ["rules", "scoring", [3]], ["drive", "down", 9], ["drive", "ball_on", 400.0]]:
		var e := d.duplicate(true)
		e[c[0]][c[1]] = c[2]
		_ok(not Checkpoint.restore(g, var_to_bytes(e)), "the %s's %s cannot be %s" % c)
	var short := d.duplicate(true)
	short.erase("rng")
	_ok(not Checkpoint.restore(g, var_to_bytes(short)), "nothing can be missing")
	_ok(not Checkpoint.restore(g, var_to_bytes([1, 2])), "it has to be one")
	_ok(Checkpoint.fingerprint(g) == before, "a refused one changes nothing")
	_ok(Checkpoint.restore(g, good) and Checkpoint.take(g) == good, "a good one is taken, and gives the same one back")
	p.done()


func test_delay() -> void:
	_ok(NetSession.delay_for([0.4, 0.3, 0.5, 0.4]) == 3, "next door: hardly any (%d)" % NetSession.delay_for([0.4, 0.3, 0.5, 0.4]))
	_ok(NetSession.delay_for([80.0, 82.0, 79.0, 81.0]) == 5, "80 ms there and back: five ticks")
	_ok(NetSession.delay_for([80.0, 80.0, 80.0, 900.0]) <= NetSession.MOST_DELAY, "and never more than the most")


## A button tapped while the match stands still counts when it goes on.
func test_taps_survive_a_stall() -> void:
	var p := _pair(2, 1, 60.0)
	for n in 30:
		p.run()
	var a := p.ends[0]
	var idle := 0
	while a.advance(NetFrame.new()):
		idle += 1
	_ok(idle < 20 and a.stalled == 1, "with nothing coming in, the match soon stands still")
	var tap := NetFrame.new()
	tap.pressed = NetFrame.bit("timeout")
	a.advance(tap)
	for n in 60:
		p.now += 1
		p.deliver()
		for s: NetSession in p.ends:
			s.advance(NetFrame.new())
	var found := 0
	for f: NetFrame in p.ends[1]._their_frames.values():
		found += int(f.pressed & NetFrame.bit("timeout") != 0)
	_ok(found == 1, "the other machine hears of the tap, once (%d)" % found)
	p.done()


# ------------------------------------------------------------------ playbooks

func _book(play: String, route: String) -> String:
	var path := OS.get_cache_dir().path_join("open_football_net_%d.json" % OS.get_process_id())
	var b := CustomPlaybook.new(path)
	var from := OffensePlaybook.slants()
	var routes := {}
	for role: String in Formations.ELIGIBLE:
		routes[role] = "go"
	routes["RB"] = "swing_left"
	routes["X"] = route
	var err := b.save_play(play, from.formation, from.positions, routes)
	_ok(err == "", "the test's own play can be saved (%s)" % err)
	var text := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	return text


## Each brings his own plays, and the other's machine runs them too, even when
## both have made one of the same name.
func test_books_are_exchanged() -> void:
	var p := _pair(6, 2, 60.0, [_book("Mine", "slant"), _book("Mine", "hitch")])
	var a := p.ends[0]
	var b := p.ends[1]
	_ok(a.their_book == b.my_book and b.their_book == a.my_book and a.my_book != b.my_book, "the books have changed hands")
	var own := func(n: NetInput) -> Array: return n.offense.keys().filter(func(id: String) -> bool: return id.begins_with(CustomPlaybook.OWN_ID))
	var ids: Array = own.call(a.mine)
	_ok(ids.size() == 1 and own.call(a.theirs) == ids, "one play of his own each, of the same name")
	if ids.is_empty():
		p.done()
		return
	var id: String = ids[0]
	_ok(str(a.mine.offense[id].assign) != str(a.theirs.offense[id].assign), "which are not the same play")
	_ok(str(a.mine.offense[id].assign) == str(b.theirs.offense[id].assign), "and are the same on both machines")
	# Called on one machine, it is played on both.
	var on := a if a.game.input == a.mine else b
	while on.game.state != FootballMatch.State.PLAY_CALL or on.game.only_kicks():
		p.run()
	on = a if a.game.input == a.mine else b
	for n in 40:       # nobody's hands: only this call
		p.now += 1
		p.deliver()
		for s: NetSession in p.ends:
			s.advance(NetFrame.new())
	if on.game.pending_play == null and on.game.state == FootballMatch.State.PLAY_CALL:
		on.mine.set_chew(true)
		_ok(on.mine.wants_chew() and not on.mine.chewing, "asking to chew the clock changes nothing until it is sent")
		on.mine.choose_play(on.game, on.mine.offense[id].mirrored())
		_ok(on.mine.has_chosen() and on.game.pending_play == null, "the call is on its way")
		for n in 20:
			p.now += 1
			p.deliver()
			for s: NetSession in p.ends:
				s.advance(NetFrame.new())
		for s: NetSession in p.ends:
			_ok(s.game.pending_play != null and s.game.pending_play.id == id and s.game.pending_play.flipped, "it has got to both matches, the right way round")
			_ok(s.game.input.chewing and not s.game.def_input.chewing, "and so has chewing the clock")
		_ok(not on.mine.has_chosen(), "and is not on its way any more")
	p.done()
	var broken := _pair(6, 1, 60.0, ["{\"version\": 4, \"plays\": [3, {\"name\": 5}]}", "not a playbook"])
	_ok(broken.why == "" and broken.ends[0].game != null, "a damaged book does not stop a game")
	broken.done()


# ------------------------------------------------------------------ the screen

func test_what_the_defense_sees() -> void:
	var p := _pair(8, 1, 60.0)
	for n in 6000:
		p.run()
		if p.ends[0].game.state == FootballMatch.State.PRE_SNAP and p.ends[0].tick == p.ends[1].tick and p.ends[0].game.play.unit == "":
			break
	for s: NetSession in p.ends:
		var g := s.game
		_ok(g.hides_offense() == (g.input != s.mine), "only the offense sees the offense")
		g.visual = true
		g.input.set("frame", NetFrame.new())
		(g.input as NetInput).frame.held = NetFrame.bit("ratings")
		_ok(g.showing_ratings() == (g.input == s.mine) or (g.input as NetInput).menu.open != LineMenu.Open.NONE, "and his ratings are for him alone")
	p.done()


func test_urls() -> void:
	for c: Array in [["football.example.com", "wss://football.example.com/ws"], ["wss://a.b/ws", "wss://a.b/ws"], [" localhost:8080 ", "ws://localhost:8080/ws"],
			["127.0.0.1:9", "ws://127.0.0.1:9/ws"], ["ws://10.0.0.5:8080", "ws://10.0.0.5:8080/ws"], ["https://x.org/", "wss://x.org/ws"], ["", ""], ["two words", ""], ["ftp://x", ""]]:
		_ok(NetClient.tidy_url(c[0]) == c[1], "'%s' is %s, not %s" % [c[0], c[1], NetClient.tidy_url(c[0])])


# ------------------------------------------------------------------ whole games

## A checkpoint put into a match that has just begun turns it into the other:
## from there on, given the same input, the two are the same to the end.
func test_a_checkpoint_is_the_whole_state() -> void:
	var p := _pair(_seed + 20, 0, 60.0)
	var tried := 0
	var kinds := {}
	var other: FootballMatch = null
	var inputs: Array = []
	var bad := 0
	var frames := 0
	var since := 0
	var s := p.ends[0]
	while not p.over() and frames < 200000:
		frames += 1
		var before := s.tick
		p.run(false)
		if s.tick == before:
			continue
		if other != null:
			var them: Array[NetInput] = [s.mine, s.theirs]
			for i in 2:
				(inputs[i] as NetInput).take(them[i].frame)
			other.step(NetSession.DT)
			since += 1
			# At a break the men are where the play left them, until the next huddle.
			if s.game.state not in Checkpoint.STATES or s.game.state == FootballMatch.State.PLAY_CALL:
				if Checkpoint.fingerprint(other) != Checkpoint.fingerprint(s.game):
					bad += 1
					_ok(false, "checkpoint %d (%s): different %d ticks later, state %d phase %d: %s" % [tried, kinds.keys().back(), since, s.game.state, s.game.phase, _unlike(other, s.game)])
					root.remove_child(other)
					other.free()
					other = null
		if s._settled and Checkpoint.can_take(s.game) and (other == null or since > 700 or s.game.state == FootballMatch.State.BREAK) and bad < 3:
			if other != null:
				root.remove_child(other)
				other.free()
			var c := NetSession.new()
			c.host = true
			other = c.make_match({"seed": 12345, "quarter": 60.0, "host_team": _seed % 2})
			inputs = [c.mine, c.theirs]
			if (s.game.controllers[0] == s.mine) != (other.controllers[0] == c.mine):
				other.controllers.reverse()
			other.visual = false
			other.break_time = s.game.break_time
			other.post_time = s.game.post_time
			other.teams = s.game.teams
			root.add_child(other)
			other.setup()
			c.free()
			tried += 1
			since = 0
			kinds["%s of quarter %d" % [FootballMatch.State.keys()[s.game.state], s.game.rules.quarter]] = true
			_ok(Checkpoint.restore(other, Checkpoint.take(s.game)), "the checkpoint is taken")
			_ok(Checkpoint.take(other) == Checkpoint.take(s.game), "and says the same afterwards")
			_ok(_unlike(other, s.game) == "", "nothing else is different: %s" % _unlike(other, s.game))
	_ok(p.over(), "the game was finished")
	_ok(tried >= 8, "there were enough of them (%d)" % tried)
	print("   %d checkpoints: %s" % [tried, ", ".join(kinds.keys())])
	if other != null:
		root.remove_child(other)
		other.free()
	p.done()


## What is different about two matches on the field, in words.
func _unlike(a: FootballMatch, b: FootballMatch) -> String:
	if b.state in [FootballMatch.State.BREAK, FootballMatch.State.GAME_OVER]:
		return ""                # the men are where the play left them, until the next huddle
	var out: Array[String] = []
	for f: String in ["state", "state_t", "phase", "time", "poss", "los_z", "ball_x", "tempo"]:
		if a.get(f) != b.get(f):
			out.append("%s %s/%s" % [f, a.get(f), b.get(f)])
	for f: String in ["state", "position", "vel"]:
		if a.ball.get(f) != b.ball.get(f):
			out.append("ball %s %s/%s" % [f, a.ball.get(f), b.ball.get(f)])
	for i in 22:
		for f: String in ["position", "vel", "heading", "act", "move", "role", "stance"]:
			if a.players[i].get(f) != b.players[i].get(f):
				out.append("%s %s %s/%s" % [a.players[i].name, f, a.players[i].get(f), b.players[i].get(f)])
		if a.players[i].data != b.players[i].data:
			out.append("%s is %s/%s" % [a.players[i].name, a.players[i].data.full_name, b.players[i].data.full_name])
	return ", ".join(out.slice(0, 6))


## The guest's match is knocked off course in the middle of a play, over and
## over. At the next huddle it is back in step.
func test_a_guest_who_drifts_is_put_right() -> void:
	var p := _pair(_seed + 40, 3, 60.0)
	var guest := p.ends[1]
	var host := p.ends[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var knocks := 0
	var fixed := 0
	var knocked := false
	var fixes := 0
	for n in 200000:
		p.run()
		if p.over() or knocks >= 25 and not knocked:
			break
		if guest.game.state == FootballMatch.State.LIVE and not knocked and rng.randf() < 0.01:
			knocked = true
			knocks += 1
			fixes = guest.fixes
			guest.game.players[rng.randi() % 22].position += Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
			guest.game.rng.randi()
		elif knocked and guest.fixes > fixes:
			knocked = false
			fixed += 1
	_ok(knocks >= 5 and fixed >= knocks - 1, "he was put right every time (%d of %d)" % [fixed, knocks])
	# From the last correction on they are the same.
	for n in 40:
		p.run()
	var together := mini(host.tick, guest.tick)
	if not knocked:
		_ok(p.prints[0].get(together) == p.prints[1].get(together), "and is in step with the host in the end")
	_ok(host.game.rules.score == guest.game.rules.score, "with the same score")
	p.done()


func test_games_stay_in_step() -> void:
	for n in _games:
		var p := _pair(_seed + n, [6, 2, 12, 0][n % 4], 60.0)
		p.hiccup = [0.02, 0.0, 0.1, 0.0][n % 4]
		var frames := 0
		while not p.over() and frames < 300000:
			p.run()
			frames += 1
		var a := p.ends[0]
		var b := p.ends[1]
		_ok(p.over(), "game %d was played to the end" % n)
		_ok(a.game.rules.score == b.game.rules.score and a.game.rules.scoring == b.game.rules.scoring, "game %d ends with the same score" % n)
		var score := a.game.rules.score
		var ticks := a.tick
		var plays := a.game.play_log.size()
		# One of them wants to play again.
		for k in 1500:
			p.run()
		_ok(a.game.state != FootballMatch.State.GAME_OVER and a.game.rules != null and a.game.rules.quarter == 1, "game %d is followed by another" % n)
		var at := p.first_difference()
		_ok(at < 0, "game %d: the matches differ at tick %d" % [n, at])
		_ok(b.fixes == 0, "game %d: no checkpoint had to be used (%d were)" % [n, b.fixes])
		print("   game %d: %d ticks, %d plays, %s" % [n, ticks, plays, score])
		p.done()
