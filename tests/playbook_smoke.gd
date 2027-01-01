extends SceneTree
## Goes through the Playbook of the creation center with simulated input: hides
## a built-in play and shows it again, copies one and saves it, edits it,
## gives its formation another name and the first one back, draws a new one, does the same on defense,
## deletes them, makes a formation for a grouping, makes playbooks and chooses
## between them there, in the menu and in the pause menu, one for the offense
## and one for the defense, practices on defense, and goes back out.
## Once with the keyboard and once with a controller. Then checks that a game
## offers what the page says.
##
## The playbook goes to a temporary file. A real controller plugged in while it
## runs is ignored.
##
##   godot --headless -s tests/playbook_smoke.gd
##
## Takes about half a minute. Exits non-zero on failure.

const PAD := 6
const KEYS := {"confirm": KEY_ENTER, "down": KEY_DOWN, "up": KEY_UP, "left": KEY_LEFT, "right": KEY_RIGHT, "back": KEY_ESCAPE, "new": KEY_I, "hide": KEY_J, "next": KEY_E, "prev": KEY_Q}
const PADS := {"confirm": JOY_BUTTON_A, "down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "back": JOY_BUTTON_B, "new": JOY_BUTTON_Y, "hide": JOY_BUTTON_X, "next": JOY_BUTTON_RIGHT_SHOULDER, "prev": JOY_BUTTON_LEFT_SHOULDER}

const DELAWARE := "1975 Delaware"
const BEARS := BearsPlaybook.NAME
const ALABAMA := AlabamaPlaybook.NAME
const WISCONSIN := WisconsinPlaybook.NAME

var main: Node
var by_pad := false
var where := ""
var path := OS.get_cache_dir().path_join("open_football_playbook_smoke_%d.json" % OS.get_process_id())
var failures: Array[String] = []


func _initialize() -> void:
	InputSetup.listen_to_one_pad(PAD)
	main = load("res://main.tscn").instantiate()
	main.set("book_path", path)
	root.add_child(main)
	create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL  took too long, at: ", where)
		_tidy()
		quit(1))
	_run()


func _run() -> void:
	await _wait(0.4)
	await _round()
	by_pad = true
	await _round()
	await _menu()
	await _defense_practice()
	await _game()
	_tidy()
	for f in failures:
		print("FAIL  ", f)
	print("playbook smoke: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _tidy() -> void:
	for p: String in [path, path + ".bak", path + ".bak2", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _round() -> void:
	var page: PlaybookScreen = main.get("playbook")
	var menu: MainMenu = main.get("menu")
	_at("the way in")
	await _choose("Creation Center")
	await _choose("Playbook")
	_expect(page.is_visible_in_tree() and not menu.is_visible_in_tree(), "the playbook should be up")
	_expect(_row(page) == page._chosen and not page.defense, "with the cursor on a play for the offense")
	var first := page._chosen
	await _press("down")
	var id := page._chosen
	_expect(id != first and _row(page) == id and page._art.play.id == id, "down should show the next one")

	for side in 2:
		_at("hiding, %s" % PlaybookScreen.SIDES[side])
		if side == 1:
			await _press("next")
			_expect(page.defense and _row(page) != "", "the bumper should go to the defense")
			id = page._chosen
		await _press("hide")
		_expect(_on_disk().hidden == ([id] as Array[String]), "it should be hidden on disk")
		_expect(_row(page) == id, "and still be the one the cursor is on")
		await _press("hide")
		_expect(_on_disk().hidden.is_empty(), "and come back")
		await _press("confirm")
		_expect(root.gui_get_focus_owner() == page._edit, "select should go to its buttons")
		await _press("back")
		_expect(page.is_visible_in_tree() and _row(page) == id, "and back to the list")

		_at("copying, %s" % PlaybookScreen.SIDES[side])
		await _press("confirm")
		await _press("confirm")
		await _wait(0.1)
		var d := page.designer
		_expect(d.visible and d._on_defense() == (side == 1), "the designer should be up")
		_expect(not d.save_button.disabled, "with a play that can be saved as it is (%s)" % d._status.text)
		_expect(page._saved().is_empty(), "and nothing saved yet")
		await _press("back")
		_expect(d.visible, "closing should warn first")
		d.save_button.grab_focus()
		await _press("confirm")
		_expect(page._saved().size() == 1, "saving should keep the copy (%s)" % d._status.text)
		await _press("back")
		await _wait(0.1)
		_expect(not d.visible and not paused and page._plays.has(page._chosen) and page._plays[page._chosen].own and _row(page) == page._chosen, "and closing should go to it in the list")
		var mine := page._chosen

		_at("editing, %s" % PlaybookScreen.SIDES[side])
		await _press("confirm")
		await _press("confirm")
		await _wait(0.1)
		_expect(d.visible, "Edit should open it")
		await _press("back")
		await _wait(0.1)
		_expect(not d.visible and _row(page) == mine and page._saved().size() == 1, "and with nothing changed it closes at once")
		await _press("new")
		await _wait(0.1)
		_expect(d.visible and d._on_defense() == (side == 1), "a new play should open the designer on this side")
		for i in 3:
			if d.visible:
				await _press("back")
		await _wait(0.1)
		_expect(not d.visible and _row(page) != "", "and close again")

		_at("renaming, %s" % PlaybookScreen.SIDES[side])
		page._choose(mine)
		page._focus_play()
		await _wait(0.1)
		var formation: String = page._plays[mine].formation
		var other: String = PlayCallScreen.built_in(side == 1).keys().filter(func(n: String) -> bool: return n != formation)[0]
		await _ask_name(page)
		await _press("back")
		_expect(page._ask == null and page.is_visible_in_tree() and _row(page) == mine, "back should leave the name alone")
		await _ask_name(page)
		await _name(other)
		_expect(page._ask != null and page._ask_says.text != "" and _on_disk().names_of(side == 1).is_empty(), "a name that is taken should be refused")
		await _name("Our Own")
		_expect(page._ask == null and _row(page) == mine, "a free one should close the question")
		_expect(_on_disk().names_of(side == 1) == {formation: "Our Own"}, "and be saved")
		_expect(page._facts.text.begins_with("Our Own"), "and shown")
		await _ask_name(page)
		await _press("down")
		await _choose("Back to %s" % formation, "right")
		_expect(page._ask == null and _on_disk().names_of(side == 1).is_empty() and page._facts.text.begins_with(formation), "and its first name can come back")

		_at("deleting, %s" % PlaybookScreen.SIDES[side])
		page._choose(mine)
		page._focus_play()
		await _press("hide")
		_expect(page._ask != null, "deleting should ask")
		await _press("back")
		_expect(page._ask == null and page._saved().size() == 1 and _row(page) == mine, "and back should keep it")
		await _press("hide")
		await _press("left")
		await _press("confirm")
		await _wait(0.1)
		_expect(page._ask == null and page._saved().is_empty() and _row(page) != "", "and Delete should not")

	await _formation(page)
	await _def_formation(page)
	_at("the last one")
	var others: Array[String] = []
	for i: String in page._plays:
		if i != page._chosen:
			others.append(i)
	page.book.set_hidden(others, true)
	await _press("hide")
	_expect(not page._chosen in page.book.hidden, "the last play on a side cannot be hidden")
	page.show_all()
	_expect(page.book.hidden.is_empty(), "Show all should put them back")

	await _press("prev")
	await _playbooks(page)
	_at("the way out")
	await _press("back")
	await _wait(0.1)
	_expect(menu.is_visible_in_tree() and not page.visible, "back should go to the menu")
	var b := root.gui_get_focus_owner() as Button
	_expect(b != null and b.is_visible_in_tree(), "with the cursor on something")
	await _press("back")


## A playbook with one play and then its formation in it, given another name
## and deleted.
func _playbooks(page: PlaybookScreen) -> void:
	_at("playbooks")
	await _press("confirm")
	await _press("down")
	await _choose("Add to a playbook", "right")
	_expect(page._ask != null, "with none, adding a play should ask which playbook")
	await _choose("New playbook")
	_expect(root.gui_get_focus_owner() is LineEdit, "a new one should ask for a name")
	await _name("All plays", "Start empty")
	_expect(page._ask != null and page._ask_says.text != "" and _on_disk().playbooks.is_empty(), "a name that is taken should be refused")
	await _name("Red Zone", "Start empty")
	_expect(page._ask == null and _on_disk().using == "Red Zone", "and a good one used")
	_expect(_row(page) == page._chosen, "with the cursor back on the play")
	var id := page._chosen
	await _press("hide")
	_expect(_on_disk().playbooks[0]["plays"] == [id] and page._rows[id].text.begins_with("•"), "the button that hid plays should put this one in")
	_expect(_row(page) == id, "and leave the cursor on it")
	await _press("hide")
	_expect(_on_disk().playbooks[0]["plays"].is_empty(), "and take it out")
	await _press("confirm")
	await _press("down")
	await _choose("Add formation", "right")
	_expect(_on_disk().playbooks[0]["plays"].size() == page._group[id].size() and page._group[id].size() > 1, "its formation should go in")
	_expect(root.gui_get_focus_owner() == page._put_all, "with the cursor still on the button")
	await _press("back")
	_expect(_row(page) == id, "and back should go to the play")

	page.choose_playbook()
	await _choose("Red Zone")
	_expect(page._ask == null and _on_disk().using == "Red Zone", "choosing the one in use should keep it")
	page.choose_playbook()
	await _wait(0.1)
	await _press("up")
	await _choose("All plays", "up")
	_expect(page._ask == null and _on_disk().using == "", "every play should be a choice")
	page.choose_playbook()
	await _choose("Red Zone")
	_expect(_on_disk().using == "Red Zone", "and so should the playbook")
	page.choose_playbook()
	await _wait(0.1)
	await _past_the_built()
	await _choose("Rename", "right")
	await _name("Goal Line")
	_expect(_on_disk().using == "Goal Line" and page._from.text.ends_with("Goal Line"), "it should take another name")
	page.choose_playbook()
	await _wait(0.1)
	await _past_the_built()
	await _choose("Delete", "right")
	await _choose("Delete", "left")
	_expect(page._ask == null and _on_disk().playbooks.is_empty() and _on_disk().using == "" and not page._put_all.visible, "and be deleted")
	page.choose_playbook()
	await _choose(DELAWARE)
	_expect(page._ask == null and _on_disk().using == DELAWARE and _on_disk().playbooks.is_empty(), "the one that comes with the game should be a choice")
	page.choose_playbook()
	await _wait(0.1)
	_expect(page._ask.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text not in ["Rename", "Delete"]), "with nothing to rename or delete")
	await _press("up")
	await _choose("All plays", "up")
	_expect(_on_disk().using == "", "and back to every play")

	# The defense has a choice of its own, among the ones with calls in them.
	_at("the defense's playbook")
	await _press("next")
	_expect(page.defense and page._from.text.begins_with("Defensive playbook") and page._from.text.ends_with(CustomPlaybook.ALL_PLAYS), "the defense should say what it plays from")
	page.choose_playbook()
	await _wait(0.1)
	var names: Array = page._ask.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	_expect(names.has(BEARS) and names.has(ALABAMA) and names.has(WISCONSIN) and not names.has(DELAWARE), "and be offered the playbooks for a defense only (%s)" % [names])
	await _choose(BEARS)
	_expect(page._ask == null and _on_disk().using_def == BEARS and _on_disk().using == "" and page._from.text.ends_with(BEARS), "one of them should be a choice for it alone")
	await _press("prev")
	_expect(not page.defense and page._from.text.begins_with("Offensive playbook") and page._from.text.ends_with(CustomPlaybook.ALL_PLAYS), "with the offense still on every play")
	page.choose_playbook()
	await _wait(0.1)
	names = page._ask.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	_expect(names.has(DELAWARE) and not names.has(BEARS) and not names.has(ALABAMA) and not names.has(WISCONSIN), "and offered the ones for an offense only (%s)" % [names])
	await _choose(DELAWARE)
	_expect(_on_disk().using == DELAWARE and _on_disk().using_def == BEARS, "the two should be chosen apart")
	page.book.use_playbook("")
	page.book.use_playbook("", true)


## Down from a playbook of one's own to the buttons below the list.
func _past_the_built() -> void:
	for i in CustomPlaybook.new().playbooks_for(false).size() + 1:
		await _press("down")


## In the designer, a formation for two tight ends that is then made one for
## three backs as well, and a play in it.
func _formation(page: PlaybookScreen) -> void:
	_at("a formation for its men")
	page.show_side(false)
	await _wait(0.1)
	await _press("new")
	await _wait(0.1)
	var d := page.designer
	for i in 9:
		await _press("up")
	await _choose("Formations", "left")
	_expect(d.tab == PlayDesigner.Tab.FORMATIONS and d.canvas.has_focus(), "the diagram should have the cursor")
	await _press("back")
	await _press("left")
	await _choose("+ New formation")
	await _press("back")
	await _men(d, "TE", 2, "up")
	_expect(d.form_group == "12" and d.form_positions == Formations.start("12"), "it should start with two tight ends, has %s" % d.form_group)
	await _press("next")
	_expect(d._player_label.text.begins_with("H (TE)"), "and H is one of them (%s)" % d._player_label.text)
	await _press("left")
	var moved := d.form_positions.duplicate()
	_expect(moved != Formations.start("12"), "H should have been moved")
	await _press("back")
	await _men(d, "RB", 3, "up")
	_expect(d.form_group == "32" and d.form_positions == moved, "the list should change the men and move nobody, has %s" % d.form_group)
	_expect(d._player_label.text.begins_with("H (RB)"), "H is a back now (%s)" % d._player_label.text)
	await _choose("Save", "down")
	var saved := _on_disk().formations
	_expect(saved.size() == 1 and saved[0].get("group") == "32", "it should be saved with its men (%s)" % d._status.text)
	d._on_tab(PlayDesigner.Tab.PLAYS)
	d._step_formation(-2)            # back past Singleback, to the last there is
	for role: String in Formations.ELIGIBLE:
		d.play_routes[role] = RouteLibrary.allowed(role, d.play_positions)[0]
	_expect(d.play_src == "own" and d.play_group == "32", "a play in it should have them too")
	d._on_save(false)
	var plays := _on_disk().play_data()
	_expect(plays.size() == 1 and Personnel.of(plays[0]) == "32", "and keep them (%s)" % d._status.text)
	await _press("back")
	await _wait(0.1)
	_expect(not d.visible, "and the designer closes")
	_expect(page.book.remove_play(page.book.plays, d.play_editing) == "" and page.book.remove(page.book.formations, d.form_editing) == "", "both can be deleted")
	page.show_side(true)
	await _wait(0.1)


## The same for the defense.
func _def_formation(page: PlaybookScreen) -> void:
	_at("a defensive formation for its men")
	page.show_side(true)
	await _wait(0.1)
	await _press("new")
	await _wait(0.1)
	var d := page.designer
	for i in 9:
		await _press("up")
	await _choose("Formations", "left")
	_expect(d.tab == PlayDesigner.Tab.FORMATIONS and d.canvas.has_focus(), "the diagram should have the cursor")
	await _press("back")
	await _press("left")
	await _choose("+ New formation")
	await _press("back")
	_expect(d._def_picks["DL"].is_visible_in_tree() and not d._men_picks["TE"].is_visible_in_tree(), "only the defense's lists should be on show")
	await _men(d, "DB", 5, "up")
	_expect(d.dform_group == "4-2-5" and d.dform_positions == DefFormations.start("4-2-5"), "it should start with five backs, has %s" % d.dform_group)
	d._select("SLB")
	_expect(d._player_label.text == "SLB (DB)", "and one is where a linebacker was (%s)" % d._player_label.text)
	d.canvas.grab_focus()
	await _press("left")
	var moved := d.dform_positions.duplicate()
	_expect(moved != DefFormations.start("4-2-5"), "he should have been moved")
	await _press("back")
	await _men(d, "DL", 3, "up")
	_expect(d.dform_group == "3-3-5" and d.dform_positions == moved, "the list should change the men and move nobody, has %s" % d.dform_group)
	await _choose("Save", "down")
	var saved := _on_disk().def_formations
	_expect(saved.size() == 1 and saved[0].get("group") == "3-3-5", "it should be saved with its men (%s)" % d._status.text)
	d._on_tab(PlayDesigner.Tab.PLAYS)
	for i in 60:
		if d.dplay_src != "own":
			d._step_formation(1)
	_expect(d.dplay_src == "own" and d.dplay_group == "3-3-5", "a call in it should have them too")
	for role: String in FC.DEF_ROLES:
		d.dplay_assigns[role] = "rush" if role in FC.DL_ROLES else "hook_mid"
	d._on_save(false)
	var calls := _on_disk().def_play_data()
	_expect(calls.size() == 1 and DefPersonnel.of(calls[0]) == "3-3-5", "and keep them (%s)" % d._status.text)
	d.close()
	await _wait(0.1)
	_expect(page.book.remove_play(page.book.def_plays, d.dplay_editing) == "" and page.book.remove(page.book.def_formations, d.dform_editing) == "", "both can be deleted")
	page.show_side(true)
	await _wait(0.1)


## Picks how many of a kind there are, with the drop-down list for it. `way`
## leads to the lists from where the cursor is.
func _men(d: PlayDesigner, pos: String, n: int, way: String) -> void:
	var o: OptionButton = d._picks()[pos]
	await _press(way)
	for i in 3:
		if root.gui_get_focus_owner() != o:
			await _press("left")
	_expect(root.gui_get_focus_owner() == o, "the cursor should be on the list for %s, is on %s" % [pos, root.gui_get_focus_owner()])
	await _press("confirm")
	_expect(o.get_popup().visible, "the list for %s should be open" % pos)
	await _press("back")
	_expect(d.visible and not o.get_popup().visible, "back should close the list and nothing else")
	await _press("confirm")
	for i in absi(n - o.selected):
		await _press("down" if n > o.selected else "up")
	await _press("confirm")
	_expect(o.selected == n and d.visible, "there should be %d %s, are %d" % [n, pos, o.selected])


## From a play in the list to the question about its formation's name.
func _ask_name(page: PlaybookScreen) -> void:
	await _press("confirm")
	await _choose("Rename formation", "right")
	_expect(page._ask != null and root.gui_get_focus_owner() is LineEdit, "it should ask for a name, with the cursor in the box")


## Puts `to` in the box that has the cursor and takes it: with Enter, or with
## the button on a controller, which cannot type.
func _name(to: String, answer: String = "Rename") -> void:
	var box := root.gui_get_focus_owner() as LineEdit
	if box == null:
		_expect(false, "there should be a box to type in")
		return
	box.text = to
	if by_pad:
		await _press("down")
		await _choose(answer)
		if root.gui_get_focus_owner() is Button and (root.gui_get_focus_owner() as Button).text == answer:
			await _press("up")
	else:
		await _press("confirm")
	await _wait(0.1)


## The play that the cursor is on, or "".
func _row(page: PlaybookScreen) -> String:
	for id: String in page._rows:
		if page._rows[id] == root.gui_get_focus_owner():
			return id
	return ""


func _on_disk() -> CustomPlaybook:
	var b := CustomPlaybook.new(path)
	b.load_file()
	return b


## The playbook can be chosen on the way to a game and to practice.
func _menu() -> void:
	_at("the menu")
	var menu: MainMenu = main.get("menu")
	menu._choose("1p")
	await _wait(0.1)
	var for_offense := CustomPlaybook.new().playbooks_for(false)
	_expect(for_offense.size() >= 3 and not for_offense.has(BEARS) and not for_offense.has(ALABAMA) and not for_offense.has(WISCONSIN), "the game's own playbooks for an offense (%s)" % [for_offense])
	await _choose("Offensive playbook", "up")
	for name: String in for_offense:
		_expect(_on_disk().using == name and menu.page == MainMenu.Page.OPTIONS, "with none made there are the ones that come with the game, one after the other")
		await _press("confirm")
		await _wait(0.1)
	_expect(_on_disk().using == "", "and every play")
	await _press("down")
	_expect((root.gui_get_focus_owner() as Button).text == "Defensive playbook:   " + CustomPlaybook.ALL_PLAYS, "the defense has a row of its own")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == BEARS and _on_disk().using == "" and (root.gui_get_focus_owner() as Button).text.ends_with(BEARS), "which goes through the ones for a defense")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == ALABAMA and _on_disk().using == "" and (root.gui_get_focus_owner() as Button).text.ends_with(ALABAMA), "one after the other")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == WISCONSIN and _on_disk().using == "" and (root.gui_get_focus_owner() as Button).text.ends_with(WISCONSIN), "all of them")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == "", "and round to every call")
	var book := _on_disk()
	book.make_playbook("Two Plays", [OffensePlaybook.for_people()[0], OffensePlaybook.for_people()[1]])
	menu.show_page(MainMenu.Page.OPTIONS, MainMenu.START)
	await _wait(0.1)
	_expect((root.gui_get_focus_owner() as Button).text == "Start game", "the cursor should be on Start game")
	await _press("up")
	await _press("up")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using == "Two Plays" and (root.gui_get_focus_owner() as Button).text.ends_with("Two Plays"), "the row should go on to the next playbook")
	await _press("confirm")
	await _wait(0.1)
	for name: String in for_offense:
		_expect(_on_disk().using == name, "then to the game's own")
		await _press("confirm")
		await _wait(0.1)
	_expect(_on_disk().using == "", "and round to every play")
	menu._choose("practice")
	await _wait(0.1)
	_expect(menu.page == MainMenu.Page.PRACTICE and (root.gui_get_focus_owner() as Button).text == "Start practice", "practice should ask too")
	await _press("down")
	_expect((root.gui_get_focus_owner() as Button).text == "You play:   Offense", "and which side of the ball to play")
	await _press("down")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using == "Two Plays" and menu.page == MainMenu.Page.PRACTICE, "and change it there")
	await _press("up")
	await _press("up")
	await _press("confirm")
	await _wait(0.2)
	var g: FootballMatch = main.get("game")
	_expect(g != null and g.plays.size() == 2, "practice should offer its two plays only")
	_expect(g.is_human(g.input) and not g.is_human(g.def_input), "with the player on offense")
	_at("the pause menu")
	var pause: PauseMenu = (main.get("hud") as Hud)._pause
	pause.show_page(PauseMenu.Page.OPTIONS)
	_expect(pause.sides_played() == ([true, false] as Array[bool]), "the pause menu should know which side is played")
	pause._next_playbook()
	for name: String in for_offense:
		var prefix: String = CustomPlaybook.BUILT_PLAYBOOKS[name]
		var count := OffensePlaybook.for_people().filter(func(p: PlayData) -> bool: return p.id.begins_with(prefix)).size()
		_expect(_on_disk().using == name and count > 0 and g.plays.size() == count, "pausing should offer the game's own for an offense")
		pause._next_playbook()
	_expect(_on_disk().using == "" and g.plays.size() > 2, "pausing should let them change it at once")
	pause._next_playbook()
	_expect(_on_disk().using == "Two Plays" and g.plays.size() == 2, "and back")
	var last := pause._shell.find_children("*", "MenuRow", true, false)
	_expect((last[-1] as Button).text == "Back" and (last[-2] as Button).text == "Offensive playbook:   Two Plays", "with the row saying so")
	_expect(last.all(func(b: Button) -> bool: return not b.text.begins_with("Defensive playbook")), "and no row for the side the computer plays")
	_on_disk().remove_playbook("Two Plays")


## Practice on defense: the computer has the ball, and the playbooks on offer
## are the ones for a defense.
func _defense_practice() -> void:
	_at("practice on defense")
	var calls := DefensePlaybook.for_people()
	_on_disk().make_playbook("Two Calls", [calls[0], calls[1]])
	main.call("show_menu")
	await _wait(0.2)
	var menu: MainMenu = main.get("menu")
	menu._choose("practice")
	await _wait(0.1)
	await _press("down")
	await _press("confirm")
	await _wait(0.1)
	_expect(menu.practice_defense and (root.gui_get_focus_owner() as Button).text == "You play:   Defense", "the row should change sides")
	await _press("down")
	_expect((root.gui_get_focus_owner() as Button).text == "Defensive playbook:   " + CustomPlaybook.ALL_PLAYS, "and the playbook row should be the defense's")
	var rows := menu._shell.find_children("*", "MenuRow", true, false)
	_expect(rows.all(func(b: Button) -> bool: return not b.text.begins_with("Offensive playbook")), "with none for the offense")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == "Two Calls" and _on_disk().using == "", "it should go to the first with calls in it")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == BEARS, "then to the game's own for a defense")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == ALABAMA, "one after the other")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == WISCONSIN, "to the last of them")
	await _press("confirm")
	await _wait(0.1)
	_expect(_on_disk().using_def == "", "and round to every call, with no offensive playbook on the way")
	await _press("confirm")
	await _wait(0.1)
	await _press("up")
	await _press("up")
	_expect((root.gui_get_focus_owner() as Button).text == "Start practice", "the cursor should be on Start practice")
	await _press("confirm")
	await _wait(0.2)
	var g: FootballMatch = main.get("game")
	_expect(g != null and g.rules == null and g.is_human(g.def_input) and not g.is_human(g.input), "practice should start with the player on defense and the computer on offense")
	_expect(g.user_def_plays.size() == 2 and g.plays.size() == g.cpu_plays.size() and not g.plays.is_empty(), "with the two calls, against what the computer calls (%d, %d)" % [g.user_def_plays.size(), g.plays.size()])
	var pause: PauseMenu = (main.get("hud") as Hud)._pause
	pause.show_page(PauseMenu.Page.OPTIONS)
	var last := pause._shell.find_children("*", "MenuRow", true, false)
	_expect(pause.sides_played() == ([false, true] as Array[bool]) and (last[-2] as Button).text == "Defensive playbook:   Two Calls", "pausing should offer the defense's playbooks (%s)" % [(last[-2] as Button).text])
	_expect(last.all(func(b: Button) -> bool: return not b.text.begins_with("Offensive playbook")), "and not the offense's")
	pause._next_playbook(true)
	_expect(_on_disk().using_def == BEARS and g.user_def_plays.size() == BearsPlaybook.calls().size() and g.plays.size() == g.cpu_plays.size(), "and change them at once")
	pause._next_playbook(true)
	_expect(_on_disk().using_def == ALABAMA and g.user_def_plays.size() == AlabamaPlaybook.calls().size(), "to the next")
	pause._next_playbook(true)
	_expect(_on_disk().using_def == WISCONSIN and g.user_def_plays.size() == WisconsinPlaybook.calls().size(), "and the one after")
	pause._next_playbook(true)
	_expect(_on_disk().using_def == "" and g.user_def_plays.size() > BearsPlaybook.calls().size() + AlabamaPlaybook.calls().size() + WisconsinPlaybook.calls().size(), "round to every call")
	# The call is theirs to make, and the computer snaps the ball.
	pause.visible = false
	await _wait(0.2)
	var panel: PlayCallScreen = (main.get("hud") as Hud)._panels[0]
	_expect(panel.who == g.def_input and panel.on_defense() and panel.is_visible_in_tree() and g.state == FootballMatch.State.PLAY_CALL, "the play-call screen should be up for the defense")
	var snapped := false
	for i in 300:
		await _wait(0.05)
		if g.state == FootballMatch.State.PLAY_CALL and g.pending_play != null and g.pending_def == null:
			g.def_input.choose_defense(g, g.user_def_plays[0])
		if g.state == FootballMatch.State.LIVE:
			snapped = true
			break
	_expect(snapped and g.def_play != null and g.play != null and not g.play.own, "the computer should call a play of its own and snap it (state %d)" % g.state)
	_on_disk().remove_playbook("Two Calls")


## A game leaves out what is hidden, for the player only.
func _game() -> void:
	_at("in a game")
	var ids: Array[String] = [OffensePlaybook.for_people()[0].id, DefensePlaybook.for_people()[0].id]
	_on_disk().set_hidden(ids, true)
	main.call("start", {"mode": "1p", "team": 0, "quarter": 120.0})
	var g: FootballMatch = main.get("game")
	var has := func(list: Array, id: String) -> bool: return list.any(func(p: Variant) -> bool: return p.id == id)
	_expect(not has.call(g.plays, ids[0]) and not g.plays.is_empty(), "a hidden play should not be offered")
	_expect(not has.call(g.user_def_plays, ids[1]) and not g.user_def_plays.is_empty(), "nor a hidden call")
	_expect(has.call(g.cpu_plays, ids[0]), "but the computer still has it")


func _at(what: String) -> void:
	where = "%s (%s)" % [what, "controller" if by_pad else "keyboard"]


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append("%s: %s" % [where, what])


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _send(what: String, pressed: bool) -> void:
	if by_pad:
		var b := InputEventJoypadButton.new()
		b.device = PAD
		b.button_index = PADS[what]
		b.pressed = pressed
		Input.parse_input_event(b)
	else:
		var k := InputEventKey.new()
		k.physical_keycode = KEYS[what]
		k.keycode = KEYS[what]
		k.pressed = pressed
		Input.parse_input_event(k)


func _press(what: String) -> void:
	await _hold(what, 0.05)
	await _wait(0.1)


func _hold(what: String, s: float) -> void:
	_send(what, true)
	await _wait(s)
	_send(what, false)


## Goes along until the button that starts with `text` has the focus, and
## presses it.
func _choose(text: String, way: String = "down") -> void:
	await _wait(0.15)
	for i in 20:
		var b := root.gui_get_focus_owner() as Button
		if b != null and b.text.begins_with(text):
			await _press("confirm")
			await _wait(0.1)
			return
		await _press(way)
	_expect(false, "never reached the button '%s'" % text)
