class_name ShotTaker
extends Node
## Saves screenshots of key moments so the game's look can be reviewed without
## playing it. Enabled with `--shots=DIR` (usually alongside `--autoplay`).

var game: FootballMatch
var dir := ""
var quit_after := 1
var max_shots := 60

var _count := 0
var _queue: Array = []      # [seconds from now, label]
var _busy := false
var _drives_seen := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.state_changed.connect(_on_state)
	# A full game has no drive summary: count changes of possession instead.
	if game.rules != null:
		game.possession_changed.connect(func() -> void:
			_drives_seen += 1
			if _drives_seen > quit_after:
				_queue.append([1.5, "quit"]))
	_on_state(game.state)


func _on_state(s: int) -> void:
	match s:
		FootballMatch.State.PLAY_CALL:
			_queue.append([1.0, "playcall"])
		FootballMatch.State.PRE_SNAP:
			_queue.append([0.9, "presnap"])
		FootballMatch.State.LIVE:
			for t: float in [0.7, 1.5, 2.3, 3.3]:
				_queue.append([t, "live"])
		FootballMatch.State.POST_PLAY:
			_queue.append([0.35, "whistle"])
		FootballMatch.State.BREAK:
			_queue.append([0.5, "break"])
		FootballMatch.State.GAME_OVER:
			_queue.append([0.7, "final"])
			_queue.append([1.2, "quit"])
		FootballMatch.State.DRIVE_OVER:
			_drives_seen += 1
			_queue.append([0.7, "summary"])
			if _drives_seen >= quit_after:
				_queue.append([1.0, "quit"])


func _process(dt: float) -> void:
	var i := 0
	while i < _queue.size():
		_queue[i][0] -= dt
		if _queue[i][0] <= 0.0:
			var label: String = _queue[i][1]
			_queue.remove_at(i)
			if label == "quit":
				get_tree().quit()
				return
			# Live shots only make sense while the play is still running.
			if label == "live" and game.state != FootballMatch.State.LIVE:
				continue
			_shoot(label)
		else:
			i += 1


func _shoot(label: String) -> void:
	if _busy or _count >= max_shots:
		return
	_busy = true
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_count += 1
	img.save_png("%s/%03d_%s.png" % [dir, _count, label])
	_busy = false
