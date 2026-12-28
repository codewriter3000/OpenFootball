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

enum Page { MODES, JOIN, OPTIONS }

const QUARTERS := [120.0, 180.0, 300.0, 480.0]
const NOBODY := -99
const GOLD := Color(1.0, 0.86, 0.3)
const SOFT := Color(0.75, 0.80, 0.88)
const TINTS := [Color(1.0, 0.9, 0.2), Color(0.3, 0.85, 1.0)]

var teams: Array[TeamData] = []
var page: int = Page.MODES
var mode := "1p"
var devices: Array[int] = []     # who has joined a two-player game, in order
var team := 0                    # the team player one takes
var quarter_i := 2
var _box: VBoxContainer


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if teams.is_empty():
		teams = Teams.both(RandomNumberGenerator.new())
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.07, 0.10)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = Color(0.10, 0.27, 0.13)
	stripe.anchor_right = 1.0
	stripe.anchor_top = 0.62
	stripe.anchor_bottom = 1.0
	add_child(stripe)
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
	panel.custom_minimum_size = Vector2(560, 0)
	centre.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)
	show_page(Page.MODES)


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
	b.pressed.connect(action)
	_box.add_child(b)
	return b


func show_page(to: int, focus: int = 0) -> void:
	page = to
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var buttons: Array[Button] = []
	match page:
		Page.MODES:
			_label("OPEN FOOTBALL", 46)
			_label("%s  vs  %s" % [teams[0].full_name(), teams[1].full_name()], 16, SOFT)
			_label(" ", 6)
			buttons.append(_button("1 Player vs CPU", _choose.bind("1p")))
			buttons.append(_button("2 Players, head to head", _choose.bind("2p")))
			buttons.append(_button("Play Online", func() -> void: online_requested.emit()))
			buttons.append(_button("Practice drive", _choose.bind("practice")))
			buttons.append(_button("Franchise", func() -> void: franchise_requested.emit()))
			buttons.append(_button("Skills Trainer", func() -> void: trainer_requested.emit()))
			buttons.append(_button("Quit", func() -> void: get_tree().quit()))
			_label("Move: arrows / D-pad / stick     Choose: Enter / (A) / Cross", 14, SOFT)
		Page.JOIN:
			_label("WHO IS PLAYING?", 34)
			_label("Each player: press Enter on the keyboard, or A / Cross on your controller.", 16, SOFT)
			_label(" ", 6)
			for i in 2:
				if i < devices.size():
					_label("Player %d   %s" % [i + 1, describe(devices[i])], 24, TINTS[i])
				else:
					_label("Player %d   press a button to join" % (i + 1), 24, Color(1, 1, 1, 0.45))
			_label(" ", 6)
			var pads := Input.get_connected_joypads().size()
			_label("%d controller%s connected.     Back: Esc / (B) / Circle" % [pads, "" if pads == 1 else "s"], 14, SOFT)
		Page.OPTIONS:
			_label("1 PLAYER VS CPU" if mode == "1p" else "2 PLAYERS", 34)
			if mode == "2p":
				for i in 2:
					_label("Player %d   %s   %s" % [i + 1, describe(devices[i]), teams[team if i == 0 else 1 - team].full_name()], 16, TINTS[i])
			_label(" ", 6)
			var who := "Your team" if mode == "1p" else "Player 1's team"
			buttons.append(_button("%s:   %s" % [who, teams[team].full_name()], _swap_team))
			buttons.append(_button("Quarter length:   %d minutes" % int(QUARTERS[quarter_i] / 60.0), _next_quarter))
			buttons.append(_button("Start game", _start))
			buttons.append(_button("Back", show_page.bind(Page.MODES)))
			_label("Enter / (A) / Cross changes a setting.", 14, SOFT)
	if not buttons.is_empty():
		var b := buttons[clampi(focus, 0, buttons.size() - 1)]
		# Deferred: the button is not laid out yet. It may be gone again by then
		# (two page changes in one frame), so check first.
		(func() -> void:
			if is_instance_valid(b) and b.is_inside_tree():
				b.grab_focus()).call_deferred()


## "Keyboard", "Xbox controller 1", ...
static func describe(device: int) -> String:
	if device == InputSetup.DEV_KEYBOARD:
		return "Keyboard"
	return "%s %d" % [Glyphs.style_name(Glyphs.pad_style(device)), device + 1]


func _choose(what: String) -> void:
	mode = what
	match what:
		"practice":
			start_requested.emit({"mode": "practice"})
		"1p":
			show_page(Page.OPTIONS, 2)
		"2p":
			devices.clear()
			show_page(Page.JOIN)


func _swap_team() -> void:
	team = 1 - team
	show_page(Page.OPTIONS, 0)


func _next_quarter() -> void:
	quarter_i = (quarter_i + 1) % QUARTERS.size()
	show_page(Page.OPTIONS, 1)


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
	if not is_visible_in_tree() or page != Page.JOIN:
		return
	var dev := joining_device(e)
	if dev != NOBODY:
		get_viewport().set_input_as_handled()
		if dev in devices:
			return
		devices.append(dev)
		show_page(Page.OPTIONS, 2) if devices.size() >= 2 else show_page(Page.JOIN)
	elif e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if devices.is_empty():
			show_page(Page.MODES, 1)
		else:
			devices.pop_back()
			show_page(Page.JOIN)
