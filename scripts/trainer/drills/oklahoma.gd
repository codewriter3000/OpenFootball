class_name OklahomaDrill
extends Drill
## One blocker, one defender and a man with the ball behind the blocker, in a
## lane marked by bags.

const HALF := 2.0            # yards from the middle of the lane to the bags, one on one,
const WIDER := 0.6           # and this much more for every man added
const MOST := 5              # blockers or defenders
const BLOCKERS := ["LG", "C", "RG", "LT", "RT"]
const DEFENDERS := ["MLB", "WLB", "SLB", "DT1", "DT2"]
## In a crowd it is still the person who has to make the play: the men beside
## him on defense are this much worse than he is, and with him carrying the
## ball the lane, which fills up as it widens, is evened out by making each
## defender this much worse, and each blocker better, for every defender
## after the first.
const HELPERS := -30
const CROWD := -8
const CROWD_BLOCK := 4
const HANDS := ["speed", "accel", "agility", "tackle", "block_shed", "strength", "pursuit", "hit_power"]
const FRONT := 3             # defenders up on the line: any more play behind them,
const SECOND := 4.2          # this deep
const APART := 2.4           # yards between two men side by side, at most
const START := -7.5          # where the ball starts, in yards upfield of the line
const END := 8.0             # and how far past it the lane ends
const LIMIT := 7.0           # seconds before it is whistled dead
const TOUGHER := [-9, -1, 8]    # the computer's man, in rating points, at each level


func _init() -> void:
	id = "oklahoma"
	title = "Oklahoma drill"
	about = "Blockers against defenders in a narrow lane, with a runner behind them. Choose how many of each: the more men, the wider the lane. The runner has to get out of the far end. The defense has to get off the blocks and bring him down."
	sizes = [{"name": "Blockers", "from": 1, "to": MOST, "at": 1}, {"name": "Defenders", "from": 1, "to": MOST, "at": 1}]
	variants = [
		{"id": "carrier", "name": "Ball carrier", "defense": false,
			"goal": "Get through the far end of the lane. Wait for the block, pick a side of it, and make the defender miss.",
			"controls": [["Start", "snap"], ["Run", "move"], ["Sprint", "sprint"], ["Juke left / right", "juke"], ["Spin", "east"], ["Truck", "south"], ["Dive", "west"]]},
		{"id": "defender", "name": "Defender", "defense": true,
			"goal": "Get off the block and tackle the runner before he is out of the lane. Fight to the side he is going to.",
			"controls": [["Start", "snap"], ["Move", "move"], ["Sprint", "sprint"], ["GET OFF THE BLOCK: tap it, over and over", "south"], ["Sure tackle", "south"], ["Hard tackle", "hitstick"], ["Strafe (hold)", "strafe"], ["Take over the nearest defender", "east"]]},
	]


func cpu_offense() -> InputProvider:
	var bot := BotInput.new()
	bot.rng.seed = 5
	return bot


func sheds() -> bool:
	return on_defense()


## Yards from the middle of the lane to the bags, for this many men.
func half() -> float:
	return HALF + WIDER * (int(sizes[0]["at"]) + int(sizes[1]["at"]) - 2)


## Where `n` men side by side stand, the middle one first.
func _abreast(n: int) -> Array[float]:
	var gap := minf(APART, half() * 2.0 / n)
	var out: Array[float] = []
	for i in n:
		out.append((i - (n - 1) * 0.5) * gap)
	out.sort_custom(func(a: float, b: float) -> bool: return absf(a) < absf(b) - 0.001 or (is_equal_approx(absf(a), absf(b)) and a < b))
	return out


func line_up(g: DrillMatch) -> void:
	var back := g.add_man("RB", true, Vector2(0.0, START))
	var blockers: Array[Player] = []
	for x: float in _abreast(sizes[0]["at"]):
		blockers.append(g.add_man(BLOCKERS[blockers.size()], true, Vector2(x, -0.6), "stance3"))
	var defenders: Array[Player] = []
	var many: int = sizes[1]["at"]
	for x: float in _abreast(mini(many, FRONT)):
		defenders.append(g.add_man(DEFENDERS[defenders.size()], false, Vector2(x + g.rng.randf_range(-0.7, 0.7), 1.2)))
	if many > FRONT:
		for x: float in _abreast(many - FRONT):
			defenders.append(g.add_man(DEFENDERS[defenders.size()], false, Vector2(x * 1.4 + g.rng.randf_range(-0.7, 0.7), SECOND)))
	g.qb = g.ghost(back.position)
	g.rb = back
	g.runner = back
	g.ball.give(back)
	var by: int = by_level(TOUGHER)
	if on_defense():
		DrillMatch.rate(back, ["speed", "accel", "agility", "break_tackle", "strength"], by)
		for b: Player in blockers:
			DrillMatch.rate(b, ["run_block", "strength", "footwork"], by)
		g.me = defenders[0]
		for d: Player in defenders:
			if d != g.me:
				DrillMatch.rate(d, HANDS, HELPERS)
	else:
		for d: Player in defenders:
			DrillMatch.rate(d, HANDS, by + CROWD * (many - 1))
		for b: Player in blockers:
			DrillMatch.rate(b, ["run_block", "strength", "footwork"], CROWD_BLOCK * (many - 1))
		g.me = back


func go(g: DrillMatch) -> void:
	var back := g.rb
	for defender: Player in g.defense:
		var d := DefenderBrain.new()
		d.kind = DefenderBrain.Kind.ZONE
		d.landmark = defender.position
		d.radius = HALF
		defender.brain = d
	# Each blocker has the nearest man nobody else has. One left over finds
	# somebody to help with, as he would in a game.
	var free := g.defense.duplicate()
	for o: Player in g.offense:
		if o == back:
			continue
		var b := Blocker.new()
		b.mode = Blocker.Mode.RUN
		o.brain = b
		free.sort_custom(func(x: Player, y: Player) -> bool: return FieldGeo.hdist(x.position, o.position) < FieldGeo.hdist(y.position, o.position))
		if not free.is_empty():
			o.block_target = free.pop_front()
	if on_defense():
		g.chaser = g.me
		g.chaser_manual = true
		g.chase_role = "MLB"
	g._set_carrier(back, true)


## The bags are as good as a wall.
func after(g: DrillMatch, _dt: float) -> void:
	if on_defense() and g.chaser != null:
		g.me = g.chaser          # he may have taken over another of them
	var wide := half() - 0.35
	for p: Player in g.players:
		var x := clampf(p.position.x, -wide, wide)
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
		var by: String = g._tally.tackler if g._tally != null else ""
		if by != "" and by != g.me.role:
			return DrillRep.win(60.0 - clampf(yards + 1.0, 0.0, 8.0) * 4.0, "STOPPED HIM", "A teammate made the tackle, %s" % got, stats)
		return DrillRep.win(100.0 - clampf(yards + 1.0, 0.0, 8.0) * 6.0, "STOPPED HIM", why if why != "" else "Down %s" % got, stats)
	return DrillRep.loss(clampf(yards, 0.0, END) * 5.0, "TACKLED", why if why != "" else "Brought down %s" % got, stats)


func averages() -> Array:
	return [["Yards past the block" if not on_defense() else "Yards allowed past the block", "yards", "%.1f"]]


func props(g: DrillMatch) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y := START - 1.5
	while y <= END + 0.1:
		for x: float in [-half() - 0.35, half() + 0.35]:
			out.append({"kind": "bag", "at": FieldGeo.play_to_world(Vector2(x, y), g.ball_x, g.los_z)})
		y += 1.75
	out.append({"kind": "line", "at": Vector3(g.ball_x, 0.0, g.los_z - END), "wide": half() * 2.0})
	return out


func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(0.0, 0.0, g.los_z), "back": 13.5 + (half() - HALF) * 0.9, "height": 8.0 + (half() - HALF) * 0.5, "ahead": -3.0}
