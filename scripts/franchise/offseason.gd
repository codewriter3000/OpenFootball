class_name Offseason
extends RefCounted
## What a year does to a player, and how the computer keeps its rosters at 53.


## Ages `p` a year and changes his ratings. Returns the change in overall.
static func age_player(p: PlayerData, rng: RandomNumberGenerator) -> int:
	var before := p.ovr
	p.age += 1
	var kicker := p.pos == "K"
	if p.age <= 26:
		var room := maxi(p.potential - p.ovr, 0)
		var gain := mini(room, rng.randi_range(0, 4) + (1 if room > 8 else 0))
		if gain > 0:
			Ratings.shift(p, float(gain) * 1.25)
		elif rng.randf() < 0.25:
			Ratings.shift(p, -1.0)
	elif p.age <= (33 if kicker else 29):
		Ratings.shift(p, float(rng.randi_range(-1, 1)))
	else:
		var years := p.age - (33 if kicker else 29)
		# The skills that come from his legs go with them.
		var skills := Ratings.apart(p)
		for key: String in ["speed", "accel", "agility"]:
			p.set(key, clampi(int(p.get(key)) - rng.randi_range(0, mini(1 + years / 2, 3)), 20, 99))
		Ratings.hold_speed(p)
		Ratings.follow(p, skills)
		Ratings.shift(p, -float(rng.randi_range(0, 2)))
	Ratings.refresh(p)
	p.potential = maxi(p.potential, p.ovr) if p.age <= 26 else p.ovr
	return p.ovr - before


## Whether `p` calls it a day. Call after he has aged.
static func retires(p: PlayerData, rng: RandomNumberGenerator) -> bool:
	var from := 36 if p.pos == "K" else 31
	if p.age < from:
		return false
	if p.age >= from + 9:
		return true
	var chance := 0.10 * float(p.age - from + 1)
	if p.ovr < 66:
		chance += 0.20
	elif p.ovr >= 85:
		chance -= 0.10
	return rng.randf() < chance


## Brings a team to exactly the 53-man quota at every position: the least
## valuable extras are released into `free`, and shortfalls are signed from it
## (or, if nobody is left, from the street).
## Returns {"released": [PlayerData], "signed": [PlayerData]}.
static func settle_roster(team: FranchiseTeam, free: Array[PlayerData], rng: RandomNumberGenerator, new_id: Callable) -> Dictionary:
	var released: Array[PlayerData] = []
	var signed: Array[PlayerData] = []
	for pos: String in Ratings.POSITIONS:
		var quota := int(Ratings.QUOTA[pos])
		var mine: Array[PlayerData] = []
		for p: PlayerData in team.players:
			if p.pos == pos:
				mine.append(p)
		mine.sort_custom(func(a: PlayerData, b: PlayerData) -> bool: return Ratings.value(a) > Ratings.value(b))
		while mine.size() > quota:
			var out: PlayerData = mine.pop_back()
			team.players.erase(out)
			released.append(out)
		while mine.size() < quota:
			var best: PlayerData = null
			var most := 0.0
			for p: PlayerData in free:
				if p.pos != pos:
					continue
				var worth := Ratings.value(p)
				if best == null or worth > most:
					best = p
					most = worth
			if best != null:
				free.erase(best)
			else:
				best = PlayerGen.make(pos, rng.randi_range(48, 60), rng.randi_range(23, 29), 0, rng)
				best.id = new_id.call()
			team.add(best, rng)
			mine.append(best)
			signed.append(best)
	free.append_array(released)
	team.depth.auto(team.players)
	return {"released": released, "signed": signed}
