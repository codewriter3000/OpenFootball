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
	p.positions["MLB"] = Vector2(0.0, 5.6)
	p.assign["WLB"] = DefAssign.build("vhook_left")
	p.assign["MLB"] = _zone(Vector2(0.0, 14.0), true, 9.5, 20.0)
	p.assign["SLB"] = DefAssign.build("vhook_right")
	p.blurb = "Cover 2 with the middle linebacker dropping deep and the other two running with the slots."
	return p


static func cover_3() -> DefPlayData:
	var p := _base("Cover 3")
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
static func custom(name: String, formation: String, positions: Dictionary, assigns: Dictionary) -> DefPlayData:
	var p := DefPlayData.new()
	p.name = name
	p.formation = formation
	p.positions = positions.duplicate()
	for role: String in assigns:
		var id: String = assigns[role]
		p.assign[role] = DefAssign.build(id)
		var target := DefAssign.man_target(id)
		if target != "" and target != "RB" and positions.has(role):
			var depth := clampf((positions[role] as Vector2).y, 1.8, 9.0)
			p.align[role] = {"over": target, "depth": depth, "shade": 0.5}
	p.blurb = DefAssign.summary(p.assign)
	return p
