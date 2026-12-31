class_name FC
extends RefCounted
## Shared constants. World units are yards.

const HALF_WIDTH := 26.6667      # sideline to centre
const GOAL_Z := 50.0             # goal lines sit at z = +50 (own) and z = -50 (opponent)
const END_DEPTH := 10.0
const HASH_X := 3.0833
static var GRAVITY := 10.72      # yards / s^2
static var PLAYER_RADIUS := 0.42
static var DRIVE_START := 25.0
static var TRY_SPOT := 98.0      # a two-point try starts at the opponent's 2
static var PAT_SPOT := 85.0      # an extra point is kicked from the 15
const KICK_EXTRA := 17.0         # end zone plus the snap: added to get a kick's length

const OFF_ROLES := ["QB", "RB", "X", "Z", "H", "Y", "LT", "LG", "C", "RG", "RT"]
const DEF_ROLES := ["DE1", "DT1", "DT2", "DE2", "WLB", "MLB", "SLB", "CB1", "CB2", "FS", "SS"]
const OL_ROLES := ["LT", "LG", "C", "RG", "RT"]
const DL_ROLES := ["DE1", "DT1", "DT2", "DE2"]
const KICKER := "K"

# Receiver buttons, in order: west, south, east, north, right bumper.
const BUTTON_ACTIONS := ["btn_west", "btn_south", "btn_east", "btn_north", "btn_rb"]
const BUTTON_PAD := ["X", "A", "B", "Y", "RB"]
const BUTTON_KEYS := ["J", "K", "L", "I", "O"]
const BUTTON_COLORS := [
	Color(0.24, 0.55, 1.0),
	Color(0.24, 0.80, 0.36),
	Color(1.0, 0.32, 0.30),
	Color(1.0, 0.82, 0.24),
	Color(0.95, 0.95, 0.95),
]

# Pass styles
const LOB := 0
const TOUCH := 1
const BULLET := 2

# And where it is put: at his chest, up where he has to go and get it, or down by his knees
const LEVEL := 0
const HIGH := 1
const LOW := -1

# How a receiver goes for the ball
const CATCH_NONE := 0
const CATCH_AGGRESSIVE := 1      # goes up for it: wins in a crowd, lands flat-footed
const CATCH_RAC := 2             # takes it in stride: keeps his speed, weak in a crowd
const CATCH_POSSESSION := 3      # secures it and goes down where he is

# What a defender does about a pass in the air
const PLAY_NONE := 0
const PLAY_INT := 1              # goes up for the interception
const PLAY_SWAT := 2             # knocks it down
const PLAY_RECEIVER := 3         # lets him catch it and hits him as he does

const TACKLE_NONE := 0
const TACKLE_CONSERVATIVE := 1   # wraps up: sure, but the runner falls forward
const TACKLE_AGGRESSIVE := 2     # leaves his feet: a big hit or a big miss
