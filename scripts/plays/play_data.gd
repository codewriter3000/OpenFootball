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

var name := ""
var formation := ""
var kind := "pass"          # "run", "pass", "punt", "field_goal" or "pat"
var play_action := false
var blurb := ""
var positions := {}         # role -> Vector2
var assign := {}            # role -> Dictionary
var qb_drop := -7.0         # play-space y the QB drops to when left alone
var fake_time := 0.95       # play action: seconds until the user gets the QB
var aim_x := 0.0            # run plays: x of the point of attack
var protection := "man"     # pass plays: a PassProtection line call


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
	if kind == "pass" and buttons.is_empty():
		errs.append("%s: pass play with no receivers" % name)
	return errs


## An independent copy, so a play can be adjusted for one snap.
func copy() -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = formation
	p.kind = kind
	p.play_action = play_action
	p.blurb = blurb
	p.positions = positions.duplicate(true)
	p.assign = assign.duplicate(true)
	p.qb_drop = qb_drop
	p.fake_time = fake_time
	p.aim_x = aim_x
	p.protection = protection
	return p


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
	return kind == "punt" or kind == "field_goal" or kind == "pat"
