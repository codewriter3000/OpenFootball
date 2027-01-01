extends SceneTree
## Walks the franchise mode through the real menu and screens: makes a
## four-team league, changes a team, visits every setup page, drafts, starts
## the season, plays the first game on the field (the computer on both sides),
## then simulates on through the playoffs, the rookie draft and the cut-down
## into a second preseason.
##
## Saves go to a temporary folder, never to the real one, and so would the
## playbook. A real controller plugged in while it runs is ignored.
##
##   godot --headless -s tests/franchise_smoke.gd
##
## Runs in real time (under a minute). Exits non-zero on failure.

const TIMEOUT := 200.0
const PAD := 6

var main: Node
var screen: FranchiseScreen
var dir := ""
var book_path := ""
var t := 0.0
var stage := 0
var stage_t := 0.0
var failures: Array[String] = []
var steps: Array = []
var _release: Array[Key] = []
var _visited: Array[String] = []
var _score := [0, 0]


func _initialize() -> void:
	InputSetup.listen_to_one_pad(PAD)
	dir = OS.get_cache_dir().path_join("open_football_franchise_smoke_%d" % OS.get_process_id())
	book_path = OS.get_cache_dir().path_join("open_football_franchise_smoke_%d.json" % OS.get_process_id())
	main = load("res://main.tscn").instantiate()
	main.set("franchise_dir", dir)
	main.set("book_path", book_path)
	main.set("_seed", 5)
	main.set("with_entrance", true)
	root.add_child(main)
	Engine.time_scale = 6.0


func _cleanup() -> void:
	var d := DirAccess.open(dir)
	if d != null:
		for f: String in d.get_files():
			d.remove(f)
		DirAccess.remove_absolute(dir)
	for p: String in [book_path, book_path + ".bak", book_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap(code: Key) -> void:
	_key(code, true)
	_release.append(code)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)
		print("  FAIL %s" % what)


## The control on the current page whose key is `key`.
func _find(key: String) -> Control:
	if screen == null or screen.page == null:
		return null
	for c: Node in screen.page.find_children("*", "Control", true, false):
		if String(c.get_meta("key", "")) == key:
			return c as Control
	return null


## The ids of the teams the Teams page is listing.
func _listed() -> Array:
	return fr_ids().filter(func(id: int) -> bool: return _find("team %d" % id).is_visible_in_tree())


func fr_ids() -> Array:
	return Array(screen.fr.team_ids())


func _press(key: String) -> bool:
	var b := _find(key) as Button
	if b == null or b.disabled:
		failures.append("no button '%s' to press on the %s page" % [key, screen.page_id if screen != null else "?"])
		print("  FAIL no button '%s' on the %s page" % [key, screen.page_id if screen != null else "?"])
		return false
	b.pressed.emit()
	return true


func _next() -> void:
	stage += 1
	stage_t = 0.0


func _process(dt: float) -> bool:
	# Real seconds: the test speeds the game up, not its own patience.
	dt /= Engine.time_scale
	t += dt
	stage_t += dt
	for k: Key in _release:
		_key(k, false)
	_release.clear()
	if not steps.is_empty():
		_tap(steps.pop_front())
		return false
	if t > TIMEOUT:
		failures.append("timed out in stage %d" % stage)
		return _finish()
	screen = main.get("franchise") as FranchiseScreen
	var menu := main.get("menu") as MainMenu
	var fr: Franchise = screen.fr if screen != null else null
	match stage:
		0:
			if menu != null and menu.is_visible_in_tree() and stage_t > 0.2:
				steps = [KEY_DOWN, KEY_DOWN, KEY_ENTER]
				_next()
		1:
			if stage_t > 0.2:
				_expect(screen != null and screen.is_visible_in_tree(), "the Franchise button did not open the franchise screen")
				_expect(screen.page_id == "saves" and fr == null, "the franchise screen did not open on the list of leagues")
				steps = [KEY_ENTER]       # "New league" has the focus
				_next()
		2:
			if stage_t > 0.2:
				_expect(fr != null and fr.phase == Franchise.Phase.SETUP, "New league did not make a league")
				_expect(screen.page_id == "teams", "a new league did not open on the Teams page")
				for i in 4:
					_press("teams -")
				_expect(fr.teams.size() == 4, "the team count did not come down to 4 (%d)" % fr.teams.size())
				# The number can be typed as well; one out of range goes to the nearest limit.
				for typed: Array in [["40", 40], ["abc", 40], ["9999", LeagueRules.MAX_TEAMS], ["2", LeagueRules.MIN_TEAMS]]:
					var box := _find("teams") as LineEdit
					_expect(box != null, "no box for the number of teams")
					if box != null:
						box.text = typed[0]
						box.text_submitted.emit(box.text)
						_expect(fr.teams.size() == typed[1], "typing %s teams gave %d" % [typed[0], fr.teams.size()])
						_expect((_find("teams") as LineEdit).text == str(typed[1]), "the box does not show %d after typing %s" % [typed[1], typed[0]])
				# Finding teams, and conferences made on the same page.
				_press("arrange")
				_press("add conf")
				_expect(fr.rules.conferences.size() == 2, "no conference was added")
				var named := _find("conference 1") as LineEdit
				named.text = "Mine"
				named.text_changed.emit("Mine")
				_expect(fr.rules.conferences[1]["name"] == "Mine", "the conference was not renamed")
				_press("here 1 0")
				_expect(fr.rules.where(fr.teams[0].id) == [1, 0], "the team did not move to the new conference")
				_press("add div 1")
				_press("list 1")
				_expect(_listed() == [fr.teams[0].id], "listing a conference showed %s" % [_listed()])
				_press("drop conf 1")
				_expect(fr.rules.conferences.size() == 1 and _listed().size() == 4, "the conference did not go, or its filter stayed")
				# One conference: divisions alone, as many as wanted.
				_expect(_find("conference 0") == null and _find("team conference") == null, "a league with one conference still shows its conference")
				var count := _find("divisions") as LineEdit
				_expect(count != null, "no box for the number of divisions")
				if count != null:
					count.text = "4"
					count.text_submitted.emit(count.text)
					_expect(fr.rules.conferences[0]["divisions"].size() == 4, "typing 4 divisions gave %d" % fr.rules.conferences[0]["divisions"].size())
				_press("add conf")
				_press("one conf")
				_expect(fr.rules.single() and fr.rules.conferences[0]["divisions"].size() >= 4, "the conferences were not made one")
				_press("standard")
				var search := _find("search") as LineEdit
				search.text = fr.teams[2].nickname.to_upper()
				search.text_changed.emit(search.text)
				_expect(_listed() == [fr.teams[2].id], "searching for %s showed %s" % [search.text, _listed()])
				search.text_submitted.emit(search.text)
				_expect((screen.page as PageTeams).sel == 2, "Enter did not pick the team found")
				_press("show all")
				_expect(_listed().size() == 4, "Show all did not")
				_press("team %d" % fr.teams[0].id)
				_press("arrange")
				# Rename the first team and recolour it through the page's own controls.
				var city := _find("Location") as LineEdit
				_expect(city != null, "no location box")
				if city != null:
					city.text = "Test Harbor"
					city.text_changed.emit("Test Harbor")
				_press("Primary next")
				_expect(fr.teams[0].city == "Test Harbor", "typing a location did not change the team")
				_expect(fr.team_problems().is_empty(), "the edited team has problems: %s" % [fr.team_problems()])
				_visited = []
				_next()
		3:
			# Round every setup page with the keyboard.
			if stage_t > 0.15:
				if _visited.size() < screen.tab_ids().size():
					_tap(KEY_E)
					stage_t = 0.0
					_visited.append(screen.page_id)
				else:
					_expect(screen.page_id == "teams", "E did not go round the setup pages and back (on %s)" % screen.page_id)
					_expect(_visited == screen.tab_ids(), "E did not stop at every setup page in order: %s" % [_visited])
					screen.show_page("alignment")
					_press("balance")
					screen.show_page("seeding")
					_press("seed mode")
					_expect(fr.rules.seed_mode == "formula", "the seeding page did not switch to a formula")
					_press("w pd_pg +0.01")
					_expect(is_equal_approx(float(fr.rules.formula[3]["weight"]), 0.01), "the formula weight did not change")
					_press("tb down h2h")
					_expect(fr.rules.tiebreakers[1]["id"] == "h2h", "the tiebreaker did not move down")
					screen.show_page("bracket")
					_press("slot 0")
					_press("slot 1")
					_expect(fr.rules.slots.size() >= 2, "swapping bracket slots did not store a layout")
					screen.show_page("schedule")
					var before := int(fr.schedule[0][0]["h"])
					_press("flip 0")
					_expect(int(fr.schedule[0][0]["a"]) == before, "Flip did not swap home and away")
					screen.show_page("start")
					_next()
		4:
			if stage_t > 0.2:
				_press("start")
				_expect(fr.phase == Franchise.Phase.FANTASY_DRAFT, "the fantasy draft did not start")
				_next()
		5:
			if stage_t > 0.2:
				_expect(screen.page_id == "draft", "the draft did not open the draft room")
				if fr.user_on_clock():
					_press("auto")
				_next()
		6:
			if stage_t > 0.2:
				_press("finish")
				_next()
		7:
			if stage_t > 0.3:
				_expect(fr.phase == Franchise.Phase.PRESEASON, "the draft did not finish (phase %d)" % fr.phase)
				_expect(screen.page_id == "home", "after the draft the home page did not open (%s)" % screen.page_id)
				_expect(fr.user().players.size() == Ratings.ROSTER_SIZE, "the person's team has %d players" % fr.user().players.size())
				for id: String in screen.tab_ids():
					screen.show_page(id)
				screen.show_page("home")
				fr.rules.quarter_len = 45.0
				main.set("_autoplay", true)
				_press("start")
				_expect(fr.phase == Franchise.Phase.REGULAR_SEASON, "the season did not start: %s" % [fr.season_problems()])
				_next()
		8:
			if stage_t > 0.3:
				_expect(not fr.user_game().is_empty(), "the person has no game in week 1")
				_press("scheme")
				_expect(fr.user().scheme == DefScheme.TAMPA_2, "Base defense did not move on from the best fit")
				_press("play")
				_next()
		9:
			var game := main.get("game") as FootballMatch
			if game != null:
				_expect(not screen.is_visible_in_tree(), "the franchise screen is still showing over the game")
				_expect(game.teams[0].nickname != "" and game.teams[0].roster.size() == 23, "the game does not have the league's teams")
				_expect(not game.replay, "a franchise game offers to be replayed")
				var run_in := main.get("entrance") as TeamEntrance
				if run_in == null:
					if stage_t > 5.0:
						failures.append("the team did not run in before the franchise game")
						return _finish()
					return false
				var sound := main.get("sound") as StadiumSound
				_expect(sound != null and sound.is_inside_tree(), "a franchise game has no stadium sound")
				if sound != null:
					_expect(sound.song_playing(), "the song is not on for the run-in")
					_expect(sound.roars >= 1, "the crowd does not greet the team")
					_expect((sound._murmur[0].playing or sound._murmur[1].playing), "the crowd is silent in a franchise game")
				run_in.skip()
				_next()
			elif stage_t > 5.0:
				failures.append("Play did not start a game")
				return _finish()
		10:
			var game := main.get("game") as FootballMatch
			if game != null and game.rules != null:
				_score = [game.rules.score[0], game.rules.score[1]]
			if game == null and screen.is_visible_in_tree():
				_expect(fr.week >= 1, "the week did not move on after the game (week %d)" % fr.week)
				var mine: Dictionary = {}
				for g: Dictionary in fr.schedule[0]:
					_expect(bool(g["done"]), "a week-one game was left unplayed")
					if int(g["h"]) == fr.user_team or int(g["a"]) == fr.user_team:
						mine = g
				_expect(not mine.is_empty() and int(mine["hs"]) == _score[0] and int(mine["as"]) == _score[1],
					"the score on the field (%s) is not the score in the schedule (%s)" % [_score, mine])
				_expect(screen.page_id == "home", "the home page did not come back after the game")
				print("  played on the field: %d-%d" % [_score[0], _score[1]])
				_next()
		11:
			if stage_t > 0.2:
				if fr.phase == Franchise.Phase.REGULAR_SEASON:
					_press("sim season")
				_next()
		12:
			if stage_t > 0.2:
				_expect(fr.phase == Franchise.Phase.PLAYOFFS, "the season did not run into the playoffs (phase %d)" % fr.phase)
				screen.show_page("bracket")
				screen.show_page("standings")
				screen.show_page("home")
				_press("sim playoffs")
				_next()
		13:
			if stage_t > 0.2:
				_expect(fr.phase == Franchise.Phase.OFFSEASON and fr.champion >= 0, "the playoffs did not produce a champion")
				_press("rookie draft")
				_next()
		14:
			if stage_t > 0.2:
				_expect(fr.phase == Franchise.Phase.ROOKIE_DRAFT and screen.page_id == "draft", "the rookie draft did not open")
				_press("finish")
				_next()
		15:
			if stage_t > 0.3:
				_expect(fr.phase == Franchise.Phase.CUTS, "the rookie draft did not end in the cut-down (phase %d)" % fr.phase)
				_expect(_find("done") != null and (_find("done") as Button).disabled, "the cut-down can be finished with too many players")
				screen.show_page("roster")
				_expect(_find("release") != null, "the roster page has no release button during the cut-down")
				screen.show_page("home")
				_press("auto")
				_next()
		16:
			if stage_t > 0.2:
				_press("done")
				_next()
		17:
			if stage_t > 0.3:
				_expect(fr.phase == Franchise.Phase.PRESEASON and fr.season == 2, "season two's preseason did not arrive")
				_expect(not screen.page.locked(), "the rules are still locked in the new preseason")
				screen.save_now(true)
				var again := Franchise.load_file(fr.path)
				_expect(again != null and again.season == 2 and again.teams.size() == 4, "the saved league does not load back")
				_expect(again != null and again.teams[0].city == "Test Harbor", "the saved league lost the team's new name")
				return _finish()
	return false


func _finish() -> bool:
	_cleanup()
	print("")
	for f: String in failures:
		print("  FAIL %s" % f)
	print("RESULT: %s" % ("FAIL" if not failures.is_empty() else "PASS"))
	quit(1 if not failures.is_empty() else 0)
	return true
