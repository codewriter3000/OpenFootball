class_name DrillMatch
extends FootballMatch
## A match with only a few men in it. It plays one drill, a rep at a time.
##
## The live part of a rep is FootballMatch's own: the same step, with the same
## movement, blocking, tackling, passing and catching. What is different is
## who is on the field, how a rep starts and what the whistle means, and that
## is all that is overridden here. The Drill says the rest.
##
## The match's states are used for the parts of a set: PRE_SNAP while the men
## are lined up, LIVE for the rep, POST_PLAY while its result is up, GAME_OVER
## for the summary. There is no play calling, and no drive to move along.

signal rep_ended(rep: DrillRep)
signal set_ended

const SPOT := 50.0               # a drill is run from midfield unless it says otherwise
const RESULT_LEAST := 0.4        # seconds a result stays up before it can be skipped
const COUNT_FROM := 0.8          # the computer's count: between these many seconds
const COUNT_TO := 1.7
const ROUTES_COUNT := 0.9        # and this much longer where there is a route to look at first
const LOOKED := 0.7              # seconds from letting go of the routes to the snap, at least

var drill: Drill
var you: InputProvider           # the person, on whichever side he plays
var me: Player = null            # and the man he is steering
var reps: Array[DrillRep] = []
var rep: DrillRep = null         # how the last one came out
var begun := false               # the first rep of a set waits to be started
var shown := 0.0                 # seconds the result has been up
var own_eyes := false            # the drill moves the quarterback's eyes itself
var _count := 1.0
var _dt := 1.0 / 60.0           # this tick's length
var _men := {}                   # every man there has been, by side and role
var _ghost: Player = null


func setup() -> void:
	if _is_setup:
		return
	_is_setup = true
	if teams.size() != 2:
		teams = squads()
	off_team = teams[0]
	def_team = teams[1]
	post_time = 2.4
	if you == null:
		you = HumanInput.new()
	if drill.on_defense():
		input = drill.cpu_offense()
		def_input = you
	else:
		input = you
	if input == null:
		input = InputProvider.new()
	_adopt(input)
	_adopt(def_input)
	ball = Ball.new()
	ball.setup(visual)
	add_child(ball)
	pre = PreSnap.new(self)
	drive = Drive.new(SPOT)
	drive.is_try = true          # an interception ends it: nobody runs one back
	drive.line_to_gain = 100.0   # and there is no first down to get
	restart()


## The two teams a drill is played with. Always the same men, so that a
## personal best is worth the same from one day to the next.
static func squads() -> Array[TeamData]:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	return Teams.both(r)


# ---------------------------------------------------------------- the set

## Starts the set again from the first rep, whatever was going on.
func restart() -> void:
	reps.clear()
	begun = false
	_line_up()


func score() -> int:
	var n := 0
	for r: DrillRep in reps:
		n += r.points
	return n


func wins() -> int:
	return reps.filter(func(r: DrillRep) -> bool: return r.won).size()


func halves() -> int:
	return reps.filter(func(r: DrillRep) -> bool: return r.half).size()


## The average of a stat over the reps that have it, or NAN.
func average(stat: String) -> float:
	var sum := 0.0
	var n := 0
	for r: DrillRep in reps:
		if r.stats.has(stat):
			sum += float(r.stats[stat])
			n += 1
	return sum / n if n > 0 else NAN


func _line_up() -> void:
	rep = null
	for p: Player in players:
		p.release_block()
		p.celebrate = false
	offense.clear()
	defense.clear()
	players.clear()
	off_by_role.clear()
	def_by_role.clear()
	receivers = [null, null, null, null, null]
	eligible.clear()
	for p: Player in _men.values():
		p.visible = false
	var at := drill.place_ball(self)
	drive.ball_on = at.x
	drive.ball_x = at.y
	los_z = FieldGeo.z_from_yards(at.x)
	ball_x = at.y
	kicking = null
	user_manual = false
	run_aim_x = 0.0
	play = PlayData.new()
	play.name = drill.title
	play.kind = "pass"
	called = play
	def_play = def_plays[0] if not def_plays.is_empty() else null
	carrier = null
	user = null
	chaser = null
	me = null
	rb = null
	runner = null
	qb = ghost(Vector3(0.0, 0.0, los_z + 5.0))
	returning = false
	wind = Wind.new()            # none, unless the drill has some
	time = 0.0
	phase = Phase.DEAD
	own_eyes = false
	events.clear()
	keys = RunKeys.new()
	protection = PassProtection.new()
	run_fits = {}
	run_declared_at = -1.0
	run_declared_fast = false
	qb_moved = false
	kept = false
	pass_thrown = false
	pass_caught = false
	catch_grace = 0.0
	last_broken_t = -10.0
	pass_assign_t = 0.0
	catch_style = FC.CATCH_NONE
	catch_grade = CatchState.Grade.NONE
	caught_at = -10.0
	incomplete_why = ""
	scramble_t = -1.0
	contain_spy = null
	_pocket_walk = false
	_catch_ready = false
	_loose_until = -1.0
	_strafer = null
	_ball_player = null
	_shed_cd = 0.0
	_felt.clear()
	_tied_up.clear()
	_tally = null
	ball.checked = {}
	ball.visible = true
	ball.place(Vector3(ball_x, 0.13, los_z))
	_count = rng.randf_range(COUNT_FROM, COUNT_TO)
	if drill.has_routes():
		_count += ROUTES_COUNT
	drill.line_up(self)
	_set_state(State.PRE_SNAP)


## A man on the field for this rep. `at` is play space (yards right of the
## ball, yards upfield of the line). He starts with the ratings his team gave
## him; `rate` changes them for the rep.
func add_man(role: String, on_offense: bool, at: Vector2, stance: String = "stance2") -> Player:
	var known := ("o" if on_offense else "d") + role
	var from := off_team if on_offense else def_team
	var p: Player = _men.get(known)
	if p == null:
		p = Player.new()
		p.setup(from.roster[role], role, on_offense, from, visual)
		add_child(p)
		_men[known] = p
	p.visible = true
	p.data = PlayerData.from_dict((from.roster[role] as PlayerData).to_dict())
	p.reset_for_play(FieldGeo.play_to_world(at, ball_x, los_z), 0.0 if on_offense else PI, stance)
	p.brain = Brain.new()
	(offense if on_offense else defense).append(p)
	(off_by_role if on_offense else def_by_role)[role] = p
	players.append(p)
	return p


## Changes some of a man's ratings by `by` points.
static func rate(p: Player, what: Array, by: int) -> void:
	for k: String in what:
		p.data.set(k, clampi(int(p.data.get(k)) + by, 20, 99))


## Somebody has to stand where the quarterback would for the blockers and
## the rushers to go by. In a drill with no quarterback it is nobody: he is
## not on the field and cannot be touched or seen.
func ghost(at: Vector3) -> Player:
	if _ghost == null:
		_ghost = Player.new()
		_ghost.setup(off_team.roster["QB"], "QB", true, off_team, false)
		add_child(_ghost)
	_ghost.reset_for_play(at, 0.0, "idle")
	return _ghost


## Gives a receiver one of the game's own routes.
func send(p: Player, route: String, button: int) -> RouteRunner:
	play.positions[p.role] = Vector2(p.position.x - ball_x, los_z - p.position.z)
	var a := RouteLibrary.build(route, p.role, play.positions, button)
	play.assign[p.role] = a          # for the art on the field
	return _make_off_brain(p, a) as RouteRunner


## The ball is in the quarterback's hands and he is looking to throw.
func to_passer() -> void:
	ball.give(qb)
	phase = Phase.QB
	user = qb


func _start_rep() -> void:
	begun = true
	_set_state(State.LIVE)
	time = 0.0
	for p: Player in players:
		p.act = Player.Act.FREE
		p.start_pos = p.position
	input.reset()
	if def_input != null:
		def_input.reset()
	drill.go(self)
	keys.start(self)
	_tally = PlayResult.new()
	snapped.emit()


## The rep is over. Called by the drill, or by the whistle through it.
func finish(r: DrillRep) -> void:
	if state != State.LIVE:
		return
	rep = r
	reps.append(r)
	phase = Phase.DEAD
	user = null
	chaser = null
	_tally = null
	if me != null and r.won and me.act == Player.Act.FREE and not drill.busy(self):
		me.celebrate = true
	_set_state(State.POST_PLAY)
	play_ended.emit(r.title, r.why)
	rep_ended.emit(r)


func _end_play(how: String, spot: Vector3) -> void:
	if state == State.LIVE:
		finish(drill.whistle(self, how, spot))


# ---------------------------------------------------------------- each tick

func step(dt: float) -> void:
	_dt = dt
	state_t += dt
	input.tick(self, dt)
	if def_input != null:
		def_input.tick(self, dt)
	match state:
		State.PRE_SNAP:
			drill.set_up(self, dt)
			if _wants_to_start():
				_start_rep()
		State.LIVE:
			drill.before(self, dt)
			_step_live(dt)
			if state == State.LIVE:
				if me != null and me != user and me != chaser:
					_feel_contact(me, you)
				drill.after(self, dt)
		State.POST_PLAY:
			_coast(dt)
			drill.rest(self, dt)
			if state_t >= post_time or (state_t >= RESULT_LEAST and not drill.busy(self) and you.confirm_pressed()):
				if reps.size() >= drill.reps:
					_set_state(State.GAME_OVER)
					set_ended.emit()
				else:
					_line_up()
		State.GAME_OVER:
			_coast(dt)
	if visual:
		for p: Player in players:
			p.selected = p == me and state != State.GAME_OVER
		if me != null:
			me.ring_color = you.tint


## The routes are up: somebody is holding the button for them before the snap.
func showing_routes() -> bool:
	return state == State.PRE_SNAP and drill.has_routes() and (you.sprint_held() or you.show_art_held())


## The first rep of a set waits for a button, so that there is time to read
## what the drill is about. After that the computer's count starts a rep the
## person has to react to, and he starts his own.
func _wants_to_start() -> bool:
	var pressed := you.snap_pressed() or you.confirm_pressed()
	if drill.on_count() and begun:
		if showing_routes():
			_count = maxf(_count, state_t + LOOKED)    # it waits for him to finish looking
		return state_t >= _count
	return pressed and state_t > 0.12


## Told apart from the match's own, which would look for a man to give the
## person when he has none.
func _control_chaser(dt: float) -> void:
	if chaser == null:
		return
	super(dt)


## The drill's say comes once the blocks are settled and before anybody moves.
func _watch_rush() -> void:
	drill.blocks(self, _dt)
	super()


func throw_to(index: int, power: float, style: int = -1, height: int = FC.LEVEL) -> void:
	if drill.may_throw(self):
		super(index, power, style, height)


func may_place() -> bool:
	return drill.places()


func may_scramble() -> bool:
	return drill.scrambles()


func throw_away() -> void:
	if drill.may_throw(self):
		super()


## In a throwing drill a button pressed with the ball in the air is not a catch.
func _call_catch(style: int) -> void:
	if not drill.auto_catch():
		super(style)


## And a ball that gets to a receiver with nobody on him is caught: what
## becomes of it there is not the passer's doing.
func _resolve_arrival(spot: Vector3, recv_first: bool) -> void:
	var recv := ball.target
	if drill.auto_catch() and recv != null and recv.act == Player.Act.FREE \
			and FieldGeo.hdist(recv.position, spot) <= CatchResolver.REACH and CatchResolver.pressure(spot, defense) <= 0.0:
		_note("ball arrives: caught, with nobody on him")
		_complete_catch(recv)
		return
	super(spot, recv_first)


func _read(q: Player) -> void:
	if not own_eyes:
		super(q)


## There is nobody else to look at.
func showing_ratings() -> bool:
	return false


func can_call() -> bool:
	return false


func _ready_receiver(recv: Player) -> void:
	if drill.stays_up() and recv != null and recv.grab.miss > CatchPlan.DIVE_FROM:
		return
	super(recv)
