class_name MainMenu
extends Control
## The first screen: choose how to play, and in a two-player game let each
## person claim the keyboard or a controller by pressing a button on it.
##
## Everything here works from the keyboard or from any controller.

signal start_requested(config: Dictionary)
signal online_requested
signal franchise_requested
signal trainer_requested
signal sliders_requested
signal players_requested
signal playbook_requested

enum Page { MODES, PLAY, JOIN, OPTIONS, CREATION, PRACTICE }

const QUARTERS := [120.0, 180.0, 300.0, 480.0]
const NOBODY := -99
const START := 4                 # where "Start game" is on the options page
const GOLD := Look.GOLD
const SOFT := Look.SOFT
const TINTS := [Color(1.0, 0.9, 0.2), Color(0.3, 0.85, 1.0)]

var teams: Array[TeamData] = []
var page: int = Page.MODES
var mode := "1p"
var devices: Array[int] = []     # who has joined a two-player game, in order
var team := 0                    # the team player one takes
var quarter_i := 2
var practice_defense := false    # practice is one side of the ball: this says which
var book_path := CustomPlaybook.DEFAULT_PATH
var _shell: MenuShell
var _quit: Button


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if teams.is_empty():
		teams = Teams.both(RandomNumberGenerator.new())
	_shell = MenuShell.new()
	add_child(_shell)
	_quit = Button.new()
	_quit.text = "Quit"
	_quit.icon = Look.icon("power")
	_quit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_quit.add_theme_constant_override("icon_max_width", 18)
	_quit.add_theme_constant_override("h_separation", 8)
	_quit.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var fill: Color = {"normal": Color(Look.CRIMSON, 0.28), "hover": Look.CRIMSON, "pressed": Look.CRIMSON_DEEP, "focus": Look.CRIMSON}[state]
		var pill := Look.box(fill, 17, Look.CRIMSON if state == "normal" else Look.CRIMSON_EDGE)
		pill.content_margin_left = 15
		pill.content_margin_right = 18
		_quit.add_theme_stylebox_override(state, pill)
	_quit.anchor_left = 1.0
	_quit.anchor_right = 1.0
	_quit.anchor_top = 0.5
	_quit.anchor_bottom = 0.5
	_quit.offset_left = -MenuShell.EDGE - 92.0
	_quit.offset_right = -MenuShell.EDGE
	_quit.offset_top = -17.0
	_quit.offset_bottom = 17.0
	_quit.pressed.connect(func() -> void: get_tree().quit())
	_shell.foot.add_child(_quit)
	show_page(Page.MODES)


## A row, and what the panel at the lower right says while it is chosen.
func _row(text: String, icon: String, action: Callable, head: String = "", says: String = "") -> Button:
	var r := _shell.row(text, icon, action)
	if head != "":
		r.focus_entered.connect(_shell.detail.bind(head, "", says))
	return r


func show_page(to: int, focus: int = 0) -> void:
	page = to
	_shell.clear()
	_quit.visible = page == Page.MODES
	_shell.prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Quit" if page == Page.MODES else "Back"]]
	var buttons: Array[Button] = []
	var minutes := int(QUARTERS[quarter_i] / 60.0)
	match page:
		Page.MODES:
			buttons.append(_row("Play Now", "football", show_page.bind(Page.PLAY), "Play now",
				"The %s against the %s. Take on the CPU, or somebody sitting next to you." % [teams[0].full_name(), teams[1].full_name()]))
			buttons.append(_row("Online Head to Head", "globe", func() -> void: online_requested.emit(), "Online head to head",
				"Play somebody somewhere else. Host a game and pass its code on, join with a code, or take whoever comes along."))
			buttons.append(_row("Franchise Mode", "trophy", func() -> void: franchise_requested.emit(), "Franchise mode",
				"Run a team for years: its roster, its money, the draft, and every Sunday on the schedule."))
			buttons.append(_row("Practice Mode", "route", _choose.bind("practice"), "Practice mode",
				"Drive after drive with nothing at stake. Try out your plays and learn the controls."))
			buttons.append(_row("Skills Trainer", "target", func() -> void: trainer_requested.emit(), "Skills trainer",
				"One skill at a time, against defenders who get better as you do."))
			buttons.append(_row("Creation Center", "gear", show_page.bind(Page.CREATION), "Creation center",
				"Make the game your own. Draw up plays, create your own players, and fine-tune how it plays with custom sliders."))
			_link(buttons[-1], _quit)
			_quit.focus_neighbor_top = buttons[-1].get_path()
			_quit.focus_neighbor_left = buttons[-1].get_path()
			_quit.focus_neighbor_bottom = buttons[0].get_path()
			buttons[0].focus_neighbor_top = _quit.get_path()
		Page.PLAY:
			_shell.title("Play now")
			buttons.append(_row("1 Player vs CPU", "person", _choose.bind("1p"), "1 player vs CPU", "You run one team, the computer runs the other. Any keyboard or controller will do."))
			buttons.append(_row("2 Players, head to head", "people", _choose.bind("2p"), "2 players", "Two people on this screen: two controllers, or one controller and the keyboard."))
			buttons.append(_row("Back", "back", show_page.bind(Page.MODES), "Main menu", "Back to the main menu."))
		Page.CREATION:
			_shell.title("Creation center")
			buttons.append(_row("Playbook", "route", func() -> void: playbook_requested.emit(), "Playbook",
				"Draw up your own plays and formations, copy a built-in play to change it, and make playbooks that have only the plays you want to be offered in a game."))
			buttons.append(_row("Custom Sliders", "gear", func() -> void: sliders_requested.emit(), "Custom sliders",
				"Fine-tune blocking, coverage, throwing, kicking and the rest, and keep your own sets. They are YAML files, so you can edit them outside the game too."))
			buttons.append(_row("Player Creator", "person", func() -> void: players_requested.emit(), "Player creator",
				"Make a player: his face, his build, his gear, his ratings and his manner. Players are YAML files too, to trade with your friends."))
			buttons.append(_row("Back", "back", show_page.bind(Page.MODES, 5), "Main menu", "Back to the main menu."))
		Page.PRACTICE:
			_shell.title("Practice mode")
			buttons.append(_row("Start practice", "play", _start_practice, "Practice mode",
				"Drive after drive with nothing at stake. The computer has the ball, and you call the defense and play it." if practice_defense
				else "Drive after drive with nothing at stake. You have the ball, against the computer's defense."))
			buttons.append(_row("You play:   %s" % ("Defense" if practice_defense else "Offense"), "shield", _swap_side, "Practice mode",
				"Practice is one side of the ball at a time. Press to change to the other."))
			buttons.append(_playbook_row(_book(), practice_defense))
			buttons.append(_row("Back", "back", show_page.bind(Page.MODES, 3), "Main menu", "Back to the main menu."))
		Page.JOIN:
			_shell.title("Who is playing?", "Each player: press Enter on the keyboard, or A / Cross on your controller.")
			for i in 2:
				_slot(i)
			var pads := Input.get_connected_joypads().size()
			_shell.space(4)
			_shell.note("%d controller%s connected" % [pads, "" if pads == 1 else "s"], 15, Look.DIM)
			_shell.prompts.items = [["south", "Join"], ["east", "Back"]]
			_shell.detail("", "", "")
		Page.OPTIONS:
			_shell.title("1 player vs CPU" if mode == "1p" else "2 players")
			var who := "Your team" if mode == "1p" else "Player 1's team"
			buttons.append(_row("%s:   %s" % [who, teams[team].full_name()], "shield", _swap_team))
			buttons.append(_row("Quarter length:   %d minutes" % minutes, "clock", _next_quarter))
			var book := _book()
			buttons.append(_playbook_row(book, false))
			buttons.append(_playbook_row(book, true))
			buttons.append(_row("Start game", "play", _start))
			buttons.append(_row("Back", "back", show_page.bind(Page.PLAY)))
			var names := ["You", "CPU"]
			if mode == "2p":
				names = ["P1  %s" % describe(devices[0]), "P2  %s" % describe(devices[1])]
			_shell.detail("Exhibition", "", "", "", Callable(),
				MatchupCard.make(teams[team], teams[1 - team], names[0], names[1]))
	if not buttons.is_empty():
		MenuShell.focus_soon(buttons[clampi(focus, 0, buttons.size() - 1)])


func _link(up: Control, down: Control) -> void:
	up.focus_neighbor_bottom = down.get_path()


## A place for one of the two players, filled or waiting.
func _slot(i: int) -> void:
	var here := i < devices.size()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _slot_box(here, TINTS[i]))
	p.custom_minimum_size = Vector2(0, 74)
	_shell.column.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	p.add_child(v)
	v.add_child(Look.label("PLAYER %d" % (i + 1), 15, TINTS[i] if here else Look.DIM, Look.heavy))
	v.add_child(Look.label(describe(devices[i]) if here else "Press a button to join", 23, Color.WHITE if here else Look.SOFT, Look.strong))


func _slot_box(here: bool, tint: Color) -> StyleBoxFlat:
	var s := Look.box(Color(Look.RAISED if here else Look.PANEL, 0.85), 4, tint if here else Look.LINE)
	s.border_width_left = 5 if here else 1
	s.set_content_margin_all(12)
	s.content_margin_left = 22
	return s


## "Keyboard", "Xbox controller 1", ...
static func describe(device: int) -> String:
	if device == InputSetup.DEV_KEYBOARD:
		return "Keyboard"
	return "%s %d" % [Glyphs.style_name(Glyphs.pad_style(device)), device + 1]


func _choose(what: String) -> void:
	mode = what
	match what:
		"practice":
			show_page(Page.PRACTICE)
		"1p":
			show_page(Page.OPTIONS, START)
		"2p":
			devices.clear()
			show_page(Page.JOIN)


func _swap_team() -> void:
	team = 1 - team
	show_page(Page.OPTIONS, 0)


func _next_quarter() -> void:
	quarter_i = (quarter_i + 1) % QUARTERS.size()
	show_page(Page.OPTIONS, 1)


## The player's playbooks, as they are on disk.
func _book() -> CustomPlaybook:
	var book := CustomPlaybook.new(book_path)
	book.load_file()
	return book


## Which of their playbooks they play one side of the ball from. Each press
## goes on to the next that has something for that side.
func _playbook_row(book: CustomPlaybook, defense: bool) -> Button:
	return _row("%s playbook:   %s" % ["Defensive" if defense else "Offensive", book.using_label(defense)], "route", _next_playbook.bind(defense))


func _next_playbook(defense: bool) -> void:
	var book := _book()
	if book.playbooks_for(defense).is_empty():
		_shell.detail("Playbooks", "", "You are offered every %s. To play from only some of them, make a playbook in the Creation Center, under Playbook." % ("defensive call" if defense else "play"))
		return
	var err := book.use_playbook(book.next_playbook(1, defense), defense)
	show_page(page, 2 if page == Page.PRACTICE else (3 if defense else 2))
	if err != "":
		_shell.detail("Playbooks", "", err)


## Practice with the ball, or without it.
func _swap_side() -> void:
	practice_defense = not practice_defense
	show_page(Page.PRACTICE, 1)


func _start_practice() -> void:
	start_requested.emit({"mode": "practice", "side": "defense" if practice_defense else "offense"})


func _start() -> void:
	start_requested.emit({"mode": mode, "devices": devices.duplicate(), "team": team, "quarter": QUARTERS[quarter_i]})


## The device a "join" press came from, or NOBODY.
static func joining_device(e: InputEvent) -> int:
	if e is InputEventKey and e.pressed and not e.echo:
		if (e as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return InputSetup.DEV_KEYBOARD
	elif e is InputEventJoypadButton and e.pressed and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A and InputSetup.hears(e):
		return e.device
	return NOBODY


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if page != Page.JOIN:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_back()
		return
	var dev := joining_device(e)
	if dev != NOBODY:
		get_viewport().set_input_as_handled()
		if dev in devices:
			return
		devices.append(dev)
		show_page(Page.OPTIONS, START) if devices.size() >= 2 else show_page(Page.JOIN)
	elif e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if devices.is_empty():
			show_page(Page.PLAY, 1)
		else:
			devices.pop_back()
			show_page(Page.JOIN)


## On the first page it goes to Quit, and from there it quits.
func _back() -> void:
	match page:
		Page.OPTIONS:
			show_page(Page.PLAY, 0 if mode == "1p" else 1)
		Page.PLAY:
			show_page(Page.MODES)
		Page.CREATION:
			show_page(Page.MODES, 5)
		Page.PRACTICE:
			show_page(Page.MODES, 3)
		_:
			if _quit.has_focus():
				get_tree().quit()
			else:
				_quit.grab_focus()
