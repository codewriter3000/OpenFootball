class_name RunPlays
extends RefCounted
## Builds running plays, option plays and RPOs from a short description, for
## the built-in playbook and the play designer alike. The description ("spec"):
##
##   run      {"type": a TYPES id, "carrier": role, "track": a TRACKS id,
##             "gap": 1 to 4, or 5 for outside; negative on the left}
##   blocks   role -> a RunBlocks job, for everybody without something better to do
##   option   {} or {"kind": an OPTIONS id, "read": a READS id or "", "pitch": role or ""}
##   routes   role -> RouteLibrary id, for the men an RPO can be thrown to
##   motion   {} or {"role", "kind": a Motions id, "x": where he ends up}

const TYPES := ["handoff", "toss", "draw", "sneak", "qb_run", "jet", "qb_counter"]
const TYPE_LABELS := {
	"handoff": "Handoff", "toss": "Toss", "draw": "Draw", "sneak": "Sneak",
	"qb_run": "Quarterback run", "jet": "Jet sweep", "qb_counter": "Fake and keep",
}
const TRACKS := ["dive", "zone", "stretch", "counter", "sweep", "belly", "reverse"]
const TRACK_LABELS := {
	"dive": "Straight", "zone": "Zone", "stretch": "Stretch", "counter": "Counter step", "sweep": "Sweep",
	"belly": "Belly", "reverse": "Inside reverse",
}
## What the quarterback does once he has handed it off.
const AFTERS := ["", "boot", "keep", "option"]
const AFTER_LABELS := {
	"": "Watches it", "boot": "Fakes a bootleg away", "keep": "Fakes a keep pass", "option": "Fakes the option",
}
const KEEP_BUTTON := 1           # A / Cross keeps the ball, so nobody can be thrown to with it
const OPTIONS := ["handoff", "pitch", "rpo", "rpo_keep"]
const OPTION_LABELS := {
	"handoff": "Hand off or keep", "pitch": "Pitch or keep", "rpo": "Run or pass (RPO)",
	"rpo_keep": "RPO with a keeper",
}
const READS := {
	"edge_left": "Left end", "edge_right": "Right end",
	"tackle_left": "Left tackle", "tackle_right": "Right tackle",
	"backer_left": "Left linebacker", "backer_right": "Right linebacker",
}

## Scheme id -> [label, run type, track, gap].
const SCHEMES := {
	"inside_zone": ["Inside Zone", "handoff", "zone", 1],
	"outside_zone": ["Outside Zone", "handoff", "stretch", 4],
	"split_zone": ["Split Zone", "handoff", "zone", 1],
	"duo": ["Duo", "handoff", "dive", 1],
	"power": ["Power", "handoff", "dive", 3],
	"counter": ["Counter", "handoff", "counter", 3],
	"trap": ["Trap", "handoff", "dive", -1],
	"iso": ["Iso", "handoff", "dive", 2],
	"sweep": ["Sweep", "handoff", "sweep", 5],
	"pin_pull": ["Pin and Pull", "handoff", "stretch", 3],
	"toss": ["Toss", "toss", "sweep", 5],
	"draw": ["Draw", "draw", "dive", 1],
	"sneak": ["Sneak", "sneak", "dive", 1],
}


static func other_side(read: String) -> String:
	return read.replace("left", "@").replace("right", "left").replace("@", "right")


static func is_rpo(spec: Dictionary) -> bool:
	return String(spec.get("option", {}).get("kind", "")) in ["rpo", "rpo_keep"]


static func empty_spec() -> Dictionary:
	return {"run": {"type": "handoff", "carrier": "RB", "track": "zone", "gap": 1}, "blocks": {}, "option": {}, "routes": {}, "motion": {}}


## Everybody's place at the snap, with the motion (if any) over.
static func spots(positions: Dictionary, motion: Dictionary) -> Dictionary:
	if motion.is_empty() or not Motions.LABELS.has(motion.get("kind", "")) or not positions.has(motion.get("role", "")):
		return positions
	var out := positions.duplicate()
	var path: Array = Motions.build(motion["kind"], motion["role"], positions, float(motion.get("x", INF)))["path"]
	out[motion["role"]] = path[path.size() - 1]
	return out


## What somebody does on this play besides blocking: "carry", "quarterback",
## "pitch", "route", or "" when he needs a block.
static func duty(role: String, spec: Dictionary) -> String:
	if role == "QB":
		return "quarterback"
	var opt: Dictionary = spec.get("option", {})
	if opt.get("kind", "") == "pitch":
		return "pitch" if opt.get("pitch", "") == role else ""
	if spec["run"]["carrier"] == role:
		return "carry"
	if spec["run"].get("via", "") == role:
		return "exchange"
	if is_rpo(spec) and String(spec["routes"].get(role, "")) != "":
		return "route"
	return ""


# ------------------------------------------------------------------ schemes

## The blocks of a built-in scheme for this formation, going toward `way`.
static func scheme(id: String, spec: Dictionary, positions: Dictionary) -> Dictionary:
	var at := spots(positions, spec.get("motion", {}))
	var s := 1 if int(spec["run"]["gap"]) >= 0 else -1
	var pt := "RT" if s > 0 else "LT"
	var pg := "RG" if s > 0 else "LG"
	var bg := "LG" if s > 0 else "RG"
	var bt := "LT" if s > 0 else "RT"
	# Who else is close enough to matter: a man in the backfield to lead, and
	# whoever is next to the line on each side.
	var lead := ""
	var near := ""
	var far := ""
	var jobs := {}
	for role: String in Formations.ELIGIBLE:
		if duty(role, spec) != "":
			continue
		if not RouteLibrary.is_attached(role, at):
			jobs[role] = RunBlocks.job("stalk")
		elif RunBlocks.allowed(role, at) == RunBlocks.allowed("RB", {"RB": Vector2(0, -6)}):
			if lead == "":
				lead = role
			else:
				jobs[role] = RunBlocks.job("fake")
		elif (at[role] as Vector2).x * s > 0.0:
			if near == "":
				near = role
			else:
				# An end and a wing on the same side: the end has the block.
				var wing := role if (at[role] as Vector2).y < (at[near] as Vector2).y else near
				near = near if wing == role else role
				jobs[wing] = RunBlocks.job("down", -s)
		elif far == "":
			far = role
		else:
			var wing := role if (at[role] as Vector2).y < (at[far] as Vector2).y else far
			far = far if wing == role else role
			jobs[wing] = RunBlocks.job("cutoff")
	var j := func(role: String, block: String, way: int = 0, gap: int = 0) -> void:
		if role != "":
			jobs[role] = RunBlocks.job(block, way * s, gap * s)
	match id:
		"outside_zone":
			for r: String in [pt, pg, "C", near]:
				j.call(r, "reach")
			for r: String in [bg, bt, far]:
				j.call(r, "scoop")
			j.call(lead, "lead")
		"split_zone":
			for r: String in [pt, pg, "C", bg, bt, near, far]:
				j.call(r, "zone")
			var across := lead if lead != "" else (near if near != "" else far)
			j.call(across, "sift", -1 if across != far else 1)
		"duo":
			j.call(bg, "combo", 1)
			j.call("C", "drive")
			j.call(pg, "drive")
			j.call(pt, "combo", -1)
			for r: String in [bt, near, far]:
				j.call(r, "drive")
			j.call(lead, "lead")
		"power":
			j.call(pg, "drive")
			j.call("C", "down", -1)
			j.call(bg, "pull", 1)
			j.call(bt, "hinge")
			j.call(far, "hinge")
			j.call(lead, "kick", 1)
			if near != "":
				j.call(pt, "combo", -1)
				j.call(near, "down" if lead != "" else "out", -1 if lead != "" else 1)
			else:
				j.call(pt, "combo" if lead != "" else "out", -1 if lead != "" else 1)
		"counter":
			for r: String in [pt, pg, "C", near]:
				j.call(r, "down", -1)
			j.call(bg, "kick", 1)
			j.call(bt, "pull", 1)
			j.call(far, "hinge")
			j.call(lead, "sift", -1)
		"trap":
			j.call(pg, "leave")
			j.call("C", "down", -1)
			j.call(bg, "trap", 1)
			j.call(bt, "scoop")
			j.call(pt, "climb")
			j.call(near, "out")
			j.call(far, "scoop")
			j.call(lead, "sift", 1)
		"iso":
			j.call(bg, "combo", 1)
			j.call("C", "drive")
			j.call(pg, "drive")
			j.call(pt, "out", 1)
			j.call(near, "out", 1)
			j.call(bt, "drive")
			j.call(far, "drive")
			j.call(lead, "lead")
		"sweep":
			j.call(pg, "kick", 1)
			j.call(bg, "pull", 1)
			j.call("C", "scoop")
			j.call(pt, "down" if near == "" else "drive", -1 if near == "" else 0)
			j.call(near, "down", -1)
			j.call(bt, "scoop")
			j.call(far, "scoop")
			j.call(lead, "log", 1)
		"pin_pull":
			j.call(near, "down", -1)
			j.call(pt, "down" if near != "" else "reach", -1 if near != "" else 1)
			j.call(pg, "kick", 1)
			j.call("C", "pull", 1)
			for r: String in [bg, bt, far]:
				j.call(r, "scoop")
			j.call(lead, "kick", 1)
		"toss":
			j.call(near, "reach")
			j.call(pt, "pull", 1)
			j.call(pg, "reach")
			j.call("C", "reach")
			for r: String in [bg, bt, far]:
				j.call(r, "scoop")
			j.call(lead, "log", 1)
		"draw":
			for r: String in [pt, pg, "C", bg, bt, near, far]:
				j.call(r, "draw")
			j.call(lead, "lead")
		"sneak":
			j.call("C", "drive")
			j.call(pg, "combo", -1)
			j.call(bg, "combo", 1)
			for r: String in [pt, bt, near, far]:
				j.call(r, "drive")
			j.call(lead, "fake")
		_:
			for r: String in [pt, pg, "C", bg, bt, near, far]:
				j.call(r, "zone")
			j.call(lead, "lead")
	return jobs


# ------------------------------------------------------------------ checking

## Plain-language problems with a run; empty means it can be saved.
static func check(positions: Dictionary, spec: Dictionary) -> Array[String]:
	var errs := Formations.validate(positions)
	if not errs.is_empty():
		return errs
	var run: Dictionary = spec["run"]
	var type: String = run.get("type", "")
	var who: String = run.get("carrier", "")
	var gap := int(run.get("gap", 0))
	if type not in TYPES or run.get("track", "") not in TRACKS or gap == 0 or absi(gap) > RunBlocks.OUTSIDE or who not in Formations.ELIGIBLE + ["QB"]:
		errs.append("Pick who carries the ball, how and where.")
		return errs
	var m: Dictionary = spec.get("motion", {})
	errs.append_array(check_motion(m, positions))
	if not errs.is_empty():
		return errs
	var at := spots(positions, m)
	var opt: Dictionary = spec.get("option", {})
	var kind: String = opt.get("kind", "")
	var under := (positions["QB"] as Vector2).y > -3.0
	if kind != "pitch":
		if type in ["sneak", "qb_run", "qb_counter"] and who != "QB":
			errs.append("The quarterback keeps it on this one: make him the carrier.")
		elif type == "sneak" and not under:
			errs.append("The quarterback has to be under center to sneak it.")
		elif type in ["handoff", "toss", "jet"] and who == "QB":
			errs.append("Pick somebody to give the ball to.")
		elif type == "jet":
			if m.get("role", "") != who or m.get("kind", "") != "jet":
				errs.append("%s has to be in jet motion to take the jet sweep." % who)
			elif signf(gap) == signf((positions[who] as Vector2).x):
				errs.append("%s is running the other way: pick a hole on the far side." % who)
		elif who != "QB" and not _in_backfield(who, at) and not (run["track"] == "reverse" and RouteLibrary.is_attached(who, at)):
			errs.append("%s has to be in the backfield to take it." % who)
		elif run["track"] == "reverse" and signf(gap) == signf((at[who] as Vector2).x):
			errs.append("%s is on that side already: pick a hole on the far side for a reverse." % who)
	var via: String = run.get("via", "")
	if String(run.get("after", "")) not in AFTERS:
		errs.append("Pick what the quarterback does after the handoff.")
	if via != "" and kind != "":
		errs.append("An option has no second handoff.")
	elif via != "":
		if type != "handoff":
			errs.append("Only a handoff can change hands twice.")
		elif via not in Formations.ELIGIBLE or via == who or not _in_backfield(via, at):
			errs.append("Pick another man in the backfield to take the first handoff.")
	if kind != "":
		if kind not in OPTIONS:
			errs.append("Pick a kind of option.")
		elif kind != "pitch" and type not in ["handoff", "jet"]:
			errs.append("This option starts with a handoff.")
		if String(opt.get("read", "")) != "" and not READS.has(opt["read"]):
			errs.append("Pick a defender to read.")
		if kind == "pitch":
			var man: String = opt.get("pitch", "")
			if man not in Formations.ELIGIBLE or not (_in_backfield(man, at) or (m.get("role", "") == man and m.get("kind", "") == "orbit")):
				errs.append("Pick a pitch man in the backfield, or one in orbit motion.")
	if is_rpo(spec):
		var any := false
		for role: String in spec["routes"]:
			var id: String = spec["routes"][role]
			if id == "" or duty(role, spec) != "route":
				continue
			if id == RouteLibrary.BLOCK or id not in RouteLibrary.allowed(role, at):
				errs.append("%s cannot run %s from there. Pick another route." % [role, RouteLibrary.label(id).to_lower()])
			any = true
		if not any:
			errs.append("Send at least one player on a route.")
	for role: String in FC.OFF_ROLES:
		if duty(role, spec) != "":
			continue
		var a: Dictionary = spec["blocks"].get(role, {})
		if a.is_empty():
			errs.append("Pick a block for %s." % role)
		elif not RunBlocks.is_valid(a):
			errs.append("%s has a block this version does not know. Pick another." % role)
		elif a["block"] not in RunBlocks.allowed(role, at):
			errs.append("%s cannot use %s from there. Pick another block." % [role, RunBlocks.label(a["block"]).to_lower()])
	return errs


## Problems with a motion described as {"role", "kind", "x"}.
static func check_motion(m: Dictionary, positions: Dictionary) -> Array[String]:
	var none: Array[String] = []
	if m.is_empty():
		return none
	if m.get("role", "") not in Formations.ELIGIBLE or m.get("kind", "") not in Motions.KINDS:
		none.append("Pick a player and a kind of motion.")
		return none
	return Motions.check(Motions.build(m["kind"], m["role"], positions, float(m.get("x", INF))), positions)


static func _in_backfield(role: String, at: Dictionary) -> bool:
	var v: Vector2 = at[role]
	return v.y < -2.4 and absf(v.x) <= Formations.ATTACHED_X


# ------------------------------------------------------------------ building

## The play. The caller has checked that it is legal; anybody left without a
## job (a draft in the designer) simply has none.
static func build(name: String, formation: String, positions: Dictionary, spec: Dictionary) -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = formation
	p.positions = positions.duplicate()
	p.guided = true
	p.spec = spec.duplicate(true)
	var run: Dictionary = spec["run"]
	var opt: Dictionary = spec.get("option", {})
	var kind: String = opt.get("kind", "")
	p.kind = "rpo" if is_rpo(spec) else "run"
	var m: Dictionary = spec.get("motion", {})
	if not m.is_empty() and Motions.LABELS.has(m.get("kind", "")):
		p.motion = Motions.build(m["kind"], m["role"], positions, float(m.get("x", INF)))
	var at := spots(positions, m)
	var qb: Vector2 = positions["QB"]
	var gap := int(run["gap"])
	var s := signf(gap)
	var hole := RunBlocks.gap_x(gap)
	p.qb_drop = qb.y
	p.aim_x = hole
	p.carrier = run["carrier"]
	p.pass_look = run["type"] == "draw"
	if kind != "":
		p.option = {"kind": kind, "read": opt.get("read", ""), "pitch": opt.get("pitch", "") if kind == "pitch" else ""}

	for role: String in FC.OFF_ROLES:
		match duty(role, spec):
			"route":
				var button: int = RouteLibrary.BUTTONS[role]
				if kind == "rpo_keep" and button == KEEP_BUTTON:
					button = RouteLibrary.BUTTONS.get(run["carrier"], 4)        # the runner has no use for his
				p.assign[role] = RouteLibrary.build(spec["routes"][role], role, at, button)
			"":
				var a: Dictionary = spec["blocks"].get(role, {})
				if not a.is_empty():
					p.assign[role] = _block(role, a, at, qb)

	if kind == "pitch":
		p.carrier = "QB"
		var keep: Array[Vector2] = [Vector2(s * 2.4, qb.y + 0.8), Vector2(s * 5.2, -2.6), Vector2(s * 6.6, 0.8), Vector2(s * 6.8, 10.0)]
		if qb.y > -3.0:
			keep[0] = Vector2(s * 2.2, -3.0)
		p.aim_x = s * 6.6
		p.assign["QB"] = {"type": "qb_option", "path": keep}
		if opt.get("pitch", "") in Formations.ELIGIBLE:
			p.assign[opt["pitch"]] = {"type": "pitch", "side": s}
		p.blurb = "%s keeps it or pitches to %s, to the %s." % ["The quarterback", opt.get("pitch", "nobody"), _side(s)]
		return p

	var who: String = run["carrier"]
	var type: String = run["type"]
	if who == "QB":
		var delay := 0.85 if type == "draw" else 0.0
		var pts := _path(type, run["track"], qb, qb, hole, s)
		p.assign["QB"] = {"type": "qb_run", "path": pts, "delay": delay}
		if delay > 0.0:
			p.assign["QB"]["path"].push_front(Vector2(0.0, qb.y - 1.4))
		if type == "qb_counter":
			# He shows the ball to a back on the far side and brings it back.
			p.assign["QB"]["delay"] = 0.6
			p.assign["QB"]["path"].push_front(Vector2(-s * 0.6, minf(qb.y - 1.6, -3.4)))
		p.blurb = "Quarterback %s, %s." % [TYPE_LABELS[type].to_lower().replace("quarterback run", "keeps it"), RunBlocks.gap_label(gap).to_lower()]
		return p

	var from: Vector2 = at[who]
	var mesh := _mesh(type, from, qb, s)
	var carry := {"type": "run", "path": _path(type, run["track"], from, qb, hole, s)}
	match type:
		"toss":
			p.assign["QB"] = {"type": "qb_toss", "to": Vector2(s * 1.2, minf(qb.y - 0.2, -2.8))}
		"draw":
			p.assign["QB"] = {"type": "qb_handoff", "mesh": Vector2(-signf(from.x + 0.01) * 0.2, qb.y - 0.8), "delay": 0.5}
			carry["wait"] = 0.35
			carry["gate"] = 1
			if qb.y < -3.0:
				(carry["path"] as Array)[0] = Vector2(signf(from.x) * 0.5 if absf(from.x) > 0.3 else 0.4, qb.y - 0.3)
		_:
			p.assign["QB"] = {"type": "qb_handoff", "mesh": mesh}
			carry["gate"] = 2 if run["track"] == "counter" and type == "handoff" else 1
			if type == "handoff" and qb.y < -3.0:
				carry["wait"] = 0.12        # the snap has to get there first
	p.assign[who] = carry
	p.blurb = "%s to %s, %s." % [TYPE_LABELS[type], who, RunBlocks.gap_label(gap).to_lower()]
	var via: String = run.get("via", "")
	if type == "handoff" and via in Formations.ELIGIBLE and via != who:
		# The first man takes it going away from the hole and gives it back inside.
		var first := Vector2(-s * 0.5, minf(qb.y - 2.0, -3.8))
		p.assign["QB"] = {"type": "qb_handoff", "mesh": first, "via": via}
		p.assign[via] = {"type": "via", "gate": 1, "path": [Vector2(-s * 0.3, first.y), Vector2(-s * 2.4, first.y - 0.3), Vector2(-s * 5.5, -4.4), Vector2(-s * 8.0, -2.6)]}
		var side := at[who].x as float
		carry["path"] = [Vector2(-s * maxf(2.6, minf(absf(side), 3.4)), -3.0), Vector2(s * 0.4, -3.1), Vector2(hole, 0.5), Vector2(hole + s * 0.3, 10.0)]
		carry["gate"] = 1
		carry["wait"] = 0.2
		p.blurb = "%s takes it one way and hands it to %s coming back, %s." % [via, who, RunBlocks.gap_label(gap).to_lower()]
	match String(run.get("after", "")) if kind == "" else "":
		"boot":
			p.assign["QB"]["after"] = [Vector2(-s * 2.6, minf(qb.y, -4.2)), Vector2(-s * 6.0, -5.5), Vector2(-s * 9.0, -5.0)]
		"keep":
			p.assign["QB"]["after"] = [Vector2(s * 2.5, -5.6), Vector2(s * 6.0, -5.5), Vector2(s * 9.0, -4.5)]
		"option":
			p.assign["QB"]["after"] = [Vector2(s * 3.0, -3.2), Vector2(s * 6.0, -2.4), Vector2(s * 6.8, 0.8)]
	if kind != "":
		var read: String = opt.get("read", "")
		var rs := -s if read == "" else (-1.0 if read.ends_with("left") else 1.0)
		var keep: Array[Vector2] = []
		if rs == s:
			# He is reading the man in front of the back: he keeps it inside him.
			keep = [Vector2(s * 1.2, qb.y + 0.8), Vector2(s * 2.3, 0.0), Vector2(s * 2.6, 10.0)]
		else:
			keep = [Vector2(rs * 2.6, qb.y - 0.5), Vector2(rs * 6.0, minf(qb.y + 1.4, -3.0)), Vector2(rs * 7.8, 0.8), Vector2(rs * 8.0, 10.0)]
		p.assign["QB"] = {"type": "qb_option", "mesh": mesh, "path": keep}
		if type == "handoff" and qb.y < -3.0:
			carry["pace"] = 0.7         # he slows down to take it, or not
		var says := {"handoff": "Give it or keep it", "rpo": "Give it or throw it", "rpo_keep": "Give it, keep it or throw it"}
		p.blurb = "%s: read the %s." % [says.get(kind, ""), READS.get(read, "defense").to_lower()]
	return p


static func _side(s: float) -> String:
	return "left" if s < 0.0 else "right"


static func _block(role: String, a: Dictionary, at: Dictionary, qb: Vector2) -> Dictionary:
	var from: Vector2 = at[role]
	match a["block"]:
		"run_off":
			return Routes.assign(from, Routes.go(), false, -1)
		"fake":
			var x := -signf(from.x) if absf(from.x) > 0.3 else 1.0
			var pts: Array[Vector2] = [Vector2(x * 0.3, maxf(qb.y + 0.7, from.y + 0.7) if qb.y < -3.0 else -3.8), Vector2(x * 1.5, 0.0), Vector2(x * 1.6, 3.0)]
			return {"type": "fake", "path": pts}
	var faked := fake_path(a["block"], from, float(a.get("way", 0)), int(a.get("gap", 0)))
	if not faked.is_empty():
		return {"type": "fake", "path": faked}
	return a.duplicate()


## Where a man goes to make the defense believe in one of RunBlocks.FAKES.
static func fake_path(id: String, from: Vector2, way: float, gap: int) -> Array[Vector2]:
	var w := signf(way) if way != 0.0 else (signf(gap) if gap != 0 else (-signf(from.x) if absf(from.x) > 0.3 else 1.0))
	var hx := RunBlocks.gap_x(gap if gap != 0 else int(w))
	var pts: Array[Vector2] = []
	match id:
		"fake_dive":
			pts = [Vector2(hx * 0.6, minf(-2.9, from.y + 1.2)), Vector2(hx, -0.4), Vector2(hx, 2.5)]
		"fake_sweep":
			pts = [Vector2(w * 0.8, minf(from.y, -4.0)), Vector2(w * 4.0, -4.6), Vector2(w * 7.5, -2.6)]
		"fake_counter":
			pts = [Vector2(from.x - w, from.y + 0.2), Vector2(w * 0.4, -3.4), Vector2(hx, 0.5), Vector2(hx, 3.0)]
		"fake_option":
			pts = [Vector2(w * 3.5, -4.8), Vector2(w * 8.0, -4.6), Vector2(w * 10.0, -2.0)]
	return pts


## Where the ball changes hands.
static func _mesh(type: String, from: Vector2, qb: Vector2, s: float) -> Vector2:
	if qb.y > -3.0:
		return Vector2(s * 0.5, -3.8) if type != "jet" else Vector2(0.0, -2.6)
	if type == "jet":
		return Vector2(0.0, qb.y + 0.2)
	# In the gun he meets the back on the side the back is coming from.
	var side := signf(from.x) if absf(from.x) > 0.3 else -s
	return Vector2(side * 0.25, qb.y + 0.35)


## The path a runner follows, in play space, through the exchange to the hole
## and on. A person takes over as soon as he has the ball.
static func _path(type: String, track: String, from: Vector2, qb: Vector2, hole: float, s: float) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var up := Vector2(hole + s * 0.3, 10.0)
	if track == "reverse" and absf(from.x) > 1.0:
		# In along the line of scrimmage, behind it, to a ball that is waiting.
		var side := signf(from.x)
		pts = [Vector2(maxf(absf(from.x) - 1.6, 1.4) * side, minf(from.y, -2.9)), Vector2(side * 0.6, minf(-3.2, qb.y + 0.6) if qb.y < -3.0 else -3.2), Vector2(hole, 0.5), up]
		return pts
	if type == "jet":
		var lane := Motions._lane(qb)
		pts = [Vector2(s * 1.2, lane), Vector2(s * maxf(absf(hole) - 1.5, 3.5), minf(lane + 1.4, -2.2)), Vector2(hole, 0.8), up]
		return pts
	if type == "toss":
		pts = [Vector2(s * maxf(absf(from.x) + 3.4, 4.6), from.y + 0.2), Vector2(s * maxf(absf(hole) - 0.6, 5.5), -3.4), Vector2(hole, 0.8), up]
		return pts
	var own := from == qb
	if not own:
		if qb.y > -3.0:
			pts.append(Vector2(s * 0.5, -3.7))
		else:
			# Past the front of the quarterback, close enough to take it.
			var crossing := from.x * s < 0.3
			pts.append(Vector2(0.1 * s if crossing else signf(from.x) * 0.55, qb.y + 0.8))
	match track:
		"zone":
			pts.append(Vector2(hole * 0.8, -1.2))
			pts.append(Vector2(hole, 0.8))
		"stretch":
			pts.append(Vector2(hole * 0.75, -2.6))
			pts.append(Vector2(hole, 0.8))
		"belly":
			# A step at the tackle first, then in or out off his block.
			pts.append(Vector2(s * maxf(absf(hole) * 0.75, 1.4), -2.6))
			pts.append(Vector2(hole, 0.6))
		"counter":
			if not own:
				pts.push_front(Vector2(from.x - s * 1.1, from.y + 0.25))
			pts.append(Vector2(hole, 0.6))
		"sweep":
			pts.append(Vector2(hole * 0.6, minf(-3.4, qb.y + 1.2) if qb.y < -3.0 else -4.2))
			pts.append(Vector2(hole, -0.6))
		_:
			pts.append(Vector2(hole, 0.5))
	pts.append(up)
	return pts


# ------------------------------------------------------------------ built in

## The option plays in everybody's playbook, all from the Shotgun.
static func options() -> Array[PlayData]:
	var f := Formations.shotgun()
	var out: Array[PlayData] = []
	var zone := _spec("handoff", "RB", "zone", -1, "inside_zone", {"kind": "handoff", "read": "edge_right", "pitch": ""}, {}, {}, f)
	out.append(_named("shotgun.zone_read", "Zone Read", f, zone, "Read the end: if he chases the back, keep it round him."))

	var pread := _spec("jet", "H", "sweep", 5, "power", {"kind": "handoff", "read": "edge_right", "pitch": ""}, {"role": "H", "kind": "jet"}, {}, f)
	pread["blocks"]["LG"] = RunBlocks.job("pull", 1, 2)
	pread["blocks"]["RT"] = RunBlocks.job("combo", -1)
	pread["blocks"]["RB"] = RunBlocks.job("arc", 1, 0, "db")
	out.append(_named("shotgun.power_read", "Power Read", f, pread, "Jet sweep outside, or keep it inside if the end widens."))

	var speed := _spec("qb_run", "QB", "sweep", 5, "outside_zone", {"kind": "pitch", "read": "edge_right", "pitch": "RB"}, {}, {}, f)
	out.append(_named("shotgun.speed_option", "Speed Option", f, speed, "Attack the end. Pitch it when he comes at you."))

	var orbit := _spec("qb_run", "QB", "sweep", 5, "outside_zone", {"kind": "pitch", "read": "edge_right", "pitch": "H"}, {"role": "H", "kind": "orbit"}, {}, f)
	orbit["blocks"]["RB"] = RunBlocks.job("arc", 1)
	out.append(_named("shotgun.orbit_option", "Orbit Option", f, orbit, "The slot loops round to be the pitch man; the back leads."))

	var slant := _spec("handoff", "RB", "zone", -1, "inside_zone", {"kind": "rpo", "read": "backer_right", "pitch": ""}, {}, {"Z": "slant", "Y": "flat"}, f)
	out.append(_named("shotgun.rpo_slant", "RPO Slant", f, slant, "Hand it off, or throw the slant behind a linebacker who steps up."))

	var bubble := _spec("handoff", "RB", "zone", 1, "inside_zone", {"kind": "rpo", "read": "backer_left", "pitch": ""}, {"role": "H", "kind": "short", "x": -6.5}, {"H": "bubble"}, f)
	out.append(_named("shotgun.rpo_bubble", "RPO Bubble", f, bubble, "Hand it off, or throw the bubble if nobody is out there."))

	var flat := _spec("handoff", "RB", "zone", -1, "inside_zone", {"kind": "rpo_keep", "read": "edge_right", "pitch": ""}, {}, {"Y": "flat", "Z": "go"}, f)
	out.append(_named("shotgun.rpo_flat_keeper", "RPO Flat Keeper", f, flat, "Give it, or keep it and throw to the flat on the run."))

	var stick := _spec("handoff", "RB", "zone", -1, "inside_zone", {"kind": "rpo_keep", "read": "edge_right", "pitch": ""}, {}, {"Y": "hitch", "Z": "go"}, f)
	out.append(_named("shotgun.rpo_stick_keeper", "RPO Stick Keeper", f, stick, "Give it, or keep it and throw the short hitch as you go."))
	return out


static func _spec(type: String, who: String, track: String, gap: int, blocks: String, option: Dictionary, motion: Dictionary, routes: Dictionary, f: Dictionary) -> Dictionary:
	var spec := {
		"run": {"type": type, "carrier": who, "track": track, "gap": gap},
		"blocks": {}, "option": option, "routes": routes, "motion": motion,
	}
	spec["blocks"] = scheme(blocks, spec, f)
	return spec


static func _named(id: String, name: String, f: Dictionary, spec: Dictionary, blurb: String) -> PlayData:
	var p := build(name, "Shotgun", f, spec)
	p.id = id
	p.blurb = blurb
	return p
