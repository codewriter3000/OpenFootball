class_name DefensePlaybook
extends RefCounted
## The built-in defensive calls, all from a 4-3 front, and the builder for
## calls made in the play designer.

## What the CPU calls from. How often it calls each is up to DefScheme.
static func all() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = [cover_2(), tampa_2(), cover_3(), cover_1(), man_blitz(), cover_4(), cover_2_man()]
	return out


## Everything a person may call. The CPU sticks to `all()`.
static func for_people() -> Array[DefPlayData]:
	var out := all()
	out.append(goal_line())
	return out


## Everything a person may call along with the calls they saved themselves. A
## saved call that is the very one a built-in call is (the same name in the
## same built-in formation) stands in for it; the same name in another
## formation is another call, and both are offered.
static func with_saved(saved: Array[DefPlayData]) -> Array[DefPlayData]:
	return merged(for_people(), saved)


## `built` with `saved` after it, less any built-in call a saved one stands in for.
static func merged(built: Array[DefPlayData], saved: Array[DefPlayData]) -> Array[DefPlayData]:
	var theirs := {}
	for p: DefPlayData in saved:
		theirs[CustomPlaybook.key(p.src, p.formation, p.name)] = true
	var out: Array[DefPlayData] = []
	for p: DefPlayData in built:
		if not theirs.has(CustomPlaybook.key("built", p.formation, p.name)):
			out.append(p)
	out.append_array(saved)
	return out


static func _base(name: String) -> DefPlayData:
	var p := DefPlayData.new()
	p.name = name
	p.formation = "4-3 Base"
	p.positions = DefFormations.base()
	for role: String in FC.DL_ROLES:
		p.assign[role] = {"type": "rush"}
	return p


static func _zone(at: Vector2, deep: bool, radius: float, max_depth: float = 0.0) -> Dictionary:
	var a := {"type": "zone", "at": at, "deep": deep, "radius": radius}
	if max_depth > 0.0:
		a["max_depth"] = max_depth
	return a


static func _man(target: String) -> Dictionary:
	return {"type": "man", "target": target}


static func cover_2() -> DefPlayData:
	var p := _base("Cover 2")
	p.id = "4_3_base.cover_2"
	p.align["CB1"] = {"over": "X", "depth": 5.0, "shade": -0.5}
	p.align["CB2"] = {"over": "Z", "depth": 5.0, "shade": -0.5}
	p.positions["FS"] = Vector2(-11.0, 14.0)
	p.positions["SS"] = Vector2(11.0, 14.0)
	p.assign["CB1"] = _zone(Vector2(-16.0, 5.0), false, 7.0)
	p.assign["CB2"] = _zone(Vector2(16.0, 5.0), false, 7.0)
	p.assign["FS"] = _zone(Vector2(-12.5, 16.0), true, 13.0)
	p.assign["SS"] = _zone(Vector2(12.5, 16.0), true, 13.0)
	p.assign["WLB"] = _zone(Vector2(-7.0, 7.5), false, 6.0)
	# The middle linebacker stays up near the line: he owns the short middle
	# and the run, and leaves the deep middle to nobody.
	p.positions["MLB"] = Vector2(0.0, 4.3)
	p.assign["MLB"] = _zone(Vector2(0.0, 5.5), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(7.0, 7.5), false, 6.0)
	p.blurb = "Two deep safeties, five underneath. Sits on short throws."
	return p


## Cover 2 with the middle linebacker running back down the middle of the
## field, to close the hole between the two safeties. The outside linebackers
## play vertical hooks: a slot receiver going deep does not get through free.
static func tampa_2() -> DefPlayData:
	var p := cover_2()
	p.name = "Tampa 2"
	p.id = "4_3_base.tampa_2"
	p.positions["MLB"] = Vector2(0.0, 5.6)
	p.assign["WLB"] = DefAssign.build("vhook_left")
	p.assign["MLB"] = _zone(Vector2(0.0, 14.0), true, 9.5, 20.0)
	p.assign["SLB"] = DefAssign.build("vhook_right")
	p.blurb = "Cover 2 with the middle linebacker dropping deep and the other two running with the slots."
	return p


static func cover_3() -> DefPlayData:
	var p := _base("Cover 3")
	p.id = "4_3_base.cover_3"
	p.align["CB1"] = {"over": "X", "depth": 7.0, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 7.0, "shade": 0.5}
	p.positions["FS"] = Vector2(0.0, 14.5)
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.positions["WLB"] = Vector2(-7.0, 4.8)
	p.assign["CB1"] = _zone(Vector2(-17.5, 15.0), true, 9.0)
	p.assign["CB2"] = _zone(Vector2(17.5, 15.0), true, 9.0)
	p.assign["FS"] = _zone(Vector2(0.0, 16.0), true, 9.0)
	p.assign["SS"] = _zone(Vector2(13.0, 5.5), false, 7.0)
	p.assign["WLB"] = _zone(Vector2(-13.0, 5.5), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Three deep, four underneath. Hard to throw over."
	return p


static func cover_1() -> DefPlayData:
	var p := _base("Cover 1 Man")
	p.id = "4_3_base.cover_1_man"
	p.align["CB1"] = {"over": "X", "depth": 4.0, "shade": 0.6}
	p.align["CB2"] = {"over": "Z", "depth": 4.0, "shade": 0.6}
	p.align["WLB"] = {"over": "H", "depth": 4.5, "shade": 0.8}
	p.align["SS"] = {"over": "Y", "depth": 5.0, "shade": 0.5}
	p.positions["FS"] = Vector2(0.0, 14.5)
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	p.assign["WLB"] = _man("H")
	p.assign["SS"] = _man("Y")
	p.assign["MLB"] = _man("RB")
	p.assign["SLB"] = _zone(Vector2(0.0, 6.0), false, 6.0)
	p.assign["FS"] = _zone(Vector2(0.0, 16.0), true, 14.0)
	p.blurb = "Man to man with one safety deep and a linebacker in the middle."
	return p


static func man_blitz() -> DefPlayData:
	var p := _base("Man Blitz")
	p.id = "4_3_pressure.man_blitz"
	p.align["CB1"] = {"over": "X", "depth": 2.5, "shade": 0.6}
	p.align["CB2"] = {"over": "Z", "depth": 2.5, "shade": 0.6}
	p.align["WLB"] = {"over": "H", "depth": 4.0, "shade": 0.8}
	p.align["SS"] = {"over": "Y", "depth": 4.5, "shade": 0.5}
	p.positions["MLB"] = Vector2(-0.4, 2.6)
	p.positions["SLB"] = Vector2(3.6, 2.4)
	p.positions["FS"] = Vector2(0.5, 9.0)
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	p.assign["WLB"] = _man("H")
	p.assign["SS"] = _man("Y")
	p.assign["FS"] = _man("RB")
	p.assign["MLB"] = {"type": "rush"}
	p.assign["SLB"] = {"type": "rush"}
	p.formation = "4-3 Pressure"
	p.blurb = "Six rushers, man to man behind them, nobody deep."
	return p


## Four deep, three underneath: gives up the short stuff to take away the bomb.
static func cover_4() -> DefPlayData:
	var p := _base("Cover 4")
	p.id = "4_3_base.cover_4"
	p.align["CB1"] = {"over": "X", "depth": 7.5, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 7.5, "shade": 0.5}
	p.positions["FS"] = Vector2(-6.5, 13.0)
	p.positions["SS"] = Vector2(6.5, 13.0)
	p.assign["CB1"] = _zone(Vector2(-18.5, 15.0), true, 8.0)
	p.assign["CB2"] = _zone(Vector2(18.5, 15.0), true, 8.0)
	p.assign["FS"] = _zone(Vector2(-6.5, 16.0), true, 8.0)
	p.assign["SS"] = _zone(Vector2(6.5, 16.0), true, 8.0)
	p.assign["WLB"] = _zone(Vector2(-12.0, 6.0), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(0.0, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(12.0, 6.0), false, 7.0)
	p.blurb = "Four deep. Takes away the long ball, gives up the short one."
	return p


## Man to man underneath with two safeties splitting the deep field.
static func cover_2_man() -> DefPlayData:
	var p := _base("Cover 2 Man")
	p.id = "4_3_base.cover_2_man"
	p.align["CB1"] = {"over": "X", "depth": 3.0, "shade": 0.8}
	p.align["CB2"] = {"over": "Z", "depth": 3.0, "shade": 0.8}
	p.align["WLB"] = {"over": "H", "depth": 4.5, "shade": 0.8}
	p.align["SLB"] = {"over": "Y", "depth": 4.5, "shade": 0.5}
	p.positions["FS"] = Vector2(-11.0, 14.0)
	p.positions["SS"] = Vector2(11.0, 14.0)
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	p.assign["WLB"] = _man("H")
	p.assign["SLB"] = _man("Y")
	p.assign["MLB"] = _man("RB")
	p.assign["FS"] = _zone(Vector2(-12.5, 16.0), true, 13.0)
	p.assign["SS"] = _zone(Vector2(12.5, 16.0), true, 13.0)
	p.blurb = "Tight man coverage with two safeties over the top."
	return p


## Everybody up tight for short yardage: six rushers and man coverage a step
## off the ball.
static func goal_line() -> DefPlayData:
	var p := _base("Goal Line")
	p.id = "4_3_pressure.goal_line"
	p.formation = "4-3 Pressure"
	p.positions = DefFormations.pressure()
	p.positions["MLB"] = Vector2(-0.4, 1.9)
	p.positions["SLB"] = Vector2(3.4, 1.9)
	p.positions["FS"] = Vector2(0.4, 4.2)
	p.align["CB1"] = {"over": "X", "depth": 1.8, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 1.8, "shade": 0.5}
	p.align["WLB"] = {"over": "H", "depth": 2.5, "shade": 0.6}
	p.align["SS"] = {"over": "Y", "depth": 2.5, "shade": 0.4}
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	p.assign["WLB"] = _man("H")
	p.assign["SS"] = _man("Y")
	p.assign["FS"] = _man("RB")
	p.assign["MLB"] = {"type": "rush"}
	p.assign["SLB"] = {"type": "rush"}
	p.blurb = "Short yardage. Everyone at the line; one mistake is a touchdown."
	return p


## A call made in the designer. `assigns` maps each defender to a DefAssign id.
## The caller checks that the formation and the choices are legal.
##
## A man-to-man defender lines up across from his man, at the depth he was
## given in the formation, so the call still fits an offense it has never seen.
## One the play pins to his spot stays on it.
##
## `extra` is whatever else was chosen for the call, each part optional:
##   "box"    who plays up at the line
##   "tech"   role -> the technique he lines up in
##   "gaps"   role -> a gap: the one a rusher goes through, and for anybody
##            else the one he fills against the run
##   "fits"   role -> a run fit picked for him by hand
##   "place"  role -> DefPlayData.PLACE_SPOT or PLACE_MAN
##   "stunt"  a StuntPackage package to lay over the call
## A package that cannot be run from this call is left off, and why is added
## to `notes`. With nothing in `extra` the call is the plain one.
static func custom(name: String, formation: String, positions: Dictionary, assigns: Dictionary, extra: Dictionary = {}, notes: Array[String] = []) -> DefPlayData:
	var p := DefPlayData.new()
	p.name = name
	p.formation = formation
	p.positions = positions.duplicate()
	var place: Dictionary = extra.get("place", {})
	for role: String in assigns:
		var id: String = assigns[role]
		if not DefAssign.is_valid(id):
			id = stand_in(positions.get(role, Vector2.ZERO))
		p.assign[role] = DefAssign.build(id)
		var target := DefAssign.man_target(id)
		if target != "" and target != "RB" and positions.has(role) and place.get(role, "") != DefPlayData.PLACE_SPOT:
			p.align[role] = DefPlayData.over_man(target, positions[role])
	var gaps: Dictionary = extra.get("gaps", {})
	var fits: Dictionary = extra.get("fits", {})
	var tech: Dictionary = extra.get("tech", {})
	for role: String in FC.DEF_ROLES:
		if gaps.has(role) and p.assign.has(role):
			if p.assign[role]["type"] == "rush":
				p.assign[role]["gap"] = int(gaps[role])
			else:
				p.fits[role] = {"kind": "gap", "gap": int(gaps[role])}
		if fits.has(role):
			p.fits[role] = (fits[role] as Dictionary).duplicate(true)
		if place.has(role):
			p.place[role] = place[role]
		if tech.has(role):
			p.tech[role] = tech[role]
		if role in extra.get("box", []):
			p.box.append(role)
	var pkg: Dictionary = extra.get("stunt", {})
	if not (pkg.get("men", {}) as Dictionary).is_empty():
		var fit := StuntPackage.fit(pkg, p, p.positions)
		if fit["ok"]:
			p = StuntPackage.apply(p, pkg)
		else:
			notes.append("%s is called without %s: %s" % [name, _package_name(pkg), " ".join(fit["why"])])
	p.blurb = DefAssign.summary(p.assign)
	return p


## The job a man is given when the one he was saved with is not one this
## version knows: up at the line he rushes, anywhere else he drops to the
## nearest zone.
static func stand_in(spot: Vector2) -> String:
	return DefAssign.RUSH if StuntPackage.on_line(spot) else DefAssign.nearest_zone(spot)


static func _package_name(pkg: Dictionary) -> String:
	var n := String(pkg.get("name", ""))
	return "its stunt" if n == "" else n
