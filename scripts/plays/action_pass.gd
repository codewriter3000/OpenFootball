class_name ActionPass
extends RefCounted
## Passes thrown off a fake, or from a pocket that moves: sprint outs, keep
## passes, bootlegs and waggles, throwbacks and screens.
##
## A spec is plain data, like the one RunPlays builds from, so the designer
## and a saved playbook can hold it:
##   "pass":   {"action", "way", "fake"}: what the quarterback does, the side he
##             does it to (-1 or 1), and who he fakes a handoff to ("" = nobody)
##   "routes": role -> route id ("" = he blocks)
##   "fakes":  role -> the fake he carries out first (see RunBlocks.FAKES), as
##             a RunBlocks job, or {"block": "sell"} for a man who blocks a
##             moment and then goes
##   "blocks": role -> {"block", "way"}, for everybody without a route
##   "motion": as in RunPlays

const ACTIONS := ["drop", "sprint", "keep", "boot", "solid", "quick", "throwback"]
const LABELS := {
	"drop": "Drop back", "sprint": "Sprint out", "keep": "Keep pass", "boot": "Bootleg / waggle",
	"solid": "Fake and set up", "quick": "One step and throw", "throwback": "Sprint and throw back",
}
const HELP := {
	"drop": "Straight back behind the guard.",
	"sprint": "Out behind the tackle on the run, to throw it or tuck it away.",
	"keep": "Rides the back, keeps it and comes out on the same side as the fake.",
	"boot": "Fakes one way and rolls all the way out on the other, behind any guard who pulls.",
	"solid": "Starts away from the fake, then stops behind the line and throws.",
	"quick": "One step out from the center and it is gone.",
	"throwback": "Sprints one way and gets deep, for a throw back to the other.",
}
## What a lineman, or a man kept in to help, may do.
const LINE := ["cup", "fire", "fan", "drop", "pull", "screen"]
const BACK := ["middle", "edge", "screen"]
const BLOCK_LABELS := {
	"cup": "Step and cup", "fire": "Fire out, then set", "fan": "Set outside", "drop": "Drop and set",
	"pull": "Pull and lead", "screen": "Block, then release for a screen",
	"middle": "Step up in the middle", "edge": "Block the edge",
	"stalk": "Block the man over him",
}
const BLOCK_HELP := {
	"cup": "Steps to the ball and sets the pocket.",
	"fire": "Comes off the ball as if it were a run, then protects.",
	"fan": "Sets to the outside, to open up the middle.",
	"drop": "Gives ground straight away.",
	"pull": "Pulls out in front of the quarterback and takes the first man off the edge.",
	"screen": "Blocks for a count, lets his man go and leads the screen.",
	"middle": "Steps up for whoever comes through the middle.",
	"edge": "Takes the first man outside the tackle.",
	"stalk": "Gets his hands on the nearest defender, for a teammate who catches it behind him.",
}
const SIDED := ["fire", "pull", "screen", "middle", "edge"]
const SELL := "sell"
const SELL_TIME := 0.6           # as a share of ChipRelease.LEFT


static func is_spec(spec: Dictionary) -> bool:
	return spec.has("pass")


## Any spec there is, checked or built by whichever of the two it is for.
static func check_any(positions: Dictionary, spec: Dictionary) -> Array[String]:
	return check(positions, spec) if is_spec(spec) else RunPlays.check(positions, spec)


static func build_any(name: String, formation: String, positions: Dictionary, spec: Dictionary) -> PlayData:
	return build(name, formation, positions, spec) if is_spec(spec) else RunPlays.build(name, formation, positions, spec)


static func empty_spec() -> Dictionary:
	return {
		"pass": {"action": "keep", "way": 1, "fake": "RB"},
		"routes": {}, "fakes": {}, "blocks": {}, "motion": {},
	}


static func in_backfield(role: String, at: Dictionary) -> bool:
	return RunPlays._in_backfield(role, at)


static func fake_label(id: String) -> String:
	if id == "":
		return "No fake"
	return "Fake a block" if id == SELL else RunBlocks.label(id)


## The fakes he may carry out from where he is at the snap.
static func fakes_for(role: String, at: Dictionary) -> Array[String]:
	var out: Array[String] = [""]
	if in_backfield(role, at):
		for id: String in RunBlocks.FAKES:
			if id != "fake":
				out.append(id)
	elif RouteLibrary.is_attached(role, at):
		out.append(SELL)
	return out


## The blocks he may be given. A man split wide can only block out there.
static func blocks_for(role: String, at: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if role in FC.OL_ROLES:
		out.assign(LINE)
	elif in_backfield(role, at):
		out.assign(BACK)
	elif RouteLibrary.is_attached(role, at):
		out.assign(["cup", "edge", "screen"])
	else:
		out.assign(["stalk"])
	return out


## The routes he may run. Any back has the running back's list as well.
static func routes_for(role: String, at: Dictionary) -> Array[String]:
	var out := RouteLibrary.allowed(role, at)
	out.erase(RouteLibrary.BLOCK)
	if role != "RB" and in_backfield(role, at):
		for id: String in RouteLibrary.BACK_ONLY:
			if id not in out:
				out.append(id)
	return out


static func check(positions: Dictionary, spec: Dictionary) -> Array[String]:
	var errs := Formations.validate(positions)
	if not errs.is_empty():
		return errs
	var how: Dictionary = spec.get("pass", {})
	var action: String = how.get("action", "")
	var to: String = how.get("fake", "")
	if action not in ACTIONS or int(how.get("way", 0)) not in [-1, 1]:
		errs.append("Pick what the quarterback does, and which way.")
		return errs
	errs.append_array(RunPlays.check_motion(spec.get("motion", {}), positions))
	if not errs.is_empty():
		return errs
	var at := RunPlays.spots(positions, spec.get("motion", {}))
	if action == "boot" and to == "":
		errs.append("A bootleg starts with a fake: pick somebody to fake to.")
	if to != "" and (to not in Formations.ELIGIBLE or not in_backfield(to, at)):
		errs.append("Pick somebody in the backfield to fake to.")
	var out := 0
	for role: String in FC.OFF_ROLES:
		if role == "QB":
			continue
		var fake: Dictionary = spec.get("fakes", {}).get(role, {})
		if not fake.is_empty() and String(fake.get("block", "")) not in fakes_for(role, at):
			errs.append("%s cannot carry out that fake from there." % role)
		var id: String = spec.get("routes", {}).get(role, "")
		if id != "":
			out += 1
			if role in FC.OL_ROLES or id not in routes_for(role, at):
				errs.append("%s cannot run %s from there. Pick another route." % [role, RouteLibrary.label(id).to_lower()])
			continue
		var b: String = spec.get("blocks", {}).get(role, {}).get("block", "")
		if b == "" and role not in FC.OL_ROLES:
			errs.append("Pick a route or a block for %s." % role)
		elif b != "" and b not in blocks_for(role, at):
			errs.append("%s cannot do that block from there. Pick another." % role)
	if out == 0:
		errs.append("Send at least one player on a route.")
	return errs


## The play. The caller has checked that it is legal; a man without a job in
## a draft simply has none.
static func build(name: String, formation: String, positions: Dictionary, spec: Dictionary) -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = formation
	p.positions = positions.duplicate()
	p.spec = spec.duplicate(true)
	var m: Dictionary = spec.get("motion", {})
	if not m.is_empty() and Motions.LABELS.has(m.get("kind", "")):
		p.motion = Motions.build(m["kind"], m["role"], positions, float(m.get("x", INF)))
	var at := RunPlays.spots(positions, m)
	var how: Dictionary = spec["pass"]
	var action: String = how["action"]
	var way := signf(float(how["way"]))
	var to: String = how.get("fake", "")
	var qb: Vector2 = positions["QB"]

	p.qb_spot = _spot(action, way, qb)
	p.qb_drop = p.qb_spot.y if p.qb_spot != Vector2.ZERO else -7.6
	p.assign["QB"] = {"type": "qb_pass"}
	if to != "" and at.has(to):
		# The side the fake goes to: a bootleg comes out on the other one.
		var s := -way if action in ["boot", "solid"] else way
		p.play_action = true
		p.carrier = to
		p.fake_time = 0.55 if action == "quick" else 0.95
		p.assign["QB"] = {"type": "qb_pa", "mesh": RunPlays._mesh("handoff", at[to], qb, s), "fake": s}
		if action == "boot":
			p.protection = "naked"

	for role: String in FC.OFF_ROLES:
		if role == "QB":
			continue
		var fake: Dictionary = spec.get("fakes", {}).get(role, {})
		if fake.is_empty() and role == to:
			fake = RunBlocks.job("fake_dive", int(p.assign["QB"].get("fake", way)))
		var id: String = spec.get("routes", {}).get(role, "")
		if id != "":
			p.assign[role] = _route(id, role, at, fake)
			continue
		var job: Dictionary = spec.get("blocks", {}).get(role, {})
		if job.is_empty() and role in FC.OL_ROLES:
			job = {"block": "cup", "way": 0}
		if not job.is_empty():
			p.assign[role] = _block(job, role, at, fake, way)
			if job["block"] == "pull" and p.protection == "naked":
				p.protection = "boot"
	p.blurb = _blurb(action, way, to)
	return p


## Where the quarterback sets up. A bootleg has no such place: he keeps going.
static func _spot(action: String, way: float, qb: Vector2) -> Vector2:
	var back := 0.0 if qb.y > -3.0 else qb.y + 1.8
	match action:
		"boot": return Vector2.ZERO
		"sprint": return Vector2(way * 4.6, minf(-7.0, -5.5 + back))
		"keep": return Vector2(way * 4.8, minf(-6.3, -4.5 + back))
		"solid": return Vector2(way * 2.4, minf(-7.2, -5.0 + back))
		"quick": return Vector2(way * 0.6, minf(-3.9, -2.4 + back))
		"throwback": return Vector2(way * 3.2, minf(-9.0, -6.5 + back))
	return Vector2(way * 0.4, minf(-8.0, -5.5 + back))


static func _route(id: String, role: String, at: Dictionary, fake: Dictionary) -> Dictionary:
	var button: int = RouteLibrary.BUTTONS[role]
	if fake.is_empty():
		return RouteLibrary.build(id, role, at, button)
	if fake["block"] == SELL:
		var held := RouteLibrary.build(id, role, at, button)
		held["chip"] = SELL_TIME
		return held
	# The route starts where the fake leaves him.
	var pts := _fake_path(fake, at[role])
	var from := at.duplicate()
	if not pts.is_empty():
		from[role] = pts[-1]
	var a := RouteLibrary.build(id, role, from, button)
	a.erase("chip")                 # the fake has held him up already
	for i in range(pts.size() - 1, -1, -1):
		(a["points"] as Array).push_front(pts[i])
	return a


## A fake as far as the line: past it he would be a lineman downfield.
static func _fake_path(fake: Dictionary, from: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for v: Vector2 in RunPlays.fake_path(fake["block"], from, float(fake.get("way", 0)), int(fake.get("gap", 0))):
		if v.y > -1.2:
			break
		out.append(v)
	return out


static func _block(job: Dictionary, role: String, at: Dictionary, fake: Dictionary, qb_way: float) -> Dictionary:
	var kind: String = job["block"]
	if kind == "stalk":
		return {"type": "stalk"}
	var w := signf(float(job.get("way", 0)))
	var side := signf((at[role] as Vector2).x)
	var a := {"type": "pass_block", "set": kind, "way": w}
	match kind:
		"pull":
			if w == 0.0:
				a["way"] = qb_way
		"screen":
			if w == 0.0:
				a["way"] = -qb_way
			# They fan out in front of it, the widest of them the furthest out.
			a["wide"] = clampf(6.5 + (at[role] as Vector2).x * float(a["way"]) * 0.8, 4.0, 9.5)
		"middle":
			a["spot"] = Vector2(w * 1.4, -3.9)
		"edge":
			if w == 0.0:
				a["way"] = side if side != 0.0 else qb_way
			a["spot"] = Vector2(float(a["way"]) * 4.5, -2.8)
	if fake.is_empty() or fake["block"] == SELL or role in FC.OL_ROLES:
		return a
	var pts := _fake_path(fake, at[role])
	return {"type": "fake", "path": pts} if not pts.is_empty() else a


static func _blurb(action: String, way: float, to: String) -> String:
	var side := "right" if way > 0.0 else "left"
	var out: String = {
		"drop": "The quarterback drops straight back.",
		"sprint": "The quarterback sprints out to the %s." % side,
		"keep": "The quarterback keeps it and comes out to the %s." % side,
		"boot": "The quarterback rolls out to the %s, away from the fake." % side,
		"solid": "The quarterback sets up to the %s of the ball." % side,
		"quick": "One step and throw.",
		"throwback": "The quarterback sprints %s and throws back." % side,
	}.get(action, "")
	return out if to == "" else "Fake to %s. %s" % [to, out]
