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
var _shell: MenuShell
var _waiting: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_teams = Teams.both(RandomNumberGenerator.new())
	_shell = MenuShell.new()
	add_child(_shell)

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

## A row, and what the panel at the lower right says while it is chosen.
func _row(text: String, icon: String, action: Callable, head: String = "", says: String = "", go: String = "") -> Button:
	var r := _shell.row(text, icon, action)
	if head != "":
		r.focus_entered.connect(_shell.detail.bind(head, "", says, go, action))
	return r


func show_page(to: int, focus: int = 0) -> void:
	page = to
	_shell.clear()
	_shell.detail("", "", "")
	_shell.prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Cancel" if page == Page.WAIT else "Back"]]
	var list: Array[Control] = []
	match page:
		Page.HOME:
			_shell.title("Online head to head", "Put in the address of a server first." if address == "" else "")
			for b: Array in [
					["Host a game", "host", show_page.bind(Page.HOST, 2), "Pick your team and the length of the quarters, then pass the code on to whoever you want to play.", "Set up the game"],
					["Join with a code", "key", show_page.bind(Page.CODE), "Somebody has given you the code of their game. Put it in and you are on the field.", "Enter the code"],
					["Quick match", "bolt", _quick, "Play whoever is looking for a game now. Quarters are %d minutes and the teams are drawn." % int(QUICK_QUARTER / 60.0), "Find an opponent"]]:
				var made := _row(b[0], b[1], b[2], b[0], b[3], b[4])
				made.disabled = address == ""
				made.focus_mode = Control.FOCUS_NONE if made.disabled else Control.FOCUS_ALL
				if not made.disabled:
					list.append(made)
			list.append(_row("Server:   %s" % (address if address != "" else "none"), "server", show_page.bind(Page.SERVER), "Server", "The two of you meet on a server. Both have to use the same one.", "Change the address"))
			list.append(_row("Back", "back", exit_requested.emit, "Main menu", "Back to the main menu."))
		Page.HOST:
			_shell.title("Host a game")
			list.append(_row("Your team:   %s" % _teams[team].full_name(), "shield", func() -> void:
				team = 1 - team
				show_page(Page.HOST, 0)))
			list.append(_row("Quarter length:   %d minutes" % int(QUARTERS[quarter_i] / 60.0), "clock", func() -> void:
				quarter_i = (quarter_i + 1) % QUARTERS.size()
				show_page(Page.HOST, 1)))
			list.append(_row("Open the game", "play", _host))
			list.append(_row("Back", "back", show_page.bind(Page.HOME)))
			_shell.detail("Your game", "4 qtrs  •  %d min" % int(QUARTERS[quarter_i] / 60.0), "", "", Callable(),
				MatchupCard.make(_teams[team], _teams[1 - team], "You", "Your opponent"))
		Page.CODE:
			_shell.title("Join with a code", "Type it, or on a controller: up and down for the letter, right for the next one.")
			var entry := CodeEntry.new()
			_shell.column.add_child(entry)
			entry.entered.connect(_join)
			list.append(entry)
			list.append(_row("Join", "play", entry._pressed))
			list.append(_row("Back", "back", show_page.bind(Page.HOME, 1)))
		Page.WAIT:
			if code != "":
				_shell.title("Your code", "Give it to whoever you want to play.")
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", Look.panel(0.9, 12))
				_shell.column.add_child(card)
				var big := Look.label("  ".join(code.split("")), 56, GOLD, Look.heavy)
				big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				card.add_child(big)
			else:
				_shell.title("Online head to head")
			_waiting = _shell.note(_status, 19, Color.WHITE)
			_shell.space(8)
			if code != "":
				list.append(_row("Copy the code", "copy", func() -> void: DisplayServer.clipboard_set(code)))
			list.append(_row("Cancel", "back", enter))
		Page.SERVER:
			_shell.title("Server", "The address of an Open Football server, such as football.example.com")
			var line := LineEdit.new()
			line.text = address
			line.placeholder_text = "football.example.com"
			line.max_length = 200
			line.custom_minimum_size = Vector2(0, MenuRow.HEIGHT)
			line.add_theme_font_size_override("font_size", 21)
			_shell.column.add_child(line)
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
			list.append(_row("Save", "check", keep))
			list.append(_row("Back", "back", show_page.bind(Page.HOME)))
		Page.NOTE:
			_shell.title("Online head to head")
			_shell.note(_status, 21, Color.WHITE)
			_shell.space(8)
			list.append(_row("OK", "check", show_page.bind(Page.HOME)))
	MenuShell.focus_soon(list[clampi(focus, 0, list.size() - 1)])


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
