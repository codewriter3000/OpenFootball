class_name TackleResolver
extends RefCounted
## One tackle attempt: the defender's tackling against the carrier's ability
## to break it, adjusted for what each of them is doing at that moment. Whether
## he is brought down is the tackling; where he ends up is the hit.

## Where a runner goes down once the tackle is made. A hit is mostly hitting
## and partly tackling, against the runner's power.
static var HIT_SHARE := 0.6
static var FALL_EVEN := 0.5      # yards an even match falls forward,
static var FALL_STEP := 0.07     # and more or less for each point between the two;
static var FALL_WALK := 5.0      # a runner going faster than this (yards a second)
static var FALL_PACE := 0.08     # carries this much further for each yard a second over it,
static var FALL_MEET := 0.06     # and less for each yard a second the tackler came into him at
static var FALL_MOST := 3.0      # the most he falls forward,
static var DRIVEN_BACK := -1.0   # and the furthest he is driven back
static var WRAP_FALL := 0.9      # a wrap-up lets him fall forward this much more,
static var BIG_HIT_FALL := -0.55  # and a man who has left his feet to hit him stops him this much sooner

## A man with a blocker on him only gets an arm out. What is left of his
## tackle when the runner comes by on his side of the block goes from
## ARM_WRONG, for a man on the side of it his fit did not want, to ARM_RIGHT
## for one who has won the side it did; with the blocker between the two of
## them it is ARM_ACROSS. A rusher reaching for a quarterback in the pocket
## has ARM_POCKET whatever the run fits say.
static var ARM_WRONG := 0.2
static var ARM_RIGHT := 0.45
static var ARM_ACROSS := 0.1
static var ARM_POCKET := 0.35

## Probability that the tackle succeeds.
##   in_pocket     carrier is the QB standing behind the line
##   recent_break  carrier just shook off somebody else (he is off balance)
##   style         FC.TACKLE_*: a person's aggressive or conservative tackle
##   lev           a blocked defender's leverage (Player.eng_lev): from -1, the
##                 wrong side of his block, to 1, the side his fit wants
static func chance(c: Player, d: Player, in_pocket: bool, recent_break: bool, style: int = FC.TACKLE_NONE, lev: float = 0.0) -> float:
	var p := 0.86 + (d.data.tackle - c.data.break_tackle) * 0.006
	var rel := Steering.flat(d.position - c.position)
	if in_pocket:
		p = 0.94
		# A sidestep only works if it goes away from the man coming. It goes
		# on working until he is by: all he can do is stick an arm out.
		if c.dodge_left > 0.0 or (c.move == Player.Move.SIDESTEP and c.evading()):
			if rel.length() > 0.01 and rel.normalized().dot(c.move_dir) < 0.25:
				p *= clampf(1.0 - c.data.agility * 0.0075, 0.28, 0.7)
				if c.reading:
					p *= 0.8       # set and looking, he feels it coming
	else:
		var cdir := c.vel.normalized() if c.vel.length() > 0.5 else Vector3(0, 0, -1)
		if rel.length() > 0.01 and rel.normalized().dot(cdir) < -0.2:
			p += 0.08          # caught from behind
		if c.vel.length() < 3.0:
			p += 0.10          # standing target
		match c.move:
			Player.Move.JUKE_L, Player.Move.JUKE_R:
				# A juke only works if it is timed and goes away from the tackler.
				var away := -1.0 if c.move == Player.Move.JUKE_L else 1.0
				if c.evading() and rel.x * away <= 0.3:
					p *= _fooled(clampf(1.0 - c.data.agility * 0.004, 0.45, 0.85), style)
				else:
					p += 0.05
			Player.Move.SPIN:
				p *= _fooled(0.64, style)
			Player.Move.TRUCK:
				var power := (c.data.strength + c.data.break_tackle) * 0.5
				p = 0.66 + (d.data.tackle - power) * 0.01
			Player.Move.DIVE:
				p = 1.0
	match style:
		FC.TACKLE_AGGRESSIVE:
			p *= 0.94           # all or nothing
		FC.TACKLE_CONSERVATIVE:
			p += 0.10           # square, under control
	if d.engaged_with != null:
		p *= blocked(c, d, in_pocket, lev)       # arm tackle from a blocked defender
	if recent_break:
		p += 0.15
	return clampf(p, 0.03, 1.0)


## What is left of a blocked defender's tackle (see ARM_WRONG).
static func blocked(c: Player, d: Player, in_pocket: bool, lev: float) -> float:
	if in_pocket:
		return ARM_POCKET
	if not BlockSystem.ball_side(d, c):
		return ARM_ACROSS
	return lerpf(ARM_WRONG, ARM_RIGHT, clampf((lev + 1.0) * 0.5, 0.0, 1.0))


## Yards the runner still makes after a tackle that brings him down, along
## the way he was going: less than nothing when he is driven back. A big
## hitter stops him where he is met; a weak one is carried for a yard or
## three, the more so by a strong runner going fast, and the more so again
## when he has only caught him from behind. A man standing still goes down
## where he stands.
static func fall_forward(c: Player, d: Player, style: int = FC.TACKLE_NONE) -> float:
	var pace := c.vel.length()
	if pace <= 0.5:
		return 0.0
	var hit := d.data.hit_power * HIT_SHARE + d.data.tackle * (1.0 - HIT_SHARE)
	var power := (c.data.strength + c.data.break_tackle) * 0.5
	var meet := -d.vel.dot(c.vel / pace)
	var fall := FALL_EVEN + (power - hit) * FALL_STEP + (pace - FALL_WALK) * FALL_PACE - meet * FALL_MEET
	match style:
		FC.TACKLE_AGGRESSIVE:
			fall += BIG_HIT_FALL
		FC.TACKLE_CONSERVATIVE:
			fall += WRAP_FALL
	return clampf(fall, DRIVEN_BACK, FALL_MOST)


## How much of a tackle is left after a move, given how the tackler came in.
## A man who has left his feet is easier to fool; one breaking down is harder.
static func _fooled(left: float, style: int) -> float:
	match style:
		FC.TACKLE_AGGRESSIVE:
			return left * 0.85
		FC.TACKLE_CONSERVATIVE:
			return lerpf(left, 1.0, 0.5)
	return left


static func attempt(c: Player, d: Player, in_pocket: bool, recent_break: bool, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < chance(c, d, in_pocket, recent_break, FC.TACKLE_NONE, d.eng_lev)
