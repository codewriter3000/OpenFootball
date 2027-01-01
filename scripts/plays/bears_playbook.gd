class_name BearsPlaybook
extends RefCounted
## The 1985 Chicago Bears defense: Buddy Ryan's 46, as the coaches' book of
## that year has it. The book has defense only, so there are no plays for an
## offense in here.
##
## The book's men and the places they have here:
##   Pro (4-3)     everybody in his usual place. Both outside linebackers are on the line
##   Bear (3-4)    the nose is DT1 and the ends DE1 and DT2. Sam, the fourth linebacker, is
##                 in DE2's place, Will is WLB, Buck is MLB and Mac is SLB
##   Nickel        the extra back is in SLB's place
##   Goal line     the fourth linebacker is in SS's place, and FS is the man outside the
##                 tight end
## The tight end's side is the right, and the front turns round to face him.
##
## "Pressure" in the book is a man who covers somebody, and comes if that man
## stays in to block. A "contain" rusher goes round the outside. A "double" is
## two men on one receiver, one of them deep and inside.

const NAME := "1985 Chicago Bears"
const PREFIX := "bears."


## Every call, front by front.
static func calls() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = [
		bear_y_blitz(), bear_x_blitz(), bear_dog_switch(),
		bear_sam_3(), bear_9_will(), bear_9_bandit(),
		pro_dog(), pro_snake_outside(), pro_snake_inside(), pro_fox(), pro_cover_33(),
		front_dog("4-3 Over", "Over Dog"), front_dog("Under Front", "Under Dog"),
		front_dog("46 Swim", "Swim Dog"), front_dog("46 Sink", "Sink Dog"),
		okie_cover_33(), stack_23(),
		nickel_54(), nickel_54_double(), nickel_51(), nickel_51_double(), nickel_52_wild(),
		nickel_53(), nickel_56(), nickel_51_sam(), nickel_51_will(), nickel_special(),
		buffalo_cover_3(), buffalo_whip(), buffalo_slash(),
		goal_line_bash(), goal_line_gaps(),
	]
	return out


# ------------------------------------------------------------------ building a call

## A call from a front, run with this grouping ("" = the usual men).
static func _call(formation: String, name: String, group: String = "") -> DefPlayData:
	var id := PREFIX + formation.to_snake_case().replace(" ", "_").replace("-", "_") + "." + name.to_lower().replace(" ", "_")
	var p := DefensePlaybook._front(formation, name, id)
	p.group = group
	return p


## Lays these jobs over the call (see StuntPackage).
static func _stunt(p: DefPlayData, name: String, men: Dictionary) -> DefPlayData:
	var out := StuntPackage.apply(p, {"name": name, "toward": 0, "men": men})
	out.base_assign = p.assign.duplicate(true)
	return out


static func _blitz(gap: int) -> Dictionary:
	return {"job": "blitz", "gap": gap}


static func _slant(gap: int) -> Dictionary:
	return {"job": "slant", "gap": gap}


## He covers his man, and comes through this gap if that man stays in to block.
static func _pressure(target: String, gap: int) -> Dictionary:
	return {"job": "green_dog", "target": target, "gap": gap}


## One tackle goes across the center, and the other comes round behind him.
static func _tackles_cross(men: Dictionary) -> Dictionary:
	men["DT1"] = {"job": "penetrate", "gap": 1}
	men["DT2"] = {"job": "loop", "gap": -1, "delay": 0.3, "behind": "DT1", "path": "loop"}
	return men


## Gives each of these men the zone named for him. A man who started on the
## line as a rusher is marked as one who drops.
static func _zones(p: DefPlayData, jobs: Dictionary) -> void:
	for role: String in jobs:
		p.assign[role] = DefAssign.build(jobs[role])
		if role in FC.DL_ROLES:
			p.assign[role]["dropper"] = true


## Each of these men goes with the receiver named for him from where he
## stands.
static func _men(p: DefPlayData, jobs: Dictionary) -> void:
	for role: String in jobs:
		p.assign[role] = DefensePlaybook._man(jobs[role])


## Three deep, whoever has the thirds.
static func _deep_thirds(p: DefPlayData, left: String, mid: String, right: String) -> void:
	_zones(p, {left: "deep_third_left", mid: "deep_third_mid", right: "deep_third_right"})
	for role: String in ["CB1", "CB2"]:
		if role in [left, right]:
			p.align[role] = {"over": "X" if role == "CB1" else "Z", "depth": 7.0, "shade": 0.5}


# ------------------------------------------------------------------ Bear

## The three down men and both outside linebackers, sent as the front is drawn.
const BEAR_FIVE := {"DE1": -2, "DT1": 1, "DT2": 2, "WLB": -4, "DE2": 4}


static func bear_y_blitz() -> DefPlayData:
	var p := _call("46 Bear", "Bear Y Blitz", "3-4-4")
	DefensePlaybook._rush(p, BEAR_FIVE)
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	DefensePlaybook._over(p, "SS", "Y", 4.0, 0.3)
	DefensePlaybook._over(p, "FS", "H", 6.0, 0.6)
	_men(p, {"MLB": "RB", "SLB": "RB"})
	p.blurb = "Six come and nobody is deep. The linebacker away from the tight end goes up the middle."
	# The linebacker has the gap the tackles' cross would use, so they go straight.
	return _stunt(p, "Bear Y", {"MLB": _blitz(-1), "SS": _pressure("Y", 4), "SLB": _pressure("RB", 3)})


static func bear_x_blitz() -> DefPlayData:
	var p := _call("46 Bear", "Bear X Blitz", "3-4-4")
	DefensePlaybook._rush(p, BEAR_FIVE)
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	DefensePlaybook._over(p, "FS", "Y", 6.0, 0.5)
	DefensePlaybook._over(p, "SLB", "H", 4.5, 0.6)
	_men(p, {"SS": "Y", "MLB": "RB"})
	p.positions["SS"] = Vector2(4.6, 3.0)
	p.blurb = "Six come and nobody is deep. The strong safety blitzes inside the tight end."
	return _stunt(p, "Bear X", _tackles_cross({"SS": _blitz(3), "MLB": _pressure("RB", -1)}))


static func bear_dog_switch() -> DefPlayData:
	var p := _call("46 Bear", "Bear 1 Dog Switch", "3-4-4")
	DefensePlaybook._rush(p, BEAR_FIVE)
	DefensePlaybook._man_corners(p, 3.0, 0.6)
	DefensePlaybook._over(p, "SS", "Y", 4.0, 0.3)
	DefensePlaybook._over(p, "SLB", "H", 4.5, 0.6)
	_men(p, {"MLB": "RB"})
	DefensePlaybook._one_deep(p, "FS")
	p.blurb = "The 46 with a man deep. Five rush and everybody else is man to man."
	return p


static func bear_sam_3() -> DefPlayData:
	var p := _call("Bear 3 Sam", "Bear 3 Sam", "3-4-4")
	DefensePlaybook._rush(p, {"DE1": -2, "DT1": -1, "DT2": 2, "DE2": 4})
	p.positions["FS"] = Vector2(0.0, 13.5)
	_deep_thirds(p, "CB1", "FS", "CB2")
	_zones(p, {"SS": "curl_flat_right", "MLB": "hook_curl_right", "SLB": "hook_left", "WLB": "curl_flat_left"})
	p.blurb = "Looks like the blitz and is not. Sam rushes, and the other three linebackers drop."
	return p


static func bear_9_will() -> DefPlayData:
	var p := _call("Bear 9", "Bear 9 Will", "3-4-4")
	DefensePlaybook._rush(p, {"DE1": -2, "DT1": 1, "DT2": 2, "WLB": -4})
	_deep_thirds(p, "CB1", "SS", "CB2")
	_zones(p, {"DE2": "curl_flat_right", "SLB": "hook_curl_right", "FS": "hook_left", "MLB": "curl_flat_left"})
	p.blurb = "Nine near the line. Will rushes, and the strong safety runs back to the deep middle."
	return p


static func bear_9_bandit() -> DefPlayData:
	var p := _call("Bear 9", "Bear 9 Bandit", "3-4-4")
	DefensePlaybook._rush(p, {"DE1": -2, "DT1": 1, "DT2": 2})
	_deep_thirds(p, "CB1", "SS", "CB2")
	_zones(p, {"DE2": "curl_flat_right", "SLB": "hook_curl_right", "FS": "hook_mid", "MLB": "hook_left", "WLB": "curl_flat_left"})
	p.blurb = "The free safety blitzes from behind the nose. Both outside linebackers drop."
	return _stunt(p, "Bandit", {"FS": _blitz(-1)})


# ------------------------------------------------------------------ Pro

static func pro_dog() -> DefPlayData:
	return front_dog("46 Pro", "Pro Dog")


## The Dog is the same blitz from every four-man front: both outside
## linebackers go round the ends, the ends go inside, the tackles cross, and
## everybody else is man to man.
static func front_dog(formation: String, name: String) -> DefPlayData:
	var p := _call(formation, name)
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3})
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	DefensePlaybook._over(p, "SS", "Y", 4.5, 0.4)
	DefensePlaybook._over(p, "FS", "H", 6.0, 0.6)
	_men(p, {"MLB": "RB", "WLB": "RB", "SLB": "RB"})
	p.blurb = "Both outside linebackers come. Mike has the back, and comes too if the back blocks."
	# Will goes round the outside, so he starts outside the end.
	if p.tech.get("WLB", "") == "L10":
		p.tech["WLB"] = "L40"
		p.positions["WLB"] = Vector2(-4.4, 3.0)
	# An end outside the tight end has one gap further to go.
	var wide: bool = p.tech.get("DE2", "") == "R9"
	return _stunt(p, "Dog", _tackles_cross({
		"WLB": _blitz(-4), "SLB": _blitz(4), "MLB": _pressure("RB", 1),
		"DE1": _slant(-2), "DE2": _slant(3 if wide else 2),
	}))


static func pro_snake_outside() -> DefPlayData:
	return _snake("Pro Snake Outside", 4, 3)


static func pro_snake_inside() -> DefPlayData:
	return _snake("Pro Snake Inside", 3, 4)


## Two come off the tight end's side, the strong safety and Sam, and one of
## them goes outside.
static func _snake(name: String, safety: int, sam: int) -> DefPlayData:
	var p := _call("46 Pro", name)
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3})
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	DefensePlaybook._over(p, "FS", "Y", 6.0, 0.5)
	DefensePlaybook._over(p, "WLB", "H", 4.5, 0.6)
	_men(p, {"SS": "Y", "SLB": "Y", "MLB": "RB"})
	p.positions["SS"] = Vector2(5.9, 3.0)
	p.blurb = "The strong safety and Sam both come from the tight end's side. %s goes outside." % ("The safety" if safety > sam else "Sam")
	return _stunt(p, "Snake", {
		"SS": _blitz(safety), "SLB": _blitz(sam), "DE2": _slant(2), "DT2": _slant(1), "MLB": _pressure("RB", -1),
	})


static func pro_fox() -> DefPlayData:
	var p := _call("46 Pro", "Pro Fox")
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3})
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	DefensePlaybook._over(p, "SS", "H", 4.5, 0.8)
	_men(p, {"MLB": "RB", "FS": "RB", "WLB": "RB", "SLB": "Y"})
	p.positions["FS"] = Vector2(-1.4, 5.5)
	p.blurb = "Mike and the free safety come up the middle, one on each side of the center."
	return _stunt(p, "Fox", {
		"MLB": _blitz(1), "FS": _blitz(-1), "DT1": _slant(-2), "DT2": _slant(2),
		"SLB": _pressure("Y", 4), "WLB": _pressure("RB", -4),
	})


static func pro_cover_33() -> DefPlayData:
	var p := _call("46 Pro", "Pro Cover 33")
	DefensePlaybook._rush(p, {"DE1": -2, "DT1": -1, "DT2": 1, "DE2": 3})
	p.positions["FS"] = Vector2(0.0, 13.5)
	_deep_thirds(p, "CB1", "FS", "CB2")
	_zones(p, {"SS": "flat_right", "SLB": "curl_right", "MLB": "hook_mid", "WLB": "curl_flat_left"})
	p.blurb = "Short yardage. Six on the line, and three deep behind them."
	return p


static func okie_cover_33() -> DefPlayData:
	var p := _call("3-4 Okie", "Okie Cover 33", "3-4-4")
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": 1, "DT2": 2, "WLB": -4})
	p.positions["FS"] = Vector2(0.0, 13.5)
	p.positions["SS"] = Vector2(8.0, 6.0)
	_deep_thirds(p, "CB1", "FS", "CB2")
	_zones(p, {"SS": "flat_right", "DE2": "curl_right", "SLB": "hook_mid", "MLB": "curl_flat_left"})
	p.blurb = "Three down and four linebackers. Will rushes and Sam drops."
	return p


static func stack_23() -> DefPlayData:
	var p := _call("46 Stack", "Stack 23")
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3})
	_zones(p, {
		"CB1": "deep_half_left", "CB2": "deep_half_right",
		"WLB": "curl_flat_left", "FS": "hook_left", "MLB": "hook_mid", "SLB": "curl_right", "SS": "flat_right",
	})
	p.blurb = "Nine near the line and only the corners deep. Hard to run on, easy to throw over."
	return p


# ------------------------------------------------------------------ Nickel

const FOUR_RUSH := {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3}


## Nickel with four rushing and man to man on all five receivers.
static func _nickel_man(name: String) -> DefPlayData:
	var p := _call("46 Nickel", name, "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	DefensePlaybook._man_corners(p, 3.0, 0.8)
	DefensePlaybook._over(p, "SS", "H", 5.0, 0.5)
	DefensePlaybook._over(p, "MLB", "Y", 4.5, 0.5)
	_men(p, {"WLB": "RB"})
	return p


static func nickel_54() -> DefPlayData:
	var p := _nickel_man("Nickel 54")
	_zones(p, {"SLB": "deep_half_left", "FS": "deep_half_right"})
	p.blurb = "Five men on five receivers, with two deep to help them."
	return p


static func nickel_54_double() -> DefPlayData:
	var p := _nickel_man("Nickel 54 Double")
	DefensePlaybook._over(p, "SLB", "X", 9.0, 2.0)
	DefensePlaybook._over(p, "FS", "Z", 9.0, 2.0)
	p.blurb = "Two men on each wide receiver, and nobody on the rest but the man who has him."
	return p


static func nickel_51() -> DefPlayData:
	var p := _nickel_man("Nickel 51")
	DefensePlaybook._one_deep(p, "FS")
	p.positions["SLB"] = Vector2(-4.0, 9.0)
	_zones(p, {"SLB": "hook_mid"})
	p.blurb = "Man to man with one deep and the nickel back loose in the short middle."
	return p


static func nickel_51_double() -> DefPlayData:
	var p := _nickel_man("Nickel 51 Double")
	DefensePlaybook._one_deep(p, "FS")
	DefensePlaybook._over(p, "SLB", "X", 8.0, 2.0)
	p.blurb = "Man to man with one deep. The nickel back helps on the split end."
	return p


static func nickel_52_wild() -> DefPlayData:
	var p := _call("46 Nickel", "Nickel 52 Wild", "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	p.align["CB1"] = {"over": "X", "depth": 5.0, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 5.0, "shade": 0.5}
	DefensePlaybook._over(p, "SS", "Y", 5.0, 0.4)
	_zones(p, {
		"SLB": "deep_half_left", "FS": "deep_half_right",
		"CB1": "curl_flat_left", "CB2": "curl_flat_right", "MLB": "hook_right", "WLB": "hook_curl_left",
	})
	p.blurb = "Two deep with the corners short, and the strong safety on the tight end all the way."
	return p


## Three deep turned toward the tight end: his corner stays short and the free
## safety has the third behind him.
static func nickel_53() -> DefPlayData:
	var p := _call("46 Nickel", "Nickel 53", "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	p.positions["SLB"] = Vector2(-3.0, 13.5)
	p.positions["FS"] = Vector2(12.0, 13.0)
	p.align["CB2"] = {"over": "Z", "depth": 5.0, "shade": 0.5}
	_deep_thirds(p, "CB1", "SLB", "FS")
	_zones(p, {"CB2": "flat_right", "SS": "curl_right", "MLB": "hook_right", "WLB": "hook_left"})
	p.blurb = "Three deep, turned to the tight end. His corner sits in the flat."
	return p


## The same turned the other way.
static func nickel_56() -> DefPlayData:
	var p := _call("46 Nickel", "Nickel 56", "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	p.positions["SLB"] = Vector2(-12.0, 13.0)
	p.positions["FS"] = Vector2(3.0, 13.5)
	p.align["CB1"] = {"over": "X", "depth": 5.0, "shade": 0.5}
	_deep_thirds(p, "SLB", "FS", "CB2")
	_zones(p, {"CB1": "flat_left", "SS": "flat_right", "MLB": "hook_curl_right", "WLB": "hook_curl_left"})
	p.blurb = "Three deep, turned away from the tight end. The split end's corner sits in the flat."
	return p


static func nickel_51_sam() -> DefPlayData:
	var p := _nickel_man("Nickel 51 Sam")
	DefensePlaybook._one_deep(p, "SLB")
	DefensePlaybook._over(p, "FS", "Y", 6.0, 0.5)
	p.tech["MLB"] = "R30"
	p.align.erase("MLB")
	p.blurb = "The linebacker on the tight end's side comes round the end. One deep."
	return _stunt(p, "51 Sam", {"MLB": _blitz(3), "DE2": _slant(2)})


static func nickel_51_will() -> DefPlayData:
	var p := _nickel_man("Nickel 51 Will")
	DefensePlaybook._one_deep(p, "FS")
	DefensePlaybook._over(p, "SLB", "H", 5.0, 0.5)
	DefensePlaybook._over(p, "SS", "Y", 4.5, 0.4)
	p.tech["MLB"] = "R30"
	p.align.erase("MLB")
	_men(p, {"MLB": "RB"})
	p.blurb = "The linebacker away from the tight end comes round the end. One deep."
	return _stunt(p, "51 Will", {"WLB": _blitz(-3), "DE1": _slant(-2)})


static func nickel_special() -> DefPlayData:
	var p := _nickel_man("Nickel Special")
	p.positions["SLB"] = Vector2(-1.0, 6.5)
	p.positions["FS"] = Vector2(1.0, 6.5)
	_men(p, {"SLB": "RB", "FS": "RB"})
	p.blurb = "Two defensive backs come up the middle. Nobody is deep."
	return _stunt(p, "Special", {
		"SLB": _blitz(-1), "FS": _blitz(1), "DT1": _slant(-2), "DT2": _slant(2),
		"WLB": _pressure("RB", -2), "MLB": _pressure("Y", 2),
	})


static func buffalo_cover_3() -> DefPlayData:
	var p := _call("Buffalo Nickel", "Buffalo Cover 3", "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	_deep_thirds(p, "CB1", "FS", "CB2")
	_zones(p, {"SLB": "curl_flat_left", "SS": "curl_flat_right", "WLB": "hook_curl_left", "MLB": "hook_curl_right"})
	p.blurb = "Three deep, with a defensive back near the line on each side who might be coming."
	return p


static func buffalo_whip() -> DefPlayData:
	var p := _buffalo_man("Buffalo Whip")
	DefensePlaybook._over(p, "FS", "H", 6.0, 0.6)
	DefensePlaybook._over(p, "SS", "Y", 4.5, 0.4)
	_men(p, {"SLB": "H", "WLB": "RB", "MLB": "RB"})
	p.blurb = "The nickel back and a linebacker come from the side away from the tight end."
	return _stunt(p, "Whip", {
		"SLB": _blitz(-4), "WLB": _blitz(-3), "DE1": _slant(-2), "DT1": _slant(1), "DT2": _slant(2),
	})


static func buffalo_slash() -> DefPlayData:
	var p := _buffalo_man("Buffalo Slash")
	DefensePlaybook._over(p, "FS", "Y", 6.0, 0.5)
	DefensePlaybook._over(p, "SLB", "H", 4.5, 0.6)
	_men(p, {"SS": "Y", "WLB": "RB", "MLB": "RB"})
	p.positions["SS"] = Vector2(5.9, 3.0)
	p.blurb = "The strong safety and a linebacker come from the tight end's side."
	return _stunt(p, "Slash", {
		"SS": _blitz(4), "MLB": _blitz(3), "DE2": _slant(2), "DT2": _slant(-1), "DT1": _slant(-2),
	})


static func _buffalo_man(name: String) -> DefPlayData:
	var p := _call("Buffalo Nickel", name, "4-2-5")
	DefensePlaybook._rush(p, FOUR_RUSH)
	DefensePlaybook._man_corners(p, 2.5, 0.6)
	return p


# ------------------------------------------------------------------ goal line

## Every man in the goal line front who covers somebody.
static func _goal_line(name: String) -> DefPlayData:
	var p := _call("46 Goal Line", name, "4-4-3")
	p.align["CB1"] = {"over": "X", "depth": 1.8, "shade": 0.5}
	p.align["CB2"] = {"over": "Z", "depth": 1.8, "shade": 0.5}
	_men(p, {"CB1": "X", "CB2": "Z", "SLB": "Y", "SS": "H", "MLB": "RB"})
	return p


static func goal_line_bash() -> DefPlayData:
	var p := _goal_line("Goal Line Bash")
	DefensePlaybook._rush(p, {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 2, "WLB": -4, "FS": 4})
	p.blurb = "A yard to go. The last man on each end of the line comes hard round the outside."
	return p


static func goal_line_gaps() -> DefPlayData:
	var p := _goal_line("Goal Line Gaps")
	DefensePlaybook._rush(p, {"DE1": -2, "DT1": -1, "DT2": 1, "DE2": 2, "WLB": -3, "FS": 4})
	p.blurb = "A yard to go. Every man on the line has one gap and goes straight through it."
	return p
