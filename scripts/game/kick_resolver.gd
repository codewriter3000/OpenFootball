class_name KickResolver
extends RefCounted
## Punts and place kicks. There is no rush to beat and no return: the kicker's
## ratings and the distance decide what happens, and the ball is then flown
## there so it can be watched.

const POST_HALF := 3.08          # half the gap between the uprights
const BAR_HEIGHT := 3.33


## Yards from the line of scrimmage a place kick has to travel.
static func kick_length(ball_on: float) -> float:
	return 100.0 - ball_on + FC.KICK_EXTRA


## The longest kick this kicker can make at all.
static func max_range(k: PlayerData) -> float:
	return 40.0 + k.kick_power * 0.24


## Probability that a place kick of `dist` yards is good.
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


## {"good": bool, "dist": float, "target": Vector3, "time": float}
static func place_kick(k: PlayerData, ball_on: float, from: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var dist := kick_length(ball_on)
	var good := rng.randf() < chance(k, dist)
	var posts_z := -(FC.GOAL_Z + FC.END_DEPTH)
	var target := Vector3(0.0, 0.0, posts_z)
	if good:
		target.x = rng.randf_range(-POST_HALF * 0.7, POST_HALF * 0.7)
		target.y = BAR_HEIGHT + rng.randf_range(1.5, 5.0)
	elif dist > max_range(k) or rng.randf() < 0.25:
		# Short: it comes down in front of the posts.
		target.x = rng.randf_range(-4.0, 4.0)
		target.y = 0.2
		target.z = posts_z + rng.randf_range(2.0, 7.0)
	else:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		target.x = side * (POST_HALF + rng.randf_range(0.6, 3.5))
		target.y = BAR_HEIGHT + rng.randf_range(1.0, 4.0)
	var flat := Vector2(target.x - from.x, target.z - from.z).length()
	return {"good": good, "dist": dist, "target": target, "time": clampf(flat / 24.0, 1.1, 2.9)}


## {"dist": float, "target": Vector3, "time": float}. `dist` is measured from
## the line of scrimmage. A punt that would reach the end zone is a touchback.
static func punt(k: PlayerData, los_z: float, ball_x: float, rng: RandomNumberGenerator) -> Dictionary:
	var dist := clampf(rng.randfn(31.0 + k.kick_power * 0.16, 5.0), 22.0, 62.0)
	var x := clampf(ball_x + rng.randfn(0.0, 7.0), -FC.HALF_WIDTH + 2.0, FC.HALF_WIDTH - 2.0)
	var target := Vector3(x, 0.2, maxf(los_z - dist, -(FC.GOAL_Z + FC.END_DEPTH) + 1.0))
	return {"dist": dist, "target": target, "time": 3.3 + dist * 0.022}
