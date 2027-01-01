class_name PauseMenu
extends Control
## The pause screen, laid over the stopped game in the manner of the main menu:
## the stats so far, both depth charts, the controls for every kind of device,
## the display settings, and the ways out.
## Esc / Start (Options on a PlayStation pad) opens it, and closes it again.

signal restart_requested
signal menu_requested

enum Page { MAIN, STATS, DEPTH, CONTROLS, OPTIONS, QUIT }

const TABS := 300.0              # how wide the choices are beside a table

## The controls, [what, Glyphs control name or literal text for all three columns]
const LINE := [
	["Snap the ball", "snap"],
	["Show the play art (hold)", "art"],
	["Show everybody's ratings (hold)", "ratings"],
	["Change the protection", "lb"],
	["Change a receiver's route", "rb_line"],
	["Joker call: flip the slide", "away"],
	["Flip the play (also when choosing one)", "flip"],
	["Play designer (when choosing a play)", "designer"],
]
const RUNNING := [
	["Move", "move"],
	["Sprint", "sprint"],
	["Juke left / right", "juke"],
	["Spin", "east"],
	["Truck", "south"],
	["Dive", "west"],
	["Option, after the snap: keep it", "keep"],
	["Option, after the snap: pitch it", "pitch"],
]
const PASSING := [
	["Throw to a receiver", ["J  K  L  I  O", "X  A  B  Y  RB", "Square  Cross  Circle  Triangle  R1"]],
	["Lob / touch / bullet", ["tap / press / hold", "tap / press / hold", "tap / press / hold"]],
	["Step in the pocket, flick to sidestep", ["Q / E to sidestep", "Right stick", "Right stick"]],
	["Throw the ball away", "away"],
]
const CATCHING := [
	["Aggressive catch", "north"],
	["Catch on the run", "west"],
	["Possession catch", "south"],
]
const DEFENSE := [
	["Pick your defender (before the snap)", "bumpers"],
	["Switch to the man nearest the ball", "east"],
	["Strafe (hold); with sprint, a fast shuffle", "strafe"],
	["Aggressive tackle", "hitstick"],
	["Conservative tackle; fight off a block", "south"],
]
const IN_THE_AIR := [
	["Intercept (hold)", "north"],
	["Swat it down", "west"],
	["Let him catch it and hit him", "south"],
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
	["After a play, late or far behind (hold): no huddle", "north"],
	["After a play, late or far behind (hold): spike the ball", "east"],
	["Choosing a play: chew the clock, or stop", "art"],
	["Between plays: timeout", "timeout"],
]
const GENERAL := [
	["Pause", "pause"],
]
const OFFENSE_ROLES := ["QB", "RB", "X", "Z", "H", "Y", "LT", "LG", "C", "RG", "RT", "K"]
const DEFENSE_ROLES := ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "CB1", "CB2", "FS", "SS"]
## Whose place each man on the bench takes when he comes on.
const RELIEF := {"RB": "RB2", "Y": "TE2", "H": "WR4", "DT2": "DL5", "DE2": "DL6", "MLB": "LB4", "CB2": "DB5", "SS": "DB6"}

var game: FootballMatch
var book: CustomPlaybook         # the player's own, or null
var _book_error := ""            # why the choice of playbook could not be saved
var full_game := false
var franchise := false           # a franchise game: no restart, and leaving goes back to the league
var online := false              # the other player goes on playing: nothing stops, and there is no restart
var page: int = Page.MAIN
var _shell: MenuShell
var _notice: Label
var _sheet: PanelContainer       # the table beside the tabs
var _opened := 0                 # how many times it has been, so a late unpausing knows it is out of date


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_shell = MenuShell.new("", "PAUSED" if not online else "MENU", _small_print())
	add_child(_shell)

	_notice = Look.label("The game goes on while this is open." if online else "", 17, Look.GOLD, Look.strong)
	_notice.position = Vector2(MenuShell.EDGE, 94)
	add_child(_notice)

	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override("panel", Look._pad(Look.panel(0.88), 28, 20))
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.offset_left = MenuShell.EDGE + TABS + 26.0
	_sheet.offset_right = -MenuShell.EDGE
	_sheet.offset_top = 124.0
	_sheet.offset_bottom = -MenuShell.FOOT - 24.0
	add_child(_sheet)


func _small_print() -> String:
	if not full_game or game == null:
		return "Practice"
	return "%s at %s" % [game.teams[1].nickname, game.teams[0].nickname]


# ------------------------------------------------------------------ the pages

func show_page(to: int, focus: int = 0) -> void:
	page = to
	_shell.clear()
	_shell.detail("", "", "")
	_sheet.visible = page in [Page.STATS, Page.DEPTH, Page.CONTROLS]
	_shell.hold.offset_right = MenuShell.EDGE + (TABS if _sheet.visible else MenuShell.COLUMN)
	# Beside a table the choices start level with it.
	_shell.hold.alignment = BoxContainer.ALIGNMENT_BEGIN if _sheet.visible else BoxContainer.ALIGNMENT_CENTER
	_shell.hold.offset_top = 124.0 if _sheet.visible else 112.0
	_shell.prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Resume" if page == Page.MAIN else "Back"]]
	var rows: Array[Button] = []
	match page:
		Page.MAIN:
			rows = _main()
		Page.STATS:
			_shell.title("Stats")
			rows.append(_tab("Team", "bars", _team_stats))
			for side in 2:
				rows.append(_tab(game.teams[side].nickname, "person", _player_stats.bind(side)))
		Page.DEPTH:
			_shell.title("Depth chart")
			for side in 2:
				var t := game.teams[side]
				rows.append(_tab("%s offense" % t.abbr, "football", _depth.bind(side, OFFENSE_ROLES)))
				rows.append(_tab("%s defense" % t.abbr, "shield", _depth.bind(side, DEFENSE_ROLES)))
		Page.CONTROLS:
			_shell.title("Controls")
			rows.append(_tab("At the line", "list", _controls.bind([["At the line", LINE], ["Any time", GENERAL]])))
			rows.append(_tab("Running", "route", _controls.bind([["With the ball", RUNNING]])))
			rows.append(_tab("Passing", "football", _controls.bind([["In the pocket", PASSING], ["Ball in the air", CATCHING]])))
			rows.append(_tab("Defense", "shield", _controls.bind([["Defense", DEFENSE], ["Ball in the air", IN_THE_AIR]])))
			if full_game:
				rows.append(_tab("Kicks and clock", "clock", _controls.bind([["Kicking", KICKING], ["The clock", CLOCK]])))
		Page.OPTIONS:
			rows = _options()
		Page.QUIT:
			rows = _ways_out()
	if page != Page.MAIN:
		rows.append(_shell.row("Back", "back", _back))
		if not _sheet.visible:
			rows[-1].focus_entered.connect(_shell.detail.bind("", "", ""))
	rows[0].focus_neighbor_top = rows[-1].get_path()
	rows[-1].focus_neighbor_bottom = rows[0].get_path()
	MenuShell.focus_soon(rows[clampi(focus, 0, rows.size() - 1)])


## A row, and what the panel at the lower right says while it is chosen.
func _row(text: String, icon: String, action: Callable, head: String, meta: String, says: String, go: String = "", extra := Callable()) -> Button:
	var r := _shell.row(text, icon, action)
	r.focus_entered.connect(func() -> void:
		_shell.detail(head, meta, says, go, action, extra.call() if extra.is_valid() else null))
	return r


## A row that shows a table as soon as it is reached.
func _tab(text: String, icon: String, fill: Callable) -> Button:
	var show := func() -> void:
		for c: Node in _sheet.get_children():
			_sheet.remove_child(c)
			c.queue_free()
		fill.call()
	var r := _shell.row(text, icon, show)
	r.focus_entered.connect(show)
	return r


func _main() -> Array[Button]:
	var rows: Array[Button] = []
	var d := game.drive
	var where := "%s at %s" % [d.down_text(), _spot(d.ball_on)]
	if full_game:
		var g := game.rules
		var ball := "%s have the ball, %s." % [game.teams[g.poss].nickname, where]
		if d.is_kickoff:
			ball = "%s are about to kick off." % game.teams[g.poss].nickname
		elif d.is_try:
			ball = "%s are trying for the extra point." % game.teams[g.poss].nickname
		rows.append(_row("Resume", "play", close, "Resume", "%s  •  %s" % [g.quarter_text(), g.clock_text()], ball, "Back to the game", _score))
	else:
		rows.append(_row("Resume", "play", close, "Resume", "Practice", where + ".", "Back to the field"))
	rows.append(_row("Stats", "bars", show_page.bind(Page.STATS), "Stats", "", "Yards, first downs and turnovers for both teams, and what every player has done.", "See the stats"))
	rows.append(_row("Depth Chart", "list", show_page.bind(Page.DEPTH), "Depth chart", "", "Who starts where for both teams, how good he is there, and who comes on for him.", "See the players"))
	rows.append(_row("Controls", "gamepad", show_page.bind(Page.CONTROLS), "Controls", "", "Every button, for the keyboard, Xbox and PlayStation controllers.", "See the buttons"))
	rows.append(_row("Options", "gear", show_page.bind(Page.OPTIONS), "Options", "", "The camera, the window, how smooth the picture is, and the playbook you play from.", "Change the options"))
	var says := "Start over, go back to the main menu, or close Open Football."
	if franchise:
		says = "Go back to your franchise, or close Open Football. The game stays unplayed."
	elif online:
		says = "Leave the game, or close Open Football. That ends it for the other player too."
	rows.append(_row("Quit Game", "power", show_page.bind(Page.QUIT), "Quit game", "", says, "Ways out"))
	return rows


static func _spot(yards: float) -> String:
	var line := FieldGeo.yard_line_text(yards)
	if line == "50":
		return "midfield"
	return line.replace("OWN", "their own").replace("OPP", "the opponent's")


func _score() -> Control:
	var t := game.teams
	var card := MatchupCard.make(t[0], t[1], _held(0), _held(1))
	card.score = game.rules.score
	return card


func _held(side: int) -> String:
	var left := game.rules.timeouts[side]
	return "%d timeout%s left" % [left, "" if left == 1 else "s"]


func _options() -> Array[Button]:
	_shell.title("Options")
	var rows: Array[Button] = []
	rows.append(_row("Camera:   %s" % GameSettings.CAMERAS[GameSettings.camera][0], "target", _change.bind(0), "Camera", "",
		"How far behind the play the camera stands. Further back shows more of the field."))
	rows.append(_row("Fullscreen:   %s" % _on(GameSettings.fullscreen), "copy", _change.bind(1), "Fullscreen", "",
		"Fill the whole screen, or play in a window."))
	rows.append(_row("V-sync:   %s" % _on(GameSettings.vsync), "clock", _change.bind(2), "V-sync", "",
		"Keeps the picture from tearing. Turn it off if the game feels slow to answer."))
	rows.append(_row("Smooth edges:   %s" % GameSettings.EDGES[GameSettings.edges][0], "bolt", _change.bind(3), "Smooth edges", "",
		"Takes the steps out of lines and outlines. Lower it if the game stutters."))
	if book != null and not online:
		for defense: bool in [false, true]:
			if not sides_played()[int(defense)]:
				continue
			var what := "defensive calls" if defense else "plays"
			var says := "The %s you are offered. Press to go on to the next of your playbooks that has some." % what
			if book.playbooks_for(defense).is_empty():
				says = "You are offered every one of the %s. To play from only some of them, make a playbook in the Creation Center." % what
			rows.append(_row("%s playbook:   %s" % ["Defensive" if defense else "Offensive", book.using_label(defense)], "route", _next_playbook.bind(defense),
				"Defensive playbook" if defense else "Offensive playbook", "", says if _book_error == "" else _book_error))
	return rows


## The sides of the ball somebody plays in this game, [offense, defense]:
## both, but for practice and for a franchise played on one side only.
func sides_played() -> Array[bool]:
	if game == null:
		return [true, true]
	if not full_game:
		return [game.is_human(game.input), game.is_human(game.def_input)]
	var out: Array[bool] = [false, false]
	for i in 2:
		out[0] = out[0] or game.is_human(game.controllers[i])
		out[1] = out[1] or game.is_human(game.defense_of(i))
	return out


## Plays one side from the next of the player's playbooks, from the next call on.
func _next_playbook(defense: bool = false) -> void:
	_book_error = book.use_playbook(book.next_playbook(1, defense), defense)
	show_page(Page.OPTIONS, 5 if defense and sides_played()[0] else 4)


static func _on(yes: bool) -> String:
	return "On" if yes else "Off"


func _change(which: int) -> void:
	match which:
		0:
			GameSettings.camera = (GameSettings.camera + 1) % GameSettings.CAMERAS.size()
		1:
			GameSettings.fullscreen = not GameSettings.fullscreen
		2:
			GameSettings.vsync = not GameSettings.vsync
		3:
			GameSettings.edges = (GameSettings.edges + 1) % GameSettings.EDGES.size()
	GameSettings.apply(get_viewport())
	GameSettings.save()
	show_page(Page.OPTIONS, which)


func _ways_out() -> Array[Button]:
	_shell.title("Quit game")
	var rows: Array[Button] = []
	if not franchise and not online:
		var what := "game" if full_game else "drive"
		rows.append(_row("Restart %s" % what, "restart", _leave.bind(restart_requested), "Restart %s" % what, "",
			"The same teams again, from the kickoff. The score and the stats are lost." if full_game else "A fresh set of downs from where practice starts."))
	if franchise:
		rows.append(_row("Back to franchise", "trophy", _leave.bind(menu_requested), "Back to franchise", "", "The game stays unplayed. You can start it again from the schedule."))
	elif online:
		rows.append(_row("Leave the game", "globe", _leave.bind(menu_requested), "Leave the game", "", "This ends the game for both of you."))
	else:
		rows.append(_row("Main menu", "football", _leave.bind(menu_requested), "Main menu", "", "This game is not saved." if full_game else "Practice is over whenever you say so."))
	rows.append(_row("Quit to desktop", "exit", func() -> void: get_tree().quit(), "Quit to desktop", "",
		"Close Open Football. " + ("The game stays unplayed." if franchise else "This game is not saved." if full_game else "")))
	return rows


func _leave(what: Signal) -> void:
	visible = false
	get_tree().paused = false
	what.emit()


# ----------------------------------------------------------------- the tables

func _team_stats() -> void:
	var v := _page()
	v.add_theme_constant_override("separation", 4)
	var heads := HBoxContainer.new()
	v.add_child(heads)
	for side in 2:
		var t := game.teams[side]
		var name := _text(t.nickname.to_upper(), 26, Look.WHITE, Look.display)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		heads.add_child(name)
	var s := game.stats
	if full_game:
		var g := game.rules
		_versus(v, "Points", [g.score[0], g.score[1]])
	_versus(v, "Total yards", [s.total_yards(0), s.total_yards(1)])
	for row: Array in [["Passing yards", "pass_yards"], ["Rushing yards", "rush_yards"], ["First downs", "first_downs"]]:
		_versus(v, row[0], [s.team[0][row[1]], s.team[1][row[1]]])
	var thirds: Array = []
	for side in 2:
		thirds.append("%d of %d" % [s.team[side]["thirds_made"], s.team[side]["thirds"]])
	_versus(v, "Third downs made", [s.team[0]["thirds_made"], s.team[1]["thirds_made"]], thirds)
	_versus(v, "Turnovers", [s.team[0]["turnovers"], s.team[1]["turnovers"]])
	_versus(v, "Sacks", [s.team[0]["sacks"], s.team[1]["sacks"]])
	if full_game:
		var held := game.rules.held
		_versus(v, "Time with the ball", [held[0], held[1]], [_time(held[0]), _time(held[1])])


## One figure for both teams, with a bar showing whose is bigger.
func _versus(parent: Control, what: String, much: Array, says: Array = []) -> void:
	var b := StatBar.new()
	b.what = what
	b.much = much
	b.says = says if not says.is_empty() else [str(roundi(much[0])), str(roundi(much[1]))]
	b.tints = [game.teams[0].primary, game.teams[1].primary]
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(b)


static func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _player_stats(side: int) -> void:
	var v := _page()
	v.add_child(_text(game.teams[side].full_name().to_upper(), 26, Look.WHITE, Look.display))
	var s := game.stats
	if s.men[side].is_empty():
		v.add_child(_text("Nobody on this team has done anything yet. Run a play and look again.", 17, Look.SOFT))
		return
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 40)
	v.add_child(halves)
	var ball := _half(halves)
	var rest := _half(halves)
	_lines(ball, side, "Passing", ["C/A", "Yds", "TD", "Int"], "att", "pass_yards", 2, func(m: Dictionary) -> Array:
		return ["%d/%d" % [m["comp"], m["att"]], _n(m["pass_yards"]), str(m["pass_td"]), str(m["pass_int"])])
	_lines(ball, side, "Rushing", ["Att", "Yds", "Avg", "TD"], "rush", "rush_yards", 4, func(m: Dictionary) -> Array:
		return [str(m["rush"]), _n(m["rush_yards"]), "%.1f" % (m["rush_yards"] / m["rush"]), str(m["rush_td"])])
	_lines(ball, side, "Receiving", ["Rec", "Yds", "Avg", "TD"], "rec", "rec_yards", 5, func(m: Dictionary) -> Array:
		return [str(m["rec"]), _n(m["rec_yards"]), "%.1f" % (m["rec_yards"] / m["rec"]), str(m["rec_td"])])
	_lines(rest, side, "Tackling", ["Tkl", "Sack"], "tackles", "tackles", 6, func(m: Dictionary) -> Array:
		return [str(m["tackles"]), str(m["sacks"])])
	_lines(rest, side, "Interceptions", ["Int", "Yds"], "int", "int", 2, func(m: Dictionary) -> Array:
		return [str(m["int"]), _n(m["int_yards"])])
	_lines(rest, side, "Field goals", ["Made", "Long"], "fg_att", "fg", 1, func(m: Dictionary) -> Array:
		return ["%d/%d" % [m["fg"], m["fg_att"]], _n(m["fg_long"]) if m["fg"] > 0 else "–"])
	_lines(rest, side, "Punting", ["Punts", "Avg"], "punts", "punts", 1, func(m: Dictionary) -> Array:
		return [str(m["punts"]), "%.1f" % (m["punt_yards"] / m["punts"])])


func _half(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.25 if parent.get_child_count() == 0 else 1.0
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)
	return v


## The men of a team who have something in `key`, at most `most` of them.
func _lines(parent: Control, side: int, head: String, columns: Array, key: String, by: String, most: int, figures: Callable) -> void:
	var men := game.stats.leaders(side, key, by)
	if men.is_empty():
		return
	var grid := _grid(parent, columns.size() + 1)
	grid.add_theme_constant_override("h_separation", 16)
	_head_row(grid, [head] + columns, true)
	for p: PlayerData in men.slice(0, most):
		_cell(grid, "%s. %s" % [p.full_name.left(1), p.last_name()], Look.WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for f: String in figures.call(game.stats.line(side, p)):
			var c := _cell(grid, f, Look.WHITE, Look.strong)
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c.custom_minimum_size.x = 42


static func _n(yards: float) -> String:
	return str(roundi(yards))


func _depth(side: int, roles: Array) -> void:
	var t := game.teams[side]
	var v := _page()
	v.add_child(_text(t.full_name().to_upper(), 26, Look.WHITE, Look.display))
	var relief := not t.bench.is_empty()
	var heads := ["Position", "No.", "Starter", "Overall"]
	if relief:
		heads.append_array(["Off the bench", "Overall"])
	var grid := _grid(v, heads.size())
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_head_row(grid, heads)
	for role: String in roles:
		var p := t.roster.get(role) as PlayerData
		if p == null:
			continue
		_cell(grid, DepthChart.LABELS[role], Look.SOFT)
		_cell(grid, str(p.number), Look.DIM, Look.strong)
		_cell(grid, p.full_name, Look.WHITE, Look.strong).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_overall(grid, DepthChart.fit(role, p))
		if not relief:
			continue
		var sub := t.bench.get(RELIEF.get(role, "")) as PlayerData
		_cell(grid, sub.full_name if sub != null else "", Look.SOFT).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if sub != null:
			_overall(grid, DepthChart.fit(role, sub))
		else:
			_cell(grid, "")


func _overall(grid: GridContainer, much: int) -> void:
	var col := Look.GOOD if much >= 85 else Look.WHITE if much >= 70 else Look.SOFT
	_cell(grid, str(much), col, Look.heavy)


## Tables of controls, [heading, rows] after [heading, rows].
func _controls(sections: Array) -> void:
	var v := _page()
	var grid := _grid(v, 4)
	for section: Array in sections:
		if section != sections[0]:
			for i in 4:
				_cell(grid, "").custom_minimum_size.y = 8
		_head_row(grid, [section[0], "Keyboard", "Xbox", "PlayStation"] if section == sections[0] else [section[0], "", "", ""])
		for row: Array in section[1]:
			_cell(grid, row[0], Look.SOFT).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for style in 3:
				_cell(grid, row[1][style] if row[1] is Array else Glyphs.label(row[1], style), Look.WHITE, Look.strong)


func _page() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_sheet.add_child(v)
	return v


func _grid(parent: Control, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)
	return grid


func _head_row(grid: GridContainer, heads: Array, figures: bool = false) -> void:
	for i in heads.size():
		var c := _cell(grid, heads[i], Look.GOLD if i == 0 else Look.DIM, Look.strong)
		c.add_theme_font_size_override("font_size", 15)
		if figures and i > 0:
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _cell(grid: GridContainer, text: String, col: Color = Look.WHITE, font: Font = null) -> Label:
	var l := _text(text, 16, col, font)
	grid.add_child(l)
	return l


func _text(text: String, size_: int, col: Color, font: Font = null) -> Label:
	return Look.label(text, size_, col, font)


# ------------------------------------------------------------ coming and going

## `notice` is shown under the heading (a controller came unplugged, say).
func open(notice: String = "") -> void:
	_opened += 1
	if notice != "":
		_notice.text = notice
	elif not online:
		_notice.text = ""
	visible = true
	get_tree().paused = not online
	show_page(Page.MAIN)


## The game waits for the next tick, or the press that closed this would also
## snap the ball or throw it.
func close() -> void:
	visible = false
	var this := _opened
	await get_tree().physics_frame
	await get_tree().physics_frame
	if this == _opened:
		get_tree().paused = false


func _back() -> void:
	if page == Page.MAIN:
		close()
	else:
		show_page(Page.MAIN, page)


func _input(e: InputEvent) -> void:
	if not visible:
		return
	# Esc is both of these: it goes back a page before it closes anything.
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(e: InputEvent) -> void:
	if not visible and e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		open()
