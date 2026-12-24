class_name Drive
extends RefCounted
## Down-and-distance bookkeeping for a single offensive drive.
## Pure logic with no scene dependencies, so it is easy to unit test.

var start_on := FC.DRIVE_START
var ball_on := FC.DRIVE_START     # yards from own goal line
var ball_x := 0.0
var down := 1
var line_to_gain := FC.DRIVE_START + 10.0
var plays := 0
var over := false
# "touchdown", "turnover_downs", "interception", "safety", "punt", "field_goal",
# "missed_fg", and for a try "try_good" or "try_failed"
var outcome := ""
var is_try := false               # the one play after a touchdown
var log: Array[PlayResult] = []


func _init(start: float = FC.DRIVE_START) -> void:
	start_on = start
	ball_on = start
	line_to_gain = minf(start + 10.0, 100.0)


## The try after a touchdown: one play from the 2, or a kick.
static func new_try() -> Drive:
	var d := Drive.new(FC.TRY_SPOT)
	d.is_try = true
	d.line_to_gain = 100.0
	return d


func to_go() -> float:
	return line_to_gain - ball_on


func goal_to_go() -> bool:
	return line_to_gain >= 100.0


func yards_gained() -> float:
	return ball_on - start_on


func down_text() -> String:
	if is_try:
		return "Try"
	var ord: String = ["1st", "2nd", "3rd", "4th"][clampi(down, 1, 4) - 1]
	if goal_to_go():
		return "%s & Goal" % ord
	var tg := to_go()
	if tg < 1.0:
		return "%s & Inches" % ord
	return "%s & %d" % [ord, int(floor(tg + 0.5))]


## Moves the ball back for a delay of game: five yards, or half the way to the
## goal line if that is less. It is the same down with further to go.
func penalize(yards: float = 5.0) -> void:
	ball_on -= minf(yards, ball_on * 0.5)


## Applies a finished play. Returns "", "first_down", or the drive-ending outcome.
func apply(res: PlayResult) -> String:
	if over:
		return outcome
	res.down = down
	res.to_go = to_go()
	res.start_yards = ball_on
	plays += 1
	log.append(res)
	var out := ""
	if is_try:
		res.gain = 0.0
		var made := res.good if res.type == "pat" else (res.type in ["run", "complete"] and res.end_yards >= 100.0)
		out = _finish("try_good" if made else "try_failed")
		res.outcome = out
		return out
	match res.type:
		"interception":
			out = _finish("interception")
		"punt":
			res.gain = 0.0
			out = _finish("punt")
		"field_goal":
			res.gain = 0.0
			out = _finish("field_goal" if res.good else "missed_fg")
		"incomplete":
			res.gain = 0.0
			out = _next_down()
		_:
			res.gain = res.end_yards - ball_on
			if res.end_yards >= 100.0:
				res.gain = 100.0 - ball_on
				ball_on = 100.0
				out = _finish("touchdown")
			elif res.end_yards <= 0.0:
				ball_on = 0.0
				out = _finish("safety")
			else:
				ball_on = res.end_yards
				ball_x = clampf(res.end_x, -FC.HASH_X, FC.HASH_X)
				if ball_on >= line_to_gain:
					down = 1
					line_to_gain = minf(ball_on + 10.0, 100.0)
					out = "first_down"
				else:
					out = _next_down()
	res.outcome = out
	return out


func _next_down() -> String:
	down += 1
	if down > 4:
		down = 4
		return _finish("turnover_downs")
	return ""


func _finish(what: String) -> String:
	over = true
	outcome = what
	return what
