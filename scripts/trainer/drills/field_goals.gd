class_name FieldGoalDrill
extends KickingDrill
## Field goals from a different place every time: off the ground with a holder,
## or a drop kick. There is nobody but the snapper, the holder and the kicker.

const NEAR := [22, 32, 40]       # yards, for each level: from here
const FAR := [38, 48, 55]        # to here
const LEG := [12, 0, -12]        # how much better than himself the kicker is
const MADE := 60.0               # points for one that is good,
const CENTRED := 40.0            # and up to this many more the nearer it was to the middle

var yards := 30


func _init() -> void:
	id = "field_goals"
	title = "Field goals"
	about = "Ten kicks from a different spot each time. Three presses: one to start the meter, one for the power and one as the marker crosses the green. The longer the kick, the narrower the green and the quicker the marker. From Starter on there is a wind: an arrow by the bar shows which way it blows."
	reps = 10
	var controls := [["Aim (it starts out in the middle)", "move"], ["Start, power, accuracy", "snap"]]
	variants = [
		{"id": "place", "name": "Place kick", "defense": false,
			"goal": "Put it through. Stop the power bar past the white line, then stop the marker in the green. The nearer the middle of the posts, the more it is worth.",
			"controls": controls},
		{"id": "drop", "name": "Drop kick", "defense": false,
			"goal": "Take the snap, drop it and kick it as it comes up. It is harder to hit than a place kick and does not go as far.",
			"controls": [["Aim (it starts out in the middle)", "move"], ["Snap", "snap"], ["Then start, power, accuracy", "snap"]]},
	]


func place_ball(g: DrillMatch) -> Vector2:
	yards = g.rng.randi_range(by_level(NEAR), by_level(FAR))
	if variant == 1:
		yards -= 7               # he does not have the leg for the longest of them off a bounce
	return Vector2(100.0 + FC.KICK_EXTRA - yards, [-FC.HASH_X, 0.0, FC.HASH_X][g.rng.randi() % 3])


func line_up(g: DrillMatch) -> void:
	_men(g, OffensePlaybook.field_goal() if variant == 0 else OffensePlaybook.drop_kick(), by_level(LEG))
	g.play.moves = false
	_blow(g, by_level(WIND))


## The snapper is the only one on the line.
func up_front() -> Array:
	return ["C"]


func call_out(g: DrillMatch) -> String:
	return "%d YARDS" % yards if g.state == FootballMatch.State.PRE_SNAP else ""


func _judge(g: DrillMatch, end: String, _spot: Vector3) -> DrillRep:
	var k := g.kicking
	if end == "good":
		var off := minf(absf(k.crossed.x) / KickResolver.POST_HALF, 1.0)
		var why := "Right down the middle, from %d yards." % yards if off < 0.25 else "Good from %d yards, %.1f yards off the middle." % [yards, absf(k.crossed.x)]
		return DrillRep.win(MADE + CENTRED * (1.0 - off), "OFF THE UPRIGHT AND IN" if k.doink else "GOOD", why, {"made": float(yards), "off": absf(k.crossed.x)})
	if k.doink:
		return DrillRep.loss(0, "OFF THE UPRIGHT", fault(k.meter))
	if k.verdict == "short":
		return DrillRep.loss(0, "SHORT", "It needed more power: past the white line on the bar.")
	var right := k.crossed.x > 0.0
	var why := fault(k.meter)
	if k.meter.verdict() == "PERFECT" and not g.wind.is_still():
		var blown := (g.wind.push().x > 0.0) == right
		why = "You hit it well, and the wind took it: aim further into it." if blown else "You hit it well, and aimed too far into the wind."
	return DrillRep.loss(0, "WIDE %s" % ("RIGHT" if right else "LEFT"), why)


func averages() -> Array:
	return [["Average length of the ones you made", "made", "%.0f yards"], ["How far off the middle they were", "off", "%.1f yards"]]


func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(g.ball_x, 0.0, g.los_z + KickResolver.SPOT), "back": 11.0, "height": 5.0, "ahead": -24.0}
