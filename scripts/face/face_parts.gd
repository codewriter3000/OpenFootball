class_name FaceParts
extends Node
## The three things the game needs before it can find a face in a picture: a
## detector library and the two models it runs. They are far too big to ship with
## a football game that most people will never point a camera at, so they are
## fetched the first time somebody asks, and kept.
##
## Everything is pinned. A file is weighed against the checksum written here
## before it is unpacked or run, and one that does not match is thrown away.

signal progressed(share: float, words: String)

const STALLED := 30.0

const ZIP := {
	"name": "gdmp.zip", "size": 99783698,
	"url": "https://github.com/j20001970/GDMP/releases/download/v0.6/GDMP-v0.6.zip",
	"sum": "778f9a883adb8ed3a51ff41009a8cbc849e1659c8b75858d1783c8d3586838b3",
}
const POINTS := {
	"name": "face_landmarker.task", "size": 3758596,
	"url": "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task",
	"sum": "64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff",
}
const MASKS := {
	"name": "selfie_multiclass_256x256.tflite", "size": 16371837,
	"url": "https://storage.googleapis.com/mediapipe-models/image_segmenter/selfie_multiclass_256x256/float32/1/selfie_multiclass_256x256.tflite",
	"sum": "c6748b1253a99067ef71f7e26ca71096cd449baefa8f101900ea23016507e0e0",
}
const LICENCE := "addons/GDMP/LICENSE"
## The one library out of the zip that this computer can run.
const LIBRARIES := {
	"linux.x86_64": {
		"entry": "addons/GDMP/libs/x86_64/libGDMP.linux.so", "name": "libGDMP.linux.so",
		"sum": "44f36b8c62afe19747376ed93debc41b453d1285443d4aeb398a214a3f56b364",
	},
	"linux.arm64": {
		"entry": "addons/GDMP/libs/arm64/libGDMP.linux.so", "name": "libGDMP.linux.so",
		"sum": "a037512a1bee20493eb5a26ca0907cda300668f308c7d5d3dc256454f4db49ee",
	},
	"macos.x86_64": {
		"entry": "addons/GDMP/libs/x86_64/libGDMP.macos.dylib", "name": "libGDMP.macos.dylib",
		"sum": "e430c48784c10c3d56ae78cc9490c4a0f72ce38a1127d1bc18c5711b2ef1d5c0",
	},
	"macos.arm64": {
		"entry": "addons/GDMP/libs/arm64/libGDMP.macos.dylib", "name": "libGDMP.macos.dylib",
		"sum": "fd39f1d117175648d71e7340cf8d4c7db66ee5d828babfa40f3f14288703b912",
	},
	"windows.x86_64": {
		"entry": "addons/GDMP/libs/x86_64/GDMP.windows.dll", "name": "GDMP.windows.dll",
		"sum": "93efadca5411498f894ff637ace78a1ad002ca343f873788dd5bc16a2307c132",
	},
}
const NO_BUILD := "There is no face detector for this kind of computer."
const WONT_RUN := "The face detector will not run on this computer. On Linux it needs glibc 2.38 or newer."

static var dir := "user://face"
static var _loaded := false

var _http: HTTPRequest
var _stopped := false


## Which of the libraries is this computer's, or "" when none is.
static func platform() -> String:
	var on: String = {"Linux": "linux", "macOS": "macos", "Windows": "windows"}.get(OS.get_name(), "")
	var id := "%s.%s" % [on, Engine.get_architecture_name()]
	return id if LIBRARIES.has(id) else ""


## True when nothing has to be fetched.
static func here() -> bool:
	if platform() == "":
		return false
	return _is_size(POINTS) and _is_size(MASKS) and FileAccess.file_exists(_at(LIBRARIES[platform()].name))


static func megabytes() -> int:
	var all := 0
	for part: Dictionary in _missing():
		all += part.size
	return ceili(all / 1000000.0)


## Fetches whatever is missing. Comes back with "" when it is all here, "stopped"
## when it was called off, and otherwise with what went wrong.
func fetch() -> String:
	_stopped = false
	if platform() == "":
		return NO_BUILD
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return "The game could not make a folder to keep the face detector in."
	var todo := _missing()
	var all := 0.0
	for part: Dictionary in todo:
		all += part.size
	var done := 0.0
	for part: Dictionary in todo:
		var why := await _bring(part, done, all)
		if why != "":
			return why
		done += part.size
	return ""


func stop() -> void:
	_stopped = true
	if _http != null:
		_http.cancel_request()


## Starts the detector. Nothing before this has run any of what was fetched.
static func load_up() -> String:
	if _loaded:
		return ""
	if not here():
		return "The face detector has not been fetched yet."
	var library: Dictionary = LIBRARIES[platform()]
	for part: Dictionary in [POINTS, MASKS, library]:
		if not sound(_at(part.name), part.sum):
			DirAccess.remove_absolute(_at(part.name))
			return "Part of the face detector was damaged, so it was thrown away. Try again to fetch it afresh."
	var card := _at("gdmp.gdextension")
	var f := FileAccess.open(card, FileAccess.WRITE)
	if f == null:
		return "The game could not write to the folder the face detector is in."
	f.store_string("[configuration]\n\nentry_symbol = \"mediapipe_library_init\"\ncompatibility_minimum = 4.4\n\n[libraries]\n\n%s = \"%s\"\n" % [platform(), library.name])
	f.close()
	match GDExtensionManager.load_extension(card):
		GDExtensionManager.LOAD_STATUS_OK, GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
			_loaded = ClassDB.class_exists("MediaPipeFaceLandmarker")
			return "" if _loaded else WONT_RUN
		GDExtensionManager.LOAD_STATUS_NEEDS_RESTART:
			return "The face detector is ready. Close the game and open it again to use it."
	return WONT_RUN


static func model(part: Dictionary) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(_at(part.name))


## Whether a file is exactly the one that was meant.
static func sound(path: String, sum: String) -> bool:
	return FileAccess.file_exists(path) and FileAccess.get_sha256(path) == sum


static func _at(file: String) -> String:
	return dir.path_join(file)


static func _is_size(part: Dictionary) -> bool:
	var f := FileAccess.open(_at(part.name), FileAccess.READ)
	return f != null and f.get_length() == part.size


static func _missing() -> Array:
	var todo := []
	if platform() != "" and not FileAccess.file_exists(_at(LIBRARIES[platform()].name)):
		todo.append(ZIP)
	for part: Dictionary in [POINTS, MASKS]:
		if not _is_size(part):
			todo.append(part)
	return todo


func _bring(part: Dictionary, done: float, all: float) -> String:
	var into := _at(part.name + ".part")
	_http = HTTPRequest.new()
	_http.download_file = into
	_http.use_threads = true
	add_child(_http)
	var answer := []
	_http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		answer.append_array([result, code]))
	var why := "The face detector could not be fetched. Check that this computer is online, then try again."
	if _http.request(part.url) == OK:
		var got := 0
		var since := Time.get_ticks_msec()
		while answer.is_empty() and not _stopped:
			await get_tree().process_frame
			if _http.get_downloaded_bytes() != got:
				got = _http.get_downloaded_bytes()
				since = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - since > STALLED * 1000.0:
				break
			progressed.emit((done + got) / all, "%d of %d MB" % [(done + got) / 1000000.0, ceili(all / 1000000.0)])
		if answer == [HTTPRequest.RESULT_SUCCESS, 200]:
			why = ""
	_http.cancel_request()
	_http.queue_free()
	_http = null
	if _stopped:
		why = "stopped"
	if why == "":
		progressed.emit((done + part.size) / all, "Checking")
		why = await _off_to_one_side(_settle.bind(part, into))
	if FileAccess.file_exists(into):
		DirAccess.remove_absolute(into)
	return why


## Checks a finished download and puts it where it belongs. Runs on a thread.
static func _settle(part: Dictionary, into: String) -> String:
	if not sound(into, part.sum):
		return "What arrived was not the file the game expected, so it was thrown away."
	if part.name != ZIP.name:
		return "" if DirAccess.rename_absolute(into, _at(part.name)) == OK else "The face detector could not be saved."
	return unpack(into, LIBRARIES[platform()])


## Takes one library and the licence out of the zip, by name. The names written
## to are the game's own; nothing in the zip gets to choose where it lands.
static func unpack(zip: String, library: Dictionary) -> String:
	var z := ZIPReader.new()
	if z.open(zip) != OK:
		return "The face detector could not be unpacked."
	var licence := z.read_file(LICENCE)
	var bytes := z.read_file(library.entry)
	z.close()
	var paper := FileAccess.open(_at("GDMP-LICENSE.txt"), FileAccess.WRITE)
	if paper != null:
		paper.store_buffer(licence)
		paper.close()
	var part: String = _at(library.name + ".part")
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null or not f.store_buffer(bytes):
		return "The face detector could not be saved. Is the disk full?"
	f.close()
	if not sound(part, library.sum):
		DirAccess.remove_absolute(part)
		return "The face detector could not be unpacked."
	return "" if DirAccess.rename_absolute(part, _at(library.name)) == OK else "The face detector could not be saved."


func _off_to_one_side(work: Callable) -> String:
	var said := [""]
	var id := WorkerThreadPool.add_task(func() -> void: said[0] = work.call())
	while not WorkerThreadPool.is_task_completed(id):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	return said[0]
