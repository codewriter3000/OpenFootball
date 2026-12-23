class_name DefScheme
extends RefCounted
## A defense's identity: the coverage it is built on, what else it mixes in,
## and which one suits a roster.
##
## Every defense plays some of everything. The base is only what it plays most.

const TAMPA_2 := "tampa_2"
const COVER_3 := "cover_3"
const COVER_4 := "cover_4"
const MAN := "man"
const ALL := [TAMPA_2, COVER_3, COVER_4, MAN]
const NAMES := {TAMPA_2: "Tampa 2", COVER_3: "Cover 3", COVER_4: "Cover 4", MAN: "Man"}
## For a team nobody has picked one for.
const DEFAULT := COVER_3

## The call each identity is built on, by the play's name.
const BASE := {TAMPA_2: "Tampa 2", COVER_3: "Cover 3", COVER_4: "Cover 4", MAN: "Cover 1 Man"}

## How often each call comes up on an ordinary down, out of about 100.
const MIX := {
	TAMPA_2: {"Tampa 2": 50.0, "Cover 3": 15.0, "Cover 4": 10.0, "Cover 1 Man": 8.0, "Cover 2 Man": 7.0, "Man Blitz": 10.0},
	COVER_3: {"Tampa 2": 10.0, "Cover 3": 50.0, "Cover 4": 12.0, "Cover 1 Man": 13.0, "Cover 2 Man": 5.0, "Man Blitz": 10.0},
	COVER_4: {"Tampa 2": 10.0, "Cover 3": 17.0, "Cover 4": 48.0, "Cover 1 Man": 8.0, "Cover 2 Man": 7.0, "Man Blitz": 10.0},
	MAN: {"Tampa 2": 7.0, "Cover 3": 13.0, "Cover 4": 7.0, "Cover 1 Man": 43.0, "Cover 2 Man": 15.0, "Man Blitz": 15.0},
}

const SHORT := 3.0               # yards to go: this or less is short yardage
const LONG := 8.0                # this or more, after first down, is long yardage
## Regular Cover 2 has nobody in the deep middle, so it is only called in
## short yardage. This is its weight there, for every identity.
const COVER_2_SHORT := 19.0

## Who a scheme asks the most of, as [places on the field, rating, weight].
const NEEDS := {
	TAMPA_2: [[["WLB", "MLB", "SLB"], "zone_coverage", 0.4], [["WLB", "MLB", "SLB"], "speed", 0.25], [["DE1", "DE2", "DT1", "DT2"], "pass_rush", 0.35]],
	COVER_3: [[["CB1", "CB2", "FS"], "zone_coverage", 0.7], [["SS"], "tackle", 0.3]],
	COVER_4: [[["CB1", "CB2", "FS", "SS"], "zone_coverage", 0.65], [["CB1", "CB2", "FS", "SS"], "speed", 0.35]],
	MAN: [[["CB1", "CB2"], "man_coverage", 0.5], [["FS", "SS"], "man_coverage", 0.25], [["DE1", "DE2", "DT1", "DT2"], "pass_rush", 0.25]],
}
## A team only changes its base for one that suits it this much better,
## counted in the usual spread between teams.
const LOYALTY := 0.35


## The weight of the call named `call` for this identity in this situation.
static func weight(scheme: String, call: String, down: int, to_go: float) -> float:
	var id := scheme if MIX.has(scheme) else DEFAULT
	if call == "Cover 2":
		return COVER_2_SHORT if to_go <= SHORT else 0.0
	var w: float = MIX[id].get(call, 0.0)
	if to_go <= SHORT:
		match call:
			"Cover 1 Man", "Man Blitz":
				w *= 1.6
			"Cover 4":
				w *= 0.5
	elif down >= 2 and to_go >= LONG:
		if call == BASE[id] and id != MAN:
			w *= 1.3
		elif call == "Cover 4":
			w *= 1.5
		elif call == "Cover 2 Man" and id == MAN:
			w *= 1.8
		elif call == "Man Blitz":
			w *= 0.5
	return w


## How well a role -> PlayerData lineup fits each identity, as plain averages.
## They only mean something next to other teams' (see `choose`).
static func fits(lineup: Dictionary) -> Dictionary:
	var out := {}
	for id: String in ALL:
		var total := 0.0
		for need: Array in NEEDS[id]:
			var roles: Array = need[0]
			var sum := 0.0
			for role: String in roles:
				var p: PlayerData = lineup.get(role)
				sum += 40.0 if p == null else float(p.get(need[1]))
			total += sum / float(roles.size()) * float(need[2])
		out[id] = total
	return out


## The base for every team in a league, in the order given. Each is measured
## against the rest of the league, so a team is given what it is good at for a
## professional side, not whatever happens to have the biggest numbers.
## `current` is what each plays now ("" for none).
static func choose(lineups: Array, current: Array) -> Array[String]:
	var all_fits: Array[Dictionary] = []
	for lineup: Dictionary in lineups:
		all_fits.append(fits(lineup))
	var out: Array[String] = []
	for f: Dictionary in all_fits:
		out.append("")
	if all_fits.is_empty():
		return out
	var mean := {}
	var spread := {}
	for id: String in ALL:
		var total := 0.0
		for f: Dictionary in all_fits:
			total += f[id]
		mean[id] = total / all_fits.size()
		var sq := 0.0
		for f: Dictionary in all_fits:
			sq += pow(f[id] - mean[id], 2.0)
		spread[id] = maxf(sqrt(sq / all_fits.size()), 0.5)
	for i in all_fits.size():
		var best := ""
		var best_z := -INF
		for id: String in ALL:
			var z: float = (all_fits[i][id] - mean[id]) / spread[id]
			if id == current[i]:
				z += LOYALTY
			if z > best_z:
				best_z = z
				best = id
		out[i] = best
	return out
