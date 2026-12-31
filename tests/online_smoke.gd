extends SceneTree
## Plays online through the real menus: this process starts the stand-in relay
## (stub_relay.gd) and two copies of the game, each with nothing but simulated
## keys. One hosts, the other types in the code, both call plays and play on
## while the relay keeps hanging up on the guest, and then one leaves. The two
## have to report the same match on every tick they both took. The same again
## with quick match, a connection that is never cut, and a slow line. Each game
## opens with the teams running in, which only the guest watches to the end.
##
##   godot --headless -s tests/online_smoke.gd
##
## Runs in real time (about a minute). Exits non-zero on failure.

const LIMIT := 100.0
const PLAYS := 3                 # how many plays each run is on for

# ---- the parent
var runs: Array = []
var t := 0.0
# ---- one player
var role := ""
var dir := ""
var relay := ""
var main: Node
var wrong: Array[String] = []
var prints := {}
var stage := 0
var stage_t := 0.0
var wait := 0.0
var typed := 0
var room := ""
var release: Array[Key] = []
var called := 0
var fixes := 0
var saw := {}
var menu_tick := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			role = a.trim_prefix("--role=")
		elif a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
		elif a.begins_with("--relay="):
			relay = a.trim_prefix("--relay=")
	if role == "":
		_start_runs()
		return
	InputSetup.listen_to_one_pad(99)
	main = load("res://main.tscn").instantiate()
	main.set("book_path", dir.path_join("%s_book.json" % role))
	main.set("franchise_dir", dir.path_join("%s_leagues" % role))
	main.set("online_path", dir.path_join("%s_online.json" % role))
	main.set("server", relay)
	main.set("with_entrance", true)
	root.add_child(main)


# ------------------------------------------------------------------ the parent

func _start_runs() -> void:
	var port := 20000 + OS.get_process_id() % 20000
	for r: Array in [["code", ["--cut=400", "--cuts=5"]], ["quick", ["--late=60"]]]:
		var at := OS.get_cache_dir().path_join("open_football_online_%d_%s" % [OS.get_process_id(), r[0]])
		DirAccess.make_dir_recursive_absolute(at)
		port += 1
		var pids: Array[int] = [_spawn("res://tests/stub_relay.gd", ["--port=%d" % port] + r[1], at.path_join("relay.log"))]
		for who: String in ["host", "guest"]:
			var as_role: String = who if r[0] == "code" else "quick_" + who
			pids.append(_spawn("res://tests/online_smoke.gd", ["--role=%s" % as_role, "--dir=%s" % at, "--relay=127.0.0.1:%d" % port], at.path_join("%s.log" % who)))
		runs.append({"name": r[0], "dir": at, "pids": pids, "ended": [], "done": false})


func _spawn(script: String, args: Array, log_to: String) -> int:
	var all: Array[String] = ["--headless", "--log-file", log_to, "--path", ProjectSettings.globalize_path("res://"), "-s", script, "--"]
	all.assign(all + args)
	return OS.create_process(OS.get_executable_path(), all)


func _watch(dt: float) -> bool:
	t += dt
	for r: Dictionary in runs:
		if r["done"]:
			continue
		# One that has ended cannot be asked about again.
		for pid: int in r["pids"].duplicate():
			if not r["ended"].has(pid) and not OS.is_process_running(pid):
				r["ended"].append(pid)
		var playing: bool = not (r["ended"].has(r["pids"][1]) and r["ended"].has(r["pids"][2]))
		if r["ended"].has(r["pids"][0]):
			wrong.append("%s: the relay stopped" % r["name"])
			playing = false
		if not playing or t > LIMIT:
			r["done"] = true
			for pid: int in r["pids"]:
				if not r["ended"].has(pid):
					OS.kill(pid)
			_judge(r)
	if not runs.all(func(r: Dictionary) -> bool: return r["done"]):
		return false
	for w: String in wrong:
		print("  FAIL %s" % w)
	print("RESULT: %s" % ("PASS" if wrong.is_empty() else "FAIL"))
	quit(0 if wrong.is_empty() else 1)
	return true


func _judge(r: Dictionary) -> void:
	var before := wrong.size()
	var logs := {}
	for who: String in ["relay", "host", "guest"]:
		logs[who] = FileAccess.get_file_as_string(r["dir"].path_join("%s.log" % who))
		for line: String in String(logs[who]).split("\n"):
			if line.contains("SCRIPT ERROR") or line.contains("GAP"):
				wrong.append("%s, %s: %s" % [r["name"], who, line])
	var told: Array = []
	for who: String in ["host", "guest"]:
		var file: String = r["dir"].path_join("%s.result" % who)
		var d: Variant = bytes_to_var(FileAccess.get_file_as_bytes(file)) if FileAccess.file_exists(file) else null
		if not d is Dictionary:
			wrong.append("%s: the %s never finished:\n%s" % [r["name"], who, String(logs[who]).right(1500)])
			continue
		for w: String in d["wrong"]:
			wrong.append("%s, %s: %s" % [r["name"], who, w])
		told.append(d)
	if told.size() == 2:
		var both := 0
		for tick: int in told[0]["prints"]:
			if told[1]["prints"].has(tick):
				both += 1
				if told[0]["prints"][tick] != told[1]["prints"][tick]:
					wrong.append("%s: the matches differ at tick %d" % [r["name"], tick])
					break
		if both < 1200:
			wrong.append("%s: only %d ticks were played by both" % [r["name"], both])
		if told[1]["fixes"] > 0:
			wrong.append("%s: the guest had to take %d checkpoints" % [r["name"], told[1]["fixes"]])
		var resumed := String(logs["relay"]).count("RESUMED")
		if r["name"] == "code" and resumed < 3:
			wrong.append("code: the guest was to lose his connection and come back, and did %d times" % resumed)
		print("%s: %d ticks the same, delay %d, %d plays, the guest came back %d times" % [r["name"], both, told[0]["delay"], told[0]["plays"], resumed])
	if wrong.size() == before:
		# Only what this run made itself.
		for f: String in DirAccess.get_files_at(r["dir"]):
			DirAccess.remove_absolute(r["dir"].path_join(f))
		DirAccess.remove_absolute(r["dir"])
	else:
		print("The logs are in %s" % r["dir"])


# ------------------------------------------------------------------ one player

func _tap(k: Key, letter: int = 0) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.unicode = letter
	e.pressed = true
	Input.parse_input_event(e)
	release.append(k)
	wait = 0.12


func _expect(ok: bool, what: String) -> void:
	if not ok and what not in wrong:
		wrong.append(what)


func _next() -> void:
	stage += 1
	stage_t = 0.0


func _choose(text: String) -> bool:
	var f := root.gui_get_focus_owner() as Button
	if f != null and f.text.begins_with(text):
		_tap(KEY_ENTER)
		return true
	_tap(KEY_DOWN)
	return false


func _hosts() -> bool:
	return role.ends_with("host")


func _process(dt: float) -> bool:
	if role == "":
		return _watch(dt)
	t += dt
	stage_t += dt
	for k: Key in release:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		Input.parse_input_event(e)
	release.clear()
	_note()
	wait -= dt
	if wait > 0.0:
		return false
	if t > LIMIT - 10.0 or stage_t > (60.0 if stage == 5 else 20.0):
		_expect(false, "stuck in stage %d (client %s, stalled %s)" % [stage, NetClient.State.keys()[(main.get("online") as OnlineScreen).client.state], (main.get("hud") as Hud).online.stalled if main.get("hud") != null else "-"])
		return _finish()
	return _act()


## Keeps what this machine's match looked like after each tick.
func _note() -> void:
	var g: FootballMatch = main.get("game")
	if g == null or g.viewer == null:
		return
	var s := (main.get("hud") as Hud).online
	prints[s.tick] = Checkpoint.fingerprint(g)
	fixes = s.fixes
	saw["delay"] = s.delay
	saw["plays"] = g.play_log.size()


func _finish() -> bool:
	var f := FileAccess.open(dir.path_join("%s.part" % role.trim_prefix("quick_")), FileAccess.WRITE)
	f.store_buffer(var_to_bytes({"wrong": wrong, "prints": prints, "fixes": fixes, "delay": saw.get("delay", 0), "plays": saw.get("plays", 0)}))
	f.close()
	var done := dir.path_join("%s.result" % role.trim_prefix("quick_"))
	DirAccess.rename_absolute(done.trim_suffix(".result") + ".part", done)
	quit()
	return true


func _act() -> bool:
	var online: OnlineScreen = main.get("online")
	var g: FootballMatch = main.get("game")
	if main.get("entrance") != null:
		# One cuts his team's run-in short and waits for the other, who does not.
		saw["entrance"] = true
		if role.ends_with("host") and (main.get("entrance") as TeamEntrance).t > 2.0:
			_tap(KEY_SPACE)
			wait = 0.4
		return false
	match stage:
		0:
			if _choose("Online Head to Head"):
				_next()
		1:
			_expect(online.is_visible_in_tree() and online.page == OnlineScreen.Page.HOME, "Play Online did not open the online page")
			if role.begins_with("quick"):
				if _choose("Quick match"):
					stage = 4
			elif _choose("Host a game" if _hosts() else "Join with a code"):
				_next()
		2:
			if _hosts():
				if _choose("Open the game"):
					_next()
			else:
				# Somebody has to tell him the code. A wrong one first.
				if online.page == OnlineScreen.Page.NOTE:
					_expect(online._status.contains("no game with that code"), "a wrong code should say so, not '%s'" % online._status)
					saw["refused"] = true
					typed = 0
					if _choose("OK"):
						stage = 1
					return false
				if online.page != OnlineScreen.Page.CODE:
					return false
				if room == "" and FileAccess.file_exists(dir.path_join("room")):
					room = FileAccess.get_file_as_string(dir.path_join("room"))
				if room.length() != 6:
					return false
				var code := room if saw.has("refused") else "AAAAAA"
				if typed < 6:
					_tap(KEY_A, code.to_lower().unicode_at(typed))
					typed += 1
				else:
					_tap(KEY_ENTER)
					typed = 0
					if saw.has("refused"):
						_next()
					else:
						wait = 0.5
		3:
			if _hosts() and online.code != "" and room == "":
				room = online.code
				var f := FileAccess.open(dir.path_join("room.part"), FileAccess.WRITE)
				f.store_string(room)
				f.close()
				DirAccess.rename_absolute(dir.path_join("room.part"), dir.path_join("room"))
			_next()
		4:
			if g == null:
				return false
			var hud: Hud = main.get("hud")
			_expect(g.viewer != null and hud.humans().size() == 1 and hud._panels.size() == 1, "there should be one panel, for the person here")
			_expect(hud._panels[0].where == PlayCallScreen.Where.CENTRE, "and it should have the whole width")
			_next()
		5:
			if g == null:
				_expect(false, "the game was gone too soon")
				return _finish()
			if g.play_log.size() >= PLAYS:
				_next()
				return false
			_play(g)
		6:
			# The menu does not stop the game.
			var pause: PauseMenu = (main.get("hud") as Hud)._pause
			if not _hosts():
				if g != null and (main.get("hud") as Hud) != null:
					var notice: NetNotice = null
					for n: Node in g.get_parent().get_children():
						if n is NetNotice:
							notice = n
					if notice != null and notice.over:
						_expect(notice._why.text == NetClient.words("peer_left"), "he should be told that the other one left, not '%s'" % notice._why.text)
						_tap(KEY_ENTER)
						wait = 0.4
						_next()
				return false
			if not pause.visible:
				if menu_tick > 0:
					return false
				_tap(KEY_ESCAPE)
				menu_tick = (main.get("hud") as Hud).online.tick
				wait = 0.6
				return false
			_expect(not paused and (main.get("hud") as Hud).online.tick > menu_tick, "the game should go on behind the menu")
			var focus := root.gui_get_focus_owner() as Button
			if focus != null and focus.text == "Leave the game":
				_tap(KEY_ENTER)
				wait = 0.4
				_next()
			elif focus != null and focus.text == "Quit Game":
				_tap(KEY_ENTER)
			else:
				_tap(KEY_DOWN)
		7:
			_expect(saw.has("entrance"), "the team should have run in")
			_expect(main.get("game") == null and online.is_visible_in_tree() and online.page == OnlineScreen.Page.HOME, "the online page should be back")
			_expect(online.client.state == NetClient.State.OFF, "and the connection closed")
			return _finish()
	return false


## Calls the play under the cursor, snaps, and presses on.
func _play(g: FootballMatch) -> void:
	var panel: PlayCallScreen = (main.get("hud") as Hud)._panels[0]
	match g.state:
		FootballMatch.State.PLAY_CALL:
			if not panel._locked() and not panel.waiting() and g.state_t > 0.4:
				_tap(KEY_ENTER)
				wait = 0.4
		FootballMatch.State.PRE_SNAP, FootballMatch.State.LIVE:
			_tap([KEY_SPACE, KEY_SPACE, KEY_W, KEY_D, KEY_J, KEY_L][randi() % 6])
			wait = 0.25
		FootballMatch.State.BREAK:
			_tap(KEY_ENTER)
