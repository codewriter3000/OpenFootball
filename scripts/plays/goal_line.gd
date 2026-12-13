class_name GoalLine
extends RefCounted
## Close to the end zone there is no room to run a go route, so every
## wideout's go becomes a fade to the back corner.

const FADE_FROM := 95.0          # the opponent's 5, in yards from the offense's goal


## The play as it will be run from this spot. Returns the same play when
## nothing changes; otherwise a copy, so the playbook itself is never altered.
static func adapt(play: PlayData, ball_on: float, ball_x: float) -> PlayData:
	if ball_on < FADE_FROM:
		return play
	var out := play
	for role: String in RouteLibrary.RECEIVERS:
		var a: Dictionary = play.assign.get(role, {})
		if a.get("route", "") not in ["go", "fade"]:
			continue
		if RouteLibrary.receiver_kind(role, play.positions) != RouteLibrary.Kind.WIDEOUT:
			continue
		if out == play:
			out = play.copy()
		out.assign[role]["route"] = "fade"
		out.assign[role]["points"] = _fade(play.positions[role], 100.0 - ball_on, ball_x)
	return out


static func _fade(pos: Vector2, to_goal: float, ball_x: float) -> Array[Vector2]:
	var side := signf(pos.x)
	# Aim for the back corner, as far outside as he can get in that distance.
	var corner := side * (FC.HALF_WIDTH - 2.5) - ball_x
	var x := pos.x + side * clampf((corner - pos.x) * side, 0.0, 7.0)
	var pts: Array[Vector2] = [
		Vector2(lerpf(pos.x, x, 0.35), 2.0),
		Vector2(x, to_goal + 7.0),
	]
	return pts
