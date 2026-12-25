class_name CoffinCornerDrill
extends KickingDrill
## Punting for the corner: out of bounds, or dead, as near the goal line as
## possible without going over it.

const FROM := [46, 40, 36]       # the yard line, for each level: between here
const TO := [56, 56, 54]         # and here
const INSIDE := [10, 7, 5]       # and how near the goal line it has to end up
const LEG := [12, 0, -12]
const HALF := 20                 # inside this is worth half

var on := 50


func _init() -> void:
	id = "coffin_corner"
	title = "Coffin corner"
	about = "Eight punts from around midfield. Pin them: angle it so that it goes out of bounds, or have it downed, as close to the goal line as you can. If it goes into the end zone they get it at the 20, and it is worth nothing."
	reps = 8
	variants = [{"id": "punter", "name": "Punter", "defense": false,
		"goal": "Aim for the corner and take something off it. Inside the 10 wins on Rookie, the 7 on Starter and the 5 on All-Pro. Inside the 20 is worth half.",
		"controls": [["Aim, before the snap or after it", "move"], ["Snap", "snap"], ["Then start, power, accuracy", "snap"]]}]


func place_ball(g: DrillMatch) -> Vector2:
	on = g.rng.randi_range(by_level(FROM), by_level(TO))
	return Vector2(on, [-FC.HASH_X, FC.HASH_X][g.rng.randi() % 2])


func line_up(g: DrillMatch) -> void:
	var p := OffensePlaybook.punt()
	_men(g, p, by_level(LEG))
	for role: String in ["X", "Z"]:
		g.add_man(role, true, p.positions[role])
	_blow(g, by_level(WIND))


func go(g: DrillMatch) -> void:
	super(g)
	for role: String in ["X", "Z"]:
		var o: Player = g.off_by_role[role]
		var run := PathBrain.new()
		run.points.append(Vector3(o.position.x * 0.85, 0.0, -FC.GOAL_Z + 6.0))
		o.brain = run


func call_out(g: DrillMatch) -> String:
	return "INSIDE THE %d" % by_level(INSIDE) if g.state == FootballMatch.State.PRE_SNAP else ""


func _judge(_g: DrillMatch, end: String, spot: Vector3) -> DrillRep:
	var left := 100.0 - FieldGeo.yards_from_z(spot.z)
	var line := maxi(1, int(floor(left + 0.5)))
	if end == "touchback" or left <= 0.0:
		return DrillRep.loss(0, "TOUCHBACK", "Into the end zone. Less power, or more of an angle.")
	var where := "%s at the %d" % ["Out of bounds" if end == "oob" else "Downed", line]
	var need: int = by_level(INSIDE)
	if left <= need + 0.5:
		return DrillRep.win(60.0 + 40.0 * clampf(1.0 - (left - 1.0) / need, 0.0, 1.0), "PINNED", where + ".", {"line": float(line)})
	if left <= HALF + 0.5:
		return DrillRep.split("NOT BAD", where + ". It has to be inside the %d." % need, {"line": float(line)})
	return DrillRep.loss(0, "TOO FAR OUT", where + ".", {"line": float(line)})


func averages() -> Array:
	return [["Where they got it, on average", "line", "their own %.0f"]]


func view(g: DrillMatch) -> Dictionary:
	if g.kicking != null and g.kicking.stage in [KickPlay.Stage.AWAY, KickPlay.Stage.DONE]:
		var at := g.ball.position.lerp(g.ball.land_point, 0.5)
		return {"focus": Vector3(at.x * 0.8, 0.0, at.z), "back": 24.0, "height": 14.0, "ahead": -6.0}
	return {"focus": Vector3(g.ball_x, 0.0, g.los_z + 6.0), "back": 17.0, "height": 9.0, "ahead": -20.0}
