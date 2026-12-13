class_name FC
extends RefCounted
## Shared constants. World units are yards.

const HALF_WIDTH := 26.6667      # sideline to centre
const GOAL_Z := 50.0             # goal lines sit at z = +50 (own) and z = -50 (opponent)
const END_DEPTH := 10.0
const HASH_X := 3.0833
const GRAVITY := 10.72           # yards / s^2
const PLAYER_RADIUS := 0.42
const DRIVE_START := 25.0
const TRY_SPOT := 98.0           # a two-point try starts at the opponent's 2
const PAT_SPOT := 85.0           # an extra point is kicked from the 15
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
