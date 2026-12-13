class_name TackleResolver
extends RefCounted
## One tackle attempt: the defender's tackling against the carrier's ability
## to break it, adjusted for what the carrier is doing at that moment.

## Probability that the tackle succeeds.
##   in_pocket     carrier is the QB standing behind the line
##   recent_break  carrier just shook off somebody else (he is off balance)
static func chance(c: Player, d: Player, in_pocket: bool, recent_break: bool) -> float:
	var p := 0.86 + (d.data.tackle - c.data.break_tackle) * 0.006
	if in_pocket:
		p = 0.94
	else:
		var rel := Steering.flat(d.position - c.position)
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
					p *= clampf(1.0 - c.data.agility * 0.004, 0.45, 0.85)
				else:
					p += 0.05
			Player.Move.SPIN:
				p *= 0.64
			Player.Move.TRUCK:
				var power := (c.data.strength + c.data.break_tackle) * 0.5
				p = 0.66 + (d.data.tackle - power) * 0.01
			Player.Move.DIVE:
				p = 1.0
	if d.engaged_with != null:
		p *= 0.35               # arm tackle from a blocked defender
	if recent_break:
		p += 0.15
	return clampf(p, 0.03, 1.0)


static func attempt(c: Player, d: Player, in_pocket: bool, recent_break: bool, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < chance(c, d, in_pocket, recent_break)
