class_name DefenderBrain
extends Brain
## Every defender: pass rush, man coverage or zone coverage, plus the shared
## reactions (break on a thrown ball, come up against the run, pursue).

enum Kind { RUSH, MAN, ZONE }
## Pass-rush moves: through him, around him, over him, under him.
enum Rush { BULL, SPEED, SWIM, RIP }

const RUSH_NAMES := ["bull rush", "speed rush", "swim move", "rip move"]
## How hard each move drives a blocker back while he is tied up with him.
static var DRIVE := {Rush.BULL: 1.35, Rush.SPEED: 0.9, Rush.SWIM: 0.85, Rush.RIP: 1.05}

## Yards beyond what he can cover before the ball lands that a deep zone
## defender still breaks from: if he cannot play the ball he is there to tackle.
static var DEEP_BREAK := 8.0
static var ZONE_PAR := 78.0      # an ordinary zone coverage rating
## A vertical hook: how far past the line a receiver is when he has shown he is
## going deep, and how far when he is too deep to be let go again.
static var CARRY_FROM := 4.0
static var CARRY_KEEP := 12.0
static var LET_GO := 0.35        # seconds to see that he has broken his route off
## A match zone (see MatchReads): how far past the line a receiver is when a
## deep defender takes his route for a vertical one, and an underneath defender.
static var MATCH_DEEP := 9.0
static var MATCH_UNDER := 6.0
## Seconds a route has to look that way before the best there is takes it, and
## how much longer for each point his zone coverage and play recognition are
## short of 99.
static var MATCH_SEE := 0.08
static var MATCH_SEE_STEP := 0.004
static var ROB_AFTER := 1.1      # seconds after which a safety stops waiting for an inside receiver who is not coming
## Over the top of a receiver: how far inside him, the most he stays behind
## him, and how deep he sits while that receiver is still short of him.
static var OVER_IN := 2.0
static var OVER_DEEP := 3.5
static var OVER_FLOOR := 9.0

## A cut holds a man-to-man defender up for a moment: this long when his man
## coverage equals the receiver's route running, and this much more or less for
## each point between them.
static var CUT_FOOL := 0.05
static var CUT_FOOL_STEP := 0.005
static var CUT_FOOL_MAX := 0.22

static var LB_STEP := 1.3        # yards a second a linebacker steps up at while he reads
static var DB_PEDAL := 3.6       # and a defensive back gives ground at

## What he makes of the play so far, and how far along he is in playing a run.
enum Belief { READ, RUN, PASS }
enum RunState { READ, FIT, TRIGGER, PURSUE }
## Where he is looking from. The further from the ball, the later he sees
## what the line and the backs have done.
enum Eyes { LINE, BOX, FORCE, SHALLOW, WIDE, DEEP }

## Nobody sees a play as it is, only as it was a moment ago. How long ago is
## this many seconds for the best there is from each place, and this much
## longer for each point of play recognition short of 99; and on the day
## anything from LAG_QUICK to LAG_SLOW of that.
static var LAG_BASE := [0.10, 0.22, 0.28, 0.35, 0.45, 0.55]
static var LAG_STEP := [0.002, 0.005, 0.005, 0.006, 0.006, 0.007]
static var LAG_QUICK := 0.85
static var LAG_SLOW := 1.25
## Some men watch the back and some the linemen in front of them. An ordinary
## reader is as likely one as the other; each point of play recognition over
## TRUST_PAR makes him less likely to go by the back, who is the one who lies.
static var TRUST_EVEN := 0.5
static var TRUST_PAR := 75
static var TRUST_STEP := 0.012
static var STEP_SHORT := 0.2     # the least of the way to his fit a man goes before he has seen the ball,
static var STEP_LONG := 0.7      # and the most
static var RECOVER := 0.2        # seconds to gather himself when what he sees turns out to be wrong,
static var RECOVER_PACE := 0.8   # at no more than this share of his speed
static var FAST_SEEN := 0.15     # seconds to see a ball that changed hands in the open: a catch, a pitch, a scramble
static var READ_WAIT := 0.6      # a linebacker who has seen nothing to go by this long after it would reach him drops
static var SIDE_SURE := 0.12     # seconds a back has to keep going the other way before anybody believes it
static var SIDE_LEAD := 0.4      # which side a runner is going to: where he will be this many seconds on,
static var SIDE_CLEAR := 1.0     # if that is this far from where the ball was snapped
static var TRAIL_BACK := 1.0     # a man coming from the backside keeps this far behind the runner along the line,
static var TRAIL_NEAR := 4.0     # until he is this close to him

## Choosing a pass-rush move: how much the day's luck can be worth next to
## his skill with it, and how much of what the man across from him is short
## of counts as well.
static var MOVE_LUCK := 18.0
static var MOVE_SUITS := 0.5
## What an ordinary lineman has against each move (BlockSystem.answer_to).
static var ORDINARY_ANSWER := {Rush.BULL: 90.0, Rush.SPEED: 76.0, Rush.SWIM: 78.5, Rush.RIP: 87.5}
static var PASS_RUSH_SHARE := 0.25  # how much of any move is plain pass-rush ability

## Pursuit: the angle he takes to a man with the ball. The best look again at
## where the runner is going this often, and everybody else later by this much
## for each point of pursuit short of 99. From a distance a poor pursuer leads
## him by too little, down to this share of the right lead at POOR_PURSUIT:
## he chases the man where a good one cuts him off.
static var PURSUE_LOOK := 0.10
static var PURSUE_LOOK_STEP := 0.004
static var PURSUE_LEAD := 0.6
static var POOR_PURSUIT := 40.0
## Up close it is the other way about. Beyond TAKE_ANGLE yards he is running
## to cut the man off; inside BREAK_DOWN he should have come to balance in
## front of him, and the best aim only this share of the way to where the two
## would have met, so a cut does not leave them running past the play. A poor
## pursuer never breaks down at all.
static var TAKE_ANGLE := 6.0
static var BREAK_DOWN := 2.5
static var BALANCE := 0.3

## Press coverage. A man-to-man defender this close to the line, and this
## nearly head up on his man, jams him as he comes off it.
static var PRESS_DEPTH := 2.5
static var PRESS_WIDTH := 1.5
static var JAM_REACH := 1.1      # yards: he gets his hands on him inside this
static var JAM_WINDOW := 1.2     # seconds after the snap that a jam is still on
static var JAM_EVEN := 0.5       # the chance it lands when the two are a match,
static var JAM_STEP := 0.012     # what each rating point between them is worth,
static var JAM_STRENGTH := 0.25  # and how much either man's strength counts next to his technique
static var JAM_HOLD := 0.4       # seconds a jam holds an even match up,
static var JAM_HOLD_STEP := 0.006  # and more or less for each point
static var JAM_BEATEN := 0.28    # seconds a missed jam leaves an even match flat-footed,
static var JAM_BEATEN_STEP := 0.004  # and more or less for each point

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
var reads := ""              # zone only: the match rule he plays it by (MatchReads), or none
var side := 0                # and the side of the ball he counts receivers on: 0 = either
var over: Player = null      # the receiver he is playing over the top of
var eyeing: Player = null    # the receiver whose route looks like his to take,
var eyed_t := 0.0            # and for how long it has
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

## What he answers for against a run (a RunFits fit), as the defense stands.
var fit := {}
var eyes: int = Eyes.BOX     # where he reads the play from,
var lag := 0.3               # and how many seconds behind it he is
var trusts_back := false     # he goes by the back first, not by the linemen
var step_share := 1.0        # how much of the way to his fit he goes before he has seen the ball
var belief: int = Belief.READ
var belief_side := 0         # the way he thinks a run is going: -1 the offense's left, 1 its right
var side_t := 0.0            # when he last changed his mind about that
var turn_t := -1.0           # when it first looked to be going the other way; -1 = it does not
var run_state: int = RunState.READ
var runner: Player = null    # the man he takes to be running with the ball,
var runner_t := 0.0          # since when,
var sure := false            # and whether he has seen it in his hands, or only seen him go to the quarterback for it
var key_man: Player = null   # the receiver he watches, who shows him run by blocking,
var key_blocks := 0.0        # and how long that man has looked like a blocker
var recover_until := -1.0
var lev_side := 0            # tied up with a blocker: the shoulder he is working to,
var anchors := false         # and whether he has dug in against two of them
var conflicted := false      # a play that reads him has made his mind up for him (set at the snap)
var exchange := false        # the end next to him is being read: if that end crashes the quarterback is his,
var exchange_x := 0.0        # out where the end lined up

## An option play has left him alone and is reading him (set at the snap).
var option_key := false
var plays_qb := false        # he has made up his mind to take the quarterback, not the back
var shows_at := 0.4          # and this is when it shows

var read_delay := 0.4        # seconds to recognise a real run, for a man with no run fit
var bite_until := -1.0       # the man a run-pass option reads: he has come up until this time
var seen_vel := Vector3.ZERO
var air_t := 0.0
var cuts_seen := 0           # how many of his man's cuts he has reacted to
var fooled_t := 0.0          # still going the way his man was before the cut
var breaking := false        # deep zone only: he has committed to this pass


## Takes his run fit for the line-up as it stands, and with it where he reads
## the play from and how he reads it today. Nothing is rolled here: his two
## numbers for the play were handed to him at the snap.
func take_fit(p: Player, f: Dictionary) -> void:
	fit = f
	key_man = null
	key_blocks = 0.0
	eyes = eyes_for(f)
	lag = read_lag(p, eyes, u_read)
	trusts_back = u_err < clampf(TRUST_EVEN - (p.data.play_recognition - TRUST_PAR) * TRUST_STEP, 0.1, 0.8)
	step_share = lerpf(STEP_SHORT, STEP_LONG, u_err)


## Where a man with this fit reads the play from.
static func eyes_for(f: Dictionary) -> int:
	var cls := int(f.get("cls", RunFits.Cls.BOX))
	var what := int(f.get("kind", RunFits.Kind.NONE))
	if cls == RunFits.Cls.LINE:
		return Eyes.LINE
	if what == RunFits.Kind.FORCE and cls != RunFits.Cls.DEEP:
		return Eyes.FORCE
	match cls:
		RunFits.Cls.BOX:
			return Eyes.BOX
		RunFits.Cls.OVERHANG:
			return Eyes.SHALLOW
		RunFits.Cls.WIDE:
			return Eyes.WIDE
	# A safety who comes down against the run has his eyes nearer the line
	# than one who stays over the top of everything.
	if what == RunFits.Kind.ALLEY or (int(f.get("side", 0)) != 0 and what in [RunFits.Kind.FORCE, RunFits.Kind.CUTBACK]):
		return Eyes.SHALLOW
	return Eyes.DEEP


## How many seconds behind the play a man is, reading it from `from` (an Eyes)
## on a day when his read is `u`, from 0 (quick) to 1 (slow).
static func read_lag(p: Player, from: int, u: float) -> float:
	return (float(LAG_BASE[from]) + (99 - p.data.play_recognition) * float(LAG_STEP[from])) * lerpf(LAG_QUICK, LAG_SLOW, u)


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	p.face_dir = Vector3.ZERO
	p.steps = ""
	var ball := g.ball
	var s := see(p, g, dt)

	if p.engaged_with != null:
		_fight(p, g, s)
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
			var mine := (kind == Kind.MAN and man == ball.target) or (carrying != null and carrying == ball.target) or (over != null and over == ball.target)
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
	if _option_step(p, g):
		return
	if g.time < bite_until and runner == null:
		# Read by a run-pass option, and coming up for the run.
		var up := Vector3(p.position.x * 0.8 + g.ball_x * 0.2, 0.0, g.los_z - 1.5)
		p.want_vel = Steering.arrive(p.position, up, p.top_speed() * 0.6)
		p.face_dir = Vector3(0, 0, 1)
		return

	# 3. A run, as far as he can tell: his fit.
	if _play_run(p, g, s):
		_gather(p, g)
		return

	# 4. The assignment, after his read steps. A linebacker keeps reading
	# until the line or the backs have shown him something.
	var reading := g.time < read_steps
	if not reading and kind == Kind.ZONE and belief == Belief.READ and not fit.is_empty() and _is_backer(p):
		reading = g.time < lag + READ_WAIT
	if kind != Kind.RUSH and reading:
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
			if reads != "" and carrying == null and over == null:
				_match(p, g, dt)
			if carrying != null:
				zone_empty = false
				_run_with(p, g, dt, carrying)
			elif over != null:
				zone_empty = false
				_over_top(p, g, over)
			else:
				_zone(p, g)
	_gather(p, g)


## Looks at the play as it was `lag` seconds ago and makes up his mind about
## it: whether it is a run or a pass, which way a run is going, and whether he
## has yet seen a man running with the ball. He never knows what was called.
## The picture he looked at is returned; it is only good for this tick.
func see(p: Player, g: FootballMatch, dt: float) -> RunKeys.Sample:
	var s := g.keys.at(g.time - lag)
	run_state = RunState.READ
	var c := _sees_runner(g, s)
	if c != runner:
		runner = c
		runner_t = g.time
	if fit.is_empty():
		return s
	if key_man == null:
		key_man = man if kind == Kind.MAN and man != null else g.off_by_role.get(String(fit.get("key", "")))
	if key_man != null:
		key_blocks = key_blocks + dt if g.keys.blocking_look(key_man, s) else 0.0
	var was := belief
	belief = _believes(g, s)
	var side := _side_seen(g, s)
	if side == 0 or side == belief_side:
		turn_t = -1.0
	elif belief_side != 0 and runner == null and (turn_t < 0.0 or g.time < turn_t + SIDE_SURE):
		# One step the other way is not a change of direction.
		if turn_t < 0.0:
			turn_t = g.time
	else:
		if belief_side != 0 and belief == Belief.RUN and runner == null:
			recover_until = g.time + RECOVER      # it is going the other way after all
		belief_side = side
		side_t = g.time
		turn_t = -1.0
	if was == Belief.RUN and belief == Belief.PASS:
		recover_until = g.time + RECOVER          # it was never a run
	return s


## The man running with the ball, as far as this defender can tell. A
## hand-off he sees when the picture he goes by shows the ball in the back's
## hands; a quarterback who has kept it, after his own lag; a ball that
## changed hands in the open, almost at once. Until then, a man who takes the
## play for a run takes the back who went to the quarterback to have it for
## as long as nobody can tell which of them has: that is what a fake is for.
func _sees_runner(g: FootballMatch, s: RunKeys.Sample) -> Player:
	var c := g.carrier
	if c != null and c.is_offense and g.ball.holder == c and g.run_declared_at >= 0.0:
		if c == runner and sure:
			return c
		var seen := false
		if g.run_declared_fast:
			seen = g.time >= g.run_declared_at + FAST_SEEN
		elif fit.is_empty():
			seen = g.time >= g.run_declared_at + read_delay
		elif c == g.qb:
			seen = g.time >= g.run_declared_at + lag
		else:
			seen = s.ball_with == RunKeys.Held.BACK
		if seen:
			sure = true
			return c
	sure = false
	if belief == Belief.RUN and s.ball_hidden and s.mesh_man >= 0 and not fit.is_empty():
		return g.keys.man(s.mesh_man)
	return null


## Run, pass or still reading, from the picture he goes by. The line firing
## out with a back coming to take the ball is a run; the line set back is a
## pass, and so is a quarterback who has come away from the back still holding
## it. A man who goes by the back stays fooled for as long as the back is
## still selling it, whatever the line has done since.
func _believes(g: FootballMatch, s: RunKeys.Sample) -> int:
	if runner != null and sure:
		return Belief.RUN
	if s.mesh_end_t >= 0.0 and not s.mesh and not s.ball_hidden and s.ball_with == RunKeys.Held.QB:
		return Belief.PASS
	var back_sells := s.mesh or s.ball_hidden or (s.mesh_end_t < 0.0 and s.flow_shape != RunKeys.Flow.NONE)
	if belief == Belief.RUN and trusts_back and back_sells:
		return Belief.RUN
	if FitSteer.line_has_set(g.keys, s):
		return Belief.PASS
	if s.shows_run() and (back_sells or s.pull_n > 0):
		return Belief.RUN
	if s.shows_pass():
		return Belief.PASS
	return belief


## Which way he takes a run to be going, 0 if he cannot tell. Once he has
## seen the runner it is where the runner is heading. Before that a man who
## goes by the back takes the way the back is going; one who goes by the line
## follows a pulling guard when there is one, and the back when there is not.
func _side_seen(g: FootballMatch, s: RunKeys.Sample) -> int:
	if runner != null:
		var off := runner.position.x + runner.vel.x * SIDE_LEAD - g.ball_x
		return 0 if absf(off) < SIDE_CLEAR else (1 if off > 0.0 else -1)
	if not trusts_back and s.pull_side != 0:
		return s.pull_side
	return s.flow_side if s.flow_side != 0 else s.first_side


## Tied up with a blocker. Against what he takes for a run he fights for the
## side of the block his fit wants; otherwise he is a pass rusher working to
## the quarterback.
func _fight(p: Player, g: FootballMatch, s: RunKeys.Sample) -> void:
	if belief == Belief.RUN and not fit.is_empty():
		FitSteer.fight(p, self, g, s)
		return
	lev_side = 0
	anchors = false
	var tgt := g.qb.position
	if runner != null:
		tgt = runner.position
	elif kind == Kind.RUSH and gap != 0:
		tgt += _lane(p, g)
	p.want_vel = Steering.flat(tgt - p.position).normalized() * p.top_speed()
	p.face_dir = p.want_vel


## Plays the run he believes he is seeing, by his fit. False when there is
## nothing for him to do about it yet, so he carries on with what the call
## gave him. A man with no fit at all just goes after a runner he has seen.
func _play_run(p: Player, g: FootballMatch, s: RunKeys.Sample) -> bool:
	if fit.is_empty():
		if runner == null:
			return false
		chase(p, runner, g)
		return true
	# A man a run-pass option has made up the mind of stays where he is until
	# he has seen the ball in a runner's hands: a back coming to the
	# quarterback for it is exactly what he was told not to go by.
	if belief != Belief.RUN or (conflicted and not (runner != null and sure)):
		return false
	if not FitSteer.play(p, self, g, s):
		return false
	if run_state == RunState.READ:
		run_state = RunState.FIT
	return true


## Goes for the runner, taking the angle his pursuit gives him. A man coming
## from the side the run has left does not get ahead of the runner along the
## line until he is close: the cutback is his.
func chase(p: Player, c: Player, g: FootballMatch, trail := false) -> void:
	run_state = RunState.PURSUE
	_pursue(p, c, g)
	if trail and belief_side != 0 and FieldGeo.hdist(p.position, c.position) > TRAIL_NEAR:
		var behind := c.position.x - belief_side * TRAIL_BACK
		if (p.position.x - behind) * belief_side > 0.0 and p.want_vel.x * belief_side > 0.0:
			p.want_vel.x = 0.0
	_show_break(p)


## A man who has just found out he read it wrong is a step slow getting going
## again.
func _gather(p: Player, g: FootballMatch) -> void:
	if g.time < recover_until:
		p.want_vel = p.want_vel.limit_length(p.top_speed() * RECOVER_PACE)


## The option plays that are still to be settled once the ball is out. A man
## who took the wrong half of one chases it a moment longer. On a pitch play
## the force man on that side has the pitch, and the men coming from inside
## play between the quarterback and the pitch until one of them is out of it.
## A linebacker next to an end who is being read has the quarterback when that
## end goes for the back. True when one of these was his to do this tick.
func _option_step(p: Player, g: FootballMatch) -> bool:
	if g.kept and g.phase == FootballMatch.Phase.QB and fooled(p, g):
		_pursue(p, g.runner, g)
		return true
	if exchange and g.time >= shows_at + lag and p.engaged_with == null:
		if g.kept:
			_pursue(p, g.qb, g)
			return true
		if g.option_open():
			var out := Vector3(exchange_x, 0.0, g.los_z - FitSteer.LB_FIT)
			p.want_vel = Steering.arrive(p.position, out, p.top_speed())
			p.face_dir = Steering.flat(g.qb.position - p.position)
			return true
	var holder := g.ball.holder
	if holder == null or not holder.is_offense or g.run_declared_at < 0.0:
		return false
	if fooled(p, g):
		_pursue(p, _other_man(g, holder), g)
		return true
	if not g.option_open() or g.play.option.get("kind", "") != "pitch":
		return false
	var pitch: Player = g.off_by_role[g.play.option["pitch"]]
	if _has_pitch(p, g):
		_pursue(p, pitch, g)
		return true
	if runner == null or kind == Kind.RUSH or p.down:
		return false
	var mine := int(fit.get("kind", RunFits.Kind.NONE))
	var side := FitSteer.my_side(p, self, g)
	if mine in [RunFits.Kind.GAP, RunFits.Kind.TWO_GAP, RunFits.Kind.FOLD] and (side == 0 or belief_side == 0 or side == belief_side):
		# Inside out: between the two of them until one is out of it.
		var at := holder.position.lerp(pitch.position, 0.4) + holder.vel * 0.6
		at.z = minf(at.z, g.los_z - 1.0)
		p.want_vel = Steering.flat(at - p.position).normalized() * p.top_speed()
		return true
	return false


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


## On a pitch play the force man on the side it is going to leaves the
## quarterback to the others and stays with the pitch man.
func _has_pitch(p: Player, g: FootballMatch) -> bool:
	if g.play.option.get("kind", "") != "pitch":
		return false
	if int(fit.get("kind", RunFits.Kind.NONE)) != RunFits.Kind.FORCE and int(fit.get("then", RunFits.Kind.NONE)) != RunFits.Kind.FORCE:
		return false
	var pitch: Player = g.off_by_role[g.play.option["pitch"]]
	var way := belief_side
	if way == 0:
		way = 1 if pitch.position.x > g.qb.position.x else -1
	return FitSteer.my_side(p, self, g) == way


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


## A match zone: he watches the receiver his rule is about, and once that
## man's route has looked like his to take for long enough he takes him, man to
## man for the rest of the play. A better zone defender sees it sooner.
func _match(p: Player, g: FootballMatch, dt: float) -> void:
	var m := g.match_reads
	if m == null:
		return
	m.update(g)
	var pick := _match_pick(p, g, m)
	var r: Player = null if pick.is_empty() else pick[0]
	if r != eyeing:
		eyeing = r
		eyed_t = 0.0
	if r == null:
		return
	eyed_t += dt
	if eyed_t < match_time(p):
		return
	if pick[1]:
		over = r
		g._note("%s plays over the top of %s" % [p.role, r.role])
		return
	carrying = r
	off_t = 0.0
	seen_vel = r.vel            # he has been watching him come
	cuts_seen = r.cuts
	m.take(r, p)
	g._note("%s matches %s" % [p.role, r.role])


## Seconds a route has to look like his before he takes it.
static func match_time(p: Player) -> float:
	return MATCH_SEE + (99.0 - (p.data.zone_coverage + p.data.play_recognition) * 0.5) * MATCH_SEE_STEP


## [the receiver whose route is his to take right now, whether he plays over
## the top of him rather than man to man], or nothing.
func _match_pick(p: Player, g: FootballMatch, m: MatchReads) -> Array:
	var where: Array[int] = [side]
	if side == 0:
		where = [-1, 1]
	match reads:
		MatchReads.ONE_DEEP:
			for s: int in where:
				var r := m.number(s, 1)
				if r != null and m.open_to(r, p) and m.vertical(r, MATCH_DEEP):
					return [r, false]
		MatchReads.TWO_OUT, MatchReads.TWO_IN:
			for s: int in where:
				var r := m.number(s, 2)
				if r == null or not m.open_to(r, p):
					continue
				var broke_my_way := m.out(r) if reads == MatchReads.TWO_OUT else m.inward(r)
				if broke_my_way or m.vertical(r, MATCH_UNDER):
					return [r, false]
		MatchReads.FIRST_OUT:
			for s: int in where:
				for r: Player in m.sides[s]:
					if m.open_to(r, p) and m.out(r):
						return [r, false]
		MatchReads.THREE_UP:
			for s: int in where:
				var r := m.number(s, 3)
				if r != null and m.open_to(r, p) and m.vertical(r, MATCH_UNDER):
					return [r, false]
		MatchReads.CROSSER:
			for s: int in where:
				for r: Player in g.eligible:
					if m.open_to(r, p) and m.crossed(r, s):
						return [r, false]
			# Nobody has crossed: a back who has come out to him and has nobody on him.
			for s: int in where:
				for r: Player in m.sides[s]:
					if m.backs.has(r) and m.open_to(r, p) and m.depth(r) > 1.0:
						return [r, false]
		MatchReads.INSIDE_OUT:
			for s: int in where:
				var waits := false
				for n in range(m.how_many(s), 1, -1):
					var r := m.number(s, n)
					if not m.open_to(r, p):
						continue
					if m.vertical(r, MATCH_DEEP):
						return [r, false]
					# He waits for a man who is still on his way up, and for one
					# who has not shown anything yet, but not for long.
					if m.coming(r, MATCH_DEEP) or (g.time < ROB_AFTER and not m.stayed_short(r, MATCH_DEEP)):
						waits = true
				# Nobody inside is coming deep: he helps on the widest man.
				var wide := m.number(s, 1)
				if wide != null and not waits:
					return [wide, true]
		MatchReads.BRACKET:
			for s: int in where:
				var r := m.number(s, 1)
				if r != null:
					return [r, true]
	return []


## Over the top of a receiver and inside him: he never lets him get behind,
## and sits at his own depth while the receiver is still short of it. He keeps
## his eyes on the passer, so it is his zone coverage that counts.
func _over_top(p: Player, g: FootballMatch, r: Player) -> void:
	var skill := float(p.data.zone_coverage)
	var ahead := clampf(0.5 + (skill - ZONE_PAR) * 0.012, 0.1, 0.8)
	var inside := signf(g.ball_x - r.position.x)
	var cushion := clampf(maxf(0.0, -r.vel.z) * 0.55, 1.5, OVER_DEEP)
	var tgt := r.position + r.vel * ahead * 0.6 + Vector3(inside * OVER_IN, 0.0, -cushion)
	var floor_z := maxf(landmark.z, g.los_z - OVER_FLOOR)
	tgt.z = minf(tgt.z, floor_z)
	tgt = FieldGeo.clamp_to_field(tgt, 1.0)
	p.want_vel = Steering.arrive(p.position, tgt, p.top_speed(), 3.0)
	p.face_dir = Steering.flat(g.qb.position - p.position)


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
	var tgt := g.qb.position
	if runner != null:
		tgt = runner.position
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
