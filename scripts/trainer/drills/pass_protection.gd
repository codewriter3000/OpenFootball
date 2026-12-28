class_name PassProtectionDrill
extends Drill
## One-on-one pass rush: a blocker, a rusher, and a dummy where the
## quarterback would be standing.

const DEEP := -6.5           # where the dummy is
const REACH := 1.15          # the rusher is home inside this
const RUSH_TIME := [2.8, 2.6, 2.5]       # seconds a person rushing has at each level
const HOLD_TIME := [2.4, 2.7, 3.0]       # and a person blocking has to last
const TOUGHER := [-14, -2, 6]
## A person's block, on top of the odds any block goes by: square in front of
## his man he lasts longer, and beaten to a shoulder he does not last at all.
const SQUARE := 0.86         # how square he has to be for the first (1 = dead in front),
const SQUARE_HELP := 0.55    # and the share of the rusher's progress that saves
const BEATEN := 0.45         # less square than this he is losing him,
const BEATEN_COST := 2.2     # this many times as fast
const WORK := 1.75           # how much quicker a rusher's feet are along the block than through it

var spot := Vector3.ZERO
var tackle: DummyTackle              # how the rusher is taking the dummy down, once he has got there
var _last := ""                      # and how he did it last time
var _dice := RandomNumberGenerator.new()    # of its own: how he does it must not change the next rep


func _init() -> void:
	id = "pass_protection"
	title = "Pass Protection"
	about = "One pass rusher against one blocker. The dummy stands where the quarterback would. The rusher has to get to it before time runs out; the blocker has to see that he does not."
	variants = [
		{"id": "rusher", "name": "Pass rusher", "defense": true,
			"goal": "Get to the dummy before the clock runs out. Go for a shoulder, not the middle of him, and when he gets his hands on you, keep tapping the button over your head.",
			"controls": [["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["GET OFF THE BLOCK: tap it, over and over", "south"]]},
		{"id": "blocker", "name": "Pass blocker", "defense": false,
			"goal": "Stay between him and the dummy until the clock runs out. Get in front of him, then slide with him when he changes sides.",
			"controls": [["Start", "snap"], ["Slide", "move"], ["Quick feet, before he is on you", "sprint"]]},
	]


func sheds() -> bool:
	return on_defense()


func on_count() -> bool:
	return true


func limit() -> float:
	return by_level(RUSH_TIME if on_defense() else HOLD_TIME)


func line_up(g: DrillMatch) -> void:
	var blocker := g.add_man("LT", true, Vector2(0.0, -0.9), "stance2")
	var rusher := g.add_man("DE1", false, Vector2(g.rng.randf_range(-1.3, 1.3), 0.9), "stance3")
	spot = FieldGeo.play_to_world(Vector2(g.rng.randf_range(-1.2, 1.2), DEEP), g.ball_x, g.los_z)
	g.qb = g.ghost(spot)
	g.ball.visible = false
	tackle = null
	var by: int = by_level(TOUGHER)
	if on_defense():
		DrillMatch.rate(blocker, ["pass_block", "strength", "footwork", "agility", "speed"], by)
		g.me = rusher
	else:
		DrillMatch.rate(rusher, ["pass_rush", "power_move", "finesse_move", "strength", "speed", "accel", "agility"], by)
		g.me = blocker


func go(g: DrillMatch) -> void:
	g.phase = FootballMatch.Phase.QB
	var blocker: Player = g.off_by_role["LT"]
	var rusher: Player = g.def_by_role["DE1"]
	rusher.down = true
	var db: DefenderBrain
	if on_defense():
		var b := Blocker.new()
		b.mode = Blocker.Mode.PASS
		b.set_point = blocker.position + Vector3(0.0, 0.0, 1.6)
		blocker.brain = b
		db = DefenderBrain.new()
		db.kind = DefenderBrain.Kind.RUSH
		g.chaser = rusher
		g.chaser_manual = true
		g.chase_role = "DE1"
	else:
		blocker.brain = DrillBrains.HandBlocker.new()
		var r := DrillBrains.Rusher.new()
		r.rng = g.rng
		r.way = -1.0 if g.rng.randf() < 0.5 else 1.0
		r.hold_for = by_level([Vector2(0.9, 1.5), Vector2(0.6, 1.2), Vector2(0.4, 0.9)])
		r.switch_at = g.rng.randf_range(0.9, 1.6)
		db = r
	rusher.brain = db
	db.choose_rush(rusher, [g.rng.randf(), g.rng.randf(), g.rng.randf(), g.rng.randf()], blocker)


## The person's own blocker: how square he is counts for as long as he has
## hold of his man, not only as he takes hold of him.
func blocks(g: DrillMatch, dt: float) -> void:
	var rusher: Player = g.def_by_role["DE1"]
	var o := rusher.engaged_with
	if on_defense() or o == null:
		return
	if (rusher.brain as DrillBrains.Rusher).working:
		rusher.eng_speed *= WORK
	var sq := squareness(o, rusher, g.qb.position)
	if sq > SQUARE:
		rusher.shed_prog -= dt / rusher.shed_time * SQUARE_HELP
	elif sq < BEATEN:
		rusher.shed_prog += dt / rusher.shed_time * BEATEN_COST


## 1 when the blocker is dead between his man and `at`, 0 when he is beside him.
static func squareness(o: Player, d: Player, at: Vector3) -> float:
	return Steering.flat(at - d.position).normalized().dot(Steering.flat(o.position - d.position).normalized())


func after(g: DrillMatch, _dt: float) -> void:
	var rusher: Player = g.def_by_role["DE1"]
	var away := FieldGeo.hdist(rusher.position, spot)
	var left := limit() - g.time
	if away <= REACH:
		var stats := {"time": g.time}
		_take_down(g, rusher)
		if on_defense():
			g.finish(DrillRep.win(65.0 + 35.0 * clampf(left / 1.5, 0.0, 1.0), "SACK", "You got there in %.1f seconds" % g.time, stats))
		else:
			g.finish(DrillRep.loss(50.0 * g.time / limit(), "BEATEN", "He got to the dummy with %.1f seconds left" % maxf(left, 0.0), stats))
	elif left <= 0.0:
		var stats := {"time": limit(), "away": away}
		if on_defense():
			var held := rusher.engaged_with != null
			g.finish(DrillRep.loss(35.0 * clampf(1.0 - away / 7.0, 0.0, 1.0), "TOO LATE", "Still on the block, %.1f yards short" % away if held else "%.1f yards short when time ran out" % away, stats))
		else:
			g.finish(DrillRep.win(65.0 + 35.0 * clampf((away - REACH) / 4.0, 0.0, 1.0), "HELD HIM OFF", "He was still %.1f yards away" % away, stats))


## Home: he takes the dummy down, whoever he was playing for.
func _take_down(g: DrillMatch, rusher: Player) -> void:
	_dice.seed = hash([g.rng.seed, g.reps.size(), snappedf(g.time, 0.01)])
	tackle = DummyTackle.new()
	tackle.start(rusher, spot, _dice, _last)
	_last = tackle.kind


func busy(_g: DrillMatch) -> bool:
	return tackle != null and not tackle.over()


## The tackle first, and the dancing when he is back on his feet.
func rest(g: DrillMatch, dt: float) -> void:
	if tackle == null:
		return
	var rusher: Player = g.def_by_role["DE1"]
	if tackle.over():
		rusher.celebrate = true
		return
	rusher.celebrate = false
	tackle.step(rusher, dt)


func averages() -> Array:
	return [["Time to the dummy" if on_defense() else "Time held", "time", "%.1f s"]]


func call_out(g: DrillMatch) -> String:
	return "%.1f" % maxf(limit() - g.time, 0.0)


func props(_g: DrillMatch) -> Array[Dictionary]:
	if tackle == null:
		return [{"kind": "dummy", "at": spot}]
	var now := tackle.dummy()
	return [{"kind": "dummy", "at": now.origin, "turn": now.basis}]


func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(0.0, 0.0, g.los_z + 2.0), "back": 13.0, "height": 8.0, "ahead": -3.0}
