class_name FieldGeo
extends RefCounted
## Conversions between football terms and world space.
##
## The offense always drives toward -Z. "Yards" below means yards from the
## offense's own goal line: 0 is their goal line, 100 is the opponent's.

static func z_from_yards(yards: float) -> float:
	return FC.GOAL_Z - yards


static func yards_from_z(z: float) -> float:
	return FC.GOAL_Z - z


## Play space: x is yards right of the ball, y is yards upfield of the line of scrimmage.
static func play_to_world(p: Vector2, ball_x: float, los_z: float) -> Vector3:
	return Vector3(ball_x + p.x, 0.0, los_z - p.y)


static func in_bounds(pos: Vector3) -> bool:
	return absf(pos.x) < FC.HALF_WIDTH and absf(pos.z) < FC.GOAL_Z + FC.END_DEPTH


## Keeps a point inside the playing area, `margin` yards from the boundary.
static func clamp_to_field(pos: Vector3, margin: float = 1.0) -> Vector3:
	var lim_x := FC.HALF_WIDTH - margin
	var lim_z := FC.GOAL_Z + FC.END_DEPTH - margin
	return Vector3(clampf(pos.x, -lim_x, lim_x), pos.y, clampf(pos.z, -lim_z, lim_z))


static func yard_line_text(yards: float) -> String:
	var yl := clampi(int(floor(yards + 0.5)), 1, 99)
	if yl == 50:
		return "50"
	if yl < 50:
		return "OWN %d" % yl
	return "OPP %d" % (100 - yl)


static func hdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
