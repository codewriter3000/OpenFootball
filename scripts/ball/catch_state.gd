class_name CatchState
extends RefCounted
## One man's play on a pass: where his hands will meet the ball, the kind of
## catch that calls for, and how far through it he is. Plain data. The rules
## write it (see CatchPlan and FootballMatch); the figure only reads it.

## How he takes the ball.
enum Kind {
	NONE,
	HANDS,      # between his chest and his helmet, both hands out in front
	LOW,        # below the waist: little fingers together, scooped
	HIGH,       # over his head with his feet on the ground
	JUMP,       # off the ground for it
	SHOULDER,   # dropping over his shoulder as he runs away from the passer
	BACK,       # behind him: he has to turn back against the way he is going
	SIDE,       # wide of him, both hands out to one side
	ONE_HAND,   # too far for two
	DIVE,       # laid out
	SWAT,       # a defender batting it away with one arm
}
const NAMES := ["", "hands", "low", "high", "jump", "shoulder", "back", "side", "one_hand", "dive", "swat"]

## Where he is in it.
enum Phase {
	NONE,
	TRACK,      # he has found the ball and is watching it in
	REACH,      # his hands are going to it
	SECURE,     # he has touched it and is putting it away
	TUCK,       # it is his: into the carrying arm
	LOST,       # it got away from him: a drop, a deflection, a ball jarred loose
}

## How well a called catch was timed.
enum Grade { NONE, EARLY, GOOD, PERFECT, LATE }
const GRADE_NAMES := ["", "EARLY", "GOOD", "PERFECT", "LATE"]

var kind: int = Kind.NONE
var phase: int = Phase.NONE
var t := 0.0                    # seconds in this phase
var ball: Ball = null
var eta := 99.0                 # seconds until the ball reaches his hands
var at := Vector3.ZERO          # where it will
var rel := Vector3.ZERO         # the same, from where he will be standing then
var miss := 0.0                 # how far from him it comes down, if it never reaches his hands
var vel := Vector3.ZERO         # how the ball will be moving there
var hand := 0                   # -1 left, 1 right, 0 both
var lead := 0.26                # seconds before the touch his hands start for it
var secure := 0.24              # seconds from the touch to having it put away
var tuck := 0.26                # and from there to carrying it
var style: int = FC.CATCH_NONE
var grade: int = Grade.NONE
var target := false             # the pass was thrown to him
var found := false              # he has picked the ball up in the air
var sideline := false           # he is getting his feet down in bounds
var body := false               # poor hands: he lets it into his body
var bobble := false             # it is not clean
var bobble_t := 0.0             # how long the bobble lasts
var rival: Player = null        # the man fighting him for it
var touched_at := Vector3.ZERO  # where the ball was when he got his hands to it
var touched_vel := Vector3.ZERO
var result := ""                # once touched: "catch", "drop", "knocked", "deflect", "jarred", "out"
var carry_side := 1.0           # the arm it goes under: -1 left, 1 right


func kind_name() -> String:
	return NAMES[kind]


func clear() -> void:
	kind = Kind.NONE
	phase = Phase.NONE
	t = 0.0
	ball = null
	eta = 99.0
	miss = 0.0
	hand = 0
	style = FC.CATCH_NONE
	grade = Grade.NONE
	target = false
	found = false
	sideline = false
	body = false
	bobble = false
	bobble_t = 0.0
	rival = null
	result = ""


## True while he is doing something about a pass that the figure should show.
func live() -> bool:
	return phase != Phase.NONE


func set_phase(p: int) -> void:
	phase = p
	t = 0.0
