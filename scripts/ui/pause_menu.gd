class_name PauseMenu
extends Control
## Pause overlay with the control reference for every kind of device.
## Esc / Start (Options on a PlayStation pad) toggles it.

signal restart_requested
signal menu_requested

## [what, Glyphs control name or literal text for all three columns]
const OFFENSE := [
	["Move", "move"],
	["Sprint", "sprint"],
	["Snap", "snap"],
	["Show play art (hold)", "art"],
	["Show everybody's ratings (hold)", "ratings"],
	["At the line: change the protection", "lb"],
	["  change a receiver's route", "rb_line"],
	["  joker: flip the slide", "away"],
	["  flip the play (also when choosing one)", "flip"],
	["Option, after the snap: keep it", "keep"],
	["  pitch it", "pitch"],
	["Throw to a receiver", ["J  K  L  I  O", "X  A  B  Y  RB", "Square  Cross  Circle  Triangle  R1"]],
	["  lob / touch / bullet", ["tap / press / hold", "tap / press / hold", "tap / press / hold"]],
	["Step in the pocket, flick to sidestep", ["Q / E to sidestep", "Right stick", "Right stick"]],
	["Throw the ball away", "away"],
	["Ball in the air: aggressive catch", "north"],
	["  catch on the run (RAC)", "west"],
	["  possession catch", "south"],
	["  timing: press as the ring closes into the green", ["", "", ""]],
	["Juke left / right", "juke"],
	["Spin", "east"],
	["Truck", "south"],
	["Dive", "west"],
]
const DEFENSE := [
	["Pick your defender (before the snap)", "bumpers"],
	["Switch to the man nearest the ball", "east"],
	["Strafe (hold); with sprint, a fast shuffle", "strafe"],
	["Aggressive tackle", "hitstick"],
	["Conservative tackle; fight off a block", "south"],
	["Ball in the air (hold): intercept", "north"],
	["  swat it down", "west"],
	["  let him catch it and hit him", "south"],
]
const KICKING := [
	["Aim", "move"],
	["Meter: start, power, accuracy", "snap"],
	["At the line: make it a fake run / fake pass", "bumpers"],
	["Rugby punt, drop kick: run with it", "move"],
	["Kick coming down: fair catch", "north"],
	["In your own end zone with it: take a knee", "west"],
	["Rushing a kick: jump to block it", "north"],
]
const CLOCK := [
	["After a play (hold): no huddle", "north"],
	["  spike the ball", "east"],
	["Between plays: timeout", "timeout"],
]
const GENERAL := [
	["Play designer (choosing a play)", "designer"],
	["Pause", "pause"],
]

var full_game := false
var franchise := false           # a franchise game: no restart, and leaving goes back to the league
var online := false             # the other player goes on playing: nothing stops, and there is no restart
var pages: Array[GridContainer] = []
var _resume: Button
var _notice: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.97)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	centre.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var head := Label.new()
	head.text = "PAUSED" if not online else "MENU  (the game goes on)"
	head.add_theme_font_size_override("font_size", 22)
	vb.add_child(head)
	_notice = Label.new()
	_notice.add_theme_font_size_override("font_size", 16)
	_notice.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3))
	_notice.visible = false
	vb.add_child(_notice)

	pages = [_page(vb, [["OFFENSE", OFFENSE], ["DEFENSE", DEFENSE], ["", GENERAL]])]
	if full_game:
		pages.append(_page(vb, [["KICKING", KICKING], ["THE CLOCK", CLOCK]]))
		pages[1].visible = false

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	vb.add_child(buttons)
	_resume = _button("Resume", buttons)
	_resume.pressed.connect(close)
	if not franchise and not online:
		var restart := _button("Restart game" if full_game else "Restart drive", buttons)
		restart.pressed.connect(func() -> void:
			close()
			restart_requested.emit())
	if pages.size() > 1:
		var other := _button("Kicks and clock", buttons)
		other.pressed.connect(func() -> void:
			var second := not pages[1].visible
			pages[0].visible = not second
			pages[1].visible = second
			other.text = "Offense and defense" if second else "Kicks and clock")
	var menu := _button("Back to franchise (game stays unplayed)" if franchise else "Leave the game" if online else "Main menu", buttons)
	if franchise:
		menu.custom_minimum_size.x = 330
	menu.pressed.connect(func() -> void:
		close()
		menu_requested.emit())
	var quit := _button("Quit", buttons)
	quit.pressed.connect(func() -> void: get_tree().quit())


## A table of controls, [heading, rows] after [heading, rows].
func _page(parent: Control, sections: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 0)
	parent.add_child(grid)
	for section: Array in sections:
		var heads: Array = [section[0], "Keyboard", "Xbox", "PlayStation"] if section == sections[0] else [section[0], "", "", ""]
		for h: String in heads:
			_cell(grid, h, 12, Color(0.65, 0.70, 0.80))
		for row: Array in section[1]:
			_cell(grid, row[0], 13, Color.WHITE)
			for style in 3:
				var text: String = row[1][style] if row[1] is Array else Glyphs.label(row[1], style)
				_cell(grid, text, 13, Color.WHITE)
	return grid


func _cell(grid: GridContainer, text: String, fs: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	grid.add_child(l)


func _button(text: String, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 34)
	parent.add_child(b)
	return b


## `notice` is shown under the heading (a controller came unplugged, say).
func open(notice: String = "") -> void:
	_notice.text = notice
	_notice.visible = notice != ""
	visible = true
	get_tree().paused = not online
	_resume.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
