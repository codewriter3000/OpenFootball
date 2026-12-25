class_name WackyKicksDrill
extends FieldGoalDrill
## Field goals nobody would ever try: from out by the sideline, from next to
## the goal line at an angle, from much too far away, in a gale. At All-Pro it
## is a hurricane, and from anywhere at all a very long way out. Every one of
## them can be made, by somebody who allows for the wind.

const GALE := [[15.0, 22.0], [22.0, 33.0], [50.0, 60.0]]     # miles an hour, between these, at each level
const HELP := [10, -2, -20]       # how much more accurate than himself the kicker is
## Where it can be from: [yards to the goal line, between these two, yards from
## the middle of the field, between these two].
const SPOTS := {
	"SIDELINE": [[14.0, 30.0], [15.0, 22.0]],
	"NO ANGLE": [[4.0, 10.0], [11.0, 18.0]],
	"LONG BOMB": [[36.0, 50.0], [0.0, 12.0]],
	"HALFWAY OUT": [[20.0, 32.0], [8.0, 16.0]],
}
## At All-Pro it is none of those: anywhere this far from the posts, for a place
## kick and for a drop kick, and this far from the middle. The wind helps by ten
## yards at the very most, so he has the leg for it.
const ANYWHERE := [[55.0, 85.0], [45.0, 72.0]]
const WIDE := 21.0
const CANNON := 165              # how strong his leg is there. Nobody's is over 99
const WIDE_OF := 14.0            # further out than this is out by the sideline
const TRIES := 80                # goes at finding a place and a wind that can be made together
const FULL := 0.93               # the hardest it may have to be hit
const AIMED := 0.33              # and the furthest off the posts it may have to be aimed, in radians
const GAP := [0.05, 0.05, 0.033] # how wide the posts look from there, at least: radians either side of the middle

var what := ""                   # the kind of spot it is
var _last := ""


func _init() -> void:
	super()
	id = "wacky_kicks"
	title = "Wacky Kicks"
	about = "Ten kicks from places nobody kicks from, in a wind nobody would kick in. Out by the sideline, almost level with the posts, or from the other half of the field. At All-Pro it blows 50 to 60 miles an hour, and it can be from anywhere up to 85 yards out; you have the leg for it. Look at the arrow: it says how hard the wind is blowing and which way. It will carry the ball yards off line, so aim into it."
	variants[0]["goal"] = "Aim into the wind and let it bring the ball back. The white line on the bar already allows for a wind behind you or in your face; what it does sideways is up to you. The nearer the middle of the posts, the more it is worth."
	variants[1]["goal"] = "The same with a drop kick, from a little nearer. Aim into the wind and let it bring the ball back."
	for v: Dictionary in variants:
		v["controls"][0] = ["Aim (it starts out at the posts)", "move"]


func place_ball(g: DrillMatch) -> Vector2:
	var k := _leg(g.off_team.roster[FC.KICKER])
	if level == 2:
		return _anywhere(g, k)
	var kinds: Array = SPOTS.keys()
	kinds.erase(_last)           # never the same twice running
	what = kinds[g.rng.randi() % kinds.size()]
	_last = what
	var best := Vector2(75.0, 14.0)
	g.wind = Wind.make(by_level(GALE)[0], 0.0)
	for i in TRIES:
		var s: Array = SPOTS[what]
		var on := 100.0 - g.rng.randf_range(s[0][0], s[0][1])
		if variant == 1 and what == "LONG BOMB":
			on += 8.0
		var x := g.rng.randf_range(s[1][0], s[1][1]) * (1.0 if g.rng.randf() < 0.5 else -1.0)
		var w := Wind.make(g.rng.randf_range(by_level(GALE)[0], by_level(GALE)[1]), g.rng.randf_range(-PI, PI))
		if makeable(k, _from(on, x), w, variant == 1, by_level(GAP)):
			best = Vector2(on, x)
			g.wind = w
			break
	_wind = g.wind
	yards = int(round(_far(_from(best.x, best.y))))
	return best


var _wind: Wind


## A long way out, and it does not matter where. The distance is settled first,
## so that the longest come up as often as the rest, and then a place and a
## wind that go with it.
func _anywhere(g: DrillMatch, k: PlayerData) -> Vector2:
	var gale: Array = by_level(GALE)
	var between: Array = ANYWHERE[variant]
	var far := g.rng.randf_range(between[0], between[1])
	var best := Vector2(_on(far, 0.0), 0.0)
	_wind = Wind.make(gale[0], 0.0)
	for i in TRIES:
		var x := g.rng.randf_range(-WIDE, WIDE)
		var w := Wind.make(g.rng.randf_range(gale[0], gale[1]), g.rng.randf_range(-PI, PI))
		if makeable(k, _from(_on(far, x), x), w, variant == 1, by_level(GAP)):
			best = Vector2(_on(far, x), x)
			_wind = w
			break
	what = "SIDELINE" if absf(best.y) > WIDE_OF else "LONG BOMB"
	yards = int(round(_far(_from(best.x, best.y))))
	return best


## The line of scrimmage for a kick `far` yards from the posts, `x` from the middle.
func _on(far: float, x: float) -> float:
	return 100.0 + _from(100.0, x).z + FC.GOAL_Z + FC.END_DEPTH - sqrt(far * far - x * x)


## The kicker, with the leg he has for this.
func _leg(k: PlayerData) -> PlayerData:
	if level < 2:
		return k
	var strong := PlayerData.from_dict(k.to_dict())
	strong.kick_power = CANNON
	return strong


## Where the ball will be kicked from, with the line of scrimmage at `on`.
func _from(on: float, x: float) -> Vector3:
	if variant == 0:
		return Vector3(x, 0.13, FieldGeo.z_from_yards(on) + KickResolver.SPOT)
	return Vector3(x, 0.45, FieldGeo.z_from_yards(on) - (OffensePlaybook.drop_kick().positions["RB"] as Vector2).y - 0.5)


static func _far(from: Vector3) -> float:
	return Vector2(from.x, from.z + FC.GOAL_Z + FC.END_DEPTH).length()


## True when a kick from there in that wind can go through: the leg for it, an
## aim there is room for, and enough of the posts to see.
static func makeable(k: PlayerData, from: Vector3, w: Wind, drop: bool, gap: float) -> bool:
	var far := from.z + FC.GOAL_Z + FC.END_DEPTH
	var straight := atan2(-from.x, far)
	if KickResolver.POST_HALF * cos(straight) / _far(from) < gap:
		return false
	var push := w.push()
	var power := maxf(KickResolver.power_in(k, from, straight, drop, push), 0.0) + KickCaller.LEG_ROOM
	if power > FULL:
		return false
	var off := KickResolver.allow_for(k, from, power, drop, push)
	if absf(off) > AIMED:
		return false
	var at := KickResolver.crosses(from, KickResolver.place_kick(k, from, straight + off, power, 0.0, drop), push)
	return KickResolver.at_the_posts(at.x, at.y) == "good" and absf(at.x) < 0.5 and at.y > KickResolver.BAR_HEIGHT + 0.4


func line_up(g: DrillMatch) -> void:
	super(g)
	DrillMatch.rate(kicker, ["kick_acc"], int(by_level(HELP)) - int(by_level(LEG)))
	kicker.data = _leg(kicker.data)
	g.wind = _wind


func call_out(g: DrillMatch) -> String:
	return "%s   %d YARDS" % [what, yards] if g.state == FootballMatch.State.PRE_SNAP else ""


## From behind him, looking at the posts, wherever they are.
func view(g: DrillMatch) -> Dictionary:
	var v := super(g)
	var from := Vector3(g.ball_x, 0.0, g.los_z + KickResolver.SPOT)
	v["turn"] = atan2(-from.x, from.z - KickPlay.POSTS_Z)
	return v
