class_name PlayCaller
extends RefCounted
## The CPU coordinators. Both are weighted random picks that lean on the
## situation: more zone on long yardage, more pressure on short; run when it is
## short, throw when it is long, and kick when a kick is the sensible thing.

const FG_RANGE := 50.0           # the longest field goal the CPU will try by choice

static func pick_defense(plays: Array[DefPlayData], drive: Drive, rng: RandomNumberGenerator) -> DefPlayData:
	var weights: Array[float] = []
	var total := 0.0
	var long_yardage := drive.down >= 2 and drive.to_go() >= 8.0
	var short_yardage := drive.to_go() <= 3.0
	for p: DefPlayData in plays:
		var w := 1.0
		match p.name:
			"Cover 2":
				w = 1.6 if long_yardage else 1.0
			"Tampa 2":
				w = 1.3 if long_yardage else 0.7
			"Cover 3":
				w = 1.5 if long_yardage else 1.1
			"Cover 1 Man":
				w = 1.4 if short_yardage else 1.0
			"Man Blitz":
				w = 1.2 if short_yardage else (0.5 if long_yardage else 0.7)
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in plays.size():
		r -= weights[i]
		if r <= 0.0:
			return plays[i]
	return plays[plays.size() - 1]


## The offensive call in a full game. `specials` is OffensePlaybook.special_teams().
static func pick_offense(plays: Array[PlayData], specials: Dictionary, drive: Drive, rules: GameState, rng: RandomNumberGenerator) -> PlayData:
	var behind := -rules.margin(rules.poss)
	var late := rules.quarter >= GameState.LAST_QUARTER and rules.clock < 180.0
	if drive.is_try:
		# Kick it, unless two points are the ones that matter.
		var need_two := late and (behind == 2 or behind == -1 or behind == 5)
		return _from_scrimmage(plays, drive, false, rng) if need_two else specials["pat"]
	if drive.down == 4:
		var kick: PlayData = fourth_down(drive, rules)
		if kick == null:
			return _from_scrimmage(plays, drive, late and behind > 0, rng)
		return specials[kick.kind] if specials.has(kick.kind) else kick
	return _from_scrimmage(plays, drive, late and behind > 0, rng)


## The kick to make on fourth down, or null to go for it. Returned as a bare
## PlayData carrying only the kind, so the choice can be tested on its own.
static func fourth_down(drive: Drive, rules: GameState) -> PlayData:
	var behind := -rules.margin(rules.poss)
	var fg := KickResolver.kick_length(drive.ball_on)
	var late := rules.quarter >= GameState.LAST_QUARTER and rules.clock < 180.0
	var overtime := rules.quarter >= GameState.OVERTIME
	var kind := "punt"
	if overtime and fg <= FG_RANGE + 4.0:
		kind = "field_goal"              # any score wins it
	elif late and behind > 0:
		# Out of time: a field goal only if it is enough, otherwise keep the ball.
		kind = "field_goal" if behind <= 3 and fg <= FG_RANGE + 4.0 else ""
	elif fg <= FG_RANGE:
		kind = "" if drive.to_go() <= 1.0 and fg <= 24.0 else "field_goal"
	elif drive.to_go() <= 1.5 and drive.ball_on >= 45.0:
		kind = ""
	elif drive.ball_on >= 60.0:
		kind = "" if drive.to_go() <= 4.0 else "punt"     # too far to kick, too close to punt
	if kind == "":
		return null
	var p := PlayData.new()
	p.kind = kind
	return p


static func _from_scrimmage(plays: Array[PlayData], drive: Drive, hurry: bool, rng: RandomNumberGenerator) -> PlayData:
	var to_go := drive.to_go()
	var p_run := 0.45
	if to_go <= 3.0:
		p_run = 0.65
	elif to_go >= 8.0 and drive.down >= 2:
		p_run = 0.2
	if drive.down >= 3 and to_go >= 5.0:
		p_run = 0.1
	if hurry:
		p_run = minf(p_run, 0.15)
	var want := "run" if rng.randf() < p_run else "pass"
	var pool: Array[PlayData] = []
	for p: PlayData in plays:
		if p.kind == want:
			pool.append(p)
	if pool.is_empty():
		pool = plays
	return pool[rng.randi() % pool.size()]
