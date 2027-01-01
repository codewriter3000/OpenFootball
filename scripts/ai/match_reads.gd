class_name MatchReads
extends RefCounted
## What the defenders in a match coverage go by. The receivers on each side of
## the ball are counted from the sideline in at the snap: #1, #2, #3. A back is
## counted when he comes out, as the next man on the side he comes out to. Each
## defender reads one of them and takes him man to man once his route is the
## kind that defender's rule is for; until then, and if it never is, he plays
## his zone.
##
## One of these is made at every snap. It also keeps who has been taken, so
## that two defenders do not end up on the same receiver.

## The rules a defender can be given.
const ONE_DEEP := "one_deep"        # #1 if he goes deep
const TWO_OUT := "two_out"          # #2 if he goes deep or breaks out
const TWO_IN := "two_in"            # #2 if he goes deep or breaks in
const FIRST_OUT := "first_out"      # the first man on his side to break out short
const THREE_UP := "three_up"        # #3 if he goes deep
const CROSSER := "crosser"          # the first man to cross from the other side, or a back who comes out
const INSIDE_OUT := "inside_out"    # the first inside receiver to go deep; failing that, over the top of #1
const BRACKET := "bracket"          # over the top of #1, whatever he runs
const RULES := [ONE_DEEP, TWO_OUT, TWO_IN, FIRST_OUT, THREE_UP, CROSSER, INSIDE_OUT, BRACKET]
## The receiver each rule starts out looking at, for the ones that look at one.
const LOOKS_AT := {ONE_DEEP: 1, TWO_OUT: 2, TWO_IN: 2, THREE_UP: 3, INSIDE_OUT: 2, BRACKET: 1}

static var BACK_DEPTH := 2.5     # yards behind the line, inside the tackles, that make a man a back at the snap
static var OUT_OF_BOX := 6.0     # yards from the ball at which a back has come out to that side,
static var UP_THE_MIDDLE := 3.0  # or yards past the line, if he goes straight up the middle
static var SHORT := 7.0          # a break inside this many yards of the line is a short route
static var CROSS_DEPTH := 12.0   # a man crossing the field deeper than this is not a crosser
static var MOVING := 3.0         # yards a second below which a route says nothing yet
static var SHARE_UP := 0.8       # the share of his speed that has to be upfield for a route to be vertical,
static var SHARE_ACROSS := 0.6   # and across the field for it to be a break in or out

var ball_x := 0.0
var los_z := 0.0
var sides := {-1: [], 1: []}     # side -> the receivers there, #1 first
var waiting: Array[Player] = []  # backs who have not come out yet
var backs := {}                  # everybody who lined up as a back
var side_of := {}                # receiver -> the side he is counted on
var taken := {}                  # receiver -> the defender who has him
var stamp := -1.0


## The count for a formation in play space (x to the offense's right of the
## ball, y upfield): {-1: [roles], 1: [roles], "backs": [roles]}.
static func count(positions: Dictionary, among: Array = Formations.ELIGIBLE) -> Dictionary:
	var out := {-1: [], 1: [], "backs": []}
	for role: String in among:
		if not positions.has(role):
			continue
		var v: Vector2 = positions[role]
		if is_back(v):
			out["backs"].append(role)
		else:
			out[-1 if v.x < 0.0 else 1].append(role)
	for side: int in [-1, 1]:
		(out[side] as Array).sort_custom(func(a: String, b: String) -> bool:
			return _outside(positions[a], positions[b]))
	return out


## True for a man who lines up in the backfield.
static func is_back(v: Vector2) -> bool:
	return v.y <= -BACK_DEPTH and absf(v.x) <= Formations.ATTACHED_X


## Whether `a` is counted before `b`: he is wider, or in a stack he is the one
## nearer the line.
static func _outside(a: Vector2, b: Vector2) -> bool:
	if not is_equal_approx(absf(a.x), absf(b.x)):
		return absf(a.x) > absf(b.x)
	return a.y > b.y


## The role a defender with this rule on this side starts out looking at in a
## formation, or "" when there is nobody there or the rule looks at no one man.
static func looked_at(rule: String, side: int, positions: Dictionary) -> String:
	if not LOOKS_AT.has(rule) or side == 0:
		return ""
	var there: Array = count(positions)[side]
	var n: int = LOOKS_AT[rule]
	if rule == INSIDE_OUT:
		n = maxi(there.size(), 1)
	return there[n - 1] if there.size() >= n else ""


## The side of the ball a zone landmark is on: -1, 1, or 0 for the middle.
static func side_for(at_x: float) -> int:
	return 0 if absf(at_x) < 1.0 else (-1 if at_x < 0.0 else 1)


## The count as the ball is snapped.
static func at_snap(g: FootballMatch) -> MatchReads:
	var m := MatchReads.new()
	m.ball_x = g.ball_x
	m.los_z = g.los_z
	var spots := {}
	var by_role := {}
	for r: Player in g.eligible:
		spots[r.role] = Vector2(r.position.x - g.ball_x, g.los_z - r.position.z)
		by_role[r.role] = r
	var c := count(spots, spots.keys())
	for side: int in [-1, 1]:
		for role: String in c[side]:
			m.sides[side].append(by_role[role])
			m.side_of[by_role[role]] = side
	for role: String in c["backs"]:
		m.waiting.append(by_role[role])
		m.backs[by_role[role]] = true
	# Somebody with a man of his own already has him.
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b != null and b.kind == DefenderBrain.Kind.MAN and b.man != null:
			m.taken[b.man] = d
	return m


## Counts the backs who have come out since the last look.
func update(g: FootballMatch) -> void:
	if stamp == g.time:
		return
	stamp = g.time
	for i in range(waiting.size() - 1, -1, -1):
		var b := waiting[i]
		var dx := b.position.x - ball_x
		var past := los_z - b.position.z
		if absf(dx) > OUT_OF_BOX or (past > 0.5 and absf(dx) > 1.0) or past > UP_THE_MIDDLE:
			var side := -1 if dx < 0.0 else 1
			sides[side].append(b)
			side_of[b] = side
			waiting.remove_at(i)


## Receiver #n on a side, or null.
func number(side: int, n: int) -> Player:
	var there: Array = sides.get(side, [])
	return there[n - 1] if n >= 1 and there.size() >= n else null


func how_many(side: int) -> int:
	return (sides.get(side, []) as Array).size()


## True when nobody else has this receiver.
func open_to(r: Player, d: Player) -> bool:
	return not taken.has(r) or taken[r] == d


func take(r: Player, d: Player) -> void:
	taken[r] = d


func depth(r: Player) -> float:
	return los_z - r.position.z


## He is past `from` yards and still going upfield.
func vertical(r: Player, from: float) -> bool:
	var sp := r.vel.length()
	return depth(r) >= from and sp > MOVING and -r.vel.z >= sp * SHARE_UP


## He has broken toward the sideline on the side he is counted on, short.
func out(r: Player) -> bool:
	return _across(r) >= SHARE_ACROSS and depth(r) < SHORT


## He has broken toward the middle, short.
func inward(r: Player) -> bool:
	return _across(r) <= -SHARE_ACROSS and depth(r) < SHORT


## The share of his speed that is toward his own sideline; 0 while he is not
## yet moving.
func _across(r: Player) -> float:
	var sp := r.vel.length()
	if sp <= MOVING or not side_of.has(r):
		return 0.0
	return r.vel.x * float(side_of[r]) / sp


## He started on the other side and has come across the middle, underneath.
func crossed(r: Player, to_side: int) -> bool:
	if side_of.get(r, 0) != -to_side:
		return false
	return (r.position.x - ball_x) * to_side > -1.0 and r.vel.x * to_side > 0.5 and depth(r) > 0.5 and depth(r) < CROSS_DEPTH


## He is short of `from` yards and on his way up the field.
func coming(r: Player, from: float) -> bool:
	var sp := r.vel.length()
	return depth(r) > 0.0 and depth(r) < from and sp > MOVING and -r.vel.z >= sp * SHARE_UP


## His route is not going deep: he has broken off short, or sat down.
func stayed_short(r: Player, from: float) -> bool:
	if depth(r) >= from:
		return false
	if out(r) or inward(r):
		return true
	return depth(r) > 1.0 and r.vel.length() < MOVING
