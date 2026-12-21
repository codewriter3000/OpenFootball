extends Node3D
## Entry point. Shows the start menu, then builds the field, the match, the
## camera and the HUD for whichever way of playing was chosen.
##
## Options after `--` on the command line:
##   --mode=M          skip the menu: practice, 1p or 2p
##   --quarter=N       quarter length in seconds (full games)
##   --team=N          which team player one takes: 0 or 1
##   --autoplay        the bot plays every side (a self-running demo)
##   --seed=N          fixed random seed
##   --shots=DIR       save screenshots of key moments into DIR
##   --quit-after=N    quit after N drives (used with --shots)
##   --playbook=PATH   use this file for custom plays instead of the saved one
##   --overhead        debug camera looking straight down

const P2_TINT := Color(0.3, 0.85, 1.0)

var game: FootballMatch
var field: Field
var camera: GameCamera
var hud: Hud
var menu: MainMenu
var book_path := CustomPlaybook.DEFAULT_PATH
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


func _ready() -> void:
	InputSetup.ensure()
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
		elif a.begins_with("--mode="):
			start_mode = a.trim_prefix("--mode=")
		elif a.begins_with("--quarter="):
			quarter_len = float(a.trim_prefix("--quarter="))
		elif a.begins_with("--team="):
			human_team = clampi(int(a.trim_prefix("--team=")), 0, 1)
		elif a == "--overhead":
			_overhead = true
	if _autoplay and start_mode == "":
		start_mode = "practice"
	if start_mode != "":
		start({"mode": start_mode, "devices": devices, "team": human_team, "quarter": quarter_len})
	else:
		show_menu()


func show_menu() -> void:
	get_tree().paused = false
	_clear_world()
	if _menu_layer == null:
		_menu_layer = CanvasLayer.new()
		_menu_layer.name = "Menu"
		add_child(_menu_layer)
		menu = MainMenu.new()
		_menu_layer.add_child(menu)
		menu.build()
		menu.start_requested.connect(start)
	_menu_layer.visible = true
	menu.show_page(MainMenu.Page.MODES)


func _clear_world() -> void:
	if _world != null:
		remove_child(_world)
		_world.queue_free()
	_world = null
	game = null
	field = null
	camera = null
	hud = null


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
func start(config: Dictionary) -> void:
	_clear_world()
	if _menu_layer != null:
		_menu_layer.visible = false
	var mode: String = config.get("mode", "practice")
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)

	game = FootballMatch.new()
	game.name = "Match"
	if _seed >= 0:
		game.rng.seed = _seed
	else:
		game.rng.randomize()
	game.teams = Teams.both(game.rng)
	if mode == "practice":
		game.input = _bot(game.rng) if _autoplay else HumanInput.new()
	else:
		game.rules = GameState.new(float(config.get("quarter", 300.0)), game.rng.randi() % 2)
		var mine := clampi(int(config.get("team", 0)), 0, 1)
		var devs: Array = config.get("devices", [])
		if _autoplay:
			pass
		elif mode == "2p" and devs.size() >= 2:
			game.controllers[mine] = _person(1, devs[0], true)
			game.controllers[1 - mine] = _person(2, devs[1], true)
		else:
			game.controllers[mine] = _person(1, InputSetup.DEV_ANY, false)
		# The computer takes any side nobody is playing.
		for i in 2:
			if game.controllers[i] == null:
				game.controllers[i] = _bot(game.rng)

	field = Field.new()
	field.name = "Field"
	_world.add_child(field)
	field.build(game.teams[0], game.teams[1])

	_world.add_child(game)
	var book := CustomPlaybook.new(book_path)
	book.load_file()
	for problem: String in book.problems:
		push_warning(problem)
	var g := game
	var use_book := func() -> void:
		g.plays = OffensePlaybook.for_people() + book.play_data()
		g.user_def_plays = DefensePlaybook.for_people() + book.def_play_data()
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
	_world.add_child(hud)
	hud.menu_requested.connect(show_menu, CONNECT_DEFERRED)

	if _shots != "":
		var st := ShotTaker.new()
		st.game = game
		st.dir = _shots
		st.quit_after = maxi(_quit_after, 1)
		_world.add_child(st)
