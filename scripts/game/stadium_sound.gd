class_name StadiumSound
extends Node
## What a game sounds like: the crowd's murmur under all of it, the roar on top
## of that for a touchdown or an interception (with the people in the stands
## jumping for as long as it lasts), and the stadium's loudspeakers.
##
## It only watches the match. Nothing in here can change a play, and it never
## touches the match's dice, so two machines in an online game stay together.

const MURMUR := "res://sfx/arunangshubanerjee-general-crowd-commotion-with-fade-out-short-ambient-noise-457216.mp3"
const ROAR := "res://sfx/u_xg7ssi08yr-crowd-cheering-379666.mp3"
const SONG := "res://sfx/Silent Partner - High School Hero.mp3"

const MURMUR_LEVEL := 0.4
# The recording fades in and out, so it cannot simply go round: a second copy
# comes in over the end of the first.
const MURMUR_FROM := 0.6               # seconds into the recording
const MURMUR_TO := 6.3
const OVERLAP := 1.2

const ROAR_LEVEL := 0.6
const ROAR_FROM := 0.9                 # it takes a second to get going, and a crowd does not
const ROAR_HELD := 8.0                 # seconds into a roar when the people start to settle
const ROAR_OVER := 13.0                # and when they are all down again
const ROAR_GAP := 2.5                  # one roar does not start on the heels of another

const SONG_LEVEL := 0.7
const SONG_FADE := 3.0
const BUS := &"Loudspeaker"
const ALL := &"Stadium"                 # everything goes through this one, which keeps the sum of it from cracking

var game: FootballMatch
var field: Field
var roars := 0                         # how many times the crowd has gone up
var wild := 0.0                        # how wild the people are now, from 0 to 1
var _murmur: Array[AudioStreamPlayer] = []
var _now := 0                          # which of the two copies is the one to follow
var _roar: Array[AudioStreamPlayer] = []
var _speakers: Array[AudioStreamPlayer3D] = []
var _since := INF                      # seconds since the last roar began
var _strength := 1.0
var _went_up := false                  # for this play already
var _fading := false                   # the song is on its way out


## `p_field` has to be built already: the loudspeakers go in its stadium.
func build(p_game: FootballMatch, p_field: Field) -> void:
	name = "StadiumSound"
	game = p_game
	field = p_field
	_make_buses()
	for i in 2:
		_murmur.append(_player(MURMUR))
		_roar.append(_player(ROAR))
	for at: Vector3 in Stadium.speaker_spots():
		var s := AudioStreamPlayer3D.new()
		s.stream = load(SONG)
		s.bus = BUS
		s.unit_size = 70.0             # yards: made to be heard in every seat
		s.max_db = 0.0
		s.attenuation_filter_cutoff_hz = 20500.0
		s.position = at
		field.furnish(s)
		_speakers.append(s)
	game.snapped.connect(func() -> void:
		_went_up = false
		fade_song())
	game.play_ended.connect(_on_play_ended)


func _player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = ALL
	p.volume_linear = 0.0
	add_child(p)
	return p


## Horns high up in a big bowl: no bottom, not much top, a little pushed, and
## the far stand answering.
static func _make_buses() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	var at := AudioServer.bus_count
	AudioServer.add_bus(at)
	AudioServer.set_bus_name(at, ALL)
	var lid := AudioEffectHardLimiter.new()
	lid.ceiling_db = -1.0
	AudioServer.add_bus_effect(at, lid)
	at += 1
	AudioServer.add_bus(at)
	AudioServer.set_bus_name(at, BUS)
	AudioServer.set_bus_send(at, ALL)
	var low := AudioEffectHighPassFilter.new()
	low.cutoff_hz = 220.0
	AudioServer.add_bus_effect(at, low)
	var high := AudioEffectLowPassFilter.new()
	high.cutoff_hz = 5200.0
	AudioServer.add_bus_effect(at, high)
	var push := AudioEffectDistortion.new()
	push.mode = AudioEffectDistortion.MODE_OVERDRIVE
	push.drive = 0.08
	AudioServer.add_bus_effect(at, push)
	var echo := AudioEffectReverb.new()
	echo.room_size = 0.85
	echo.damping = 0.6
	echo.predelay_msec = 110.0
	echo.wet = 0.22
	echo.dry = 0.85
	AudioServer.add_bus_effect(at, echo)


func _process(dt: float) -> void:
	_follow_murmur()
	_watch()
	_since += dt
	var rise := clampf(_since / 0.35, 0.0, 1.0)
	var settle := 1.0 - smoothstep(ROAR_HELD, ROAR_OVER, _since)
	wild = move_toward(wild, _strength * rise * settle, dt * 3.0)
	field.cheer(wild)
	if _fading:
		for s in _speakers:
			s.volume_linear = move_toward(s.volume_linear, 0.0, SONG_LEVEL * dt / SONG_FADE)
			if s.volume_linear <= 0.0:
				s.stop()
		_fading = _speakers[0].playing


func _follow_murmur() -> void:
	var p := _murmur[_now]
	if not p.playing:
		p.play(MURMUR_FROM)
	elif p.get_playback_position() >= MURMUR_TO - OVERLAP:
		_now = 1 - _now
		# Not from the same place every time, or the ear learns it.
		_murmur[_now].play(MURMUR_FROM + randf() * 0.9)
		_murmur[_now].volume_linear = 0.0
	for i in 2:
		var m := _murmur[i]
		if not m.playing:
			continue
		var at := m.get_playback_position()
		if i == _now:
			# Up from wherever it is; the first one of a game comes up the same way.
			m.volume_linear = move_toward(m.volume_linear, MURMUR_LEVEL, MURMUR_LEVEL * get_process_delta_time() / OVERLAP)
		else:
			var left := clampf((MURMUR_TO - at) / OVERLAP, 0.0, 1.0)
			m.volume_linear = MURMUR_LEVEL * sqrt(left)
			if left <= 0.0:
				m.stop()


## An interception is seen the moment it is made, not when the return is over.
func _watch() -> void:
	if not _went_up and game.state == FootballMatch.State.LIVE and game.returning and game.kicking == null:
		_went_up = true
		roar()


func _on_play_ended(_title: String, _sub: String) -> void:
	var r := game.last_result
	if r == null:
		return
	if r.how == "td" and not game.drive.is_try:
		roar()
	elif r.type == "interception" and not _went_up:
		roar()                         # seen here when the computer's plays are being rushed through
	_went_up = true


## The crowd goes up. `strength` is how loud, and how high they jump.
func roar(strength := 1.0) -> void:
	if _since < ROAR_GAP:
		return
	roars += 1
	_since = 0.0
	_strength = strength
	_roar.reverse()                    # the one before is let die away under it
	_roar[0].volume_linear = ROAR_LEVEL * strength
	_roar[0].play(ROAR_FROM)


## High School Hero over the loudspeakers, from `from` seconds into it.
func play_song(from := 0.0) -> void:
	_fading = false
	for s in _speakers:
		s.volume_linear = SONG_LEVEL
		s.play(from)


func fade_song() -> void:
	_fading = _speakers[0].playing


func song_playing() -> bool:
	return _speakers[0].playing
