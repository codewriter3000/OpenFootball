class_name RunKeys
extends RefCounted
## What a defender can see of the offense once the ball is snapped: which
## linemen fire out and which set back, who pulls and which way, how each
## defender is being blocked, where the back goes, and when the ball is hidden
## in an exchange.
##
## All of it is worked out from where men are, how they are moving, who has
## hold of whom and who has the ball. Nothing here knows what was called, so
## two plays that look alike are read alike, and a fake is whatever it shows.
##
## One picture is taken each tick and kept for BUFFER_T seconds, so a defender
## can be shown the play as it was a moment ago (`at`): the slower he reads,
## the older the picture he is acting on.
##
## Sides are the offense's: -1 is its left, 1 its right. Gaps are numbered as
## in RushFront. Linemen are counted from the offense's left; defenders and
## offensive players by their place in the match's own lists.

enum Hat { NONE, LOW, HIGH }
## How a defender is being blocked, from his side of it.
##   BASE      a man comes straight at him
##   REACH     his blocker is working to his outside shoulder
##   DOWN      a man from further out comes down on him, with the play
##             coming round behind that block
##   VACATE    the man over him has gone and nobody has taken his place
##   PULL      the man over him has pulled along the line
##   DOUBLE    two men are on him
##   CUTOFF    his blocker is working across his inside, or has come down
##             on him only to seal him off from a play going away
##   PASS_SET  the man on him, or over him, has set back to pass block
enum Block { NONE, BASE, REACH, DOWN, VACATE, PULL, DOUBLE, CUTOFF, PASS_SET }
## How the back is going: nowhere, downhill, downhill with a lean to one side,
## flat for the edge, or against what the rest of the play shows.
enum Flow { NONE, TIGHT, FULL, FAST, SPLIT }
## Who is seen with the ball. BACK is anybody on offense but the quarterback.
enum Held { NONE, QB, BACK }

const BUFFER_T := 1.2            # seconds of pictures kept
const SLOTS := 97                # room for that many, with some to spare
const MIN_STEP := 0.0125         # pictures closer together than this share a slot
static var LINE_DEEP := 1.05     # this close behind the ball a man is on the line
static var BACK_DEEP := 2.4      # this far behind it he is in the backfield,
static var BACK_WIDE := 6.0      # if he is this close to the ball
static var HAT_FIRE := 0.5       # yards forward: a low hat, a lineman firing out across the ball
static var HAT_LEAD := 0.15      # seconds ahead his own momentum is judged by, while nobody has hold of him
static var HAT_SET := 0.25       # yards back: a high hat, a lineman setting to pass block
static var HAT_SET_SPEED := 1.0  # or going back this fast,
static var SET_STRAIGHT := 0.6   # and no more than this much sideways for each yard back
static var SAT_SLIDE := 2.0      # met at the line going along it slower than this, he sat and waited for his man
static var HATS_TO_SHOW := 3     # this many of the five alike and the line has shown its hand
static var SLIDE_LAT := 0.3      # a lineman this far along the line, the way most of them are going,
static var SLIDE_BACK := 0.1     # and no further back from it than this, is stepping with a run that way
static var PULL_BACK := 0.25     # a puller has dropped this far off the line,
static var PULL_SPEED := 2.0     # and is going along it this fast,
static var PULL_FLAT := 0.7      # at least this much along it for each yard back,
static var PULL_ALONG := 0.5     # having already come this far along it for each yard he has dropped
static var PULL_OVER := 0.2      # he is round and turning up once he is this far forward again
static var CLIMB_FWD := 2.0      # a lineman this far upfield with nobody on him is going for a linebacker
static var RELEASE_FWD := 0.5    # a lineman who set and is now this far upfield has let his man go
static var GAP_DRIFT := 2.5      # a gap goes with its linemen no further than this
static var EDGE_OUT := 0.8       # the C gap with no tight end: this far outside the tackle
static var TIGHT_END_OUT := 0.9  # the D gap: this far outside the tight end,
static var NO_TIGHT_END_OUT := 2.4  # or this far outside the tackle when there is none
static var WIDE_X := 8.0         # outside everybody, from the ball,
static var WIDE_OUT := 2.0       # and never nearer the last man on the line than this
static var FIRST_STEP_T := 0.2   # when the back's first step is looked at
static var SIDE_SPEED := 0.8     # yards a second sideways before he is going one way or the other
static var FLOW_MIN := 1.5       # and slower than this altogether he is going nowhere
static var FLOW_TIGHT := 0.35    # the share of his speed that is sideways: less is downhill,
static var FLOW_FAST := 0.75     # more than this is flat for the edge
static var MESH_DIST := 1.3      # the quarterback and another man this close are at an exchange,
static var MESH_MOVED := 0.5     # once one of them has moved this far to get there
static var MESH_HIDE := 0.25     # seconds after it that nobody can yet tell who has the ball
static var LOOK_T := 0.7         # a receiver still near the line and slow this long after the snap is blocking
static var LOOK_DEPTH := 4.0
static var LOOK_SPEED := 3.5
static var KEY_DEPTH := 6.5      # a defender this close to the line has a lineman to watch,
static var KEY_WIDE := 2.2       # the one nearest him along it, if that is this near
static var HEAD_UP := 0.35       # a defender this close to the ball has no outside or inside
static var CLOSE_R := 2.6        # a free blocker this near a defender and coming at him is his
static var CLOSE_SPEED := 1.5
static var HANDS := 1.3          # this near he has all but got his hands on him
static var KEY_GONE := 1.8       # the man over him is this far away and not coming: he has left
static var FROM_OUTSIDE := 0.7   # a blocker who started this far outside him is coming down on him
static var KICK_FROM := 2.2      # a man off the line who started this far along it has come round for him
static var KICK_PLACES := 2      # and so has a lineman from this many places along from the one over him
static var UP_FRONT := 1.5       # a defender this close to the ball at the snap is on the line himself
static var WORK_SIDE := 0.3      # a blocker who has gained this much to one side of his man is working that way
static var GONE_BY := 0.3        # a blocker this far upfield of a defender has gone by him


## One tick's picture. Every field is what was showing at `t`, never what was
## meant. The arrays for linemen are in order from the offense's left; `block`
## and the three after it go by a defender's place in the match's defense,
## `looks` by a man's place in its offense.
class Sample extends RefCounted:
	var t := 0.0                         # seconds since the snap
	var hat := PackedByteArray()         # each lineman: a Hat
	var pull := PackedInt32Array()       # the way he has pulled on this play, 0 if he has not
	var climb := PackedByteArray()       # 1 while he is going up to the second level
	var lat := PackedFloat32Array()      # how far he has gone along the line, + to the offense's right
	var fwd := PackedFloat32Array()      # and how far upfield; negative is back from the line
	var line_x := PackedFloat32Array()   # where on the field the gaps either side of him now start
	var hats_low := 0                    # of the five in the middle
	var hats_high := 0
	var hats_run := 0                    # low, or pulled and not yet turned up: every one of them is blocking for a run
	var sliding := 0                     # stepping along the line the way most of the five are going, without dropping back
	var run_t := -1.0                    # when the line first showed run (see `shows_run`), and when pass; -1 = not yet
	var pass_t := -1.0
	var line_flow := 0.0                 # how far the five have gone along the line between them, pullers left out
	var pull_side := 0                   # the way the pullers have gone
	var pull_n := 0                      # and how many
	var releases := 0                    # of the five: set back to pass block, now upfield with nobody on them
	var first_side := 0                  # the way the back's first step went
	var flow_side := 0                   # the way he is going now
	var flow: int = Flow.NONE
	var flow_shape: int = Flow.NONE      # the same without SPLIT: how he is running, whatever the rest shows
	var back_x := 0.0                    # where the back is on the field,
	var back_z := 0.0
	var point_x := 0.0                   # and where across it he is heading
	var mesh := false                    # the quarterback and another man are at an exchange
	var mesh_end_t := -1.0               # when the last one broke up; -1 = none has
	var mesh_man := -1                   # who went to him for it, by place in the offense, while nobody can tell who has it; -1 = nobody
	var ball_hidden := false             # nobody can tell who has it
	var ball_with: int = Held.NONE       # who was last seen with it
	var ball_man := -1                   # and which man, by his place in the offense; -1 = nobody
	var give_t := -1.0                   # when it was first seen with somebody other than the quarterback
	var qb_drop := 0.0                   # how far behind the line the quarterback is,
	var qb_x := 0.0                      # and where across the field
	var block := PackedByteArray()       # each defender: a Block
	var block_side := PackedInt32Array() # the way that block is working
	var block_by := PackedInt32Array()   # who is on him or coming for him, by place in the offense; -1 = nobody
	var kick := PackedByteArray()        # 1 when that man has come round from along the line
	var looks := PackedByteArray()       # each offensive player: 1 while he looks to be blocking

	## True when the line is blocking for a run as far as anybody can see:
	## three of the five have fired out or pulled, or three are stepping the
	## same way along the line. A reach block shows only as the second.
	func shows_run() -> bool:
		return hats_run >= RunKeys.HATS_TO_SHOW or sliding >= RunKeys.HATS_TO_SHOW

	## True when three of the five have set to pass block and the line is not
	## showing run as well.
	func shows_pass() -> bool:
		return hats_high >= RunKeys.HATS_TO_SHOW and not shows_run()

	## Everything in it, in a fixed order: two pictures are the same when these are.
	func values() -> Array:
		return [
			t, hat, pull, climb, lat, fwd, line_x, hats_low, hats_high, hats_run, sliding, run_t, pass_t,
			line_flow, pull_side, pull_n, releases, first_side, flow_side, flow, flow_shape,
			back_x, back_z, point_x, mesh, mesh_end_t, mesh_man, ball_hidden, ball_with, ball_man, give_t,
			qb_drop, qb_x, block, block_side, block_by, kick, looks,
		]

	func size_for(linemen: int, defenders: int, offense: int) -> void:
		hat.resize(linemen)
		pull.resize(linemen)
		climb.resize(linemen)
		lat.resize(linemen)
		fwd.resize(linemen)
		line_x.resize(linemen)
		block.resize(defenders)
		block_side.resize(defenders)
		block_by.resize(defenders)
		kick.resize(defenders)
		looks.resize(offense)


var line: Array[Player] = []         # the men on the line, from the offense's left
var slot := PackedInt32Array()       # each one's place: 0 the center, 1 and 2 the guard and tackle on the right, 3 and 4 tight ends; negative on the left
var back: Player = null              # the deepest man in the backfield, if anybody is there
var ball_x := 0.0
var los_z := 0.0

var _off: Array[Player] = []
var _def: Array[Player] = []
var _off_at := {}                    # Player -> his place in `_off`
var _def_at := {}
var _line_at := {}                   # Player -> his place in `line`
var _line_i := PackedInt32Array()    # each lineman's place in `_off`
var _on_line := PackedByteArray()    # each offensive player: 1 if he is one of them
var _by_slot := {}                   # slot -> place in `line`
var _qb_i := -1
var _back_i := -1
var _o_from := PackedVector3Array()  # where everybody stood at the snap
var _d_from := PackedVector3Array()
var _op := PackedVector3Array()      # where everybody is this tick, and how he is moving
var _ov := PackedVector3Array()
var _dp := PackedVector3Array()
var _dv := PackedVector3Array()
var _key := PackedInt32Array()       # each defender: the lineman he watches, by place in `line`; -1 = none
var _out := PackedInt32Array()       # each defender: which way is outside for him; 0 = head up on the ball
var _coming := PackedInt32Array()    # each defender: the free blocker coming for him
var _coming_d := PackedFloat32Array()
var _coming_n := PackedInt32Array()
var _hat := PackedByteArray()
var _pulled := PackedInt32Array()
var _has_set := PackedByteArray()
var _gave := PackedByteArray()       # each lineman: 1 once he has given ground with nobody on him
var _was_held := PackedByteArray()
var _run_t := -1.0
var _pass_t := -1.0
var _first_side := 0
var _first_seen := false
var _flow_side := 0
var _mesh := false
var _mesh_man := -1
var _mesh_end_t := -1.0
var _ball_with: int = Held.NONE
var _ball_man := -1
var _give_t := -1.0
var _ring: Array[Sample] = []
var _head := 0
var _count := 0
var _step := 1.0 / 60.0


func _init() -> void:
	for i in SLOTS:
		_ring.append(Sample.new())


## The ball is snapped: notes where everybody stands, who the line is and who
## each defender near it has in front of him. Call it once the teams are set,
## before anybody has moved.
func start(g: FootballMatch) -> void:
	_off = g.offense
	_def = g.defense
	ball_x = g.ball_x
	los_z = g.los_z
	_off_at.clear()
	_def_at.clear()
	_line_at.clear()
	_by_slot.clear()
	line.clear()
	_qb_i = -1
	_back_i = -1
	back = null
	var n := _off.size()
	var m := _def.size()
	_o_from.resize(n)
	_op.resize(n)
	_ov.resize(n)
	_on_line.resize(n)
	_d_from.resize(m)
	_dp.resize(m)
	_dv.resize(m)
	_key.resize(m)
	_out.resize(m)
	_coming.resize(m)
	_coming_d.resize(m)
	_coming_n.resize(m)

	# The line is whoever is up on the ball and close to it; the back is the
	# deepest man behind them.
	var on: Array[int] = []
	var deepest := BACK_DEEP
	for i in n:
		var o := _off[i]
		_off_at[o] = i
		_o_from[i] = o.position
		_on_line[i] = 0
		if o == g.qb:
			_qb_i = i
			continue
		var deep := o.position.z - los_z
		var wide := absf(o.position.x - ball_x)
		if deep <= LINE_DEEP and wide <= Formations.ATTACHED_X:
			on.append(i)
			_on_line[i] = 1
		elif deep > deepest and wide <= BACK_WIDE:
			deepest = deep
			_back_i = i
	if _back_i >= 0:
		back = _off[_back_i]
	on.sort_custom(func(a: int, b: int) -> bool: return _o_from[a].x < _o_from[b].x)
	var mid := 0
	for k in on.size():
		if absf(_o_from[on[k]].x - ball_x) < absf(_o_from[on[mid]].x - ball_x):
			mid = k
	_line_i.resize(on.size())
	slot.resize(on.size())
	for k in on.size():
		_line_i[k] = on[k]
		slot[k] = k - mid
		_by_slot[k - mid] = k
		line.append(_off[on[k]])
		_line_at[_off[on[k]]] = k
	_hat.resize(on.size())
	_hat.fill(Hat.NONE)
	_pulled.resize(on.size())
	_pulled.fill(0)
	_has_set.resize(on.size())
	_has_set.fill(0)
	_gave.resize(on.size())
	_gave.fill(0)
	_was_held.resize(on.size())
	_was_held.fill(0)

	# A defender near the line watches the lineman nearest him along it.
	for j in m:
		var d := _def[j]
		_def_at[d] = j
		_d_from[j] = d.position
		var off_ball := d.position.x - ball_x
		_out[j] = 0 if absf(off_ball) < HEAD_UP else (1 if off_ball > 0.0 else -1)
		_key[j] = -1
		if los_z - d.position.z > KEY_DEPTH:
			continue
		var near := KEY_WIDE
		for k in on.size():
			var away := absf(_o_from[on[k]].x - d.position.x)
			if away < near:
				near = away
				_key[j] = k

	_run_t = -1.0
	_pass_t = -1.0
	_first_side = 0
	_first_seen = false
	_flow_side = 0
	_mesh = false
	_mesh_man = -1
	_mesh_end_t = -1.0
	_ball_with = Held.NONE
	_ball_man = -1
	_give_t = -1.0
	for s: Sample in _ring:
		s.size_for(on.size(), m, n)
	_head = 0
	_count = 1
	_take(g, _ring[0])


## Takes this tick's picture. Call it once a tick while the play is live.
func sample(g: FootballMatch, dt: float) -> void:
	if _off.is_empty():
		return
	if dt > 0.0:
		_step = dt
	if g.time - _ring[_head].t >= MIN_STEP:
		_head = (_head + 1) % SLOTS
		_count = mini(_count + 1, SLOTS)
	_take(g, _ring[_head])


## The newest picture.
func now() -> Sample:
	return _ring[_head]


## The picture as it was at `t` seconds after the snap: the newest one that is
## no newer than that. Nothing older than BUFFER_T is kept, so asking for
## further back gives the oldest there is; asking for before the snap gives
## the snap. It belongs to this object and is written over later: read it,
## do not keep it.
func at(t: float) -> Sample:
	var newest := _ring[_head]
	var want := maxf(t, newest.t - BUFFER_T)
	if _count <= 1 or want >= newest.t:
		return newest
	var last := _count - 1
	var ago := mini(int((newest.t - want) / _step), last)
	while ago < last and _ring[posmod(_head - ago, SLOTS)].t > want:
		ago += 1
	while ago > 0 and _ring[posmod(_head - ago + 1, SLOTS)].t <= want:
		ago -= 1
	return _ring[posmod(_head - ago, SLOTS)]


## A defender's place in the per-defender arrays of a picture, or -1.
func def_index(d: Player) -> int:
	return _def_at[d] if _def_at.has(d) else -1


## An offensive player's place in `looks`, and what `block_by` and `ball_man` count in; or -1.
func off_index(o: Player) -> int:
	return _off_at[o] if _off_at.has(o) else -1


## A lineman's place in the per-lineman arrays, or -1 for anybody else.
func line_index(o: Player) -> int:
	return _line_at[o] if _line_at.has(o) else -1


## The lineman a defender has in front of him, by his place in `line`; -1 for
## a man too deep or too wide to have one.
func key_of(d: Player) -> int:
	var j := def_index(d)
	return _key[j] if j >= 0 else -1


## The offensive player counted as `i` in `block_by` and `ball_man`.
func man(i: int) -> Player:
	return _off[i] if i >= 0 and i < _off.size() else null


## How this defender is being blocked, in the newest picture or in `s`.
func block_on(d: Player, s: Sample = null) -> int:
	var j := def_index(d)
	if s == null:
		s = _ring[_head]
	return s.block[j] if j >= 0 and j < s.block.size() else Block.NONE


## Which way that block is working: the side of him his blocker is trying to
## get to, so the side the ball is meant to go. 0 = straight at him.
func block_side(d: Player, s: Sample = null) -> int:
	var j := def_index(d)
	if s == null:
		s = _ring[_head]
	return s.block_side[j] if j >= 0 and j < s.block_side.size() else 0


## True when the man on this defender, or coming for him, has come round from
## along the line: a trapper, a pulling guard or a back kicking him out.
func kicked(d: Player, s: Sample = null) -> bool:
	var j := def_index(d)
	if s == null:
		s = _ring[_head]
	return j >= 0 and j < s.kick.size() and s.kick[j] == 1


## True while this offensive player looks to be blocking and not going out
## for a pass: somebody has hold of him, or he is still near the line and slow
## well after the snap.
func blocking_look(r: Player, s: Sample = null) -> bool:
	var i := off_index(r)
	if s == null:
		s = _ring[_head]
	return i >= 0 and i < s.looks.size() and s.looks[i] == 1


## Where across the field a gap is now (or was, in `s`): halfway between the
## two linemen either side of it, wherever they have got to. A puller's place
## is still where he lined up, since the hole he left is. Outside the last
## man it is a fixed step beyond him; 0 is the center himself.
func gap_x_now(gap: int, s: Sample = null) -> float:
	if s == null:
		s = _ring[_head]
	var side := 1 if gap > 0 else -1
	var n := absi(gap)
	if gap == 0:
		return _slot_x(s, 0, ball_x)
	var guard := _slot_x(s, side, ball_x + side * 1.4)
	var tackle := _slot_x(s, side * 2, ball_x + side * 2.8)
	var end := _by_slot.has(side * 3)
	match n:
		1:
			return (_slot_x(s, 0, ball_x) + guard) * 0.5
		2:
			return (guard + tackle) * 0.5
		3:
			return (tackle + _slot_x(s, side * 3, 0.0)) * 0.5 if end else tackle + side * EDGE_OUT
		4:
			return _slot_x(s, side * 3, 0.0) + side * TIGHT_END_OUT if end else tackle + side * NO_TIGHT_END_OUT
	var last := tackle
	for k: int in [3, 4]:
		if _by_slot.has(side * k):
			last = _slot_x(s, side * k, last)
	return side * maxf(side * ball_x + WIDE_X, side * last + WIDE_OUT)


func _slot_x(s: Sample, at_slot: int, otherwise: float) -> float:
	if not _by_slot.has(at_slot):
		return otherwise
	var k: int = _by_slot[at_slot]
	return s.line_x[k] if k < s.line_x.size() else otherwise


func _take(g: FootballMatch, s: Sample) -> void:
	var t := g.time
	s.t = t
	for i in _off.size():
		_op[i] = _off[i].position
		_ov[i] = _off[i].vel
	for j in _def.size():
		_dp[j] = _def[j].position
		_dv[j] = _def[j].vel
	_see_line(s, t)
	_see_ball(g, s, t)
	_see_back(s, t)
	_see_blocks(s)


## The linemen: hats, pullers, who is climbing, and where the gaps have got to.
func _see_line(s: Sample, t: float) -> void:
	var low := 0
	var high := 0
	var run := 0
	var gone := 0.0
	var stayed := 0
	var pull_sum := 0
	var pull_ends := 0
	var pull_n := 0
	var releases := 0
	for k in _line_i.size():
		var i := _line_i[k]
		var p := _op[i]
		var v := _ov[i]
		var from := _o_from[i]
		var fwd := from.z - p.z
		var lat := p.x - from.x
		var held := _off[i].engaged_with != null
		var five := absi(slot[k]) <= 2
		# A puller drops off the line and goes along behind it, where a man
		# setting to pass block goes straight back.
		var away := -fwd
		var quick := absf(v.x) > PULL_SPEED and absf(v.x) > absf(v.z) * PULL_FLAT
		if not held and away > PULL_BACK and quick and absf(lat) > away * PULL_ALONG and _pulled[k] == 0:
			_pulled[k] = _sign(lat) if absf(lat) > 0.3 else _sign(v.x)
			_has_set[k] = 0
		# A hat is what a man shows by himself. Firing out, his momentum takes
		# him across the ball; a man who is going to pass block never comes
		# that far, and either goes straight back or sits and takes his man on
		# where he stands. Once somebody has hold of him only ground he wins
		# says anything new: being walked back looks the same either way.
		var h := _hat[k]
		var first := held and _was_held[k] == 0
		_was_held[k] = 1 if held else 0
		if _pulled[k] != 0 and fwd < PULL_OVER:
			h = Hat.NONE
		elif fwd > HAT_FIRE:
			h = Hat.LOW
		elif not held or first:
			if fwd - v.z * HAT_LEAD > HAT_FIRE:
				h = Hat.LOW
			elif not held:
				if (v.z > HAT_SET_SPEED and absf(v.x) < v.z * SET_STRAIGHT) or (away > HAT_SET and absf(lat) < away * SET_STRAIGHT):
					h = Hat.HIGH
			elif h == Hat.NONE and absf(v.x) < SAT_SLIDE:
				h = Hat.HIGH
		_hat[k] = h
		if h == Hat.HIGH:
			_has_set[k] = 1
		if not held and away > HAT_SET:
			_gave[k] = 1
		s.hat[k] = h
		s.pull[k] = _pulled[k]
		s.climb[k] = 1 if fwd > CLIMB_FWD and not held else 0
		s.lat[k] = lat
		s.fwd[k] = fwd
		s.line_x[k] = from.x if _pulled[k] != 0 else clampf(p.x, from.x - GAP_DRIFT, from.x + GAP_DRIFT)
		if _pulled[k] != 0:
			pull_n += 1
			if five:
				pull_sum += _pulled[k]
			else:
				pull_ends += _pulled[k]
		if not five:
			continue
		if h == Hat.LOW:
			low += 1
			run += 1
		elif h == Hat.HIGH:
			high += 1
		elif _pulled[k] != 0:
			run += 1
		if _pulled[k] == 0:
			gone += lat
			stayed += 1
		if _has_set[k] == 1 and not held and fwd > RELEASE_FWD:
			releases += 1
	s.hats_low = low
	s.hats_high = high
	s.hats_run = run
	s.line_flow = gone / stayed if stayed > 0 else 0.0
	var way := _sign(s.line_flow)
	var sliding := 0
	if way != 0:
		for k in _line_i.size():
			if absi(slot[k]) <= 2 and _pulled[k] == 0 and s.lat[k] * way > SLIDE_LAT and s.fwd[k] > -SLIDE_BACK:
				sliding += 1
	s.sliding = sliding
	if _run_t < 0.0 and s.shows_run():
		_run_t = t
	if _pass_t < 0.0 and s.shows_pass():
		_pass_t = t
	s.run_t = _run_t
	s.pass_t = _pass_t
	# A guard or tackle pulling says more than a tight end coming off the
	# end of the line, who may only be chasing a rusher round the corner.
	s.pull_side = _sign(float(pull_sum)) if pull_sum != 0 else _sign(float(pull_ends))
	s.pull_n = pull_n
	s.releases = releases


## The exchange, and who is seen with the ball. While the quarterback and
## another man are together, and for a moment after they part, nobody can
## tell which of them has it: the last thing seen stands until then.
func _see_ball(g: FootballMatch, s: Sample, t: float) -> void:
	var has: Player = g.ball.holder
	var has_i := -1
	if has != null and _off_at.has(has):
		has_i = _off_at[has]
	var near := -1
	if _qb_i >= 0:
		var q := _op[_qb_i]
		var q_moved := _flat(q, _o_from[_qb_i]) > MESH_MOVED
		var best := MESH_DIST
		for i in _off.size():
			if i == _qb_i or _on_line[i] == 1:
				continue
			var apart := _flat(q, _op[i])
			if apart < best and (q_moved or _flat(_op[i], _o_from[i]) > MESH_MOVED):
				best = apart
				near = i
	var together := near >= 0 and has_i >= 0 and (has_i == _qb_i or has_i == near)
	if together:
		_mesh_man = near
	elif _mesh:
		_mesh_end_t = t
	_mesh = together
	var hidden := _mesh or (_mesh_end_t >= 0.0 and t - _mesh_end_t < MESH_HIDE)
	if not hidden:
		_mesh_man = -1
		_ball_man = has_i
		_ball_with = Held.NONE if has_i < 0 else (Held.QB if has_i == _qb_i else Held.BACK)
		if _ball_with == Held.BACK and _give_t < 0.0:
			_give_t = t
	s.mesh = _mesh
	s.mesh_end_t = _mesh_end_t
	s.mesh_man = _mesh_man
	s.ball_hidden = hidden
	s.ball_with = _ball_with
	s.ball_man = _ball_man
	s.give_t = _give_t
	if _qb_i >= 0:
		s.qb_drop = _op[_qb_i].z - los_z
		s.qb_x = _op[_qb_i].x


## The back: which way his first step went, which way he is going now and how.
func _see_back(s: Sample, t: float) -> void:
	if _back_i < 0:
		s.first_side = 0
		s.flow_side = 0
		s.flow = Flow.NONE
		s.flow_shape = Flow.NONE
		s.back_x = ball_x
		s.back_z = los_z
		s.point_x = ball_x
		_see_looks(s, t)
		return
	var p := _op[_back_i]
	var v := _ov[_back_i]
	var speed := Vector2(v.x, v.z).length()
	var across := absf(v.x)
	if speed < FLOW_MIN:
		_flow_side = 0
	elif across > SIDE_SPEED:
		_flow_side = _sign(v.x)
	if not _first_seen and t >= FIRST_STEP_T and across > SIDE_SPEED:
		_first_seen = true
		_first_side = _sign(v.x)
	var shape: int = Flow.NONE
	if speed >= FLOW_MIN:
		var side := 1 if p.x >= ball_x else -1
		var tackle := _slot_x(s, side * 2, ball_x + side * 2.8)
		if across >= speed * FLOW_FAST or (p.x - tackle) * side > 0.0:
			shape = Flow.FAST
		elif across < speed * FLOW_TIGHT:
			shape = Flow.TIGHT
		else:
			shape = Flow.FULL
	# Going against his own first step, or against the pullers, is only
	# misdirection while he is still behind the line: past it he is just running.
	var split := _flow_side != 0 and p.z > los_z and ((_first_side != 0 and _first_side != _flow_side) or (s.pull_side != 0 and s.pull_side != _flow_side))
	s.first_side = _first_side
	s.flow_side = _flow_side
	s.flow_shape = shape
	s.flow = Flow.SPLIT if split else shape
	s.back_x = p.x
	s.back_z = p.z
	s.point_x = p.x + v.x * 0.5
	_see_looks(s, t)


## Which men off the line look to be blocking: held by a defender, or still
## near the line and slow well after the snap. Never the man seen with the ball.
func _see_looks(s: Sample, t: float) -> void:
	for i in _off.size():
		var look := 0
		if i != _qb_i and i != _ball_man:
			if _off[i].engaged_with != null:
				look = 1
			elif t > LOOK_T and los_z - _op[i].z < LOOK_DEPTH and Vector2(_ov[i].x, _ov[i].z).length() < LOOK_SPEED:
				look = 1
		s.looks[i] = look


## How each defender is being blocked. A man with a blocker's hands on him is
## judged by that blocker; one with a free blocker coming at him by that one;
## anybody else by what the lineman he lined up over has done.
func _see_blocks(s: Sample) -> void:
	var m := _def.size()
	for j in m:
		_coming[j] = -1
		_coming_d[j] = CLOSE_R
		_coming_n[j] = 0
	# Each free blocker is coming for one man at most: the nearest he is
	# closing on. Whoever might have the ball is not blocking anybody.
	for i in _off.size():
		if i == _qb_i or i == _ball_man or i == _mesh_man or _off[i].engaged_with != null:
			continue
		var p := _op[i]
		var v := _ov[i]
		var whom := -1
		var near := CLOSE_R
		for j in m:
			var dx := _dp[j].x - p.x
			var dz := _dp[j].z - p.z
			if absf(dx) >= near or absf(dz) >= near or dz > GONE_BY:
				continue
			var apart := sqrt(dx * dx + dz * dz)
			if apart >= near:
				continue
			# He has to be coming at him: a man going by is not his blocker.
			if ((v.x - _dv[j].x) * dx + (v.z - _dv[j].z) * dz) < CLOSE_SPEED * apart:
				continue
			# A defender out wide or deep is only blocked by somebody who has
			# all but got his hands on him or plainly is not out for a pass.
			if apart > HANDS and _key[j] < 0 and s.looks[i] == 0:
				continue
			near = apart
			whom = j
		if whom < 0:
			continue
		if near <= HANDS:
			_coming_n[whom] += 1
		if near < _coming_d[whom]:
			_coming_d[whom] = near
			_coming[whom] = i
	for j in m:
		var d := _def[j]
		var on: Player = d.engaged_with
		var by := -1
		if on != null and _off_at.has(on):
			by = _off_at[on]
		var doubled := false
		if by >= 0:
			doubled = d.helper != null or _coming_n[j] >= 1
		else:
			by = _coming[j]
			doubled = _coming_n[j] >= 2
		s.block_by[j] = by
		s.kick[j] = 0
		s.block_side[j] = 0
		if by >= 0:
			s.block[j] = _judge(s, j, by)
			if doubled:
				s.block[j] = Block.DOUBLE
			continue
		# Nobody on him and nobody coming: what has the man over him done?
		var k := _key[j]
		var what: int = Block.NONE
		if k >= 0:
			var i := _line_i[k]
			if _pulled[k] != 0:
				what = Block.PULL
				s.block_side[j] = _pulled[k]
			elif _hat[k] == Hat.HIGH:
				what = Block.PASS_SET
			elif _hat[k] == Hat.LOW and (_off[i].engaged_with != null or _dp[j].z - _op[i].z > GONE_BY or _flat(_op[i], _dp[j]) > KEY_GONE):
				what = Block.VACATE
				s.block_side[j] = _sign(_op[i].x - _dp[j].x)
		s.block[j] = what


## One blocker on one defender: where the blocker started from, which way he
## has stepped and which side of his man he has got to say what he is at.
## The side written down is the one the ball is meant to go: outside a reach,
## inside a cutoff, outside a man who came down, and inside one who came
## round to turn the defender out.
func _judge(s: Sample, j: int, i: int) -> int:
	var from := _o_from[i].x - _d_from[j].x      # where he came from, as the defender stood
	var stepped := _op[i].x - _o_from[i].x
	var beside := _op[i].x - _dp[j].x            # where he is now, off the defender
	var out := _out[j]
	# The side he is working to is the one he has gained on his man since
	# the snap, whichever of them did the moving.
	var way := 0
	if absf(beside - from) > WORK_SIDE:
		way = _sign(beside - from)
	# A lineman who set, or gave ground before anybody got to him and never
	# fired out, is pass blocking whichever way he slides. A puller gives
	# ground too, but he is going somewhere.
	var round := false
	if _on_line[i] == 1:
		var k: int = _line_at[_off[i]]
		if _hat[k] == Hat.HIGH or (_gave[k] == 1 and _hat[k] != Hat.LOW and _pulled[k] == 0):
			return Block.PASS_SET
		# The man he lined up over is in front of him wherever he has been.
		if _key[j] < 0:
			round = _pulled[k] != 0
		else:
			round = absi(k - _key[j]) >= KICK_PLACES or (_pulled[k] != 0 and k != _key[j])
	else:
		round = absf(from) > KICK_FROM
	if los_z - _d_from[j].z > UP_FRONT:
		# Off the line nobody is turned out or pinned inside: a blocker gets
		# to one side of him or he does not, unless he is cracked from out wide.
		s.kick[j] = 1 if round and _on_line[i] == 1 and _pulled[_line_at[_off[i]]] != 0 else 0
		if _on_line[i] == 0 and absf(from) > KICK_FROM and stepped * from < 0.0 and from * out >= 0.0:
			s.block_side[j] = _sign(from)
			return Block.DOWN
		s.block_side[j] = way
		if way == 0:
			return Block.BASE
		return Block.CUTOFF if way == -out else Block.REACH
	if out == 0:
		# Head up on the ball: either side of him is outside.
		if absf(from) > FROM_OUTSIDE:
			s.kick[j] = 1 if round else 0
			s.block_side[j] = _sign(from)
			return Block.DOWN
		s.block_side[j] = way
		return Block.REACH if way != 0 else Block.BASE
	if from * out > FROM_OUTSIDE and stepped * out < 0.0:
		# With the back going the other way and nobody pulling round behind
		# it, a man coming down is only sealing him off from the chase.
		if s.flow_side == -out and s.pull_side != out:
			s.block_side[j] = -out
			return Block.CUTOFF
		s.block_side[j] = out
		return Block.DOWN
	if round and from * out < 0.0:
		# Round from inside: he is there to turn him out, unless he has got
		# all the way to his outside shoulder.
		s.kick[j] = 1
		if beside * out > WORK_SIDE:
			s.block_side[j] = out
			return Block.REACH
		s.block_side[j] = -out
		return Block.BASE
	s.block_side[j] = way
	if way == out:
		return Block.REACH
	if way == -out:
		return Block.CUTOFF
	return Block.BASE


static func _sign(x: float) -> int:
	return 1 if x > 0.0 else (-1 if x < 0.0 else 0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
