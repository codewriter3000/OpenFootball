class_name FaceScan
extends ColorRect
## Makes a man's face from a real one: from a camera while the head turns, or
## from a picture. It lies over the player creator, which is told what came of
## it by `used`.
##
## The pictures are looked at on this computer. They are not sent anywhere and
## not saved, and they are let go of when this closes.

signal used(look: PlayerLook)    # this face is wanted
signal shut                      # it is done with, one way or the other

## What to do for a scan: the words, which way the arrow points on the screen,
## and how far to turn (left is plus) and lift the chin from the first one.
const STEPS := [
	{"says": "Look straight at the camera", "arrow": Vector2.ZERO},
	{"says": "Turn your head to your left", "arrow": Vector2.LEFT, "turn": 1.0},
	{"says": "Turn your head to your right", "arrow": Vector2.RIGHT, "turn": -1.0},
	{"says": "Lift your chin", "arrow": Vector2.UP, "lift": 1.0},
	{"says": "Lower your chin", "arrow": Vector2.DOWN, "lift": -1.0},
]
const TURN := Vector2(20.0, 45.0)
const LIFT := Vector2(11.0, 30.0)
## How far the other way the head may stray meanwhile.
const STRAY := 14.0
## How long it has to be held, and how still, in seconds and degrees.
const HOLD := 0.5
const STILL := 3.0
## How long to wait for a camera that says nothing.
const SILENT := 5.0
## How tall a face has to be, as a share of the picture.
const NEAR := 0.28
const TOO_NEAR := 0.88
## How long advice stays up before other advice takes its place, in milliseconds.
const READ := 700
const HOLD_STILL := "Hold still..."
const DARK := 0.13
const JAW_OPEN := 0.25
const SMILE := 0.4

## Pictures are made no bigger than this, and the part with the face in it no
## bigger than that.
const LONGEST := 2400
const CROP := 1024
const HEAVIEST := 80000000
## What to warn about in a picture.
const SMALL := 110.0
const TURNED := 20.0
const BLURRED := 0.28
const KINDS := ["png", "jpg", "jpeg", "webp"]
const STATES := "Pictures and scans stay on this computer. They are not sent anywhere and not saved."

## The tests put something here that needs no camera and no detector.
static var make_finder := Callable()
static var make_camera := Callable()
static var make_voice := Callable()

var scanning := false
var stage := ""                  # ask, fetch, wait, scan, pick, which, result or trouble
var look: PlayerLook             # what it has come to so far

var _entry: PlayerFile.Entry
var _team: TeamData
var _finder: FaceFinder
var _camera: FaceCamera
var _voice: FaceVoice
var _parts: FaceParts
var _files: FileDialog
var _path := ""                  # a picture that is waiting for the detector
var _run := 0                    # goes up whenever what was going on is called off
var _shutting := false
var _back := Callable()
var _box: VBoxContainer
var _which := 0                  # the camera
var _names := PackedStringArray()

var _step := 0
var _held := 0.0
var _held_since := 0
var _last := Vector2.INF         # turn and lift, the time before
var _base := Vector2.ZERO        # and when looking ahead
var _best: FaceFinder.Seen
var _best_sharp := -1.0
var _best_picture: Image
var _front: Image
var _views: Array[FaceFinder.Seen] = []
var _live: TextureRect
var _guide: Guide
var _says: Label
var _hint: Label
var _told := 0
var _skip: Button
var _speaks: Button

var _shape: FaceShape
var _colours := {}
var _notes: Array[String] = []
var _shown: Image
var _hair := ""
var _beard := ""
var _plain := false              # what cannot be seen goes back to the usual
var _preview: PlayerPreview
var _swing := 0.0
var _swung := 0.0


## True when this computer can make a face from a picture at all.
static func can_read() -> bool:
	return FaceParts.platform() != ""


static func can_scan() -> bool:
	return can_read() and OS.get_name() in ["Linux", "macOS"]


static func is_picture(path: String) -> bool:
	return path.get_extension().to_lower() in KINDS


## Opens it over `entry`, to scan a face or to take one from a picture. The
## picture can be named already.
func begin(entry: PlayerFile.Entry, team: TeamData, scan: bool, path: String = "") -> void:
	_entry = entry
	_team = team
	scanning = scan
	_path = path
	color = Color(Look.NAVY, 0.88)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_bottom = -MenuShell.FOOT
	_voice = make_voice.call() if make_voice.is_valid() else FaceVoice.new()
	_finder = make_finder.call() if make_finder.is_valid() else FaceFinder.new()
	if make_finder.is_valid():
		_ready_to_go()
	elif FaceParts.here():
		_load_up()
	else:
		_ask_to_fetch()


## Stops whatever is going on, turns the camera off and goes away.
func close() -> void:
	if _shutting:
		return
	_shutting = true
	_run += 1
	hide()
	_camera_off()
	if _parts != null:
		_parts.stop()
	_forget()
	shut.emit()
	# The detector is on another thread, and has to come back to something.
	while _finder.busy and is_inside_tree():
		await get_tree().process_frame
	queue_free()


## A picture dropped on the window.
func take_picture(path: String) -> void:
	if stage in ["ask", "fetch"]:
		scanning = false
		_path = path
		if stage == "ask":
			_ask_to_fetch()
		return
	_run += 1
	_camera_off()
	scanning = false
	_read_picture(path)


func _input(e: InputEvent) -> void:
	if _shutting or not is_visible_in_tree() or not InputSetup.hears(e) or (_files != null and _files.visible):
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _back.is_valid():
			_back.call()


func _process(_dt: float) -> void:
	if _shutting:
		return
	if not is_visible_in_tree():
		close()
		return
	if stage == "result" and _preview != null:
		# He turns from side to side until somebody takes hold of him.
		if is_equal_approx(_preview.turn, _swung):
			_swing += _dt
			_swung = sin(_swing * 0.9) * 0.65
			_preview.turn = _swung


# -------------------------------------------------- fetching the detector ---

func _ask_to_fetch() -> void:
	_page("ask", "The face detector has to be fetched", 600)
	_words("The game finds faces with MediaPipe, a free program made by Google, and GDMP, which lets the game use it. They are not part of the game, so they have to be fetched once: %d MB, from github.com and storage.googleapis.com. After that no internet is needed." % FaceParts.megabytes())
	_words(STATES)
	_answers([["Fetch it", _fetch], ["Cancel", close]], 0)


func _fetch() -> void:
	_page("fetch", "Fetching the face detector", 600)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 26
	bar.max_value = 1.0
	bar.step = 0.001
	_box.add_child(bar)
	var words := _words("Starting...")
	_answers([["Cancel", close]], 0)
	_run += 1
	var run := _run
	_parts = FaceParts.new()
	add_child(_parts)
	_parts.progressed.connect(func(share: float, says: String) -> void:
		if run == _run:
			bar.value = share
			words.text = says)
	var why := await _parts.fetch()
	_parts.queue_free()
	_parts = null
	if run != _run:
		return
	if why != "":
		_trouble("The detector could not be fetched", why, [["Try again", _fetch], ["Cancel", close]])
		return
	_load_up()


func _load_up() -> void:
	_page("wait", "Starting the face detector", 480)
	_answers([["Cancel", close]], 0)
	_run += 1
	var run := _run
	# Let that be drawn first: this holds the game up for a moment.
	for i in 2:
		await get_tree().process_frame
	if run != _run:
		return
	var why := FaceParts.load_up()
	if why == "":
		_ready_to_go()
	elif FaceParts.here():
		_trouble("The face detector will not start", why, [["Close", close]])
	else:
		_trouble("The face detector will not start", why, [["Fetch it again", _fetch], ["Cancel", close]])


func _ready_to_go() -> void:
	if scanning:
		_scan()
	elif _path != "":
		_read_picture(_path)
	else:
		_ask_for_picture()


# --------------------------------------------------------------- the scan ---

func _scan() -> void:
	scanning = true
	_run += 1
	var run := _run
	_page("wait", "Looking for a camera", 480)
	_answers([["Cancel", close]], 0)
	_camera_off()
	FaceVoice.wake()
	_camera = make_camera.call() if make_camera.is_valid() else FaceCamera.new()
	add_child(_camera)
	_names = await _camera.find()
	if run != _run:
		return
	if _names.is_empty():
		_no_camera("No camera was found", "Plug one in and try again, or make the face from a picture. If there is a camera, the computer may not be letting the game use it: look in its privacy settings.")
		return
	while true:
		await get_tree().create_timer(0.1).timeout
		if run != _run:
			return
		if not _voice.waking():
			break
	_which = posmod(_which, _names.size())
	if not _camera.start(_which):
		_no_camera("The camera would not start", "\"%s\" may be in use by another program." % _names[_which])
		return
	_scan_page()
	_step = 0
	_views.clear()
	_front = null
	_next_step()
	while run == _run and _step < STEPS.size():
		await get_tree().process_frame
		if run != _run:
			return
		if _camera.quiet > SILENT:
			_no_camera("The camera has stopped", "Nothing has come from \"%s\" for a while. It may have been unplugged, or another program may be using it." % _names[_which])
			return
		if not _camera.fresh():
			continue
		_live.texture = _camera.texture
		var picture := _camera.frame()
		if picture == null:
			continue
		var sight := await _look(picture)
		if run != _run:
			return
		_judge(picture, sight)
	if run == _run:
		_put_together()


func _no_camera(head: String, says: String) -> void:
	_run += 1
	_camera_off()
	_trouble(head, says, [["Try again", _scan], ["Use a picture", _ask_for_picture], ["Cancel", close]])


func _scan_page() -> void:
	_page("scan", "Scan a face", 760)
	_says = Look.label("", 22, Look.WHITE, Look.heavy)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_says)
	_live = TextureRect.new()
	_live.custom_minimum_size = Vector2(712, 400)
	_live.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_live.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_live.flip_h = true
	_box.add_child(_live)
	_guide = Guide.new()
	_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.add_child(_guide)
	_hint = Look.label("", 17, Look.SOFT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_hint)
	var all := [["Skip this one", _skip_step], ["Start again", _scan]]
	if _names.size() > 1:
		all.append(["Other camera", func() -> void:
			_which += 1
			_scan()])
	var speaks := _voice.here()
	if speaks:
		all.append([_voice_is(), _switch_voice])
	all.append(["Cancel", close])
	var row := _answers(all, 1)
	_skip = row.get_child(0) as Button
	if speaks:
		_speaks = row.get_child(-2) as Button
		_speaks.tooltip_text = "Says the instructions out loud"


func _voice_is() -> String:
	return "Voice: %s" % ("on" if GameSettings.scan_voice else "off")


func _switch_voice() -> void:
	GameSettings.scan_voice = not GameSettings.scan_voice
	GameSettings.save()
	_speaks.text = _voice_is()
	_voice.hush()
	if GameSettings.scan_voice and _step < STEPS.size():
		_voice.ask(STEPS[_step].says, Time.get_ticks_msec())


func _next_step() -> void:
	_held = 0.0
	_last = Vector2.INF
	_best = null
	_best_picture = null
	_best_sharp = -1.0
	if _step >= STEPS.size():
		return
	_says.text = STEPS[_step].says
	_guide.arrow = STEPS[_step].arrow
	_guide.step = _step
	_hint.text = ""
	_guide.share = 0.0
	_guide.queue_redraw()
	_skip.disabled = _step == 0
	if GameSettings.scan_voice:
		_voice.ask(STEPS[_step].says, Time.get_ticks_msec())


func _skip_step() -> void:
	if stage == "scan" and _step > 0:
		_step += 1
		_next_step()


## Whether this picture will do for the step it is on. Once a few in a row have,
## the sharpest of them is kept.
func _judge(picture: Image, sight: FaceFinder.Sight) -> void:
	var why := _wrong_with(picture, sight)
	var now := Time.get_ticks_msec()
	_tell(why, now)
	if GameSettings.scan_voice:
		_voice.hear(why if why != "" else HOLD_STILL, _distance(picture, sight), now)
	if why != "":
		_held = 0.0
		_last = Vector2.INF
		_best = null
		_best_picture = null
		_best_sharp = -1.0
	else:
		var seen := sight.faces[0]
		var held := Vector2(seen.turn, seen.lift)
		if _last == Vector2.INF or held.distance_to(_last) > STILL:
			_held = 0.0
		else:
			_held += (now - _held_since) / 1000.0
		_last = held
		var sharp := sharpness(picture, seen)
		if sharp > _best_sharp:
			_best_sharp = sharp
			_best = seen
			_best_picture = picture if _step == 0 else null
	_held_since = now
	_guide.share = clampf(_held / HOLD, 0.0, 1.0)
	_guide.good = why == ""
	_guide.queue_redraw()
	if _held < HOLD:
		return
	if _step == 0:
		_front = _best_picture
		_base = Vector2(_best.turn, _best.lift)
	_views.append(_best)
	_step += 1
	_next_step()


## Puts the advice up, and leaves it there long enough to be read when somebody
## is on the edge of two of them.
func _tell(why: String, now: int) -> void:
	var says := why if why != "" else HOLD_STILL
	if says == _hint.text or (_hint.text != "" and why != "" and now - _told < READ):
		return
	_told = now
	_hint.text = says
	_hint.add_theme_color_override("font_color", Look.SOFT if why != "" else Look.GOOD)


## What has to change before this picture is any good, or "" when it is.
func _wrong_with(picture: Image, sight: FaceFinder.Sight) -> String:
	if sight == null or sight.faces.is_empty():
		return "No face in view" if _step == 0 else "Lost you: come back a little"
	sight.faces.sort_custom(func(a: FaceFinder.Seen, b: FaceFinder.Seen) -> bool: return a.box().size.y > b.box().size.y)
	var seen := sight.faces[0]
	var box := seen.box()
	if sight.faces.size() > 1 and sight.faces[1].box().size.y > box.size.y * 0.5:
		return "One person at a time, please"
	match _distance(picture, sight):
		FaceVoice.CLOSER:
			return "Move closer"
		FaceVoice.BACK:
			return "Move back a little"
	if not Rect2(Vector2.ZERO, picture.get_size()).grow(4.0).encloses(box):
		return "Move to the middle"
	if _brightness(picture, box) < DARK:
		return "More light on your face, please"
	if seen.mood("jawOpen") > JAW_OPEN or (seen.mood("mouthSmileLeft") + seen.mood("mouthSmileRight")) / 2.0 > SMILE:
		return "Relax your mouth and keep it closed"
	return _wrong_way(seen.turn, seen.lift)


## What the voice has to say about how far away the nearest face is, or "" when
## there is none.
func _distance(picture: Image, sight: FaceFinder.Sight) -> String:
	if sight == null or sight.faces.is_empty():
		return ""
	var tall := 0.0
	for seen in sight.faces:
		tall = maxf(tall, seen.box().size.y / picture.get_height())
	# A face that is tipped or turned looks shorter from the same place.
	if tall < NEAR * (1.0 if _step == 0 else 0.75):
		return FaceVoice.CLOSER
	return FaceVoice.BACK if tall > TOO_NEAR else FaceVoice.GOOD


func _wrong_way(turn: float, lift: float) -> String:
	if _step == 0:
		return "" if absf(turn) < 10.0 and absf(lift) < 15.0 else "Face the camera"
	turn -= _base.x
	lift -= _base.y
	var want: Dictionary = STEPS[_step]
	var far: float
	var stray: float
	var wanted: Vector2
	if want.has("turn"):
		far = turn * want.turn
		stray = lift
		wanted = TURN
	else:
		far = lift * want.lift
		stray = turn
		wanted = LIFT
	if far < wanted.x:
		return want.says if far < wanted.x * 0.4 else "A little further"
	if far > wanted.y:
		return "Not quite so far"
	if absf(stray) > STRAY:
		return "Keep your head level" if want.has("turn") else "Keep facing the camera"
	return ""


func _put_together() -> void:
	_camera_off()
	if GameSettings.scan_voice:
		_voice.speak(FaceVoice.DONE)
	_run += 1
	var run := _run
	_page("wait", "Making the face", 480)
	_answers([["Cancel", close]], 0)
	for i in 2:
		await get_tree().process_frame
	if run != _run:
		return
	_notes.clear()
	_shape = FaceShape.from(_views, FaceCamera.LENS * _front.get_width())
	if not _shape.solid:
		_notes.append("The head was only seen from the front, so how far the nose and chin stand out is a guess.")
	var part := around(_views[0].box(), _front.get_size())
	_shown = _front.get_region(part)
	var sight := await _look(_shown, true)
	if run != _run:
		return
	_front = null
	_colours = {}
	if sight != null and not sight.faces.is_empty() and sight.mask != null:
		_colours = FaceColours.read(_shown, _middle_one(sight.faces), sight.mask)
	_show_result()


# ------------------------------------------------------------ the picture ---

func _ask_for_picture() -> void:
	scanning = false
	_run += 1
	_camera_off()
	_page("pick", "Make a face from a picture", 600)
	_words("Choose a PNG, JPG or WebP picture, or drop one on the window. The best kind has one person looking straight at the camera with a calm face, even light, and nothing over the eyes or forehead.")
	_words(STATES)
	_answers([["Choose a picture", _choose], ["Cancel", close]], 0)


func _choose() -> void:
	if _files != null:
		_files.queue_free()
	_files = FileDialog.new()
	_files.access = FileDialog.ACCESS_FILESYSTEM
	_files.use_native_dialog = true
	_files.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_files.title = "Choose a picture"
	_files.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Pictures"])
	var home := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if home != "" and DirAccess.dir_exists_absolute(home):
		_files.current_dir = home
	add_child(_files)
	_files.file_selected.connect(_read_picture)
	_files.popup_centered(Vector2i(900, 560))


func _read_picture(path: String) -> void:
	_path = ""
	_run += 1
	var run := _run
	_page("wait", "Looking at the picture", 480)
	_answers([["Cancel", close]], 0)
	for i in 2:
		await get_tree().process_frame
	if run != _run:
		return
	var why: Array[String] = [""]
	var picture := open_picture(path, why)
	if picture == null:
		_bad_picture("That picture cannot be used", why[0])
		return
	var found: Array[Rect2] = []
	var upright := await _upright(picture, found, run)
	if run != _run:
		return
	if found.is_empty():
		_bad_picture("No face was found", "Try a picture where the face is bigger, better lit, or turned more towards the camera.")
	elif found.size() == 1:
		_read_face(upright, found[0])
	else:
		_ask_which(upright, found)


func _bad_picture(head: String, says: String) -> void:
	_trouble(head, says, [["Choose another", _ask_for_picture], ["Cancel", close]])


## The picture the right way up, with where the faces in it are put in `found`.
## Some are on their side with nothing to say so, so it is tried every way round.
func _upright(picture: Image, found: Array[Rect2], run: int) -> Image:
	for quarter in 4:
		var way := turned(picture, quarter)
		var sight := await _look(way)
		if run != _run:
			return null
		if sight == null or sight.faces.is_empty():
			continue
		var roll := sight.faces[0].roll
		if absf(roll) > 45.0:
			# Found, but lying down. A roll to the left is put right by turning it
			# to the right, which is what turned() does.
			way = turned(way, posmod(roundi(roll / 90.0), 4))
			sight = await _look(way)
			if run != _run:
				return null
			if sight == null or sight.faces.is_empty():
				continue
		for seen in sight.faces:
			found.append(seen.box())
		return way
	# The detector misses faces that are small in the picture, so look closer.
	for across: int in [2, 3, 5]:
		var size := Vector2i(Vector2(picture.get_size()) / (across * 0.65))
		var gap: Vector2i = (picture.get_size() - size) / (across - 1)
		for y in across:
			for x in across:
				var from := Vector2i(gap.x * x, gap.y * y)
				var sight := await _look(picture.get_region(Rect2i(from, size)))
				if run != _run:
					return null
				if sight == null:
					continue
				for seen in sight.faces:
					var box := seen.box()
					box.position += Vector2(from)
					if not found.any(func(b: Rect2) -> bool: return b.has_point(box.get_center()) or box.has_point(b.get_center())):
						found.append(box)
		if not found.is_empty():
			break
	found.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.get_area() > b.get_area())
	if found.size() > 4:
		found.resize(4)
	found.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	return picture


func _ask_which(picture: Image, found: Array[Rect2]) -> void:
	_page("which", "Whose face?", 480)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	for box in found:
		var small := picture.get_region(around(box, picture.get_size()))
		small.resize(180, maxi(180 * small.get_height() / small.get_width(), 1))
		var b := Button.new()
		b.icon = ImageTexture.create_from_image(small)
		b.pressed.connect(_read_face.bind(picture, box))
		row.add_child(b)
	_answers([["Choose another picture", _ask_for_picture], ["Cancel", close]], -1)
	MenuShell.focus_soon(row.get_child(0) as Control)


func _read_face(picture: Image, box: Rect2) -> void:
	_run += 1
	var run := _run
	_page("wait", "Making the face", 480)
	_answers([["Cancel", close]], 0)
	_shown = picture.get_region(around(box, picture.get_size()))
	var big := maxi(_shown.get_width(), _shown.get_height())
	if big > CROP:
		_shown.resize(maxi(_shown.get_width() * CROP / big, 1), maxi(_shown.get_height() * CROP / big, 1), Image.INTERPOLATE_LANCZOS)
	var sight := await _look(_shown, true)
	if run != _run:
		return
	if sight == null or sight.faces.is_empty():
		_bad_picture("The face could not be made out", "Try a picture where the face is bigger, better lit, or turned more towards the camera.")
		return
	var seen := _middle_one(sight.faces)
	_notes.clear()
	if absf(seen.turn) > TURNED or absf(seen.lift) > TURNED:
		_notes.append("The face is turned away, so its shape is less sure.")
	if box.size.y < SMALL:
		_notes.append("The face is small in the picture, so its shape and colours are less sure.")
	elif sharpness(_shown, seen) < BLURRED:
		_notes.append("The picture is blurred, so the face is less sure.")
	if seen.mood("jawOpen") > JAW_OPEN or (seen.mood("mouthSmileLeft") + seen.mood("mouthSmileRight")) / 2.0 > SMILE:
		_notes.append("A smile or an open mouth changes the shape of the mouth and cheeks. A calm face works better.")
	var one: Array[FaceFinder.Seen] = [seen]
	_shape = FaceShape.from(one)
	_colours = FaceColours.read(_shown, seen, sight.mask) if sight.mask != null else {}
	_show_result()


## Reads a picture, or says in `why` what is wrong with it. It goes by what is in
## the file, since names are often wrong.
static func open_picture(path: String, why: Array[String]) -> Image:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		why[0] = "The game could not open the file."
		return null
	if f.get_length() > HEAVIEST:
		why[0] = "The file is too big. The most is %d MB." % (HEAVIEST / 1000000)
		return null
	var all := f.get_buffer(f.get_length())
	f.close()
	var picture := Image.new()
	var went := ERR_FILE_UNRECOGNIZED
	if all.size() > 12:
		if all[0] == 0x89 and all.slice(1, 4).get_string_from_ascii() == "PNG":
			went = picture.load_png_from_buffer(all)
		elif all[0] == 0xff and all[1] == 0xd8:
			went = picture.load_jpg_from_buffer(all)
			if went == OK:
				picture = turned(picture, quarters_noted(all))
		elif all.slice(0, 4).get_string_from_ascii() == "RIFF" and all.slice(8, 12).get_string_from_ascii() == "WEBP":
			went = picture.load_webp_from_buffer(all)
	if went != OK or picture.is_empty():
		why[0] = "It has to be a PNG, JPG or WebP picture. Pictures straight from an iPhone are often HEIC, and have to be saved as JPG first." if went == ERR_FILE_UNRECOGNIZED else "The file is damaged."
		return null
	if mini(picture.get_width(), picture.get_height()) < 48:
		why[0] = "The picture is too small to make anything out."
		return null
	picture.convert(Image.FORMAT_RGBA8)
	var big := maxi(picture.get_width(), picture.get_height())
	if big > LONGEST:
		picture.resize(maxi(picture.get_width() * LONGEST / big, 1), maxi(picture.get_height() * LONGEST / big, 1), Image.INTERPOLATE_BILINEAR)
	if picture.detect_alpha() != Image.ALPHA_NONE:
		var sheet := Image.create_empty(picture.get_width(), picture.get_height(), false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.6, 0.6, 0.6))
		sheet.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
		picture = sheet
	return picture


## How many quarters to the right a JPG says it has to be turned. Phones save
## the picture as the camera was held and leave a note, which Godot does not read.
static func quarters_noted(all: PackedByteArray) -> int:
	var at := 2
	while at + 4 < all.size() and all[at] == 0xff and all[at + 1] != 0xda:
		var long := all[at + 2] << 8 | all[at + 3]
		if all[at + 1] == 0xe1 and long > 20 and at + 2 + long <= all.size() and all.slice(at + 4, at + 8).get_string_from_ascii() == "Exif":
			var part := all.slice(at + 10, at + 2 + long)
			var little := part[0] == 0x49
			var two := func(i: int) -> int: return part[i] | part[i + 1] << 8 if little else part[i] << 8 | part[i + 1]
			var first: int = two.call(4 if little else 6)
			if first + 2 > part.size():
				return 0
			for k: int in two.call(first):
				var i := first + 2 + k * 12
				if i + 10 > part.size():
					return 0
				if two.call(i) == 0x0112:
					return {3: 2, 4: 2, 5: 1, 6: 1, 7: 3, 8: 3}.get(two.call(i + 8), 0)
			return 0
		at += 2 + long
	return 0


# ------------------------------------------------------- what came of it ---

func _show_result() -> void:
	_hair = _colours.get("hair_style", "")
	_beard = _colours.get("beard_style", "")
	var had := _entry.player.looks()
	var knew := _hair != ""
	if _hair == "":
		_hair = had.choice("hair_style")
		_notes.append("His hair could not be made out, so it is left as it was.")
	if _beard == "":
		_beard = had.choice("beard_style")
	_page("result", "The new face", 1100)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_box.add_child(row)

	var left := TextureRect.new()
	left.texture = ImageTexture.create_from_image(_shown)
	left.flip_h = scanning
	left.custom_minimum_size = Vector2(290, 400)
	left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(left)
	_shown = null

	_preview = PlayerPreview.new()
	_preview.custom_minimum_size = Vector2(320, 400)
	_preview.tooltip_text = "Drag to turn him"
	row.add_child(_preview)
	_swing = 0.0
	_swung = 0.0

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_words("Nobody comes out exactly alike. Everything can still be changed by hand afterwards.", right)
	var first := _pick_row(right, "Hair", "hair_style", _hair, func(v: String) -> void:
		_hair = v
		_make())
	_pick_row(right, "Beard", "beard_style", _beard, func(v: String) -> void:
		_beard = v
		_make())
	if knew:
		_words("Hair and beard are only guessed at. Braids, locs, waves and fades look much alike to a camera, so put them right here.", right)
	var rest := CreatorRow.new()
	rest.kind = "choice"
	rest.id = "rest"
	rest.title = "The rest"
	rest.says = "Ears, scars, wrinkles and whatever else could not be measured"
	rest.options = [false, true]
	rest.labels = ["As it was", "The usual"]
	rest.value = _plain
	rest.moved.connect(func(v: bool) -> void:
		_plain = v
		_make())
	right.add_child(rest)
	_words("Ears, scars, wrinkles and whatever else cannot be measured.", right)
	for note in _notes:
		_words(note, right).add_theme_color_override("font_color", Look.GOLD)
	_answers([["Use this face", _use], ["Try again", _again], ["Cancel", close]], 0)
	first.focus_neighbor_top = first.get_path()
	_make()
	_preview.view = "face"


func _pick_row(on: Control, title: String, id: String, now: String, then: Callable) -> CreatorRow:
	var r := CreatorRow.new()
	r.kind = "choice"
	r.id = id
	r.title = title
	r.says = PlayerLook.entry(id)[1][4]
	r.options = PlayerLook.entry(id)[1][3]
	r.value = now
	r.moved.connect(then)
	on.add_child(r)
	return r


## Puts it all on a copy of him and shows that.
func _make() -> void:
	look = _entry.player.looks().copy()
	if _plain:
		for g: String in PlayerPreview.FACE:
			for id in PlayerLook.ids(g):
				look.put(id, PlayerLook.usual(id))
	FaceFit.put_on(look, _shape)
	FaceColours.put_on(look, _colours)
	look.put("hair_style", _hair)
	look.put("beard_style", _beard)
	var e := PlayerFile.entry_of(_entry.player, _entry.team, _entry.role)
	e.player.look = look
	e.player.skin = PlayerFile.tone(look.colour("skin_colour"))
	_preview.show_man(e, _team)


func _use() -> void:
	used.emit(look)
	close()


func _again() -> void:
	_forget()
	if scanning:
		_scan()
	else:
		_ask_for_picture()


func _forget() -> void:
	_front = null
	_shown = null
	_best_picture = null
	_views.clear()
	_shape = null
	_colours = {}


func _camera_off() -> void:
	if _voice != null:
		_voice.hush()
	if _camera != null:
		_camera.off()
		_camera.queue_free()
		_camera = null
	if _live != null and is_instance_valid(_live):
		_live.texture = null


# --------------------------------------------------- looking at pictures ---

func _look(picture: Image, with_mask := false) -> FaceFinder.Sight:
	while _finder.busy:
		await get_tree().process_frame
	return await _finder.look(picture, with_mask)


## The face nearest the middle.
static func _middle_one(faces: Array[FaceFinder.Seen]) -> FaceFinder.Seen:
	var best := faces[0]
	for seen in faces:
		var mid := Vector2(seen.size) / 2.0
		if seen.box().get_center().distance_to(mid) < best.box().get_center().distance_to(mid):
			best = seen
	return best


## The part of a picture with a face in it, and room for the hair and beard.
static func around(box: Rect2, size: Vector2i) -> Rect2i:
	var more := maxf(box.size.x, box.size.y) * 0.9
	return Rect2i(box.grow(more)).intersection(Rect2i(Vector2i.ZERO, size))


## A copy turned to the right by so many quarters.
static func turned(picture: Image, quarters: int) -> Image:
	if quarters == 0:
		return picture
	var to := picture.duplicate() as Image
	if quarters == 2:
		to.rotate_180()
	else:
		to.rotate_90(CLOCKWISE if quarters == 1 else COUNTERCLOCKWISE)
	return to


static func _brightness(picture: Image, box: Rect2) -> float:
	var sum := 0.0
	for y in 6:
		for x in 6:
			var p := box.position + box.size * Vector2(0.25 + x * 0.1, 0.25 + y * 0.1)
			sum += picture.get_pixelv(Vector2i(p).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE)).get_luminance()
	return sum / 36.0


## How crisp the eyes and nose are: how much neighbouring dots differ beside how
## much the whole patch does. Blur lowers it, and the light hardly changes it.
static func sharpness(picture: Image, seen: FaceFinder.Seen) -> float:
	var box := seen.box()
	var part := Rect2i(Rect2(box.position + box.size * Vector2(0.15, 0.2), box.size * Vector2(0.7, 0.4))).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	if part.size.x < 16 or part.size.y < 16:
		return 0.0
	var patch := picture.get_region(part)
	if patch.get_width() > 128:
		patch.resize(128, maxi(128 * patch.get_height() / patch.get_width(), 8), Image.INTERPOLATE_BILINEAR)
	patch.convert(Image.FORMAT_L8)
	var dots := patch.get_data()
	var wide := patch.get_width()
	var tall := patch.get_height()
	var edge := 0.0
	var sum := 0.0
	var squares := 0.0
	var n := 0
	for y in range(1, tall - 1):
		for x in range(1, wide - 1):
			var i := y * wide + x
			var d := dots[i]
			edge += absf(4.0 * d - dots[i - 1] - dots[i + 1] - dots[i - wide] - dots[i + wide])
			sum += d
			squares += d * d
			n += 1
	var spread := sqrt(maxf(squares / n - (sum / n) ** 2.0, 0.0))
	return edge / n / maxf(spread, 1.0)


# ---------------------------------------------------------- bits of screen ---

func _page(id: String, head: String, wide: float) -> void:
	stage = id
	_preview = null
	_live = null
	_back = close
	for c in get_children():
		if c is CenterContainer:
			remove_child(c)
			c.queue_free()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.panel(0.95, 24))
	centre.add_child(p)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = wide
	_box.add_theme_constant_override("separation", 12)
	p.add_child(_box)
	_box.add_child(Look.label(head.to_upper(), 24, Look.WHITE, Look.display))


func _words(says: String, on: Control = _box) -> Label:
	var l := Look.label(says, 16, Look.SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on.add_child(l)
	return l


func _answers(all: Array, focus: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	for i in all.size():
		var b := Button.new()
		b.text = all[i][0]
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(96, 38)
		b.pressed.connect(all[i][1])
		row.add_child(b)
		if i == focus:
			MenuShell.focus_soon(b)
	return row


func _trouble(head: String, says: String, answers: Array) -> void:
	_page("trouble", head, 600)
	_words(says)
	_answers(answers, 0)


## What is drawn over the live picture: where to put the face, which way to turn
## it and how it is getting on.
class Guide:
	extends Control
	var arrow := Vector2.ZERO
	var step := 0
	var share := 0.0
	var good := false

	func _draw() -> void:
		var mid := size / 2.0
		var r := Vector2(size.y * 0.33, size.y * 0.43)
		var ring := PackedVector2Array()
		for i in 73:
			ring.append(mid + r * Vector2(sin(i * TAU / 72.0), -cos(i * TAU / 72.0)))
		draw_polyline(ring, Color(Look.NAVY, 0.6), 8.0, true)
		draw_polyline(ring, Look.GOOD if good else Look.WHITE, 3.0, true)
		if share > 0.02:
			draw_polyline(ring.slice(0, maxi(int(share * 72.0) + 1, 2)), Look.GOOD, 9.0, true)
		if arrow != Vector2.ZERO:
			var at := mid + arrow * (r + Vector2(34, 6) if arrow.y == 0.0 else r - Vector2(0, 34))
			var side := arrow.orthogonal()
			for grown: float in [5.0, 0.0]:
				var tip := PackedVector2Array([at + arrow * (22.0 + grown), at + side * (18.0 + grown) - arrow * (10.0 + grown), at - side * (18.0 + grown) - arrow * (10.0 + grown)])
				draw_colored_polygon(tip, Color(Look.NAVY, 0.6) if grown > 0.0 else Look.GOLD)
		for i in STEPS.size():
			var dot := Vector2(mid.x + (i - (STEPS.size() - 1) / 2.0) * 22.0, size.y - 14.0)
			draw_circle(dot, 8.0, Color(Look.NAVY, 0.7), true, -1.0, true)
			draw_circle(dot, 5.0, Look.GOOD if i < step else Look.GOLD if i == step else Look.DIM, true, -1.0, true)
