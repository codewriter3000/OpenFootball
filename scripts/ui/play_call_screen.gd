class_name PlayCallScreen
extends Control
## One person's play-call panel: a grid of play cards with diagrams. It shows
## offensive plays when their team has the ball and defensive calls when it
## does not. Move with the stick / arrows / WASD, call with A / Enter / Space,
## or click.
##
## A one-player game has a single panel across the bottom. A two-player game
## has one each, left and right, and each only listens to its own device.

signal designer_requested(defense: bool)

enum Where { CENTRE, LEFT, RIGHT }

const COLS := 3
const ROWS_HEIGHT := 302.0       # two rows of cards; more than that scrolls

var game: FootballMatch
var who: InputProvider = null    # the person using this panel; null = nobody (demo)
var where: int = Where.CENTRE
var selected := 0
var cards: Array[PanelContainer] = []
var title: Label
var blurb: Label
var arts: Array[PlayArt] = []
var _items: Array = []           # PlayData or DefPlayData, one per card
var _defense := false
var flipped := false             # the plays are shown, and called, the other way round
var _flip_button: Button
var _signature := ""
var _grid: GridContainer
var _scroll: ScrollContainer
var _ready_label: Label
var _designer_button: Button
var _shown_spot := Vector2.INF
var _cool := 0.0                 # ignore the press that closed the designer
var _sb_normal: StyleBoxFlat
var _sb_selected: StyleBoxFlat


func cols() -> int:
	return COLS if where == Where.CENTRE else 2


func _prefix() -> String:
	var h := who as HumanInput
	return h.prefix if h != null else ""


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -424
	panel.offset_bottom = -14
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN     # taller content pushes the top up, not the bottom off the screen
	match where:
		Where.CENTRE:
			panel.anchor_left = 0.5
			panel.anchor_right = 0.5
			panel.offset_left = -506
			panel.offset_right = 506
		Where.LEFT:
			panel.anchor_left = 0.0
			panel.anchor_right = 0.5
			panel.offset_left = 12
			panel.offset_right = -6
		Where.RIGHT:
			panel.anchor_left = 0.5
			panel.anchor_right = 1.0
			panel.offset_left = 6
			panel.offset_right = -12
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.10, 0.90)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	sb.border_color = who.tint if who != null and where != Where.CENTRE else Color(1, 1, 1, 0.12)
	sb.set_border_width_all(2 if where != Where.CENTRE else 1)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	title = Label.new()
	title.add_theme_font_size_override("font_size", 22 if where == Where.CENTRE else 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	var head := HBoxContainer.new()
	head.add_child(title)
	_flip_button = Button.new()
	_flip_button.focus_mode = Control.FOCUS_NONE
	_flip_button.pressed.connect(flip)
	head.add_child(_flip_button)
	_designer_button = Button.new()
	_designer_button.focus_mode = Control.FOCUS_NONE      # Enter and Space call plays here
	_designer_button.pressed.connect(func() -> void: designer_requested.emit(_defense))
	head.add_child(_designer_button)
	vb.add_child(head)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.y = ROWS_HEIGHT
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = cols()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_grid)

	_ready_label = Label.new()
	_ready_label.text = "READY"
	_ready_label.add_theme_font_size_override("font_size", 44)
	_ready_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.60))
	_ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ready_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ready_label.custom_minimum_size.y = ROWS_HEIGHT
	_ready_label.visible = false
	vb.add_child(_ready_label)

	_sb_normal = StyleBoxFlat.new()
	_sb_normal.bg_color = Color(0.10, 0.12, 0.17)
	_sb_normal.set_corner_radius_all(6)
	_sb_normal.set_border_width_all(3)
	_sb_normal.border_color = Color(1, 1, 1, 0.10)
	_sb_normal.set_content_margin_all(6)
	_sb_selected = _sb_normal.duplicate()
	# In a two-player game each person's cursor is in their own colour.
	_sb_selected.border_color = who.tint if who != null and where != Where.CENTRE else Color(1.0, 0.85, 0.2)
	_sb_selected.bg_color = Color(0.16, 0.19, 0.27)

	blurb = Label.new()
	blurb.add_theme_font_size_override("font_size", 15)
	blurb.add_theme_color_override("font_color", Color(0.80, 0.84, 0.92))
	blurb.clip_text = true
	vb.add_child(blurb)
	rebuild()


## True when this panel is choosing for the defense right now.
func on_defense() -> bool:
	return who != null and game.def_input == who and game.input != who


## What can be called from this panel at the moment.
func _list() -> Array:
	var out: Array = []
	if on_defense():
		out.append_array(game.user_def_plays)
		return out
	# The kicks go first when they are on offer: on a try the extra point is
	# the usual choice, and on fourth down they should not be hidden.
	out.append_array(game.offered_specials())
	out.append_array(game.plays)
	return out


func _sign(items: Array) -> String:
	var parts: Array[String] = ["D" if on_defense() else "O"]
	for it: Variant in items:
		parts.append(it.id)
	return "|".join(parts)


## Makes a card for every play. Called again whenever the playbook changes.
## `select` is the id of a play to move the selection to.
func rebuild(select: String = "") -> void:
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	cards.clear()
	arts.clear()
	_shown_spot = Vector2.INF
	_defense = on_defense()
	_items = _list()
	_signature = _sign(_items)
	var w := 316.0 if where == Where.CENTRE else 292.0
	for i in _items.size():
		var it: Variant = _items[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(w, 146)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(_on_card_input.bind(i))
		card.mouse_entered.connect(_on_card_hover.bind(i))
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 3)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		var art := PlayArt.new()
		if it is DefPlayData:
			art.def_play = it
		else:
			art.play = it
		art.custom_minimum_size = Vector2(w - 16.0, 104)
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.clip_contents = true
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(art)
		arts.append(art)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(row)
		var name_l := Label.new()
		name_l.text = card_name(it, _items)
		name_l.add_theme_font_size_override("font_size", 18)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		row.add_child(name_l)
		var form_l := Label.new()
		form_l.text = _tag(it)
		form_l.add_theme_font_size_override("font_size", 13)
		form_l.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
		row.add_child(form_l)
		_grid.add_child(card)
		cards.append(card)
		if select != "" and it.id == select:
			selected = i
	selected = clampi(selected, 0, maxi(cards.size() - 1, 0))
	_cool = 0.25
	_refresh()
	_scroll_to_selected.call_deferred()


## What a card calls its play: the name, marked as the player's own when the
## game has a play of that name too, and with the formation after it when
## another card has the same name.
static func card_name(it: Variant, among: Array) -> String:
	var text: String = it.shown if it.shown != "" else it.name
	for other: Variant in among:
		if other != it and String(other.name).to_lower() == String(it.name).to_lower():
			return "%s · %s" % [text, CustomPlaybook.formation_shown(it)]
	return text


## The small print on a card.
func _tag(it: Variant) -> String:
	if it is DefPlayData:
		return DefAssign.summary(it.assign)
	var p: PlayData = it
	match p.kind:
		"field_goal":
			return "%d yards" % int(floor(KickResolver.kick_length(game.drive.ball_on) + 0.5))
		"pat":
			return "1 point"
		"punt":
			return "Special teams"
	if game.drive != null and game.drive.is_try:
		return "2 points"
	return "%s · %s" % [p.formation, kind_label(p)]


static func kind_label(p: PlayData) -> String:
	if p.kind == "rpo":
		return "RPO"
	return "Option" if not p.option.is_empty() else p.kind.capitalize()


## Turns every play round, or back again. Kicks have no other way round.
func flip() -> void:
	if _defense or _locked():
		return
	flipped = not flipped
	_shown_spot = Vector2.INF
	_refresh_art()


## A play as it is shown and will be called.
func _as_shown(p: PlayData) -> PlayData:
	return p.mirrored() if flipped and not p.is_kick() else p


func _scroll_to_selected() -> void:
	if selected < cards.size():
		_scroll.ensure_control_visible(cards[selected])


## Diagrams show the play as it will be run from here (see GoalLine).
func _refresh_art() -> void:
	var spot := Vector2(game.drive.ball_on, game.drive.ball_x)
	if spot == _shown_spot:
		return
	_shown_spot = spot
	for i in arts.size():
		if _items[i] is PlayData:
			arts[i].play = GoalLine.adapt(_as_shown(_items[i]), spot.x, spot.y)


func _refresh() -> void:
	for i in cards.size():
		cards[i].add_theme_stylebox_override("panel", _sb_selected if i == selected else _sb_normal)
	if selected < _items.size():
		var style := Glyphs.Style.KEYBOARD
		var h := who as HumanInput
		if h != null:
			style = h.style()
		var how := "Move: arrows / stick  ·  Call: Enter / Space / (A)"
		if h != null and h.prefix != "":
			how = "Move: %s  ·  Call: %s" % [Glyphs.label("move", style), Glyphs.label("confirm", style)]
		# Half a screen is too narrow for both on one line.
		blurb.text = ("%s\n%s" if where != Where.CENTRE else "%s     %s") % [_items[selected].blurb, how]


## The mouse belongs to whoever has the keyboard.
func _mouse_is_mine() -> bool:
	var h := who as HumanInput
	return h != null and h.device in [InputSetup.DEV_ANY, InputSetup.DEV_KEYBOARD]


func _on_card_hover(i: int) -> void:
	if _locked() or not _mouse_is_mine():
		return
	selected = i
	_refresh()


func _on_card_input(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _mouse_is_mine() and not _locked():
		selected = i
		_refresh()
		_call()


## True once this side has called its play and is waiting for the other.
func _locked() -> bool:
	return game.pending_def != null if _defense else game.pending_play != null


func _call() -> void:
	if game.state != FootballMatch.State.PLAY_CALL or game.state_t <= 0.3 or selected >= _items.size():
		return
	if _defense:
		game.call_defense(_items[selected])
	else:
		game.call_play(_as_shown(_items[selected]))


## The card reached by moving one step. Wraps at the edges; a part-filled last
## row is reached from any column.
static func step(from: int, dx: int, dy: int, n: int, columns: int = COLS) -> int:
	if dx != 0:
		return posmod(from + dx, n)
	var rows := ceili(n / float(columns))
	var row := posmod(from / columns + dy, rows)
	return mini(row * columns + from % columns, n - 1)


func _pressed(action: String) -> bool:
	var pre := _prefix()
	if Input.is_action_just_pressed(pre + action):
		return true
	# With one player the menu keys work too. With two, they would move both.
	var ui: String = {"move_right": "ui_right", "move_left": "ui_left", "move_down": "ui_down", "move_up": "ui_up"}.get(action, "")
	return pre == "" and ui != "" and Input.is_action_just_pressed(ui)


func _process(dt: float) -> void:
	# Somebody who plays one side of the ball has nothing to call on the other.
	visible = game.state == FootballMatch.State.PLAY_CALL and not game.skipping()
	if not visible:
		if flipped:
			flipped = false          # each play starts out the way it was drawn
			_shown_spot = Vector2.INF
		return
	_cool = maxf(0.0, _cool - dt)
	if _sign(_list()) != _signature:
		selected = 0
		rebuild()
	var human := game.is_human(who)
	var style := Glyphs.Style.KEYBOARD
	if who is HumanInput:
		style = (who as HumanInput).style()
	_designer_button.visible = human
	_designer_button.text = "Play designer  (F / Y)" if _prefix() == "" else "Play designer  (%s)" % Glyphs.label("designer", style)
	_flip_button.visible = human and not _defense
	_flip_button.text = "%s  (%s)" % ["Flipped" if flipped else "Flip", "T / X" if _prefix() == "" else Glyphs.label("flip", style)]
	_refresh_art()
	var what := "CHOOSE A DEFENSE" if _defense else "CHOOSE A PLAY"
	if game.drive.is_try and not _defense:
		what = "EXTRA POINT OR GO FOR TWO"
	var tag := ""
	if who is HumanInput and (who as HumanInput).label != "":
		var team := game.def_team if _defense else game.off_team
		tag = "%s %s   " % [(who as HumanInput).label, team.abbr]
	if game.drive.is_try:
		title.text = "%s%s" % [tag, what if not _defense else "DEFEND THE TRY"]
	else:
		title.text = "%s%s     %s at %s" % [tag, what, game.drive.down_text(), FieldGeo.yard_line_text(game.drive.ball_on)]

	var locked := _locked()
	_scroll.visible = not locked
	_ready_label.visible = locked
	blurb.visible = not locked
	if locked or not human:
		return
	var n := cards.size()
	if n == 0:
		return
	var prev := selected
	if _pressed("move_right"):
		selected = step(selected, 1, 0, n, cols())
	elif _pressed("move_left"):
		selected = step(selected, -1, 0, n, cols())
	elif _pressed("move_down"):
		selected = step(selected, 0, 1, n, cols())
	elif _pressed("move_up"):
		selected = step(selected, 0, -1, n, cols())
	if selected != prev:
		_refresh()
		_scroll_to_selected()
	if _cool > 0.0:
		return
	if _pressed("designer"):
		designer_requested.emit(_defense)
	elif _pressed("flip"):
		flip()
	elif _pressed("confirm"):
		_call()
