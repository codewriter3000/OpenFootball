class_name OklahomaDrill
extends Drill
## One blocker, one defender and a man with the ball behind the blocker, in a
## lane marked by bags.

const HALF := 2.0            # yards from the middle of the lane to the bags
const START := -7.5          # where the ball starts, in yards upfield of the line
const END := 8.0             # and how far past it the lane ends
const LIMIT := 7.0           # seconds before it is whistled dead
const TOUGHER := [-9, -1, 8]    # the computer's man, in rating points, at each level


func _init() -> void:
	id = "oklahoma"
	title = "Oklahoma drill"
	about = "A blocker against a defender in a narrow lane, with a runner behind the blocker. The runner has to get out of the far end. The defender has to get off the block and bring him down."
	variants = [
		{"id": "carrier", "name": "Ball carrier", "defense": false,
			"goal": "Get through the far end of the lane. Wait for the block, pick a side of it, and make the defender miss.",
			"controls": [["Start", "snap"], ["Run", "move"], ["Sprint", "sprint"], ["Juke left / right", "juke"], ["Spin", "east"], ["Truck", "south"], ["Dive", "west"]]},
		{"id": "defender", "name": "Defender", "defense": true,
			"goal": "Get off the block and tackle the runner before he is out of the lane. Fight to the side he is going to.",
			"controls": [["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["GET OFF THE BLOCK: tap it, over and over", "south"], ["Sure tackle", "south"], ["Hard tackle", "hitstick"], ["Strafe (hold)", "strafe"]]},
	]


func cpu_offense() -> InputProvider:
	var bot := BotInput.new()
	bot.rng.seed = 5
	return bot


func sheds() -> bool:
	return on_defense()


func line_up(g: DrillMatch) -> void:
	var back := g.add_man("RB", true, Vector2(0.0, START))
	var blocker := g.add_man("LG", true, Vector2(0.0, -0.6), "stance3")
	var defender := g.add_man("MLB", false, Vector2(g.rng.randf_range(-0.7, 0.7), 1.2))
	g.qb = g.ghost(back.position)
	g.rb = back
	g.runner = back
	g.ball.give(back)
	var by: int = by_level(TOUGHER)
	if on_defense():
		DrillMatch.rate(back, ["speed", "accel", "agility", "break_tackle", "strength"], by)
		DrillMatch.rate(blocker, ["run_block", "strength", "footwork"], by)
		g.me = defender
	else:
		DrillMatch.rate(defender, ["speed", "accel", "agility", "tackle", "block_shed", "strength", "pursuit", "hit_power"], by)
		g.me = back


func go(g: DrillMatch) -> void:
	var back := g.rb
	var defender := g.defense[0]
	var b := Blocker.new()
	b.mode = Blocker.Mode.RUN
	g.off_by_role["LG"].brain = b
	g.off_by_role["LG"].block_target = defender
	var d := DefenderBrain.new()
	d.kind = DefenderBrain.Kind.ZONE
	d.landmark = defender.position
	d.radius = HALF
	defender.brain = d
	if on_defense():
		g.chaser = defender
		g.chaser_manual = true
		g.chase_role = "MLB"
	g._set_carrier(back, true)


## The bags are as good as a wall.
func after(g: DrillMatch, _dt: float) -> void:
	for p: Player in g.players:
		var x := clampf(p.position.x, -HALF + 0.35, HALF - 0.35)
		if x != p.position.x:
			p.position.x = x
			p.vel.x = 0.0
	var back := g.rb
	if back.position.z <= g.los_z - END:
		g.finish(_through(g))
	elif back.position.z > g.los_z - START + 4.0:
		g.finish(_stopped(g, back.position, "He ran himself out of the back of the lane"))
	elif g.time > LIMIT:
		g.finish(_stopped(g, back.position, "He never got through: the whistle goes after %d seconds" % int(LIMIT)))


func whistle(g: DrillMatch, _how: String, spot: Vector3) -> DrillRep:
	if g.los_z - spot.z >= END:
		return _through(g)
	return _stopped(g, spot, "")


func _through(g: DrillMatch) -> DrillRep:
	var quick := clampf((5.0 - g.time) / 2.5, 0.0, 1.0) * 30.0
	var stats := {"yards": END}
	if on_defense():
		var held := g.me.engaged_with != null
		return DrillRep.loss(0, "HE GOT THROUGH", "You were still on the block when he went by" if held else "He ran by you out of the far end", stats)
	return DrillRep.win(70.0 + quick, "THROUGH THE LANE", "Out of the far end in %.1f seconds" % g.time, stats)


func _stopped(g: DrillMatch, spot: Vector3, why: String) -> DrillRep:
	var yards := g.los_z - spot.z
	var stats := {"yards": yards}
	var got := "%.0f yard%s past the block" % [absf(yards), "" if roundf(absf(yards)) == 1.0 else "s"] if yards >= 0.5 else ("at the block" if yards > -0.5 else "%.0f behind it" % -yards)
	if on_defense():
		return DrillRep.win(100.0 - clampf(yards + 1.0, 0.0, 8.0) * 6.0, "STOPPED HIM", why if why != "" else "Down %s" % got, stats)
	return DrillRep.loss(clampf(yards, 0.0, END) * 5.0, "TACKLED", why if why != "" else "Brought down %s" % got, stats)


func averages() -> Array:
	return [["Yards past the block" if not on_defense() else "Yards allowed past the block", "yards", "%.1f"]]


func props(g: DrillMatch) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y := START - 1.5
	while y <= END + 0.1:
		for x: float in [-HALF - 0.35, HALF + 0.35]:
			out.append({"kind": "bag", "at": FieldGeo.play_to_world(Vector2(x, y), g.ball_x, g.los_z)})
		y += 1.75
	out.append({"kind": "line", "at": Vector3(g.ball_x, 0.0, g.los_z - END), "wide": HALF * 2.0})
	return out


func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(0.0, 0.0, g.los_z), "back": 13.5, "height": 8.0, "ahead": -3.0}
