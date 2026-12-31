class_name PlayCaller
extends RefCounted
## The CPU coordinators. Both are weighted random picks that lean on the
## situation: more deep zone on long yardage, more pressure on short; run when it is
## short, throw when it is long, and kick when a kick is the sensible thing.

static var OPTION_SHARE := 0.25  # of its runs, how many are options
static var RPO_SHARE := 0.125    # and of its passes, how many are RPOs
static var FG_RANGE := 50.0      # the longest field goal the CPU will try by choice
static var LAST_KICK := 9.0      # with this many seconds left in a half there is time for one more play: a kick, if it helps
static var SPIKE_FROM := 30.0    # it spikes the ball with less than this left,
static var SPIKE_LEAST := 5.0    # if there is still time to line up,
static var TIMEOUT_FROM := 75.0  # and with the ball uses its timeouts from here
static var DEFENSE_TIMEOUT_FROM := 150.0  # behind and without the ball, from here
static var MILK_FROM := 300.0    # ahead with this much left it takes its time,
static var MILK_HUDDLE := 32.0   # this much of it for each huddle
static var FAKE_SHARE := 0.03    # how many of its kicks from good places to try it are fakes
static var POOCH_FROM := 52.0    # from here on it punts high and short,
static var RUGBY_SHARE := 0.12   # and of the rest this many are rugby punts
static var BLOCK_SHARE := 0.14   # how often it sends everybody after a kick
static var FAKE_RANGE := 4.0     # with this little to go it plays a punt as if it might be a fake,
static var SAFE_SHARE := 0.2     # and now and then with more
static var ONSIDE_FROM := 150.0  # behind with less than this left it wants the ball back
static var FREE_KICK_MOST := 62.0  # the longest fair catch kick it will try


## The defense leans on the coverage it is built on (see DefScheme) and mixes in
## the rest. `scheme` is a DefScheme identity.
static func pick_defense(plays: Array[DefPlayData], scheme: String, drive: Drive, rng: RandomNumberGenerator) -> DefPlayData:
	var weights: Array[float] = []
	var total := 0.0
	for p: DefPlayData in plays:
		var w := DefScheme.weight(scheme, p.id, drive.down, drive.to_go())
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in plays.size():
		r -= weights[i]
		if weights[i] > 0.0 and r <= 0.0:
			return plays[i]
	return plays[0]


## The offensive call in a full game. `specials` is OffensePlaybook.special_teams().
static func pick_offense(plays: Array[PlayData], specials: Dictionary, drive: Drive, rules: GameState, rng: RandomNumberGenerator) -> PlayData:
	var behind := -rules.margin(rules.poss)
	var late := rules.quarter >= GameState.LAST_QUARTER and rules.clock < 180.0
	if drive.is_try:
		# Kick it, unless two points are the ones that matter.
		var need_two := late and (behind == 2 or behind == -1 or behind == 5)
		return _from_scrimmage(plays, drive, false, rng) if need_two else specials["pat"]
	if last_kick(drive, rules):
		return specials["field_goal"]
	if can_kneel_it_out(drive, rules) and specials.has("kneel"):
		return specials["kneel"]
	if drive.down == 4:
		var kick: PlayData = fourth_down(drive, rules)
		if kick == null:
			return _from_scrimmage(plays, drive, late and behind > 0, rng)
		return _which_kick(specials, kick, drive, rules, rng)
	return _from_scrimmage(plays, drive, late and behind > 0, rng)


## How to make the kick it has settled on: as it comes, or now and then a fake.
static func _which_kick(specials: Dictionary, kick: PlayData, drive: Drive, rules: GameState, rng: RandomNumberGenerator) -> PlayData:
	if not specials.has(kick.kind) or not specials.has("rugby"):
		return specials.get(kick.kind, kick)
	var roll := rng.randf()
	var way := rng.randf()
	var ahead := rules.margin(rules.poss) > 0
	if kick.kind == "field_goal":
		if roll < FAKE_SHARE and drive.to_go() <= 5.0 and not (ahead and rules.quarter >= GameState.LAST_QUARTER):
			return specials["fake_fg_run" if way < 0.5 else "fake_fg_pass"]
		return specials["field_goal"]
	if roll < FAKE_SHARE and drive.to_go() <= 5.0 and drive.ball_on >= 35.0 and not ahead:
		return specials["fake_punt_run" if way < 0.6 else "fake_punt_pass"]
	if drive.ball_on >= POOCH_FROM:
		return specials["pooch"]
	return specials["rugby"] if way < RUGBY_SHARE and drive.ball_on >= 15.0 else specials["punt"]


## How to kick off.
static func pick_kickoff(specials: Dictionary, rules: GameState, rng: RandomNumberGenerator) -> PlayData:
	var behind := -rules.margin(rules.poss)
	if rules.quarter == GameState.LAST_QUARTER and behind > 0 and behind <= 16:
		var stops := rules.timeouts[rules.poss] * 40.0
		if rules.clock < ONSIDE_FROM - (stops if behind <= 8 else 0.0) or (behind > 8 and rules.clock < 240.0):
			return specials["onside"]
	if rules.quarter == 2 and rules.clock < 25.0:
		return specials["squib"]
	return specials["onside"] if behind > 0 and rng.randf() < 0.01 else specials["kick_deep"]


## Whether to take the three points a fair catch offers: only from close
## enough, and only when there is no time to do better.
static func wants_free_kick(drive: Drive, rules: GameState) -> bool:
	if drive.free_only:
		return true
	return rules.ends_a_half() and rules.clock <= 12.0 and 110.0 - drive.ball_on <= FREE_KICK_MOST


## The call against a kick, or null for an ordinary one. It goes by the down
## and where the ball is, not by what has been called.
static func pick_against_kick(offered: Array[DefPlayData], drive: Drive, rules: GameState, rng: RandomNumberGenerator) -> DefPlayData:
	if offered.is_empty():
		return null
	var by := {}
	for d: DefPlayData in offered:
		by[d.id] = d
	var all_out := rng.randf() < BLOCK_SHARE
	if drive.is_kickoff:
		var behind := -rules.margin(rules.poss)
		var expects := rules.quarter == GameState.LAST_QUARTER and behind > 0 and behind <= 16 and rules.clock < 240.0
		return by["special.hands" if expects else "special.kick_return"]
	if drive.is_try or drive.free_only:
		return by.get("special.fg_block" if all_out else "special.fg_safe")
	if drive.down < 4:
		return null
	var kick := fourth_down(drive, rules)
	if kick == null:
		return null              # they are going for it
	if kick.kind == "field_goal":
		return by["special.fg_block" if all_out else "special.fg_safe"]
	if all_out:
		return by["special.punt_block"]
	return by["special.punt_safe" if drive.to_go() <= FAKE_RANGE or rng.randf() < SAFE_SHARE else "special.punt_return"]


## True when the half is about to end and a field goal is worth having now,
## whatever the down.
static func last_kick(drive: Drive, rules: GameState) -> bool:
	if drive.is_try or not rules.ends_a_half() or rules.clock > LAST_KICK:
		return false
	if KickResolver.kick_length(drive.ball_on) > FG_RANGE + 4.0:
		return false
	var behind := -rules.margin(rules.poss)
	return rules.quarter == 2 or (behind >= 0 and behind <= 3)


## True when the side with the ball is ahead and can take a knee until the game
## is over: every down before fourth is good for one long huddle, less one for
## each timeout the others have. Not with its back to its own goal line, where
## a knee would be a safety.
static func can_kneel_it_out(drive: Drive, rules: GameState) -> bool:
	if drive.is_try or rules.quarter < GameState.LAST_QUARTER or rules.margin(rules.poss) <= 0 or drive.ball_on < 5.0:
		return false
	return rules.clock <= maxi(0, 4 - drive.down - rules.timeouts[1 - rules.poss]) * MILK_HUDDLE


## True when the side with the ball has too little time left to huddle.
static func in_a_hurry(drive: Drive, rules: GameState) -> bool:
	if drive.is_try or drive.over or not rules.may_hurry():
		return false
	var behind := -rules.margin(rules.poss)
	if rules.quarter == 2:
		return rules.clock <= GameState.WARNING and drive.ball_on >= 30.0
	if behind > 8:
		return rules.clock <= 240.0
	if behind > 0:
		return rules.clock <= 130.0
	return behind == 0 and rules.clock <= 75.0 and drive.ball_on >= 35.0


## What the computer does as soon as a play is over with the clock running:
## "no_huddle", "spike" or "" for a huddle.
static func tempo(drive: Drive, rules: GameState) -> String:
	if not rules.running or not in_a_hurry(drive, rules):
		return ""
	if rules.clock <= SPIKE_FROM and rules.clock >= SPIKE_LEAST and drive.down < 4 and rules.timeouts[rules.poss] < 1:
		return "spike"
	return "no_huddle"


## True when `team` should stop the clock now.
static func wants_timeout(drive: Drive, rules: GameState, team: int) -> bool:
	if not rules.running or drive.over or drive.is_try or rules.timeouts[team] < 1:
		return false
	if team == rules.poss:
		return in_a_hurry(drive, rules) and rules.clock <= TIMEOUT_FROM
	var behind := -rules.margin(team)
	return rules.quarter >= GameState.LAST_QUARTER and behind > 0 and behind <= 16 and rules.clock <= DEFENSE_TIMEOUT_FROM


## How long the computer spends in its huddle: longer when it is ahead and
## time is on its side.
static func huddle_time(rules: GameState) -> float:
	if rules.quarter == GameState.LAST_QUARTER and rules.margin(rules.poss) > 0 and rules.clock <= MILK_FROM:
		return MILK_HUDDLE
	return GameState.HUDDLE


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
	var special := rng.randf() < (OPTION_SHARE if want == "run" else RPO_SHARE)
	var pool := _pool(plays, want, special)
	if pool.is_empty():
		pool = _pool(plays, want, not special)
	if pool.is_empty():
		pool = plays
	return pool[rng.randi() % pool.size()]


## The plays of one kind: the options (with a pass, the RPOs) or all the rest.
static func _pool(plays: Array[PlayData], want: String, options: bool) -> Array[PlayData]:
	var out: Array[PlayData] = []
	for p: PlayData in plays:
		var is_option := not p.option.is_empty()
		if is_option == options and (p.kind == want or (want == "pass" and p.kind == "rpo")):
			out.append(p)
	return out
