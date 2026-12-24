class_name DefenderBrain
extends Brain
## Every defender: pass rush, man coverage or zone coverage, plus the shared
## reactions (break on a thrown ball, come up against the run, pursue).

enum Kind { RUSH, MAN, ZONE }
## Pass-rush moves: through him, around him, over him, under him.
enum Rush { BULL, SPEED, SWIM, RIP }

const RUSH_NAMES := ["bull rush", "speed rush", "swim move", "rip move"]
## How hard each move drives a blocker back while he is tied up with him.
const DRIVE := {Rush.BULL: 1.35, Rush.SPEED: 0.9, Rush.SWIM: 0.85, Rush.RIP: 1.05}

## Yards beyond what he can cover before the ball lands that a deep zone
## defender still breaks from: if he cannot play the ball he is there to tackle.
const DEEP_BREAK := 8.0
const ZONE_PAR := 78.0           # an ordinary zone coverage rating
## A vertical hook: how far past the line a receiver is when he has shown he is
## going deep, and how far when he is too deep to be let go again.
const CARRY_FROM := 4.0
const CARRY_KEEP := 12.0
const LET_GO := 0.35             # seconds to see that he has broken his route off

## A cut holds a man-to-man defender up for a moment: this long when his man
## coverage equals the receiver's route running, and this much more or less for
## each point between them.
const CUT_FOOL := 0.05
const CUT_FOOL_STEP := 0.005
const CUT_FOOL_MAX := 0.22

const LB_STEP := 1.3             # yards a second a linebacker steps up at while he reads
const LB_FLOW := 4.2             # along the line, once he has seen which way a run is going
const LB_FILL := 2.6             # and up to it
const TRAIL := 0.4               # how long the end away from a run waits before he chases it
const EDGE := 0.3                # and how long the end it is coming to holds his ground
const DB_PEDAL := 3.6            # and a defensive back gives ground at

## Choosing a pass-rush move: how much the day's luck can be worth next to
## his skill with it, and how much of what the man across from him is short
## of counts as well.
const MOVE_LUCK := 18.0
const MOVE_SUITS := 0.5
## What an ordinary lineman has against each move (BlockSystem.answer_to).
const ORDINARY_ANSWER := {Rush.BULL: 90.0, Rush.SPEED: 76.0, Rush.SWIM: 78.5, Rush.RIP: 87.5}
const PASS_RUSH_SHARE := 0.25    # how much of any move is plain pass-rush ability

## Pursuit: the angle he takes to a man with the ball. The best look again at
## where the runner is going this often, and everybody else later by this much
## for each point of pursuit short of 99. From a distance a poor pursuer leads
## him by too little, down to this share of the right lead at POOR_PURSUIT:
## he chases the man where a good one cuts him off.
const PURSUE_LOOK := 0.10
const PURSUE_LOOK_STEP := 0.004
const PURSUE_LEAD := 0.6
const POOR_PURSUIT := 40.0
## Up close it is the other way about. Beyond TAKE_ANGLE yards he is running
## to cut the man off; inside BREAK_DOWN he should have come to balance in
## front of him, and the best aim only this share of the way to where the two
## would have met, so a cut does not leave them running past the play. A poor
## pursuer never breaks down at all.
const TAKE_ANGLE := 6.0
const BREAK_DOWN := 2.5
const BALANCE := 0.3

## Press coverage. A man-to-man defender this close to the line, and this
## nearly head up on his man, jams him as he comes off it.
const PRESS_DEPTH := 2.5
const PRESS_WIDTH := 1.5
const JAM_REACH := 1.1           # yards: he gets his hands on him inside this
const JAM_WINDOW := 1.2          # seconds after the snap that a jam is still on
const JAM_EVEN := 0.5            # the chance it lands when the two are a match,
const JAM_STEP := 0.012          # what each rating point between them is worth,
const JAM_STRENGTH := 0.25       # and how much either man's strength counts next to his technique
const JAM_HOLD := 0.4            # seconds a jam holds an even match up,
const JAM_HOLD_STEP := 0.006     # and more or less for each point
const JAM_BEATEN := 0.28         # seconds a missed jam leaves an even match flat-footed,
const JAM_BEATEN_STEP := 0.004   # and more or less for each point

var kind: int = Kind.RUSH
var read_steps := 0.0        # coverage only: seconds after the snap spent on his read steps
var broke := false           # he has shown his break on this ball or this runner
var man: Player = null
var landmark := Vector3.ZERO
var deep := false
var radius := 6.0
var max_depth := 0.0         # deep zone only: how far downfield he will go (0 = no limit)
var carry := false           # short zone only: a vertical hook (see _pick_up)
var carrying: Player = null  # the receiver he has turned and run with
var off_t := 0.0             # how long that receiver has not been going upfield
var gap := 0                 # rush only: the gap he is responsible for (RushFront)
var tech := ""               # rush only: where he lines up on the line
var rush: int = Rush.BULL    # rush only: the move he is using
var countered := false       # he has already gone to a second move
var through := false         # he is past the line
var zone_empty := false      # short zone only: nobody is in it to cover
var contain_delay := 0.4     # seconds to see that the quarterback is loose
var pressing := false        # man coverage only: he is up on his man and means to jam him
var jam_roll := 0.5          # where that jam falls, from sure (0) to hopeless (1): set at the snap
var chasing: Player = null   # the man he last took an angle to,
var look_at := -1.0          # when he looks again at where that man is going,
var lead := Vector3.ZERO     # and where they would meet, from the man, for each yard between them

## His two numbers for reading this play, each from 0 to 1, set at the snap:
## how quick his read is today, and how likely he is to read it wrong.
var u_read := 0.5
var u_err := 0.5

## An option play has left him alone and is reading him (set at the snap).
var option_key := false
var plays_qb := false        # he has made up his mind to take the quarterback, not the back
var shows_at := 0.4          # and this is when it shows

var read_delay := 0.4        # seconds to recognise a real run
var bite_until := -1.0       # play action: fooled until this time
var seen_vel := Vector3.ZERO
var air_t := 0.0
var cuts_seen := 0           # how many of his man's cuts he has reacted to
var fooled_t := 0.0          # still going the way his man was before the cut
var breaking := false        # deep zone only: he has committed to this pass


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	p.steps = ""
	var ball := g.ball
	var holder := ball.holder

	if p.engaged_with != null:
		# Fight through the block toward the ball.
		var tgt := g.protect_point()
		if kind == Kind.RUSH and gap != 0 and not g.is_run_context():
			tgt += _lane(p, g)
		p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()
		p.face_dir = p.want_vel
		return

	# 1. Ball in the air.
	if ball.state == Ball.S.PASS:
		air_t += dt
		var react := break_time(p)
		if kind == Kind.RUSH:
			p.want_vel = Steering.arrive(p.position, ball.land_point, p.top_speed() * 0.7)
			return
		if air_t < react and kind == Kind.ZONE and CatchResolver.passes_near(p, ball):
			# He is looking right at a throw coming his way: he holds his
			# ground while he reads it, rather than run out of its path.
			p.want_vel = Vector3.ZERO
			p.face_dir = Steering.flat(ball.position - p.position)
			return
		if air_t >= react:
			# Get in front of it if he can; otherwise go where it is coming down.
			var cut := CatchResolver.cut_off(p, ball)
			if not cut.is_empty():
				breaking = kind == Kind.ZONE and deep
				p.want_vel = CatchResolver.cut_velocity(p, cut)
				p.face_dir = Steering.flat(ball.position - p.position)
				_show_break(p)
				return
			var mine := (kind == Kind.MAN and man == ball.target) or (carrying != null and carrying == ball.target)
			var reach := 3.0 + p.top_speed() * ball.time_left()
			var deep_zone := kind == Kind.ZONE and deep
			if deep_zone:
				reach += DEEP_BREAK
			if mine or breaking or FieldGeo.hdist(p.position, ball.land_point) < reach:
				breaking = deep_zone
				var to := Steering.flat(ball.land_point - p.position)
				p.want_vel = to.normalized() * p.top_speed() if to.length() > 0.3 else Vector3.ZERO
				_show_break(p)
				return
	else:
		air_t = 0.0
		breaking = false

	# 2. An option is reading him: he takes one of them.
	if option_key and g.option_open():
		_play_option(p, g)
		return
	if g.kept and g.phase == FootballMatch.Phase.QB and fooled(p, g):
		_pursue(p, g.runner, g)
		return
	# Somebody is running with it.
	if holder != null and holder.is_offense and g.run_declared_at >= 0.0:
		var delay := _run_delay(p, g)
		if fooled(p, g):
			_pursue(p, _other_man(g, holder), g)
			return
		if g.option_open() and _is_backer(p) and g.play.option.get("kind", "") == "pitch":
			# Inside out: between the two of them until one is out of it.
			if g.time >= g.run_declared_at + delay:
				var man: Player = g.off_by_role[g.play.option["pitch"]]
				var at := holder.position.lerp(man.position, 0.4) + holder.vel * 0.6
				at.z = minf(at.z, g.los_z - 1.0)
				p.want_vel = Steering.flat(at - p.position).normalized() * p.top_speed()
				return
		elif g.option_open() and _has_pitch(p, g):
			_pursue(p, g.off_by_role[g.play.option["pitch"]], g)
			return
		if g.time >= g.run_declared_at + delay:
			_pursue(p, holder, g)
			_show_break(p)
			return

	# 3. Play-action: step up as if it were a run.
	if g.time < bite_until and kind == Kind.RUSH:
		# He squeezes down the line after the back he thinks has it.
		var at := Vector3(lerpf(p.start_pos.x, g.ball_x, 0.5), 0.0, g.los_z + 0.5)
		p.want_vel = Steering.arrive(p.position, at, p.top_speed() * 0.7)
		return
	if g.time < bite_until:
		var up := Vector3(p.position.x * 0.8 + g.ball_x * 0.2, 0.0, g.los_z - 1.5)
		var hurry := 0.6
		if g.play.kind == "rpo" and p != g.reader:
			# Only the man being read is caught between the two. The rest come
			# up to where they can still play either.
			up.z = g.los_z - 3.8
			hurry = 0.4
		p.want_vel = Steering.arrive(p.position, up, p.top_speed() * hurry)
		p.face_dir = Vector3(0, 0, 1)
		return

	# 4. The assignment, after his read steps.
	# A linebacker who sees the line firing out keeps coming up, not dropping.
	var run_key := kind == Kind.ZONE and _is_backer(p) and g.play.kind == "run" and not g.play.pass_look
	if kind != Kind.RUSH and (g.time < read_steps or run_key):
		p.steps = "read_lb" if _is_backer(p) else "read_db"
		if kind == Kind.ZONE:
			_read_steps(p, g)
			return
	match kind:
		Kind.RUSH:
			_rush(p, g)
		Kind.MAN:
			_man(p, g, dt)
		Kind.ZONE:
			if carry:
				_pick_up(g, dt)
			if carrying != null:
				zone_empty = false
				_run_with(p, g, dt, carrying)
			else:
				_zone(p, g)


## True for the end man on the side a drawn-up run is going away from. He has to
## see that nobody is coming back round him before he can chase.
func _trails(p: Player, g: FootballMatch) -> bool:
	return g.play.guided and kind == Kind.RUSH and not option_key and absi(gap) >= RushFront.EDGE_GAP and signf(gap) != signf(g.run_aim_x)


## True for the end man on the side a drawn-up run is coming to: he makes sure
## it does not get outside him before he goes in after it.
func _sets_edge(g: FootballMatch) -> bool:
	return g.play.guided and kind == Kind.RUSH and not option_key and absi(gap) >= RushFront.EDGE_GAP and signf(gap) == signf(g.run_aim_x)


## Seconds from a runner having the ball to this man going after him.
func _run_delay(p: Player, g: FootballMatch) -> float:
	if g.run_declared_fast:
		return 0.15
	if _trails(p, g):
		return TRAIL
	if _sets_edge(g):
		return EDGE
	if g.play.kind == "rpo" and _is_backer(p):
		return minf(read_delay, 0.15)       # he was coming up already
	if g.play.shows_wide():
		return read_delay * 0.45            # nothing about it is hidden
	if g.play.guided and p.role in ["FS", "SS"]:
		return read_delay * 0.6             # everybody in front of him is showing him
	return read_delay


## How long it takes a man who has taken the wrong half of an option to see it.
static func fooled_for(p: Player) -> float:
	return 0.30 + (99 - p.data.awareness) * 0.012


## True while he is still after the one who has not got it.
func fooled(p: Player, g: FootballMatch) -> bool:
	if not option_key or g.option_open():
		return false
	if g.kept and g.phase == FootballMatch.Phase.QB:
		return not plays_qb and g.time < g.kept_at + fooled_for(p)
	if g.run_declared_at < 0.0 or g.carrier == null:
		return false
	return plays_qb != (g.carrier == g.qb) and g.time < g.run_declared_at + fooled_for(p)


func _other_man(g: FootballMatch, holder: Player) -> Player:
	if holder != g.qb:
		return g.qb
	return g.off_by_role[g.play.option["pitch"]] if g.play.option["kind"] == "pitch" else g.runner


## On a pitch play a defensive back on that side leaves the quarterback to the
## others and stays with the pitch man.
func _has_pitch(p: Player, g: FootballMatch) -> bool:
	if g.play.option.get("kind", "") != "pitch" or p.role not in ["CB1", "CB2", "FS", "SS"]:
		return false
	return (p.position.x - g.qb.position.x) * signf(g.run_aim_x) > 0.0


## Left alone by an option. He shuffles down the line until he has made up his
## mind; then he goes for the back, or sits outside and waits for the
## quarterback. On a pitch play it is the quarterback or the pitch man.
func _play_option(p: Player, g: FootballMatch) -> void:
	var side := signf(p.start_pos.x - g.ball_x)
	var pitched: bool = g.play.option["kind"] == "pitch"
	if g.time < shows_at:
		p.want_vel = Vector3(-side * 0.8, 0.0, 1.0)
		p.face_dir = Steering.flat(g.qb.position - p.position)
		return
	if pitched:
		var man: Player = g.off_by_role[g.play.option["pitch"]]
		if plays_qb:
			_pursue(p, g.qb, g)
		else:
			# Out to the pitch, on the line between the two of them.
			var at := man.position.lerp(g.qb.position, 0.15) + man.vel * 0.35
			p.want_vel = Steering.flat(at - p.position).normalized() * p.top_speed()
		return
	if plays_qb:
		var at := Vector3(p.start_pos.x, 0.0, g.los_z + 1.2)
		p.want_vel = Steering.arrive(p.position, at, p.top_speed() * 0.5)
		p.face_dir = Steering.flat(g.qb.position - p.position)
	else:
		_pursue(p, g.runner, g)


static func _is_backer(p: Player) -> bool:
	return p.role in ["WLB", "MLB", "SLB"]


## True while he is playing a zone rather than a man.
func in_zone() -> bool:
	return kind == Kind.ZONE and carrying == null


## The coverage rating that counts for what this defender is doing.
static func cover_skill(p: Player) -> int:
	var b := p.brain as DefenderBrain
	return p.data.zone_coverage if b != null and b.in_zone() else p.data.man_coverage


## Seconds before he breaks on a throw. A zone defender has his eyes on the
## passer: his zone coverage counts as much as how soon he sees what the play
## is. A man with his back to the ball goes by his awareness.
func break_time(p: Player) -> float:
	if in_zone():
		return 0.10 + (99.0 - (p.data.zone_coverage + p.data.play_recognition) * 0.5) * 0.005
	return 0.10 + (99 - p.data.awareness) * 0.006


## How long a man's read steps take: one who reads plays well has seen enough
## sooner.
static func read_time(p: Player) -> float:
	return 0.16 + (99 - p.data.play_recognition) * 0.005


func cut_anim(p: Player) -> String:
	if kind == Kind.RUSH:
		return ""
	return "break_lb" if _is_backer(p) else "break_db"


## The first step onto a thrown ball or a runner, even from a standstill.
func _show_break(p: Player) -> void:
	if not broke and p.want_vel.length() > 1.0:
		broke = true
		p.plant(p.want_vel)


## His first look, eyes in the backfield: a linebacker takes short steps up, a
## defensive back pedals.
func _read_steps(p: Player, g: FootballMatch) -> void:
	p.want_vel = Vector3(0.0, 0.0, LB_STEP if _is_backer(p) else -DB_PEDAL)
	if g.play.guided and _is_backer(p) and g.time > read_steps and g.play.kind == "run":
		# The line has gone one way: he slides along with the man behind it.
		var off := g.runner.position.x + g.runner.vel.x * 0.25 - p.position.x
		p.want_vel = Vector3(clampf(off * 1.5, -LB_FLOW, LB_FLOW), 0.0, LB_FILL)
	p.face_dir = Steering.flat(g.qb.position - p.position)


## A vertical hook sits in his zone until a slot receiver or tight end on his
## side runs straight up through it, then goes with him. If the receiver breaks
## the route off short he is let go, and the defender drops back into his zone;
## past CARRY_KEEP he is his for the rest of the play.
func _pick_up(g: FootballMatch, dt: float) -> void:
	if carrying != null:
		var up := -carrying.vel.z
		off_t = off_t + dt if up < maxf(carrying.vel.length() * 0.5, 2.0) else 0.0
		if off_t > LET_GO and g.los_z - carrying.position.z < CARRY_KEEP:
			carrying = null
		return
	for r: Player in g.eligible:
		if RouteLibrary.receiver_kind(r.role, g.play.positions) != RouteLibrary.Kind.INSIDE:
			continue
		if signf(r.start_pos.x - g.ball_x) != signf(landmark.x - g.ball_x):
			continue
		var depth := g.los_z - r.position.z
		if depth < CARRY_FROM or r.position.z < landmark.z - radius or absf(r.position.x - landmark.x) > radius:
			continue
		var sp := r.vel.length()
		if sp > 4.0 and -r.vel.z > sp * 0.8:
			carrying = r
			off_t = 0.0
			seen_vel = r.vel        # he has been watching him come
			return


## True for a short-zone defender with nobody in his zone: he is free to come
## up on a quarterback who has broken the pocket.
func can_contain() -> bool:
	return kind == Kind.ZONE and not deep and zone_empty


## The quarterback is loose and this man has nobody to cover: creep up to the
## line on his side of it and mirror him, so there is nowhere to run. The
## nearest man squares him up; the rest squeeze the space either side.
func _contain(p: Player, g: FootballMatch) -> void:
	var q := g.qb
	var spy := g.contain_spy == p
	var x := q.position.x + q.vel.x * 0.3
	if not spy:
		x = lerpf(landmark.x, q.position.x, 0.55)
	var tgt := FieldGeo.clamp_to_field(Vector3(x, 0.0, g.los_z - (1.5 if spy else 3.5)), 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * (0.8 if spy else 0.6), 3.0)
	p.face_dir = Steering.flat(q.position - p.position)


## Goes after a man with the ball. He works out where the two of them would
## meet if the runner never turned, and how much of the way there from the man
## he aims goes by how far off he is and how good his angles are (see
## lead_share). He only looks again every so often.
func _pursue(p: Player, tgt: Player, g: FootballMatch) -> void:
	var gap := FieldGeo.hdist(p.position, tgt.position)
	if tgt != chasing or g.time >= look_at:
		chasing = tgt
		look_at = g.time + PURSUE_LOOK + (99 - p.data.pursuit) * PURSUE_LOOK_STEP
		var pt := Steering.intercept(p.position, p.top_speed(), tgt.position, tgt.vel, 2.2)
		lead = Steering.flat(pt - tgt.position) / maxf(gap, 0.5)
	var to := Steering.flat(tgt.position + lead * gap * lead_share(p, gap) - p.position)
	if to.length() < 0.05:
		to = Steering.flat(tgt.position - p.position)
	p.want_vel = to.normalized() * p.top_speed()


## The share of the way from a runner to where the two of them would meet
## that this man aims, with `gap` yards between them. From a distance the best
## take the whole angle and a poor pursuer too little of it; up close the
## best have broken down and a poor one is still running at the meeting point.
static func lead_share(p: Player, gap: float) -> float:
	var skill := clampf((p.data.pursuit - POOR_PURSUIT) / (99.0 - POOR_PURSUIT), 0.0, 1.0)
	var far := smoothstep(BREAK_DOWN, TAKE_ANGLE, gap)
	return lerpf(lerpf(1.0, BALANCE, skill), lerpf(PURSUE_LEAD, 1.0, skill), far)


## Through his gap first, then to the quarterback.
func _rush(p: Player, g: FootballMatch) -> void:
	var holder := g.ball.holder
	var tgt := g.qb.position
	if holder != null and holder.is_offense:
		tgt = holder.position
	if g.play.reads_run():
		# The line is coming at him, not setting back: he plays the run, with
		# a wider first step from the edge.
		if g.time < 0.45 and tech != "" and absi(gap) >= RushFront.EDGE_GAP:
			tgt = Vector3(p.start_pos.x + signf(gap) * 1.6, 0.0, g.los_z + 3.0)
		if _trails(p, g):
			tgt = Vector3(p.start_pos.x, 0.0, g.los_z + 2.0)
			p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * 0.6)
			return
		if _sets_edge(g):
			tgt = Vector3(p.start_pos.x + signf(gap) * 0.2, 0.0, g.los_z + 0.8)
			p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * 0.7)
			return
		p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()
		return
	var top := p.top_speed() * (0.45 if p.chipped_t > 0.0 else 1.0)
	if p.position.z > g.los_z + 0.6:
		through = true
	if gap != 0 and not through and not g.qb_scrambling():
		var gate := Vector3(g.ball_x + RushFront.gap_x(gap), 0.0, g.los_z + 1.2)
		if absi(gap) >= RushFront.EDGE_GAP:
			gate.x += signf(gap) * 0.8       # around the corner, not into the tackle
			gate.z += 0.8
		p.want_vel = Steering.flat(gate - p.position).normalized() * top
		return
	p.want_vel = Steering.flat(tgt + _lane(p, g) - p.position).normalized() * top


## Which shoulder of the quarterback he is aiming at. An edge rusher keeps
## outside him so he cannot get round the corner; a bull rush goes straight
## through the middle.
func _lane(p: Player, g: FootballMatch) -> Vector3:
	if g.qb_scrambling() or FieldGeo.hdist(p.position, g.qb.position) < 2.5:
		return Vector3.ZERO
	var off := 0.0
	if absi(gap) >= RushFront.EDGE_GAP:
		off = 0.9
	elif rush != Rush.BULL:
		off = 0.4
	return Vector3(signf(gap) * off, 0.0, 0.0)


## His rating for a move. Through a blocker or under him is his power rush
## and his strength; round him or over him is his finesse, with his first
## steps or his feet. Plain pass-rush ability is a quarter of every move. A
## man down on the line has a stance to come out of; one standing up comes
## from further off and gets by on quickness.
static func rush_skill(p: Player, move: int) -> float:
	var d := p.data
	var any := d.pass_rush * PASS_RUSH_SHARE
	match move:
		Rush.BULL:
			return d.power_move * 0.5 + d.strength * 0.25 + any
		Rush.SPEED:
			# It is won with the first steps, not over forty yards.
			if p.down:
				return d.finesse_move * 0.4 + d.accel * 0.35 + any - 5.5
			return d.finesse_move * 0.3 + d.accel * 0.45 + any - 6.0
		Rush.SWIM:
			if p.down:
				return d.finesse_move * 0.55 + d.footwork * 0.2 + any - 6.5
			return d.finesse_move * 0.45 + d.agility * 0.3 + any
	return d.power_move * 0.6 + d.strength * 0.15 + any


## Picks the move he starts with: what he is good at, where he lines up, and
## what the blocker across from him is short of. `luck` is his four numbers
## from the snap, one for each move and each from 0 to 1, so nothing is rolled
## here and choosing again changes nothing else.
func choose_rush(p: Player, luck: Array, across: Player = null) -> void:
	var edge := absi(gap) >= RushFront.EDGE_GAP
	var best := -INF
	for move: int in [Rush.BULL, Rush.SPEED, Rush.SWIM, Rush.RIP]:
		var s := rush_skill(p, move) + float(luck[move]) * MOVE_LUCK
		if across != null:
			s += (float(ORDINARY_ANSWER[move]) - BlockSystem.answer_to(across, move)) * MOVE_SUITS
		if move == Rush.SPEED:
			s += 4.0 if edge else -25.0
		elif move == Rush.BULL and edge:
			s -= 6.0
		elif move == Rush.SWIM and tech in ["1", "3", "5", "9"]:
			s += 4.0             # he already has a shoulder to get over
		if s > best:
			best = s
			rush = move


## His move has stalled: of the others, the one this blocker would hold for
## the shortest time.
func counter(p: Player, blocker: Player) -> void:
	countered = true
	var was := rush
	var best := INF
	for move: int in [Rush.BULL, Rush.SPEED, Rush.SWIM, Rush.RIP]:
		if move == was or (move == Rush.SPEED and absi(gap) < RushFront.EDGE_GAP):
			continue
		var f := BlockSystem.hold(blocker, p, move)
		if f < best:
			best = f
			rush = move


func _man(p: Player, g: FootballMatch, dt: float) -> void:
	if man == null:
		_zone(p, g)
	elif not (pressing and _jam(p, g)):
		_run_with(p, g, dt, man)


## True for a man-to-man defender lined up to press `r`: up at the line and
## over him.
static func in_press(p: Player, r: Player, los_z: float) -> bool:
	return los_z - p.position.z <= PRESS_DEPTH + 0.05 and absf(p.position.x - r.position.x) <= PRESS_WIDTH


## How much a defender has for a jam over what the receiver has to beat it
## with, in rating points: press technique against route running, and a
## little of each man's strength.
static func jam_edge(p: Player, r: Player) -> float:
	return p.data.press + p.data.strength * JAM_STRENGTH - r.data.route_running - r.data.strength * JAM_STRENGTH


## The chance his jam lands on `r`.
static func jam_chance(p: Player, r: Player) -> float:
	return clampf(JAM_EVEN + jam_edge(p, r) * JAM_STEP, 0.1, 0.9)


## Press coverage: he squares up in front of his man and gets his hands on him
## as he comes off the line. A jam that lands holds the receiver up and rides
## him off his route for a moment; one that misses leaves the defender
## flat-footed with his man running by. True while he is still waiting for
## him: after that he covers him like anybody else.
func _jam(p: Player, g: FootballMatch) -> bool:
	var route := man.brain as RouteRunner
	var by := man.position.z < p.position.z - 0.3
	if route == null or man.act != Player.Act.FREE or by or g.time > JAM_WINDOW:
		pressing = false
		return false
	if FieldGeo.hdist(p.position, man.position) > JAM_REACH:
		# Stay in front of him and let him come.
		var at := Vector3(man.position.x + man.vel.x * 0.15, 0.0, p.start_pos.z)
		p.want_vel = Steering.arrive(p.position, at, p.top_speed() * 0.7, 6.0)
		p.face_dir = Vector3(0, 0, 1)
		return true
	pressing = false
	var edge := jam_edge(p, man)
	if jam_roll < jam_chance(p, man):
		var off := signf(man.position.x - p.position.x)
		if off == 0.0:
			off = signf(man.position.x - g.ball_x)
		route.jam(man, clampf(JAM_HOLD + edge * JAM_HOLD_STEP, 0.2, 0.7), off)
		p.play_timed("wrap", 0.3)
		g._note("%s jams %s at the line" % [p.role, man.role])
	else:
		p.stun(clampf(JAM_BEATEN - edge * JAM_BEATEN_STEP, 0.15, 0.45))
		g._note("%s misses his jam on %s" % [p.role, man.role])
	return false


## How long `r`'s cut keeps this defender going the wrong way.
static func fool_time(p: Player, r: Player) -> float:
	return clampf(CUT_FOOL + (r.data.route_running - p.data.man_coverage) * CUT_FOOL_STEP, 0.0, CUT_FOOL_MAX)


func _run_with(p: Player, g: FootballMatch, dt: float, r: Player) -> void:
	# The defender reads his man's movement with a lag; cuts create separation.
	# The better his man coverage the shorter the lag. A good route runner sells
	# the old direction for a moment longer.
	if r.cuts != cuts_seen:
		cuts_seen = r.cuts
		fooled_t = fool_time(p, r)
	fooled_t = maxf(0.0, fooled_t - dt)
	var lag := 0.10 + (99 - p.data.man_coverage) * 0.007
	if fooled_t <= 0.0:
		seen_vel = seen_vel.lerp(r.vel, clampf(dt / lag, 0.0, 1.0))
	var pred := r.position + seen_vel * 0.3
	var inside := signf(g.ball_x - r.position.x) * 0.5
	var desired := pred + Vector3(inside, 0.0, -1.0)
	if r.position.z > g.los_z - 0.5:
		# He has not released yet: wait on the defensive side of the line.
		desired.z = minf(desired.z, g.los_z - 3.0)
	desired = FieldGeo.clamp_to_field(desired, 0.5)
	if p.position.z < pred.z - 2.2:
		# Still have a cushion: mirror him and give ground.
		var dx := desired.x - p.position.x
		var closing := maxf(0.0, -seen_vel.z)
		var top := p.top_speed()
		p.want_vel = Vector3(clampf(dx * 4.0, -top, top), 0.0, -closing * 0.55)
		p.face_dir = Vector3(0, 0, 1)
	else:
		p.want_vel = Steering.arrive(p.position, desired, p.top_speed(), 5.0)


## A good zone defender sees a route coming into his zone sooner, and sits
## tighter on it when it does. It never makes him any faster.
func _zone(p: Player, g: FootballMatch) -> void:
	var tgt := landmark
	var skill := float(p.data.zone_coverage)
	var ahead := clampf(0.5 + (skill - ZONE_PAR) * 0.012, 0.1, 0.8)
	var tight := clampf(0.9 + (skill - ZONE_PAR) * 0.008, 0.6, 1.0)
	if deep:
		# Stay deeper than the deepest threat in this part of the field.
		var deepest: Player = null
		for r: Player in g.eligible:
			if absf(r.position.x - landmark.x) > radius:
				continue
			if r.position.z > g.los_z - 5.0:
				continue
			if deepest == null or r.position.z < deepest.position.z:
				deepest = r
		if deepest != null:
			var lim := radius * 0.5
			tgt.x = clampf(lerpf(landmark.x, deepest.position.x + deepest.vel.x * (ahead - 0.5), tight - 0.4), landmark.x - lim, landmark.x + lim)
			tgt.z = minf(landmark.z, deepest.position.z + deepest.vel.z * ahead * 0.6 - 3.0)
			if max_depth > 0.0:
				# He carries him so far and hands him on to the safeties.
				tgt.z = maxf(tgt.z, g.los_z - max_depth)
	else:
		# Sit underneath whichever route is heading into this zone, without
		# being dragged out of it by a receiver who is only passing through.
		var best: Player = null
		var bd := radius
		for r: Player in g.eligible:
			if r.position.z > g.los_z - 0.5:
				continue
			var d := FieldGeo.hdist(r.position + r.vel * ahead, landmark)
			if d < bd:
				bd = d
				best = r
		zone_empty = best == null
		if best != null:
			var to_qb := Steering.flat(g.qb.position - best.position).normalized()
			var cover := best.position + best.vel * ahead * 0.6 + to_qb * 1.4
			var off := Steering.flat(cover - landmark)
			tgt = landmark + (off * tight).limit_length(radius * 0.75)
		elif g.qb_scrambling() and g.time >= g.scramble_t + contain_delay:
			_contain(p, g)
			return
	tgt = FieldGeo.clamp_to_field(tgt, 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed() * 0.93, 3.0)
	p.face_dir = Steering.flat(g.qb.position - p.position)
