class_name WisconsinPlaybook
extends RefCounted
## The 1998 Wisconsin defense, as the coaches' book of that year has it. The
## book has defense only, so there are no plays for an offense in here.
##
## The book names the front first and then the coverage, often with a word for
## the blitz between them: "Tight Boss C-0" is the Tight Eagle front, the blitz
## Boss and man coverage with nobody free. "Check" is the call it turns into
## against one formation; the formation is in the blurb.
##
## Every call is a row in `_rows`: the front, what the book calls it, the page
## of the file it is on, and each man's job against a tight end on the right.
## A drawing with the tight end on the left is turned round here.
##
## The book's men and the places they have here:
##   Tight Eagle, Bear   End is DE1, Nose DT1, Tackle DT2 and Rush DE2. The Drop End is WLB,
##                  Mike MLB, Eagle SLB, and the Boundary and Strong Corners CB1 and CB2
##   Split Eagle    End, Tackle, Nose and Rush from left to right. The Drop End is on the
##                  tight end, in SLB's place, and Eagle is WLB
##   Cobra          five linemen: the nose is in SS's place. Mike is WLB, Eagle MLB, the
##                  Drop End SLB, and the weak corner, up in the flat, is CB1
##   Goal Line      five linemen and four linebackers: the nose is in FS's place and Eagle
##                  in SS's. The two Drops are WLB and SLB. The free safety plays as a
##                  linebacker in CB1's place, and CB2 is the one corner
##   Badger 33      End is DE1 and the strong safety is at the other edge, in CB1's place.
##                  The two Drops, on the tight ends, are WLB and SLB. Mike and Eagle are
##                  SS and MLB, and CB2 is the one corner
## Against two receivers on one side the corners trade places, as in the book.
##
## What the book's words are here:
##   D-crash        a linebacker or safety comes off the edge
##   pinch, bullet, gap     a lineman goes to the gap inside him;  rock: to the one outside
##   sky, cloud, F/W        the flat: a safety or the Drop End has it, or the corner
##   C/F, H/C, B/C  curl to flat, and hook to curl
##   robber, buster a match cut: the free safety takes #2 if he goes deep or in
##   read 1/4       a match quarter, and a match safety inside it
##   combo          a match flat under a match safety: one has #2 short and out, the other
##                  #2 deep or across
##   2-way, rat     two linebackers on one back: here one has him, and the other is free
##                  in the short middle
##   banjo          two men on two receivers, whoever comes their way: here each has one

const NAME := "1998 Wisconsin"
const PREFIX := "wisconsin."
## The men each front is played with ("" = the usual eleven).
const GROUPS := {
	"Wis Tight Eagle": "", "Wis Split Eagle": "", "Wis Bear": "",
	"Wis Cobra": "5-3-3", "Wis Goal Line": "5-4-2", "Wis Badger 33": "4-4-3",
}
const FRONT := "Wis "


## Every call, front by front, in the order the book's fronts come.
static func calls() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = []
	for row: Dictionary in _rows():
		out.append(_build(row))
	return out


# ------------------------------------------------------------------ building a call

## The id a call has for good: "wisconsin.bear.c_1_rat".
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
##   third    a deep outside third, from eight yards off
##   quarter  a match quarter ("read 1/4"), from seven yards off
##   half     a deep half ("invert 1/2");  deep: the same from ten yards off
##   cloud    the flat, from five yards off;  press: the same from up close
##   off      man to man from eight yards off;  bump: man to man up close
## "" leaves him to the row.
static func _corner(p: DefPlayData, role: String, how: String) -> void:
	if how == "":
		return
	var side := "left" if role == "CB1" else "right"
	var wide := "X" if role == "CB1" else "Z"
	var man := {"bump": [2.0, 0.6], "off": [8.0, 0.6]}
	if man.has(how):
		DefensePlaybook._over(p, role, wide, man[how][0], man[how][1])
		return
	var zone := {
		"third": ["deep_third_", 8.0], "quarter": ["match_quarter_", 7.0],
		"half": ["deep_half_", 7.0], "deep": ["deep_half_", 10.0],
		"cloud": ["flat_", 5.0], "press": ["flat_", 2.0],
	}
	p.assign[role] = DefAssign.build(zone[how][0] + side)
	p.align[role] = {"over": wide, "depth": zone[how][1], "shade": 0.5}


static func S(gap: int) -> Dictionary:
	return {"job": "slant", "gap": gap}


## He comes round behind this man.
static func L(gap: int, behind: String) -> Dictionary:
	return {"job": "loop", "gap": gap, "delay": 0.3, "behind": behind, "path": "loop"}


# ------------------------------------------------------------------ the calls

## What the front four do in the two Eagle fronts when nothing else is called,
## and the five linemen of Cobra.
const TIGHT := {"DE2": 3, "DT2": 2, "DT1": -1, "DE1": -3}
const SPLIT := {"DE2": 3, "DT2": 1, "DT1": -2, "DE1": -3}
const BEAR := {"DE2": 4, "DT2": 2, "DT1": -1, "DE1": -2}
## The coverages that go with more than one movement of the line.
const COBRA_ZONE := {"SLB": "curl_flat_right", "MLB": "hook_curl_right", "WLB": "hook_curl_left", "CB1": "flat_left", "FS": "deep_half_left"}
const BEAR_1 := {"SS": "RB", "MLB": "H", "SLB": "Y"}
const BEAR_3 := {"SS": "curl_flat_right", "SLB": "hook_curl_right", "MLB": "hook_curl_left", "WLB": "curl_flat_left", "FS": "deep_third_mid"}
const GOAL_ZONE := {"SLB": "flat_right", "WLB": "flat_left", "SS": "hook_curl_right", "CB1": "hook_curl_left", "MLB": "hook_mid_short"}
## The two Drops, just outside the ends.
const GOAL_EDGES := {"WLB": Vector2(-6.1, 1.4), "SLB": Vector2(6.1, 1.4)}
const GOAL_MAN := {"SS": "match_flat_right", "CB1": "match_flat_left"}


## `page` is the page of the file the call is drawn on.
static func _rows() -> Array[Dictionary]:
	return [
		# ---------------------------------------------------------------- Tight Eagle
		{"f": "Tight Eagle", "n": "Thunder 6 Cloud", "page": 129, "b": "The strong safety crashes off the tight end while Rush and the Tackle pinch inside: five rush. The strong corner has the flat, with the free safety deep behind him.",
			"rush": {"SS": 4, "DE2": 2, "DT2": 1, "DT1": -1, "DE1": -3}, "tech": {"SLB": "R40"},
			"zone": {"WLB": "flat_left", "MLB": "hook_curl_left", "SLB": "hook_curl_right", "FS": "deep_half_right"}, "at": {"SS": Vector2(6.2, 2.5)}, "cb": ["half", "cloud"]},
		{"f": "Tight Eagle", "n": "Tiger Double Shoot C-0", "page": 131, "b": "Mike and Eagle both shoot through behind a pinching tackle: six rush. Man to man with nobody free.",
			"rush": {"MLB": -2, "SLB": 2, "DE2": 3, "DT2": 1, "DT1": -1, "DE1": -3},
			"man": {"SS": "RB", "FS": "Y", "WLB": "H"}, "cb": ["off", "off"]},
		{"f": "Tight Eagle", "n": "Boss C-0", "page": 132, "b": "The strong safety and the Drop End crash from both edges while the line pinches: six rush. Man to man with nobody free.",
			"rush": {"SS": 4, "WLB": -3, "DE2": 2, "DT2": 1, "DT1": -1, "DE1": -2},
			"man": {"SLB": "RB", "MLB": "H", "FS": "Y"}, "tech": {"SLB": "R30", "MLB": "L30"}, "at": {"SS": Vector2(6.2, 2.5), "WLB": Vector2(-5.2, 2.5)}, "cb": ["off", "off"]},
		{"f": "Tight Eagle", "n": "Cover 3", "page": 195, "b": "Three deep and four under. The strong safety and the Drop End have the curls and flats.",
			"rush": TIGHT, "zone": {"SS": "curl_flat_right", "WLB": "curl_flat_left", "MLB": "hook_curl_left", "SLB": "hook_curl_right", "FS": "deep_third_mid"},
			"at": {"FS": Vector2(1.5, 12.0)}, "cb": ["third", "third"]},
		{"f": "Tight Eagle", "n": "Cover 6", "page": 201, "b": "The corners split the deep field and the free safety robs: he reads the tight end and takes him if he goes deep or in.",
			"rush": TIGHT, "zone": {"SS": "flat_right", "WLB": "flat_left", "MLB": "hook_curl_left", "SLB": "hook_curl_right", "FS": "match_cut_right"},
			"at": {"FS": Vector2(3.0, 10.0)}, "cb": ["half", "half"]},
		{"f": "Tight Eagle", "n": "Cover 6 Cloud", "page": 203, "b": "The strong corner has the flat and the free safety the deep half behind him. The strong safety goes with the tight end if he runs deep.",
			"rush": TIGHT, "zone": {"SS": "match_cut_right", "WLB": "flat_left", "MLB": "hook_curl_left", "SLB": "hook_right", "FS": "deep_half_right"},
			"at": {"FS": Vector2(7.0, 10.0)}, "cb": ["half", "cloud"]},
		{"f": "Tight Eagle", "n": "Cover 6 Sink", "page": 205, "b": "For three receivers bunched on the strong side. The strong corner and the free safety each sink to a deep quarter, and the other corner has his half.",
			"rush": TIGHT, "zone": {"SS": "curl_flat_right", "WLB": "flat_left", "MLB": "hook_curl_left", "SLB": "hook_curl_right", "FS": "match_safety_right"},
			"at": {"FS": Vector2(7.0, 10.0), "SS": Vector2(9.0, 4.0)}, "cb": ["half", "quarter"]},
		{"f": "Tight Eagle", "n": "Cover 6 Buzz", "page": 206, "b": "Man on the weak side: the corner is on the split end with the Drop End under him, and Mike has the back. Zone on the strong side, with the free safety robbing.",
			"rush": TIGHT, "zone": {"SS": "flat_right", "WLB": "curl_flat_left", "SLB": "hook_curl_right", "FS": "match_cut_right"},
			"man": {"MLB": "H"}, "at": {"FS": Vector2(3.0, 10.0)}, "cb": ["off", "half"]},
		{"f": "Tight Eagle", "n": "C-4", "page": 183, "b": "For twins away from the tight end. The corner and the free safety read deep quarters over the twins, the Drop End is under them, and the other corner has his half.",
			"rush": TIGHT, "zone": {"SS": "flat_right", "WLB": "curl_flat_left", "MLB": "hook_curl_left", "SLB": "hook_curl_right", "FS": "match_safety_left"},
			"at": {"FS": Vector2(-7.0, 11.0), "WLB": Vector2(-8.5, 4.0)}, "cb": ["quarter", "half"]},
		{"f": "Tight Eagle", "n": "Cover 1 Special", "page": 208, "b": "The two safeties share the tight end: the strong safety has him in the flat and the free safety deep or across. The Drop End is under the split end. Man on the rest.",
			"rush": TIGHT, "zone": {"SS": "match_flat_right", "WLB": "curl_flat_left", "FS": "match_safety_right"},
			"man": {"MLB": "H", "SLB": "RB"}, "at": {"FS": Vector2(3.5, 10.0)}, "cb": ["off", "off"]},
		{"f": "Tight Eagle", "n": "1-Combo", "page": 209, "b": "For twins away from the tight end, with two backs. The strong safety has the flanker in the slot with the free safety over him, and the corner on the tight end's side is free.",
			"rush": TIGHT, "zone": {"CB2": "deep_third_right", "FS": "match_safety_left"},
			"man": {"WLB": "Y", "SLB": "RB", "MLB": "H"}, "over": {"SS": ["Z", 4.0, 0.5]},
			"at": {"WLB": Vector2(6.5, 4.0), "CB2": Vector2(10.5, 6.0), "FS": Vector2(-8.0, 10.0), "SS": Vector2(-9.5, 4.0)}, "cb": ["off", ""]},
		{"f": "Tight Eagle", "n": "Cover 1", "page": 210, "b": "Man to man with the free safety in the deep middle and Eagle free in the short middle. The corners press from the outside.",
			"rush": TIGHT, "zone": {"SLB": "hook_mid_short", "FS": "deep_mid_alone"},
			"man": {"SS": "Y", "MLB": "RB"}, "over": {"WLB": ["H", 4.0, 0.5]}, "at": {"FS": Vector2(0.0, 12.0)}, "cb": ["bump", "bump"]},
		{"f": "Tight Eagle", "n": "Zone", "page": 213, "b": "For inside the ten. Seven men share the short zones in front of the goal line, with the corners pressed up in the flats. Nobody is deep.",
			"rush": TIGHT, "zone": {"SS": "curl_flat_right", "WLB": "curl_flat_left", "MLB": "match_cut_left", "SLB": "match_three_right", "FS": "match_cut_right"},
			"at": {"FS": Vector2(3.0, 8.0)}, "cb": ["press", "press"]},
		# ---------------------------------------------------------------- Split Eagle
		{"f": "Split Eagle", "n": "Falcon Blitz", "page": 219, "b": "The Drop End comes off the tight end's outside: five rush. Man to man with the strong safety in the deep middle.",
			"rush": {"SLB": 4, "DE2": 3, "DT2": 1, "DT1": -2, "DE1": -3},
			"zone": {"SS": "deep_mid_alone"}, "man": {"MLB": "RB", "WLB": "H", "FS": "Y"}, "at": {"SS": Vector2(-2.0, 11.0)}, "cb": ["off", "off"]},
		{"f": "Split Eagle", "n": "C-5", "page": 135, "b": "The weak corner has the flat and the strong safety the deep half behind him. The strong corner has the other half and the free safety robs the tight end's route.",
			"rush": SPLIT, "zone": {"SS": "deep_half_left", "SLB": "flat_right", "WLB": "hook_curl_left", "MLB": "hook_curl_right", "FS": "match_cut_right"},
			"cb": ["cloud", "half"]},
		{"f": "Split Eagle", "n": "Check C-3", "page": 135, "b": "For twins away from the tight end. Three deep, with the strong safety over the slot and the Drop End in the other flat.",
			"rush": SPLIT, "zone": {"SS": "flat_left", "SLB": "flat_right", "WLB": "hook_curl_left", "MLB": "hook_curl_right", "FS": "deep_third_mid"},
			"at": {"SS": Vector2(-9.0, 5.0), "FS": Vector2(-1.0, 12.0)}, "cb": ["third", "third"]},
		{"f": "Split Eagle", "n": "Check Thunder Cloud", "page": 137, "b": "For a wing outside the tight end. The Drop End crashes off the edge: five rush. Both corners have the flats with the two safeties deep.",
			"rush": {"SLB": 4, "DE2": 3, "DT2": 1, "DT1": -2, "DE1": -3},
			"zone": {"SS": "deep_half_left", "FS": "deep_half_right", "WLB": "hook_curl_left", "MLB": "hook_curl_right"}, "cb": ["cloud", "cloud"]},
		{"f": "Split Eagle", "n": "Check C-1", "page": 137, "b": "For one back. Man to man with the free safety deep: the strong safety has the slot and the Drop End the tight end. Mike has the back and Eagle is free in the short middle.",
			"rush": SPLIT, "zone": {"WLB": "hook_mid_short", "FS": "deep_mid_alone"},
			"man": {"SLB": "Y", "MLB": "RB"}, "over": {"SS": ["H", 5.0, 0.5]}, "at": {"FS": Vector2(0.0, 12.0)}, "cb": ["off", "off"]},
		{"f": "Split Eagle", "n": "Check C-5 Dallas", "page": 141, "b": "For one back and twins away from the tight end. Deep quarters over the twins with Eagle under them. The free safety robs on the tight end's side, in front of a deep half.",
			"rush": SPLIT, "zone": {"SS": "match_safety_left", "SLB": "flat_right", "WLB": "curl_flat_left", "MLB": "hook_mid", "FS": "match_cut_right"},
			"at": {"WLB": Vector2(-7.0, 4.5), "MLB": Vector2(0.7, 4.5), "SS": Vector2(-8.0, 11.0)}, "cb": ["quarter", "half"]},
		# ---------------------------------------------------------------- Bear
		{"f": "Bear", "n": "C-3", "page": 155, "b": "Three deep and four under behind the four linemen. The Drop End falls back to the weak flat and the strong safety has the other.",
			"rush": BEAR, "zone": BEAR_3, "cb": ["third", "third"]},
		{"f": "Bear", "n": "C-1", "page": 160, "b": "Man to man with the free safety in the deep middle. Five rush: the Drop End and Rush keep the passer in from the two edges.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": -1, "DE1": -2, "WLB": -3}, "zone": {"FS": "deep_mid_alone"}, "man": BEAR_1, "cb": ["off", "off"]},
		{"f": "Bear", "n": "C-1 Robber", "page": 159, "b": "Man to man with no help deep. The free safety sits in the middle and robs the digs, curls and crossers. Five rush.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": -1, "DE1": -2, "WLB": -3}, "zone": {"FS": "hook_mid"}, "man": BEAR_1, "cb": ["off", "off"]},
		{"f": "Bear", "n": "C-1 Rat", "page": 165, "b": "Man to man with the free safety deep. The Drop End leaves the rush for the weak back, so Mike is free in the short middle. Four rush.",
			"rush": BEAR, "zone": {"MLB": "hook_mid_short", "FS": "deep_mid_alone"}, "man": {"SS": "RB", "SLB": "Y", "WLB": "H"}, "cb": ["off", "off"]},
		{"f": "Bear", "n": "C-1 Combo", "page": 161, "b": "For twins away from the tight end, with two backs. The strong safety has the flanker in the slot with the free safety over him, and the corner comes in to cover a back. Five rush.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": -1, "DE1": -2, "WLB": -3}, "zone": {"FS": "match_safety_left"},
			"man": {"CB2": "RB", "MLB": "H", "SLB": "Y"}, "over": {"SS": ["Z", 4.0, 0.5]}, "tech": {"MLB": "L20"},
			"at": {"CB2": Vector2(2.8, 4.5), "FS": Vector2(-7.0, 11.0), "SS": Vector2(-9.5, 4.0)}, "cb": ["off", ""]},
		{"f": "Bear", "n": "Plug 0-A", "page": 158, "b": "For an empty backfield. Mike plugs the weak A gap, six rush, and the five behind them each have a receiver with nobody free.",
			"rush": {"DE2": 4, "DT2": 2, "DT1": 1, "DE1": -2, "WLB": -3, "MLB": -1}, "man": {"SLB": "Y", "SS": "RB"}, "over": {"FS": ["H", 7.0, 0.5]}, "cb": ["off", "off"]},
		{"f": "Bear", "n": "Tex C-1", "page": 144, "b": "The End slants to the weak A gap and the Nose loops behind him. Five rush, man to man, with the free safety in the deep middle.",
			"rush": {"DE2": 4, "DT2": 2, "WLB": -3}, "stunt": {"DE1": S(-1), "DT1": L(-2, "DE1")}, "zone": {"FS": "deep_mid_alone"}, "man": BEAR_1, "cb": ["off", "off"]},
		{"f": "Bear", "n": "Tex C-3", "page": 144, "b": "The End slants to the weak A gap and the Nose loops behind him. Four rush, with three deep and four under.",
			"rush": {"DE2": 4, "DT2": 2}, "stunt": {"DE1": S(-1), "DT1": L(-2, "DE1")}, "zone": BEAR_3, "cb": ["third", "third"]},
		{"f": "Bear", "n": "Ted C-1", "page": 144, "b": "The Tackle slants to the strong A gap and the Nose loops behind him. Five rush, man to man, with the free safety in the deep middle.",
			"rush": {"DE2": 4, "DE1": -2, "WLB": -3}, "stunt": {"DT2": S(1), "DT1": L(2, "DT2")}, "zone": {"FS": "deep_mid_alone"}, "man": BEAR_1, "cb": ["off", "off"]},
		{"f": "Bear", "n": "Ted C-3", "page": 144, "b": "The Tackle slants to the strong A gap and the Nose loops behind him. Four rush, with three deep and four under.",
			"rush": {"DE2": 4, "DE1": -2}, "stunt": {"DT2": S(1), "DT1": L(2, "DT2")}, "zone": BEAR_3, "cb": ["third", "third"]},
		{"f": "Bear", "n": "Ram C-1", "page": 144, "b": "The End and the Drop End both slant inside, and the Nose loops all the way round them to the edge. Five rush, man to man, with the free safety in the deep middle.",
			"rush": {"DE2": 4, "DT2": 2}, "stunt": {"DE1": S(-1), "WLB": S(-2), "DT1": L(-3, "WLB")}, "tech": {"DT1": "L1"}, "zone": {"FS": "deep_mid_alone"}, "man": BEAR_1, "cb": ["off", "off"]},
		# ---------------------------------------------------------------- Cobra
		{"f": "Cobra", "n": "Cobra", "page": 171, "b": "Five linemen each keep a gap and rush. The weak corner and the Drop End have the flats, with two men deep.",
			"rush": {"DE2": 3, "DT2": 2, "SS": -1, "DT1": -2, "DE1": -3}, "zone": COBRA_ZONE, "cb": ["", "deep"]},
		{"f": "Cobra", "n": "Cas", "page": 172, "b": "The tackles and the ends all rock one gap to the outside. Five rush, with two deep.",
			"rush": {"SS": -1}, "stunt": {"DE2": S(4), "DT2": S(3), "DT1": S(-3), "DE1": S(-4)}, "zone": COBRA_ZONE, "cb": ["", "deep"]},
		{"f": "Cobra", "n": "Out", "page": 172, "b": "The two ends rock to the outside to keep the play in. Five rush, with two deep.",
			"rush": {"DT2": 2, "SS": -1, "DT1": -2}, "stunt": {"DE2": S(4), "DE1": S(-4)}, "zone": COBRA_ZONE, "cb": ["", "deep"]},
		# ---------------------------------------------------------------- Goal Line
		{"f": "Goal Line", "n": "Goal-Line Fire", "page": 174, "b": "Five linemen and both Drops come: seven rush. Eagle and the free safety each jump the first man out on their side, Mike has the back and the corner the flanker.",
			"rush": {"SLB": 4, "DE2": 3, "DT2": 2, "FS": -1, "DT1": -2, "DE1": -3, "WLB": -4}, "zone": GOAL_MAN, "man": {"MLB": "RB"}, "at": GOAL_EDGES, "cb": ["", "bump"]},
		{"f": "Goal Line", "n": "Hold Fire Man", "page": 175, "b": "The ends hold up and cover the tight ends while the Drops crash round them. Five rush, and the rest is man to man as in Fire.",
			"rush": {"SLB": 4, "DT2": 2, "FS": -1, "DT1": -2, "WLB": -4}, "zone": GOAL_MAN, "man": {"DE2": "Y", "DE1": "X", "MLB": "RB"}, "at": GOAL_EDGES, "cb": ["", "bump"]},
		{"f": "Goal Line", "n": "Caz Zone", "page": 175, "b": "The tackles and ends rock outside and the Drops fall off to the flats. Five rush, with five in short zones and the corner on the flanker.",
			"rush": {"FS": -1}, "stunt": {"DE2": S(4), "DT2": S(3), "DT1": S(-3), "DE1": S(-4)}, "zone": GOAL_ZONE, "at": GOAL_EDGES, "cb": ["", "bump"]},
		{"f": "Goal Line", "n": "Orange Zone", "page": 176, "b": "The ends rock outside, the inside three stay in their gaps and the Drops fall off to the flats. Five rush, with the corner on the flanker.",
			"rush": {"DT2": 2, "FS": -1, "DT1": -2}, "stunt": {"DE2": S(4), "DE1": S(-4)}, "zone": GOAL_ZONE, "at": GOAL_EDGES, "cb": ["", "bump"]},
		# ---------------------------------------------------------------- Badger 33
		{"f": "Badger 33", "n": "Badger 33", "page": 177, "b": "For two tight ends near the goal. Three linemen inside and a rusher on each edge. Man to man with the free safety over the ball.",
			"rush": {"CB1": 4, "DE2": 2, "DT2": -1, "DT1": -2, "DE1": -4}, "zone": {"FS": "deep_mid_hole"},
			"man": {"SLB": "Y", "SS": "RB", "MLB": "H"}, "over": {"WLB": ["X", 1.8, 0.3]}, "cb": ["", "off"]},
	]
