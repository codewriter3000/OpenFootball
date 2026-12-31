class_name MenuMusic
extends AudioStreamPlayer
## The song in the menus. It plays for as long as the menus are showing, goes
## on from one of their screens to the next, and fades away when a game or a
## drill takes the field. The next time the menus are back, it starts over.

const SONG := "res://sfx/Max Surla_Media Right Productions - Black and White.mp3"
const LEVEL := 0.4                     # as recorded it is as loud as the fanfare
const FADE_IN := 2.0                   # seconds
const FADE_OUT := 0.8

var menus: CanvasLayer                 # what it plays for


func _init(layer: CanvasLayer) -> void:
	name = "MenuMusic"
	menus = layer
	process_mode = Node.PROCESS_MODE_ALWAYS     # fades out under a paused game too
	var song: AudioStreamMP3 = load(SONG)
	song.loop = true
	stream = song
	volume_linear = 0.0


func _process(delta: float) -> void:
	if menus.visible:
		if not playing:
			play()
		volume_linear = move_toward(volume_linear, LEVEL, LEVEL * delta / FADE_IN)
	elif playing:
		volume_linear = move_toward(volume_linear, 0.0, LEVEL * delta / FADE_OUT)
		if volume_linear <= 0.0:
			stop()
