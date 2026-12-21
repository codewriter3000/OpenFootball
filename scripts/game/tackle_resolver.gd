class_name TackleResolver
extends RefCounted
## One tackle attempt: the defender's tackling against the carrier's ability
## to break it, adjusted for what each of them is doing at that moment.

## Probability that the tackle succeeds.
##   in_pocket     carrier is the QB standing behind the line
##   recent_break  carrier just shook off somebody else (he is off balance)
##   style         FC.TACKLE_*: a person's aggressive or conservative tackle
static func chance(c: Player, d: Player, in_pocket: bool, recent_break: bool, style: int = FC.TACKLE_NONE) -> float:
	var p := 0.86 + (d.data.tackle - c.data.break_tackle) * 0.006
	var rel := Steering.flat(d.position - c.position)
	if in_pocket:
		p = 0.94
		# A sidestep only works if it goes away from the man coming.
		if c.move == Player.Move.SIDESTEP and c.evading():
			if rel.length() > 0.01 and rel.normalized().dot(c.move_dir) < 0.25:
				p *= clampf(1.0 - c.data.agility * 0.006, 0.4, 0.75)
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
		p *= 0.35               # arm tackle from a blocked defender
	if recent_break:
		p += 0.15
	return clampf(p, 0.03, 1.0)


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
	return rng.randf() < chance(c, d, in_pocket, recent_break)
