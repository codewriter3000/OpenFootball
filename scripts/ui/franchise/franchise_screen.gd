class_name FranchiseScreen
extends Control
## The franchise mode: a list of saved leagues, and for the one that is open
## a row of pages (teams, rules, draft, home, roster, standings ...). Which
## pages there are depends on where the league has got to.
##
## Everything works from the keyboard, a controller or the mouse. Q / E (LB /
## RB) change page; Esc (B) goes back.

signal play_requested(config: Dictionary)
signal exit_requested
signal edit_requested(p: PlayerData, team: TeamData, taken: Array)   # taken: his teammates' numbers

const TITLES := {
	"saves": "Leagues", "teams": "Teams", "alignment": "Alignment", "games": "Games", "schedule": "Schedule",
	"seeding": "Seeding", "bracket": "Bracket", "start": "Draft", "draft": "Draft", "home": "Home",
	"roster": "Roster", "standings": "Standings",
}

var dir := Franchise.DIR
var fr: Franchise = null
var page_id := ""
var page: FrPage = null
var playing := {}                # the game being played on the field: {"home", "away", "playoff"}

const FOOT := 44.0

var _title: Label
var _status: Label
var _tabs: HBoxContainer
var _body: PanelContainer
var _foot: PromptBar
var _dirty := false
var _dirty_t := 0.0
var _phase_shown := -1


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Look.backdrop("bowl", false))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.offset_bottom = -FOOT - 12.0
	add_child(margin)
	var col := FrUI.vbox(margin, 10)
	var head := FrUI.hbox(col, 14)
	head.add_child(MenuShell.mark(38.0))
	_title = FrUI.label(head, "FRANCHISE", 28)
	_title.add_theme_font_override("font", Look.display)
	_status = FrUI.label(head, "", 16, FrUI.SOFT)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tabs = FrUI.hbox(col, 4)
	_body = PanelContainer.new()
	_body.add_theme_stylebox_override("panel", Look.panel(0.93, 14))
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)
	var foot := Control.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -FOOT
	add_child(foot)
	_foot = MenuShell.fill_foot(foot, "Saved automatically")
	open_saves()


# ------------------------------------------------------------------ leagues

func open_saves() -> void:
	save_now()
	fr = null
	_phase_shown = -1
	show_page("saves")


func new_franchise() -> void:
	var n := Franchise.list_saves(dir).size() + 1
	var f := Franchise.create("League %d" % n, 8, int(Time.get_unix_time_from_system()) + n * 7919)
	f.path = Franchise.free_path(dir, f.name)
	open_franchise(f)
	save_now(true)


func open_path(path: String) -> void:
	var f := Franchise.load_file(path)
	if f != null:
		open_franchise(f)


func open_franchise(f: Franchise) -> void:
	fr = f
	_phase_shown = fr.phase
	show_page(default_page())


func delete_save(path: String) -> void:
	Franchise.remove_save(path)


# -------------------------------------------------------------------- pages

func tab_ids() -> Array[String]:
	var out: Array[String] = []
	if fr == null:
		return out
	match fr.phase:
		Franchise.Phase.SETUP:
			out.assign(["teams", "alignment", "games", "schedule", "seeding", "bracket", "start"])
		Franchise.Phase.FANTASY_DRAFT, Franchise.Phase.ROOKIE_DRAFT:
			out.assign(["draft", "roster", "standings"])
		_:
			out.assign(["home", "roster", "standings", "schedule", "alignment", "games", "seeding", "bracket"])
	return out


func default_page() -> String:
	if fr == null:
		return "saves"
	var ids := tab_ids()
	return ids[0]


func _make(id: String) -> FrPage:
	match id:
		"saves":
			return PageSaves.new()
		"teams":
			return PageTeams.new()
		"alignment":
			return PageAlignment.new()
		"games":
			return PageGames.new()
		"schedule":
			return PageSchedule.new()
		"seeding":
			return PageSeeding.new()
		"bracket":
			return PageBracket.new()
		"start":
			return PageStart.new()
		"draft":
			return PageDraft.new()
		"roster":
			return PageRoster.new()
		"standings":
			return PageStandings.new()
	return PageHome.new()


func show_page(id: String) -> void:
	save_now()
	if page != null:
		_body.remove_child(page)
		page.queue_free()
	page_id = id
	page = _make(id)
	page.screen = self
	_body.add_child(page)
	page.build()
	_refresh_chrome()
	page.focus()


func _refresh_chrome() -> void:
	for c: Node in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	if fr == null:
		_title.text = "FRANCHISE"
		_status.text = ""
		_foot.items = [["move", "Navigate"], ["south", "Select"], ["east", "Main menu"]]
		return
	_title.text = fr.name.to_upper()
	var me := fr.user()
	var line := fr.status()
	if fr.phase >= Franchise.Phase.REGULAR_SEASON and fr.phase <= Franchise.Phase.OFFSEASON and not fr.schedule.is_empty():
		line = "%s   ·   %s %s" % [line, me.full_name(), fr.standings().record(me.id)]
	else:
		line = "%s   ·   %s" % [line, me.full_name()]
	_status.text = line
	for id: String in tab_ids():
		var b := FrUI.button(_tabs, TITLES[id], show_page.bind(id), "tab " + id)
		b.custom_minimum_size.x = 112
		b.focus_mode = Control.FOCUS_NONE
		if id == page_id:
			b.add_theme_stylebox_override("normal", Look.button_box(Look.CRIMSON, Look.CRIMSON_EDGE))
	FrUI.fill(_tabs)
	var leave := FrUI.button(_tabs, "Leagues", open_saves, "tab leave")
	leave.focus_mode = Control.FOCUS_NONE
	_foot.items = [["bumpers", "Change page"], ["move", "Navigate"], ["south", "Select"], ["east", "Back"]]


## A page calls this after changing the franchise.
func changed() -> void:
	if fr == null:
		return
	if fr.phase in [Franchise.Phase.SETUP, Franchise.Phase.PRESEASON] and fr.schedule_stale():
		fr.make_schedule()
	_dirty = true
	_dirty_t = 0.4
	if fr.phase != _phase_shown:
		_phase_shown = fr.phase
		save_now()
		show_page(default_page())
		return
	_refresh_chrome()
	if page != null:
		page.rebuild()


## For changes that must not rebuild the page (typing in a text box).
## A player of his own team has been through the player creator.
func player_changed(p: PlayerData) -> void:
	Ratings.refresh(p)
	changed()


func changed_quietly() -> void:
	_dirty = true
	_dirty_t = 1.0


func save_now(force: bool = false) -> void:
	if fr != null and (_dirty or force):
		fr.save()
	_dirty = false


func _process(dt: float) -> void:
	if _dirty:
		_dirty_t -= dt
		if _dirty_t <= 0.0:
			save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if fr != null and _dirty:
			fr.save()
			_dirty = false


# ------------------------------------------------------------------- games

## Plays a game on the field. The result comes back through `game_finished`.
func play(home: int, away: int, playoff: bool) -> void:
	save_now()
	playing = {"home": home, "away": away, "playoff": playoff}
	play_requested.emit(fr.game_setup(home, away, playoff))


func game_finished(home_score: int, away_score: int, ot: bool) -> void:
	if fr == null or playing.is_empty():
		return
	if bool(playing["playoff"]):
		fr.finish_user_playoff_game(home_score, away_score)
	else:
		fr.finish_user_game(home_score, away_score, ot)
	playing = {}
	_dirty = true
	changed()
	if page_id != "home" and "home" in tab_ids():
		show_page("home")


## The person left the game before it finished: it is still to be played.
func game_abandoned() -> void:
	playing = {}
	if fr != null:
		show_page(default_page())


# -------------------------------------------------------------------- input

func _step_tab(by: int) -> void:
	var ids := tab_ids()
	if ids.is_empty():
		return
	var at := ids.find(page_id)
	show_page(ids[posmod(at + by, ids.size())])


## True while a colour picker is open: it has the keyboard, not the page.
func _picking_colour() -> bool:
	if page == null:
		return false
	for c: Node in page.find_children("*", "ColorPickerButton", true, false):
		if (c as ColorPickerButton).get_popup().visible:
			return true
	return false


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or _picking_colour():
		return
	var owner_now := get_viewport().gui_get_focus_owner()
	var typing := owner_now is LineEdit
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if typing:
			owner_now.release_focus()
			if page != null:
				page.focus()
		elif fr == null:
			exit_requested.emit()
		elif page_id != default_page():
			show_page(default_page())
		else:
			open_saves()
		return
	if typing or not InputSetup.hears(e):
		return
	if e.is_action_pressed("designer_prev"):
		get_viewport().set_input_as_handled()
		_step_tab(-1)
	elif e.is_action_pressed("designer_next"):
		get_viewport().set_input_as_handled()
		_step_tab(1)
	elif owner_now is Tree and (e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right")):
		# A table keeps left and right to itself; let them leave it instead.
		var next := owner_now.find_valid_focus_neighbor(SIDE_LEFT if e.is_action_pressed("ui_left") else SIDE_RIGHT)
		if next != null:
			get_viewport().set_input_as_handled()
			next.grab_focus()
