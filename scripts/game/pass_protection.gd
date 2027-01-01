class_name PassProtection
extends RefCounted
## Pass protection: the scheme the line is in, who is a threat to rush, and
## which blocker has whom.
##
## One rule holds in every scheme. When there are more rushers than blockers,
## the ones left alone are the ones furthest from the ball: the line always
## closes the shortest way to the quarterback first. (A naked or boot leaves
## the edge rusher the quarterback rolls toward on purpose.)

enum Scheme { MAN, SLIDE, HALF, FAN, BIG }

## Every call that can be made at the line, with the name shown for it.
const LABELS := {
	"man": "5-0 Man", "slide_left": "Slide Left", "slide_right": "Slide Right",
	"half_left": "Half-Slide Left", "half_right": "Half-Slide Right",
	"fan": "Fan", "big": "Big on Big", "naked": "Naked", "boot": "Boot",
	"tom": "Tom", "stay": "Stay", "scan": "Scan", "free": "Free Release", "mike": "Mike",
}
## The calls that set what the line does. The rest change one part of it.
const LINE_CALLS := ["man", "slide_left", "slide_right", "half_left", "half_right", "fan", "big", "naked", "boot"]
const FLIP := {
	"slide_left": "slide_right", "slide_right": "slide_left",
	"half_left": "half_right", "half_right": "half_left",
}

static var SHOWN_DEPTH := 3.5    # a rusher this close to the line is no surprise
static var SEE_BLITZ := 0.25     # seconds to see that anybody deeper is coming
static var UNBLOCKED := 100.0    # cost of leaving a man who has to be blocked
static var LINE_FIRST := 8.0     # cost of using the back on a man at all
static var REACH := 9.0          # nobody goes further than this for a rusher
const SLIDE_STEP := 0.7          # half the space between two linemen

var call_id := "man"
var scheme: int = Scheme.MAN
var side := 0.0                  # slides: the way they go, -1 left, 1 right
var roll := 0.0                  # naked and boot: the way the quarterback goes
var puller: Player = null        # boot: the guard out in front of him
var pull_way := 0.0              # a play that pulls a lineman without a boot: the side he goes to
var scan := false                # the back checks both sides, inside out
var mike: Player = null          # the linebacker the quarterback has pointed out

var left_alone: Array[Player] = []      # the rushers nobody is responsible for
var _mine := {}                  # blocker -> the man he has (man schemes keep him)


func _init(id: String = "man", away_from_fake: float = -1.0) -> void:
	call_line(id, away_from_fake)


## Puts the line in a scheme. `away` is the side a naked or boot rolls to.
func call_line(id: String, away: float = -1.0) -> void:
	call_id = id if id in LINE_CALLS else "man"
	side = 0.0
	roll = 0.0
	scheme = Scheme.MAN
	match call_id:
		"slide_left", "slide_right":
			scheme = Scheme.SLIDE
		"half_left", "half_right":
			scheme = Scheme.HALF
		"fan":
			scheme = Scheme.FAN
		"big":
			scheme = Scheme.BIG
		"naked", "boot":
			roll = away
	if scheme == Scheme.SLIDE or scheme == Scheme.HALF:
		side = -1.0 if call_id.ends_with("left") else 1.0


## The joker: a slide goes the other way. False when there is nothing to flip.
func flip() -> bool:
	if not FLIP.has(call_id):
		return false
	call_line(FLIP[call_id])
	return true


# ---------------------------------------------------------------- who is coming

## The defenders the line has to account for right now.
func threats(g: FootballMatch) -> Array[Player]:
	var out: Array[Player] = []
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN:
			continue
		var b := d.brain as DefenderBrain
		if (b != null and b.kind == DefenderBrain.Kind.RUSH and sees(d, g)) or d.position.z > g.los_z - 0.3:
			out.append(d)
	return out


## True once the line has recognised that this rusher is coming.
func sees(d: Player, g: FootballMatch) -> bool:
	return d == mike or g.los_z - d.start_pos.z <= SHOWN_DEPTH or g.time >= SEE_BLITZ


## How far from the ball he comes in, in yards. Ties go to the closer man.
static func width(d: Player, g: FootballMatch) -> float:
	return absf(rush_x(d, g)) + maxf(g.los_z - d.start_pos.z, 0.0) * 0.01


static func rush_x(d: Player, g: FootballMatch) -> float:
	var b := d.brain as DefenderBrain
	if b != null and b.gap != 0:
		return RushFront.gap_x(b.gap)
	return d.position.x - g.ball_x


## The rusher lined up furthest outside on one side, or null.
static func edge(g: FootballMatch, way: float) -> Player:
	var best: Player = null
	var bw := 2.6                # inside this he is not an edge rusher
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b == null or b.kind != DefenderBrain.Kind.RUSH or d.act == Player.Act.DOWN:
			continue
		var x := rush_x(d, g) * way
		if x > bw:
			bw = x
			best = d
	return best


# ---------------------------------------------------------------- who has whom

func update(g: FootballMatch) -> void:
	var rushers := threats(g)
	var blockers: Array[Player] = []
	for o: Player in g.offense:
		var b := o.brain as Blocker
		if b != null and b.mode == Blocker.Mode.PASS and o.act == Player.Act.FREE and o.block_cd <= 0.0:
			blockers.append(o)
	left_alone.clear()

	if roll != 0.0:
		var loose := edge(g, roll)
		if loose != null:
			rushers.erase(loose)
			if puller != null and blockers.has(puller):
				if puller.engaged_with == null:
					puller.block_target = loose
			else:
				left_alone.append(loose)
		if puller != null:
			blockers.erase(puller)

	elif puller != null and pull_way != 0.0 and blockers.has(puller):
		var end := edge(g, pull_way)
		if end != null:
			if puller.engaged_with == null:
				puller.block_target = end
			rushers.erase(end)
			blockers.erase(puller)

	# Too many of them: the furthest are the ones nobody takes.
	rushers.sort_custom(func(a: Player, b: Player) -> bool: return width(a, g) < width(b, g))
	while rushers.size() > blockers.size():
		left_alone.append(rushers.pop_back())

	var free: Array[Player] = []
	var off_job: Array[Player] = []      # tied up with a man who is to be left alone
	for o: Player in blockers:
		if o.engaged_with == null:
			free.append(o)
		elif rushers.has(o.engaged_with):
			rushers.erase(o.engaged_with)
		else:
			off_job.append(o)
	for o: Player in blockers:
		if o.engaged_with == null:
			o.block_target = null
	# Somebody inside him has nobody: he comes off his man and takes that one.
	while rushers.size() > free.size() and not off_job.is_empty():
		var pick: Player = off_job[0]
		for o: Player in off_job:
			if _nearest(o, rushers) < _nearest(pick, rushers):
				pick = o
		pick.release_block()
		pick.block_target = null
		off_job.erase(pick)
		free.append(pick)

	var pairs := {}
	if scheme == Scheme.MAN or scheme == Scheme.BIG:
		# His man is his man, wherever he goes.
		for o: Player in free.duplicate():
			var d: Player = _mine.get(o)
			if d != null and rushers.has(d):
				pairs[o] = d
				rushers.erase(d)
				free.erase(o)
	pairs.merge(match_up(free, rushers, g))
	for o: Player in pairs:
		o.block_target = pairs[o]
		_mine[o] = pairs[o]


static func _nearest(o: Player, rushers: Array[Player]) -> float:
	var best := INF
	for d: Player in rushers:
		best = minf(best, FieldGeo.hdist(o.position, d.position))
	return best


## The cheapest way to give every rusher a blocker. Linemen never cross each
## other; a back behind them can go to anybody, so he is tried on each in turn.
func match_up(blockers: Array[Player], rushers: Array[Player], g: FootballMatch) -> Dictionary:
	var line: Array[Player] = []
	var back: Player = null
	for o: Player in blockers:
		if o == g.rb:
			back = o
		else:
			line.append(o)
	line.sort_custom(func(a: Player, b: Player) -> bool: return _line_x(a) < _line_x(b))
	var men := rushers.duplicate()
	men.sort_custom(func(a: Player, b: Player) -> bool: return _read_x(a, g) < _read_x(b, g))
	var best := _line_up(line, men, g)
	if back != null:
		for d: Player in men:
			var rest := men.duplicate()
			rest.erase(d)
			var trial := _line_up(line, rest, g)
			trial["cost"] += _back_cost(back, d, g)
			if trial["cost"] < best["cost"]:
				best = trial
				best["pairs"][back] = d
	return best["pairs"]


## Where a blocker stands in the order along the line: a lineman where he lined
## up, a back or an end where the play sets him.
static func _line_x(o: Player) -> float:
	if o.role in FC.OL_ROLES or not o.brain is Blocker:
		return o.start_pos.x
	return (o.brain as Blocker).set_point.x


## In-order matching of linemen and rushers, both sorted left to right.
func _line_up(line: Array, men: Array, g: FootballMatch) -> Dictionary:
	var n := line.size()
	var m := men.size()
	# table[i][j]: the cheapest way to deal with the first j rushers using the
	# first i blockers, and the step that got there.
	var table: Array = []
	for i in n + 1:
		var row: Array = []
		for j in m + 1:
			if i == 0:
				row.append([j * UNBLOCKED, 1 if j > 0 else 0])
				continue
			var cell: Array = [table[i - 1][j][0], 2]            # this blocker has nobody
			if j > 0:
				var skip: float = row[j - 1][0] + UNBLOCKED       # nobody has this rusher
				if skip < cell[0]:
					cell = [skip, 1]
				var take: float = table[i - 1][j - 1][0] + _cost(line[i - 1], men[j - 1], g)
				if take < cell[0]:
					cell = [take, 3]
			row.append(cell)
		table.append(row)
	var pairs := {}
	var i := n
	var j := m
	while i > 0 or j > 0:
		match int(table[i][j][1]):
			1:
				j -= 1
			2:
				i -= 1
			_:
				pairs[line[i - 1]] = men[j - 1]
				i -= 1
				j -= 1
	return {"cost": table[n][m][0], "pairs": pairs}


## Where a blocker in this scheme is looking. Men blocking a gap look at
## whoever comes into it; men blocking a man look at where he stands.
func _read_x(d: Player, g: FootballMatch) -> float:
	if scheme == Scheme.MAN or scheme == Scheme.BIG or g.time > 0.5:
		return d.position.x - g.ball_x
	return rush_x(d, g)


## True when this lineman is blocking the next gap over rather than a man.
func slides(o: Player, g: FootballMatch) -> bool:
	if scheme == Scheme.SLIDE:
		return true
	return scheme == Scheme.HALF and (o.start_pos.x - g.ball_x) * side > -0.1


## x of the spot a lineman is responsible for.
func _spot(o: Player, g: FootballMatch) -> float:
	var x := o.start_pos.x - g.ball_x
	if slides(o, g):
		return x + side * SLIDE_STEP
	if scheme == Scheme.FAN and absf(x) > 0.5:
		return x + signf(x) * 0.9
	return x


func _cost(o: Player, d: Player, g: FootballMatch) -> float:
	var off := absf(_spot(o, g) - _read_x(d, g))
	var dist := FieldGeo.hdist(o.position, d.position)
	var c := off + dist * 0.25
	if scheme == Scheme.BIG and not d.down:
		c += 3.0
	if dist > REACH:
		c += 40.0            # better than nobody, but only just
	return c


func _back_cost(back: Player, d: Player, g: FootballMatch) -> float:
	var x := rush_x(d, g)
	# A lineman who has nobody is always the better man for the job.
	var c := LINE_FIRST + FieldGeo.hdist(back.position, d.position) * 0.15
	if scan:
		return c + 1.0 + absf(x) * 0.3          # the first one through, from the inside
	if scheme == Scheme.FAN:
		return c + 0.5 + absf(x) * 0.5
	if scheme == Scheme.BIG:
		return c + (0.2 if not d.down else 4.0)
	# He looks to the side the line is not going to, or the side he is on.
	var mine := -side if side != 0.0 else signf(back.start_pos.x - g.ball_x)
	if mine != 0.0 and x * mine < 0.0:
		c += 2.0
	# Off-ball rushers are his before down linemen are.
	return c + (1.0 if not d.down else 2.5)


## How good a position the scheme puts this blocker in, as a factor on how
## long he holds his man: strong the way the line is going, weak behind it.
func grip(o: Player, d: Player, g: FootballMatch) -> float:
	var x := rush_x(d, g)
	match scheme:
		Scheme.SLIDE:
			return 1.18 if x * side > 0.0 else 0.82
		Scheme.HALF:
			if slides(o, g):
				return 1.12 if x * side > 0.0 else 0.92
			return 0.94
		Scheme.FAN:
			return 1.2 if absf(x) >= 3.0 else 0.85
		Scheme.BIG:
			return 1.06 if d.down else 0.92
	return 1.0
