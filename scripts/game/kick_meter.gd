class_name KickMeter
extends RefCounted
## The meter every kick is made with: one press starts it, the second sets how
## hard he kicks, the third how straight. Pure logic, the same for a person
## and the computer; KickMeterView draws it.
##
## The power bar climbs, and falls back if nobody stops it. Then a marker runs
## across the accuracy bar from one end to the other. In the middle of that is
## the band in which the ball goes exactly where he aimed: a more accurate
## kicker has a wider band and a slower marker.

enum Stage { WAIT, POWER, ACCURACY, DONE }

static var RISE := 0.6           # seconds for the power bar to reach the top,
static var FALL_TO := 0.25       # and it is taken for him if he lets it fall back to this
static var SWEEP_SLOW := 0.95    # seconds for the marker to cross, for the best kicker there is,
static var SWEEP_STEP := 0.006   # and less for each point of accuracy short of 99
static var PERFECT_BEST := 0.14  # half the width of the green band, for the best,
static var PERFECT_STEP := 0.0016  # and less for each point
static var PERFECT_LEAST := 0.035
static var GOOD := 2.4           # the pale band round it is this many times as wide
static var RED := 0.93           # over this much power the leg swings too hard:
static var RED_BAND := 0.6       # the bands shrink to this much of what they were

var stage: int = Stage.WAIT
var at := 0.0                    # where the bar or the marker is: power 0 to 1, accuracy -1 to 1
var power := 0.0
var err := 0.0                   # how far from the middle it was stopped: early is negative
var perfect := 0.1               # half the width of the green band
var sweep := 0.8                 # seconds to cross
var _falling := false


## `hard` makes the bands narrower and the marker quicker, for a kick that is
## harder to hit cleanly (1 = as it comes).
func _init(accuracy: int = 80, hard: float = 1.0) -> void:
	perfect = maxf(PERFECT_BEST - (99 - accuracy) * PERFECT_STEP, PERFECT_LEAST) / hard
	sweep = maxf(SWEEP_SLOW - (99 - accuracy) * SWEEP_STEP, 0.5) / sqrt(hard)


func good() -> float:
	return perfect * GOOD


func running() -> bool:
	return stage == Stage.POWER or stage == Stage.ACCURACY


func done() -> bool:
	return stage == Stage.DONE


## The next press, whichever it is.
func press() -> void:
	match stage:
		Stage.WAIT:
			stage = Stage.POWER
			at = 0.0
		Stage.POWER:
			power = at
			if power > RED:
				perfect *= RED_BAND
			stage = Stage.ACCURACY
			at = -1.0
		Stage.ACCURACY:
			err = at
			stage = Stage.DONE


func tick(dt: float) -> void:
	match stage:
		Stage.POWER:
			at += (-dt if _falling else dt) / RISE
			if at >= 1.0:
				at = 1.0
				_falling = true
			elif _falling and at <= FALL_TO:
				press()
		Stage.ACCURACY:
			at += 2.0 * dt / sweep
			if at >= 1.0:
				at = 1.0
				press()


## How far off the line he aimed the ball goes: 0 anywhere in the green band,
## then more and more, up to 1 at either end of the bar. Early pulls it left.
func miss() -> float:
	return signf(err) * maxf(absf(err) - perfect, 0.0) / maxf(1.0 - perfect, 0.01)


## "Perfect", "Good", "Early" or "Late", for the word under the meter.
func verdict() -> String:
	if absf(err) <= perfect:
		return "PERFECT"
	if absf(err) <= good():
		return "GOOD"
	return "EARLY" if err < 0.0 else "LATE"
