class_name DefensePlaybook
extends RefCounted
## The built-in defensive calls, and the builder for calls made in the play
## designer.
##
## Every call gives each man in its box a technique and each rusher a gap. A
## man in the box who covers a receiver man to man has no technique: he goes
## where his man goes. The eight oldest calls, from the 4-3 Base and 4-3
## Pressure fronts, turn round when the offense flips its play; the calls
## from the other fronts are set to the offense's strong side.

## What the CPU calls from: the seven it has always had, in the order it has
## always had them, then the calls from the other fronts. How often it calls
## each is up to DefScheme, which gives no weight to a call it does not list.
static func all() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = [cover_2(), tampa_2(), cover_3(), cover_1(), man_blitz(), cover_4(), cover_2_man()]
	out.append_array(fronts())
	return out


## The calls from the fronts that line up by technique, front by front.
static func fronts() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = [
		over_cover_3(), over_cover_4(), over_cover_1(), sam_fire_zone(),
		under_cover_3(), tex_cover_1(),
		okie_cover_3(), okie_fire_zone(),
		nickel_cover_3(), nickel_cover_2_man(), nickel_fire(),
		dime_cover_4(), dime_sim(),
		bear_cover_1(), bear_zero(),
		prevent_quarters(),
	]
	return out


## Everything a person may call. The CPU sticks to `all()`.
static func for_people() -> Array[DefPlayData]:
	var out := all()
	out.append(goal_line())
	out.append_array(BearsPlaybook.calls())
	out.append_array(AlabamaPlaybook.calls())
	out.append_array(WisconsinPlaybook.calls())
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


## The gaps the four down linemen of the base front rush through, and the two
## the walked-up linebackers of the pressure front take when they come too.
const FOUR_RUSH := {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 4}
const WALKED_UP := {"MLB": -1, "SLB": 3}


## A call from the base front with only the four down linemen given a job: a
## 5, a 3, a 2i and a 9 technique rushing the gaps those play, and the three
## linebackers in their techniques behind them.
static func _base(name: String) -> DefPlayData:
	var f := DefFormations.built("4-3 Base")
	var p := DefPlayData.new()
	p.name = name
	p.formation = "4-3 Base"
	p.positions = DefFormations.base()
	p.box.assign(DefFormations.box_of(f))
	p.tech = (f.get("tech", {}) as Dictionary).duplicate()
	_rush(p, FOUR_RUSH)
	return p


## The same with the front of the pressure formation: the middle and
## strong-side linebackers walked up into the gaps they will come through,
## and the strong safety down in the box.
static func _pressure(name: String) -> DefPlayData:
	var f := DefFormations.built("4-3 Pressure")
	var p := _base(name)
	p.formation = "4-3 Pressure"
	p.box.assign(DefFormations.box_of(f))
	p.tech = (f.get("tech", {}) as Dictionary).duplicate()
	return p


## A man in the box who goes where his receiver goes has no technique to
## stand in.
static func _goes_with_his_man(p: DefPlayData, role: String) -> void:
	p.tech.erase(role)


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
	# The weak-side linebacker is walked out of the box toward the flat he
	# drops to, as the strong safety is on the other side.
	p.positions["WLB"] = Vector2(-7.0, 4.8)
	p.box.erase("WLB")
	p.tech.erase("WLB")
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
	_goes_with_his_man(p, "WLB")
	_goes_with_his_man(p, "MLB")
	p.blurb = "Man to man with one safety deep and a linebacker in the middle."
	return p


static func man_blitz() -> DefPlayData:
	var p := _pressure("Man Blitz")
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
	_rush(p, WALKED_UP)
	_goes_with_his_man(p, "WLB")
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
	for role: String in ["WLB", "MLB", "SLB"]:
		_goes_with_his_man(p, role)
	p.blurb = "Tight man coverage with two safeties over the top."
	return p


## Everybody up tight for short yardage: six rushers and man coverage a step
## off the ball.
static func goal_line() -> DefPlayData:
	var p := _pressure("Goal Line")
	p.id = "4_3_pressure.goal_line"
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
	_rush(p, WALKED_UP)
	_goes_with_his_man(p, "WLB")
	p.blurb = "Short yardage. Everyone at the line; one mistake is a touchdown."
	return p


# ------------------------------------------------------------------ the fronts that line up by technique

## A call from one of the built-in fronts with nobody given a job yet: the men
## in its box in their techniques, and the front set to the offense's strong
## side.
static func _front(formation: String, name: String, id: String) -> DefPlayData:
	var f := DefFormations.built(formation)
	var p := DefPlayData.new()
	p.id = id
	p.name = name
	p.formation = formation
	p.positions = (f["positions"] as Dictionary).duplicate()
	p.box.assign(DefFormations.box_of(f))
	p.tech = (f.get("tech", {}) as Dictionary).duplicate()
	p.to_strength = true
	return p


## Sends each of these men through the gap named for him.
static func _rush(p: DefPlayData, gaps: Dictionary) -> void:
	for role: String in gaps:
		p.assign[role] = {"type": "rush", "gap": int(gaps[role])}


## Man to man on a receiver, lined up across from him wherever he goes. A man
## who does that has no technique to stand in: he is where his receiver is.
static func _over(p: DefPlayData, role: String, target: String, depth: float, shade: float) -> void:
	p.assign[role] = _man(target)
	p.align[role] = {"over": target, "depth": depth, "shade": shade}
	p.tech.erase(role)


## Both corners man to man on the wide receivers, this far off them.
static func _man_corners(p: DefPlayData, depth: float, shade: float) -> void:
	_over(p, "CB1", "X", depth, shade)
	_over(p, "CB2", "Z", depth, shade)


## Three deep: the corners in the outside thirds, the free safety in the middle.
static func _three_deep(p: DefPlayData) -> void:
	p.align["CB1"] = {"over": "X", "depth": 7.0, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 7.0, "shade": 0.5}
	p.positions["FS"] = Vector2(0.0, 14.5)
	p.assign["CB1"] = DefAssign.build("deep_third_left")
	p.assign["CB2"] = DefAssign.build("deep_third_right")
	p.assign["FS"] = DefAssign.build("deep_third_mid")


## Four deep: the corners and both safeties with a quarter of the field each.
## The safeties start flat, ten yards off, where they can still help on a run.
static func _four_deep(p: DefPlayData) -> void:
	p.align["CB1"] = {"over": "X", "depth": 7.5, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 7.5, "shade": 0.5}
	p.positions["FS"] = Vector2(-7.0, 10.0)
	p.positions["SS"] = Vector2(7.0, 10.0)
	p.assign["CB1"] = _zone(Vector2(-18.5, 15.0), true, 8.0)
	p.assign["CB2"] = _zone(Vector2(18.5, 15.0), true, 8.0)
	p.assign["FS"] = _zone(Vector2(-6.5, 16.0), true, 8.0)
	p.assign["SS"] = _zone(Vector2(6.5, 16.0), true, 8.0)


## One safety alone in the deep middle, behind everybody else's man.
static func _one_deep(p: DefPlayData, role: String) -> void:
	p.positions[role] = Vector2(0.0, 14.5)
	p.assign[role] = _zone(Vector2(0.0, 16.0), true, 14.0)


## One of the built-in packages laid over a call. `gaps` changes where it
## sends a man, and `more` adds men to it, for a front whose gaps are not
## where the package was drawn.
static func _with_package(p: DefPlayData, id: String, gaps: Dictionary = {}, more: Dictionary = {}) -> DefPlayData:
	var pkg := StuntPackage.package(id)
	var men: Dictionary = pkg["men"]
	for role: String in gaps:
		men[role]["gap"] = int(gaps[role])
	for role: String in more:
		men[role] = (more[role] as Dictionary).duplicate(true)
	var out := StuntPackage.apply(p, pkg)
	out.base_assign = p.assign.duplicate(true)
	return out


static func over_cover_3() -> DefPlayData:
	var p := _front("4-3 Over", "Cover 3", "4_3_over.cover_3")
	_rush(p, {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 4})
	_three_deep(p)
	# The strong safety comes down on the tight end's side; the weak-side
	# linebacker has the other flat, and a long way to go to it.
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = _zone(Vector2(13.0, 5.5), false, 7.0)
	p.assign["WLB"] = _zone(Vector2(-13.0, 5.5), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Three deep behind a front set to the tight end. Stout against a run to his side."
	return p


static func over_cover_4() -> DefPlayData:
	var p := _front("4-3 Over", "Cover 4", "4_3_over.cover_4")
	_rush(p, {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 4})
	_four_deep(p)
	p.assign["WLB"] = _zone(Vector2(-12.0, 6.0), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(0.0, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(12.0, 6.0), false, 7.0)
	p.blurb = "Four deep, with both safeties close enough to help on a run."
	return p


static func over_cover_1() -> DefPlayData:
	var p := _front("4-3 Over", "Cover 1 Man", "4_3_over.cover_1_man")
	_rush(p, {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 4})
	_man_corners(p, 4.0, 0.6)
	# The strong safety goes out with the slot, so that the weak-side
	# linebacker can stay home: in this front the gap between the guard and
	# the tackle on his side is his and nobody else's. He is the man in the
	# middle on a pass.
	_over(p, "SS", "H", 4.5, 0.8)
	# The strong-side linebacker has the tight end, who is right in front of
	# him; with no tight end he goes out with the second slot.
	_over(p, "SLB", "Y", 4.5, 0.5)
	p.assign["MLB"] = _man("RB")
	p.assign["WLB"] = _zone(Vector2(0.0, 6.0), false, 6.0)
	_one_deep(p, "FS")
	p.blurb = "Man to man behind the Over front, one safety deep and a linebacker in the middle."
	return p


## Five come, three of them on the tight end's side, and a tackle falls back
## into the middle: three deep and three underneath are left to cover.
static func sam_fire_zone() -> DefPlayData:
	var p := _front("4-3 Over", "Sam Fire Zone", "4_3_over.sam_fire_zone")
	_rush(p, {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 4})
	_three_deep(p)
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = DefAssign.build("vhook_right")
	p.assign["WLB"] = DefAssign.build("vhook_left")
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Zone blitz. The Sam and the Mike come, a tackle drops out, three deep behind."
	# The 3 technique already has the B gap here: the Sam comes outside him.
	return _with_package(p, "fire_zone_strong", {"SLB": 3})


static func under_cover_3() -> DefPlayData:
	var p := _front("Under Front", "Cover 3", "under_front.cover_3")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	_three_deep(p)
	# The strong safety comes down on the tight end's side, outside the
	# linebacker on the line: that linebacker is the tight end's to block on
	# a run that way, and somebody has to be left to turn it back. On a pass
	# he drops under the tight end, and the weak-side linebacker has the
	# other flat.
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = _zone(Vector2(13.0, 5.5), false, 7.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["WLB"] = _zone(Vector2(-13.0, 5.5), false, 7.0)
	p.blurb = "Three deep behind the Under front, a linebacker on the line outside the tight end."
	return p


## The tackle and the end on the 3 technique's side cross: the tackle goes
## first, to the outside, and the end comes round behind him into the middle.
static func tex_cover_1() -> DefPlayData:
	var p := _front("Under Front", "Tex Cover 1", "under_front.tex_cover_1")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	_man_corners(p, 4.0, 0.6)
	# The weak-side linebacker goes out with the slot: the end who comes
	# round into the middle is in the gap he leaves. The safety has the
	# tight end, and the linebacker on the line falls back into the middle.
	_over(p, "WLB", "H", 4.5, 0.8)
	_over(p, "SS", "Y", 5.0, 0.5)
	p.assign["MLB"] = _man("RB")
	p.assign["SLB"] = _zone(Vector2(0.0, 6.0), false, 6.0)
	_one_deep(p, "FS")
	p.blurb = "Four rush with a tackle and an end crossing. Man to man behind, one safety deep."
	return _with_package(p, "tex")


## Three linemen and the right end, who stands up on the edge. The outside
## linebacker on the other edge drops off the line into the flat.
static func okie_cover_3() -> DefPlayData:
	var p := _front("3-4 Okie", "Cover 3", "3_4_okie.cover_3")
	_rush(p, {"DE1": -3, "DT1": 1, "DT2": 2, "DE2": 4})
	_three_deep(p)
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = _zone(Vector2(13.0, 5.5), false, 7.0)
	p.assign["WLB"] = _zone(Vector2(-13.0, 5.5), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Three deep from a 3-4. Three big men up front and four who can rush or drop."
	return p


## Both inside linebackers come, the right tackle slants outside to make room
## for them, and the nose falls back into the middle.
static func okie_fire_zone() -> DefPlayData:
	var p := _front("3-4 Okie", "Okie Fire Zone", "3_4_okie.okie_fire_zone")
	_rush(p, {"DE1": -3, "DT1": 1, "DT2": 2, "DE2": 4})
	_three_deep(p)
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = DefAssign.build("vhook_right")
	p.assign["WLB"] = DefAssign.build("vhook_left")
	p.assign["MLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Zone blitz from a 3-4. Both inside linebackers come and the nose drops out."
	return _with_package(p, "fire_zone_strong", {}, {"DT2": {"job": "slant", "gap": 3}})


static func nickel_cover_3() -> DefPlayData:
	var p := _front("Nickel 4-2-5", "Cover 3", "nickel_4_2_5.cover_3")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	_three_deep(p)
	p.positions["SS"] = Vector2(9.0, 7.0)
	p.assign["SS"] = _zone(Vector2(13.0, 5.5), false, 7.0)
	p.assign["SLB"] = _zone(Vector2(-13.0, 5.5), false, 7.0)
	p.assign["WLB"] = _zone(Vector2(-3.5, 8.0), false, 6.0)
	p.assign["MLB"] = _zone(Vector2(3.5, 8.0), false, 6.0)
	p.blurb = "Three deep with a man already out over the slot. Lighter against the run."
	return p


static func nickel_cover_2_man() -> DefPlayData:
	var p := _front("Nickel 4-2-5", "Cover 2 Man", "nickel_4_2_5.cover_2_man")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	_man_corners(p, 3.0, 0.8)
	_over(p, "SLB", "H", 5.0, 0.5)
	# His man is the tight end, or with none a second slot: he goes out with him.
	_over(p, "MLB", "Y", 4.5, 0.5)
	p.assign["WLB"] = _man("RB")
	p.positions["FS"] = Vector2(-11.0, 14.0)
	p.positions["SS"] = Vector2(11.0, 14.0)
	p.assign["FS"] = DefAssign.build("deep_half_left")
	p.assign["SS"] = DefAssign.build("deep_half_right")
	p.blurb = "Tight man coverage with two safeties over the top, and a man made for the slot."
	return p


## The slot man comes off the edge and the free safety takes his receiver.
static func nickel_fire() -> DefPlayData:
	var p := _front("Nickel 4-2-5", "Nickel Fire", "nickel_4_2_5.nickel_fire")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	_man_corners(p, 4.0, 0.6)
	_over(p, "MLB", "Y", 4.5, 0.5)
	p.assign["WLB"] = _man("RB")
	# He creeps in from the slot before the snap, and the safety behind him
	# is already on his way down.
	p.positions["SLB"] = Vector2(-7.5, 3.0)
	p.assign["SLB"] = _man("H")
	p.align["FS"] = {"over": "H", "depth": 8.0, "shade": 0.5}
	p.assign["FS"] = DefAssign.build("deep_half_left")
	_one_deep(p, "SS")
	p.blurb = "The slot man blitzes off the edge. Man to man behind, one safety deep."
	return _with_package(p, "nickel_edge", {"SLB": -4})


static func dime_cover_4() -> DefPlayData:
	var p := _front("Dime 4-1-6", "Cover 4", "dime_4_1_6.cover_4")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 2, "DE2": 4})
	_four_deep(p)
	p.assign["WLB"] = _zone(Vector2(-12.0, 6.0), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(0.0, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(12.0, 6.0), false, 7.0)
	p.blurb = "Four deep with both slots covered. One linebacker is all there is against a run."
	return p


## Looks like a blitz, rushes four: the linebacker comes up the middle and a
## tackle falls back into the space he left.
static func dime_sim() -> DefPlayData:
	var p := _front("Dime 4-1-6", "Dime Sim", "dime_4_1_6.dime_sim")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 2, "DE2": 4})
	_four_deep(p)
	p.assign["WLB"] = _zone(Vector2(-12.0, 6.0), false, 7.0)
	p.assign["MLB"] = _zone(Vector2(0.0, 8.0), false, 6.0)
	p.assign["SLB"] = _zone(Vector2(12.0, 6.0), false, 7.0)
	p.blurb = "Four rush, but not the four the line expects. Four deep behind."
	return _with_package(p, "sim_mike")


static func bear_cover_1() -> DefPlayData:
	var p := _front("Bear 46", "Cover 1 Man", "bear_46.cover_1_man")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 2, "WLB": 4})
	_man_corners(p, 2.5, 0.6)
	# The two who cover go where their men go: on the tight end and in the
	# box against a tight formation, out wide against a spread one.
	_over(p, "SLB", "Y", 1.0, 0.4)
	_over(p, "SS", "H", 4.5, 0.8)
	p.assign["MLB"] = _man("RB")
	p.assign["FS"] = _zone(Vector2(0.0, 16.0), true, 14.0)
	p.blurb = "Eight up and five coming. Man to man behind with one safety deep."
	return p


## Six come and nobody is deep. The middle linebacker has the back, and
## comes too if the back stays in to block.
static func bear_zero() -> DefPlayData:
	var p := _front("Bear 46", "Bear Zero", "bear_46.bear_zero")
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 2, "SLB": 3, "WLB": 4})
	_man_corners(p, 2.5, 0.6)
	_over(p, "SS", "H", 4.5, 0.8)
	_over(p, "FS", "Y", 6.0, 0.5)
	p.assign["MLB"] = _man("RB")
	p.blurb = "Six rushers and nobody deep. Every receiver has a man and no help."
	return _with_package(p, "green_dog", {"MLB": -1})


## Three rush and eight cover: four deep, three underneath, and a tackle who
## lines up to rush and falls back into the short middle.
static func prevent_quarters() -> DefPlayData:
	var p := _front("Prevent", "Prevent Quarters", "prevent.prevent_quarters")
	# The four up front in the techniques the formation draws them near.
	p.tech = {"DE1": "L5", "DT1": "L3", "DT2": "R2i", "DE2": "R9"}
	p.positions["DE1"] = Vector2(-3.3, 0.9)
	p.positions["DE2"] = Vector2(5.0, 0.9)
	_rush(p, {"DE1": -3, "DT1": -2, "DE2": 4})
	p.assign["DT2"] = DefAssign.build("hook_mid_short")
	p.assign["DT2"]["dropper"] = true
	p.assign["CB1"] = _zone(Vector2(-18.5, 17.0), true, 8.0)
	p.assign["CB2"] = _zone(Vector2(18.5, 17.0), true, 8.0)
	p.assign["FS"] = _zone(Vector2(-6.5, 19.0), true, 8.0)
	p.assign["SS"] = _zone(Vector2(6.5, 19.0), true, 8.0)
	p.assign["WLB"] = _zone(Vector2(-12.0, 7.0), false, 7.0)
	p.assign["MLB"] = DefAssign.build("hook_mid")
	p.assign["SLB"] = _zone(Vector2(12.0, 7.0), false, 7.0)
	p.blurb = "Three rush, eight cover. Nothing gets behind it; plenty gets in front."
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
##            else the one he fills against the run. A rusher with a technique
##            and no gap here takes the gap that technique plays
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
	# A rusher with a technique and no gap of his own goes through the gap that
	# technique plays, unless a teammate already has it.
	var taken := {}
	for role: String in FC.DEF_ROLES:
		if p.assign.has(role) and p.assign[role]["type"] == "rush" and p.assign[role].has("gap"):
			taken[int(p.assign[role]["gap"])] = true
	for role: String in FC.DEF_ROLES:
		if not p.tech.has(role) or not p.assign.has(role) or p.assign[role]["type"] != "rush" or p.assign[role].has("gap"):
			continue
		var t := String(p.tech[role])
		var plays := RushFront.default_gap(t, RushFront.side_of(t, positions.get(role, Vector2.ZERO)))
		if plays != 0 and not taken.has(plays):
			p.assign[role]["gap"] = plays
			taken[plays] = true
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


# ------------------------------------------------------------- against a kick

## The calls that are only for kicks. They are offered when one is likely, and
## kept out of `all()`.
static func special_teams() -> Dictionary:
	return {
		"punt_return": punt_return(), "punt_block": punt_block(), "punt_safe": punt_safe(),
		"fg_block": fg_block(), "fg_safe": fg_safe(),
		"kick_return": kick_return(), "hands": hands_team(),
	}


static func _special(name: String, id: String, unit: String, blurb: String, positions: Dictionary) -> DefPlayData:
	var p := DefPlayData.new()
	p.id = id
	p.name = name
	p.formation = "Special teams"
	p.unit = unit
	p.blurb = blurb
	p.positions = positions
	for role: String in positions:
		p.place[role] = DefPlayData.PLACE_SPOT
		p.assign[role] = _zone(positions[role], (positions[role] as Vector2).y > 12.0, 8.0)
	return p


const DEEP := 43.0               # yards back the man waiting for a punt stands


## A few men rush to keep the punter honest, two hold up the ones on the
## outside, and the rest drop back to block.
static func punt_return() -> DefPlayData:
	var p := _special("Punt Return", "special.punt_return", "punt_return", "Hold them up and set up a wall for the return.", {
		"DE1": Vector2(-4.9, 0.9), "DT1": Vector2(-1.4, 0.9), "DT2": Vector2(1.4, 0.9), "DE2": Vector2(5.0, 0.9),
		"WLB": Vector2(-6.6, 3.0), "MLB": Vector2(0.0, 5.0), "SLB": Vector2(6.8, 3.0), "SS": Vector2(2.0, 11.0),
		"CB1": Vector2(-17.5, 1.8), "CB2": Vector2(17.5, 2.4), "FS": Vector2(0.0, DEEP)})
	_rush(p, FOUR_RUSH)
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	return p


## Eight men come, which leaves nobody to block for the return and nobody to
## see a fake.
static func punt_block() -> DefPlayData:
	var p := _special("Punt Block", "special.punt_block", "punt_return", "Eight men after it. A fake will hurt.", {
		"DE1": Vector2(-5.2, 0.9), "DT1": Vector2(-2.1, 0.9), "DT2": Vector2(2.1, 0.9), "DE2": Vector2(5.4, 0.9),
		"WLB": Vector2(-6.8, 1.1), "MLB": Vector2(-0.7, 1.1), "SLB": Vector2(6.9, 1.1), "SS": Vector2(0.7, 1.1),
		"CB1": Vector2(-17.5, 3.0), "CB2": Vector2(17.5, 3.0), "FS": Vector2(0.0, DEEP)})
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 2, "DE2": 3, "WLB": -4, "MLB": -1, "SLB": 4, "SS": 1})
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	return p


static func punt_safe() -> DefPlayData:
	var p := _special("Punt Safe", "special.punt_safe", "punt_return", "Play it as if they will run or throw, with one man back.", {
		"DE1": Vector2(-4.9, 0.9), "DT1": Vector2(-1.4, 0.9), "DT2": Vector2(1.4, 0.9), "DE2": Vector2(5.0, 0.9),
		"WLB": Vector2(-4.5, 4.5), "MLB": Vector2(0.0, 5.0), "SLB": Vector2(4.8, 4.5), "SS": Vector2(0.0, 12.0),
		"CB1": Vector2(-17.5, 6.0), "CB2": Vector2(17.5, 6.0), "FS": Vector2(0.0, DEEP)})
	_rush(p, FOUR_RUSH)
	p.assign["CB1"] = _man("X")
	p.assign["CB2"] = _man("Z")
	p.assign["SLB"] = _man("Y")
	p.assign["WLB"] = _man("H")
	p.assign["SS"] = _zone(Vector2(0.0, 13.0), true, 12.0)
	return p


static func fg_block() -> DefPlayData:
	var p := _special("Kick Block", "special.fg_block", "fg_block", "Everybody up the middle and off the ends. A fake will hurt.", {
		"DE1": Vector2(-3.5, 0.9), "DT1": Vector2(-0.7, 0.9), "DT2": Vector2(0.7, 0.9), "DE2": Vector2(3.5, 0.9),
		"WLB": Vector2(-5.0, 0.9), "MLB": Vector2(0.0, 3.5), "SLB": Vector2(5.0, 0.9), "SS": Vector2(-2.1, 0.9),
		"CB1": Vector2(-7.0, 0.9), "CB2": Vector2(7.0, 0.9), "FS": Vector2(0.0, 8.0)})
	_rush(p, {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3, "WLB": -4, "SLB": 4, "SS": -2, "CB1": -5, "CB2": 5})
	return p


static func fg_safe() -> DefPlayData:
	var p := _special("Kick Safe", "special.fg_safe", "fg_block", "Rush with five and watch for a fake.", {
		"DE1": Vector2(-4.9, 0.9), "DT1": Vector2(-1.4, 0.9), "DT2": Vector2(1.4, 0.9), "DE2": Vector2(4.9, 0.9),
		"WLB": Vector2(-6.0, 3.5), "MLB": Vector2(0.0, 1.0), "SLB": Vector2(6.0, 3.5), "SS": Vector2(5.0, 7.0),
		"CB1": Vector2(-8.0, 3.0), "CB2": Vector2(8.0, 3.0), "FS": Vector2(-3.0, 10.0)})
	_rush(p, {"DE1": -3, "DT1": -2, "DT2": 2, "DE2": 3, "MLB": 1})
	p.assign["CB1"] = _man("H")
	p.assign["CB2"] = _man("Z")
	p.assign["WLB"] = _man("X")
	p.assign["SLB"] = _man("Y")
	p.assign["SS"] = _zone(Vector2(7.0, 6.0), false, 8.0)
	p.assign["FS"] = _zone(Vector2(0.0, 13.0), true, 14.0)
	return p


static func kick_return() -> DefPlayData:
	return _special("Kick Return", "special.kick_return", "kick_return", "One man back to run it out behind the rest.", {
		"DE1": Vector2(-16.0, 13.0), "DT1": Vector2(-8.0, 12.0), "DT2": Vector2(8.0, 12.0), "DE2": Vector2(16.0, 13.0), "MLB": Vector2(0.0, 12.0),
		"WLB": Vector2(-13.0, 28.0), "SLB": Vector2(13.0, 28.0), "CB1": Vector2(-5.0, 31.0), "CB2": Vector2(5.0, 31.0),
		"SS": Vector2(7.0, 52.0), "FS": Vector2(-1.0, 63.0)})


static func hands_team() -> DefPlayData:
	return _special("Hands Team", "special.hands", "hands", "The surest hands up close, for an onside kick.", {
		"DE1": Vector2(-18.0, 11.5), "DT1": Vector2(-9.0, 10.6), "DT2": Vector2(3.0, 10.6), "DE2": Vector2(18.0, 11.5), "MLB": Vector2(8.0, 10.6),
		"WLB": Vector2(12.5, 10.8), "SLB": Vector2(-2.0, 14.0), "CB1": Vector2(6.0, 15.5), "CB2": Vector2(12.0, 16.0),
		"SS": Vector2(19.0, 17.0), "FS": Vector2(0.0, 46.0)})
