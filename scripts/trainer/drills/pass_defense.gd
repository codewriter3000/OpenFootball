class_name PassDefenseDrill
extends Drill
## One receiver, one quarterback, and the person between them.

const MAN_ROUTES := [["hitch", "curl", "out_5", "go"], ["slant", "in_10", "out_10", "curl", "go", "comeback"], ["slant", "in_10", "out_10", "skinny_post", "corner", "go", "comeback", "fat_post"]]
const ZONE_ROUTES := [["curl", "in_10", "drag"], ["curl", "in_10", "crosser", "in_5"], ["in_10", "crosser", "skinny_post", "drag", "curl"]]
const TOUGHER := [-26, -12, 2]            # the receiver and the quarterback, in rating points
const LATE := [0.85, 0.45, 0.1]        # how long after the break the ball comes out
const DANCE := 1.4                       # seconds of celebrating that a press does not cut short
const TOO_LONG := 14.0                   # seconds: nobody is getting anywhere

var route := ""
var _sep := -1.0             # how far off his man he was when the ball got there
var _caught_z := 0.0
var _caught_t := -1.0
var _passer: DrillBrains.Passer


func _init() -> void:
	id = "pass_defense"
	title = "Pass defense"
	about = "A receiver runs a route and the quarterback throws to him. Stay close enough to have a play on the ball, then choose one: intercept it, knock it down, or hit him as he catches it."
	variants = [
		{"id": "man", "name": "Cornerback, man to man", "defense": true,
			"goal": "Stay with your man through his break. If he catches it, bring him down for half the points: miss him and he is gone. When the ball is in the air, press one of the buttons over your head as the ring turns green, and hold it.",
			"controls": [["Before the snap: see his route (hold)", "routes"], ["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["Strafe (hold)", "strafe"], ["Ball in the air: intercept (hold)", "north"], ["  swat it down (hold)", "west"], ["  hit the receiver (hold)", "south"], ["Tackle", "hitstick"]]},
		{"id": "zone", "name": "Linebacker, in a zone", "defense": true,
			"goal": "You have the ground inside the ring. Let the receiver come to you, get under him, and break when the ball is thrown. Press a button over your head as the ring turns green. A tackle after the catch is half the points: miss him and he is gone.",
			"controls": [["Before the snap: see his route (hold)", "routes"], ["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["Strafe (hold)", "strafe"], ["Ball in the air: intercept (hold)", "north"], ["  swat it down (hold)", "west"], ["  hit the receiver (hold)", "south"], ["Tackle", "hitstick"]]},
	]


func zone() -> bool:
	return side()["id"] == "zone"


func cpu_offense() -> InputProvider:
	_passer = DrillBrains.Passer.new()
	return _passer


func has_routes() -> bool:
	return true


func line_up(g: DrillMatch) -> void:
	_sep = -1.0
	_caught_t = -1.0
	var by: int = by_level(TOUGHER)
	var q := g.add_man("QB", true, Vector2(0.0, -5.0))
	DrillMatch.rate(q, ["throw_acc", "throw_power"], by)
	g.qb = q
	g.play.qb_drop = -7.0
	g.ball.give(q)
	var way := -1.0 if g.rng.randf() < 0.5 else 1.0
	var list: Array = by_level(ZONE_ROUTES if zone() else MAN_ROUTES)
	route = list[g.rng.randi() % list.size()]
	var role: String
	var recv: Player
	if zone():
		role = "H" if way < 0.0 else "Y"
		recv = g.add_man(role, true, Vector2(way * g.rng.randf_range(7.0, 9.5), -0.8))
		g.me = g.add_man("MLB", false, Vector2(way * 2.5, 5.0))
		DrillMatch.rate(g.me, ["speed", "accel"], 4)
	else:
		role = "X" if way < 0.0 else "Z"
		recv = g.add_man(role, true, Vector2(way * g.rng.randf_range(10.0, 14.0), -0.8))
		g.me = g.add_man("CB1", false, Vector2(recv.position.x - way * 0.5, g.rng.randf_range(4.0, 6.0)))
	DrillMatch.rate(recv, ["speed", "accel", "agility", "route_running", "catching"], by)
	recv.brain = g.send(recv, route, RouteLibrary.BUTTONS[role])
	var b := DefenderBrain.new()      # only for how well he covers: the person does the moving
	b.kind = DefenderBrain.Kind.ZONE if zone() else DefenderBrain.Kind.MAN
	b.man = recv
	b.landmark = zone_at(g)
	g.me.brain = b
	_passer.at = RouteLibrary.BUTTONS[role]
	_passer.looks = _passer.at if level == 0 or not zone() else -1
	_passer.when = INF
	_passer.style = FC.TOUCH


func zone_at(g: DrillMatch) -> Vector3:
	return FieldGeo.play_to_world(Vector2(signf(g.me.start_pos.x) * 4.0, 9.0), g.ball_x, g.los_z)


func go(g: DrillMatch) -> void:
	g.chaser = g.me
	g.chaser_manual = true
	g.chase_role = g.me.role
	g.to_passer()


func stays_up() -> bool:
	return true


func _recv(g: DrillMatch) -> Player:
	return g.receivers[_passer.at]


## The ball comes out as he makes his last break, or a little either side of it.
func before(g: DrillMatch, _dt: float) -> void:
	if _passer.when < INF or g.phase != FootballMatch.Phase.QB or g.pass_thrown:
		return
	var rr := _recv(g).brain as RouteRunner
	var last := rr.points.size() - 1
	var lead: float = by_level(LATE)
	var turning := rr.idx >= last if last > 0 else g.time > 1.7
	if lead < 0.0 and last > 0 and rr.idx == last - 1:
		turning = FieldGeo.hdist(_recv(g).position, rr.points[rr.idx]) < _recv(g).vel.length() * -lead
	if turning or g.time > 3.2:
		_passer.when = g.time + maxf(lead, 0.0) + g.rng.randf_range(0.0, 0.2)
		var depth := g.los_z - rr.points[last].z
		_passer.style = FC.LOB if route in ["go", "corner"] and level < 2 else (FC.TOUCH if depth > 14.0 or level == 0 else FC.BULLET)


func after(g: DrillMatch, _dt: float) -> void:
	if g.ball.state == Ball.S.PASS and g.ball.target != null:
		_sep = FieldGeo.hdist(g.me.position, g.ball.target.position)
	if g.pass_caught and _caught_t < 0.0:
		_caught_t = g.time
		_caught_z = g.carrier.position.z if g.carrier != null else g.ball.position.z
	if g.time > TOO_LONG:
		g.finish(DrillRep.loss(0, "COMPLETE", "%s when he caught it" % _apart(), {"sep": _sep}))


func _apart() -> String:
	return "You were %.1f yards off him" % _sep


func whistle(g: DrillMatch, how: String, spot: Vector3) -> DrillRep:
	var stats := {"sep": _sep}
	if how == "interception":
		return DrillRep.win(100, "INTERCEPTED", "%s and you took it away" % _apart(), stats)
	if how == "incomplete" and not g.pass_caught:
		var what := g.me.grab.result
		if what == "deflect" or g.me.timed_anim == "break_up":
			return DrillRep.win(85, "BROKEN UP", "%s and got a hand to it" % _apart(), stats)
		if _sep < 2.5:
			return DrillRep.win(65, "INCOMPLETE", "%s: he had no room to catch it" % _apart(), stats)
		return DrillRep.loss(15, "INCOMPLETE", "He missed it: you were %.1f yards away" % _sep, stats)
	if how == "td":
		_recv(g).celebrate = true
		return DrillRep.loss(0, "TOUCHDOWN", "%s when he caught it, and nobody brought him down" % _apart(), stats)
	var after := maxf(_caught_z - spot.z, 0.0) if _caught_t >= 0.0 else 0.0
	if how == "tackle" and g._tally != null and g._tally.tackler != "":
		return DrillRep.split("TACKLED AFTER THE CATCH", "He caught it and made %.0f more yard%s before you had him down" % [after, "" if roundf(after) == 1.0 else "s"] if after >= 0.5 else "He caught it, and you had him down on the spot", stats)
	return DrillRep.loss(0, "COMPLETE", "%s when he caught it, and never touched him" % _apart(), stats)


## He gets his celebration, whatever is being pressed to catch up with him.
func busy(g: DrillMatch) -> bool:
	return g.rep != null and _recv(g).celebrate and g.state == FootballMatch.State.POST_PLAY and g.state_t < DANCE


func averages() -> Array:
	return [["Separation when the ball arrived", "sep", "%.1f yds"]]


func props(g: DrillMatch) -> Array[Dictionary]:
	if zone():
		return [{"kind": "ring", "at": zone_at(g), "wide": 5.5}]
	return []


func view(g: DrillMatch) -> Dictionary:
	if g.pass_caught:
		var c := _recv(g).position
		return {"focus": c.lerp(g.me.position, 0.3) if FieldGeo.hdist(c, g.me.position) < 12.0 else c, "back": 16.0, "height": 9.0, "ahead": -6.0}
	var f := Vector3(g.me.position.x * 0.6, 0.0, lerpf(g.los_z - 5.0, g.me.position.z, 0.5))
	return {"focus": f, "back": 21.0, "height": 10.5, "ahead": -6.0}
