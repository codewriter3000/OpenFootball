class_name Wind
extends RefCounted
## The wind a game is played in. It only counts for a ball that has been
## kicked: it pushes it along the whole time it is in the air. A quarter is
## never quite like the last one, but it is still the same day.

const PUSH := 0.05               # yards a second faster, each second, for every mile an hour
const USUAL := 7.0               # miles an hour: a typical day has something like this,
const MOST := 20.0               # and none has more than this
const SHIFT := 2.5               # how much stronger or weaker the next quarter may be,
const TURN := 0.35               # and how far round it may have gone, in radians
const STILL := 1.0               # less than this is no wind at all

var mph := 0.0
var toward := 0.0                # which way it blows, in radians: 0 upfield, positive to the right


static func make(p_mph: float, p_toward: float) -> Wind:
	var w := Wind.new()
	w.mph = p_mph
	w.toward = p_toward
	return w


## A day's wind. It has its own dice, so a game's plays do not depend on it.
static func of_the_day(rng: RandomNumberGenerator) -> Wind:
	return make(clampf(absf(rng.randfn(0.0, USUAL)) + rng.randf_range(0.0, 3.0), 0.0, MOST), rng.randf_range(-PI, PI))


## What it is like a quarter later.
func later(rng: RandomNumberGenerator) -> Wind:
	return make(clampf(mph + rng.randf_range(-SHIFT, SHIFT), 0.0, MOST), wrapf(toward + rng.randf_range(-TURN, TURN), -PI, PI))


func is_still() -> bool:
	return mph < STILL


## What it does to a ball in the air, as a change of speed each second.
func push() -> Vector3:
	return Vector3.ZERO if is_still() else KickResolver.line_of(toward) * mph * PUSH


## How far it carries a ball that is up for `seconds`.
func drift(seconds: float) -> Vector3:
	return push() * 0.5 * seconds * seconds


## In words: how strong, and which way for somebody kicking upfield.
func says() -> String:
	if is_still():
		return "No wind"
	var along := cos(toward)
	var across := sin(toward)
	var way := ""
	if absf(across) < 0.38:
		way = "behind you" if along > 0.0 else "in your face"
	elif absf(along) < 0.38:
		way = "to the right" if across > 0.0 else "to the left"
	else:
		way = "%s, to the %s" % ["behind you" if along > 0.0 else "in your face", "right" if across > 0.0 else "left"]
	return "%d mph %s" % [int(round(mph)), way]
