class_name GameState
extends RefCounted
## The score, the clock and who has the ball for a whole game.
## Pure logic with no scene dependencies, like Drive.
##
## The match reports each finished play with `record`, then asks `next_step`
## what to set up: the next down, a try, a new possession, a break between
## periods, or the end of the game.

static var HUDDLE := 15.0        # seconds a huddle takes off a running clock, at least
static var CHEW_TO := 10.0       # an offense chewing the clock breaks its huddle with this much of the play clock left
static var PLAY_CLOCK := 40.0    # seconds to snap the ball after a play,
static var PLAY_CLOCK_STOPPED := 25.0 # and after anything else that has stopped the game
static var WARNING := 120.0      # the two-minute warning
static var BIG_DEFICIT := 17     # an offense this many points behind may hurry at any time
static var TIMEOUTS := 3         # for each half,
static var OVERTIME_TIMEOUTS := 2  # and for each overtime period
static var KICKOFF_SPOT := 25.0  # where the ball comes out to after a touchback on one,
static var TOUCHBACK := 20.0     # and after any other
static var KICK_FROM := 35.0     # a kickoff is made from here,
static var SAFETY_KICK_FROM := 20.0  # or from here after a safety
static var KICK_OUT := 25.0      # one that goes out of bounds comes back to this far past where it was made
static var FREE_KICK_RANGE := 72.0  # with no time left, a fair catch kick longer than this is not worth lining up for
static var FREE_KICK_SPOT := 35.0  # where the ball comes out to after a safety when kickoffs are not played
static var MISSED_FG_BACK := 7.0  # a missed kick is spotted where it was kicked
const LAST_QUARTER := 4
const OVERTIME := 5

var teams: Array[TeamData] = []
var score: Array[int] = [0, 0]
var quarter := 1
var quarter_len := 300.0
var clock := 300.0
var poss := 0                    # index of the team on offense
var opening_receiver := 0
var over := false
var overtime := true             # level after four quarters: play an extra period
var must_have_winner := false    # a playoff game: keep adding periods until someone scores
var live_kickoffs := true        # false = every drive starts at the 25, with no kickoff to play
var held: Array[float] = [0.0, 0.0]   # seconds of the clock each team has had the ball
var scoring: Array[String] = []  # one line per score, for the summaries

var running := false             # between plays: the clock keeps going until the next snap
var play_clock := PLAY_CLOCK_STOPPED
var since_whistle := 0.0         # seconds of real time since the last play ended
var timeouts: Array[int] = [TIMEOUTS, TIMEOUTS]
var warned := false              # this quarter's two-minute warning has been given

var _timeout_used := false       # one has been called since the last play
var _pending := {}               # what to set up once the result has been shown
var _period_done := false


func _init(p_quarter_len: float = 300.0, receiver: int = 0) -> void:
	quarter_len = p_quarter_len
	clock = p_quarter_len
	opening_receiver = receiver
	poss = receiver


## The first step of the game: the opening kickoff.
func start() -> Dictionary:
	var step := _kickoff_to(opening_receiver)
	poss = step["team"]
	return step


func margin(team: int) -> int:
	return score[team] - score[1 - team]


func winner() -> int:
	if score[0] == score[1]:
		return -1
	return 0 if score[0] > score[1] else 1


func quarter_text() -> String:
	if quarter >= OVERTIME:
		return "OT"
	return ["1st", "2nd", "3rd", "4th"][clampi(quarter, 1, 4) - 1]


func clock_text() -> String:
	var s := int(ceil(clock))
	return "%d:%02d" % [s / 60, s % 60]


## Runs the clock during a live play. A try is untimed.
func tick(dt: float, drive: Drive, with_ball: int = poss) -> void:
	if over or drive.is_try:
		return
	held[with_ball] += minf(dt, clock)
	clock = maxf(0.0, clock - dt)


# ------------------------------------------------------------ between plays

## True in the quarters that end a half.
func ends_a_half() -> bool:
	return quarter == 2 or quarter >= LAST_QUARTER


## The last two minutes of a half, whether or not anybody has been warned.
func last_two() -> bool:
	return ends_a_half() and clock <= WARNING


## True when the side with the ball may go without a huddle or spike it: in the
## last two minutes of a half, or at any time once it is far enough behind.
func may_hurry() -> bool:
	return last_two() or margin(poss) <= -BIG_DEFICIT


## The part of the game in which going out of bounds stops the clock: the
## second quarter after the two-minute warning, and all of the fourth quarter
## and overtime. A quarter too short to have a warning is after it from the
## start.
func in_hurry_window() -> bool:
	return quarter >= LAST_QUARTER or (quarter == 2 and (warned or quarter_len <= WARNING))


## True when time ran out and the period only waits to be ended.
func period_done() -> bool:
	return _period_done


## Real time going by between plays. Returns "warning" on the tick the
## two-minute warning is reached, "period" when time runs out, else "".
func idle(dt: float) -> String:
	if over or _period_done:
		return ""
	since_whistle += dt
	play_clock = maxf(0.0, play_clock - dt)
	return _spend(dt) if running else ""


## How long a huddle has to be, counted from the whistle, to leave CHEW_TO on
## the play clock. Never shorter than an ordinary one.
func chew_time() -> float:
	return maxf(HUDDLE, since_whistle + play_clock - CHEW_TO)


## The teams come out of a huddle, which costs a running clock `least` seconds
## in all: whatever they did not really take comes off now. Returns what
## `idle` does.
func break_huddle(least: float = HUDDLE) -> String:
	if not running or over or _period_done:
		return ""
	var more := least - since_whistle
	if more <= 0.0:
		return ""
	since_whistle += more
	play_clock = maxf(1.0, play_clock - more)
	return _spend(more)


func _spend(seconds: float) -> String:
	var before := clock
	clock = maxf(0.0, clock - seconds)
	if _warning_due() and before > WARNING:
		clock = WARNING          # it stops exactly there
		held[poss] += before - clock
		_give_warning()
		return "warning"
	held[poss] += before - clock
	if clock <= 0.0:
		running = false
		_period_done = true
		return "period"
	return ""


func _warning_due() -> bool:
	return ends_a_half() and not warned and quarter_len > WARNING and clock <= WARNING


func _give_warning() -> void:
	warned = true
	running = false
	play_clock = PLAY_CLOCK_STOPPED


## Stops the clock for a team that has a timeout left. One is allowed between
## any two plays.
func take_timeout(team: int) -> bool:
	if over or _period_done or _timeout_used or timeouts[team] < 1:
		return false
	timeouts[team] -= 1
	_timeout_used = true
	running = false
	play_clock = PLAY_CLOCK_STOPPED
	return true


## The ball was not snapped in time. The clock goes on as it was.
func delay_of_game() -> void:
	play_clock = PLAY_CLOCK_STOPPED
	since_whistle = maxf(since_whistle, HUDDLE)


func _kickoff_to(team: int, from: float = KICK_FROM) -> Dictionary:
	if live_kickoffs:
		return {"kind": "kickoff", "team": 1 - team, "ball_on": from, "why": "kickoff" if from == KICK_FROM else "free_kick"}
	if from != KICK_FROM:
		return _takeover(team, FREE_KICK_SPOT, 0.0, "free_kick")
	return {"kind": "drive", "team": team, "ball_on": KICKOFF_SPOT, "ball_x": 0.0, "why": "kickoff"}


func _takeover(team: int, ball_on: float, ball_x: float, why: String) -> Dictionary:
	var x := clampf(ball_x, -FC.HASH_X, FC.HASH_X)
	return {"kind": "drive", "team": team, "ball_on": clampf(ball_on, 1.0, 99.0), "ball_x": x, "why": why}


func _add(team: int, points: int, res: PlayResult, what: String) -> void:
	score[team] += points
	res.points = points
	scoring.append("%s %s  %s  (%s %d, %s %d)" % [
		quarter_text(), clock_text(), "%s %s" % [teams[team].abbr, what] if teams.size() == 2 else what,
		teams[0].abbr if teams.size() == 2 else "A", score[0],
		teams[1].abbr if teams.size() == 2 else "B", score[1]])


## Takes a play that Drive.apply has already filled in. Returns "warning" if
## the two-minute warning came during it, else "".
func record(res: PlayResult, drive: Drive) -> String:
	var o := poss
	var d := 1 - poss
	running = false
	since_whistle = 0.0
	_timeout_used = false
	_pending = {"kind": "down"}
	match res.outcome:
		"touchdown":
			_add(o, 6, res, "touchdown")
			_pending = {"kind": "try", "team": o}
		"try_good":
			_add(o, 1 if res.type == "pat" else 2, res, "extra point" if res.type == "pat" else "two-point try")
			_pending = _kickoff_to(d)
		"try_failed":
			_pending = _kickoff_to(d)
		"field_goal":
			_add(o, 3, res, "%d-yard field goal" % int(floor(res.kick_dist + 0.5)))
			_pending = _kickoff_to(d)
		"missed_fg":
			var spot := 100.0 - (res.start_yards - (0.0 if drive.free_only or res.free_kick else MISSED_FG_BACK))
			_pending = _takeover(d, maxf(spot, TOUCHBACK), -drive.ball_x, "missed_fg")
		"punt":
			if res.end_yards >= 100.0 or res.ending == "touchback":
				_pending = _takeover(d, TOUCHBACK, 0.0, "touchback")
			else:
				_pending = _takeover(d, 100.0 - res.end_yards, -res.end_x, "punt")
			_pending["fair"] = res.fair
		"kickoff":
			if res.end_yards >= 100.0 or res.ending == "touchback":
				_pending = _takeover(d, KICKOFF_SPOT, 0.0, "kickoff")
			elif res.ending == "oob" and not res.muffed:
				_pending = _takeover(d, 100.0 - (res.start_yards + KICK_OUT), 0.0, "kick_out")
			else:
				_pending = _takeover(d, 100.0 - res.end_yards, -res.end_x, "kick_return")
			_pending["fair"] = res.fair
		"recovered":
			_pending = _takeover(o, res.end_yards, res.end_x, "recovered")
		"blocked_kick":
			if res.end_yards >= 100.0 or res.ending == "touchback":
				_pending = _takeover(d, TOUCHBACK, 0.0, "touchback")
			else:
				_pending = _takeover(d, 100.0 - res.end_yards, -res.end_x, "blocked_kick")
		"kick_td":
			_add(o, 6, res, "recovery in the end zone")
			_pending = {"kind": "try", "team": o}
		"return_td":
			_add(d, 6, res, "%s return" % ("blocked kick" if res.blocked else res.type.replace("_", " ")))
			_pending = {"kind": "try", "team": d}
		"return_safety":
			_add(o, 2, res, "safety")
			_pending = _kickoff_to(o, SAFETY_KICK_FROM)
		"turnover_downs":
			_pending = _takeover(d, 100.0 - drive.ball_on, -drive.ball_x, "downs")
		"interception":
			if res.how == "td":
				_add(d, 6, res, "interception return")
				_pending = {"kind": "try", "team": d}
			elif res.return_end >= 100.0:
				_pending = _takeover(d, TOUCHBACK, 0.0, "touchback")
			else:
				_pending = _takeover(d, 100.0 - res.return_end, -res.end_x, "interception")
		"safety":
			_add(d, 2, res, "safety")
			_pending = _kickoff_to(d, SAFETY_KICK_FROM)
		_:
			# Same team, next down. An incompletion always stops the clock; a
			# runner going out of bounds only late in a half.
			running = res.type != "incomplete" and not (res.how == "oob" and in_hurry_window())
	if quarter >= OVERTIME and res.points > 0:
		over = true          # sudden death: no try, no kickoff
	play_clock = PLAY_CLOCK if _pending["kind"] == "down" else PLAY_CLOCK_STOPPED
	if clock <= 0.0 and not drive.is_try:
		_period_done = true
		running = false
	elif not over and _warning_due():
		_give_warning()
		return "warning"
	return ""


## What the match should set up now. Call once after each `record`, and again
## after a break has been shown.
func next_step() -> Dictionary:
	if over:
		return {"kind": "over"}
	if _pending.get("kind", "") == "try":
		# A try is always played, even with no time left.
		var t := _pending
		_pending = {}
		poss = t["team"]
		return t
	if _period_done and _pending.get("fair", false) and ends_a_half() and 110.0 - float(_pending["ball_on"]) <= FREE_KICK_RANGE:
		# Whoever makes a fair catch as time runs out may still kick for three.
		_period_done = false
		_pending["free_only"] = true
	if _period_done:
		_period_done = false
		return _end_period()
	var step := _pending
	_pending = {}
	if step.get("kind", "") in ["drive", "kickoff"]:
		poss = step["team"]
	return step if not step.is_empty() else {"kind": "down"}


func _end_period() -> Dictionary:
	var ended := quarter
	running = false
	warned = false
	play_clock = PLAY_CLOCK_STOPPED
	if ended == 2 or ended >= LAST_QUARTER:
		var each := TIMEOUTS if ended == 2 else OVERTIME_TIMEOUTS
		timeouts = [each, each]
	match ended:
		1, 3:
			# The drive carries over; only the clock resets.
			quarter += 1
			clock = quarter_len
			return {"kind": "break", "title": "END OF THE %s QUARTER" % quarter_text_for(ended).to_upper()}
		2:
			quarter = 3
			clock = quarter_len
			_pending = _kickoff_to(1 - opening_receiver)
			return {"kind": "break", "title": "HALFTIME"}
		LAST_QUARTER:
			if score[0] != score[1] or not (overtime or must_have_winner):
				over = true
				return {"kind": "over"}
			quarter = OVERTIME
			clock = quarter_len
			_pending = _kickoff_to(opening_receiver)
			return {"kind": "break", "title": "OVERTIME", "sub": "First score wins"}
	if must_have_winner and score[0] == score[1]:
		# Still level: the other team gets the ball first this time.
		quarter += 1
		clock = quarter_len
		_pending = _kickoff_to(opening_receiver if (quarter - OVERTIME) % 2 == 0 else 1 - opening_receiver)
		return {"kind": "break", "title": "OVERTIME", "sub": "Still level. First score wins"}
	over = true
	return {"kind": "over"}


static func quarter_text_for(q: int) -> String:
	if q >= OVERTIME:
		return "OT"
	return ["1st", "2nd", "3rd", "4th"][clampi(q, 1, 4) - 1]
