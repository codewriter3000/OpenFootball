class_name RunScheme
extends RefCounted
## Turns the blocks a run was drawn up with into men to hit and paths to take,
## from where the defense is standing when the ball is snapped.
##
## Everybody who blocks the man in front of him chooses first, the best fits
## before the worst; then double teams, then the men who pull or come across,
## then those going up to the second level. Somebody whose man is not there is
## left without one, and goes to the nearest threat once the play starts.

static var LINE_DEPTH := 1.7     # this close to the ball a defender is on the line
static var EDGE_DEPTH := 2.8     # and this close he can be the end of it
static var LET_GO := 6.0         # what leaving a man on the line alone is worth, in yards of bad fit
static var BOX_X := 9.5
static var BOX_DEPTH := 9.0
const LOW := ["cut"]
const JOINS := ["double", "combo"]
const PULLS := ["trap", "kick", "log", "sift", "cross", "wham"]
const UPFIELD := ["climb", "leave", "pull", "lead", "fold", "arc", "crack", "gut", "wall", "cutoff", "influence"]
## How far to the side a man looks for the one he is to block, in yards.
static var AIM := {
	"drive": 0.0, "zone": 0.6, "reach": 1.3, "down": 1.3, "out": 1.4,
	"scoop": 1.5, "hinge": 1.2, "cut": 0.7, "draw": 0.0,
	"wedge": 0.6, "fan": 1.2,
}
## Zone rules, for a run that was not drawn up man by man. A lineman is
## covered by a defender on the line who is this close to head up on him, or
## anywhere from there out to this far to the side the play is going.
static var COVERED_IN := 0.45
static var COVERED_OUT := 2.2


static func assign(g: FootballMatch) -> void:
	var toward := 1.0 if g.play.aim_x >= 0.0 else -1.0
	var men: Array[Player] = []
	for d: Player in g.defense:
		if d != g.reader:
			men.append(d)
	var taken := {}
	var singles: Array[Player] = []
	var doubles: Array[Player] = []
	var pulls: Array[Player] = []
	var upfield: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b == null or b.job.is_empty() or b.mode == Blocker.Mode.STALK:
			continue
		var id: String = b.job["block"]
		b.toward = RunBlocks.way_of(b.job, o.position.x - g.ball_x, toward)
		b.low = id in LOW
		b.joins = id in JOINS
		if id in JOINS:
			doubles.append(o)
		elif id in PULLS:
			pulls.append(o)
		elif id in UPFIELD:
			upfield.append(o)
		else:
			singles.append(o)
		if id == "draw":
			b.hold_until = 0.6
			b.set_point = o.position + Vector3(0.0, 0.0, 1.2)
		elif id == "fan":
			b.hold_until = 0.5
			b.set_point = o.position + Vector3(b.toward * 0.7, 0.0, 1.1)
		elif id == "hinge":
			b.hold_until = 0.2
			b.set_point = o.position + Vector3(-b.toward * 0.5, 0.0, 1.0)

	# The men somebody is told to leave are for whoever traps or kicks out.
	var loose := {}
	for o: Player in upfield:
		if (o.brain as Blocker).job["block"] == "leave":
			var d := _nearest_line(o, men, loose, g)
			if d != null:
				loose[d] = true
				taken[d] = true

	# The last man on the line belongs to whoever is coming for him.
	for o: Player in pulls:
		var b := o.brain as Blocker
		var d: Player = null
		if b.job["who"] != "auto" or int(b.job["gap"]) != 0:
			d = _choose(o, b, men, taken, g)
		elif b.job["block"] == "trap":
			d = _to_trap(o, b.toward, men, loose, taken, g)
			if d != null:
				_run_inside(d, b.toward, g)
		elif b.job["block"] == "cross":
			d = _to_trap(o, b.toward, men, loose, taken, g)
		elif b.job["block"] == "wham":
			d = _to_wham(men, loose, taken, g)
		else:
			d = edge(g, b.toward, men, taken)
		if d != null:
			taken[d] = true
			loose.erase(d)
			o.block_target = d
		_draw_path(o, b, d, g)

	_match_up(singles, men, taken, g)

	for o: Player in doubles:
		var b := o.brain as Blocker
		var mid := o.position.x + b.toward * 0.7
		var best: Player = null
		var bd := 1.5
		for d: Player in men:
			if on_line(d, g) and not loose.has(d) and absf(d.position.x - mid) < bd:
				bd = absf(d.position.x - mid)
				best = d
		if best == null:
			best = _choose(o, b, men, taken, g)      # nobody there: up to the next man
		if best != null:
			taken[best] = true
			o.block_target = best

	for o: Player in upfield:
		var b := o.brain as Blocker
		var d := _choose(o, b, men, taken, g)
		if d != null:
			taken[d] = true
			o.block_target = d
		_draw_path(o, b, d, g)


## A run that was not drawn up man by man still blocks by rule: its linemen
## and whoever is next to them are given their blocks here, from where the
## defense is standing, and `assign` then finds each of them his man. A pitch
## to the outside blocks as the Toss scheme does: everybody reaches, the
## tackle on that side pulls round, the back side cuts off. Anything else is
## inside zone: a covered man takes the defender on him; an uncovered man
## helps the covered man next to him on the play's side for a moment and then
## goes up to a linebacker, or goes straight up to one when there is nobody
## to help with. That leaves the end on the side the play goes away from,
## whom nobody blocks. The runner is not told where to go.
static func assign_unguided(g: FootballMatch) -> void:
	var play := g.play
	if play.guided or play.kind != "run":
		return
	var at := play.at_snap()
	var men: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b == null or b.mode != Blocker.Mode.RUN or not b.job.is_empty() or not at.has(o.role):
			continue
		if o.role in FC.OL_ROLES or (RouteLibrary.is_attached(o.role, at) and Formations.on_line(at[o.role])):
			men.append(o)
	if men.is_empty():
		return
	var s := 1 if play.aim_x >= 0.0 else -1
	if String(play.assign.get("QB", {}).get("type", "")) == "qb_toss":
		var spec := RunPlays.empty_spec()
		spec["run"] = {"type": "toss", "carrier": play.carrier, "track": "sweep", "gap": RunBlocks.OUTSIDE * s}
		var jobs := RunPlays.scheme("toss", spec, at)
		for o: Player in men:
			var job: Dictionary = jobs.get(o.role, {})
			if job.is_empty() or job["block"] in ["stalk", "fake"]:
				continue
			if job["block"] == "pull":
				job["gap"] = RunBlocks.OUTSIDE * s       # round the end, wherever the play was aimed
			(o.brain as Blocker).job = job
		return
	# Inside zone. From the back side to the play side, who is covered.
	men.sort_custom(func(a: Player, b: Player) -> bool: return a.position.x * s < b.position.x * s)
	var covered := {}
	for d: Player in g.defense:
		if d == g.reader or not on_line(d, g):
			continue
		var x := d.position.x * s
		var over: Player = null
		for o: Player in men:
			if o.position.x * s <= x + COVERED_IN:
				over = o
		if over != null and x - over.position.x * s <= COVERED_OUT:
			covered[over] = true
	for i in men.size():
		var o := men[i]
		var job := RunBlocks.job("zone")
		if not covered.has(o):
			job = RunBlocks.job("combo", s) if i + 1 < men.size() and covered.has(men[i + 1]) else RunBlocks.job("climb")
		(o.brain as Blocker).job = job


static func on_line(d: Player, g: FootballMatch) -> bool:
	return g.los_z - d.position.z <= LINE_DEPTH


## The last man on the line on one side, or null.
static func edge(g: FootballMatch, way: float, men: Array[Player], taken: Dictionary) -> Player:
	var best: Player = null
	var bx := 0.8
	for d: Player in men:
		var x := (d.position.x - g.ball_x) * way
		if taken.has(d) or g.los_z - d.position.z > EDGE_DEPTH or x > BOX_X or d.role in ["CB1", "CB2"]:
			continue
		if x > bx:
			bx = x
			best = d
	return best


## The defender an option play leaves alone and reads, from where he stands
## now. Null when the play does not read anybody.
static func read_man(g: FootballMatch) -> Player:
	var id: String = g.play.option.get("read", "")
	if id == "":
		return null
	var way := -1.0 if id.ends_with("left") else 1.0
	var last := edge(g, way, g.defense, {})
	if id.begins_with("edge"):
		return last
	var best: Player = null
	var bd := INF
	for d: Player in g.defense:
		if d == last:
			continue
		var x := (d.position.x - g.ball_x) * way
		var cost := INF
		if id.begins_with("tackle"):
			if on_line(d, g) and x > -0.6:
				cost = absf(x - 1.8)
		elif not on_line(d, g) and g.los_z - d.position.z < BOX_DEPTH and x > -1.0 and x < 13.0 and d.role not in ["CB1", "CB2"]:
			cost = absf(x - 5.5) + (g.los_z - d.position.z) * 0.4
		if cost < bd:
			bd = cost
			best = d
	return best if best != null else last


## The runner goes just inside the man who is being trapped, wherever he is.
static func _run_inside(d: Player, way: float, g: FootballMatch) -> void:
	var pb := g.runner.brain as PathBrain
	if pb == null or g.runner == g.qb:
		return
	var x := d.position.x - way * 1.9
	for i in range(maxi(pb.points.size() - 2, 0), pb.points.size()):
		pb.points[i].x = x


static func _nearest_line(o: Player, men: Array[Player], skip: Dictionary, g: FootballMatch) -> Player:
	var best: Player = null
	var bd := 2.0
	for d: Player in men:
		if on_line(d, g) and not skip.has(d) and absf(d.position.x - o.position.x) < bd:
			bd = absf(d.position.x - o.position.x)
			best = d
	return best


## The first lineman a trapper comes to: one who has been left for him if there
## is one, and never the man right in front of him.
static func _to_trap(o: Player, way: float, men: Array[Player], loose: Dictionary, taken: Dictionary, g: FootballMatch) -> Player:
	for wanted: Dictionary in [loose, {}]:
		var best: Player = null
		var bd := INF
		for d: Player in men:
			var x := (d.position.x - o.position.x) * way
			if not on_line(d, g) or x < 0.8 or x >= bd:
				continue
			if wanted.has(d) or (wanted.is_empty() and not taken.has(d)):
				bd = x
				best = d
		if best != null:
			return best
	return null


## The lineman nearest the hole, for somebody who comes at him out of the
## backfield: one who has been left for him if there is one.
static func _to_wham(men: Array[Player], loose: Dictionary, taken: Dictionary, g: FootballMatch) -> Player:
	var best: Player = null
	var bd := INF
	for d: Player in men:
		if not on_line(d, g) or (taken.has(d) and not loose.has(d)):
			continue
		var off := absf(d.position.x - g.ball_x - g.run_aim_x) - (2.0 if loose.has(d) else 0.0)
		if off < bd:
			bd = off
			best = d
	return best


## The men on the line first, from one end to the other so nobody crosses a
## teammate and as few of them as possible are let go; then best fits first for
## whoever is left.
static func _match_up(blockers: Array[Player], men: Array[Player], taken: Dictionary, g: FootballMatch) -> void:
	var os := blockers.duplicate()
	var ds: Array[Player] = []
	for d: Player in men:
		if not taken.has(d) and on_line(d, g):
			ds.append(d)
	var by_x := func(a: Player, b: Player) -> bool: return a.position.x < b.position.x
	os.sort_custom(by_x)
	ds.sort_custom(by_x)
	# best[i][j]: the least that blockers i.. and defenders j.. can cost.
	var best := []
	var pick := []
	for i in os.size() + 1:
		var row := []
		row.resize(ds.size() + 1)
		row.fill(0.0)
		best.append(row)
		pick.append(row.duplicate())
	for i in range(os.size(), -1, -1):
		for j in range(ds.size(), -1, -1):
			if j == ds.size():
				continue
			best[i][j] = best[i][j + 1] + LET_GO
			pick[i][j] = 1
			if i == os.size():
				continue
			if best[i + 1][j] < best[i][j]:
				best[i][j] = best[i + 1][j]
				pick[i][j] = 0
			var c: float = _cost(os[i], os[i].brain as Blocker, ds[j], g) + best[i + 1][j + 1]
			if c < best[i][j]:
				best[i][j] = c
				pick[i][j] = 2
	var left: Array[Player] = []
	var i := 0
	var j := 0
	while i < os.size():
		var p: int = pick[i][j] if j < ds.size() else 0
		if p == 2:
			os[i].block_target = ds[j]
			taken[ds[j]] = true
		elif p == 0:
			left.append(os[i])
		if p != 1:
			i += 1
		if p != 0:
			j += 1
	_best_fits(left, men, taken, g)


static func _best_fits(blockers: Array[Player], men: Array[Player], taken: Dictionary, g: FootballMatch) -> void:
	var left := blockers.duplicate()
	while not left.is_empty():
		var who: Player = null
		var whom: Player = null
		var bc := INF
		for o: Player in left:
			for d: Player in men:
				if taken.has(d):
					continue
				var c := _cost(o, o.brain as Blocker, d, g)
				if c < bc:
					bc = c
					who = o
					whom = d
		if who == null:
			return
		taken[whom] = true
		who.block_target = whom
		left.erase(who)


static func _choose(o: Player, b: Blocker, men: Array[Player], taken: Dictionary, g: FootballMatch) -> Player:
	var best: Player = null
	var bc := INF
	for d: Player in men:
		if taken.has(d):
			continue
		var c := _cost(o, b, d, g)
		if c < bc:
			bc = c
			best = d
	return best


## How badly this man suits this block. INF when he does not suit it at all.
static func _cost(o: Player, b: Blocker, d: Player, g: FootballMatch) -> float:
	var id: String = b.job["block"]
	var who: String = b.job["who"]
	var gap := int(b.job["gap"])
	var ox := o.position.x - g.ball_x
	var x := d.position.x - g.ball_x
	var depth := g.los_z - d.position.z
	var line := depth <= LINE_DEPTH
	var db := d.role in ["CB1", "CB2", "FS", "SS"]
	match who:
		"line":
			if not line:
				return INF
		"backer":
			if d.role not in ["WLB", "MLB", "SLB"]:
				return INF
		"db":
			if not db:
				return INF
	var aim: float = ox + b.toward * float(AIM.get(id, 0.0))
	var up := id in UPFIELD
	if up:
		aim = ox
		if id in ["pull", "lead", "gut"]:
			aim = g.run_aim_x
		elif id == "wall":
			aim = g.run_aim_x - b.toward * 1.2
		elif id == "cutoff":
			aim = ox + b.toward * 4.0
		elif id == "influence":
			aim = ox + b.toward * 1.5
		elif id == "fold":
			aim = ox + b.toward * 1.6
		elif id == "arc":
			aim = b.toward * 7.0
		elif id == "crack":
			aim = lerpf(ox, 0.0, 0.55)
	if gap != 0:
		aim = RunBlocks.gap_x(gap)
	var off := absf(x - aim)
	if who == "first":
		return off + depth * 0.4 if off < 3.0 and depth < BOX_DEPTH else INF
	if who == "auto":
		if up and line:
			return INF            # he is not there for the linemen
		if id == "cutoff" and not db:
			return INF
		if up and db and id not in ["crack", "arc", "cutoff"] and (depth > 7.5 or absf(x) > BOX_X):
			return INF
		if not up and db and depth > 6.0:
			return INF
	if id == "draw":
		# The men who are rushing come before the ones who are standing back.
		return off if line and off < 3.4 else (INF if line or off > 6.5 else off + 5.0)
	if line:
		if id in ["down", "out"] and (x - ox) * b.toward < -0.1:
			return INF
		return off if off < (2.7 if id in ["zone", "drive", "hinge"] else 1.8) else INF
	if off > (12.0 if id == "cutoff" else 6.5) or depth > 16.0:
		return INF
	return off + 1.0 + depth * 0.25


## The way round to the man for somebody who does not go straight at him.
static func _draw_path(o: Player, b: Blocker, d: Player, g: FootballMatch) -> void:
	var w := b.toward
	var x := o.position.x
	var los := g.los_z
	var tx := d.position.x if d != null else g.ball_x + w * 5.0
	var hole := g.ball_x + (RunBlocks.gap_x(b.job["gap"]) if int(b.job["gap"]) != 0 else g.run_aim_x)
	var deep := o.position.z > los + 2.2
	var pts: Array[Vector3] = []
	match b.job["block"]:
		"trap":
			pts.append(Vector3(x + w * 0.9, 0.0, los + 1.8))
		"cross":
			pts.append(Vector3(x + w * 0.9, 0.0, los + 1.6))
		"wham":
			pts.append(Vector3(tx + signf(x - tx) * 0.4, 0.0, los + 1.6))
		"gut":
			pts.append(Vector3(x + w * 0.9, 0.0, los + 1.4))
			pts.append(Vector3(hole - w * 0.4, 0.0, los + 1.0))
			pts.append(Vector3(hole, 0.0, los - 0.6))
		"wall":
			if not deep:
				pts.append(Vector3(x + w * 0.8, 0.0, los + 2.0))
			pts.append(Vector3(hole - w * 0.3, 0.0, los + 1.5))
			pts.append(Vector3(hole, 0.0, los - 1.0))
			b.seal = w
		"influence":
			pts.append(Vector3(x - w * 0.9, 0.0, minf(o.position.z, los + 1.4)))
			pts.append(Vector3(x + w * 0.3, 0.0, los - 1.2))
			b.seal = -w
		"kick", "sift":
			if not deep:
				pts.append(Vector3(x + w * 0.8, 0.0, los + 1.9))
			pts.append(Vector3(tx - w * 2.0, 0.0, los + 1.5))
		"log":
			if not deep:
				pts.append(Vector3(x + w * 0.8, 0.0, los + 2.1))
			pts.append(Vector3(tx - w * 0.5, 0.0, los + 2.2))
			pts.append(Vector3(tx + w * 1.1, 0.0, los + 1.4))
			b.seal = w
		"pull":
			pts.append(Vector3(x + w * 0.9, 0.0, los + 1.7))
			pts.append(Vector3(hole - w * 0.9, 0.0, los + 1.4))
			pts.append(Vector3(hole, 0.0, los - 0.4))
		"lead":
			pts.append(Vector3(hole, 0.0, los + 2.0))
			pts.append(Vector3(hole, 0.0, los - 0.6))
		"fold":
			pts.append(Vector3(x + w * 1.4, 0.0, los + 1.7))
			pts.append(Vector3(x + w * 1.6, 0.0, los - 0.5))
		"arc":
			var end := edge(g, w, g.defense, {})
			var wide := maxf(absf(end.position.x - g.ball_x) if end != null else 4.5, absf(x - g.ball_x)) + 1.6
			pts.append(Vector3(g.ball_x + w * wide, 0.0, los + 0.4))
			pts.append(Vector3(g.ball_x + w * wide, 0.0, los - 2.0))
	b.path = pts
