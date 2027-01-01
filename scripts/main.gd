extends Node3D
## Entry point. Shows the start menu, then builds the field, the match, the
## camera and the HUD for whichever way of playing was chosen.
##
## Options after `--` on the command line:
##   --mode=M          skip the menu: practice, 1p, 2p, online, franchise or trainer
##   --drill=ID        with --mode=trainer, go straight to a drill: oklahoma,
##                     pursuit, pass_defense, defending_seams, db_break,
##                     jump_ball (Dogfight), pass_protection, pocket, qb_passing,
##                     field_goals, coffin_corner or wacky_kicks
##   --side=ID         and the side to play it from: carrier or defender, man or
##                     zone, rusher or blocker, place or drop. With
##                     --mode=practice: offense or defense
##   --level=N         and how hard: 1, 2 or 3; in qb_passing also 4,
##                     All-Pro Runner-Up
##   --quarter=N       quarter length in seconds (full games)
##   --team=N          which team player one takes: 0 or 1
##   --autoplay        the bot plays every side (a self-running demo)
##   --seed=N          fixed random seed
##   --shots=DIR       save screenshots of key moments into DIR
##   --quit-after=N    quit after N drives (used with --shots)
##   --playbook=PATH   use this file for custom plays instead of the saved one
##   --franchises=DIR  keep franchise saves in this folder instead of the usual one
##   --trainer=PATH    keep the trainer's personal bests in this file instead
##   --server=ADDRESS  the server for online games, instead of the saved one
##   --online=PATH     keep the online settings in this file instead
##   --settings=PATH  keep the display and camera settings in this file instead
##   --sliders=DIR     keep the custom sliders in this folder instead
##   --players=DIR     keep the players you make in this folder instead
##   --no-splash       open on the menu, without the splash screen and its fanfare
##   --no-entrance     straight to the kickoff, without the team running in
##   --overhead        debug camera looking straight down

const P2_TINT := Color(0.3, 0.85, 1.0)

var game: FootballMatch
var field: Field
var camera: GameCamera
var hud: Hud
var menu: MainMenu
var franchise: FranchiseScreen
var franchise_dir := Franchise.DIR
var trainer: TrainerScreen
var drill_hud: DrillHud
var online: OnlineScreen
var sliders: SlidersScreen
var playbook: PlaybookScreen
var creator: PlayerCreator
var online_path := OnlineScreen.PATH
var server := ""
var trainer_path := TrainerRecords.PATH
var book_path := CustomPlaybook.DEFAULT_PATH
var splash: SplashScreen
var sound: StadiumSound
var entrance: TeamEntrance
var music: MenuMusic
var with_splash := false         # the game itself opens with it; a test that only holds this scene does not
var with_entrance := false       # and so with the team running in before a full game
var start_mode := ""             # "practice", "1p" or "2p" skips the menu
var quarter_len := 300.0
var human_team := 0
var devices: Array[int] = [InputSetup.DEV_KEYBOARD, 0]     # two players, when the menu is skipped

var _world: Node3D
var _menu_layer: CanvasLayer
var _autoplay := false
var _shots := ""
var _quit_after := 0
var _seed := -1
var _overhead := false
var _drill := ""
var _bests: TrainerRecords
var _pad := -1                   # the controller in use, or -1 for the keyboard
var _side := ""
var _level := 0


func _ready() -> void:
	Look.apply()
	InputSetup.ensure()
	# A demo or a test looks the same on every computer.
	with_splash = with_splash or get_tree().current_scene == self
	with_entrance = with_entrance or get_tree().current_scene == self
	var settings := "" if DisplayServer.get_name() == "headless" else GameSettings.PATH
	var remembered := "" if settings == "" else Tuning.PATH
	for a: String in OS.get_cmdline_user_args():
		if a == "--autoplay":
			_autoplay = true
		elif a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
		elif a.begins_with("--quit-after="):
			_quit_after = int(a.trim_prefix("--quit-after="))
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--playbook="):
			book_path = a.trim_prefix("--playbook=")
		elif a.begins_with("--franchises="):
			franchise_dir = a.trim_prefix("--franchises=")
		elif a.begins_with("--mode="):
			start_mode = a.trim_prefix("--mode=")
		elif a.begins_with("--quarter="):
			quarter_len = float(a.trim_prefix("--quarter="))
		elif a.begins_with("--team="):
			human_team = clampi(int(a.trim_prefix("--team=")), 0, 1)
		elif a.begins_with("--trainer="):
			trainer_path = a.trim_prefix("--trainer=")
		elif a.begins_with("--server="):
			server = a.trim_prefix("--server=")
		elif a.begins_with("--online="):
			online_path = a.trim_prefix("--online=")
		elif a.begins_with("--drill="):
			_drill = a.trim_prefix("--drill=")
		elif a.begins_with("--side="):
			_side = a.trim_prefix("--side=")
		elif a.begins_with("--level="):
			_level = int(a.trim_prefix("--level=")) - 1
		elif a.begins_with("--settings="):
			settings = a.trim_prefix("--settings=")
		elif a.begins_with("--sliders="):
			Tuning.dir = a.trim_prefix("--sliders=")
			remembered = Tuning.dir.path_join("in_use.cfg")
		elif a.begins_with("--players="):
			PlayerFile.dir = a.trim_prefix("--players=")
		elif a == "--no-splash":
			with_splash = false
		elif a == "--no-entrance":
			with_entrance = false
		elif a == "--overhead":
			_overhead = true
	if _autoplay or _shots != "":
		with_entrance = false
	if _autoplay and settings == GameSettings.PATH:
		settings = ""
	if _autoplay and remembered == Tuning.PATH:
		remembered = ""
	GameSettings.path = settings
	GameSettings.load_saved()
	GameSettings.apply(get_viewport())
	Tuning.path = remembered
	Tuning.load_saved()
	if _autoplay and start_mode == "":
		start_mode = "practice"
	if start_mode == "franchise":
		show_franchise()
	elif start_mode == "online":
		show_online()
	elif start_mode == "trainer":
		if _drill == "" and not _autoplay:
			show_trainer()
		else:
			start_drill(_drill, DrillCatalog.side_index(_drill, _side), _level)
	elif start_mode != "":
		start({"mode": start_mode, "devices": devices, "team": human_team, "quarter": quarter_len, "side": _side})
	elif with_splash:
		_show_splash()
	else:
		show_menu()


## Remembers what the person used last in the menus, so that a drill's
## explanation names the buttons of that device from the start.
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and InputSetup.hears(e):
		_pad = e.device
	elif e is InputEventKey:
		_pad = -1
	PromptBar.device = _pad


## The splash screen, and the menu when it is over. The menus are made first, so
## that nothing has to be loaded while the fanfare plays.
func _show_splash() -> void:
	_build_menus()
	_menu_layer.visible = false
	var layer := CanvasLayer.new()
	layer.name = "Splash"
	layer.layer = 10
	add_child(layer)
	splash = SplashScreen.new()
	layer.add_child(splash)
	splash.build()
	splash.pressed.connect(_input)
	splash.finished.connect(show_menu)
	splash.tree_exited.connect(layer.queue_free)


func _build_menus() -> void:
	if _menu_layer != null:
		return
	_menu_layer = CanvasLayer.new()
	_menu_layer.name = "Menu"
	add_child(_menu_layer)
	music = MenuMusic.new(_menu_layer)
	add_child(music)
	menu = MainMenu.new()
	_menu_layer.add_child(menu)
	menu.build()
	menu.start_requested.connect(start)
	menu.franchise_requested.connect(show_franchise)
	franchise = FranchiseScreen.new()
	franchise.dir = franchise_dir
	franchise.visible = false
	_menu_layer.add_child(franchise)
	franchise.build()
	franchise.play_requested.connect(start)
	franchise.exit_requested.connect(show_menu)
	menu.trainer_requested.connect(show_trainer)
	trainer = TrainerScreen.new()
	trainer.records = _records()
	trainer.visible = false
	_menu_layer.add_child(trainer)
	trainer.build()
	trainer.play_requested.connect(start_drill)
	trainer.exit_requested.connect(show_menu)
	menu.online_requested.connect(show_online)
	online = OnlineScreen.new()
	online.path = online_path
	online.visible = false
	_menu_layer.add_child(online)
	online.build()
	if server != "":
		online.address = NetClient.tidy_url(server)
	online.play_requested.connect(start)
	online.exit_requested.connect(show_menu)
	menu.sliders_requested.connect(show_sliders)
	sliders = SlidersScreen.new()
	sliders.visible = false
	_menu_layer.add_child(sliders)
	sliders.build()
	sliders.exit_requested.connect(func() -> void:
		show_menu()
		menu.show_page(MainMenu.Page.CREATION))
	menu.playbook_requested.connect(show_playbook)
	playbook = PlaybookScreen.new()
	playbook.visible = false
	_menu_layer.add_child(playbook)
	playbook.build()
	playbook.exit_requested.connect(func() -> void:
		show_menu()
		menu.show_page(MainMenu.Page.CREATION))
	menu.players_requested.connect(show_players)
	franchise.edit_requested.connect(edit_player)
	creator = PlayerCreator.new()
	creator.visible = false
	_menu_layer.add_child(creator)
	creator.build()
	creator.kept.connect(func(p: PlayerData) -> void:
		show_franchise()
		franchise.player_changed(p))
	creator.exit_requested.connect(func() -> void:
		if creator.for_franchise:
			show_franchise()
			return
		show_menu()
		menu.show_page(MainMenu.Page.CREATION))


func show_menu() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	franchise.visible = false
	trainer.visible = false
	online.visible = false
	sliders.visible = false
	playbook.visible = false
	creator.visible = false
	menu.visible = true
	menu.book_path = book_path
	menu.show_page(MainMenu.Page.MODES)


## The franchise screen, where it was left.
func show_franchise() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	menu.visible = false
	trainer.visible = false
	online.visible = false
	sliders.visible = false
	playbook.visible = false
	creator.visible = false
	franchise.visible = true
	Tuning.refresh()             # it plays out the other games by them
	if franchise.page != null:
		franchise.page.focus()


## The skills trainer's list of drills, on the one that was played last.
func show_trainer() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	menu.visible = false
	franchise.visible = false
	online.visible = false
	sliders.visible = false
	playbook.visible = false
	creator.visible = false
	trainer.visible = true
	trainer.show_list()


## The online page. Coming here from an online game ends that game.
func show_online() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	menu.visible = false
	franchise.visible = false
	trainer.visible = false
	sliders.visible = false
	playbook.visible = false
	creator.visible = false
	online.visible = true
	online.book_path = book_path
	online.enter()


## The player creator, from the creation center.
func show_players() -> void:
	_show_creator()
	creator.open()


## The same screen, on one of a franchise's players.
func edit_player(p: PlayerData, team: TeamData, taken: Array) -> void:
	_show_creator()
	creator.edit(p, team, taken)


func _show_creator() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	for other: Control in [menu, franchise, trainer, online, sliders, playbook]:
		other.visible = false
	creator.visible = true


## The custom sliders, from the creation center.
func show_sliders() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	menu.visible = false
	franchise.visible = false
	trainer.visible = false
	online.visible = false
	creator.visible = false
	playbook.visible = false
	sliders.visible = true
	sliders.enter()


## The playbook, from the creation center.
func show_playbook() -> void:
	get_tree().paused = false
	_clear_world()
	_build_menus()
	_menu_layer.visible = true
	for other: Control in [menu, franchise, trainer, online, sliders, creator]:
		other.visible = false
	playbook.book_path = book_path
	playbook.visible = true
	playbook.enter()


func _records() -> TrainerRecords:
	if _bests == null:
		_bests = TrainerRecords.new(trainer_path)
		_bests.load_file()
	return _bests


## Puts one drill on the field. It is a match of its own kind (DrillMatch):
## none of what a game or a franchise keeps is touched.
func start_drill(id: String, variant: int = 0, level: int = 0, sizes: Array = []) -> void:
	get_tree().paused = false
	_clear_world()
	Tuning.refresh()
	if _menu_layer != null:
		_menu_layer.visible = false
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	var g := DrillMatch.new()
	g.name = "Match"
	g.drill = DrillCatalog.make(id, variant, level, sizes)
	if _seed >= 0:
		g.rng.seed = _seed
	else:
		g.rng.randomize()
	g.teams = DrillMatch.squads()
	if _autoplay:
		var bot := DrillBot.new()
		bot.rng.seed = g.rng.randi()
		g.you = bot
	else:
		var person := HumanInput.new()
		person.using_gamepad = _pad >= 0
		person.last_pad = maxi(_pad, 0)
		g.you = person
	game = g
	field = Field.new()
	field.name = "Field"
	_world.add_child(field)
	field.build(g.teams[0], g.teams[1])
	_world.add_child(g)
	field.game = g
	field.set_flipped(false)
	var props := DrillProps.new()
	props.name = "Props"
	props.game = g
	_world.add_child(props)
	var art := DrillArt.new()
	art.name = "Art"
	art.game = g
	_world.add_child(art)
	camera = DrillCamera.new()
	camera.name = "Camera"
	camera.game = g
	_world.add_child(camera)
	drill_hud = DrillHud.new()
	drill_hud.name = "DrillHud"
	drill_hud.game = g
	drill_hud.camera = camera
	drill_hud.records = _records()
	drill_hud.keep_bests = not _autoplay
	_world.add_child(drill_hud)
	drill_hud.list_requested.connect(show_trainer, CONNECT_DEFERRED)
	drill_hud.menu_requested.connect(show_menu, CONNECT_DEFERRED)
	drill_hud.level_requested.connect(func(to: int) -> void:
		if trainer != null:
			trainer.level = to
		start_drill(id, variant, to, sizes), CONNECT_DEFERRED)
	if _shots != "":
		var st := ShotTaker.new()
		st.game = g
		st.dir = _shots
		_world.add_child(st)


## The person's team runs in. Not before the rest of the world is there: the HUD
## adds a part of itself to it late.
func _run_in(whose: int, session: NetSession) -> void:
	if game == null:
		return
	var hold: Array[Node] = []
	for n: Node in _world.get_children():
		if n != field and n != camera and n != sound and n != session and not n is NetNotice:
			hold.append(n)
	entrance = TeamEntrance.new()
	entrance.build(game.teams[whose], whose == 1, sound, hold, session)
	field.furnish(entrance)
	entrance.finished.connect(func() -> void:
		entrance = null
		camera.current = true
		camera.cut())


## Which team the person at this machine has: player one's when there are two.
func _own_team(config: Dictionary, session: NetSession) -> int:
	return clampi(int(config.get("team", 0)), 0, 1) if session == null else maxi(game.controllers.find(session.mine), 0)


## A franchise game has been played to the end: hand the score back.
func _franchise_game_over() -> void:
	var r := game.rules
	var home := r.score[0]
	var away := r.score[1]
	var ot := r.quarter >= GameState.OVERTIME
	show_franchise()
	franchise.game_finished(home, away, ot)


## The person left a franchise game from the pause menu: it stays unplayed,
## unless the final whistle had already gone.
func _franchise_game_left() -> void:
	if game != null and game.state == FootballMatch.State.GAME_OVER:
		_franchise_game_over()
		return
	show_franchise()
	franchise.game_abandoned()


func _clear_world() -> void:
	Tuning.resume()
	if _world != null:
		remove_child(_world)
		_world.queue_free()
	_world = null
	game = null
	field = null
	camera = null
	hud = null
	drill_hud = null
	sound = null
	entrance = null


func _bot(seed_from: RandomNumberGenerator) -> BotInput:
	var bot := BotInput.new()
	bot.rng.seed = seed_from.randi()
	bot.think = 1.6
	return bot


func _person(slot: int, device: int, two: bool) -> HumanInput:
	var h := HumanInput.new()
	if two:
		h.prefix = InputSetup.bind_player(slot, device)
		h.device = device
		h.label = "P%d" % slot
		if slot == 2:
			h.tint = P2_TINT
	return h


## Builds a game from a menu choice: {"mode", "devices", "team", "quarter"}.
## Practice is one "side" of the ball, "offense" or "defense", and the computer
## has the other.
## A franchise game also brings its own "teams" (home first) and says whether
## there is "overtime", whether the game "must_have_winner" and which "sides"
## of the ball the person plays (see Franchise.SIDES). An online game brings the
## "session" it is played through, and what the two machines have "agreed" on.
func start(config: Dictionary) -> void:
	_clear_world()
	if _menu_layer != null:
		_menu_layer.visible = false
	var mode: String = config.get("mode", "practice")
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)

	var session: NetSession = config.get("session")
	if session != null:
		Tuning.suspend()         # both sides have to play by the same numbers
		session.pad = _person(1, InputSetup.DEV_ANY, false)
		session.pad.using_gamepad = _pad >= 0
		session.pad.last_pad = maxi(_pad, 0)
		session.add_child(session.pad)
		game = session.make_match(config["agreed"])
	else:
		Tuning.refresh()
		game = FootballMatch.new()
		game.name = "Match"
		if _seed >= 0:
			game.rng.seed = _seed
		else:
			game.rng.randomize()
	var league_game := mode == "franchise"
	if league_game:
		game.teams.assign(config["teams"])
		game.replay = false
	elif session == null:
		game.teams = Teams.both(game.rng)
		if not _autoplay:            # a run by itself uses nothing of the player's own
			PlayerFile.join(game.teams)
	if session != null:
		pass                     # it is all set up
	elif mode == "practice":
		if String(config.get("side", "")) == "defense" and not _autoplay:
			game.input = _bot(game.rng)
			game.def_input = HumanInput.new()
		else:
			game.input = _bot(game.rng) if _autoplay else HumanInput.new()
	else:
		game.rules = GameState.new(float(config.get("quarter", 300.0)), game.rng.randi() % 2)
		game.rules.overtime = bool(config.get("overtime", true))
		game.rules.must_have_winner = bool(config.get("must_have_winner", false))
		var mine := clampi(int(config.get("team", 0)), 0, 1)
		var devs: Array = config.get("devices", [])
		if _autoplay:
			pass
		elif mode == "2p" and devs.size() >= 2:
			game.controllers[mine] = _person(1, devs[0], true)
			game.controllers[1 - mine] = _person(2, devs[1], true)
		else:
			# In a franchise a person may play one side of the ball only.
			var me := _person(1, InputSetup.DEV_ANY, false)
			match String(config.get("sides", "both")):
				"offense":
					game.controllers[mine] = me
					game.def_controllers[mine] = _bot(game.rng)
				"defense":
					game.def_controllers[mine] = me
				_:
					game.controllers[mine] = me
		# The computer takes any side nobody is playing.
		for i in 2:
			if game.controllers[i] == null:
				game.controllers[i] = _bot(game.rng)

	field = Field.new()
	field.name = "Field"
	_world.add_child(field)
	field.build(game.teams[0], game.teams[1])

	_world.add_child(game)
	var book := session.mine.book if session != null else CustomPlaybook.new(book_path)
	if session == null:
		book.load_file()
	for problem: String in book.problems:
		push_warning(problem)
	var g := game
	# In practice on defense the computer has the ball, and calls what it
	# calls in a game: the player's plays are not its to run.
	var cpu_ball := mode == "practice" and game.def_input != null and not _autoplay
	var use_book := func() -> void:
		g.plays.assign(g.cpu_plays if cpu_ball else book.offered(OffensePlaybook.with_saved(book.play_data())))
		var notes: Array[String] = []
		g.user_def_plays.assign(book.offered(DefensePlaybook.with_saved(book.def_play_data(notes))))
		g.def_packages = book.packages()
		for note: String in notes:
			push_warning(note)
	use_book.call()
	book.changed.connect(use_book)
	field.game = game

	camera = GameCamera.new()
	camera.name = "Camera"
	camera.game = game
	camera.overhead = _overhead
	_world.add_child(camera)

	# The offense always faces the same way; when the ball changes hands the
	# stadium turns round and the camera cuts to the new line of scrimmage.
	var f := field
	var cam := camera
	field.set_flipped(game.flipped())
	game.possession_changed.connect(func() -> void:
		f.set_flipped(g.flipped())
		cam.cut())

	hud = Hud.new()
	hud.name = "Hud"
	hud.game = game
	hud.camera = camera
	hud.book = book
	hud.online = session
	_world.add_child(hud)
	if session != null:
		_world.add_child(session)
		hud.menu_requested.connect(show_online, CONNECT_DEFERRED)
		var notice := NetNotice.new()
		notice.session = session
		notice.client = online.client
		_world.add_child(notice)
		notice.done.connect(show_online, CONNECT_DEFERRED)
	elif league_game:
		hud.menu_requested.connect(_franchise_game_left, CONNECT_DEFERRED)
		game.finished.connect(_franchise_game_over, CONNECT_DEFERRED)
	else:
		hud.menu_requested.connect(show_menu, CONNECT_DEFERRED)

	sound = StadiumSound.new()
	sound.build(game, field)
	_world.add_child(sound)
	if with_entrance and game.rules != null:
		var whose := _own_team(config, session)
		_run_in.call_deferred(whose, session)

	if _shots != "":
		var st := ShotTaker.new()
		st.game = game
		st.dir = _shots
		st.quit_after = maxi(_quit_after, 1)
		_world.add_child(st)
