class_name PlayDraft
extends RefCounted
## Turns a play that comes with the game into an entry the play designer can
## open, as CustomPlaybook keeps the player's own ones, so it can be copied
## and changed.
##
## The designer draws from a list of routes and jobs, and some built-in plays
## are drawn by hand. Those get the nearest thing on the list, and `notes`
## says what is not quite the same.

const SAMPLES := 8               # how many places along two routes are compared
const SETTLE_COST := 2.0         # yards: a route that stops is not much like one that runs on
const SAME_ROUTE := 0.05         # yards: nearer than this they are the same route
const SIDE_X := 3.0              # yards from the middle: past this a zone has a side

## The runs that are drawn by hand, as the run builder would make them:
## [type, track, gap, blocking scheme].
const HAND_RUNS := {
	"singleback.inside_zone": ["handoff", "zone", 1, "inside_zone"],
	"singleback.outside_toss": ["toss", "sweep", 5, "toss"],
}


## {"entry", "notes"} for an offensive play. The entry is empty when the
## designer has no way to draw it.
static func from_play(p: PlayData) -> Dictionary:
	var entry := {
		"name": p.name, "formation": p.formation, "in": p.src, "positions": p.positions.duplicate(),
	}
	if p.group != "":
		entry["group"] = p.group
	var notes: Array[String] = []
	if not p.spec.is_empty():
		entry["spec"] = p.spec.duplicate(true)
		return {"entry": entry, "notes": notes}
	if HAND_RUNS.has(p.id):
		var h: Array = HAND_RUNS[p.id]
		var spec := RunPlays.empty_spec()
		spec["run"] = {"type": h[0], "carrier": p.carrier, "track": h[1], "gap": h[2]}
		spec["blocks"] = RunPlays.scheme(h[3], spec, p.positions)
		entry["spec"] = spec
		notes.append("The run and its blocks are the nearest ones in the designer.")
		return {"entry": entry, "notes": notes}
	if p.kind != "pass" or p.unit != "":
		return {"entry": {}, "notes": notes}
	var routes := {}
	var near: Array[String] = []
	for role: String in RouteLibrary.BUTTONS:
		var found := nearest_route(p.assign[role], role, p.positions)
		routes[role] = found["id"]
		if not found["same"]:
			near.append(role)
	entry["routes"] = routes
	entry["motion"] = p.motion.duplicate()
	if p.play_action:
		notes.append("The play fake is left out: Play action in the designer can put one back.")
	elif p.protection != "man":
		notes.append("The line blocks the usual way.")
	if not near.is_empty():
		notes.append("Nearest route in the designer for %s." % _listed(near))
	return {"entry": entry, "notes": notes}


## {"entry", "notes"} for a defensive call.
static func from_def(p: DefPlayData) -> Dictionary:
	var jobs: Dictionary = p.assign if p.base_assign.is_empty() else p.base_assign
	var notes: Array[String] = []
	var positions := p.positions.duplicate()
	var assigns := {}
	var gaps := {}
	var fits := p.fits.duplicate(true)
	var near: Array[String] = []
	var loose: Array[String] = []
	var theirs: Dictionary = Formations.singleback()
	for role: String in FC.DEF_ROLES:
		var job: Dictionary = jobs[role]
		match String(job["type"]):
			"man":
				assigns[role] = DefAssign.MAN_PREFIX + String(job["target"])
				# How far off his man he plays is where he stands in the designer.
				if p.align.has(role):
					var at: Vector2 = positions[role]
					var over: Vector2 = theirs[p.align[role]["over"]]
					positions[role] = Vector2(over.x, float(p.align[role]["depth"]))
					if not DefFormations.validate(positions).is_empty():
						positions[role] = Vector2(at.x, float(p.align[role]["depth"]))
					if not DefFormations.validate(positions).is_empty():
						positions[role] = at
			"zone":
				var found := nearest_zone(job)
				assigns[role] = found["id"]
				if not found["same"]:
					near.append(role)
				if p.align.has(role):
					loose.append(role)
				# A lineman who drops leaves no gap to him against a run.
				if job.get("dropper", false) and not fits.has(role):
					fits[role] = {"kind": "fold"}
			_:
				assigns[role] = DefAssign.RUSH
				if job.has("gap"):
					gaps[role] = int(job["gap"])
	var entry := {
		"name": p.name, "formation": p.formation, "in": p.src, "positions": positions, "assigns": assigns,
	}
	if p.group != "":
		entry["group"] = p.group
	var extra := {
		"box": p.box.duplicate(), "tech": p.tech.duplicate(), "gaps": gaps,
		"fits": fits, "place": p.place.duplicate(), "stunt": p.stunt.duplicate(true),
	}
	for k: String in extra:
		if not extra[k].is_empty():
			entry[k] = extra[k]
	if not near.is_empty():
		notes.append("Nearest zone in the designer for %s." % _listed(near))
	if not loose.is_empty():
		notes.append("%s will not follow the receivers' splits." % _listed(loose))
	if p.to_strength:
		notes.append("The front is not set to the strong side.")
	return {"entry": entry, "notes": notes}


## {"id", "same"}: the route on the designer's list most like this one.
static func nearest_route(a: Dictionary, role: String, positions: Dictionary) -> Dictionary:
	var allowed := RouteLibrary.allowed(role, positions)
	if String(a.get("route", "")) in allowed:
		return {"id": a["route"], "same": true}
	if not a.has("points"):
		return {"id": RouteLibrary.BLOCK, "same": a.get("type", "") == "pass_block"}
	var from: Vector2 = positions[role]
	var mine := _along(from, a["points"])
	var best := RouteLibrary.BLOCK
	var best_d := INF
	for id: String in allowed:
		var b := RouteLibrary.build(id, role, positions, RouteLibrary.BUTTONS[role])
		if not b.has("points"):
			continue
		var theirs := _along(from, b["points"])
		var d := 0.0
		for i in SAMPLES:
			d += mine[i].distance_to(theirs[i]) / SAMPLES
		if bool(a.get("settle", false)) != bool(b.get("settle", false)):
			d += SETTLE_COST
		if d < best_d:
			best_d = d
			best = id
	return {"id": best, "same": best_d < SAME_ROUTE}


## {"id", "same"}: the zone on the designer's list most like this one: as deep
## as it, on the same side, and with the same rules of its own.
static func nearest_zone(job: Dictionary) -> Dictionary:
	var at: Vector2 = job["at"]
	var like := DefAssign.match_like(job)
	if like != "":
		return {"id": like, "same": like == DefAssign.match_id(job)}
	var best := ""
	var best_d := INF
	for id: String in DefAssign.ZONES:
		var z := DefAssign.build(id)
		if z["deep"] != job["deep"] or z.has("carry") != job.has("carry") or z.has("max_depth") != job.has("max_depth"):
			continue
		var spot: Vector2 = z["at"]
		if absf(at.x) > SIDE_X and spot.x * at.x <= 0.0:
			continue
		var d := at.distance_to(spot)
		# One of the zones in between is only taken for itself.
		if id in DefAssign.BETWEEN:
			if d < SAME_ROUTE and is_equal_approx(DefAssign.ZONES[id][3], float(job["radius"])):
				return {"id": id, "same": true}
			continue
		if d < best_d:
			best_d = d
			best = id
	if best == "":
		return {"id": DefAssign.nearest_zone(at), "same": false}
	return {"id": best, "same": best_d < SAME_ROUTE and is_equal_approx(DefAssign.ZONES[best][3], float(job["radius"]))}


## A name for a copy of `name` that nothing in `list` has yet and that is not
## the built-in one's: "My Slants", then "My Slants 2".
static func copy_name(list: Array[Dictionary], name: String) -> String:
	var n := 1
	while true:
		var tail := "" if n == 1 else " %d" % n
		var out := ("My " + name).left(CustomPlaybook.MAX_NAME - tail.length()).strip_edges() + tail
		if not list.any(func(e: Dictionary) -> bool: return String(e["name"]).to_lower() == out.to_lower()):
			return out
		n += 1
	return name


## Evenly spaced places along a route, from where the man lines up to its end.
static func _along(from: Vector2, points: Array) -> Array[Vector2]:
	var path: Array[Vector2] = [from]
	path.append_array(points)
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	var out: Array[Vector2] = []
	for n in range(1, SAMPLES + 1):
		var left := length * n / SAMPLES
		var at := path[-1]
		for i in range(1, path.size()):
			var leg := path[i - 1].distance_to(path[i])
			if left <= leg and leg > 0.0:
				at = path[i - 1].lerp(path[i], left / leg)
				break
			left -= leg
		out.append(at)
	return out


static func _listed(names: Array[String]) -> String:
	if names.size() < 2:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]
