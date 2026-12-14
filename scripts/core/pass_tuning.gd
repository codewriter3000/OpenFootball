class_name PassTuning
extends RefCounted
## The numbers that decide how a pass is thrown: how fast the ball travels for
## each kind of pass, and how long a receiver's button has to be held to pick
## one. Edit the values here and they take effect the next time the game runs.
##
## Ball speed is in yards per second, horizontally:
##   speed = base[style] + throw_power * per_power[style]
## where throw_power is the passer's rating (0-99). A faster ball lands sooner,
## so less time is left for the receiver to get open and the defense to react.
##
## Hold thresholds are in seconds the receiver's button is held down:
##   released before `lob_until`               -> lob
##   released between `lob_until` and `bullet_from` -> touch pass
##   held to `bullet_from`                     -> bullet (thrown without waiting)

## Base ball speed for each pass style (FC.LOB, FC.TOUCH, FC.BULLET).
static var speed_base := {
	FC.LOB: 15.0,
	FC.TOUCH: 20.0,
	FC.BULLET: 30.0,
}

## Extra ball speed per point of the passer's throw power, for each style.
static var speed_per_power := {
	FC.LOB: 0.043,
	FC.TOUCH: 0.056,
	FC.BULLET: 0.07,
}

## A tap released before this is a lob.
static var lob_until := 0.135

## Held this long, the pass is a bullet. Released in between, it is a touch pass.
static var bullet_from := 0.30


## Horizontal ball speed for a pass style, given the passer's throw power.
static func speed(style: int, throw_power: int) -> float:
	return speed_base[style] + throw_power * speed_per_power[style]


## The pass a button hold of this length throws: FC.LOB, FC.TOUCH or FC.BULLET.
static func style_for_hold(seconds: float) -> int:
	if seconds >= bullet_from:
		return FC.BULLET
	if seconds < lob_until:
		return FC.LOB
	return FC.TOUCH
