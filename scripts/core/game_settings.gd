class_name GameSettings
extends RefCounted
## How the game is shown on this computer: the window, how smooth the edges
## are, how far back the camera stands, and whether a face scan talks. Kept
## between sessions.

const PATH := "user://settings.cfg"
const EDGES := [["Off", Viewport.MSAA_DISABLED], ["2x", Viewport.MSAA_2X], ["4x", Viewport.MSAA_4X], ["8x", Viewport.MSAA_8X]]
const CAMERAS := [["Close", 0.8], ["Standard", 1.0], ["Far", 1.25]]

static var path := PATH          # "" = never read or written
static var fullscreen := false
static var vsync := true
static var edges := 2
static var camera := 1
static var scan_voice := true    # says out loud what to do in a face scan


## How many times its usual distance the camera is from the play.
static func reach() -> float:
	return CAMERAS[camera][1]


static func load_saved() -> void:
	var f := ConfigFile.new()
	if path == "" or f.load(path) != OK:
		return
	fullscreen = bool(f.get_value("display", "fullscreen", fullscreen))
	vsync = bool(f.get_value("display", "vsync", vsync))
	edges = clampi(int(f.get_value("display", "edges", edges)), 0, EDGES.size() - 1)
	camera = clampi(int(f.get_value("game", "camera", camera)), 0, CAMERAS.size() - 1)
	scan_voice = bool(f.get_value("game", "scan_voice", scan_voice))


static func save() -> void:
	if path == "":
		return
	var f := ConfigFile.new()
	f.set_value("display", "fullscreen", fullscreen)
	f.set_value("display", "vsync", vsync)
	f.set_value("display", "edges", edges)
	f.set_value("game", "camera", camera)
	f.set_value("game", "scan_voice", scan_voice)
	f.save(path)


## Puts the settings to work. The window is only touched when it is not already
## as it should be.
static func apply(root: Viewport) -> void:
	root.msaa_3d = EDGES[edges][1]
	if DisplayServer.get_name() == "headless":
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
