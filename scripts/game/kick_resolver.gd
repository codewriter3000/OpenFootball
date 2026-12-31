class_name KickResolver
extends RefCounted
## Where a kicked ball goes. The meter says how hard and how cleanly it was
## hit, the kicker aims it, and his ratings say how far his best is. What comes
## out is a flight; whether it is good, caught or run back is up to what
## happens to the ball after that (see KickPlay).

const POST_HALF := 3.08          # half the gap between the uprights
const BAR_HEIGHT := 3.33
const POST_THICK := 0.16         # a ball whose middle comes this close to a post or the bar hits it
const SPOT := 7.0                # a place kick is made this far behind the line
const FREE_EXTRA := 10.0         # a fair catch kick is made from the line itself: only the end zone is added
static var SHORT := 0.45         # a place kick with no power behind it still has this much of his range
static var LOW := 33.0           # degrees: a place kick hit with everything he has comes out this low,
static var HIGH := 40.0          # and one with little behind it this high
static var PLACE_WIDE := 15.0    # degrees off line for a place kick hit as badly as can be,
static var PUNT_WIDE := 24.0     # a punt
static var OFF_WIDE := 16.0      # and a kickoff
static var SHANK := 0.55         # the share of its length the worst hit loses
static var DROP_RANGE := 0.86    # a drop kick goes this much as far as a place kick

## Yards from the line of scrimmage a place kick has to travel.
static func kick_length(ball_on: float, free: bool = false) -> float:
	return 100.0 - ball_on + (FREE_EXTRA if free else FC.KICK_EXTRA)


## The longest kick this kicker can make at all.
static func max_range(k: PlayerData) -> float:
	return 40.0 + k.kick_power * 0.24


## About how often a place kick of `dist` yards is good. The computer goes by
## it to decide whether to try one, and its kicks are tuned to come out like it.
static func chance(k: PlayerData, dist: float) -> float:
	var limit := max_range(k)
	if dist > limit:
		return 0.0
	var acc := 0.985 + (k.kick_acc - 85) * 0.003
	# Automatic from close in, then falling away faster the longer it is.
	var long := maxf(0.0, dist - 28.0)
	var p := acc - long * 0.004 - long * long * 0.0005
	# The last few yards of his range are a coin flip at best.
	p *= clampf((limit - dist) / 6.0, 0.35, 1.0)
	return clampf(p, 0.0, 0.995)


## How hard the meter has to be hit for a place kick to clear the bar from
## `dist` yards, 0 to 1; over 1 is out of his range.
static func power_for(k: PlayerData, dist: float, drop: bool = false) -> float:
	return (dist / (max_range(k) * (DROP_RANGE if drop else 1.0)) - SHORT) / (1.0 - SHORT)


## The way a man faces to kick at `yaw`: 0 is straight upfield, and a positive
## one is to the right.
static func line_of(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, -cos(yaw))


## A place kick or a drop kick, as the ball's velocity off the foot. With the
## power it is hit with it just clears the bar from its full distance.
static func place_kick(k: PlayerData, from: Vector3, yaw: float, power: float, miss: float, drop: bool = false) -> Vector3:
	var reach := max_range(k) * lerpf(SHORT, 1.0, power) * (DROP_RANGE if drop else 1.0)
	reach *= 1.0 - SHANK * maxf(absf(miss) - 0.35, 0.0)
	var up := deg_to_rad(lerpf(HIGH, LOW, power))
	var rise := reach * tan(up) - (BAR_HEIGHT + POST_THICK - from.y)
	var speed := sqrt(FC.GRAVITY * reach * reach / (2.0 * cos(up) * cos(up) * maxf(rise, 1.0)))
	var way := line_of(yaw + deg_to_rad(miss * PLACE_WIDE))
	return way * speed * cos(up) + Vector3(0.0, speed * sin(up), 0.0)


## What each way of punting is worth: yards from the foot with nothing behind
## it and with everything, for a leg of 85 (and more for each point); seconds
## in the air at each; and how much of its pace it keeps when it lands.
static var PUNTS := {
	"punt": {"far": [30.0, 62.0], "leg": 0.24, "hang": [3.3, 4.5], "keep": [0.05, 0.6]},
	"pooch": {"far": [24.0, 50.0], "leg": 0.12, "hang": [3.6, 4.6], "keep": [-0.12, 0.22]},
	"rugby": {"far": [28.0, 55.0], "leg": 0.20, "hang": [2.6, 3.5], "keep": [0.35, 0.75]},
}
static var KICKOFFS := {
	"deep": {"far": [44.0, 73.0], "leg": 0.36, "hang": [3.2, 4.1], "keep": [0.1, 0.55]},
	"squib": {"far": [30.0, 46.0], "leg": 0.1, "hang": [1.1, 1.6], "keep": [0.5, 0.75]},
	"onside": {"far": [3.5, 6.5], "leg": 0.0, "hang": [0.42, 0.55], "keep": [0.6, 0.85]},
}


## A punt or a kickoff: {"vel", "land", "time", "keep"}. `how` is one of PUNTS
## or KICKOFFS. A bad hit goes wide and comes up short.
static func long_kick(k: PlayerData, how: String, from: Vector3, yaw: float, power: float, miss: float) -> Dictionary:
	var off := KICKOFFS.has(how)
	var t: Dictionary = KICKOFFS[how] if off else PUNTS[how]
	var far: Array = t["far"]
	var dist := lerpf(far[0], float(far[1]) + (k.kick_power - 85) * float(t["leg"]), power)
	dist *= 1.0 - SHANK * maxf(absf(miss) - 0.25, 0.0)
	var hang := lerpf(t["hang"][0], t["hang"][1], power) * (1.0 - 0.35 * maxf(absf(miss) - 0.25, 0.0))
	var way := line_of(yaw + deg_to_rad(miss * (OFF_WIDE if off else PUNT_WIDE)))
	var land := Vector3(from.x, 0.13, from.z) + way * dist
	return {"land": land, "time": hang, "keep": t["keep"], "vel": Vector3(
		(land.x - from.x) / hang, (land.y - from.y) / hang + 0.5 * FC.GRAVITY * hang, (land.z - from.z) / hang)}


## Where a try at goal leaves `from` at `vel` crosses the line of the posts with
## the wind pushing it: x along the bar and y off the ground. One that comes
## down or is blown to a stop before it gets there is under the ground.
static func crosses(from: Vector3, vel: Vector3, push: Vector3) -> Vector2:
	var far := from.z + FC.GOAL_Z + FC.END_DEPTH      # yards to the posts
	var pace := -vel.z
	var gain := -push.z
	var t := far / maxf(pace, 0.01)
	if absf(gain) > 0.0001:
		var under := pace * pace + 2.0 * gain * far
		if under < 0.0:
			return Vector2(from.x, -1.0)
		t = (sqrt(under) - pace) / gain
	return Vector2(from.x + vel.x * t + 0.5 * push.x * t * t, from.y + vel.y * t - 0.5 * FC.GRAVITY * t * t)


## The power a try at goal needs with the wind behind it or against it. What
## the wind does across the kick is for whoever is aiming to see to.
static func power_in(k: PlayerData, from: Vector3, yaw: float, drop: bool, push: Vector3) -> float:
	var way := line_of(yaw)
	var along := way * push.dot(way)
	var plain := power_for(k, Vector2(from.x, from.z + FC.GOAL_Z + FC.END_DEPTH).length(), drop)
	if along.length() < 0.001:
		return plain
	var low := plain - 0.8
	var high := plain + 0.8
	for i in 14:
		var mid := (low + high) * 0.5
		if crosses(from, place_kick(k, from, yaw, mid, 0.0, drop), along).y >= BAR_HEIGHT + POST_THICK:
			high = mid
		else:
			low = mid
	return high


## How far off the middle of the posts, in radians, a try at goal has to be
## aimed for the wind to bring it back there.
static func allow_for(k: PlayerData, from: Vector3, power: float, drop: bool, push: Vector3) -> float:
	var far := from.z + FC.GOAL_Z + FC.END_DEPTH
	var straight := atan2(-from.x, far)
	var off := 0.0
	for i in 5:
		var at := crosses(from, place_kick(k, from, straight + off, power, 0.0, drop), push)
		off -= atan2(at.x, far) * cos(straight) * cos(straight)
	return off


## A ball crossing the plane of the posts at `x`, `y`: "good", "wide", "short",
## or "post" or "bar" when it hits one.
static func at_the_posts(x: float, y: float) -> String:
	if absf(absf(x) - POST_HALF) <= POST_THICK and y > BAR_HEIGHT - POST_THICK:
		return "post"
	if absf(x) < POST_HALF and absf(y - BAR_HEIGHT) <= POST_THICK:
		return "bar"
	if absf(x) >= POST_HALF:
		return "wide"
	return "good" if y > BAR_HEIGHT else "short"
