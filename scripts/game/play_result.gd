class_name PlayResult
extends RefCounted
## What happened on one play.

var play_name := ""
var play_kind := "pass"   # what was called: "run", "pass", "punt", "field_goal", "pat" or "kickoff"
# "run", "complete", "incomplete", "sack", "interception", "punt", "field_goal", "pat", "kickoff"
var type := "run"
var how := "tackle"       # "tackle", "oob", "td", "incomplete", "interception", "kick"
var end_yards := 0.0      # yards from own goal where the ball is next spotted
var end_x := 0.0
var gain := 0.0
var down := 1
var to_go := 10.0
var start_yards := 0.0
var outcome := ""         # filled in by Drive.apply
var good := false         # kicks: through the uprights
var free_kick := false     # a try at goal after a fair catch
var kick_dist := 0.0      # kicks: yards the ball had to travel (or did, for a punt)
var spiked := false       # thrown straight into the ground to stop the clock
var kneeled := false      # the quarterback took a knee: nobody carried it, and no yards are his
var hang := 0.0           # kicks: seconds in the air
var blocked := false      # kicks: somebody got a hand on it
var muffed := false       # and the man it was kicked to dropped it
var fair := false         # it was caught after a signal, so nobody ran it back
## How a kick ended. A punt or a kickoff: "touchback", "fair", "downed", "oob",
## "down" (fallen on), "return", "return_td", "return_safety", "recovered" (by
## the kicking side) or "own_safety" (blocked out of its own end zone). A try
## at goal: "good" or "no_good", or one of the others if it was blocked and
## picked up. "" for a result nobody has looked at that closely.
var ending := ""
var points := 0           # points this play put on the board, filled in by GameState
var returned := false     # interception or kick: somebody got to run with it
var return_yards := 0.0   # yards gained on the return
var return_end := 0.0     # interception: where the return ended, in the offense's yards

# ---- How the play went, for the simulations and the play tracer. Nothing in
# ---- the game reads any of this back, and none of it is rolled for.

# What was called.
var play_id := ""         # the offensive play's id
var def_id := ""          # and the defensive call's
var def_name := ""        # the defensive call by name
var def_formation := ""   # and the formation it was called from
var stunt_id := ""        # the line stunt or blitz package run with it ("" = none)
var protection_id := ""   # the protection the line ended up in ("" until that is recorded)
var commit := ""          # what the defense sold out to stop: "run", "pass" or "" for nothing
var commit_side := 0      # and to which side: -1 left, 1 right, 0 the middle or neither
var commit_hit := -1      # whether that guess was right: 1 yes, 0 no, -1 when none was made

# The run. `run_type` is the run that happened when there was one:
#   inside_zone, toss, handoff, draw, jet, qb_run   an ordinary run
#   read_give, read_keep                            a read option: the back or the quarterback
#   option_keep, option_pitch                       a pitch option
#   rpo_give, rpo_keep                              an RPO handed off, or kept and run
#   scramble                                        a quarterback running from a pass
# On a called run or RPO that never became one (it was thrown, say) it is what
# was drawn up: read_option, pitch_option or rpo. "" on a plain pass or a kick.
var run_type := ""
var fake := false         # a pass that faked a run first
var run_gap := 0          # the gap it was drawn up to hit: 1 to 4 as RushFront numbers them, 5 outside, negative on the left
var hole_gap := 0         # the gap the runner really went through (0 until that is measured)
var hole_filled := false  # a defender was standing in it when he got there
var hole_owner := ""      # and the defender whose gap it was

# The defense when the ball was snapped.
var box := 0              # defenders in the box: the front, the linebackers behind it and a safety who has walked down (FootballMatch.BOX_DEPTH, BOX_HALF)
var rushers := 0          # defenders sent after the quarterback
var blitzers := 0         # how many of those were not down linemen
var droppers := 0         # and everybody else: the men in coverage
var open_gaps := -1       # gaps nobody had (-1 until that is counted)
var unblocked_l2 := -1    # linebackers and safeties no blocker got to (-1 until that is counted)
var fooled := -1          # defenders who went the wrong way on a fake (-1 until that is counted)

# The rush.
# The first rusher the protection left to nobody while the quarterback had the
# ball to throw, by role ("" = none). Always "" on an RPO: the line fires out
# to block the run there, so there is no protection to leave anybody.
var free_rusher := ""
var pressure := false     # a free defender got within reach of the quarterback before he threw
var pressure_t := -1.0    # and when, in seconds after the snap (-1 = never)
var throw_t := -1.0       # when the ball left his hand (-1 = it was not thrown)
var sacked := false       # he was brought down behind the line with it

# The tackle. Only the defense's tries are counted: on an interception return
# these keep whatever happened before the ball changed hands.
var tackler := ""         # who made it, by the role he was playing ("" = nobody: a score, the sideline, an incompletion)
var tackler_pos := ""     # his own position group: "DL", "LB", "CB" or "S"
var tackler_fit := ""     # the job he had against the run ("" until defenders have run fits)
var tackler_blocked := false      # somebody had hold of him when he made it
var tackler_unblocked := false    # nobody had laid a hand on him all play
# Yards past the line the man with the ball was when a tackler first had him
# in reach, or brought him down with a dive from further off; NAN when nobody
# did either, so never NAN when there is a tackler. A dive that missed is not
# contact. On a pass that was thrown it is counted from the catch, whatever
# happened to the quarterback before he let go.
var contact_depth := NAN
var missed := 0           # tackles tried and not made, dives included
# What he gained from that first contact on (0 when there was none). On a try
# it is the ground he really covered, though the play counts for no yards.
var yards_after_contact := 0.0


## True for a run that was called as one: the back's carry, an option either
## way, an RPO handed off or kept. A quarterback scrambling out of a pass is
## not one.
func is_carry() -> bool:
	return type == "run" and not kneeled and run_type != "" and run_type != "scramble"


## True when the quarterback went back to throw: he threw it, was sacked or
## ran out of it.
func is_dropback() -> bool:
	if spiked or kneeled:
		return false
	return type in ["complete", "incomplete", "interception", "sack"] or (type == "run" and run_type == "scramble")


## True for a dropback the line set up to pass-block for, which is every one
## but an RPO's. Only on these can a rusher be left free (see `free_rusher`).
func is_protected() -> bool:
	return is_dropback() and play_kind != "rpo"


## "DL", "LB", "CB" or "S" for a defender's role, "OFF" for anybody else.
static func group_of(role: String) -> String:
	if role in FC.DL_ROLES:
		return "DL"
	if role.ends_with("LB"):
		return "LB"
	if role.begins_with("CB"):
		return "CB"
	if role in ["FS", "SS"]:
		return "S"
	return "OFF"


func _kick_words() -> String:
	var yards := "%d yards" % int(floor(kick_dist + 0.5))
	var back := int(floor(return_yards + 0.5))
	if blocked:
		return "blocked" + (", returned for a touchdown" if ending == "return_td" else "")
	match ending:
		"touchback":
			return "touchback"
		"fair":
			return yards + ", fair catch"
		"oob":
			return yards + ", out of bounds"
		"downed":
			return yards + ", downed"
		"recovered":
			return "recovered by the kicking team"
		"return":
			return "%s, returned %d" % [yards, back]
		"return_td":
			return "%s, returned %d for a touchdown" % [yards, back]
	return yards


func summary() -> String:
	var g := int(floor(absf(gain) + 0.5))
	match type:
		"incomplete":
			if spiked:
				return "Spiked to stop the clock"
			return "%s: incomplete" % play_name
		"interception":
			if how == "td":
				return "%s: intercepted, returned for a touchdown" % play_name
			return "%s: intercepted" % play_name
		"punt", "kickoff":
			return "%s: %s" % ["Punt" if type == "punt" else "Kickoff", _kick_words()]
		"field_goal":
			return "%d-yard field goal: %s" % [int(floor(kick_dist + 0.5)), "good" if good else ("blocked" if blocked else "no good")]
		"pat":
			return "Extra point: %s" % ("good" if good else ("blocked" if blocked else "no good"))
		"sack":
			return "%s: sacked, loss of %d" % [play_name, g]
	if kneeled:
		return "Quarterback kneel" + (", loss of %d" % g if g > 0 else "")
	var what := "pass" if type == "complete" else "run"
	if outcome == "touchdown":
		return "%s: %d-yard touchdown %s" % [play_name, g, what]
	if g == 0:
		return "%s: %s for no gain" % [play_name, what]
	if gain < 0.0:
		return "%s: %s, loss of %d" % [play_name, what, g]
	return "%s: %s for %d" % [play_name, what, g]
