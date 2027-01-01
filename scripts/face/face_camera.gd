class_name FaceCamera
extends Node
## A camera to scan a face with. It is only on between start() and off(), and
## nothing it sees is kept.
##
## Godot can open a camera on Linux and macOS, not on Windows.

## About how big a picture to ask the camera for.
const WANTED := Vector2i(1280, 720)
## A usual camera's lens, as a share of how wide its picture is.
const LENS := 0.75
## How many frames to give the computer to say what cameras it has.
const LISTEN := 40

## What it sees, to be shown while it is on.
var texture: Texture2D
## How long it has been since the last picture, in seconds.
var quiet := 0.0

var _feed: CameraFeed
var _fresh := false
var _port: SubViewport


func _process(dt: float) -> void:
	if _feed != null:
		quiet += dt


func _exit_tree() -> void:
	off()


## The names of the cameras there are.
func find() -> PackedStringArray:
	CameraServer.monitoring_feeds = true
	var names := PackedStringArray()
	for i in LISTEN:
		await get_tree().process_frame
		if not is_inside_tree():
			return names
		if CameraServer.get_feed_count() > 0 and i > 5:
			break
	for feed in CameraServer.feeds():
		names.append(feed.get_name())
	return names


## Turns one of them on. False when it is not there or will not start.
func start(which: int) -> bool:
	_stop()
	var all := CameraServer.feeds()
	if which < 0 or which >= all.size():
		return false
	var feed: CameraFeed = all[which]
	var kind := best_of(feed.get_formats())
	if kind >= 0:
		feed.set_format(kind, {})
	feed.frame_changed.connect(_came)
	feed.feed_is_active = true
	if not feed.feed_is_active:
		feed.frame_changed.disconnect(_came)
		return false
	_feed = feed
	quiet = 0.0
	_fresh = false
	texture = _part(CameraServer.FEED_RGBA_IMAGE)
	return true


## True once for every new picture.
func fresh() -> bool:
	var was := _fresh
	_fresh = false
	return was


## What it sees now, or null when it cannot be read.
func frame() -> Image:
	if _feed == null or texture == null:
		return null
	var got := texture.get_image()
	if got == null or got.is_empty() or got.get_width() < 64:
		return null
	got = got.duplicate()
	got.clear_mipmaps()
	got.convert(Image.FORMAT_RGBA8)
	return got


## Turns it off, so the light on it goes out.
func off() -> void:
	_stop()
	if CameraServer.monitoring_feeds:
		CameraServer.monitoring_feeds = false


func _stop() -> void:
	texture = null
	if _port != null:
		_port.queue_free()
		_port = null
	if _feed == null:
		return
	_feed.frame_changed.disconnect(_came)
	_feed.feed_is_active = false
	_feed = null


func _came() -> void:
	quiet = 0.0
	_fresh = true
	# Which way the pictures are packed is only known once one has come.
	if _port == null and _feed.get_datatype() == CameraFeed.FEED_YCBCR_SEP:
		_mix()


func _part(which: CameraServer.FeedImage) -> CameraTexture:
	var t := CameraTexture.new()
	t.camera_feed_id = _feed.get_id()
	t.which_feed = which
	return t


## Some cameras hand over brightness and colour as two pictures. These are put
## back together by drawing them.
func _mix() -> void:
	var light := _part(CameraServer.FEED_Y_IMAGE)
	var size := Vector2i(light.get_size())
	if size.x < 64:
		return
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;
uniform sampler2D light;
uniform sampler2D tint;
void fragment() {
	float y = texture(light, UV).r;
	vec2 c = texture(tint, UV).rg - 0.5;
	COLOR = vec4(y + 1.402 * c.y, y - 0.344 * c.x - 0.714 * c.y, y + 1.772 * c.x, 1.0);
}"
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("light", light)
	paint.set_shader_parameter("tint", _part(CameraServer.FEED_CBCR_IMAGE))
	_port = SubViewport.new()
	_port.size = size
	_port.disable_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	var sheet := ColorRect.new()
	sheet.size = size
	sheet.material = paint
	_port.add_child(sheet)
	texture = _port.get_texture()


## Which of a camera's formats to use: near the size wanted, fast enough to
## follow a head, and Motion-JPEG before the rest, since most cameras are slow
## with anything else at that size. -1 when there is nothing to choose from.
static func best_of(formats: Array) -> int:
	var best := -1
	var least := INF
	for i in formats.size():
		var f: Dictionary = formats[i]
		var off := absf(float(f.get("width", 0)) - WANTED.x) / WANTED.x + absf(float(f.get("height", 0)) - WANTED.y) / WANTED.y
		var name := str(f.get("format", "")).to_lower()
		if not ("jpeg" in name or "mjpg" in name):
			off += 0.1
		var over := float(f.get("frame_numerator", 0))
		var under := float(f.get("frame_denominator", 0))
		if over > 0.0 and under > 0.0:
			# Said as seconds a frame or as frames a second, depending on the system.
			var rate := maxf(over / under, under / over)
			if rate < 20.0:
				off += 1.0
		if off < least:
			least = off
			best = i
	return best
