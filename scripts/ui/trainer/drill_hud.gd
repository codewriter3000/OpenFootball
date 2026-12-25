class_name DrillHud
extends CanvasLayer
## What is on the screen during a drill: which rep it is and the score, how to
## play it before the first rep, the result of each one, the summary at the
## end of the set, and the pause menu.

signal list_requested
signal menu_requested
signal level_requested(level: int)

const SETTLE := 0.5              # seconds before the summary's buttons listen, so that a
                                 # press meant for the last result does not choose one

var game: DrillMatch
var camera: Camera3D
var records: TrainerRecords
var keep_bests := true           # not when the computer is the one playing
var new_best := false            # the set that just ended was one

var _root: Control
var _score: Label
var _best: Label
var _call: Label
var _hint: Label
var _card: Control
var _banner: Control
var _verdict: Label
var _title: Label
var _why: Label
var _points: Label
var _pips: HBoxContainer
var _over: Control
var _pause: Control
var _icons: ReceiverIcons
var _style := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	if game.drill.jumps():
		var jump := JumpPrompt.new()
		jump.game = game
		jump.camera = camera
		_root.add_child(jump)
	elif not game.drill.on_defense():
		var icons := ReceiverIcons.new()
		icons.game = game
		icons.camera = camera
		icons.catching = not game.drill.auto_catch()
		_root.add_child(icons)
		_icons = icons
	else:
		var plays := DefenderIcons.new()
		plays.game = game
		plays.camera = camera
		_root.add_child(plays)
	if game.drill.kicks():
		var meter := KickView.new()
		meter.game = game
		meter.above = 60.0
		_root.add_child(meter)
		var aim := KickAim.new()
		aim.game = game
		game.get_parent().add_child.call_deferred(aim)
	if game.drill.sheds():
		var shed := ShedPrompt.new()
		shed.game = game
		shed.camera = camera
		_root.add_child(shed)
	_build_top()
	_build_banner()
	game.state_changed.connect(_on_state)
	game.rep_ended.connect(_on_rep)
	game.set_ended.connect(_on_set)
	Input.joy_connection_changed.connect(_on_joy_changed)
	_on_state(game.state)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.disconnect(_on_joy_changed)


# ------------------------------------------------------------- the pieces

func _build_top() -> void:
	var d := game.drill
	var bar := ColorRect.new()
	bar.color = Color(0.03, 0.05, 0.09, 0.78)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 54.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	row.add_theme_constant_override("separation", 22)
	bar.add_child(row)
	TrainerUi.label(row, d.title, 21)
	TrainerUi.label(row, "%s   %s" % [d.side()["name"], Drill.LEVELS[d.level]], 16, TrainerUi.SOFT).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 5)
	row.add_child(_pips)
	for i in d.reps:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 16)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pips.add_child(pip)
	_score = TrainerUi.label(row, "", 21)
	_best = TrainerUi.label(row, "", 16, TrainerUi.GOLD)
	_best.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_call = TrainerUi.label(_root, "", 40, TrainerUi.GOLD)
	_outline(_call)
	_call.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_call.offset_top = 62.0
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_hint = TrainerUi.label(_root, "", 17)
	_outline(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -40.0
	_hint.offset_bottom = -12.0
	_hint.offset_left = 16.0        # off to the side: the quarterback can be in the middle


func _build_banner() -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	c.offset_top = 74.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	var box := TrainerUi.panel(c, 16.0)
	box.custom_minimum_size.x = 560.0
	box.add_theme_constant_override("separation", 0)
	_verdict = TrainerUi.label(box, "", 18)
	_title = TrainerUi.label(box, "", 42)
	_why = TrainerUi.label(box, "", 19, Color.WHITE, 560.0)
	_points = TrainerUi.label(box, "", 17, TrainerUi.GOLD)
	for l: Label in [_verdict, _title, _why, _points]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner = c
	_banner.visible = false


func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)


## A panel in the middle of the screen, over everything else.
func _middle(dim: float) -> Array:
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(all)
	if dim > 0.0:
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, dim)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		all.add_child(shade)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(c)
	return [all, TrainerUi.panel(c)]


func _drop(what: Control) -> void:
	if what != null and is_instance_valid(what):
		what.queue_free()


## The device in the person's hands, for the names of the buttons.
func style() -> int:
	var h := game.you as HumanInput
	return h.style() if h != null else Glyphs.Style.KEYBOARD


# -------------------------------------------------------------- the set

func _on_state(s: int) -> void:
	_banner.visible = s == FootballMatch.State.POST_PLAY
	if s != FootballMatch.State.GAME_OVER:
		_drop(_over)
		_over = null
	_show_card(s == FootballMatch.State.PRE_SNAP and not game.begun)
	_refresh()


## How to play it, until the first rep is started.
func _show_card(on: bool) -> void:
	_drop(_card)
	_card = null
	if not on:
		return
	_style = style()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 60.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	var box := TrainerUi.panel(c, 20.0)
	var d := game.drill
	TrainerUi.label(box, d.title.to_upper(), 26)
	TrainerUi.label(box, d.side()["goal"], 17, Color.WHITE, 560.0)
	TrainerUi.controls(box, d.side()["controls"], [_style], 16)
	TrainerUi.label(box, "%s to start" % Glyphs.label("snap", _style), 20, TrainerUi.GOLD)
	_card = c


func _refresh() -> void:
	var d := game.drill
	for i in d.reps:
		var col := Color(1, 1, 1, 0.16)
		if i < game.reps.size():
			col = _colour(game.reps[i])
		elif i == game.reps.size():
			col = Color(1, 1, 1, 0.5)
		(_pips.get_child(i) as ColorRect).color = col
	_score.text = "%d points" % game.score()
	var b := records.best(d.key()) if records != null else {}
	_best.text = "best %d" % b["points"] if not b.is_empty() else ""


func _colour(r: DrillRep) -> Color:
	return TrainerUi.WON if r.won else (TrainerUi.HALF if r.half else TrainerUi.LOST)


func _on_rep(r: DrillRep) -> void:
	var col := _colour(r)
	_verdict.text = "WON" if r.won else ("HALF POINTS" if r.half else "LOST")
	_verdict.add_theme_color_override("font_color", col)
	_title.text = r.title
	_title.add_theme_color_override("font_color", col)
	_why.text = r.why
	_points.text = "+%d" % r.points
	_refresh()


func _on_set() -> void:
	var d := game.drill
	var before := records.best(d.key()).duplicate() if records != null else {}
	new_best = keep_bests and records != null and records.hand_in(d.key(), game.score(), game.wins(), game.reps.size())
	_refresh()
	var made := _middle(0.45)
	_over = made[0]
	var box: VBoxContainer = made[1]
	box.custom_minimum_size.x = 520.0
	TrainerUi.label(box, "%s   %s" % [d.title, Drill.LEVELS[d.level]], 18, TrainerUi.SOFT)
	TrainerUi.label(box, "%d of %d won" % [game.wins(), game.reps.size()] + (", %d for half" % game.halves() if game.halves() > 0 else ""), 38)
	TrainerUi.label(box, "%d points out of %d" % [game.score(), game.reps.size() * 100], 21)
	if new_best:
		TrainerUi.label(box, "NEW PERSONAL BEST" + ("  (it was %d)" % before["points"] if not before.is_empty() else ""), 21, TrainerUi.GOLD)
	elif not before.is_empty():
		TrainerUi.label(box, "Your " + TrainerUi.best_text(before), 17, TrainerUi.GOLD)
	if records != null and records.problem != "":
		TrainerUi.label(box, records.problem, 14, TrainerUi.LOST, 480.0)
	for a: Array in d.averages():
		var v := game.average(a[1])
		TrainerUi.label(box, "%s:  %s" % [a[0], a[2] % v if not is_nan(v) else "-"], 17, TrainerUi.SOFT)
	TrainerUi.label(box, " ", 4)
	var again := TrainerUi.button(box, "Again", game.restart)
	var all: Array[Button] = [again]
	if d.level < Drill.LEVELS.size() - 1:
		all.append(TrainerUi.button(box, "Next level: %s" % Drill.LEVELS[d.level + 1], func() -> void: level_requested.emit(d.level + 1)))
	all.append(TrainerUi.button(box, "Back to the drills", func() -> void: list_requested.emit()))
	for b: Button in all:
		b.disabled = true
	get_tree().create_timer(SETTLE).timeout.connect(func() -> void:
		if _over == null:
			return               # the set has been started again meanwhile
		var there := _over.find_children("*", "Button", true, false)
		for b: Button in there:
			b.disabled = false
		if _pause == null and not there.is_empty():
			(there[0] as Button).grab_focus())


func _process(_dt: float) -> void:
	if get_tree().paused:
		return
	# Picking up another device changes the names on the card.
	if _card != null and style() != _style:
		_show_card(true)
	if _card != null:
		_card.visible = not game.showing_routes()       # out of the way of them
	var live := game.state == FootballMatch.State.LIVE
	var set_up := game.state == FootballMatch.State.PRE_SNAP
	_call.text = game.drill.call_out(game) if live or (set_up and (game.begun or game.showing_routes())) else ""
	if _icons != null:
		_icons.modulate.a = 0.35 if live and not game.drill.may_throw(game) else 1.0
	var s := style()
	var retry := "%s: start the set again      %s: pause" % [Glyphs.label("retry", s), Glyphs.label("pause", s)]
	if set_up and game.begun:
		retry = ("Get ready" if game.drill.on_count() else "%s to snap it" % Glyphs.label("snap", s)) + "      " + retry
	elif game.state == FootballMatch.State.POST_PLAY:
		retry = "%s: next rep      " % Glyphs.label("confirm", s) + retry
	if set_up and game.drill.has_routes():
		retry = "%s (hold): see the routes      " % Glyphs.label("routes", s) + retry
	_hint.text = "" if game.state == FootballMatch.State.GAME_OVER else retry


# ------------------------------------------------------ pause and retry

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or (_pause != null and e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if _pause != null:
			resume()
		else:
			pause()
	elif e.is_action_pressed("retry") and _pause == null:
		get_viewport().set_input_as_handled()
		game.restart()


## `notice` is shown under the heading (a controller came unplugged, say).
func pause(notice: String = "") -> void:
	if _pause != null:
		return
	get_tree().paused = true
	var made := _middle(0.55)
	_pause = made[0]
	var box: VBoxContainer = made[1]
	TrainerUi.label(box, "PAUSED", 28)
	if notice != "":
		TrainerUi.label(box, notice, 16, TrainerUi.GOLD, 620.0)
	TrainerUi.label(box, game.drill.side()["goal"], 16, TrainerUi.SOFT, 620.0)
	TrainerUi.controls(box, game.drill.side()["controls"] + [["Start the set again", "retry"], ["Pause", "pause"]], [0, 1, 2])
	var go := TrainerUi.button(box, "Resume", resume)
	TrainerUi.button(box, "Start the set again", func() -> void:
		resume()
		game.restart())
	TrainerUi.button(box, "Back to the drills", func() -> void:
		resume()
		list_requested.emit())
	TrainerUi.button(box, "Main menu", func() -> void:
		resume()
		menu_requested.emit())
	go.grab_focus()


func resume() -> void:
	_drop(_pause)
	_pause = null
	get_tree().paused = false
	if _over != null:
		for b: Node in _over.find_children("*", "Button", true, false):
			(b as Button).grab_focus()
			break


func _on_joy_changed(device: int, connected: bool) -> void:
	var h := game.you as HumanInput
	if not connected and h != null and h.using_gamepad and h.last_pad == device:
		pause("Your controller was disconnected. Plug it back in, or carry on with the keyboard.")
