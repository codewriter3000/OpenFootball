class_name GameState
extends RefCounted
## The score, the clock and who has the ball for a whole game.
## Pure logic with no scene dependencies, like Drive.
##
## The match reports each finished play with `record`, then asks `next_step`
## what to set up: the next down, a try, a new possession, a break between
## periods, or the end of the game.

const RUNOFF := 15.0             # seconds that run off between plays
const HURRY_RUNOFF := 7.0        # the same, inside the last two minutes of a half
const KICKOFF_SPOT := 25.0
const TOUCHBACK := 20.0
const FREE_KICK_SPOT := 35.0     # where the ball comes out to after a safety
const MISSED_FG_BACK := 7.0      # a missed kick is spotted where it was kicked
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
var scoring: Array[String] = []  # one line per score, for the summaries

var _running := false            # the clock keeps going until the next snap
var _pending := {}               # what to set up once the result has been shown
var _period_done := false


func _init(p_quarter_len: float = 300.0, receiver: int = 0) -> void:
	quarter_len = p_quarter_len
	clock = p_quarter_len
	opening_receiver = receiver
	poss = receiver


## The first step of the game: the opening kickoff.
func start() -> Dictionary:
	return _kickoff_to(opening_receiver)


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
func tick(dt: float, drive: Drive) -> void:
	if over or drive.is_try:
		return
	clock = maxf(0.0, clock - dt)


func _kickoff_to(team: int) -> Dictionary:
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


## Takes a play that Drive.apply has already filled in.
func record(res: PlayResult, drive: Drive) -> void:
	var o := poss
	var d := 1 - poss
	_running = false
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
			var spot := 100.0 - (res.start_yards - MISSED_FG_BACK)
			_pending = _takeover(d, maxf(spot, TOUCHBACK), -drive.ball_x, "missed_fg")
		"punt":
			if res.end_yards >= 100.0:
				_pending = _takeover(d, TOUCHBACK, 0.0, "touchback")
			else:
				_pending = _takeover(d, 100.0 - res.end_yards, -res.end_x, "punt")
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
			_pending = _takeover(d, FREE_KICK_SPOT, 0.0, "free_kick")
		_:
			# Same team, next down. The clock stops only for an incompletion
			# or a runner going out of bounds.
			_running = res.type != "incomplete" and res.how != "oob"
	if quarter >= OVERTIME and res.points > 0:
		over = true          # sudden death: no try, no kickoff
	if clock <= 0.0 and not drive.is_try:
		_period_done = true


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
	if _pending.get("kind", "") == "down" and _running and not _period_done:
		var last_two := clock <= 120.0 and quarter in [2, LAST_QUARTER, OVERTIME]
		clock = maxf(0.0, clock - (HURRY_RUNOFF if last_two else RUNOFF))
		_running = false
		if clock <= 0.0:
			_period_done = true
	if _period_done:
		_period_done = false
		return _end_period()
	var step := _pending
	_pending = {}
	if step.get("kind", "") == "drive":
		poss = step["team"]
	return step if not step.is_empty() else {"kind": "down"}


func _end_period() -> Dictionary:
	var ended := quarter
	_running = false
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
