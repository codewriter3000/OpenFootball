class_name AlabamaPlaybook
extends RefCounted
## The 2008 Alabama defense: Nick Saban's, as the coaches' book of that year
## has it. The book has defense only, so there are no plays for an offense in
## here.
##
## Every call is a row in `_rows`: the front, what the book calls it, and each
## man's job as the book's first drawing of it has them, against a tight end
## on the right. The book's second drawing of most calls is the same call
## checked to another formation; those are not here.
##
## The book's men and the places they have here:
##   Base (3-4)     the nose is DT1 and the ends DE1 and DT2. Sam, on the tight end, is in
##                  DE2's place and Jack, the other man on the end of the line, is WLB.
##                  Mike is SLB and Will is MLB
##   40s (4-3)      everybody in his usual place
##   Nickel, dime   Star, the extra back, is in SLB's place. Mac is MLB and Money is WLB:
##                  a linebacker in the nickel and a sixth back in the dime
##   Dime Odd       three down. Buck stands in DE2's place, Mac is MLB, Star is SLB and
##                  Money WLB
##   Nickel Base    three down and Jack in DE2's place, with Star for Sam
##   Hippo          four linemen and four linebackers: Will is in SS's place, and the
##                  backs who are left are CB1, CB2 and FS
##   Elephant       five linemen and four linebackers: the nose is in FS's place and
##                  Buck in SS's, and the two backs are the corners
##
## What the book's coverage words are here:
##   bail 1/3, fire zone 1/3    a match third: the corner takes #1 if he goes deep
##   wall/flat, buzz, Rip/Liz   a match seam: he takes #2 if that man goes deep or out
##   hook 3, 3 up is 3, relate #3   a match on #3
##   #4 / 1st crosser           a match on the crosser
##   Mod                        a match quarter, and a match safety inside it
##   Cut                        a match cut: he takes #2 if that man goes deep or in
##   Cone                       a bracket on #1
##   trap, 1st flat, switch     a match flat: the first man to break out short
##   MEG, bump, dog             plain man to man
##   funnel                     the linebackers and a safety share the backs: one has
##                              each back, and the man left over sits in the short middle

const NAME := "2008 Alabama"
const PREFIX := "alabama."
## The men each front is played with ("" = the usual eleven).
const GROUPS := {
	"Bama Base": "3-4-4", "Bama Tite": "3-4-4", "Bama Under": "3-4-4", "Bama Split": "3-4-4",
	"Bama Green": "", "Bama 40": "", "Bama 40 Point": "", "Bama 49": "",
	"Bama Flex": "4-2-5", "Bama Even": "4-2-5", "Bama Okie": "4-2-5",
	"Bama Dime": "4-1-6", "Bama Dime Odd": "3-2-6", "Bama Nickel Base": "3-3-5",
	"Bama Hippo": "4-4-3", "Bama Hippo Diamond": "4-4-3", "Bama Elephant": "5-4-2",
}
const FRONT := "Bama "


## Every call, front by front, in the order the book's fronts come.
static func calls() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = []
	for row: Dictionary in _rows():
		out.append(_build(row))
	return out


# ------------------------------------------------------------------ building a call

## The id a call has for good: "alabama.under.hawk_a".
static func id_of(front: String, name: String) -> String:
	return PREFIX + ("%s.%s" % [front.trim_prefix(FRONT), name]).to_lower().replace(" ", "_").replace("-", "_")


## One row made into a call. A row says, by role:
##   rush    the gap he rushes through
##   stunt   his part in the blitz (see StuntPackage)
##   zone    the zone he drops to, by its name in DefAssign
##   man     the receiver he covers from where he stands
##   over    the receiver he covers and lines up across from: [who, how deep, how far inside]
##   at      where he starts, when it is not where the front has him
##   tech    another technique to line up in: "R10", or ["R10", how deep]
## and `cb` says what the two corners do (see `_corner`).
static func _build(row: Dictionary) -> DefPlayData:
	var front: String = FRONT + String(row["f"])
	var p := DefensePlaybook._front(front, row["n"], id_of(front, row["n"]))
	p.group = GROUPS[front]
	p.blurb = row["b"]
	var techs: Dictionary = row.get("tech", {})
	for role: String in techs:
		var t: Variant = techs[role]
		var name: String = t[0] if t is Array else t
		var was: Vector2 = p.positions[role]
		var y := float(t[1]) if t is Array else (was.y if RushFront.is_down(name) == (was.y <= RushFront.ON_LINE) else (RushFront.LINE_Y if RushFront.is_down(name) else RushFront.OFF_DEPTH))
		p.tech[role] = name
		p.positions[role] = DefFormations.tech_spot(name, y)
	var spots: Dictionary = row.get("at", {})
	for role: String in spots:
		p.positions[role] = spots[role]
	DefensePlaybook._rush(p, row.get("rush", {}))
	var zones: Dictionary = row.get("zone", {})
	for role: String in zones:
		p.assign[role] = DefAssign.build(zones[role])
		# A lineman who falls back leaves no gap to him. A linebacker who
		# stands on the end of the line still has his against a run.
		if (p.positions[role] as Vector2).y <= RushFront.ON_LINE and DefPersonnel.kind(p.group, role) == "DL":
			p.assign[role]["dropper"] = true
	var men: Dictionary = row.get("man", {})
	for role: String in men:
		p.assign[role] = DefensePlaybook._man(men[role])
	var overs: Dictionary = row.get("over", {})
	for role: String in overs:
		DefensePlaybook._over(p, role, overs[role][0], overs[role][1], overs[role][2])
	var corners: Array = row.get("cb", [])
	for i in corners.size():
		_corner(p, ["CB1", "CB2"][i], corners[i])
	var stunt: Dictionary = row.get("stunt", {})
	if stunt.is_empty():
		return p
	# Under the blitz each of its men has the plain job it is laid over: he
	# rushes through the same gap, or covers the man he is to watch.
	for role: String in stunt:
		if p.assign.has(role):
			continue
		if stunt[role].has("target"):
			p.assign[role] = DefensePlaybook._man(stunt[role]["target"])
		else:
			p.assign[role] = {"type": "rush", "gap": int(stunt[role]["gap"])}
	var out := StuntPackage.apply(p, {"name": row["n"], "toward": 0, "men": stunt})
	out.base_assign = p.assign.duplicate(true)
	return out


## What a corner does, in a word:
##   third    a match third, from seven yards off
##   quarter  a match quarter, from seven yards off;  bail: the same from up close
##   half     a deep half
##   squat    the flat, from five yards off;  flat: the same from up close
##   sink     curl to flat, under a deep route to the corner
##   trap     a match flat: he jumps the first man to break out
##   man      man to man from five yards off;  bump: up close;  off: well off and inside
## "" leaves him to the row.
static func _corner(p: DefPlayData, role: String, how: String) -> void:
	if how == "":
		return
	var side := "left" if role == "CB1" else "right"
	var wide := "X" if role == "CB1" else "Z"
	var man := {"man": [5.0, 0.6], "bump": [2.5, 0.6], "off": [6.5, 0.9]}
	if man.has(how):
		DefensePlaybook._over(p, role, wide, man[how][0], man[how][1])
		return
	var zone := {
		"third": ["match_third_", 7.0], "quarter": ["match_quarter_", 7.0], "bail": ["match_quarter_", 3.0],
		"half": ["deep_half_", 7.0], "squat": ["flat_", 5.0], "flat": ["flat_", 3.0],
		"sink": ["curl_flat_", 5.0], "trap": ["match_flat_", 4.0],
	}
	p.assign[role] = DefAssign.build(zone[how][0] + side)
	p.align[role] = {"over": wide, "depth": zone[how][1], "shade": 0.5}


static func B(gap: int) -> Dictionary:
	return {"job": "blitz", "gap": gap}


static func S(gap: int) -> Dictionary:
	return {"job": "slant", "gap": gap}


## He goes first and hard, to take a blocker with him.
static func P(gap: int) -> Dictionary:
	return {"job": "penetrate", "gap": gap}


## He comes round behind this man.
static func L(gap: int, behind: String) -> Dictionary:
	return {"job": "loop", "gap": gap, "delay": 0.3, "behind": behind, "path": "loop"}


## He covers his man, and comes through this gap if that man stays in to block.
static func G(target: String, gap: int) -> Dictionary:
	return {"job": "green_dog", "target": target, "gap": gap}


# ------------------------------------------------------------------ the calls

const DOWN_STRONG := Vector2(8.0, 7.0)     # a safety walked down over the tight end
const DOWN_WEAK := Vector2(-8.0, 7.0)      # and on the other side
const BUZZ_STRONG := Vector2(6.5, 8.0)     # a safety on his way down inside, to the hook
const QUARTER_R := Vector2(7.0, 10.0)      # a safety who plays a quarter flat-footed
const QUARTER_L := Vector2(-7.0, 10.0)
const STAR_UP := Vector2(-6.5, 3.0)        # the extra back crept in to come off the edge
const OVER_SLOT := Vector2(-9.0, 9.0)      # the safety behind him, who takes his place


static func _rows() -> Array[Dictionary]:
	# The four who rush when nothing else is called, front by front.
	var base := {"DE1": -3, "DT1": 1, "DT2": 3, "WLB": -4}
	var under := {"DE1": -2, "DT1": 1, "DT2": 3, "WLB": -4}
	var green := {"DE1": -3, "DT1": -2, "DT2": 1, "DE2": 3}
	var forty := {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 4}
	var even := {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 4}
	var slot := ["H", 5.0, 0.5]
	var out: Array[Dictionary] = [
		# ---- Base: three down, Sam on the tight end and Jack on the other end.
		{"f": "Base", "n": "Strong 3 Auto", "b": "Three deep. Sam rushes, Jack drops, and the strong safety comes down to the tight end's side.",
			"rush": {"DE2": 3, "DT2": 2, "DT1": -1, "DE1": -3},
			"zone": {"WLB": "match_seam_left", "SLB": "hook_right", "MLB": "hook_left", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["third", "third"]},
		{"f": "Base", "n": "Strong Fire Zone", "b": "Five come from the tight end's side: Sam round the end and Mike inside him. Three under, three deep.",
			"rush": {"DE2": 4, "DT1": -1, "DE1": -3}, "stunt": {"DT2": S(1), "SLB": B(2)},
			"zone": {"WLB": "match_seam_left", "MLB": "match_three_mid", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["man", "third"]},
		{"f": "Base", "n": "Tilt Fire Zone", "b": "The same blitz with both ends crashing inside and the nose looping out to contain.",
			"tech": {"DE1": "L4i"},
			"rush": {"DE2": 4}, "stunt": {"DT2": S(1), "DE1": S(-1), "DT1": L(-3, "DE1"), "SLB": B(2)},
			"zone": {"WLB": "match_seam_left", "MLB": "match_three_mid", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["man", "third"]},
		{"f": "Base", "n": "Closed Fire Zone Ted", "b": "The man on the tight end slants inside his end and Mike comes up the middle. Three under, three deep.",
			"rush": {"DT2": 3, "DT1": -1, "DE1": -3}, "stunt": {"DE2": S(2), "SLB": B(1)},
			"zone": {"WLB": "match_seam_left", "MLB": "match_three_mid", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["bump", "third"]},
		{"f": "Base", "n": "Closed Sonic Ted", "b": "The strong safety blitzes off the edge. Two deep behind it, and the corner on that side jumps the flat.",
			"rush": {"DE2": 3, "DT1": 1, "DE1": -3}, "stunt": {"DT2": S(2), "SS": B(4)},
			"zone": {"WLB": "curl_flat_left", "SLB": "hook_right", "MLB": "hook_left", "FS": "deep_half_right"},
			"at": {"SS": Vector2(7.0, 5.0)}, "cb": ["half", "trap"]},
		{"f": "Base", "n": "Rattler", "b": "Nobody deep. Six come, the strong safety outside everybody; Sam and Will come too if the backs block.",
			"rush": {"DT2": 2, "DT1": -1, "DE1": -2, "WLB": -4},
			"stunt": {"SLB": B(1), "SS": B(4), "DE2": G("H", 3), "MLB": G("RB", -3)},
			"over": {"FS": ["Y", 6.0, 0.5]}, "at": {"SS": Vector2(6.5, 5.0)}, "cb": ["off", "off"]},
		{"f": "Base", "n": "Cobra", "b": "Nobody deep. Six come, the strong safety and Mike up the middle; Sam and Will come too if the backs block.",
			"rush": {"DT2": 3, "DT1": -1, "DE1": -3, "WLB": -4},
			"stunt": {"SLB": B(1), "SS": B(2), "DE2": G("H", 4), "MLB": G("RB", -2)},
			"over": {"FS": ["Y", 6.0, 0.5]}, "at": {"SS": Vector2(4.5, 5.5)}, "cb": ["off", "off"]},
		{"f": "Base", "n": "Weak Jack 2", "b": "Two deep with the corners sitting in the flats. Jack is the fourth rusher.",
			"rush": base,
			"zone": {"DE2": "curl_right", "SLB": "hook_mid", "MLB": "vhook_left", "SS": "deep_half_right", "FS": "deep_half_left"},
			"cb": ["squat", "squat"]},
		{"f": "Base", "n": "Weak Jack 7 Meg", "b": "Quarters that turns into man. The corners have the wide men everywhere, and the safeties take whoever comes deep inside.",
			"rush": base,
			"zone": {"DE2": "match_seam_right", "SLB": "match_three_mid", "MLB": "match_cross_left", "SS": "match_safety_right", "FS": "match_safety_left"},
			"at": {"SS": QUARTER_R, "FS": QUARTER_L}, "cb": ["man", "man"]},
		{"f": "Base", "n": "Weak Jack Red 7", "b": "For the red zone. The corners press and bail, and each safety doubles the wide man on his side.",
			"rush": base,
			"zone": {"DE2": "match_seam_right", "SLB": "match_three_mid", "MLB": "match_cross_left", "SS": "bracket_right", "FS": "bracket_left"},
			"cb": ["bail", "bail"]},
		{"f": "Base", "n": "P-Zone Buzz", "b": "Only three rush. Five under and three deep, with the strong safety down in the hook.",
			"rush": {"DE1": -3, "DT1": 1, "DT2": 3},
			"zone": {"DE2": "match_seam_right", "WLB": "curl_flat_left", "SLB": "hook_mid", "MLB": "hook_curl_left", "SS": "hook_curl_right", "FS": "deep_third_mid"},
			"at": {"SS": BUZZ_STRONG}, "cb": ["third", "third"]},
		{"f": "Base", "n": "Frisco A", "b": "Mike and the strong safety come through the tight end's side. Sam and Jack both drop.",
			"rush": {"DT2": 3, "DT1": -1, "DE1": -3}, "stunt": {"SLB": B(1), "SS": B(2)},
			"zone": {"DE2": "match_seam_right", "WLB": "match_seam_left", "MLB": "match_three_mid", "FS": "deep_third_mid"},
			"at": {"SS": Vector2(4.5, 5.5)}, "cb": ["bump", "third"]},
		{"f": "Base", "n": "Tilt Sarah", "b": "The strong safety is the fourth rusher. Both outside linebackers drop, and it is three deep.",
			"rush": {"DT2": 3, "DT1": 1, "DE1": -3}, "stunt": {"SS": B(2)},
			"zone": {"DE2": "curl_flat_right", "WLB": "curl_flat_left", "SLB": "hook_right", "MLB": "hook_left", "FS": "deep_third_mid"},
			"at": {"SS": Vector2(4.5, 5.5)}, "cb": ["third", "third"]},
		# ---- Tite: both ends inside the tackles.
		{"f": "Tite", "n": "Rush 90 Safety", "b": "Five rush with both outside linebackers coming. Man to man behind it with one deep.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": 1, "DE1": -2, "WLB": -4},
			"man": {"SLB": "RB"}, "over": {"SS": ["Y", 5.0, 0.4], "MLB": ["H", 4.5, 0.5]},
			"zone": {"FS": "deep_mid_alone"}, "at": {"FS": Vector2(0.0, 13.0)}, "cb": ["bump", "bump"]},
		# ---- Under: the nose shaded to the tight end and a 3 technique away from him.
		{"f": "Under", "n": "Hawk A", "b": "Nobody deep. Six come, Will up the middle, and everybody else has a man.",
			"rush": {"DE2": 4, "DT2": 3, "DT1": 1, "DE1": -2, "WLB": -4}, "stunt": {"MLB": B(-1)},
			"man": {"SLB": "RB"}, "over": {"SS": ["Y", 5.0, 0.4], "FS": ["H", 6.0, 0.6]}, "cb": ["off", "off"]},
		{"f": "Under", "n": "Zone Alert Bump", "b": "Three deep with the strong safety buzzing down inside. The corner away from the tight end has his man.",
			"rush": under, "tech": {"SLB": "R10", "MLB": "L40"},
			"zone": {"DE2": "match_seam_right", "SLB": "match_three_mid", "MLB": "curl_flat_left", "SS": "hook_curl_right", "FS": "deep_third_mid"},
			"at": {"SS": BUZZ_STRONG}, "cb": ["man", "third"]},
		{"f": "Under", "n": "6 Adjusted", "b": "Three deep, turned away from the tight end: the free safety comes down and the strong safety has the middle.",
			"rush": under,
			"zone": {"DE2": "curl_flat_right", "SLB": "hook_right", "MLB": "hook_left", "FS": "match_seam_left", "SS": "deep_third_mid"},
			"at": {"FS": DOWN_WEAK}, "cb": ["third", "third"]},
		{"f": "Under", "n": "1 Alert", "b": "Man to man with one deep. Sam has the tight end, and a linebacker is loose in the short middle.",
			"rush": under,
			"man": {"DE2": "Y", "SLB": "RB"}, "over": {"FS": ["H", 6.0, 0.6]},
			"zone": {"MLB": "hook_mid_short", "SS": "deep_mid_alone"}, "cb": ["bump", "bump"]},
		{"f": "Under", "n": "1 Buck", "b": "Man to man with one deep. The strong safety has the tight end, and Sam jumps the first man to the flat.",
			"rush": under, "tech": {"SLB": "R10"},
			"zone": {"DE2": "match_flat_right", "FS": "deep_mid_alone"},
			"man": {"SLB": "RB"}, "over": {"SS": ["Y", 5.0, 0.4], "MLB": ["H", 4.5, 0.5]}, "cb": ["bump", "bump"]},
		{"f": "Under", "n": "Philly", "b": "Both inside linebackers cross and come up the middle. Sam and Jack drop, and it is three deep.",
			"rush": {"DT2": 3, "DE1": -3}, "stunt": {"DT1": S(-2), "SLB": B(-1), "MLB": B(1)},
			"zone": {"DE2": "match_seam_right", "WLB": "match_seam_left", "FS": "match_three_mid", "SS": "deep_third_mid"},
			"at": {"FS": Vector2(-3.0, 9.0)}, "cb": ["man", "third"]},
		{"f": "Under", "n": "Dbl 8 Meg", "b": "Man on the flanker with the strong safety on the tight end if he goes deep. Two deep the other way.",
			"rush": under,
			"zone": {"DE2": "match_flat_right", "SLB": "hook_curl_right", "MLB": "vhook_left", "SS": "match_safety_right", "FS": "deep_half_left"},
			"at": {"SS": Vector2(7.0, 9.0)}, "cb": ["squat", "man"]},
		{"f": "Under", "n": "Dbl 7 Meg", "b": "Quarters that turns into man: the corners on the wide men, the safeties on whoever comes deep inside.",
			"rush": under, "tech": {"SLB": "R10"},
			"zone": {"DE2": "match_flat_right", "SLB": "match_three_mid", "MLB": "match_cross_left", "SS": "match_safety_right", "FS": "match_safety_left"},
			"at": {"SS": QUARTER_R, "FS": QUARTER_L}, "cb": ["man", "man"]},
		{"f": "Under", "n": "Dbl 7 Clip", "b": "Two deep to the tight end's side. Away from it the corner has his man and the free safety robs the middle.",
			"rush": under,
			"zone": {"DE2": "curl_right", "SLB": "hook_mid", "MLB": "vhook_left", "SS": "deep_half_right", "FS": "deep_mid_hole"},
			"at": {"FS": Vector2(-3.0, 12.0)}, "cb": ["man", "squat"]},
		# ---- Split: the Base with the end away from the tight end moved inside.
		{"f": "Split", "n": "Dbl 2 Adjusted", "b": "Two deep. One corner sits in the flat and the other sinks under the deep out.",
			"rush": under,
			"zone": {"DE2": "curl_right", "SLB": "hook_mid", "MLB": "vhook_left", "SS": "deep_half_right", "FS": "deep_half_left"},
			"cb": ["squat", "sink"]},
		{"f": "Split", "n": "Dbl Red 7 Switch", "b": "For the red zone. The corners press and bail, and each safety doubles the wide man on his side.",
			"rush": under,
			"zone": {"DE2": "match_seam_right", "SLB": "match_three_mid", "MLB": "match_cross_left", "SS": "bracket_right", "FS": "bracket_left"},
			"cb": ["bail", "bail"]},
		# ---- Green: four linemen and Sam on the line, for two tight ends near the goal line.
		{"f": "Green", "n": "Green Zone Fist", "b": "Three deep near the goal line, with the strong safety down in the hook and Sam on the first man out.",
			"rush": green,
			"zone": {"SLB": "match_flat_right", "MLB": "match_three_mid", "WLB": "match_cross_left", "SS": "hook_curl_right", "FS": "deep_third_mid"},
			"at": {"SS": BUZZ_STRONG}, "cb": ["third", "third"]},
		{"f": "Green", "n": "Green Auto", "b": "Man to man near the goal line with one deep. The strong safety is in the box on the tight end.",
			"rush": green, "tech": {"MLB": "R10"},
			"zone": {"SLB": "match_flat_right", "FS": "deep_mid_alone"},
			"man": {"MLB": "RB"}, "over": {"SS": ["Y", 4.5, 0.4], "WLB": ["H", 4.5, 0.5]}, "cb": ["bump", "bump"]},
		# ---- 40: four down, the end on the tight end.
		{"f": "40", "n": "2 Slide", "b": "Two deep from the 4-3, with the corners sitting in the flats.",
			"rush": forty,
			"zone": {"SLB": "match_cut_right", "MLB": "hook_mid", "WLB": "vhook_left", "SS": "deep_half_right", "FS": "deep_half_left"},
			"cb": ["squat", "squat"]},
		{"f": "40", "n": "Dbl 6", "b": "Three deep, turned away from the tight end: the free safety comes down to the flat.",
			"rush": forty,
			"zone": {"SLB": "curl_flat_right", "MLB": "hook_right", "WLB": "hook_left", "FS": "match_seam_left", "SS": "deep_third_mid"},
			"at": {"FS": DOWN_WEAK}, "cb": ["third", "third"]},
		{"f": "40", "n": "Dbl 6 Adjusted", "b": "The corners have the wide men man to man. The strong safety buzzes down and the free safety is alone deep.",
			"rush": forty, "tech": {"WLB": "L50"},
			"zone": {"SLB": "match_seam_right", "MLB": "match_three_mid", "WLB": "match_cross_left", "SS": "hook_curl_right", "FS": "deep_mid_alone"},
			"at": {"SS": BUZZ_STRONG}, "cb": ["man", "man"]},
		{"f": "40", "n": "Sword", "b": "Sam comes round the tight end and the tackles twist. No lineman drops: three under, three deep.",
			"rush": {"DE2": 3, "DE1": -3}, "stunt": {"SLB": B(4), "DT2": S(1), "DT1": S(-2)},
			"zone": {"MLB": "match_three_mid", "WLB": "match_seam_left", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["man", "third"]},
		{"f": "40", "n": "Cannon", "b": "Will comes round the end away from the tight end. The free safety takes his place underneath.",
			"tech": {"DT1": "L1"},
			"rush": {"DE2": 4, "DT2": 2}, "stunt": {"DT1": S(1), "DE1": S(-2), "WLB": B(-3)},
			"zone": {"SLB": "match_seam_right", "MLB": "match_three_mid", "FS": "match_seam_left", "SS": "deep_third_mid"},
			"at": {"FS": DOWN_WEAK}, "cb": ["man", "third"]},
		{"f": "40", "n": "Sparrow", "b": "Nobody deep. Both outside linebackers come round the ends, and the ends slant inside them.",
			"rush": {"DT2": 2, "DT1": -1}, "stunt": {"DE2": S(3), "DE1": S(-2), "SLB": B(4), "WLB": B(-3)},
			"man": {"MLB": "RB"}, "over": {"SS": ["Y", 5.0, 0.4], "FS": ["H", 6.0, 0.6]}, "cb": ["off", "off"]},
		{"f": "40", "n": "Dbl 7 Adjusted", "b": "Quarters that turns into man, from the 4-3.",
			"rush": forty,
			"zone": {"SLB": "match_flat_right", "MLB": "match_three_mid", "WLB": "match_cross_left", "SS": "match_safety_right", "FS": "match_safety_left"},
			"at": {"SS": QUARTER_R, "FS": QUARTER_L}, "cb": ["man", "man"]},
		# ---- 40 Point: the end outside the tight end and Sam up on him.
		{"f": "40 Point", "n": "9 Rat", "b": "Man to man with one deep. Sam is on the tight end, and Will is loose in the short middle.",
			"rush": forty,
			"man": {"SLB": "Y", "MLB": "RB"}, "over": {"FS": ["H", 6.0, 0.6]},
			"zone": {"WLB": "hook_mid_short", "SS": "deep_mid_alone"}, "cb": ["bump", "bump"]},
		# ---- 49: both ends wide.
		{"f": "49", "n": "Cleveland", "b": "Sam and Mike both come on the tight end's side. The end away from it drops: three under, three deep.",
			"rush": {"DE2": 4}, "stunt": {"DT2": S(-1), "DT1": S(-3), "SLB": B(1), "MLB": B(2)},
			"zone": {"DE1": "match_seam_left", "WLB": "match_three_mid", "SS": "match_seam_right", "FS": "deep_third_mid"},
			"at": {"SS": DOWN_STRONG}, "cb": ["bump", "third"]},
		{"f": "49", "n": "Oakland", "b": "Mike and Will both come away from the tight end. The end on his side drops: three under, three deep.",
			"rush": {"DE1": -3}, "stunt": {"DT2": S(3), "DT1": S(1), "MLB": B(-2), "WLB": B(-1)},
			"zone": {"DE2": "match_seam_right", "SLB": "match_three_mid", "FS": "match_seam_left", "SS": "deep_third_mid"},
			"at": {"FS": DOWN_WEAK}, "cb": ["bump", "third"]},
		# ---- Flex: the nickel, with the end on the tight end and Star over the slot.
		{"f": "Flex", "n": "Strong Fire Zone", "b": "Star and Mac come from the slot's side. The end on the tight end drops, and the corners have their men.",
			"stunt": {"SLB": B(-4), "DE1": S(-1), "DT1": S(1), "DT2": S(3), "MLB": B(-2)},
			"zone": {"DE2": "match_seam_right", "WLB": "match_three_mid", "SS": "match_seam_left", "FS": "deep_third_mid"},
			"at": {"SLB": STAR_UP, "SS": OVER_SLOT, "FS": Vector2(3.0, 13.0)}, "cb": ["man", "man"]},
		{"f": "Flex", "n": "Tite Sting", "b": "The free safety comes off the tight end's side and the line slants to him. Star drops to the flat.",
			"rush": {"DE1": -3, "DE2": 3}, "stunt": {"DT1": S(-2), "DT2": S(1), "FS": B(4)},
			"tech": {"MLB": "L10", "WLB": "R50"},
			"zone": {"SLB": "match_seam_left", "MLB": "match_three_mid", "WLB": "match_seam_right", "SS": "deep_third_mid"},
			"at": {"FS": Vector2(7.0, 5.0), "SS": Vector2(-3.0, 13.0)}, "cb": ["man", "man"]},
		{"f": "Flex", "n": "6 Bump Bronco", "b": "Three deep from the nickel. Star and the free safety each match the second receiver on their side.",
			"rush": forty,
			"zone": {"MLB": "match_three_left", "WLB": "hook_right", "SLB": "match_seam_left", "FS": "match_seam_right", "SS": "deep_third_mid"},
			"at": {"FS": Vector2(8.0, 8.0)}, "cb": ["third", "third"]},
		{"f": "Flex", "n": "Zone Open", "b": "Three deep with the strong safety buzzing down to the hook. Money is out on the tight end.",
			"rush": forty, "tech": {"MLB": "R10", "WLB": "R90"},
			"zone": {"SLB": "match_seam_left", "MLB": "hook_right", "WLB": "match_seam_right", "SS": "hook_curl_left", "FS": "deep_third_mid"},
			"at": {"SS": Vector2(-6.5, 9.0)}, "cb": ["third", "third"]},
		{"f": "Flex", "n": "1 Invert", "b": "Man to man with one deep. The free safety comes down on the tight end, and Money is loose underneath.",
			"rush": forty,
			"over": {"SLB": slot, "FS": ["Y", 5.0, 0.4]}, "man": {"MLB": "RB"},
			"zone": {"WLB": "hook_mid_short", "SS": "deep_mid_alone"}, "cb": ["bump", "bump"]},
		{"f": "Flex", "n": "1 Funnel", "b": "Man to man with one deep. Money has the tight end, and the strong safety comes down to help on the back.",
			"rush": forty,
			"over": {"SLB": slot}, "man": {"WLB": "Y", "MLB": "RB"},
			"zone": {"SS": "hook_mid_short", "FS": "deep_mid_alone"}, "at": {"SS": Vector2(-5.0, 8.0)}, "cb": ["bump", "bump"]},
		{"f": "Flex", "n": "Carolina", "b": "Mac and Money both come up the middle. The end away from the tight end drops, and the corners have their men.",
			"rush": {"DE2": 4}, "stunt": {"DT1": S(-3), "DT2": S(-1), "MLB": B(2), "WLB": B(1)},
			"zone": {"DE1": "hook_left", "SLB": "match_seam_left", "FS": "match_seam_right", "SS": "deep_third_mid"},
			"at": {"FS": Vector2(8.0, 8.0)}, "cb": ["man", "man"]},
		{"f": "Flex", "n": "Strong Strike", "b": "Star is the fourth rusher, and the end on the tight end drops in his place. Three deep behind it.",
			"stunt": {"SLB": B(-4), "DE1": S(-1), "DT1": S(1), "DT2": S(3)},
			"tech": {"MLB": "L30", "WLB": "R30"},
			"zone": {"DE2": "match_seam_right", "MLB": "hook_left", "WLB": "hook_right", "SS": "match_seam_left", "FS": "deep_third_mid"},
			"at": {"SLB": STAR_UP, "SS": OVER_SLOT, "FS": Vector2(3.0, 13.0)}, "cb": ["third", "third"]},
		{"f": "Flex", "n": "7 Mod", "b": "Quarters to the slot's side, where three men match two receivers. Two deep to the tight end's side.",
			"rush": forty,
			"zone": {"SLB": "match_seam_left", "SS": "match_safety_left", "MLB": "match_three_mid", "WLB": "match_cut_right", "FS": "deep_half_right"},
			"at": {"SS": QUARTER_L}, "cb": ["quarter", "squat"]},
		{"f": "Flex", "n": "7 Switch", "b": "The corner has the split end. Star jumps the first man out and the strong safety takes the one who goes deep.",
			"rush": forty,
			"zone": {"SLB": "match_flat_left", "SS": "match_safety_left", "MLB": "match_three_mid", "WLB": "match_cut_right", "FS": "deep_half_right"},
			"at": {"SS": QUARTER_L}, "cb": ["man", "squat"]},
		{"f": "Flex", "n": "77 Mod", "b": "Quarters on both sides, matching whoever comes deep. Mac has the back.",
			"rush": forty, "man": {"MLB": "RB"},
			"zone": {"SLB": "match_seam_left", "SS": "match_safety_left", "WLB": "match_seam_right", "FS": "match_safety_right"},
			"at": {"SS": QUARTER_L, "FS": QUARTER_R}, "cb": ["man", "quarter"]},
		{"f": "Flex", "n": "Philly 2E", "b": "Mac and Money cross and come up the middle, and both ends drop. Two deep behind it.",
			"stunt": {"MLB": B(1), "WLB": B(-1), "DT1": S(-3), "DT2": S(3)},
			"zone": {"DE1": "hook_mid", "DE2": "vhook_right", "SLB": "match_cut_left", "SS": "deep_half_left", "FS": "deep_half_right"},
			"cb": ["squat", "squat"]},
		# ---- Even: the nickel with both tackles inside the guards.
		{"f": "Even", "n": "Even 2", "b": "Two deep from the nickel. The corners sit in the flats and Star carries the slot up the seam.",
			"rush": even,
			"zone": {"SLB": "match_seam_left", "MLB": "hook_mid", "WLB": "vhook_right", "SS": "deep_half_left", "FS": "deep_half_right"},
			"cb": ["squat", "squat"]},
		{"f": "Even", "n": "Show 2 Bump", "b": "Two deep that looks like a blitz: Star shows on the edge and the safeties show one deep, then they all drop.",
			"rush": even,
			"zone": {"SLB": "hook_left", "MLB": "hook_mid", "WLB": "vhook_right", "SS": "deep_half_left", "FS": "deep_half_right"},
			"at": {"SLB": STAR_UP, "SS": OVER_SLOT, "FS": Vector2(0.0, 13.0)}, "cb": ["squat", "squat"]},
		{"f": "Even", "n": "Even 5", "b": "Two deep and man to man under them on all five receivers.",
			"rush": even,
			"over": {"SLB": slot}, "man": {"MLB": "RB", "WLB": "Y"},
			"zone": {"SS": "deep_half_left", "FS": "deep_half_right"}, "cb": ["bump", "bump"]},
		{"f": "Even", "n": "Texas", "b": "Money and the free safety come off the tight end's side. The end away from it drops, and Mac runs to the flat.",
			"stunt": {"DT1": S(-3), "DT2": S(-1), "DE2": S(2), "WLB": B(4), "FS": B(3)},
			"zone": {"DE1": "hook_curl_left", "MLB": "match_seam_right", "SS": "deep_mid_alone"},
			"over": {"SLB": slot}, "at": {"FS": Vector2(6.5, 6.0), "SS": Vector2(-3.0, 13.0)}, "cb": ["man", "man"]},
		{"f": "Even", "n": "Mocca A", "b": "Nobody deep. Star comes off the edge and the free safety up the middle; Mac comes too if the back blocks.",
			"rush": {"DE1": -3, "DT1": -2, "DT2": 2, "DE2": 4}, "stunt": {"SLB": B(-4), "FS": B(1), "MLB": G("RB", -1)},
			"man": {"WLB": "Y"}, "over": {"SS": ["H", 7.0, 0.5]},
			"at": {"SLB": STAR_UP, "FS": Vector2(1.5, 6.5)}, "cb": ["off", "off"]},
		{"f": "Even", "n": "Mac Tom 0", "b": "Mac blitzes and the tackles cross. Man to man, with the strong safety on the back and one deep.",
			"rush": {"DE1": -3, "DE2": 4}, "stunt": {"DT2": P(-1), "DT1": L(1, "DT2"), "MLB": B(-2)},
			"man": {"WLB": "Y", "SS": "RB"}, "over": {"SLB": slot},
			"zone": {"FS": "deep_mid_alone"}, "at": {"SS": Vector2(-4.0, 8.0), "FS": Vector2(2.0, 13.0)}, "cb": ["bump", "bump"]},
		{"f": "Even", "n": "Dbl Dog 0-Peel", "b": "Star comes off the edge and the tackles cross. Mac has the back, and comes too if the back blocks.",
			"rush": {"DE2": 4}, "stunt": {"SLB": B(-4), "DE1": S(-2), "DT2": P(-1), "DT1": L(1, "DT2"), "MLB": G("RB", -3)},
			"man": {"WLB": "Y"}, "over": {"SS": ["H", 7.0, 0.5]},
			"zone": {"FS": "deep_mid_alone"}, "at": {"SLB": STAR_UP, "FS": Vector2(2.0, 13.0)}, "cb": ["bump", "bump"]},
		{"f": "Even", "n": "Money 0-Change", "b": "Money and the free safety come at the tight end, and the end there drops off to cover him.",
			"rush": {"DE1": -3}, "stunt": {"DT1": P(1), "DT2": L(-1, "DT1"), "WLB": B(4), "FS": B(2)},
			"man": {"DE2": "Y", "MLB": "RB"}, "over": {"SLB": slot},
			"zone": {"SS": "deep_mid_alone"}, "at": {"FS": Vector2(4.5, 6.5), "SS": Vector2(-3.0, 13.0)}, "cb": ["bump", "bump"]},
		{"f": "Even", "n": "Saratoga", "b": "Mac and the strong safety come from the slot's side. The end on the tight end drops off to cover him.",
			"stunt": {"DE1": S(-2), "DT1": S(1), "DT2": S(3), "MLB": B(-4), "SS": B(-3)},
			"man": {"DE2": "Y"}, "over": {"SLB": slot},
			"zone": {"WLB": "match_three_mid", "FS": "deep_mid_alone"},
			"at": {"SS": Vector2(-6.0, 6.0), "FS": Vector2(3.0, 13.0)}, "cb": ["man", "third"]},
		{"f": "Even", "n": "Lion Sarasota", "b": "Mac and Money stand in the middle gaps: Money comes and Mac drops out. Star comes off the edge.",
			"tech": {"MLB": ["L10", 2.0], "WLB": ["R10", 2.0]},
			"rush": {"DE1": -3}, "stunt": {"SLB": B(-4), "DT1": S(1), "WLB": B(2), "DT2": S(3)},
			"zone": {"MLB": "match_three_mid", "DE2": "match_seam_right", "SS": "match_seam_left", "FS": "deep_third_mid"},
			"at": {"SLB": STAR_UP, "SS": OVER_SLOT, "FS": Vector2(3.0, 13.0)}, "cb": ["third", "third"]},
		{"f": "Even", "n": "Mac Billy 5 Peel", "b": "Two deep and man under, and the tackles cross. Mac has the back, and comes up the middle if the back blocks.",
			"rush": {"DE1": -3, "DE2": 4}, "stunt": {"DT2": P(-1), "DT1": L(1, "DT2"), "MLB": G("RB", -2)},
			"man": {"WLB": "Y"}, "over": {"SLB": slot},
			"zone": {"SS": "deep_half_left", "FS": "deep_half_right"}, "cb": ["bump", "bump"]},
		{"f": "Even", "n": "Boa", "b": "Nobody deep. Both safeties come through the middle, and Mac comes too if the back blocks.",
			"rush": even, "stunt": {"SS": B(-2), "FS": B(2), "MLB": G("RB", 3)},
			"man": {"WLB": "Y"}, "over": {"SLB": slot},
			"at": {"SS": Vector2(-4.5, 6.5), "FS": Vector2(4.5, 6.5)}, "cb": ["off", "off"]},
		{"f": "Even", "n": "5 Corner Change", "b": "The flanker's corner blitzes and the free safety takes his man. The end on the tight end drops to cover him.",
			"rush": {"DE1": -3}, "stunt": {"CB2": B(4), "WLB": B(2), "DT1": P(1), "DT2": L(-1, "DT1")},
			"man": {"DE2": "Y", "MLB": "RB"}, "over": {"SLB": slot, "FS": ["Z", 7.0, 0.5]},
			"zone": {"SS": "deep_half_left"}, "at": {"CB2": Vector2(8.5, 2.5)}, "cb": ["bump", ""]},
		{"f": "Even", "n": "75 Cut", "b": "Two deep to the slot's side with the corner jumping the flat. Man on the flanker, with help inside him.",
			"rush": even,
			"zone": {"SLB": "match_cut_left", "SS": "deep_half_left", "MLB": "match_three_mid", "WLB": "match_flat_right", "FS": "match_safety_right"},
			"at": {"FS": QUARTER_R}, "cb": ["trap", "man"]},
		{"f": "Even", "n": "55 Lock", "b": "Man to man, with two men on the slot receiver and two on the flanker. Nobody else has help.",
			"rush": even,
			"man": {"MLB": "RB", "WLB": "Y"}, "over": {"SLB": ["H", 4.0, 0.5], "SS": ["H", 9.0, 2.0]},
			"zone": {"FS": "bracket_right"}, "cb": ["man", "man"]},
		# ---- Okie: the nickel with the end on the tight end standing up.
		{"f": "Okie", "n": "Rac Tom-0", "b": "Mac comes round the end and the tackles cross. Man to man with one deep.",
			"rush": {"DE2": 4}, "stunt": {"DE1": S(-2), "DT1": P(1), "DT2": L(-1, "DT1"), "MLB": B(-3)},
			"man": {"WLB": "RB"}, "over": {"SLB": slot, "FS": ["Y", 6.0, 0.5]},
			"zone": {"SS": "deep_mid_alone"}, "at": {"SS": Vector2(-3.0, 13.0)}, "cb": ["bump", "bump"]},
		# ---- Dime: six backs and one linebacker.
		{"f": "Dime", "n": "Triple 1 Clue", "b": "Man to man with one deep. The free safety comes down to help Mac with the back.",
			"rush": {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 3},
			"over": {"SLB": ["Y", 5.0, 0.5], "WLB": slot}, "man": {"MLB": "RB"},
			"zone": {"FS": "hook_mid_short", "SS": "deep_mid_alone"}, "at": {"FS": Vector2(-4.0, 9.0)}, "cb": ["bump", "bump"]},
		{"f": "Dime", "n": "1 Cross", "b": "Man to man with one deep. The free safety sits at the sticks and takes the first man to cross.",
			"rush": {"DE1": -3, "DT1": -1, "DT2": 2, "DE2": 3},
			"over": {"SLB": ["Y", 5.0, 0.5], "WLB": slot}, "man": {"MLB": "RB"},
			"zone": {"FS": "match_cross_left", "SS": "deep_mid_alone"}, "at": {"FS": Vector2(-3.0, 9.0)}, "cb": ["bump", "bump"]},
		{"f": "Dime", "n": "Money Tom-0", "b": "Money comes off the slot and the tackles cross. The free safety takes the man Money left.",
			"rush": {"DE2": 3}, "stunt": {"WLB": B(-3), "DE1": S(-2), "DT1": P(1), "DT2": L(-1, "DT1")},
			"man": {"MLB": "RB"}, "over": {"SLB": ["Y", 5.0, 0.5], "FS": ["H", 7.0, 0.5]},
			"zone": {"SS": "deep_mid_alone"}, "at": {"WLB": Vector2(-6.0, 3.0)}, "cb": ["bump", "bump"]},
		# ---- Dime Odd: three down, with Mac and Buck behind them.
		{"f": "Dime Odd", "n": "33 Zone", "b": "Only three rush. Three deep, three in the hooks, and both corners up in the flats.",
			"rush": {"DE1": -3, "DT1": 1, "DT2": 3},
			"zone": {"SLB": "hook_curl_left", "MLB": "hook_mid", "DE2": "hook_curl_right", "SS": "deep_third_left", "WLB": "deep_third_mid", "FS": "deep_third_right"},
			"at": {"WLB": Vector2(0.0, 14.0), "SS": Vector2(-10.0, 13.0), "FS": Vector2(10.0, 13.0)}, "cb": ["flat", "flat"]},
		{"f": "Dime Odd", "n": "Double C-0", "b": "Mac and Buck both come outside the tackles. Man to man, the strong safety on the back, one deep.",
			"tech": {"MLB": "L40", "DE2": "R40"},
			"rush": {"DT1": 1}, "stunt": {"DE1": S(-2), "DT2": S(2), "MLB": B(-3), "DE2": B(3)},
			"over": {"SLB": slot, "WLB": ["Y", 5.0, 0.5]}, "man": {"SS": "RB"},
			"zone": {"FS": "deep_mid_alone"}, "at": {"SS": Vector2(-3.0, 8.0), "FS": Vector2(2.0, 13.0)}, "cb": ["man", "man"]},
		{"f": "Dime Odd", "n": "Coin Dakota 2 Trap", "b": "Star and Money come off both edges. The nose spies, the corners jump the flats, and it is two deep.",
			"tech": {"MLB": ["L10", 2.0], "DE2": ["R10", 2.0]},
			"rush": {"DE1": -2, "DT2": 2}, "stunt": {"SLB": B(-3), "WLB": B(3)},
			"zone": {"DT1": "hook_mid_short", "MLB": "hook_curl_left", "DE2": "hook_curl_right", "SS": "deep_half_left", "FS": "deep_half_right"},
			"at": {"SLB": Vector2(-6.0, 3.0), "WLB": Vector2(6.0, 3.0)}, "cb": ["trap", "trap"]},
		# ---- Nickel Base: the Base with Star on for Sam.
		{"f": "Nickel Base", "n": "Star Fire 3", "b": "Star is the fourth rusher, off the slot. Jack drops, the strong safety takes Star's place, and it is three deep.",
			"rush": {"DE1": -3, "DT1": 1, "DT2": 3}, "stunt": {"SLB": B(-4)},
			"zone": {"DE2": "match_seam_right", "SS": "match_seam_left", "MLB": "hook_left", "WLB": "hook_right", "FS": "deep_third_mid"},
			"at": {"SLB": STAR_UP, "SS": OVER_SLOT, "FS": Vector2(3.0, 13.0)}, "cb": ["third", "third"]},
		# ---- Hippo: four linemen and four linebackers, for two tight ends.
		{"f": "Hippo", "n": "60 Tuff", "b": "Eight in the box against two tight ends. Man on the flanker, and a safety over the tight end if he goes deep.",
			"rush": {"DE1": -3, "DT1": -1, "DT2": 1, "DE2": 3},
			"zone": {"SLB": "match_flat_right", "WLB": "match_flat_left", "MLB": "hook_curl_right", "SS": "vhook_left", "FS": "match_safety_right", "CB1": "deep_half_left"},
			"cb": ["", "man"]},
		{"f": "Hippo Diamond", "n": "Diamond 9", "b": "Short yardage. Seven on the line with a man on each tight end, five rushing, and one safety behind it.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": 1, "DE1": -2, "WLB": -4},
			"man": {"SLB": "Y", "MLB": "RB"}, "over": {"CB1": ["X", 1.8, 0.3], "SS": ["H", 4.5, 0.5]},
			"zone": {"FS": "deep_mid_alone"}, "cb": ["", "bump"]},
		{"f": "Hippo Diamond", "n": "Diamond Stick", "b": "Short yardage. The same with the safety down in the box too: nobody is deep.",
			"tech": {"MLB": "R10"},
			"rush": {"DE2": 4, "DT2": 2, "DT1": 1, "DE1": -2, "WLB": -4},
			"man": {"SLB": "Y", "MLB": "RB"}, "over": {"CB1": ["X", 1.8, 0.3], "SS": ["H", 4.5, 0.5]},
			"zone": {"FS": "hook_mid_short"}, "at": {"FS": Vector2(3.6, 4.5)}, "cb": ["", "bump"]},
		# ---- Elephant: five linemen and four linebackers, on the goal line.
		{"f": "Elephant", "n": "Diamond Stick", "b": "Goal line. Five linemen rush, a linebacker is on each tight end, and nobody is deep.",
			"rush": {"DE2": 4, "DT2": 2, "FS": 1, "DT1": -2, "DE1": -4},
			"man": {"SLB": "Y", "MLB": "RB"}, "over": {"WLB": ["X", 1.8, 0.3], "CB1": ["H", 4.5, 0.5]},
			"zone": {"SS": "hook_mid_short"}, "cb": ["", "bump"]},
		{"f": "Elephant", "n": "Pinch Strong", "b": "Goal line. Sam comes inside the tight end with the five linemen, and Buck has the tight end.",
			"rush": {"DE2": 4, "SLB": 3, "DT2": 2, "FS": 1, "DT1": -2, "DE1": -4},
			"man": {"SS": "Y", "MLB": "RB"}, "over": {"WLB": ["X", 1.8, 0.3], "CB1": ["H", 4.5, 0.5]},
			"cb": ["", "bump"]},
	]
	return out
