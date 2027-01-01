class_name DefAssign
extends RefCounted
## The jobs a defender can be given in the play designer: rush the passer,
## cover one receiver man to man, drop to a named zone, or play a zone and
## match a receiver out of it.

const RUSH := "rush"
const MAN_PREFIX := "man_"
const MAN_TARGETS := ["X", "H", "Z", "Y", "RB"]

## Zone id -> [label, landmark in play space, deep?, radius in yards, and for a
## deep zone that has a floor, the furthest downfield he will carry a receiver].
const ZONES := {
	"deep_third_left": ["Deep third left", Vector2(-17.5, 15.0), true, 9.0],
	"deep_third_mid": ["Deep third middle", Vector2(0.0, 16.0), true, 9.0],
	"deep_third_right": ["Deep third right", Vector2(17.5, 15.0), true, 9.0],
	"deep_half_left": ["Deep half left", Vector2(-12.5, 16.0), true, 13.0],
	"deep_half_right": ["Deep half right", Vector2(12.5, 16.0), true, 13.0],
	"flat_left": ["Flat left", Vector2(-16.0, 5.0), false, 7.0],
	"flat_right": ["Flat right", Vector2(16.0, 5.0), false, 7.0],
	"hook_left": ["Hook left", Vector2(-7.0, 7.5), false, 6.0],
	"hook_right": ["Hook right", Vector2(7.0, 7.5), false, 6.0],
	"vhook_left": ["Vertical hook left", Vector2(-6.0, 7.5), false, 6.0],
	"vhook_right": ["Vertical hook right", Vector2(6.0, 7.5), false, 6.0],
	"hook_mid": ["Middle hook", Vector2(0.0, 9.5), false, 6.0],
	"hook_mid_short": ["Short middle", Vector2(0.0, 5.5), false, 6.0],
	"deep_mid_hole": ["Deep middle hole", Vector2(0.0, 14.0), true, 9.5, 20.0],
	"deep_mid_alone": ["Deep middle, alone", Vector2(0.0, 16.0), true, 14.0],
	"curl_left": ["Curl left", Vector2(-10.5, 9.0), false, 6.0],
	"curl_right": ["Curl right", Vector2(10.5, 9.0), false, 6.0],
	"curl_flat_left": ["Curl to flat left", Vector2(-13.0, 7.0), false, 7.5],
	"curl_flat_right": ["Curl to flat right", Vector2(13.0, 7.0), false, 7.5],
	"hook_curl_left": ["Hook to curl left", Vector2(-6.5, 9.0), false, 7.0],
	"hook_curl_right": ["Hook to curl right", Vector2(6.5, 9.0), false, 7.0],
}
## Zones between the plain ones, and the whole deep middle for a lone safety. A defender is only ever given one of these by
## name: where he stands does not pick it.
const BETWEEN := ["deep_mid_alone", "curl_left", "curl_right", "curl_flat_left", "curl_flat_right", "hook_curl_left", "hook_curl_right"]
## Hooks that go with a slot receiver who runs straight up through them.
const CARRY := ["vhook_left", "vhook_right"]


## Match zones. He plays the zone until the receiver he reads runs the kind of
## route his rule is for, then takes that man for the rest of the play. The
## receivers on his side are counted from the sideline in: #1, #2, #3, with a
## back counted when he comes out (see MatchReads).
## Id -> [label, landmark, deep?, radius, the rule, what it is in a sentence].
const MATCHES := {
	"match_third_left": ["Match third left", Vector2(-17.5, 15.0), true, 9.0, MatchReads.ONE_DEEP, ABOUT_THIRD],
	"match_third_right": ["Match third right", Vector2(17.5, 15.0), true, 9.0, MatchReads.ONE_DEEP, ABOUT_THIRD],
	"match_quarter_left": ["Match quarter left", Vector2(-18.5, 15.0), true, 8.0, MatchReads.ONE_DEEP, ABOUT_QUARTER],
	"match_quarter_right": ["Match quarter right", Vector2(18.5, 15.0), true, 8.0, MatchReads.ONE_DEEP, ABOUT_QUARTER],
	"match_safety_left": ["Match safety left", Vector2(-6.5, 16.0), true, 8.0, MatchReads.INSIDE_OUT, ABOUT_SAFETY],
	"match_safety_right": ["Match safety right", Vector2(6.5, 16.0), true, 8.0, MatchReads.INSIDE_OUT, ABOUT_SAFETY],
	"bracket_left": ["Bracket #1 left", Vector2(-12.5, 16.0), true, 13.0, MatchReads.BRACKET, ABOUT_BRACKET],
	"bracket_right": ["Bracket #1 right", Vector2(12.5, 16.0), true, 13.0, MatchReads.BRACKET, ABOUT_BRACKET],
	"match_seam_left": ["Match seam left", Vector2(-13.0, 7.0), false, 7.5, MatchReads.TWO_OUT, ABOUT_SEAM],
	"match_seam_right": ["Match seam right", Vector2(13.0, 7.0), false, 7.5, MatchReads.TWO_OUT, ABOUT_SEAM],
	"match_cut_left": ["Match cut left", Vector2(-6.5, 9.0), false, 7.0, MatchReads.TWO_IN, ABOUT_CUT],
	"match_cut_right": ["Match cut right", Vector2(6.5, 9.0), false, 7.0, MatchReads.TWO_IN, ABOUT_CUT],
	"match_flat_left": ["Match flat left", Vector2(-16.0, 5.0), false, 7.0, MatchReads.FIRST_OUT, ABOUT_FLAT],
	"match_flat_right": ["Match flat right", Vector2(16.0, 5.0), false, 7.0, MatchReads.FIRST_OUT, ABOUT_FLAT],
	"match_three_left": ["Match #3 left", Vector2(-7.0, 7.5), false, 6.0, MatchReads.THREE_UP, ABOUT_THREE],
	"match_three_mid": ["Match #3 middle", Vector2(0.0, 9.5), false, 6.0, MatchReads.THREE_UP, ABOUT_THREE],
	"match_three_right": ["Match #3 right", Vector2(7.0, 7.5), false, 6.0, MatchReads.THREE_UP, ABOUT_THREE],
	"match_cross_left": ["Match crosser left", Vector2(-7.0, 7.5), false, 6.0, MatchReads.CROSSER, ABOUT_CROSS],
	"match_cross_right": ["Match crosser right", Vector2(7.0, 7.5), false, 6.0, MatchReads.CROSSER, ABOUT_CROSS],
}
const ABOUT_THIRD := "Deep third. He takes the widest receiver on his side man to man if that man goes deep."
const ABOUT_QUARTER := "Deep outside quarter. He takes the widest receiver on his side man to man if that man goes deep."
const ABOUT_SAFETY := "Deep inside quarter. He takes the first inside receiver to go deep, and if none does he helps over the top of the widest one."
const ABOUT_BRACKET := "He stays over the top and inside of the widest receiver on his side, whatever that man runs."
const ABOUT_SEAM := "Curl to flat. He takes the second receiver in from the sideline if that man goes deep or breaks out."
const ABOUT_CUT := "Hook to curl. He takes the second receiver in from the sideline if that man goes deep or breaks in."
const ABOUT_FLAT := "Flat. He takes the first receiver on his side to break out short."
const ABOUT_THREE := "Hook. He takes the third receiver on his side if that man goes deep. A back is counted on the side he comes out to."
const ABOUT_CROSS := "Hook. He takes the first receiver to cross from the other side, or a back who comes out to his."


## Every choice, in the order the designer lists them.
static func ids() -> Array[String]:
	var out: Array[String] = [RUSH]
	for t: String in MAN_TARGETS:
		out.append(MAN_PREFIX + t)
	for z: String in ZONES:
		out.append(z)
	for m: String in MATCHES:
		out.append(m)
	return out


static func is_valid(id: String) -> bool:
	return id == RUSH or ZONES.has(id) or MATCHES.has(id) or man_target(id) != ""


## What a job is, in a sentence, for the ones that need one; otherwise "".
static func about(id: String) -> String:
	return MATCHES[id][5] if MATCHES.has(id) else ""


## The match zone on the list most like an assignment: the same rule, at the
## nearest landmark. "" when it is not a match zone.
static func match_like(job: Dictionary) -> String:
	if String(job.get("match", "")) == "" or not job.has("at"):
		return ""
	var best := ""
	var best_d := INF
	for id: String in MATCHES:
		var m: Array = MATCHES[id]
		var d := (m[1] as Vector2).distance_to(job["at"])
		if m[4] == job["match"] and d < best_d:
			best_d = d
			best = id
	return best


## The match zone on the list that an assignment is: the same rule on the same
## side, at the same landmark. "" when it is none of them.
static func match_id(job: Dictionary) -> String:
	if String(job.get("match", "")) == "" or not job.has("at"):
		return ""
	for id: String in MATCHES:
		var m: Array = MATCHES[id]
		if m[4] == job["match"] and (m[1] as Vector2).distance_to(job["at"]) < 0.5 and is_equal_approx(float(m[3]), float(job.get("radius", 0.0))):
			return id
	return ""


## The receiver a man-to-man id covers, or "" if it is not one.
static func man_target(id: String) -> String:
	if not id.begins_with(MAN_PREFIX):
		return ""
	var t := id.trim_prefix(MAN_PREFIX)
	return t if t in MAN_TARGETS else ""


static func label(id: String) -> String:
	if id == RUSH:
		return "Rush"
	var t := man_target(id)
	if t != "":
		return "Man on %s" % t
	if ZONES.has(id):
		return ZONES[id][0]
	if MATCHES.has(id):
		return MATCHES[id][0]
	return id


## The DefPlayData assignment for a choice.
static func build(id: String) -> Dictionary:
	var t := man_target(id)
	if t != "":
		return {"type": "man", "target": t}
	if ZONES.has(id):
		var z: Array = ZONES[id]
		var a := {"type": "zone", "at": z[1], "deep": z[2], "radius": z[3]}
		if z.size() > 4:
			a["max_depth"] = z[4]
		if id in CARRY:
			a["carry"] = true
		return a
	if MATCHES.has(id):
		var m: Array = MATCHES[id]
		return {"type": "zone", "at": m[1], "deep": m[2], "radius": m[3], "match": m[4]}
	return {"type": "rush"}


## The same job on the other side of the field: the left hook for the right
## one, and so on. A job that has no side (the rush, a man, the middle) is its
## own other side.
static func other_side(id: String) -> String:
	for pair: Array in [["_left", "_right"], ["_right", "_left"]]:
		if id.ends_with(pair[0]):
			var over: String = id.trim_suffix(pair[0]) + pair[1]
			return over if ZONES.has(over) or MATCHES.has(over) else id
	return id


## The plain zone whose landmark is nearest to where a man stands: what he is
## given when the job he was saved with is not one this version knows. The
## zones with rules of their own (a vertical hook, the deep middle hole) are
## never handed out this way.
static func nearest_zone(spot: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id: String in ZONES:
		var z: Array = ZONES[id]
		if id in CARRY or id in BETWEEN or z.size() > 4:
			continue
		var d := spot.distance_to(z[1])
		if d < best_d:
			best_d = d
			best = id
	return best


## "4 rush · 5 man · 2 zone" for a set of assignment dictionaries. A match zone
## is counted on its own: "4 rush · 2 zone · 5 match".
static func summary(assign: Dictionary) -> String:
	var n := {"rush": 0, "man": 0, "zone": 0, "match": 0}
	for role: String in assign:
		var kind: String = assign[role].get("type", "")
		if kind == "zone" and String(assign[role].get("match", "")) != "":
			kind = "match"
		if n.has(kind):
			n[kind] += 1
	var parts: Array[String] = []
	for kind: String in ["rush", "man", "zone", "match"]:
		if n[kind] > 0:
			parts.append("%d %s" % [n[kind], kind])
	return " · ".join(parts)
