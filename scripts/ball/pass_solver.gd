class_name PassSolver
extends RefCounted
## Works out where to throw so the ball and the receiver arrive together.

static var RELEASE_HEIGHT := 2.0
static var CATCH_HEIGHT := 1.45
static var HIGH_AT := 2.9        # a high pass gets there over anybody's standing reach,
static var LOW_AT := 0.55        # and a low one below his knees


## How high off the ground a pass put there (FC.LEVEL, HIGH or LOW) arrives.
static func arrives_at(height: int) -> float:
	match height:
		FC.HIGH:
			return HIGH_AT
		FC.LOW:
			return LOW_AT
	return CATCH_HEIGHT


## Horizontal ball speed in yards per second for a pass style (see PassTuning).
static func speed(style: int, throw_power: int) -> float:
	return PassTuning.speed(style, throw_power)


static func max_range(throw_power: int) -> float:
	return 38.0 + throw_power * 0.27


## `predict` is a Callable(t: float) -> Vector3 giving the receiver's expected
## position t seconds from now. Returns {"point": Vector3, "time": float}.
static func solve(from: Vector3, ball_speed: float, predict: Callable) -> Dictionary:
	var t := 0.5
	var pt: Vector3 = predict.call(t)
	for i in 6:
		pt = predict.call(t)
		var d := Vector2(pt.x - from.x, pt.z - from.z).length()
		t = maxf(d / ball_speed, 0.12)
	pt = predict.call(t)
	pt.y = CATCH_HEIGHT
	return {"point": pt, "time": t}


## Standard deviation (yards) of where the ball lands around the aim point.
static func error_sigma(dist: float, throw_acc: int, pressured: bool, move_frac: float) -> float:
	var sigma := (0.2 + dist * 0.016) * (1.0 + (99 - throw_acc) * 0.025)
	if pressured:
		sigma *= 1.7
	sigma *= 1.0 + 0.7 * clampf(move_frac, 0.0, 1.0)
	return sigma
