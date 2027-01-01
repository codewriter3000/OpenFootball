class_name FaceVoice
extends RefCounted
## Says out loud what the screen says during a scan, for somebody whose head is
## turned away from it: what to do next, and what is not right yet. It is the computer's own voice, so there
## is nothing to fetch; a computer without one stays quiet.

const CLOSER := "Move closer"
const BACK := "Too close. Move back a little"
const GOOD := "That's a good distance"
const STILL := "Hold still"
const DONE := "All done. You can look at the screen"
## Advice that is said in other words than it is written.
const ALOUD := {"Move back a little": BACK, "Hold still...": STILL}

## How long advice has to have been the same before it is spoken, so that nobody
## on the edge of two hears both, and how long until somebody who has not done
## it hears it again. Holding still is usually over before it needs saying. In
## milliseconds.
const SURE := 400
const STILL_SURE := 900
const AGAIN := 3500
const LOUD := 80
## How often to look for a voice before giving up on it.
const TRIES := 5

static var _voice := ""          # the one it has settled on
static var _tries := 0

var _now := ""                   # what there is to say
var _since := 0
var _said := ""                  # what was said last
var _said_at := 0
var _far := ""                   # what there is to say about the distance
var _far_since := 0
var _good := false               # he has been told that it is good
var _praising := false           # that was the last thing said


## Wakes the voice up. It takes a moment, on another thread, and has to be done
## a little before `here` is asked.
static func wake() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_is_speaking()


## True when there is a voice to speak with.
func here() -> bool:
	if _voice == "" and _tries < TRIES and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		_tries += 1
		_voice = best_of(DisplayServer.tts_get_voices(), OS.get_locale())
	return _voice != ""


## True while it is still worth waiting a moment for one.
func waking() -> bool:
	return not here() and _tries < TRIES and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)


## The English voice that is likeliest to be clear: the player's own kind of
## English if he has one, and not one of the novelties.
static func best_of(voices: Array[Dictionary], locale: String) -> String:
	var own := locale.get_slice(".", 0).replace("_", "-").to_lower()
	if not own.begins_with("en-"):
		own = "en-us"
	var best := ""
	var most := 0
	for v in voices:
		var id := str(v.id)
		var speaks := str(v.language).replace("_", "-").to_lower().trim_suffix("-none")
		if speaks != "en" and not speaks.begins_with("en-"):
			continue
		var score := 1
		if speaks == own:
			score += 4
		if not "+" in id:                              # eSpeak's variations
			score += 2
		if id.begins_with("com.apple.voice."):         # not the Mac's jokes
			score += 1
		if score > most:
			most = score
			best = id
	return best


## Says what to do next. What was being said no longer matters, unless it is
## that the distance is good: that is heard to its end first.
func ask(what: String, now: int) -> void:
	_now = what
	_since = now
	_said = what
	_said_at = now
	speak(what, not (_praising and talking()))
	_praising = false


## Told with every picture what the advice on the screen is, and what there is
## to say about the distance ("" when it cannot be seen). Says it if it is time
## to, and never over something it is still saying.
func hear(advice: String, far: String, now: int) -> void:
	var what: String = ALOUD.get(advice, advice)
	if what != _now:
		_now = what
		_since = now
	if far != _far:
		_far = far
		_far_since = now
	if talking():
		return
	if far == GOOD and not _good and now - _far_since >= SURE:
		_good = true
		_praising = true
		if _said in [CLOSER, BACK]:
			_said = ""                             # to be told at once if he strays again
		speak(GOOD)
		return
	if what == "" or now - _since < (STILL_SURE if what == STILL else SURE):
		return
	if what == _said and now - _said_at < AGAIN:
		return
	if what in [CLOSER, BACK]:
		_good = false
	_praising = false
	_said = what
	_said_at = now
	speak(what)


## Says it, in place of what it is saying now or else after it.
func speak(what: String, cut := true) -> void:
	if here():
		DisplayServer.tts_speak(what, _voice, LOUD, 1.0, 1.0, 0, cut)


func talking() -> bool:
	return _voice != "" and DisplayServer.tts_is_speaking()


## Stops in the middle of a word, and starts afresh the next time.
func hush() -> void:
	_now = ""
	_said = ""
	_far = ""
	_good = false
	_praising = false
	if _voice != "":
		DisplayServer.tts_stop()
