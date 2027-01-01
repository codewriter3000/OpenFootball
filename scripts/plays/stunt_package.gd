class_name StuntPackage
extends RefCounted
## Stunts and blitzes: a handful of jobs laid over a defensive call for one
## snap. Two linemen cross, a linebacker comes, a rusher falls back instead.
##
## A package is {"name", "toward", "men"}. `toward` is the side it is drawn
## for: -1 the offense's left, 1 its right, 0 when it is the same both ways.
## `men` maps a defender to his part in it, by "job":
##   penetrate  gap: he goes hard through that gap first, to take a blocker with him
##   slant      gap: he is on his way to the next gap over as the ball is snapped
##   blitz      gap: a man from off the line comes straight through it
##   loop       gap, delay, behind, path: he waits, comes round behind a
##              teammate and through the gap that man has opened
##   delay      gap, delay: he shows coverage first, then comes
##   green_dog  gap, target: he covers his man, and rushes if that man stays in to block
##   drop       to: a rusher falls back into coverage instead (a DefAssign id)
##   cover      target: he picks up a receiver somebody else has left
## Gaps are RushFront's, negative on the offense's left; with none, the gap is
## worked out from where he stands. A delay is in seconds after the snap. A
## path is one of PATHS.
##
## Nothing here knows about a match: it is all rules about the call.

const JOBS := ["penetrate", "slant", "blitz", "loop", "delay", "green_dog", "drop", "cover"]
## What each job may say besides its name.
const KEYS := {
	"penetrate": ["gap"], "slant": ["gap"], "blitz": ["gap"],
	"loop": ["gap", "delay", "behind", "path"],
	"delay": ["gap", "delay"],
	"green_dog": ["gap", "target"],
	"drop": ["to"],
	"cover": ["target"],
}
const RUSH_JOBS := ["penetrate", "slant", "blitz", "loop", "delay"]   # he rushes, whatever he did in the call
const LINE_JOBS := ["penetrate", "loop", "slant"]                     # only a man on the line can do these
const DOES := {"penetrate": "go first", "loop": "loop", "slant": "slant"}
const PATHS := ["straight", "slant_in", "slant_out", "loop"]
static var MAX_DELAY := 1.5      # seconds, the longest anybody waits
static var LOOP_DELAY := 0.45    # how long a looper waits when the package does not say
static var LATE_DELAY := 0.8     # and a delayed blitzer
static var BEHIND_REACH := 3.2   # yards: further than this from his partner, a looper never gets round him
const MIN_RUSH := 3              # a call with fewer rushers than this,
const MAX_RUSH := 8              # or more than this, cannot be played
## Everybody who has an opposite number on the other side of the formation.
const PAIRS := {
	"DE1": "DE2", "DE2": "DE1", "DT1": "DT2", "DT2": "DT1", "WLB": "SLB", "SLB": "WLB",
	"CB1": "CB2", "CB2": "CB1", "FS": "SS", "SS": "FS",
}

## The packages that come with the game: id -> [label, toward, men].
const BUILT_IN := {
	"tex": ["Tex", -1, {
		"DT1": {"job": "penetrate", "gap": -3},
		"DE1": {"job": "loop", "gap": -1, "delay": 0.45, "behind": "DT1", "path": "loop"},
	}],
	"tt": ["T/T", 1, {
		"DT1": {"job": "penetrate", "gap": 1},
		"DT2": {"job": "loop", "gap": -1, "delay": 0.3, "behind": "DT1", "path": "loop"},
	}],
	"pinch": ["Pinch", 0, {
		"DE1": {"job": "slant", "gap": -2}, "DT1": {"job": "slant", "gap": -1},
		"DT2": {"job": "slant", "gap": 1}, "DE2": {"job": "slant", "gap": 2},
	}],
	"mike_a": ["Mike A", -1, {
		"MLB": {"job": "blitz", "gap": -1},
	}],
	"fire_zone_strong": ["Fire Zone Strong", 1, {
		"SLB": {"job": "blitz", "gap": 2},
		"MLB": {"job": "blitz", "gap": -1},
		"DT1": {"job": "drop", "to": "hook_mid_short"},
	}],
	"green_dog": ["Green Dog", 0, {
		"MLB": {"job": "green_dog", "target": "RB"},
	}],
	"nickel_edge": ["Nickel Edge", 0, {
		"SLB": {"job": "blitz"},
		"FS": {"job": "cover", "target": "H"},
	}],
	"sim_mike": ["Sim Mike", 1, {
		"MLB": {"job": "blitz", "gap": 1},
		"DT2": {"job": "drop", "to": "hook_mid_short"},
	}],
	"pro_dog": ["Pro Dog", 1, {
		"WLB": {"job": "blitz", "gap": -4}, "SLB": {"job": "blitz", "gap": 4},
		"DE1": {"job": "slant", "gap": -2}, "DE2": {"job": "slant", "gap": 2},
		"DT1": {"job": "penetrate", "gap": 1},
		"DT2": {"job": "loop", "gap": -1, "delay": 0.3, "behind": "DT1", "path": "loop"},
	}],
	"pro_snake": ["Pro Snake", 1, {
		"SS": {"job": "blitz", "gap": 4}, "SLB": {"job": "blitz", "gap": 3},
		"DE2": {"job": "slant", "gap": 2}, "DT2": {"job": "slant", "gap": 1},
		"FS": {"job": "cover", "target": "Y"},
	}],
	"pro_fox": ["Pro Fox", 1, {
		"MLB": {"job": "blitz", "gap": 1}, "FS": {"job": "blitz", "gap": -1},
		"DT1": {"job": "slant", "gap": -2}, "DT2": {"job": "slant", "gap": 2},
	}],
	"nickel_slash": ["Nickel Slash", 1, {
		"SS": {"job": "blitz", "gap": 4}, "MLB": {"job": "blitz", "gap": 3},
		"DE2": {"job": "slant", "gap": 2},
		"DT2": {"job": "slant", "gap": -1}, "DT1": {"job": "slant", "gap": -2},
		"FS": {"job": "cover", "target": "Y"},
	}],
}


## One built-in package, as a package of its own to change at will; empty for
## an id that is not one.
static func package(id: String) -> Dictionary:
	if not BUILT_IN.has(id):
		return {}
	var row: Array = BUILT_IN[id]
	return {"name": row[0], "toward": row[1], "men": (row[2] as Dictionary).duplicate(true)}


## Every built-in package, in the order they are offered.
static func built_in() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in BUILT_IN:
		out.append(package(id))
	return out


# ------------------------------------------------------------------ reading one in

## Sorts a package that has come from a file into what this version
## understands and what it does not: {"ok": the package, "rest": the rest}.
##
## `ok` always has a name, a side and its men, and holds only values that can
## be played as they stand. `rest` has the same shape and holds every value
## that was not understood, exactly as it was written, so that saving the file
## again loses nothing (see `whole`). A man whose job is not known, or who
## lacks the one thing his job needs, is in `rest` complete. A value that is
## left out or set aside is worked out on the field as if nobody had chosen.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {"ok": {}, "rest": raw}
	var ok := {"name": "", "toward": 0, "men": {}}
	var rest := {}
	for key: Variant in raw:
		var v: Variant = raw[key]
		if key is String and key == "name" and v is String:
			ok["name"] = v
		elif key is String and key == "toward" and _whole(v) and absi(int(v)) <= 1:
			ok["toward"] = int(v)
		elif key is String and key == "men" and v is Dictionary:
			var odd := {}
			for role: Variant in v:
				var man := _clean_man(role, v[role])
				if not (man["ok"] as Dictionary).is_empty():
					ok["men"][role] = man["ok"]
				if man["rest"] != null:
					odd[role] = man["rest"]
			if not odd.is_empty():
				rest["men"] = odd
		else:
			rest[key] = v
	return {"ok": ok, "rest": rest}


## What `clean` took apart, put back together as it is written to a file.
static func whole(ok: Dictionary, rest: Variant) -> Variant:
	if not rest is Dictionary:
		return rest if ok.is_empty() else ok.duplicate(true)
	var out := ok.duplicate(true)
	for key: Variant in rest:
		if key is String and key == "men" and rest[key] is Dictionary and out.get("men") is Dictionary:
			var odd: Dictionary = rest[key]
			for role: Variant in odd:
				if not out["men"].has(role):
					out["men"][role] = odd[role]
				elif odd[role] is Dictionary and out["men"][role] is Dictionary:
					# What was understood of a man is never written over by
					# what was not.
					(out["men"][role] as Dictionary).merge((odd[role] as Dictionary).duplicate(true), false)
		else:
			out[key] = rest[key]
	return out


## One man's part: {"ok": what was understood (empty = none of it), "rest":
## what was not, or null}.
static func _clean_man(role: Variant, raw: Variant) -> Dictionary:
	var known: bool = role is String and role in FC.DEF_ROLES and raw is Dictionary and raw.get("job") is String and raw["job"] in JOBS
	if not known:
		return {"ok": {}, "rest": raw}
	var job: String = raw["job"]
	var man := {"job": job}
	var odd := {}
	for key: Variant in raw:
		if key is String and key == "job":
			continue
		var v: Variant = raw[key]
		var good: Variant = _value(key, v, role) if key in KEYS[job] else null
		if good == null:
			odd[key] = v
		else:
			man[key] = good
	if (job == "drop" and not man.has("to")) or (job == "cover" and not man.has("target")):
		return {"ok": {}, "rest": raw}
	return {"ok": man, "rest": null if odd.is_empty() else odd}


## One value of a man's part as it is kept, or null when it makes no sense.
static func _value(key: String, v: Variant, role: String) -> Variant:
	match key:
		"gap":
			if is_gap(v):
				return int(v)
		"delay":
			if (v is float or v is int) and float(v) >= 0.0 and float(v) <= MAX_DELAY:
				return float(v)
		"behind":
			if v is String and v in FC.DEF_ROLES and v != role:
				return v
		"path":
			if v is String and v in PATHS:
				return v
		"to":
			if v is String and v != DefAssign.RUSH and DefAssign.is_valid(v):
				return v
		"target":
			if v is String and v in DefAssign.MAN_TARGETS:
				return v
	return null


static func _whole(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v) and float(v) == floorf(v))


## True for a gap a man can be sent to: one RushFront has a place for, on
## either side of the ball.
static func is_gap(v: Variant) -> bool:
	return _whole(v) and RushFront.GAP_X.has(absi(int(v)))


# ------------------------------------------------------------------ the two mirrors

## The package on the other side of the same call: the left end does what the
## right end did, the weak-side linebacker what the strong-side one did, and
## every gap and zone is the one across the ball.
static func mirror(pkg: Dictionary) -> Dictionary:
	return _turned(pkg, PAIRS)


## The package as it stands in a call that has been set to the other side (see
## DefPlayData.mirrored): there only the down linemen trade jobs, because
## everybody behind them has crossed the field himself. `swap` says which do.
static func flipped(pkg: Dictionary, swap: Dictionary = DefPlayData.SWAP) -> Dictionary:
	return _turned(pkg, swap)


static func _turned(pkg: Dictionary, swap: Dictionary) -> Dictionary:
	var out := pkg.duplicate(true)
	if pkg.is_empty():
		return out
	out["toward"] = -int(pkg.get("toward", 0))
	var men := {}
	var was: Dictionary = pkg.get("men", {})
	for role: String in was:
		var man: Dictionary = (was[role] as Dictionary).duplicate(true)
		if man.has("gap"):
			man["gap"] = -int(man["gap"])
		if man.has("behind"):
			man["behind"] = swap.get(man["behind"], man["behind"])
		if man.has("to"):
			man["to"] = DefAssign.other_side(man["to"])
		men[swap.get(role, role)] = man
	out["men"] = men
	return out


# ------------------------------------------------------------------ does it fit

## How long this man waits before he comes.
static func delay_of(man: Dictionary) -> float:
	match String(man.get("job", "")):
		"loop": return float(man.get("delay", LOOP_DELAY))
		"delay": return float(man.get("delay", LATE_DELAY))
	return float(man.get("delay", 0.0))


## And the way he goes.
static func path_of(man: Dictionary) -> String:
	return String(man.get("path", "loop" if man.get("job", "") == "loop" else "straight"))


static func on_line(spot: Vector2) -> bool:
	return spot.y <= RushFront.ON_LINE


## How many men rush in a set of assignments.
static func rushers(assign: Dictionary) -> int:
	var n := 0
	for role: String in assign:
		if assign[role].get("type", "") == "rush":
			n += 1
	return n


## Whether a package can be laid over a call. `spots` is where the defenders
## line up (DefPlayData.resolve). Returns {"ok", "why", "notes"}: `why` lists
## what makes it impossible, in plain words; `notes` what the package costs
## the call, which is the caller's to accept.
static func fit(pkg: Dictionary, play: DefPlayData, spots: Dictionary) -> Dictionary:
	var why: Array[String] = []
	var men: Dictionary = pkg.get("men", {})
	for role: String in FC.DEF_ROLES:
		if not men.has(role) or not spots.has(role):
			continue
		var man: Dictionary = men[role]
		var job := String(man.get("job", ""))
		var now := String(play.assign.get(role, {}).get("type", ""))
		var at: Vector2 = spots[role]
		if job in LINE_JOBS and not on_line(at):
			why.append("%s is off the line: only a man on it can %s." % [role, DOES[job]])
		if job == "loop":
			var behind := String(man.get("behind", ""))
			if behind == "" or behind == role or not spots.has(behind):
				why.append("%s has nobody to loop behind." % role)
			elif at.distance_to(spots[behind]) > BEHIND_REACH:
				why.append("%s is too far from %s to get round behind him." % [role, behind])
		if job == "drop" and now != "rush":
			why.append("%s does not rush in this call, so he cannot drop out of it." % role)
		if job == "green_dog" and now != "man" and String(man.get("target", "")) == "":
			why.append("%s covers nobody: a green dog needs a man to watch." % role)
		if man.has("gap") and not is_gap(man["gap"]):
			why.append("%s is sent to a gap that is not there." % role)
	var after := bake(play.assign, pkg)
	var n := rushers(after)
	if n < MIN_RUSH:
		why.append("Only %d would rush: a call needs %d." % [n, MIN_RUSH])
	elif n > MAX_RUSH:
		why.append("%d would rush: that leaves too few to cover." % n)
	return {"ok": why.is_empty(), "why": why, "notes": _notes(play.assign, after, spots)}


## What a package takes away from the call it is laid over.
static func _notes(before: Dictionary, after: Dictionary, spots: Dictionary) -> Array[String]:
	var notes: Array[String] = []
	var was := RushFront.assign(spots, before, {})
	var now := RushFront.assign(spots, after, {})
	var by_gap := {}
	for role: String in FC.DEF_ROLES:
		if now.has(role):
			var gap: int = now[role]["gap"]
			if by_gap.has(gap):
				notes.append("%s and %s both rush the %s." % [by_gap[gap], role, _gap_text(gap)])
			by_gap[gap] = role
	for role: String in FC.DEF_ROLES:
		if was.has(role) and not by_gap.has(was[role]["gap"]):
			notes.append("Nobody rushes the %s now." % _gap_text(was[role]["gap"]))
	for side: int in [-1, 1]:
		if _has_edge(was, side) and not _has_edge(now, side):
			notes.append("Nobody rushes outside on the %s: the quarterback can get out that way." % ("left" if side < 0 else "right"))
	for target: String in DefAssign.MAN_TARGETS:
		if _covers(before, target) and not _covers(after, target):
			notes.append("Nobody has %s." % target)
	if _deep(before) and not _deep(after):
		notes.append("Nobody is deep.")
	return notes


static func _gap_text(gap: int) -> String:
	if absi(gap) < RushFront.LETTERS.size():
		return RushFront.gap_name(gap)
	return "wide %s side" % ("left" if gap < 0 else "right")


static func _has_edge(front: Dictionary, side: int) -> bool:
	for role: String in front:
		if int(front[role]["gap"]) * side >= RushFront.EDGE_GAP:
			return true
	return false


static func _covers(assign: Dictionary, target: String) -> bool:
	for role: String in assign:
		if assign[role].get("type", "") == "man" and assign[role].get("target", "") == target:
			return true
	return false


static func _deep(assign: Dictionary) -> bool:
	for role: String in assign:
		if assign[role].get("type", "") == "zone" and assign[role].get("deep", false):
			return true
	return false


# ------------------------------------------------------------------ laying it over a call

## The call with the package laid over it, as a new call: the one given is not
## touched. `side` is the side it is wanted on, -1 or 1; a package drawn for
## the other side is mirrored first, and 0 takes it as drawn. The package, as
## it was laid, is kept in the new call's `stunt`.
static func apply(play: DefPlayData, pkg: Dictionary, side: int = 0) -> DefPlayData:
	var laid := pkg.duplicate(true)
	var toward := int(pkg.get("toward", 0))
	if toward != 0 and side != 0 and signi(side) != toward:
		laid = mirror(pkg)
	var out := play.copy()
	out.assign = bake(play.assign, laid)
	out.stunt = laid
	return out


## Everybody's assignment once the package is laid over them.
##   a rusher     {"type": "rush", "gap", "stunt": {"job", "delay", "behind", "path"}}
##   a green dog  his man assignment, with "stunt": {"job": "green_dog", "gap"}
##   a dropper    the zone or the man he drops to, with "dropper": true
##   a cover man  the man he is given
## A gap nobody chose is left out, to be worked out from where he stands.
static func bake(assign: Dictionary, pkg: Dictionary) -> Dictionary:
	var out := assign.duplicate(true)
	var men: Dictionary = pkg.get("men", {})
	for role: String in FC.DEF_ROLES:
		if not men.has(role):
			continue
		var man: Dictionary = men[role]
		var job := String(man.get("job", ""))
		var had: Dictionary = out.get(role, {})
		var gap := int(man.get("gap", 0))
		if job in RUSH_JOBS:
			var a := {"type": "rush"}
			if gap != 0:
				a["gap"] = gap
			if had.get("type", "") == "rush" and had.has("move"):
				a["move"] = had["move"]
			a["stunt"] = {"job": job, "delay": delay_of(man), "behind": String(man.get("behind", "")), "path": path_of(man)}
			out[role] = a
		elif job == "green_dog":
			var a := had.duplicate(true)
			if had.get("type", "") != "man":
				if String(man.get("target", "")) == "":
					continue
				a = {"type": "man", "target": man["target"]}
			a["stunt"] = {"job": job, "gap": gap}
			out[role] = a
		elif job == "drop" and man.has("to"):
			var a := DefAssign.build(man["to"])
			a["dropper"] = true
			out[role] = a
		elif job == "cover" and man.has("target"):
			out[role] = {"type": "man", "target": man["target"]}
	return out
