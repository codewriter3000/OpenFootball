class_name OnlineScreen
extends Control
## Finding somebody to play online: host a game and pass its code on, put in
## somebody's code, or wait for whoever comes along. When the two are together
## and their machines have agreed on the game it is handed to `play_requested`.
##
## It holds the connection (`client`), which goes on into the game.

signal play_requested(config: Dictionary)
signal exit_requested

enum Page { HOME, HOST, CODE, WAIT, SERVER, NOTE }

const PATH := "user://online.json"
## The server to use when nobody has chosen one. Put yours here once it runs.
const DEFAULT_SERVER := ""
const QUARTERS := MainMenu.QUARTERS
const QUICK_QUARTER := 180.0
const GOLD := MainMenu.GOLD
const SOFT := MainMenu.SOFT

var path := PATH
var book_path := ""
var address := ""
var team := 0
var quarter_i := 1
var page: int = Page.HOME
var client: NetClient
var session: NetSession = null
var code := ""                   # of the game being hosted
var _want := Callable()          # what to ask the server for once it answers
var _status := ""
var _teams: Array[TeamData] = []
var _box: VBoxContainer
var _waiting: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_teams = Teams.both(RandomNumberGenerator.new())
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.07, 0.10)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.96)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(30)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(600, 0)
	centre.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)

	client = NetClient.new()
	add_child(client)
	client.welcomed.connect(func() -> void:
		if _want.is_valid():
			_want.call())
	client.hosting.connect(func(c: String) -> void:
		code = c
		_wait("Waiting for the other player to join."))
	client.queued.connect(_wait.bind("Looking for somebody to play."))
	client.matched.connect(_on_matched)
	client.refused.connect(func(why: String) -> void: _stop(NetClient.words(why)))
	client.closed.connect(func(why: String) -> void: _stop(NetClient.words(why)))
	client.offline.connect(_stop)
	_load()


# ------------------------------------------------------------------ what is remembered

func _load() -> void:
	address = DEFAULT_SERVER
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if d is Dictionary and d.get("server") is String:
		address = NetClient.tidy_url(d["server"])


func _save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("The server's address could not be saved.")
		return
	f.store_string(JSON.stringify({"server": address}, "\t"))


# ------------------------------------------------------------------ finding a game

## Shows the first page. Whatever game was on is over.
func enter() -> void:
	_hang_up()
	show_page(Page.HOME)


func _hang_up() -> void:
	_want = Callable()
	client.shut()
	if session != null and not session.is_inside_tree():
		session.queue_free()      # it may be the one that is saying so
	session = null
	code = ""


func _ask(what: Callable, says: String) -> void:
	code = ""
	_want = what
	_wait(says)
	client.open(address, NetSession.compat())


func _host() -> void:
	_ask(client.host, "Connecting to the server.")


func _join(c: String) -> void:
	_ask(client.join.bind(c), "Connecting to the server.")


func _quick() -> void:
	_ask(client.quick, "Connecting to the server.")


func _on_matched(as_host: bool) -> void:
	_wait("Found them. Getting ready.")
	session = NetSession.new()
	session.name = "Session"
	session.my_book = FileAccess.get_file_as_string(book_path) if FileAccess.file_exists(book_path) else ""
	# Whoever hosts has chosen how to play. With strangers nobody has.
	session.settings = {"quarter": QUARTERS[quarter_i], "host_team": team} if code != "" else {"quarter": QUICK_QUARTER, "host_team": randi() % 2}
	session.outgoing.connect(client.send)
	session.failed.connect(func(why: String) -> void:
		client.leave()
		_stop(why))
	session.ready_to_start.connect(func(agreed: Dictionary) -> void:
		session.before_tick = client.poll
		play_requested.emit({"mode": "online", "session": session, "agreed": agreed}))
	client.message.connect(session.receive)
	session.open(as_host)


## Something ended the search. In a game NetNotice says so instead.
func _stop(why: String) -> void:
	if not is_visible_in_tree():
		return
	_hang_up()
	_status = why
	show_page(Page.NOTE)


func _wait(says: String) -> void:
	_status = says
	if page == Page.WAIT and code == "" and is_instance_valid(_waiting):
		_waiting.text = says
	else:
		show_page(Page.WAIT)


# ------------------------------------------------------------------ the pages

func _label(text: String, fs: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.pressed.connect(action)
	_box.add_child(b)
	return b


func show_page(to: int, focus: int = 0) -> void:
	page = to
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var list: Array[Control] = []
	match page:
		Page.HOME:
			_label("PLAY ONLINE", 34)
			if address == "":
				_label("Put in the address of a server first.", 16, SOFT)
			_label(" ", 6)
			for b: Array in [["Host a game", show_page.bind(Page.HOST, 2)], ["Join with a code", show_page.bind(Page.CODE)], ["Quick match", _quick]]:
				var made := _button(b[0], b[1])
				made.disabled = address == ""
				made.focus_mode = Control.FOCUS_NONE if made.disabled else Control.FOCUS_ALL
				if not made.disabled:
					list.append(made)
			list.append(_button("Server:   %s" % (address if address != "" else "none"), show_page.bind(Page.SERVER)))
			list.append(_button("Back", exit_requested.emit))
		Page.HOST:
			_label("HOST A GAME", 34)
			_label(" ", 6)
			list.append(_button("Your team:   %s" % _teams[team].full_name(), func() -> void:
				team = 1 - team
				show_page(Page.HOST, 0)))
			list.append(_button("Quarter length:   %d minutes" % int(QUARTERS[quarter_i] / 60.0), func() -> void:
				quarter_i = (quarter_i + 1) % QUARTERS.size()
				show_page(Page.HOST, 1)))
			list.append(_button("Open the game", _host))
			list.append(_button("Back", show_page.bind(Page.HOME)))
		Page.CODE:
			_label("JOIN WITH A CODE", 34)
			_label("Type it, or on a controller: up and down for the letter, right for the next one.", 16, SOFT)
			_label(" ", 6)
			var entry := CodeEntry.new()
			_box.add_child(entry)
			entry.entered.connect(_join)
			list.append(entry)
			list.append(_button("Join", entry._pressed))
			list.append(_button("Back", show_page.bind(Page.HOME, 1)))
		Page.WAIT:
			_label("YOUR CODE" if code != "" else "PLAY ONLINE", 34)
			if code != "":
				_label("  ".join(code.split("")), 54, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				_label("Give it to whoever you want to play.", 16, SOFT)
			_waiting = _label(_status, 18)
			_label(" ", 6)
			if code != "":
				list.append(_button("Copy the code", func() -> void: DisplayServer.clipboard_set(code)))
			list.append(_button("Cancel", enter))
		Page.SERVER:
			_label("SERVER", 34)
			_label("The address of an Open Football server, such as football.example.com", 16, SOFT)
			var line := LineEdit.new()
			line.text = address
			line.placeholder_text = "football.example.com"
			line.max_length = 200
			line.custom_minimum_size = Vector2(0, 46)
			line.add_theme_font_size_override("font_size", 20)
			_box.add_child(line)
			var keep := func(_t: String = "") -> void:
				var tidy := NetClient.tidy_url(line.text)
				if tidy == "" and line.text.strip_edges() != "":
					_status = "That is not an address a server can have."
					show_page(Page.NOTE)
					return
				address = tidy
				_save()
				show_page(Page.HOME)
			line.text_submitted.connect(keep)
			list.append(line)
			list.append(_button("Save", keep))
			list.append(_button("Back", show_page.bind(Page.HOME)))
		Page.NOTE:
			_label("PLAY ONLINE", 34)
			_label(_status, 20)
			_label(" ", 6)
			list.append(_button("OK", show_page.bind(Page.HOME)))
	var to_focus := list[clampi(focus, 0, list.size() - 1)]
	(func() -> void:
		if is_instance_valid(to_focus) and to_focus.is_inside_tree() and is_visible_in_tree():
			to_focus.grab_focus()).call_deferred()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	match page:
		Page.HOME:
			exit_requested.emit()
		Page.WAIT:
			enter()
		_:
			show_page(Page.HOME)
