class_name PlayData
extends RefCounted
## An offensive play: where each of the 11 players lines up and what he does.
##
## Coordinates are play space: x = yards right of the ball, y = yards upfield
## of the line of scrimmage (negative is the backfield).
##
## Assignment dictionaries, by "type":
##   route       points: Array[Vector2], settle: bool, button: int (-1 = none),
##               optional route: RouteLibrary id, optional chip: seconds he
##               pass-blocks before releasing, optional tom: true if he
##               chips the edge rusher on his side first
##   pass_block  -
##   run_block   -
##   stalk       receiver blocking a defensive back on a run
##   qb_pass     user controls the QB from the snap
##   qb_handoff  mesh: Vector2
##   qb_toss     to: Vector2 (where the QB steps after the pitch)
##   qb_pa       mesh: Vector2 (fake handoff, then the user gets the QB),
##               fake: which way the fake goes, -1 left or 1 right
##   run         path: Array[Vector2] (followed until the exchange)
##   kick        the kicker: takes the snap and kicks (punt, field goal, extra point)
##
## `unit`, `how`, `snap_to`, `moves`, `free`, `teed` and `aim` are for the plays from
## a kicking formation: the kicks themselves and the fakes that look like them.
##
## Plays from the run builder (see RunPlays) also use:
##   block       a job from RunBlocks: block, way, gap, who, then
##   fake        path: Array[Vector2], sells a handoff he does not get
##   pitch       side: which way he keeps outside the quarterback
##   qb_run      path: Array[Vector2], delay: seconds before he takes off
##   qb_option   mesh: Vector2 (none on a pitch play), path: where he keeps it
## and `run` and `qb_handoff` may have a wait and a delay, in seconds.

var id := ""                # what the play is known by, whatever it is called: the same from one game to the next
var name := ""
var formation := ""
var src := "built"          # whose formation the label means: "built" (one that comes with the game), "own" or "lost"
var own := false            # made in the play designer
var group := ""             # the men it is run with (see Personnel), when they are not the ones its formation comes with
var shown := ""             # the name to show when it is not the plain one; "" = `name`
var kind := "pass"          # "run", "pass", "rpo", "punt", "field_goal", "pat", "kickoff", "spike" or "kneel"
var play_action := false
var blurb := ""
var positions := {}         # role -> Vector2
var assign := {}            # role -> Dictionary
var qb_drop := -7.0         # play-space y the QB drops to when left alone
var qb_spot := Vector2.ZERO # play space: where he sets up instead, when the pocket moves (ZERO = his drop)
var fake_time := 0.95       # play action: seconds until the user gets the QB
var aim_x := 0.0            # run plays: x of the point of attack
var protection := "man"     # pass plays: a PassProtection line call
var carrier := "RB"         # run plays: who is handed the ball
var pass_look := false      # a draw: a run that is made to look like a pass
var guided := false         # made by the run builder: the blocks and the path are drawn up in full
var spec := {}              # what the run builder made it from (see RunPlays), or empty
## Before the snap: {"role", "kind": a Motions id, "path": Array[Vector2]}, or
## empty. He starts at his place in `positions` and is at the end of the path
## when the ball is snapped, so his assignment is drawn from there.
var motion := {}
## {"kind": "handoff", "pitch", "rpo" or "rpo_keep", "read": a RunPlays.READS id
## or "", "pitch": the pitch man's role or ""}, or empty.
var option := {}
var unit := ""              # the men who come on for it (SpecialTeams.UNITS); "" = the offense
var how := ""               # a kick: "place", "drop", or one of KickResolver.PUNTS or KICKOFFS
var snap_to := ""           # who the ball is snapped to, when it is not the quarterback; he runs with it
var moves := false          # the kicker may run with it, and kick it or keep it
var free := false           # a fair catch kick: nobody may rush it
var teed := false           # the ball is on the ground already: there is no snap
var aim := 0.0              # the way it is aimed to begin with, in radians to the right
var flipped := false        # this is the mirror image of the play as it was drawn


## Returns a list of problems; empty means the play is legal.
func validate() -> Array[String]:
	var errs: Array[String] = []
	for role: String in FC.OFF_ROLES:
		if not positions.has(role):
			errs.append("%s: missing position for %s" % [name, role])
		if not assign.has(role):
			errs.append("%s: missing assignment for %s" % [name, role])
	if positions.size() != 11:
		errs.append("%s: has %d players, needs 11" % [name, positions.size()])
	var on_line := 0
	for role: String in positions:
		var p: Vector2 = positions[role]
		if p.y > -0.2:
			errs.append("%s: %s is lined up offside" % [name, role])
		if p.y >= -1.0:
			on_line += 1
	if on_line != 7:
		errs.append("%s: %d players on the line, needs 7" % [name, on_line])
	var buttons := {}
	for role: String in assign:
		var a: Dictionary = assign[role]
		if a.get("type", "") == "route" and int(a.get("button", -1)) >= 0:
			var b := int(a["button"])
			if buttons.has(b):
				errs.append("%s: button %d used twice" % [name, b])
			buttons[b] = true
	if can_throw() and buttons.is_empty():
		errs.append("%s: pass play with no receivers" % name)
	if not motion.is_empty():
		errs.append_array(Motions.check(motion, positions).map(func(e: String) -> String: return "%s: %s" % [name, e]))
	return errs


## An independent copy, so a play can be adjusted for one snap.
func copy() -> PlayData:
	var p := PlayData.new()
	p.id = id
	p.name = name
	p.formation = formation
	p.src = src
	p.own = own
	p.group = group
	p.shown = shown
	p.kind = kind
	p.play_action = play_action
	p.blurb = blurb
	p.positions = positions.duplicate(true)
	p.assign = assign.duplicate(true)
	p.qb_drop = qb_drop
	p.qb_spot = qb_spot
	p.fake_time = fake_time
	p.aim_x = aim_x
	p.protection = protection
	p.carrier = carrier
	p.pass_look = pass_look
	p.guided = guided
	p.spec = spec.duplicate(true)
	p.motion = motion.duplicate(true)
	p.option = option.duplicate(true)
	p.flipped = flipped
	p.unit = unit
	p.how = how
	p.snap_to = snap_to
	p.moves = moves
	p.free = free
	p.teed = teed
	p.aim = aim
	return p


## True when the quarterback may throw it.
func can_throw() -> bool:
	return kind == "pass" or kind == "rpo"


## True when the line fires out to block for a run, whatever comes of it.
func run_look() -> bool:
	return kind == "run" or kind == "rpo"


## True when a defender watching the line would see a run coming.
func reads_run() -> bool:
	return run_look() and not pass_look


## True for a drawn-up run that is plainly going outside from the first step.
func shows_wide() -> bool:
	if not guided:
		return false
	return assign["QB"]["type"] == "qb_toss" or option.get("kind", "") == "pitch"


## Where everybody is when the ball is snapped, once any motion is over.
func at_snap() -> Dictionary:
	if motion.is_empty():
		return positions
	var out := positions.duplicate()
	var path: Array = motion["path"]
	out[motion["role"]] = path[path.size() - 1]
	return out


# ------------------------------------------------------------------ flipping

const SWAP := {"LT": "RT", "RT": "LT", "LG": "RG", "RG": "LG"}
const SIDES := {
	"swing_left": "swing_right", "swing_right": "swing_left",
	"flat_left": "flat_right", "flat_right": "flat_left",
	"slide_left": "slide_right", "slide_right": "slide_left",
	"fly_left": "fly_right", "fly_right": "fly_left",
	"cross_left": "cross_right", "cross_right": "cross_left",
	"screen_left": "screen_right", "screen_right": "screen_left",
	"hook_left": "hook_right", "hook_right": "hook_left",
	"graydog_left": "graydog_right", "graydog_right": "graydog_left",
}


## The same play run the other way. The linemen stay where they are and trade
## jobs; everybody else trades sides, and keeps his route and his button.
func mirrored() -> PlayData:
	var p := copy()
	if is_special():
		return p
	p.flipped = not flipped
	p.aim_x = -aim_x
	p.qb_spot = Vector2(-qb_spot.x, qb_spot.y)
	p.protection = PassProtection.FLIP.get(protection, protection)
	for role: String in positions:
		if role not in FC.OL_ROLES:
			p.positions[role] = _turn(positions[role])
	for role: String in assign:
		p.assign[role] = mirror_job(assign[SWAP.get(role, role)])
	if not motion.is_empty():
		p.motion["path"] = _turn(motion["path"])
	if String(option.get("read", "")) != "":
		p.option["read"] = RunPlays.other_side(option["read"])
	return p


## One man's assignment, mirrored.
static func mirror_job(a: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	for key: String in ["points", "alt", "path", "mesh", "to", "after", "spot"]:
		if out.has(key):
			out[key] = _turn(out[key])
	for key: String in ["fake", "way", "gap", "side"]:
		if out.has(key):
			out[key] = -out[key]
	if out.has("route"):
		out["route"] = SIDES.get(out["route"], out["route"])
	return out


static func _turn(v: Variant) -> Variant:
	if v is Vector2:
		return Vector2(-v.x, v.y)
	var pts: Array[Vector2] = []
	for q: Vector2 in v:
		pts.append(Vector2(-q.x, q.y))
	return pts


## Play action: the side the quarterback rolls to on a naked or boot, away
## from the run he has just faked.
func roll_side() -> float:
	var back: Dictionary = assign.get("RB", {})
	var pts: Array = back.get("points", [])
	var x: float = (pts[pts.size() - 1] as Vector2).x if not pts.is_empty() else 1.0
	if assign.get("QB", {}).has("fake"):
		x = assign["QB"]["fake"]
	return -1.0 if x >= 0.0 else 1.0


func is_kick() -> bool:
	return kind == "punt" or kind == "field_goal" or kind == "pat" or kind == "kickoff"


## True for a play that is not in the playbook and not chosen by formation:
## the kicks and the fakes that look like them, spiking the ball and
## taking a knee.
func is_special() -> bool:
	return is_kick() or kind == "spike" or kind == "kneel" or unit != ""
