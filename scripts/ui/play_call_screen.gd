class_name PlayCallScreen
extends Control
## One person's play-call panel. It asks for the formation first: a grid of
## formation cards, each with a picture of the alignment and how many plays
## it holds; picking one shows the plays in it as cards with diagrams. Two
## formations may each have a play of the same name, and each card calls its
## own.
##
## On fourth down, and when there is nothing else to call, the kicks come first
## and are called straight from there. On any other down they are all in one
## "Special teams" formation after the rest. Taking a knee is a card of its own
## just before that one.
##
## It shows offensive plays when the person's team has the ball and defensive
## calls when it does not, and remembers for each side of the ball where they
## were: the next down opens on the formation and the play they last called.
##
## Move with the stick / arrows / WASD, pick with A / Enter / Space, go back
## with B / L or the "‹ Formations" button, step from formation to formation
## with LB / RB / Q / E, or use the mouse, whose right button goes back. A
## direction that is held keeps moving.
##
## With the ball, Tab / LT turns chewing the clock on and off: every huddle then
## runs the play clock down to GameState.CHEW_TO.
##
## A defense calls second. Its panel says so until the offense has called, and
## then says which backs, tight ends and receivers have come on for it.
##
## A one-player game has a single panel across the bottom. A two-player game
## has one each, left and right, and each only listens to its own device.

signal designer_requested(defense: bool)

enum Where { CENTRE, LEFT, RIGHT }
enum Level { FORMATIONS, PLAYS }

const COLS := 3
const CARD_WIDE := 316.0         # a card on the panel that has the whole width
const CARD_HALF := 292.0         # and on half a screen, where two fill the panel from side to side
const ROWS_HEIGHT := 302.0       # two rows of cards; more than that scrolls
const CRUMB_HEIGHT := 26.0       # the row that says which formation the cards are from
const LOOK_HEIGHT := 30.0        # the row that says who the offense has sent on
const NOT_YET := "WAITING FOR THE OFFENSE"
const LEVEL_COOL := 0.15         # after the cards change, so one press cannot pick a formation and call a play
const BUILD_COOL := 0.25         # after the list is made again: ignores the press that closed the designer
const CALL_FROM := 0.3           # seconds the screen is up before anything can be picked
const SETTLE_FRAMES := 2         # new cards take this long to be given their places
const REPEAT_AFTER := 0.35       # a direction held this long moves the cursor again,
const REPEAT_EVERY := 0.09       # and then this often
const BACK := "‹ Formations"
const SPECIAL_KEY := "special:teams"     # the key of the formation that holds the kicks
const KNEEL_ID := "special.kneel"
const ABOUT_MAX := [128, 78]     # characters of a card's description that fit on a line: the whole width, half of it
## The presses that move the selection, and which way each goes.
const MOVES := {
	"move_right": Vector2i(1, 0), "move_left": Vector2i(-1, 0),
	"move_down": Vector2i(0, 1), "move_up": Vector2i(0, -1),
}
## Every other press this panel listens for. Only one of them counts in a frame.
const PRESSES: Array[String] = ["designer", "flip", "confirm", "btn_east", "designer_prev", "designer_next", "show_art"]
const UI_MOVES := {"move_right": "ui_right", "move_left": "ui_left", "move_down": "ui_down", "move_up": "ui_up"}

var game: FootballMatch
var who: InputProvider = null    # the person using this panel; null = nobody (demo)
var where: int = Where.CENTRE
var hushed := false              # a menu is up over a game that goes on: presses are for that
var book: CustomPlaybook = null  # where the formations made in the designer are kept; null = there are none
var selected := 0
var cards: Array[PanelContainer] = []
var title: Label
var blurb: Label
var arts: Array[PlayArt] = []
## What the cards show, one each. Choosing a formation: the kicks (PlayData) if
## they go first, the formations (groups, see PlayGroups), the knee (PlayData)
## and the kicks as a formation if they go last. Choosing a play:
## the PlayData or DefPlayData of the formation that is open.
var _items: Array = []
var _pictures: Array = []        # a formation card's alignment as a play with no jobs, else null
var _groups: Array[Dictionary] = []
var _kicks: Array = []           # the ones that go first: PlayData, or DefPlayData for the defense
var _knee: Array = []            # the quarterback's kneel, when he can
var _knelt_in: Drive = null      # the drive it was last called in
var _defense := false
var flipped := false             # the plays are shown, and called, the other way round
## Where this person is on each side of the ball: [offense, defense].
var _level: Array[int] = [Level.FORMATIONS, Level.FORMATIONS]
var _group: Array[String] = ["", ""]         # the key of the formation that is open, or was last
var _card: Array[String] = ["", ""]          # the card the cursor is on while choosing a formation
var _at: Array[Dictionary] = [{}, {}]        # formation key -> the id of the play the cursor was last on in it
var _seen: Array[String] = ["-", "-"]        # the kicks on offer when the cards were last laid out
var _flip_button: Button
var _chew_button: Button
var _held := ""                  # the direction being held
var _held_for := 0.0             # seconds until it moves the cursor again
var _signature := ""
var _grid: GridContainer
var _scroll: ScrollContainer
var _ready_label: Label
var _designer_button: Button
var _look: Label                 # the defense: who the offense has sent on
var _crumb_row: HBoxContainer
var _crumb: Button               # back to the formations
var _trail: Label                # which formation is open
var _keys: Label                 # the buttons that work here, when there is room for them on this row
var _shown_spot := Vector2.INF
var _shown_style := -1
var _cool := 0.0
var _unsettled := 0              # frames until new cards have their places and the cursor's can be scrolled to
var _sb_normal: StyleBoxFlat
var _sb_selected: StyleBoxFlat

static var _shipped: Array[Dictionary] = []


func cols() -> int:
	return COLS if where == Where.CENTRE else 2


## How wide a card is. Half a screen holds two with nothing to spare, so there
## each gives up half the room the scroll bar takes when the cards run to more
## than two rows: otherwise the bar would push the panel over the middle of
## the screen.
func card_width() -> float:
	if where == Where.CENTRE:
		return CARD_WIDE
	return CARD_HALF - ceilf(_scroll.get_v_scroll_bar().get_combined_minimum_size().x * 0.5)


## Whether the cards are formations or the plays of one.
func level() -> int:
	return _level[int(_defense)]


## The key of the formation whose plays are showing, or "" while choosing one.
func open_group() -> String:
	return _group[int(_defense)] if level() == Level.PLAYS else ""


func _prefix() -> String:
	var h := who as HumanInput
	return h.prefix if h != null else ""


func build() -> void:
	Look.apply()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -458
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
	var sb := Look.panel(0.93, 14)
	sb.border_color = who.tint if who != null and where != Where.CENTRE else Look.LINE
	sb.set_border_width_all(2 if where != Where.CENTRE else 1)
	panel.add_theme_stylebox_override("panel", sb)
	panel.gui_input.connect(_on_panel_input)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	title = Label.new()
	title.add_theme_font_size_override("font_size", 22 if where == Where.CENTRE else 17)
	title.add_theme_font_override("font", Look.display)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	var head := HBoxContainer.new()
	head.add_child(title)
	_flip_button = Button.new()
	_flip_button.focus_mode = Control.FOCUS_NONE
	_flip_button.pressed.connect(flip)
	head.add_child(_flip_button)
	_chew_button = Button.new()
	_chew_button.focus_mode = Control.FOCUS_NONE
	_chew_button.pressed.connect(chew)
	if where == Where.CENTRE:
		head.add_child(_chew_button)
	_designer_button = Button.new()
	_designer_button.focus_mode = Control.FOCUS_NONE      # Enter and Space call plays here
	_designer_button.pressed.connect(func() -> void: designer_requested.emit(_defense))
	head.add_child(_designer_button)
	vb.add_child(head)

	_look = Label.new()
	_look.add_theme_font_size_override("font_size", 20 if where == Where.CENTRE else 17)
	_look.clip_text = true
	_look.custom_minimum_size.y = LOOK_HEIGHT
	_look.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Look.RAISED
	lsb.set_corner_radius_all(4)
	lsb.content_margin_left = 10
	lsb.content_margin_right = 10
	_look.add_theme_stylebox_override("normal", lsb)
	_look.visible = false
	vb.add_child(_look)
	_build_crumb(vb)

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
	_ready_label.add_theme_font_override("font", Look.display)
	_ready_label.add_theme_color_override("font_color", Look.GOOD)
	_ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ready_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ready_label.custom_minimum_size.y = ROWS_HEIGHT
	_ready_label.visible = false
	vb.add_child(_ready_label)

	_sb_normal = StyleBoxFlat.new()
	_sb_normal.bg_color = Look.RAISED
	_sb_normal.set_corner_radius_all(4)
	_sb_normal.set_border_width_all(3)
	_sb_normal.border_color = Look.LINE
	_sb_normal.set_content_margin_all(6)
	_sb_selected = _sb_normal.duplicate()
	# In a two-player game each person's cursor is in their own colour.
	_sb_selected.border_color = who.tint if who != null and where != Where.CENTRE else Look.CRIMSON
	_sb_selected.bg_color = Look.RAISED.lightened(0.10)

	blurb = Label.new()
	blurb.add_theme_font_size_override("font_size", 15)
	blurb.add_theme_color_override("font_color", Look.SOFT)
	blurb.clip_text = true
	vb.add_child(blurb)
	rebuild()


## The row above the cards: a button back to the formations, the name of the
## one that is open and, across the whole screen, the buttons that work here.
## It is one line high and never wider than the panel.
func _build_crumb(vb: VBoxContainer) -> void:
	_crumb_row = HBoxContainer.new()
	_crumb_row.custom_minimum_size.y = CRUMB_HEIGHT
	_crumb_row.add_theme_constant_override("separation", 10)
	vb.add_child(_crumb_row)
	_crumb = Button.new()
	_crumb.text = BACK
	_crumb.focus_mode = Control.FOCUS_NONE
	_crumb.clip_text = true
	_crumb.custom_minimum_size = Vector2(126, CRUMB_HEIGHT)
	_crumb.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var csb := StyleBoxFlat.new()
		csb.bg_color = Look.LINE if state in ["hover", "pressed"] else Look.RAISED
		csb.set_corner_radius_all(4)
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 1
		csb.content_margin_bottom = 1
		_crumb.add_theme_stylebox_override(state, csb)
	_crumb.pressed.connect(_on_crumb)
	_crumb_row.add_child(_crumb)
	_trail = Label.new()
	_trail.add_theme_font_size_override("font_size", 15)
	_trail.add_theme_font_override("font", Look.strong)
	_trail.add_theme_color_override("font_color", Look.WHITE)
	_trail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trail.clip_text = true
	_trail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crumb_row.add_child(_trail)
	if where != Where.CENTRE:
		_crumb_row.add_child(_chew_button)     # half a screen has no room for it beside the title
	_keys = Label.new()
	_keys.add_theme_font_size_override("font_size", 15)
	_keys.add_theme_color_override("font_color", Look.SOFT)
	_keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_keys.visible = where == Where.CENTRE      # half a screen has them under the cards instead
	_crumb_row.add_child(_keys)


## True when this panel is choosing for the defense right now.
func on_defense() -> bool:
	return who != null and game.def_input == who and game.input != who


## Whether the kicks are cards of their own at the top: on a try the extra point
## is the usual choice, and on fourth down they should not be hidden.
func kicks_first() -> bool:
	return game.only_kicks() or (game.drive != null and (game.drive.is_try or game.drive.down == 4))


## The kicks that can be called from this panel at the moment.
func _offered() -> Array:
	var out: Array = []
	if on_defense():
		# Once the offense has called he can see whether a kicking team has
		# come on, and which: the calls against the other one are no use.
		var unit := game.pending_play.unit if game.pending_play != null else "?"
		for d: DefPlayData in game.offered_against():
			if unit == "?" or game.drive.is_kickoff or (d.unit == "fg_block" and unit in ["fg", "drop"]) or (d.unit == "punt_return" and unit == "punt"):
				out.append(d)
	else:
		out.append_array(game.offered_specials())
	return out


## The formations that come with the game, for one side of the ball.
static func built_in(defense: bool) -> Dictionary:
	if _shipped.is_empty():
		_shipped = [Formations.built_in(), DefFormations.built_in()]
	return _shipped[int(defense)]


## The plays that can be called from this panel at the moment, sorted by
## formation.
func _grouped() -> Array[Dictionary]:
	var defense := on_defense()
	var own: Array = []
	if book != null:
		own = book.def_formations if defense else book.formations
	var plays: Array = []
	if game.only_kicks():
		return []
	if defense:
		plays.append_array(game.allowed_calls(game.user_def_plays))
	else:
		plays.append_array(game.allowed_plays(game.plays))
	var out := PlayGroups.build(plays, own, built_in(defense), book.names_of(defense) if book != null else {})
	var kicks := _offered()
	if not kicks_first() and not kicks.is_empty():
		out.append({"key": SPECIAL_KEY, "label": "Special teams", "positions": kicks[0].positions, "plays": kicks})
	return out


## The knee, on its own in a list, or an empty one when it cannot be called.
func _kneels() -> Array:
	return [game.specials["kneel"]] if not on_defense() and game.can_kneel() else []


## What is special about this down, as far as the panel goes: a try, and the
## kicks that go first. When it changes, the panel goes back to the formations.
func _situation() -> String:
	var parts: Array[String] = []
	if game.drive != null and game.drive.is_try:
		parts.append("try")
	if game.tempo == "no_huddle":
		parts.append("no huddle")
	if kicks_first():
		for p: Variant in _offered():
			parts.append(p.id)
	return ",".join(parts)


## Everything the cards depend on, as one string: the side of the ball,
## whether formations or plays are showing, the kicks on offer, and each
## formation with the plays in it. A play that moves to another formation
## changes it even when no name does.
static func sign_of(defense: bool, at_level: int, situation: String, groups: Array) -> String:
	var parts: Array[String] = ["D" if defense else "O", str(at_level), situation]
	for grp: Dictionary in groups:
		var ids: Array[String] = []
		for p: Variant in grp["plays"]:
			ids.append(p.id)
		parts.append("%s=%s" % [grp["key"], ",".join(ids)])
	return "|".join(parts)


func _sign() -> String:
	var defense := on_defense()
	return sign_of(defense, _level[int(defense)], _situation(), _grouped())


## What a card is known by: a play's id, or a formation's key.
static func card_id(it: Variant) -> String:
	return String(it["key"]) if it is Dictionary else String(it.id)


func _group_index(key: String) -> int:
	for i in _groups.size():
		if _groups[i]["key"] == key:
			return i
	return -1


## Reads the playbook again and lays the cards out. Called whenever the
## playbook, the side of the ball or the kicks on offer change. `select` is
## the id of a play to open on; without one the panel opens where this side
## last was, unless the kicks on offer have changed (a fourth down, a try),
## which takes it back to the formations.
func rebuild(select: String = "") -> void:
	_defense = on_defense()
	var side := int(_defense)
	_read_calls()
	if _card[side] == KNEEL_ID and _knelt_in != game.drive:
		_card[side] = _group[side]           # it was for the end of another drive
	var now := _situation()
	if now != _seen[side]:
		_seen[side] = now
		_level[side] = Level.FORMATIONS
		_card[side] = _kicks[0].id if not _kicks.is_empty() else _group[side]
		if game.tempo == "no_huddle" and _groups.size() == 1:
			_level[side] = Level.PLAYS       # there is only the one formation: straight to its plays
			_group[side] = _groups[0]["key"]
	if select != "":
		_point_at(select)
	_lay()
	_cool = BUILD_COOL


## What can be called at the moment.
func _read_calls() -> void:
	_kicks = _offered() if kicks_first() else []
	_groups = _grouped()
	_knee = _kneels()


## Opens the panel on a play, a kick or a formation: a PlayData or
## DefPlayData, an id, or a formation's key. False, and nothing changes, when
## this side of the ball has no such card.
func go_to(it: Variant) -> bool:
	_defense = on_defense()
	_read_calls()
	if not _point_at(it if it is String else card_id(it)):
		return false
	_seen[int(_defense)] = _situation()      # they asked for this card: a new down does not take them off it
	_lay()
	_cool = LEVEL_COOL
	return true


## Moves this side's place to the card with that id. False when there is none.
func _point_at(id: String) -> bool:
	var side := int(_defense)
	for p: Variant in _kicks + _knee:
		if p.id == id:
			_level[side] = Level.FORMATIONS
			_card[side] = id
			return true
	for grp: Dictionary in _groups:
		var found: bool = grp["key"] == id
		for p: Variant in grp["plays"]:
			if p.id == id:
				_at[side][grp["key"]] = id
				found = true
		if found:
			_level[side] = Level.PLAYS
			_group[side] = grp["key"]
			_card[side] = grp["key"]
			return true
	return false


## Makes the cards for where this side is now, with the cursor where it was.
func _lay() -> void:
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	cards.clear()
	arts.clear()
	_items.clear()
	_pictures.clear()
	_shown_spot = Vector2.INF
	var side := int(_defense)
	var open := _group_index(_group[side])
	if _level[side] == Level.PLAYS and open < 0:
		_level[side] = Level.FORMATIONS      # the formation that was open is gone
	var want := ""
	if _level[side] == Level.PLAYS:
		_items.append_array(_groups[open]["plays"])
		want = _at[side].get(_group[side], "")
	else:
		_items.append_array(_kicks)
		_items.append_array(_groups)
		# The knee goes after the formations, but before the kicks.
		var last := _items.size()
		if not _groups.is_empty() and _groups[-1]["key"] == SPECIAL_KEY:
			last -= 1
		for p: Variant in _knee:
			_items.insert(last, p)
		want = _card[side]
	_signature = sign_of(_defense, _level[side], _situation(), _groups)
	selected = 0
	var w := card_width()
	for i in _items.size():
		var it: Variant = _items[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(w, 146)
		card.mouse_filter = Control.MOUSE_FILTER_PASS     # the wheel over a card still scrolls the cards
		card.gui_input.connect(_on_card_input.bind(i))
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 3)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cvb)
		var art := PlayArt.new()
		var picture: Variant = _picture(it) if it is Dictionary else null
		_pictures.append(picture)
		if it is Dictionary:
			art.resolve_def = false          # a formation is drawn as it stands, against nobody
		var drawn: Variant = it if picture == null else picture
		if drawn is DefPlayData:
			art.def_play = drawn
		else:
			art.play = drawn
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
		name_l.text = String(it["label"]) if it is Dictionary else card_name(it, _items, book)
		name_l.add_theme_font_size_override("font_size", 18)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		row.add_child(name_l)
		var form_l := Label.new()
		form_l.text = _tag(it)
		form_l.add_theme_font_size_override("font_size", 13)
		form_l.add_theme_color_override("font_color", Look.DIM)
		row.add_child(form_l)
		_grid.add_child(card)
		cards.append(card)
		if want != "" and card_id(it) == want:
			selected = i
	if game.drive != null:
		_refresh_art()
	_refresh()
	# The cards have no places yet, and a longer list no room to scroll in.
	_unsettled = SETTLE_FRAMES


## A formation's alignment as a play nobody has a job in, for its card.
func _picture(grp: Dictionary) -> Variant:
	if _defense:
		var d := DefPlayData.new()
		d.name = grp["label"]
		d.positions = grp["positions"]
		return d
	var p := PlayData.new()
	p.name = grp["label"]
	p.kind = ""
	p.positions = grp["positions"]
	return p


## What a card calls its play: the name, marked as the player's own when the
## game has a play of that name too, and with the formation after it when
## another card has the same name. `from` is the playbook that says what the
## player calls the formations.
static func card_name(it: Variant, among: Array, from: CustomPlaybook = null) -> String:
	var text: String = it.shown if it.shown != "" else it.name
	for other: Variant in among:
		if other is Dictionary:
			continue
		if other != it and String(other.name).to_lower() == String(it.name).to_lower():
			return "%s · %s" % [text, from.label_of(it) if from != null else CustomPlaybook.formation_shown(it)]
	return text


## How many plays a formation card says it holds.
static func count_text(n: int) -> String:
	return "1 play" if n == 1 else "%d plays" % n


## The small print on a card. A play's card does not repeat its formation.
func _tag(it: Variant) -> String:
	if it is Dictionary:
		return count_text((it["plays"] as Array).size())
	if it is DefPlayData:
		return "Special teams" if it.unit != "" else DefAssign.summary(it.assign)
	var p: PlayData = it
	match p.kind:
		"field_goal":
			return "%d yards" % int(floor(KickResolver.kick_length(game.drive.ball_on, p.free) + 0.5))
		"pat":
			return "1 point"
		"kneel":
			return "Clock runs"
		"punt", "kickoff":
			return "Special teams"
	if p.unit != "":
		return "Fake"
	if game.drive != null and game.drive.is_try:
		return "2 points"
	return kind_label(p)


static func kind_label(p: PlayData) -> String:
	if p.kind == "rpo":
		return "RPO"
	if p.play_action:
		return "Play action"
	return "Option" if not p.option.is_empty() else p.kind.capitalize()


## Turns every play round, or back again. Kicks have no other way round.
func flip() -> void:
	if _defense or _locked():
		return
	flipped = not flipped
	_shown_spot = Vector2.INF
	_refresh_art()


## Whether this panel has a clock to chew.
func can_chew() -> bool:
	return who != null and not _defense and game.rules != null and not game.drive.is_try and not game.drive.is_kickoff


## Starts chewing the clock, or stops.
func chew() -> void:
	if can_chew() and not _locked():
		who.set_chew(not who.wants_chew())


## A play as it is shown and will be called.
func _as_shown(p: PlayData) -> PlayData:
	return p.mirrored() if flipped and not p.is_special() else p


func _scroll_to_selected() -> void:
	if is_inside_tree() and selected < cards.size():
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
		elif _pictures[i] is PlayData:
			arts[i].play = _as_shown(_pictures[i])


## The buttons that work at one level, in the names of a device (a Glyphs.Style).
static func hints(at_level: int, style: int) -> String:
	if at_level == Level.FORMATIONS:
		return "Move: %s  ·  Pick: %s  ·  Next: %s" % [
			Glyphs.label("move", style), Glyphs.label("confirm", style), Glyphs.label("bumpers", style)]
	return "Call: %s  ·  Back: %s  ·  Formation: %s" % [
		Glyphs.label("confirm", style), Glyphs.label("east", style), Glyphs.label("bumpers", style)]


## The same for this person, in the names of the device in their hands.
func _how() -> String:
	var h := who as HumanInput
	return hints(level(), h.style()) if h != null else ""


## What the line under the cards says about the card the cursor is on: a
## play's own words, or the plays a formation holds.
func _about(it: Variant) -> String:
	if not it is Dictionary:
		return it.blurb
	var names: Array[String] = []
	for p: Variant in it["plays"]:
		names.append(p.shown if p.shown != "" else p.name)
	return ", ".join(names)


## `text`, shortened to `most` characters if it is longer.
static func cut(text: String, most: int) -> String:
	return text if text.length() <= most else text.left(most - 1).strip_edges() + "…"


func _refresh() -> void:
	var side := int(_defense)
	for i in cards.size():
		cards[i].add_theme_stylebox_override("panel", _sb_selected if i == selected else _sb_normal)
	var at_plays := _level[side] == Level.PLAYS
	_crumb.disabled = not at_plays
	_crumb.text = BACK if at_plays else "Formations"
	var open := _group_index(_group[side])
	if at_plays and open >= 0:
		_trail.text = "%s   ·   %d of %d" % [_groups[open]["label"], open + 1, _groups.size()]
	else:
		_trail.text = "Pick one" if game.only_kicks() else "Pick a formation, then a play from it"
	if selected < _items.size():
		var it: Variant = _items[selected]
		# Where the cursor is, for the next time this side is here.
		if at_plays:
			_at[side][_group[side]] = card_id(it)
		else:
			_card[side] = card_id(it)
		var about := cut(_about(it), ABOUT_MAX[0 if where == Where.CENTRE else 1])
		blurb.text = about if where == Where.CENTRE else "%s\n%s" % [about, _how()]
	else:
		blurb.text = ""
	_keys.text = _how()


## The mouse belongs to whoever has the keyboard.
func _mouse_is_mine() -> bool:
	var h := who as HumanInput
	return h != null and h.device in [InputSetup.DEV_ANY, InputSetup.DEV_KEYBOARD]


## The mouse over a card: moving onto it puts the cursor there and a click
## picks it. Only a mouse that is really moving counts: new cards turning up
## under one that is lying still must not take the cursor with them.
func _on_card_input(e: InputEvent, i: int) -> void:
	if not _mouse_is_mine() or _locked():
		return
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative != Vector2.ZERO and i != selected:
		selected = i
		_refresh()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		selected = i
		_refresh()
		if _cool <= 0.0:
			_confirm()


## The right button anywhere on the panel, cards and all, goes back.
func _on_panel_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		_on_crumb()


func _on_crumb() -> void:
	if _mouse_is_mine() and not _locked() and _settled():
		back()


## True once this side has called its play and is waiting for the other.
func _locked() -> bool:
	if who != null and who.has_chosen():
		return true
	return game.pending_def != null if _defense else game.pending_play != null


## True for a defense that has nothing to answer yet: the offense has not
## called. The cards can be looked through, but nothing can be called.
func waiting() -> bool:
	return _defense and game.pending_play == null


## What the defense is told about the offense: that it has not made up its
## mind, or who it has sent on.
func look() -> String:
	return "" if not _defense else (NOT_YET if waiting() else game.offense_seen())


## False in the first moments the panel is up, while a button that was
## pressed as the last play ended could still be taken for a choice.
func _settled() -> bool:
	return game.state == FootballMatch.State.PLAY_CALL and game.state_t > CALL_FROM


## Picks the card the cursor is on: a formation opens, a play or a kick is
## called.
func _confirm() -> void:
	if not _settled() or selected >= _items.size():
		return
	if _items[selected] is Dictionary:
		_open(_items[selected]["key"])
	else:
		_call()


func _call() -> void:
	if not _settled() or selected >= _items.size():
		return
	if _items[selected] is Dictionary:
		return
	if _defense:
		if waiting():
			return               # the offense goes first; what is under the cursor can wait
		if who != null:
			who.choose_defense(game, _items[selected])
		else:
			game.call_defense(_items[selected])
	else:
		var p := _as_shown(_items[selected])
		if p.kind == "kneel":
			_knelt_in = game.drive
		if who != null:
			who.choose_play(game, p)
		else:
			game.call_play(p)
	_leave_kicks()


## A kick called from the "Special teams" formation is a one-off: the next down
## opens on the formations, not on the kicks.
func _leave_kicks() -> void:
	var side := int(_defense)
	if _level[side] == Level.PLAYS and _group[side] == SPECIAL_KEY and _locked():
		_level[side] = Level.FORMATIONS
		_group[side] = _groups[0]["key"]
		_card[side] = _group[side]


## Shows the plays of the formation with this key, with the cursor on the one
## it was last on there.
func _open(key: String) -> void:
	var side := int(_defense)
	_level[side] = Level.PLAYS
	_group[side] = key
	_card[side] = key
	_lay()
	_cool = LEVEL_COOL


## From a formation's plays back to the formations, with the cursor on the one
## that was open. False when the formations are showing already.
func back() -> bool:
	var side := int(_defense)
	if _level[side] != Level.PLAYS:
		return false
	_level[side] = Level.FORMATIONS
	_card[side] = _group[side]
	_lay()
	_cool = LEVEL_COOL
	return true


## Among the formations, moves the cursor on by one card. With a formation
## open, shows the plays of the next one (or the one before) instead.
func turn(by: int) -> void:
	if level() == Level.FORMATIONS:
		_select(posmod(selected + by, cards.size()))
	elif _groups.size() > 1:
		_open(_groups[posmod(_group_index(_group[int(_defense)]) + by, _groups.size())]["key"])


func _select(i: int) -> void:
	if i == selected:
		return
	selected = i
	_refresh()
	_scroll_to_selected()


## The card reached by moving one step. Wraps at the edges; a part-filled last
## row is reached from any column.
static func step(from: int, dx: int, dy: int, n: int, columns: int = COLS) -> int:
	if dx != 0:
		return posmod(from + dx, n)
	var rows := ceili(n / float(columns))
	var row := posmod(from / columns + dy, rows)
	return mini(row * columns + from % columns, n - 1)


## One press by the person at this panel, by the name of its action.
##
##   press            choosing a formation        choosing a play
##   move_*           moves the cursor            moves the cursor
##   confirm          opens it / calls a kick     calls the play
##   designer_prev    the card before             the formation before
##   designer_next    the next card               the next formation
##   btn_east         -                           back to the formations
##   flip, designer   turn the plays round; open the play designer
##   show_art         chews the clock, or stops
##
## Moving the cursor always works. The rest wait a moment after the cards
## change, so the press that opened a formation cannot call a play as well,
## and nothing is picked or left in the first moments the panel is up.
func press(action: String) -> void:
	if cards.is_empty() or _locked():
		return
	if MOVES.has(action):
		var d: Vector2i = MOVES[action]
		_select(step(selected, d.x, d.y, cards.size(), cols()))
		return
	if _cool > 0.0:
		return
	match action:
		"designer":
			if game.viewer == null:
				designer_requested.emit(_defense)
		"flip":
			flip()
		"show_art":
			chew()
		"confirm":
			_confirm()
		"btn_east":
			if _settled():
				back()
		"designer_prev":
			if _settled():
				turn(-1)
		"designer_next":
			if _settled():
				turn(1)


func _pressed(action: String) -> bool:
	var pre := _prefix()
	if Input.is_action_just_pressed(pre + action):
		return true
	# With one player the menu keys work too. With two, they would move both.
	var ui: String = UI_MOVES.get(action, "")
	return pre == "" and ui != "" and Input.is_action_just_pressed(ui)


func _holding(action: String) -> bool:
	var pre := _prefix()
	return Input.is_action_pressed(pre + action) or (pre == "" and Input.is_action_pressed(UI_MOVES[action]))


## Moves the cursor for the directions: once for a press, and on and on for one
## that is held.
func _move_cursor(dt: float) -> void:
	for action: String in MOVES:
		if _pressed(action):
			press(action)
			_held = action
			_held_for = REPEAT_AFTER
			return
	if _held == "":
		return
	if not _holding(_held):
		_held = ""
		return
	_held_for -= dt
	if _held_for <= 0.0:
		_held_for = REPEAT_EVERY
		press(_held)


func _process(dt: float) -> void:
	# Somebody who plays one side of the ball has nothing to call on the other.
	visible = game.state == FootballMatch.State.PLAY_CALL and not game.skipping()
	if not visible:
		_held = ""
		if flipped:
			flipped = false          # each play starts out the way it was drawn
			_shown_spot = Vector2.INF
		return
	_cool = maxf(0.0, _cool - dt)
	if _sign() != _signature:
		rebuild()
	if _unsettled > 0:
		_unsettled -= 1
		if _unsettled == 0:
			_scroll_to_selected()
	var human := game.is_human(who)
	var style := Glyphs.Style.KEYBOARD
	if who is HumanInput:
		style = (who as HumanInput).style()
	if style != _shown_style:
		_shown_style = style         # they have picked up the other device: name its buttons
		_refresh()
	_designer_button.visible = human and game.viewer == null      # there is no stopping an online game to draw plays
	var designer := "Play designer" if where == Where.CENTRE else "Designer"      # half a screen has the down and distance to fit as well
	_designer_button.text = "%s  (%s)" % [designer, "F / Y" if _prefix() == "" else Glyphs.label("designer", style)]
	_flip_button.visible = human and not _defense
	_flip_button.text = "%s  (%s)" % ["Flipped" if flipped else "Flip", "T / X" if _prefix() == "" else Glyphs.label("flip", style)]
	_chew_button.visible = human and can_chew()
	var chewing := who != null and who.wants_chew()
	_chew_button.text = "Chew clock: %s  (%s)" % ["ON" if chewing else "off", "Tab / LT" if _prefix() == "" else Glyphs.label("art", style)]
	if chewing:
		_chew_button.add_theme_color_override("font_color", Look.GOLD)
	else:
		_chew_button.remove_theme_color_override("font_color")
	_refresh_art()
	var what := "CHOOSE A DEFENSE" if _defense else "CHOOSE A PLAY"
	if game.tempo == "no_huddle":
		what = "NO HUDDLE: %s" % what
	if game.drive.is_try and not _defense:
		what = "EXTRA POINT OR GO FOR TWO"
	if game.drive.is_kickoff:
		what = "RECEIVE THE KICK" if _defense else "KICK OFF"
	var tag := ""
	if who is HumanInput and (who as HumanInput).label != "":
		var team := game.def_team if _defense else game.off_team
		tag = "%s %s   " % [(who as HumanInput).label, team.abbr]
	if game.drive.is_try:
		title.text = "%s%s" % [tag, what if not _defense else "DEFEND THE TRY"]
	else:
		title.text = "%s%s     %s %s" % [tag, what, "from the" if game.drive.is_kickoff else game.drive.down_text() + " at", FieldGeo.yard_line_text(game.drive.ball_on)]

	var locked := _locked()
	_look.visible = _defense
	_look.text = look()
	_look.add_theme_color_override("font_color", Look.SOFT if waiting() else Look.GOLD)
	_scroll.visible = not locked
	_crumb_row.visible = not locked
	_ready_label.visible = locked
	blurb.visible = not locked
	if hushed or locked:
		_held = ""
	if hushed:
		_cool = BUILD_COOL           # nor is the press that closes it for the cards
		return
	if locked or not human or cards.is_empty():
		return
	_move_cursor(dt)
	for action: String in PRESSES:
		if _pressed(action):
			press(action)
			break
