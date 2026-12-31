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

## The built-in calls, by id.
const COVER_2_CALL := "4_3_base.cover_2"
const TAMPA_2_CALL := "4_3_base.tampa_2"
const COVER_3_CALL := "4_3_base.cover_3"
const COVER_1_CALL := "4_3_base.cover_1_man"
const COVER_4_CALL := "4_3_base.cover_4"
const COVER_2_MAN_CALL := "4_3_base.cover_2_man"
const MAN_BLITZ_CALL := "4_3_pressure.man_blitz"

## The call each identity is built on, by the play's id.
const BASE := {TAMPA_2: TAMPA_2_CALL, COVER_3: COVER_3_CALL, COVER_4: COVER_4_CALL, MAN: COVER_1_CALL}

## How often each call comes up on an ordinary down, out of about 100. A call
## that is not listed has no weight and is never the CPU's: anything made in
## the designer, and the calls from the fronts that line up by technique
## (4-3 Over, Under Front, 3-4 Okie, Nickel, Dime, Bear), which only a person
## calls.
static var MIX := {
	TAMPA_2: {TAMPA_2_CALL: 50.0, COVER_3_CALL: 15.0, COVER_4_CALL: 10.0, COVER_1_CALL: 8.0, COVER_2_MAN_CALL: 7.0, MAN_BLITZ_CALL: 10.0},
	COVER_3: {TAMPA_2_CALL: 10.0, COVER_3_CALL: 50.0, COVER_4_CALL: 12.0, COVER_1_CALL: 13.0, COVER_2_MAN_CALL: 5.0, MAN_BLITZ_CALL: 10.0},
	COVER_4: {TAMPA_2_CALL: 10.0, COVER_3_CALL: 17.0, COVER_4_CALL: 48.0, COVER_1_CALL: 8.0, COVER_2_MAN_CALL: 7.0, MAN_BLITZ_CALL: 10.0},
	MAN: {TAMPA_2_CALL: 7.0, COVER_3_CALL: 13.0, COVER_4_CALL: 7.0, COVER_1_CALL: 43.0, COVER_2_MAN_CALL: 15.0, MAN_BLITZ_CALL: 15.0},
}

static var SHORT := 3.0          # yards to go: this or less is short yardage
static var LONG := 8.0           # this or more, after first down, is long yardage
## Regular Cover 2 has nobody in the deep middle, so it is only called in
## short yardage. This is its weight there, for every identity.
static var COVER_2_SHORT := 19.0

## Who a scheme asks the most of, as [places on the field, rating, weight].
const NEEDS := {
	TAMPA_2: [[["WLB", "MLB", "SLB"], "zone_coverage", 0.4], [["WLB", "MLB", "SLB"], "speed", 0.25], [["DE1", "DE2", "DT1", "DT2"], "pass_rush", 0.35]],
	COVER_3: [[["CB1", "CB2", "FS"], "zone_coverage", 0.7], [["SS"], "tackle", 0.3]],
	COVER_4: [[["CB1", "CB2", "FS", "SS"], "zone_coverage", 0.65], [["CB1", "CB2", "FS", "SS"], "speed", 0.35]],
	MAN: [[["CB1", "CB2"], "man_coverage", 0.5], [["FS", "SS"], "man_coverage", 0.25], [["DE1", "DE2", "DT1", "DT2"], "pass_rush", 0.25]],
}
## A team only changes its base for one that suits it this much better,
## counted in the usual spread between teams.
static var LOYALTY := 0.35


## The weight of the call whose id is `call` for this identity in this situation.
static func weight(scheme: String, call: String, down: int, to_go: float) -> float:
	var id := scheme if MIX.has(scheme) else DEFAULT
	if call == COVER_2_CALL:
		return COVER_2_SHORT if to_go <= SHORT else 0.0
	var w: float = MIX[id].get(call, 0.0)
	if to_go <= SHORT:
		match call:
			COVER_1_CALL, MAN_BLITZ_CALL:
				w *= 1.6
			COVER_4_CALL:
				w *= 0.5
	elif down >= 2 and to_go >= LONG:
		if call == BASE[id] and id != MAN:
			w *= 1.3
		elif call == COVER_4_CALL:
			w *= 1.5
		elif call == COVER_2_MAN_CALL and id == MAN:
			w *= 1.8
		elif call == MAN_BLITZ_CALL:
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
