class_name FootballMatch
extends Node3D
## Runs the game: owns the 22 players and the ball, and steps the rules.
##
## Everything that affects the outcome happens in `step(dt)`, which never
## touches rendering. The engine calls it from `_physics_process`; tests call
## it directly in a loop to simulate thousands of plays without a window.

##
## There are two ways to play. With `rules` left null it is a practice drive:
## one offense against a CPU defense, drive after drive, no score or clock.
## With a GameState in `rules` it is a full game, and `controllers` says who
## runs each team.
##
## The offense always drives toward -Z. When the ball changes hands the teams
## swap ends rather than the rules changing direction: the players are rebuilt
## from the other team's units and the yard line is mirrored.

signal state_changed(new_state: int)
signal play_ended(title: String, sub: String)
signal snapped
signal possession_changed
signal announced(title: String, sub: String)     # something between plays: a timeout, the two-minute warning
signal kicked                  # the ball has left somebody's foot, or been knocked loose from a kick
signal finished                # the game is over and the people playing have moved on (see `replay`)

enum State { PLAY_CALL, PRE_SNAP, LIVE, POST_PLAY, DRIVE_OVER, BREAK, GAME_OVER }
enum Phase { DEAD, SNAP, MESH, QB, AIR, CARRIER, KICK, RETURN, OPTION, SPIKE, KNEEL }

const MAX_PLAY_TIME := 30.0
static var LUNGE_RANGE := 2.3
static var CARRY_GRACE := 0.45
static var POCKET_WALK := 0.6  # share of top speed for right-stick steps in the pocket
static var POCKET_HALF := 5.0  # yards either side of the ball that count as the pocket
static var READ_WALK := 0.52   # share of top speed while he is going through his reads
static var READ_ESCAPE := 0.85  # and while sprinting to get out of the pocket
static var ROLL_PACE := 0.85   # a naked or boot: how fast he rolls by himself
static var ROLL_WIDE := 10.0   # and how far from the ball he goes
static var RIDE := 0.34        # option plays: how long the ball stays in the back's stomach
static var RIDE_BY := 1.5      # and when it is decided even if he never gets there
static var PITCH_REACH := 11.0  # yards the pitch man can be away
static var PITCH_BACK := 0.3   # and how far behind the quarterback he has to be, at least
const SKIP_BUDGET := 11000     # microseconds a frame spent running through the computer's possessions
static var SKIP_PLAY := 0.4    # and seconds each of their plays stays up to be read,
static var SKIP_LAST := 1.6    # the last one longer
static var CONTEST_LEAD := 0.26  # seconds before he would touch it that a covering man leaves his feet
static var PLACED_OVER := 0.45  # a high pass leaves a man less of a play than this when it is over his head
static var CONTEST_RANGE := 2.2  # and how near the receiver he has to be to go up with him
static var CONTACT_GAP := 0.4   # seconds apart before two men meeting again is a new contact
static var DEAD_BALL := 0.9    # seconds, at most, a pass that got away is watched before the whistle
const BOX_DEPTH := DefFormations.BOX_DEPTH    # a defender this close to the line at the snap,
const BOX_HALF := DefFormations.BOX_HALF      # and this close to the ball, is counted in the box
## What is left to chance at the snap is rolled once, there and nowhere else:
## always this many numbers in this order, whatever the two calls are and
## whoever ends up using them (see _roll_snap).
const MOVE_ROLLS := 4          # for each defender: one for each pass-rush move
const PROTECT_ROLLS := 5       # for the protection: four pairs of linemen side by side, and the back
const READ_ROLLS := 2          # for each defender: how quick his read is, and how likely to be wrong
const ROLL_MOVES := 0          # where each lot starts
const ROLL_PROTECT := 44
const ROLL_READS := 49
const SNAP_ROLLS := 71
static var RUN_BLOCKERS := 3   # this many of the five linemen run blocking and the line is playing a run
const FOOLED_AT := 0.6         # the record of a play: a defender's read is judged by the play as it stood this long after the snap,
const HOLE_REACH := 1.5        # and a gap was filled if its man was this close to the runner as he came through it, with no blocker between them
static var TEMPO_HOLD := 0.4   # seconds a no-huddle or a spike has to be asked for
static var DEFENSE_BY := 15.0  # with this much of the play clock left, a defense that has not called one has its last call again,
static var DEFENSE_HURRY := 3.0  # or this long after an offense that did not huddle has called its play
static var DEFENSE_LEAST := 6.0  # but one that has had time to look at who came on: this long at least
static var DEFENSE_HOLD := 5.0  # and the play clock waits for it here
static var FAKE_SEEN := 0.75   # seconds a defender takes a fake for a kick, for the best there is at seeing it,
static var FAKE_FIELD := 0.55  # the same when they are setting up a punt return, with the field in front of them,
static var FAKE_WARY := 0.2    # and when they were told to look out for one,
static var FAKE_STEP := 0.012  # and more for each point he is short of that
static var SPIKE_AT := 0.12    # seconds the quarterback has the ball before he spikes it
static var KNEEL_AT := 0.35    # and before he takes a knee with it
const KNEEL_FOR := 2.0         # seconds he stays down there
const NO_LUCK := 0.5           # what every one of them is before the ball is snapped

var visual := true
var manual_step := false       # true = the owner calls step() itself
var post_time := 2.6           # seconds the result stays up before the next play
var break_time := 1.0          # seconds a quarter or halftime panel stays up at least
var replay := true             # after the final whistle: true = play again, false = emit `finished`
var rng := RandomNumberGenerator.new()
var input: InputProvider       # whoever runs the offense
var def_input: InputProvider   # whoever runs the defense; null = the CPU, with no say
var rules: GameState = null    # null = practice drives
var teams: Array[TeamData] = []
var controllers: Array[InputProvider] = [null, null]    # full game: one per team
var def_controllers: Array[InputProvider] = [null, null]    # and who runs its defense, if that is somebody else
var viewer: InputProvider = null    # an online game: the person at this screen, who sees his own side only; null = everybody shares it
var poss := 0                  # index in `teams` of the side on offense
var off_team: TeamData
var def_team: TeamData
var plays: Array[PlayData] = []              # what a person may call on offense
var cpu_plays: Array[PlayData] = []          # what the CPU calls on offense
var def_plays: Array[DefPlayData] = []       # what the CPU calls on defense
var user_def_plays: Array[DefPlayData] = []  # what a person may call on defense
var specials := {}                           # the plays from a kicking formation, by short name
var _def_waited := 0.0         # seconds since the offense called its play and the defense had not
var _wind_rng := RandomNumberGenerator.new()
var def_specials := {}                       # and the calls against them

var state: int = State.PLAY_CALL
var state_t := 0.0
var phase: int = Phase.DEAD
var time := 0.0                # seconds since the snap
var wind := Wind.new()         # what it does to a kick
var drive: Drive
var session := {"drives": 0, "touchdowns": 0}

var offense: Array[Player] = []
var defense: Array[Player] = []
var players: Array[Player] = []
var off_by_role := {}
var def_by_role := {}
var ball: Ball

var play: PlayData
var def_play: DefPlayData      # the defense as it is played: `def_called` with the overlay laid over it, set to the offense's side
var def_called: DefPlayData = null     # the call exactly as it came from the playbook; never altered
var def_overlay := DefOverlay.new()    # what the defense has chosen at the line on top of it
var def_packages: Array = []           # the stunts and blitzes that may be laid over a call at the line
var _def_turned := false       # the offense is running its play the other way from the one `def_called` was set against
var _def_laid: DefPlayData = null      # what _lay_defense last made of it all
var los_z := 25.0
var ball_x := 0.0
var run_aim_x := 0.0
var qb: Player
var rb: Player
var runner: Player             # run plays: whoever the play means to have the ball
var pre: PreSnap               # everybody who moves before the snap
var want_snap := false         # the quarterback has called for the ball
var reader: Player = null      # option plays: the defender left alone, to be read
var ride_at := -1.0            # when the back reached the quarterback on an option
var kept := false              # an option: the quarterback has kept it
var kept_at := 0.0
var pitch_to: Player = null    # the pitch on its way to him
var _pitch_line := 0.0         # and the line it may not be caught in front of
var user: Player = null        # the player the side with the ball is driving
var chaser: Player = null      # the player the side without the ball is driving
var _felt := {}                 # what each person's player is up against: see _feel_contact
var chaser_manual := false     # false = he is still playing his assignment
var chase_role := "MLB"        # who a person on defense starts each play as
var carrier: Player = null
var returning := false         # a turnover is being run back toward +Z
var pending_play: PlayData = null       # called, waiting for the other side
var pending_def: DefPlayData = null
var kicking: KickPlay = null   # the kick, on a play from a kicking formation; stays until the next play so it can be shown
var kick_at := 0.0
var tempo := ""                # how this down was reached: "no_huddle", "spike" or "" for a huddle
var last_play: PlayData = null         # the last play called from the playbooks, and the defense's:
var last_def: DefPlayData = null       # a team that does not huddle stays in their formations
var asking := ""               # what the offense is holding a button for after a play,
var asked_for := 0.0           # and for how long
var break_title := ""
var break_sub := ""
var arrival := ""              # how the offense got the ball: "kickoff", "punt", ...
var receivers: Array = [null, null, null, null, null]
var eligible: Array[Player] = []
var match_reads: MatchReads = null   # the receiver count a match coverage goes by: made at the snap

var run_declared_at := -1.0
var run_declared_fast := false
var qb_moved := false
var pass_thrown := false
var pass_caught := false
var catch_grace := 0.0
var last_broken_t := -10.0
var pass_assign_t := 0.0
var snap_rolls := PackedFloat32Array()     # this snap's numbers, each from 0 to 1 (see SNAP_ROLLS)
var run_fits := {}             # role -> what that defender answers for against a run (RunFits)
var fit_warnings: Array[Dictionary] = []   # and what is wrong with them as a whole: a gap nobody has, a side with no force
var fit_rev := 0               # goes up every time the fits are worked out again
var keys := RunKeys.new()      # what the offense has shown since the snap, tick by tick
var protection := PassProtection.new()
var called: PlayData           # the play as it was called, before any change at the line
var line_calls := {}           # role -> the assignment the quarterback has given him instead
var line_note := ""            # what the last call at the line did, for the person who made it
var line_note_at := -10.0      # and when, in seconds since the teams lined up
var pass_style: int = FC.TOUCH         # the last pass thrown: FC.LOB, TOUCH or BULLET
var catch_style: int = FC.CATCH_NONE   # how the receiver has been told to go for it
var catch_grade: int = CatchState.Grade.NONE   # and how well that was timed
var catch_called := -1.0       # how long before the ball got to him it was called (-1 = not yet)
var incomplete_why := ""       # "Out of bounds", when that is why a caught ball did not count
var caught_at := -10.0
var scramble_t := -1.0         # when the quarterback left the pocket; -1 = he is in it
var contain_spy: Player = null # the defender squaring up a scrambling quarterback
var last_result: PlayResult
var last_outcome := ""
var play_log: Array[PlayResult] = []
var stats := GameStats.new()     # and what everybody has done on them
var stuck_plays := 0
var trace := false             # collect a text log of events (tests and tuning)
var events: Array[String] = []
var _is_setup := false
var _skip_frame := -1
var _skip_hold := 0.0
var _finished_sent := false
var _dressed := {}             # the men standing in somebody else's place for this play
var user_manual := false       # running down under a kick: the person has taken hold of the stick
var _int_yards := 0.0
var _shed_cd := 0.0
var _gave_at := 0.0            # when the first of two handoffs was made
var _pocket_walk := false      # the passer is on the right stick: his feet are set
var _catch_ready := false      # the receiver has started going for the ball
var _loose_until := -1.0       # a pass that got away: when it is whistled dead if it has not landed
var _strafer: Player = null
var _ball_player: Player = null
## What has been noticed about the play in progress: who rushed, who got home,
## who made the tackle. It becomes the play's result. Nothing is rolled for it
## and nothing on the field reads it back.
var _tally: PlayResult = null
var _tied_up := {}             # the defenders a blocker has had hold of on this play
var _judged := {}              # the defenders whose read of this play has been looked at


func _ready() -> void:
	setup()


## Builds the teams, players and ball. Runs automatically when the node
## enters the tree; tests may call it directly. Safe to call twice.
func setup() -> void:
	if _is_setup:
		return
	_is_setup = true
	if teams.size() == 2:
		off_team = teams[0]
		def_team = teams[1]
	if off_team == null:
		off_team = Teams.offense_team(rng)
	if def_team == null:
		def_team = Teams.defense_team(rng)
	teams = [off_team, def_team]
	plays = OffensePlaybook.for_people()
	cpu_plays = OffensePlaybook.all()
	def_plays = DefensePlaybook.all()
	user_def_plays = DefensePlaybook.for_people()
	specials = OffensePlaybook.special_teams()
	def_specials = DefensePlaybook.special_teams()
	if rules != null:
		rules.teams = teams
		for i in 2:
			if controllers[i] == null:
				var bot := BotInput.new()
				bot.rng.seed = hash([rng.seed, i])
				controllers[i] = bot
			_adopt(controllers[i])
			_adopt(def_controllers[i])
		input = controllers[0]
		def_input = defense_of(1)
	else:
		if input == null:
			input = HumanInput.new()
		_adopt(input)
		_adopt(def_input)
	_new_day()
	_build_players()
	ball = Ball.new()
	ball.setup(visual)
	add_child(ball)
	if rules != null:
		start_game()
	else:
		start_drive()


## Sees which way the wind is blowing. It has dice of its own, so that the
## plays of a seeded game are the same whatever it does.
func _new_day() -> void:
	_wind_rng.seed = hash([rng.seed, "wind"])
	wind = Wind.of_the_day(_wind_rng)


func _adopt(p: InputProvider) -> void:
	if p != null and p.get_parent() == null:
		add_child(p)


## Puts the 22 players for the current offense and defense on the field,
## replacing whoever was there.
func _build_players() -> void:
	user = null
	chaser = null
	carrier = null
	receivers = [null, null, null, null, null]
	eligible.clear()
	if ball != null:
		ball.place(ball.position)
	for p: Player in players:
		remove_child(p)
		p.free()
	offense.clear()
	defense.clear()
	players.clear()
	off_by_role.clear()
	def_by_role.clear()
	for role: String in FC.OFF_ROLES:
		var p := Player.new()
		p.setup(off_team.roster[role], role, true, off_team, visual)
		add_child(p)
		offense.append(p)
		players.append(p)
		off_by_role[role] = p
	for role: String in FC.DEF_ROLES:
		var p := Player.new()
		p.setup(def_team.roster[role], role, false, def_team, visual)
		add_child(p)
		defense.append(p)
		players.append(p)
		def_by_role[role] = p
	qb = off_by_role["QB"]
	rb = off_by_role["RB"]
	_dressed.clear()


func _physics_process(dt: float) -> void:
	if manual_step:
		return
	if not skipping():
		step(dt)
		return
	if _skip_hold > 0.0:
		_skip_hold -= dt
		return
	# Once a frame, as much of the computer's possession as there is time for.
	var frame := Engine.get_process_frames()
	if frame == _skip_frame:
		return
	_skip_frame = frame
	var until := Time.get_ticks_usec() + SKIP_BUDGET
	var seen := play_log.size()
	while skipping() and Time.get_ticks_usec() < until:
		step(dt)
		if play_log.size() > seen:
			_skip_hold = SKIP_LAST if drive.over else SKIP_PLAY
			return


func _note(text: String) -> void:
	if trace:
		events.append("t=%.2f %s" % [time, text])


# ---------------------------------------------------------------- the clock between plays

## True while the clock and the play clock matter: a down in a full game.
func _on_the_clock() -> bool:
	return rules != null and drive != null and not drive.is_try


## Timeouts, the two clocks and what happens when one of them runs out. True
## when that has moved the game on to something else.
func _between_plays(dt: float) -> bool:
	if not _on_the_clock():
		return false
	for who: InputProvider in [input, def_input]:
		if who != null and who.timeout_pressed(self) and call_timeout(poss if who == input else 1 - poss):
			return true
	match rules.idle(dt):
		"warning":
			_warn()
		"period":
			if state != State.POST_PLAY:
				_apply_step(rules.next_step())
				return true
	if state == State.POST_PLAY or drive.over:
		return false
	if state == State.PLAY_CALL and pending_play != null and pending_def == null:
		# The defense could not call before it had seen who came on, so the
		# time that takes is not held against the offense.
		_def_waited += dt
		rules.play_clock = maxf(rules.play_clock, DEFENSE_HOLD)
		if (rules.play_clock <= DEFENSE_BY and _def_waited > DEFENSE_LEAST) or (tempo != "" and _def_waited > DEFENSE_HURRY):
			call_defense(_same_defense())
			return state != State.PLAY_CALL
	if rules.play_clock <= 0.0:
		_delay_of_game()
		return true
	return false


func _warn() -> void:
	announced.emit("TWO-MINUTE WARNING", "")


## Stops the clock for a team. At the line it sends everybody back to the
## huddle. False when it has none left, or this is no time for one.
func call_timeout(team: int) -> bool:
	if not _on_the_clock() or drive.over or state not in [State.POST_PLAY, State.PLAY_CALL, State.PRE_SNAP]:
		return false
	if not rules.take_timeout(team):
		return false
	var left := rules.timeouts[team]
	announced.emit("TIMEOUT", "%s: %s left" % [teams[team].nickname, "none" if left == 0 else str(left)])
	if state != State.POST_PLAY:
		_huddle()
		_set_state(State.PLAY_CALL)
	return true


func _delay_of_game() -> void:
	drive.penalize()
	rules.delay_of_game()
	announced.emit("DELAY OF GAME", "%s, %s" % [teams[poss].nickname, drive.down_text()])
	_huddle()
	_set_state(State.PLAY_CALL)


## What the defense plays when nobody has said: the last thing it called.
func _same_defense() -> DefPlayData:
	return last_def if last_def != null else PlayCaller.pick_defense(def_plays, def_team.scheme, drive, rng)


## True just after a play when the offense may go without a huddle.
func can_hurry() -> bool:
	return state == State.POST_PLAY and _on_the_clock() and not drive.over and not rules.period_done() \
			and rules.may_hurry() and last_play != null and play != null and play.formation == last_play.formation


## True just after a play when spiking the ball would do some good.
func can_spike() -> bool:
	return state == State.POST_PLAY and _on_the_clock() and not drive.over and not rules.period_done() \
			and rules.may_hurry() and rules.running and drive.down < 4


## True when the quarterback may take a knee: any down from scrimmage that was
## huddled for.
func can_kneel() -> bool:
	return rules != null and drive != null and not drive.is_try and not only_kicks() and tempo == ""


## A no-huddle or a spike is asked for by holding a button. True once it has
## been held long enough and the teams are on their way to the line.
func _step_tempo(dt: float) -> bool:
	var want := input.tempo_held(self)
	if (want == "no_huddle" and not can_hurry()) or (want == "spike" and not can_spike()):
		want = ""
	if want != asking:
		asking = want
		asked_for = 0.0
	if want == "":
		return false
	asked_for += dt
	if asked_for < TEMPO_HOLD:
		return false
	asking = ""
	rules.next_step()            # it is the next down, and they are already on their way to it
	_muster(want)
	return true


## Everybody runs from where the play ended to the line for the next one.
## With no huddle they stay in the formation they were in, and the plays to
## choose from are the ones it has; for a spike there is nothing to choose.
func _muster(how: String) -> void:
	var from := _where_they_are()
	_huddle()
	tempo = how
	arrival = ""
	if how == "spike":
		pending_play = specials["spike"]
		pending_def = _same_defense()
		_set_state(State.PLAY_CALL)
		for p: Player in from:
			p.position = from[p]
		_line_up_if_ready()
		return
	play = last_play
	def_called = _same_defense()
	_dress("", "", Personnel.of(play), DefPersonnel.of(def_called))
	_def_turned = play.flipped
	def_overlay.clear()
	_lay_defense()
	pre = PreSnap.new(self)
	_send_from(from, _line_spots())
	_set_state(State.PLAY_CALL)


func _where_they_are() -> Dictionary:
	var out := {}
	for p: Player in players:
		out[p] = p.position
	return out


## Where the play and the defense on the field have everybody stand.
func _line_spots() -> Dictionary:
	var out := {}
	for role: String in play.positions:
		out[off_by_role[role]] = FieldGeo.play_to_world(play.positions[role], ball_x, los_z)
	var dpos := def_play.resolve(play)
	for role: String in dpos:
		out[def_by_role[role]] = _def_spot(dpos[role])
	return out


## Puts them back where they were and sends them to their places from there.
func _send_from(from: Dictionary, to: Dictionary) -> void:
	for p: Player in to:
		p.position = from.get(p, p.position)
		var way: Array[Vector3] = [to[p]]
		if p.is_offense:
			way = pre.way_across(p.position, to[p])
		pre.send(p, way, PreSnap.HURRY)
		if not pre.going.has(p):
			pre.arrive(p, to[p])


## The plays an offense may call on this down: all of them, or after no huddle
## the ones from the formation it is standing in.
func allowed_plays(from: Array[PlayData]) -> Array[PlayData]:
	if tempo != "no_huddle" or last_play == null:
		return from
	return from.filter(may_call)


func may_call(p: PlayData) -> bool:
	return tempo != "no_huddle" or last_play == null or (p.src == last_play.src and p.formation.to_lower() == last_play.formation.to_lower())


## The same for a defense, which has no time to change either.
func allowed_calls(from: Array[DefPlayData]) -> Array[DefPlayData]:
	if tempo != "no_huddle" or last_def == null:
		return from
	return from.filter(may_defend)


func may_defend(d: DefPlayData) -> bool:
	return tempo != "no_huddle" or last_def == null or (d.src == last_def.src and d.formation.to_lower() == last_def.formation.to_lower())


# ---------------------------------------------------------------- flow

func start_drive() -> void:
	drive = Drive.new()
	_huddle()
	_set_state(State.PLAY_CALL)


## Full game: the opening kickoff.
func start_game() -> void:
	_apply_step(rules.start())


## Full game: throws the score away and kicks off again.
func new_game() -> void:
	var fresh := GameState.new(rules.quarter_len, rng.randi() % 2)
	fresh.teams = teams
	fresh.live_kickoffs = rules.live_kickoffs
	rules = fresh
	play_log.clear()
	stats = GameStats.new()
	last_result = null
	last_play = null
	last_def = null
	for c: InputProvider in people():
		c.set_chew(false)
		c.chewing = false
	_new_day()
	start_game()


## Who runs a team's defense in a full game.
func defense_of(team: int) -> InputProvider:
	return def_controllers[team] if def_controllers[team] != null else controllers[team]


## Everybody playing this game, whether or not they are on the field now.
func people() -> Array[InputProvider]:
	var out: Array[InputProvider] = []
	var all: Array = controllers + def_controllers if rules != null else [input, def_input]
	for c: InputProvider in all:
		if is_human(c) and not out.has(c):
			out.append(c)
	return out


## True while a person who plays only one side of the ball is waiting for the
## computer to play the other. These possessions are run through quickly.
func skipping() -> bool:
	return rules != null and state != State.GAME_OVER and not is_human(input) and not is_human(def_input) and not people().is_empty()


func flipped() -> bool:
	return poss == 1


func is_human(p: InputProvider) -> bool:
	return p != null and p.manual_defense()


## True when the screen belongs to somebody online who does not have the ball,
## and nothing on it may give away what the offense is up to.
func hides_offense() -> bool:
	return viewer != null and viewer != input


## The provider steering the man with the ball, or null when the computer is.
func ball_provider() -> InputProvider:
	if not returning:
		return input
	return def_input if is_human(def_input) else null


## The provider steering a defender (or, on a return, a pursuer), or null.
func chase_provider() -> InputProvider:
	var p := input if returning else def_input
	return p if is_human(p) else null


## The side trying to bring the ball carrier down.
func tacklers() -> Array[Player]:
	return offense if returning else defense


## Which way a turnover is run back: toward the offense's own goal line.
func return_dir() -> float:
	return 1.0


## The kicking plays that can be called right now: the ones for a try, for a
## kickoff, or for any down that was huddled for.
func offered_specials() -> Array[PlayData]:
	var out: Array[PlayData] = []
	if rules == null or drive == null:
		return out
	if drive.is_try:
		out.append(specials["pat"])
		out.append(specials["pat_drop"])
	elif drive.is_kickoff:
		for id: String in ["kick_deep", "squib", "onside"]:
			out.append(specials[id])
	elif tempo == "no_huddle":
		pass                     # the kicker is not on the field
	else:
		if drive.after_fair:
			out.append(specials["free_place"])
			out.append(specials["free_drop"])
		if not drive.free_only:
			var ids: Array[String] = ["punt", "field_goal", "pooch", "rugby", "fake_punt_run", "fake_punt_pass", "drop_kick", "fake_fg_run", "fake_fg_pass"]
			if in_field_goal_range():
				ids = ["field_goal", "punt", "pooch", "rugby", "fake_fg_run", "fake_fg_pass", "drop_kick", "fake_punt_run", "fake_punt_pass"]
			for id: String in ids:
				out.append(specials[id])
	return out


func in_field_goal_range() -> bool:
	return KickResolver.kick_length(drive.ball_on) <= PlayCaller.FG_RANGE + 4.0


## The calls against a kick that can be made right now.
func offered_against() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = []
	if rules == null or drive == null or tempo == "no_huddle":
		return out
	var ids: Array[String] = []
	if drive.is_kickoff:
		ids = ["kick_return", "hands"]
	elif drive.is_try:
		ids = ["fg_block", "fg_safe"]
	else:
		ids = ["punt_return", "punt_block", "punt_safe", "fg_block", "fg_safe"]
		if in_field_goal_range():
			ids = ["fg_block", "fg_safe", "punt_return", "punt_block", "punt_safe"]
	for id: String in ids:
		out.append(def_specials[id])
	return out


## True when nothing but a kick can be called: a kickoff, or a fair catch kick
## with no time left.
func only_kicks() -> bool:
	return rules != null and drive != null and (drive.is_kickoff or drive.free_only)


## Whoever plays for a team at all. Somebody who plays only one side of the
## ball still has his team's kicks, whichever side of them it is on.
func _person_of(team: int) -> InputProvider:
	for c: InputProvider in [controllers[team], def_controllers[team]]:
		if is_human(c):
			return c
	return null


## Hands the kicking game to the people, or gives the two sides back to
## whoever ordinarily runs them.
func _take_sides(kicks: bool) -> void:
	if rules == null:
		return
	input = controllers[poss]
	def_input = defense_of(1 - poss)
	if kicks:
		var a := _person_of(poss)
		var b := _person_of(1 - poss)
		input = a if a != null else input
		def_input = b if b != null else def_input


func _give_ball_to(team: int) -> void:
	if team == poss and not players.is_empty() and off_team == teams[team]:
		return
	poss = team
	off_team = teams[team]
	def_team = teams[1 - team]
	input = controllers[team]
	def_input = defense_of(1 - team)
	_build_players()
	possession_changed.emit()


## Sets up whatever GameState says comes next.
func _apply_step(step: Dictionary) -> void:
	match step.get("kind", "down"):
		"over":
			_set_state(State.GAME_OVER)
		"break":
			wind = wind.later(_wind_rng)
			break_title = step.get("title", "")
			break_sub = step.get("sub", "")
			_set_state(State.BREAK)
		"try":
			_give_ball_to(step["team"])
			drive = Drive.new_try()
			arrival = "try"
			_huddle()
			_set_state(State.PLAY_CALL)
		"drive":
			_give_ball_to(step["team"])
			drive = Drive.new(step["ball_on"])
			drive.ball_x = step["ball_x"]
			drive.after_fair = step.get("fair", false)
			drive.free_only = step.get("free_only", false)
			arrival = step.get("why", "")
			_huddle()
			_set_state(State.PLAY_CALL)
		"kickoff":
			_give_ball_to(step["team"])
			drive = Drive.new_kickoff(step["ball_on"])
			arrival = "kick_from_" + String(step["why"])
			_huddle()
			_set_state(State.PLAY_CALL)
		_:
			arrival = ""
			_huddle()
			_set_state(State.PLAY_CALL)


## Anybody in the game, even if the other side of the ball ended it.
func _person_confirms() -> bool:
	for c: InputProvider in people():
		if c.confirm_pressed():
			return true
	return false


## True once the people playing (or, with nobody at the controls, the bots)
## have asked to move on.
func _anyone_confirms() -> bool:
	var people := false
	for c: InputProvider in [input, def_input]:
		if is_human(c):
			people = true
			if c.confirm_pressed():
				return true
	return not people


func _set_state(s: int) -> void:
	state = s
	state_t = 0.0
	PlayerFigure.at_ease = s not in [State.PRE_SNAP, State.LIVE]
	state_changed.emit(s)


func step(dt: float) -> void:
	state_t += dt
	input.tick(self, dt)
	if def_input != null:
		def_input.tick(self, dt)
	if state in [State.PLAY_CALL, State.PRE_SNAP, State.POST_PLAY] and _between_plays(dt):
		return
	match state:
		State.PLAY_CALL:
			if tempo == "no_huddle" and pre != null:
				pre.step(dt, false, true)
			if pending_play == null:
				var p := input.pick_play(self)
				if p != null:
					call_play(p)
			if state == State.PLAY_CALL and pending_play != null and pending_def == null and def_input != null:
				var d := def_input.pick_defense(self)
				if d != null:
					call_defense(d)
		State.PRE_SNAP:
			_pre_snap_defense()
			if input.flip_pressed():
				flip_play()
			if kicking != null:
				_ready_kick(dt)
			_make_line_calls()
			if state_t > 0.6 and input.snap_pressed():
				want_snap = true
			elif input.at_menu():
				want_snap = false
			pre.step(dt, want_snap, input.at_menu())
			if want_snap and pre.ready():
				snap()
			else:
				pre.missed_mark()
		State.LIVE:
			_step_live(dt)
		State.POST_PLAY:
			_step_post(dt)
		State.DRIVE_OVER:
			_coast(dt)
			# Whoever is practising says when the next one starts: on defense
			# that is not the computer that had the ball.
			var whose := def_input if is_human(def_input) and not is_human(input) else input
			if state_t > 1.0 and whose.confirm_pressed():
				start_drive()
		State.BREAK:
			_coast(dt)
			if state_t > break_time and _anyone_confirms():
				_apply_step(rules.next_step())
		State.GAME_OVER:
			_coast(dt)
			if replay:
				if state_t > 1.5 and _person_confirms():
					new_game()
			elif state_t > 1.5 and not _finished_sent and (people().is_empty() or _person_confirms()):
				_finished_sent = true
				finished.emit()
	if visual:
		var over := state == State.DRIVE_OVER or state == State.GAME_OVER
		# The ring marks the player a person is steering. With nobody at the
		# controls (a demo) it follows the ball instead.
		var people := is_human(input) or is_human(def_input)
		var show_user := not people or is_human(ball_provider())
		var show_chaser := true
		if viewer != null:
			# Online a person has the ring under his own man only. Before the
			# snap the other one would say who is getting the ball.
			show_user = ball_provider() == viewer
			show_chaser = chase_provider() == viewer
		for p: Player in players:
			p.selected = ((p == user and show_user) or (p == chaser and show_chaser)) and not over
		if user != null and ball_provider() != null:
			user.ring_color = ball_provider().tint
		if chaser != null and chase_provider() != null:
			chaser.ring_color = chase_provider().tint


## Chooses the offensive play. The play-call screen calls this for a human.
## The teams line up once the defense has called too; with nobody running the
## defense the CPU answers straight away.
func call_play(p: PlayData) -> void:
	if state != State.PLAY_CALL or pending_play != null or not may_call(p):
		return
	pending_play = p
	_def_waited = 0.0
	if def_input == null:
		pending_def = PlayCaller.pick_defense(def_plays, def_team.scheme, drive, rng)
	_line_up_if_ready()


## Chooses the defensive play. The offense goes first: nobody can call a
## defense until he has seen who is on the field.
func call_defense(d: DefPlayData) -> void:
	if state != State.PLAY_CALL or pending_play == null or pending_def != null or not may_defend(d):
		return
	pending_def = d
	_line_up_if_ready()


func _line_up_if_ready() -> void:
	if pending_play == null or pending_def == null:
		return
	if _on_the_clock() and tempo == "":
		match rules.break_huddle(input.huddle_time(self)):
			"warning":
				_warn()
			"period":
				_apply_step(rules.next_step())
				return
	var from := _where_they_are()
	if pending_play.kind == "pat":
		drive.ball_on = FC.PAT_SPOT
	play = GoalLine.adapt(pending_play, drive.ball_on, drive.ball_x)
	def_called = pending_def
	if play.unit == "" and def_called.unit != "":
		def_called = _same_defense()     # the kicking team never came on, so neither do they
	if play.unit != "":
		_take_sides(true)
	# A defense sets its strong side to the offense's, whichever way that is.
	_def_turned = pending_play.flipped
	def_overlay.clear()
	_lay_defense()
	if not pending_play.is_special():
		last_play = pending_play
	if def_called.unit == "":
		last_def = def_called
	_setup_play()
	if tempo != "":
		_send_from(from, _where_they_are())
	_set_state(State.PRE_SNAP)


## What the defense can see of the play that has been called: who has come on
## for it (see Personnel). "" until there is one.
func offense_seen() -> String:
	return Personnel.seen(off_team, pending_play) if pending_play != null else ""


## Sends a kicking unit on for one play, or another grouping of men on
## either side. With "" for both sides and nobody asked for it puts everybody
## back where he belongs.
func _dress(unit: String, def_unit: String, group: String = Personnel.USUAL, def_group: String = DefPersonnel.USUAL) -> void:
	var want := {}
	var others := Personnel.men(off_team, group)
	for role: String in others:
		want[off_by_role[role]] = others[role]
	if unit != "" and off_team.roster.has(FC.KICKER):
		var men := SpecialTeams.men(off_team, unit, FC.OFF_ROLES)
		for role: String in men:
			want[off_by_role[role]] = men[role]
		if play.id == "special.fake_punt_pass":
			want[qb] = SpecialTeams.who_can_throw(men["QB"])
	if def_unit != "":
		var men := SpecialTeams.men(def_team, def_unit, FC.DEF_ROLES)
		for role: String in men:
			want[def_by_role[role]] = men[role]
	else:
		var men := DefPersonnel.men(def_team, def_group)
		for role: String in men:
			want[def_by_role[role]] = men[role]
	for p: Player in _dressed.keys():
		if not want.has(p):
			p.redress((off_team if p.is_offense else def_team).roster[p.home_role], p.home_role)
			p.visiting = false
			_dressed.erase(p)
	for p: Player in want:
		var home: PlayerData = (off_team if p.is_offense else def_team).roster[p.home_role]
		p.redress(want[p], SpecialTeams.place_of(off_team if p.is_offense else def_team, want[p]))
		p.visiting = want[p] != home and not p.is_offense and def_unit == ""
		if want[p] == home:
			_dressed.erase(p)
		else:
			_dressed[p] = true


func _huddle() -> void:
	pending_play = null
	pending_def = null
	tempo = ""
	returning = false
	chaser = null
	_restore_roles()
	kicking = null
	_dress("", "")
	_take_sides(drive.is_kickoff or drive.free_only)
	los_z = FieldGeo.z_from_yards(drive.ball_on)
	ball_x = drive.ball_x
	var centre := Vector3(ball_x, 0.0, minf(los_z + 7.0, FC.GOAL_Z + FC.END_DEPTH - 3.0))
	for i in offense.size():
		var a := TAU * i / offense.size()
		var pos := centre + Vector3(cos(a), 0.0, sin(a)) * 2.3
		var to_c := centre - pos
		offense[i].reset_for_play(pos, atan2(-to_c.x, -to_c.z), "idle")
		offense[i].brain = Brain.new()
	var base := def_plays[0].positions
	for role: String in base:
		var v: Vector2 = base[role]
		var pos := FieldGeo.clamp_to_field(Vector3(ball_x + v.x, 0.0, los_z - v.y - 1.0), 1.5)
		var pl: Player = def_by_role[role]
		pl.reset_for_play(pos, PI, "idle")
		pl.brain = Brain.new()
	ball.place(Vector3(ball_x, 0.13, los_z))
	user = null
	carrier = null
	phase = Phase.DEAD


## Two men can trade jobs for one snap (see flip_play). This puts it right.
func _restore_roles() -> void:
	for p: Player in players:
		p.role = p.home_role
		(off_by_role if p.is_offense else def_by_role)[p.home_role] = p


## The defense as it is played on this snap: the call from the playbook, any
## package chosen at the line laid over it, and the whole set to the other
## side when the offense has flipped. This is the only place `def_play` is
## made. The package goes on before the call is turned round, so it stays on
## the call's strong side; with nothing chosen and nothing flipped `def_play`
## is the playbook's own call.
##
## A call whose front goes to the offense's strong side is turned by where
## that side is as the offense stands now, whichever way its play was drawn:
## it is turned when the strong side is the offense's left. With no strong
## side to go by it turns with the play, as every other call does.
func _lay_defense() -> void:
	var base := def_called
	if not def_overlay.keeps_the_call():
		base = StuntPackage.apply(def_called, def_overlay.stunt, def_overlay.stunt_side)
	var turned := _def_turned
	if def_called.to_strength and play != null:
		var strong := DefPlayData.strength(play.positions)
		if strong != 0:
			turned = strong < 0
	def_play = base.mirrored() if turned else base
	_def_laid = def_play


func _setup_play() -> void:
	if def_play != _def_laid:
		# A call handed straight to the match is taken as it stands.
		def_called = def_play
		_def_turned = false
		_def_laid = def_play
	if not def_overlay.is_plain():
		def_overlay.clear()
		_lay_defense()
	_restore_roles()
	los_z = FieldGeo.z_from_yards(drive.ball_on)
	ball_x = drive.ball_x
	run_aim_x = play.aim_x
	receivers = [null, null, null, null, null]
	eligible.clear()
	qb = off_by_role["QB"]
	rb = off_by_role["RB"]
	runner = off_by_role[play.carrier]
	reader = null
	ride_at = -1.0
	kept = false
	pitch_to = null
	want_snap = false
	_dress(play.unit, def_play.unit, Personnel.of(play), DefPersonnel.of(def_play))

	for role: String in play.positions:
		var pl: Player = off_by_role[role]
		var wp := FieldGeo.play_to_world(play.positions[role], ball_x, los_z)
		var st := "stance2"
		if role in FC.OL_ROLES or (Formations.on_line(play.positions[role]) and RouteLibrary.is_attached(role, play.positions)):
			st = "stance3"
		elif role == "QB":
			st = "stance_qb" if wp.z < los_z + 3.0 else "stance2"
		if play.unit != "":
			# With the line backed up against his own goal the kicker cannot
			# stand as far behind it as he would like.
			wp = FieldGeo.clamp_to_field(wp, 0.8)
			st = _kick_stance(role, st)
		pl.reset_for_play(wp, 0.0, st)
	for role: String in play.assign:
		var pl: Player = off_by_role[role]
		pl.brain = _make_off_brain(pl, play.assign[role])

	called = play
	line_calls.clear()
	line_note = ""
	line_note_at = -10.0
	protection = PassProtection.new(play.protection, play.roll_side())

	var dpos := def_play.resolve(play)
	var def_group := DefPersonnel.of(def_play)
	for role: String in dpos:
		var pl: Player = def_by_role[role]
		pl.reset_for_play(_def_spot(dpos[role]), PI, "stance3" if DefPersonnel.kind(def_group, role) == "DL" else "stance2")
	snap_rolls.resize(SNAP_ROLLS)
	snap_rolls.fill(NO_LUCK)
	_brief_defense(dpos)
	pre = PreSnap.new(self)
	ball.place(Vector3(ball_x, 0.13, los_z))
	user = null
	if play.unit != "":
		pass                     # nobody has a ring under him: it would tell a fake from the kick
	elif play.kind == "pass":
		user = qb
	elif play.kind == "run":
		user = runner
	elif play.kind == "rpo":
		user = qb
	carrier = null
	returning = false
	kicking = KickPlay.new(self) if play.unit != "" else null
	user_manual = false
	chaser = null
	chaser_manual = false
	if chase_provider() != null:
		chaser = def_by_role.get(chase_role, def_by_role["MLB"])
		if def_play.unit != "":
			chaser = def_by_role[SpecialTeams.STARTS_AS.get(def_play.id, SpecialTeams.RETURNER)]
	phase = Phase.DEAD
	time = 0.0
	events.clear()
	run_declared_at = -1.0
	run_declared_fast = false
	qb_moved = false
	pass_thrown = false
	pass_caught = false
	catch_grace = 0.0
	last_broken_t = -10.0
	pass_assign_t = 0.0
	catch_style = FC.CATCH_NONE
	caught_at = -10.0
	scramble_t = -1.0
	contain_spy = null
	match_reads = null
	_pocket_walk = false
	_catch_ready = false
	_strafer = null
	_ball_player = null


func _def_spot(v: Vector2) -> Vector3:
	var wp := FieldGeo.clamp_to_field(Vector3(ball_x + v.x, 0.0, los_z - v.y), 1.5)
	wp.z = minf(wp.z, los_z - (KickPlay.FREE_AT if play.free else 0.8))     # a fair catch kick is given ten yards
	return wp


## Tells every defender what he is doing on this play. Nothing is rolled
## here, so it can be done again whenever the call changes at the line.
func _brief_defense(dpos: Dictionary) -> void:
	var front := RushFront.assign(dpos, def_play.assign, play.positions)
	for role: String in def_play.assign:
		var pl: Player = def_by_role[role]
		pl.brain = _make_def_brain(pl, def_play.assign[role])
		if dpos.has(role):
			pl.down = (dpos[role] as Vector2).y <= RushFront.ON_LINE
		if front.has(role):
			var db := pl.brain as DefenderBrain
			db.gap = front[role]["gap"]
			db.tech = front[role]["tech"]
	_hand_out_rolls()
	_fit_defense(dpos)


## Works out every defender's run fit and tells him. `spots` is where the
## eleven are going to stand and `off_positions` where the offense is, for a
## line-up that is still walking to its places; left out, it is where
## everybody stands right now. Nothing is rolled, so it is done again whenever
## the line-up changes: a new call, a flip, a man in motion, the snap itself.
func _fit_defense(spots: Dictionary = {}, off_positions: Dictionary = {}) -> void:
	fit_rev += 1
	run_fits = {}
	fit_warnings = []
	if play != null and def_play != null and not play.is_kick():
		var off := play.positions if off_positions.is_empty() else off_positions
		var at := spots
		if at.is_empty():
			at = {}
			for role: String in def_by_role:
				var pl: Player = def_by_role[role]
				at[role] = Vector2(pl.position.x - ball_x, los_z - pl.position.z)
		run_fits = RunFits.assign(at, def_play.assign, off, def_play.fits)
		fit_warnings = RunFits.check(run_fits, RunFits.gaps(off))
	for role: String in def_by_role:
		var db := (def_by_role[role] as Player).brain as DefenderBrain
		if db != null:
			db.take_fit(def_by_role[role], run_fits.get(role, {}))


## Rolls this snap's numbers and gives them out. This is the only thing
## rolled between the huddle and the snap, and it is always SNAP_ROLLS
## numbers: a flip, a motion or a change of call at the line never moves what
## comes after it.
func _roll_snap() -> void:
	snap_rolls.resize(SNAP_ROLLS)
	for i in SNAP_ROLLS:
		snap_rolls[i] = rng.randf()
	_hand_out_rolls()


## Gives each defender his share of the snap's numbers: the two his reads go
## by, the one a jam at the line goes by, and for a rusher the move he starts
## with. A man in coverage has no use for his pass-rush numbers, so the first
## of them is the one for his jam.
func _hand_out_rolls() -> void:
	if snap_rolls.size() < SNAP_ROLLS:
		snap_rolls.resize(SNAP_ROLLS)
		snap_rolls.fill(NO_LUCK)
	for i in defense.size():
		var pl := defense[i]
		var db := pl.brain as DefenderBrain
		if db == null:
			continue
		var at := ROLL_MOVES + i * MOVE_ROLLS
		db.u_read = snap_rolls[ROLL_READS + i * READ_ROLLS]
		db.u_err = snap_rolls[ROLL_READS + i * READ_ROLLS + 1]
		db.jam_roll = snap_rolls[at]
		if db.kind != DefenderBrain.Kind.RUSH:
			continue
		var job: Dictionary = def_play.assign.get(pl.role, {})
		if job.has("move"):
			db.rush = job["move"]
		else:
			db.choose_rush(pl, Array(snap_rolls.slice(at, at + MOVE_ROLLS)), _across_from(pl))


## The offensive lineman nearest along the line to where a defender stands.
func _across_from(d: Player) -> Player:
	var best: Player = null
	for role: String in FC.OL_ROLES:
		var o: Player = off_by_role[role]
		if best == null or absf(o.position.x - d.position.x) < absf(best.position.x - d.position.x):
			best = o
	return best


## A man-to-man defender who is up on a receiver at the snap is there to jam
## him as he comes off the line.
func _set_press() -> void:
	for d: Player in defense:
		var db := d.brain as DefenderBrain
		if db != null and db.kind == DefenderBrain.Kind.MAN and db.man != null:
			db.pressing = db.man.brain is RouteRunner and DefenderBrain.in_press(d, db.man, los_z)


func _route_point(v: Vector2) -> Vector3:
	return FieldGeo.clamp_to_field(FieldGeo.play_to_world(v, ball_x, los_z), 1.5)


## Where a back waits to pick up a rusher.
func _back_set_point(pl: Player) -> Vector3:
	if absf(pl.position.x - ball_x) > Formations.ATTACHED_X:
		return pl.position        # split out wide: hold his ground
	return qb.position + Vector3(signf(pl.position.x - ball_x + 0.01) * 1.5, 0.0, 1.0)


func _make_off_brain(pl: Player, a: Dictionary) -> Brain:
	match a["type"]:
		"route":
			var rr := RouteRunner.new()
			for v: Vector2 in a["points"]:
				rr.points.append(_route_point(v))
			rr.settle = a["settle"]
			for v: Vector2 in a.get("alt", []):
				rr.alt.append(_route_point(v))
			rr.read = a.get("read", "")
			var button: int = a.get("button", -1)
			if button >= 0:
				receivers[button] = pl
			eligible.append(pl)
			if a.get("tom", false):
				var tc := EdgeChip.new()
				tc.route = rr
				tc.way = signf(pl.position.x - ball_x) if absf(pl.position.x - ball_x) > 0.3 else 1.0
				return tc
			var chip: float = a.get("chip", 0.0)
			if chip > 0.0:
				var cr := ChipRelease.new()
				cr.mode = Blocker.Mode.PASS
				cr.set_point = _back_set_point(pl)
				cr.route = rr
				cr.left = chip * ChipRelease.LEFT
				return cr
			return rr
		"pass_block":
			var b := ScreenBlock.new() if a.get("set", "") == "screen" else Blocker.new()
			b.mode = Blocker.Mode.PASS
			if b is ScreenBlock:
				(b as ScreenBlock).way = signf(float(a.get("way", 1.0)))
				(b as ScreenBlock).wide = a.get("wide", 5.0)
			var inward := -signf(pl.position.x - ball_x) * 0.3
			b.set_point = pl.position + Vector3(inward, 0.0, 1.6)
			if pl == rb:
				b.set_point = _back_set_point(pl)
			if a.has("spot"):
				b.set_point = FieldGeo.play_to_world(a["spot"], ball_x, los_z)
			return b
		"run_block":
			var b := Blocker.new()
			b.mode = Blocker.Mode.RUN
			return b
		"block":
			var b := Blocker.new()
			b.mode = Blocker.Mode.STALK if a["block"] == "stalk" else Blocker.Mode.RUN
			b.job = a
			return b
		"pitch":
			var pm := PitchBrain.new()
			pm.side = a["side"]
			return pm
		"stalk":
			var b := Blocker.new()
			b.mode = Blocker.Mode.STALK
			return b
		"qb_run", "qb_option":
			var pb := _path_brain(a["path"])
			if a.has("mesh"):
				pb = _path_brain([a["mesh"]])
				pb.keep_going = false
				pb.speed_frac = 0.45
				pb.face = Vector3(0, 0, -1)
			elif a.has("delay"):
				pb.speed_frac = 0.55
			return pb
		"fake":
			var pb := _path_brain(a["path"])
			pb.keep_going = false
			pb.then = Blocker.new()
			pb.then.mode = Blocker.Mode.PASS if play.kind == "pass" else Blocker.Mode.RUN
			return pb
		"qb_handoff", "qb_pa":
			var pb := PathBrain.new()
			pb.points.append(FieldGeo.play_to_world(a["mesh"], ball_x, los_z))
			pb.speed_frac = 0.7
			return pb
		"qb_toss":
			var pb := PathBrain.new()
			pb.points.append(FieldGeo.play_to_world(a["to"], ball_x, los_z))
			pb.speed_frac = 0.6
			return pb
		"run", "via":
			var pb := PathBrain.new()
			for v: Vector2 in a["path"]:
				pb.points.append(FieldGeo.play_to_world(v, ball_x, los_z))
			pb.keep_going = true
			pb.wait = a.get("wait", 0.0)
			pb.speed_frac = a.get("pace", 1.0)
			pb.gate = a.get("gate", 0)
			return pb
		"kick":
			pass        # he waits for the snap; the match kicks it
	return Brain.new()


func _path_brain(path: Array) -> PathBrain:
	var pb := PathBrain.new()
	for v: Vector2 in path:
		pb.points.append(FieldGeo.play_to_world(v, ball_x, los_z))
	pb.keep_going = true
	return pb


func _make_def_brain(pl: Player, a: Dictionary) -> Brain:
	var b := DefenderBrain.new()
	# How long he takes to see a loose quarterback for what he is goes by how
	# well he reads plays. What he makes of a run or a fake he gets from
	# watching it (DefenderBrain.see).
	var rec := pl.data.play_recognition
	match a["type"]:
		"rush":
			b.kind = DefenderBrain.Kind.RUSH
			b.read_delay = 0.12
		"man":
			b.kind = DefenderBrain.Kind.MAN
			b.man = off_by_role[a["target"]]
			b.read_delay = 0.95 + (99 - rec) * 0.01
			if a["target"] == "RB":
				b.read_delay = 0.3
		"zone":
			b.kind = DefenderBrain.Kind.ZONE
			var at: Vector2 = a["at"]
			b.landmark = FieldGeo.clamp_to_field(Vector3(ball_x + at.x, 0.0, los_z - at.y), 2.0)
			b.deep = a["deep"]
			b.radius = a["radius"]
			b.max_depth = a.get("max_depth", 0.0)
			b.carry = a.get("carry", false)
			b.reads = a.get("match", "")
			b.side = MatchReads.side_for(at.x)
			b.contain_delay = 0.25 + (99 - rec) * 0.008
			# A deep zone with a floor is a linebacker running back from the
			# line: he reads it sooner than a safety.
			b.read_delay = (0.75 if b.deep else 0.32) + (99 - rec) * 0.008
			if b.deep and b.max_depth > 0.0:
				b.read_delay = 0.5 + (99 - rec) * 0.008
	if b.kind != DefenderBrain.Kind.RUSH:
		b.read_steps = DefenderBrain.read_time(pl)
	return b


# ---------------------------------------------------------------- calls at the line

func _line_note(text: String) -> void:
	line_note = text
	line_note_at = state_t


## True while the quarterback may change the protection or a route.
func can_call() -> bool:
	return state == State.PRE_SNAP and play != null and play.kind == "pass" and play.unit == ""


## True while the person on offense is holding the ratings button at the line,
## and this is his screen.
func showing_ratings() -> bool:
	return state == State.PRE_SNAP and play != null and is_human(input) and input.ratings_held() and not hides_offense()


## A protection call from PassProtection.LABELS. Returns false, and says why in
## `line_note`, if it makes no sense for this play.
func call_protection(id: String) -> bool:
	if not can_call() or not PassProtection.LABELS.has(id):
		return false
	var said: String = PassProtection.LABELS[id]
	match id:
		"naked", "boot":
			if not play.play_action:
				_line_note("%s needs a play-action pass" % said)
				return false
			protection.call_line(id, called.roll_side())
		"tom":
			var who := _chipper()
			if who == "":
				_line_note("Nobody is next to the line to chip")
				return false
			var a := _route_of(who)
			a.erase("chip")
			a["tom"] = true
			_give(who, a)
			said = "Tom: %s chips the edge" % who
		"stay":
			var kept: Array[String] = []
			for role: String in ["RB", "Y"]:
				if RouteLibrary.is_attached(role, called.at_snap()):
					_give(role, {"type": "pass_block"})
					kept.append(role)
			if kept.is_empty():
				_line_note("Nobody is close enough to stay in")
				return false
			said = "Stay: %s in to block" % " and ".join(kept)
		"scan":
			if not RouteLibrary.is_attached("RB", called.at_snap()):
				_line_note("The back is split out")
				return false
			_give("RB", {"type": "pass_block"})
			protection.scan = true
		"free":
			var a := _route_of("RB")
			a.erase("chip")
			a.erase("tom")
			_give("RB", a)
			said = "Free release: the back is out"
		"mike":
			_next_mike()
			said = "Mike is %d" % protection.mike.data.number if protection.mike != null else "No linebacker to point out"
		_:
			protection.call_line(id)
	_line_note(said)
	return true


## The joker: flips a slide the other way.
func joker() -> bool:
	if not can_call():
		return false
	var ok := protection.flip()
	_line_note("Joker: %s" % PassProtection.LABELS[protection.call_id] if ok else "Joker: no slide to flip")
	return ok


## Sends the receiver on a throw button on a different route (RouteLibrary.HOT).
func hot_route(index: int, route: String) -> bool:
	if not can_call() or route not in RouteLibrary.HOT:
		return false
	var role: Variant = RouteLibrary.BUTTONS.find_key(index)
	if role == null:
		return false
	_give(role, _new_route(role, route))
	_line_note("%s: %s" % [role, RouteLibrary.HOT_LABELS[route]])
	return true


func _new_route(role: String, route: String) -> Dictionary:
	var a := RouteLibrary.build(route, role, called.at_snap(), RouteLibrary.BUTTONS[role])
	if role == "RB" and play.play_action and called.assign["RB"]["type"] == "route":
		# He still has to carry out the fake on his way.
		(a["points"] as Array).push_front(called.assign["RB"]["points"][0])
	return a


## The route a man is on, or one to the flat if he was going to block.
func _route_of(role: String) -> Dictionary:
	for p: PlayData in [play, called]:
		if p.assign[role]["type"] == "route":
			return (p.assign[role] as Dictionary).duplicate(true)
	return _new_route(role, "flat")


## Who can chip: a tight end on the line, else the back, who cannot be spared
## from a run fake.
func _chipper() -> String:
	if RouteLibrary.is_attached("Y", called.at_snap()):
		return "Y"
	if RouteLibrary.is_attached("RB", called.at_snap()) and not play.play_action:
		return "RB"
	return ""


## Points out the next linebacker along, starting with the one over the ball.
func _next_mike() -> void:
	var box: Array[Player] = []
	for d: Player in defense:
		var off := los_z - d.position.z
		if off > RushFront.ON_LINE and off < 8.0 and absf(d.position.x - ball_x) < 7.5:
			box.append(d)
	if box.is_empty():
		protection.mike = null
		return
	box.sort_custom(func(a: Player, b: Player) -> bool: return a.position.x < b.position.x)
	var at := box.find(protection.mike)
	if at >= 0:
		protection.mike = box[(at + 1) % box.size()]
		return
	for d: Player in box:
		if protection.mike == null or absf(d.position.x - ball_x) < absf(protection.mike.position.x - ball_x):
			protection.mike = d


## Changes one man's assignment for this snap. The play itself is never
## altered: what is run is a fresh copy with the calls laid over it.
func _give(role: String, a: Dictionary) -> void:
	if role == "RB":
		protection.scan = false
	line_calls[role] = a
	_lay_calls()
	_remake_brains()


## The play as called, with every call at the line laid over it.
func _lay_calls() -> void:
	var p := called.copy()
	for r: String in line_calls:
		p.assign[r] = line_calls[r]
	play = GoalLine.adapt(p, drive.ball_on, drive.ball_x)


## Gives everybody but the linemen their assignments again.
func _remake_brains() -> void:
	runner = off_by_role[play.carrier]
	receivers = [null, null, null, null, null]
	eligible.clear()
	for r: String in play.assign:
		if r not in FC.OL_ROLES:
			var pl: Player = off_by_role[r]
			pl.brain = _make_off_brain(pl, play.assign[r])


## Runs the play the other way: everybody shifts over to the mirror image of
## the formation, and the ball cannot be snapped until they are set. False when
## it is too late or makes no sense.
##
## Two receivers trade jobs when that saves them running the width of the field,
## and so do two defenders. The throw button goes with the job.
func flip_play() -> bool:
	if state != State.PRE_SNAP or play == null or play.is_special() or pre.started or pre.busy():
		return false
	want_snap = false
	called = called.mirrored()
	for r: String in line_calls:
		line_calls[r] = PlayData.mirror_job(line_calls[r])
	protection.flip()
	protection.roll = -protection.roll
	_def_turned = not _def_turned
	# The offense first: a front that goes to the strong side is set against
	# the play as it now stands.
	_lay_calls()
	_lay_defense()
	run_aim_x = play.aim_x
	var spots := {}
	for role: String in play.positions:
		spots[role] = FieldGeo.play_to_world(play.positions[role], ball_x, los_z)
	_trade(off_by_role, spots, "X", "Z")
	if not RouteLibrary.is_attached("H", play.positions) and not RouteLibrary.is_attached("Y", play.positions):
		_trade(off_by_role, spots, "H", "Y")
	var dpos := def_play.resolve(play)
	var dspots := {}
	for role: String in dpos:
		dspots[role] = _def_spot(dpos[role])
	var def_group := DefPersonnel.of(def_play)
	for pair: Array in [["CB1", "CB2"], ["WLB", "SLB"], ["FS", "SS"]]:
		if DefPersonnel.kind(def_group, pair[0]) == DefPersonnel.kind(def_group, pair[1]):
			_trade(def_by_role, dspots, pair[0], pair[1])
	pre = PreSnap.new(self)
	for role: String in spots:
		pre.send(off_by_role[role], pre.way_across(off_by_role[role].position, spots[role]), PreSnap.HURRY)
	for role: String in dspots:
		var to: Array[Vector3] = [dspots[role]]
		pre.send(def_by_role[role], to, PreSnap.HURRY)
	_remake_brains()
	_brief_defense(dpos)
	_line_note("Flipped: %s to the %s" % [play.name, "left" if play.flipped else "right"] if play.run_look() else "Flipped")
	return true


## Has two men trade jobs if that is less far to go in all.
func _trade(by_role: Dictionary, spots: Dictionary, a: String, b: String) -> void:
	var pa: Player = by_role[a]
	var pb: Player = by_role[b]
	var stay := FieldGeo.hdist(pa.position, spots[a]) + FieldGeo.hdist(pb.position, spots[b])
	var swap := FieldGeo.hdist(pa.position, spots[b]) + FieldGeo.hdist(pb.position, spots[a])
	if swap + 0.5 >= stay:
		return
	by_role[a] = pb
	by_role[b] = pa
	pa.role = b
	pb.role = a


## A motion is over: from here the play is the one drawn from where he is.
func _settle_motion() -> void:
	if play.motion.is_empty():
		return
	var spots := play.at_snap()
	play = play.copy()
	play.positions = spots
	_remake_brains()


func _make_line_calls() -> void:
	var c := input.line_call(self)
	match c.get("kind", ""):
		"protection":
			call_protection(c["id"])
		"hot":
			hot_route(int(c["index"]), c["route"])
		"joker":
			joker()


## The line takes its first step the way the protection goes.
func _set_line() -> void:
	protection.puller = null
	protection.pull_way = 0.0
	if play.kind != "pass" or _set_jobs():
		return
	for role: String in FC.OL_ROLES:
		var pl: Player = off_by_role[role]
		var b := pl.brain as Blocker
		if b == null:
			continue
		if protection.roll != 0.0:
			b.set_point.x -= protection.roll * 1.2        # sell the run
		elif protection.slides(pl, self):
			b.set_point.x += protection.side * 0.6
	if not play.play_action:
		return
	if protection.call_id == "boot":
		protection.puller = off_by_role["RG" if protection.roll < 0.0 else "LG"]
		(protection.puller.brain as Blocker).pulling = true
	# The line sells the run before it sets: without that nobody watching it
	# would be fooled.
	var way := -play.roll_side()
	for role: String in FC.OL_ROLES:
		var b := (off_by_role[role] as Player).brain as Blocker
		if b != null and not b.pulling:
			b.sell_until = minf(play.fake_time, Blocker.SELL_TIME)
			b.sell_way = way


## A play that gives every lineman his own job in protection. False when this
## one does not, and the line goes by the call alone.
func _set_jobs() -> bool:
	var any := false
	for role: String in FC.OL_ROLES + Formations.ELIGIBLE:
		var a: Dictionary = play.assign.get(role, {})
		var pl: Player = off_by_role[role]
		var b := pl.brain as Blocker
		if a.get("type", "") != "pass_block" or not a.has("set") or b == null:
			continue
		any = true
		var way := signf(float(a.get("way", 0.0)))
		if role in FC.OL_ROLES and a["set"] != "pull":
			b.set_point.x += clampf(play.qb_spot.x, -5.0, 5.0) * 0.25        # the pocket goes with him
		match String(a["set"]):
			"fire":
				b.sell_until = Blocker.SELL_TIME
				b.sell_way = way
			"fan":
				b.set_point.x += signf(pl.position.x - ball_x + 0.01) * 1.0
			"drop":
				b.set_point.z += 1.2
			"pull":
				b.pulling = true
				if not a.has("spot"):
					b.set_point = FieldGeo.play_to_world(Vector2(way * 5.0, -3.4), ball_x, los_z)
				if protection.puller == null:
					protection.puller = pl
					protection.pull_way = way
	return any


func snap() -> void:
	if state != State.PRE_SNAP:
		return
	_set_state(State.LIVE)
	phase = Phase.SNAP
	time = 0.0
	want_snap = false
	_settle_motion()
	for p: Player in players:
		p.act = Player.Act.FREE
		p.start_pos = p.position
	match_reads = MatchReads.at_snap(self)
	for p: Player in defense:
		p.down = los_z - p.position.z <= RushFront.ON_LINE + 0.01
	var c: Player = off_by_role["C"]
	if kicking != null and not play.is_kick():
		kicking.stage = KickPlay.Stage.DONE      # it was never going to be one
	if play.teed:
		ball.place(kicking.spot())
	elif play.free:
		ball.give(qb)
	else:
		var to: Player = off_by_role[play.snap_to] if play.snap_to != "" else qb
		ball.home_to(to, c.position + Vector3(0, 0.3, 0), 0.1 + FieldGeo.hdist(to.position, c.position) * 0.06)
	if not play.is_kick():
		_roll_snap()
		_set_press()
	_fit_defense()
	_set_line()
	if play.run_look():
		_brief_reader()
		RunScheme.assign_unguided(self)
		RunScheme.assign(self)
		BlockSystem.assign_run(self)
	input.reset()
	if def_input != null:
		def_input.reset()
	user = null
	if play.is_kick():
		kicking.begin()
		if play.teed or play.free:
			_kick_phase()
	_felt.clear()
	_start_tally()
	keys.start(self)
	snapped.emit()


## Before the snap a person on defense can step through the defenders to pick
## the one he wants to play.
func _pre_snap_defense() -> void:
	var cp := chase_provider()
	if cp == null or chaser == null:
		return
	var by := cp.cycle_defender()
	if by == 0 and cp.switch_pressed():
		by = 1
	if by == 0:
		return
	var order: Array[Player] = defense.duplicate()
	order.sort_custom(func(a: Player, b: Player) -> bool:
		if absf(a.position.x - b.position.x) > 0.01:
			return a.position.x < b.position.x
		return a.position.z > b.position.z)
	chaser = order[posmod(order.find(chaser) + by, order.size())]
	if def_play.unit == "":
		chase_role = chaser.home_role


# ---------------------------------------------------------------- live play

func _step_live(dt: float) -> void:
	time += dt
	if rules != null and (not drive.is_kickoff or (kicking != null and kicking.touched)):
		rules.tick(dt, drive, 1 - poss if returning else poss)          # a kickoff takes no time until somebody has it
	catch_grace = maxf(0.0, catch_grace - dt)

	match phase:
		Phase.SNAP:
			if ball.t >= ball.T:
				ball.give(off_by_role[play.snap_to] if play.snap_to != "" else qb)
				if play.is_kick():
					_kick_phase()
				elif play.snap_to != "":
					_set_carrier(off_by_role[play.snap_to], false)
				elif play.kind == "spike":
					phase = Phase.SPIKE
					kick_at = time + SPIKE_AT
				elif play.kind == "kneel":
					phase = Phase.KNEEL
					kick_at = time + KNEEL_AT
				elif play.kind == "pass" and not play.play_action:
					phase = Phase.QB
					user = qb
				elif play.option.get("kind", "") == "pitch":
					_set_carrier(qb, false)
				elif not play.option.is_empty():
					phase = Phase.OPTION
				else:
					phase = Phase.MESH
		Phase.MESH:
			_step_mesh()
		Phase.OPTION:
			_step_option()
		Phase.CARRIER:
			if can_pitch() and input.pitch_pressed():
				pitch()
		Phase.QB:
			_read(qb)
			if qb.position.z < los_z - 0.4:
				_set_carrier(qb, true)      # he has crossed the line: a scramble
			else:
				_watch_scramble()
		Phase.AIR:
			if _loose_until >= 0.0:
				# It got away from everybody: the whistle goes when it lands.
				if ball.position.y <= 0.14 or time >= _loose_until:
					_loose_until = -1.0
					_end_play("incomplete", ball.position)
			else:
				_call_catch(input.catch_pressed())
				_step_air()
		Phase.KICK:
			kicking.step(dt)
		Phase.RETURN:
			if kicking != null:
				kicking.watch_return()
		Phase.SPIKE:
			if time > kick_at:
				_spike()
		Phase.KNEEL:
			if time > kick_at:
				_kneel()
	if state != State.LIVE:
		return

	_control_user(dt)
	_control_chaser(dt)
	keys.sample(self, dt)
	for p: Player in players:
		if (p == user and p != ball_hawk()) or (p == chaser and chaser_manual) or p.act != Player.Act.FREE:
			continue
		if _sold(p):
			continue
		p.brain.tick(p, self, dt)
	if kicked_away():
		ReturnBlocks.update(self, dt)
	else:
		BlockSystem.update(self, dt)
		if phase == Phase.KICK:
			ReturnBlocks.update(self, dt)      # only the men holding up the ones on the outside
	_watch_rush()
	_watch_fits()
	for p: Player in players:
		p.integrate(dt)
	_separate()
	_feel_contact(user, ball_provider())
	_feel_contact(chaser, chase_provider())
	ball.step(dt)

	_check_score()
	if state == State.LIVE:
		_check_tackles()
	if state == State.LIVE:
		_check_bounds()
	if state == State.LIVE and time > MAX_PLAY_TIME:
		stuck_plays += 1
		if ball.holder != null and (ball.holder.is_offense or returning):
			_end_play("tackle", ball.holder.position)
		else:
			_end_play("incomplete", ball.position)


func _step_mesh() -> void:
	if pitch_to != null:
		# He may not run past the line it was pitched from before he has it.
		pitch_to.position.z = maxf(pitch_to.position.z, _pitch_line)
		if ball.t >= ball.T:
			var man := pitch_to
			pitch_to = null
			ball.give(man)
			_set_carrier(man, true)
		return
	var a: Dictionary = play.assign["QB"]
	match a["type"]:
		"qb_handoff":
			var late: float = a.get("delay", 0.0)
			if a.has("via"):
				_step_criss_cross(a)
			elif ball.holder == qb and time > late and (FieldGeo.hdist(qb.position, runner.position) < 1.1 or time > late + 1.6):
				ball.give(runner)
				_set_carrier(runner, false)
				_fake_away(a)
		"qb_run":
			if time > float(a.get("delay", 0.0)):
				_set_carrier(qb, false)
				qb.brain = _path_brain(a["path"])
		"qb_toss":
			if ball.holder == qb and time > 0.3:
				ball.home_to(runner, qb.position + Vector3(0, 1.2, 0), 0.38)
				qb.play_timed("throw", 0.3)
			elif ball.state == Ball.S.HOMING and ball.t >= ball.T:
				ball.give(runner)
				_set_carrier(runner, true)      # it went through the air in front of everybody
		"qb_pa":
			if time > play.fake_time:
				phase = Phase.QB
				user = qb
				qb_moved = false
		_:
			phase = Phase.QB
			user = qb


## Two handoffs: the first man takes it one way and gives it to the runner
## coming back. If they miss each other he keeps it.
func _step_criss_cross(a: Dictionary) -> void:
	var first: Player = off_by_role[a["via"]]
	if ball.holder == qb:
		if FieldGeo.hdist(qb.position, first.position) < 1.1 or time > 1.6:
			ball.give(first)
			_gave_at = time
			_fake_away(a)
	elif ball.holder == first:
		if time > _gave_at + 0.1 and FieldGeo.hdist(first.position, runner.position) < 1.3:
			ball.give(runner)
			_set_carrier(runner, false)
		elif time > _gave_at + 1.4:
			_set_carrier(first, false)


## What the quarterback does to be believed once the ball has gone.
func _fake_away(a: Dictionary) -> void:
	if not a.has("after"):
		return
	var pb := _path_brain(a["after"])
	pb.keep_going = false
	qb.brain = pb


## The quarterback has the ball in the back's stomach. He gives it unless he is
## told to keep it, or, on an RPO, to throw it.
func _step_option() -> void:
	var how: String = play.option["kind"]
	if ride_at < 0.0 and FieldGeo.hdist(qb.position, runner.position) < 1.2:
		ride_at = time
	if play.can_throw():
		var req := input.throw_request(self)
		if not req.is_empty() or input.eyeing() >= 0:
			_note("pulled to throw")
			phase = Phase.QB
			user = qb
			qb_moved = false
			qb.brain = Brain.new()
			_fake_on()
			if not req.is_empty():
				throw_to(int(req["index"]), float(req["power"]), int(req.get("style", -1)), int(req.get("height", FC.LEVEL)))
			return
	if (ride_at < 0.0 or time < ride_at + RIDE) and time < RIDE_BY:
		return
	var path: Array = play.assign["QB"]["path"]
	if how != "rpo" and input.keep_called():
		_note("the quarterback keeps it")
		kept = true
		kept_at = time
		qb_moved = false
		qb.brain = _path_brain(path)
		_fake_on()
		if how == "rpo_keep":
			phase = Phase.QB        # he can still throw it until he crosses the line
			user = qb
		else:
			_set_carrier(qb, false)
		return
	_note("handed off")
	ball.give(runner)
	_set_carrier(runner, false)
	qb.brain = _path_brain(path)
	(qb.brain as PathBrain).speed_frac = 0.7


## The back carries on as if he had it, then finds somebody to block.
func _fake_on() -> void:
	var pb := runner.brain as PathBrain
	if pb == null:
		return
	pb.keep_going = false
	pb.speed_frac = 1.0
	while pb.points.size() > 1 and pb.points[pb.points.size() - 1].z < los_z - 3.0:
		pb.points.pop_back()
	pb.then = Blocker.new()
	pb.then.mode = Blocker.Mode.RUN


## True while an option quarterback has somebody to pitch it to. It has to go
## backward, so the pitch man must be behind him.
func can_pitch() -> bool:
	if phase != Phase.CARRIER or play.option.get("kind", "") != "pitch" or carrier != qb or qb.act != Player.Act.FREE:
		return false
	var man: Player = off_by_role[play.option["pitch"]]
	return man.act == Player.Act.FREE and man.position.z > qb.position.z + PITCH_BACK and FieldGeo.hdist(man.position, qb.position) < PITCH_REACH


func pitch() -> void:
	pitch_to = off_by_role[play.option["pitch"]]
	_pitch_line = qb.position.z + 0.05
	ball.home_to(pitch_to, qb.position + Vector3(0, 1.1, 0), 0.16 + FieldGeo.hdist(qb.position, pitch_to.position) * 0.035)
	qb.play_timed("throw", 0.3)
	qb.brain = Brain.new()
	phase = Phase.MESH
	user = null
	_note("pitch to %s" % pitch_to.role)


## Picks out the defender an option leaves alone, and settles what he will do.
func _brief_reader() -> void:
	reader = RunScheme.read_man(self)
	if reader == null:
		return
	var b := reader.brain as DefenderBrain
	if b == null:
		return
	# Nobody pass blocks on an option, so the number the back's protection
	# would have gone by is the one that makes up this man's mind.
	b.plays_qb = snap_rolls[ROLL_PROTECT + PROTECT_ROLLS - 1] < 0.5
	if play.kind == "rpo" and b.kind != DefenderBrain.Kind.RUSH:
		# He either comes up for the run or stays with the pass. Whichever it
		# is, his mind is made up: the line firing out tells him nothing more.
		b.bite_until = 0.75 + (99 - reader.data.play_recognition) * 0.012 if not b.plays_qb else 0.2
		b.conflicted = true
		return
	b.option_key = true
	b.shows_at = clampf(0.25 + (reader.data.awareness - 50) * 0.006, 0.25, 0.55)
	if b.kind == DefenderBrain.Kind.RUSH and not b.plays_qb and play.option.get("kind", "") != "pitch":
		_brief_exchange(b)


## The end an option is reading means to go for the back, so somebody else has
## to have the quarterback: the linebacker with the gap next to his, who comes
## out round him when he sees him go. Only a linebacker who reads the men in
## front of him sees it; one who goes by the back goes with the back.
func _brief_exchange(end: DefenderBrain) -> void:
	var mine := int(end.fit.get("gap", end.gap))
	var best: DefenderBrain = null
	var near := 99
	for d: Player in defense:
		var b := d.brain as DefenderBrain
		if b == null or d == reader or d.down or b.kind == DefenderBrain.Kind.RUSH:
			continue
		if int(b.fit.get("cls", -1)) != RunFits.Cls.BOX or int(b.fit.get("kind", RunFits.Kind.NONE)) != RunFits.Kind.GAP:
			continue
		var gap := int(b.fit.get("gap", 0))
		if gap == 0 or signi(gap) != signi(mine):
			continue
		if b.trusts_back:
			continue        # he is watching the back, not the end in front of him: he goes with the dive
		if absi(gap - mine) < near:
			near = absi(gap - mine)
			best = b
	if best != null:
		best.exchange = true
		best.exchange_x = reader.position.x
		best.shows_at = end.shows_at


## The defender the option play on the field is reading, for as long as there is
## something to decide. Before the snap he is whoever it would be right now.
func man_to_read() -> Player:
	if play == null or play.option.is_empty():
		return null
	if state == State.PRE_SNAP:
		return RunScheme.read_man(self)
	return reader if state == State.LIVE and option_open() else null


## True while the runner is still to be given the ball by hand.
func waiting_on_exchange() -> bool:
	return phase == Phase.SNAP or phase == Phase.MESH or phase == Phase.OPTION


## True while the quarterback can still be told to keep it instead of handing off.
func can_keep() -> bool:
	return state == State.LIVE and (phase == Phase.SNAP or phase == Phase.OPTION) and play.option.get("kind", "") in ["handoff", "rpo_keep"]


## True while an option could still go either way.
func option_open() -> bool:
	if phase == Phase.SNAP or phase == Phase.OPTION:
		return true
	return phase == Phase.CARRIER and carrier == qb and play.option.get("kind", "") == "pitch"


## True when there is a runner past the quarterback's hands to block for.
func block_for_runner() -> bool:
	return phase == Phase.CARRIER and carrier != null and (carrier != qb or play.run_look())


## The passer sets his feet and goes through his reads while he is in the
## pocket. Sprinting out of it, rolling out or crossing the line ends that; so
## does letting go of the ball.
func _read(q: Player) -> void:
	var inside := absf(q.position.x - ball_x) <= POCKET_HALF
	var sprinting := input.sprint_held() and input.move_vector().length() >= 0.15
	var rolling := protection.roll != 0.0 and not qb_moved
	if play.kind == "rpo":
		return          # one look and it is gone
	if q.reading:
		if rolling or (sprinting and not inside):
			q.reading = false
	elif inside and not sprinting and not rolling:
		q.reading = true
	if not q.reading:
		return
	# His eyes: on the man he is about to throw to, else from one to the next.
	var at := input.eyeing()
	if at < 0 or receivers[at] == null:
		var men: Array = receivers.filter(func(r: Player) -> bool: return r != null)
		if men.is_empty():
			return
		at = receivers.find(men[int(time / 0.7) % men.size()])
	var to := Steering.flat((receivers[at] as Player).position - q.position)
	q.look_yaw = clampf(wrapf(atan2(-to.x, -to.z) - q.heading, -PI, PI), -1.2, 1.2)


func _set_carrier(p: Player, fast: bool) -> void:
	qb.reading = false
	carrier = p
	user = p
	phase = Phase.CARRIER
	run_declared_at = time
	run_declared_fast = fast
	scramble_t = -1.0
	contain_spy = null


## False when the passer is not allowed out of the pocket (some drills).
func may_scramble() -> bool:
	return true


## True where the passer chooses how high he puts it as well (some drills).
## Everywhere else every pass is thrown at the chest.
func may_place() -> bool:
	return false


## True once the quarterback has left the pocket with the ball but has not
## crossed the line: he can still throw, and he can run.
func qb_scrambling() -> bool:
	return phase == Phase.QB and scramble_t >= 0.0


## Notices the quarterback breaking the pocket, and picks the defender who
## squares him up: the nearest one with nobody to cover.
func _watch_scramble() -> void:
	var wide := absf(qb.position.x - ball_x) > POCKET_HALF
	var stepping_up := qb.position.z < los_z + 2.5 and qb.vel.z < -1.5
	if not ((qb_moved or kept or protection.roll != 0.0) and (wide or stepping_up)):
		scramble_t = -1.0
		contain_spy = null
		return
	if scramble_t < 0.0:
		scramble_t = time
		_note("quarterback breaks the pocket")
	contain_spy = null
	var bd := INF
	for d: Player in defense:
		var b := d.brain as DefenderBrain
		if b == null or not b.can_contain() or d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		if d == chaser and chaser_manual:
			continue
		var dist := FieldGeo.hdist(d.position, qb.position)
		if dist < bd:
			bd = dist
			contain_spy = d


func _control_user(_dt: float) -> void:
	var ip := ball_provider()
	if ip == null or user == null or user.act != Player.Act.FREE:
		return
	var mv := _stick(ip)
	var dir := Vector3(mv.x, 0.0, -mv.y).limit_length(1.0)
	var top := user.top_speed()
	var sprint := ip.sprint_held()

	if phase == Phase.KICK:
		if kicking.stage == KickPlay.Stage.HELD:
			# On the run with it, before he has kicked it: with no stick he
			# rolls out by himself.
			user.face_dir = Vector3.ZERO
			if dir.length() >= 0.15:
				user_manual = true
			if user_manual:
				user.want_vel = dir * top * (1.0 if sprint else 0.8)
			elif kicking.how == "rugby":
				user.want_vel = Vector3(1.0, 0.0, -0.25).normalized() * top * 0.72
			else:
				user.want_vel = Vector3.ZERO
				user.face_dir = Vector3(0, 0, -1)
		elif dir.length() >= 0.15 or user_manual:
			user_manual = true
			user.face_dir = Vector3.ZERO
			user.want_vel = dir * top * (1.0 if sprint else 0.85)
		return

	if phase == Phase.QB:
		# The right stick is the pocket: small steps with his eyes downfield,
		# and a flick to sidestep a rusher. The left stick is the scramble.
		var pv := ip.pocket_vector()
		var step := Vector3(pv.x, 0.0, -pv.y).limit_length(1.0)
		var fl := ip.flick()
		if fl != Vector2.ZERO:
			qb_moved = true
			user.start_move(Player.Move.SIDESTEP, Vector3(fl.x, 0.0, -fl.y))
		_pocket_walk = false
		if not may_scramble():
			if step.length() < 0.2 and not ip.has_right_stick():
				step = dir           # the keys that would run take the steps instead
			dir = Vector3.ZERO
		user.quick_feet = step.length() >= 0.2 and dir.length() < 0.15
		var running := false
		if dir.length() >= 0.15:
			qb_moved = true
			running = sprint
			var pace := 1.0 if sprint else 0.62
			if user.reading:
				pace = READ_ESCAPE if sprint else READ_WALK
			user.want_vel = dir * top * pace
		elif step.length() >= 0.2:
			qb_moved = true
			_pocket_walk = true
			user.want_vel = step * top * POCKET_WALK
		elif not qb_moved and kept:
			user.brain.tick(user, self, _dt)
		elif not qb_moved and protection.roll != 0.0:
			# A naked or boot: he rolls out by himself, ready to throw.
			_pocket_walk = true
			var to := Vector3(ball_x + protection.roll * ROLL_WIDE, 0.0, los_z + 6.0)
			user.want_vel = Steering.arrive(user.position, FieldGeo.clamp_to_field(to, 3.0), top * ROLL_PACE)
		elif not qb_moved and play.qb_spot != Vector2.ZERO:
			# The pocket moves with him: he goes to where the play sets him up.
			_pocket_walk = true
			var spot := FieldGeo.play_to_world(play.qb_spot, ball_x, los_z)
			user.want_vel = Steering.arrive(user.position, FieldGeo.clamp_to_field(spot, 3.0), top * ROLL_PACE)
		elif not qb_moved:
			# Hands off the sticks: take the drop for him.
			var drop_z := los_z - play.qb_drop
			if user.position.z < drop_z - 0.2:
				user.want_vel = Vector3(0, 0, 1) * top * 0.62
			else:
				user.want_vel = Vector3.ZERO
		else:
			user.want_vel = Vector3.ZERO
		user.face_dir = Vector3.ZERO if running else Vector3(0, 0, -1)
		if user.position.z > los_z - 0.3:
			var req := ip.throw_request(self)
			if not req.is_empty():
				throw_to(int(req["index"]), float(req["power"]), int(req.get("style", -1)), int(req.get("height", FC.LEVEL)))
			elif ip.throw_away_pressed():
				throw_away()
	elif phase == Phase.CARRIER or phase == Phase.RETURN:
		user.face_dir = Vector3.ZERO
		if user.move == Player.Move.DIVE:
			return
		if dir.length() >= 0.15:
			qb_moved = true
		if dir.length() < 0.15 and user == qb and not qb_moved and play.guided and phase == Phase.CARRIER:
			# A run drawn up for him: he stays on it until he is told otherwise.
			user.brain.tick(user, self, _dt)
		elif dir.length() < 0.15 and time - run_declared_at < CARRY_GRACE:
			# Just got the ball and no direction held yet: keep his momentum
			# for a moment instead of stopping dead.
			user.want_vel = user.vel
		else:
			user.want_vel = dir * top * (1.0 if sprint else 0.85)
		if kicking != null and returning and ip.knee_pressed() and kicking.kneel():
			return
		if catch_grace <= 0.0:
			var mvreq := ip.carrier_move()
			if mvreq != Player.Move.NONE:
				user.start_move(mvreq)


## The defender (or, on a return, the pursuer) a person is steering. He plays
## his assignment until the stick is touched, then he is all theirs until they
## switch to somebody else.
func _control_chaser(dt: float) -> void:
	var cp := chase_provider()
	if cp == null:
		chaser = null
		return
	var pool := tacklers()
	if chaser == null or not pool.has(chaser):
		chaser = nearest_to_ball(pool, null)
		chaser_manual = false
	if cp.switch_pressed():
		var other := nearest_to_ball(pool, chaser)
		if other != null:
			chaser = other
			chaser_manual = false
	_shed_cd = maxf(0.0, _shed_cd - dt)
	# These last only as long as the button is held.
	if _strafer != null:
		_strafer.strafing = false
		_strafer = null
	if _ball_player != null:
		_ball_player.ball_play = FC.PLAY_NONE
		_ball_player = null
	if chaser == null or chaser.act != Player.Act.FREE:
		return
	var mv := _stick(cp)
	var dir := Vector3(mv.x, 0.0, -mv.y).limit_length(1.0)
	var moving := dir.length() >= 0.15
	if phase == Phase.KICK and kicking.stage != KickPlay.Stage.HELD:
		# A kick on its way down: he gets under it, or waves for a fair catch.
		if chaser == kicking.returner and cp.fair_catch_pressed():
			kicking.signal_fair()
		if moving:
			chaser_manual = true
		if chaser_manual:
			chaser.steps = ""
			chaser.want_vel = dir * chaser.top_speed() * (1.0 if cp.sprint_held() else 0.85) if moving else Vector3.ZERO
			chaser.face_dir = Vector3.ZERO if moving else Vector3(0, 0, 1)
		return
	var air := ball.state == Ball.S.PASS
	# The same buttons mean one thing with the ball in the air and another
	# with a runner to bring down.
	var on_ball := cp.ball_play_held() if air else FC.PLAY_NONE
	var tackle := FC.TACKLE_NONE if air else cp.tackle_pressed()
	var strafe := cp.strafe_held()
	if moving or strafe or on_ball != FC.PLAY_NONE or tackle != FC.TACKLE_NONE:
		chaser_manual = true
	if chaser.engaged_with != null and cp.shed_pressed() and _shed_cd <= 0.0:
		_shed_cd = 0.3
		chaser.shed_prog += 0.12
	if not chaser_manual:
		return
	chaser.steps = ""
	var top := chaser.top_speed()
	var sprint := cp.sprint_held()
	var pace := 1.0 if sprint else 0.85
	chaser.face_dir = Vector3.ZERO
	if strafe:
		# Square to the play: slower, but he changes direction at once.
		_strafer = chaser
		chaser.strafing = true
		pace = Player.STRAFE_SPRINT if sprint else Player.STRAFE_SPEED
		var look := ball.land_point if air else protect_point()
		chaser.face_dir = Steering.flat(look - chaser.position)
	chaser.want_vel = dir * top * pace if moving else Vector3.ZERO

	if on_ball != FC.PLAY_NONE:
		_ball_player = chaser
		chaser.ball_play = on_ball
		if chaser.ball_timing == CatchState.Grade.NONE:
			# The first press is the one that counts, as it is for a receiver.
			var due := ball.time_left() if on_ball == FC.PLAY_RECEIVER else CatchPlan.gets_to(chaser, ball)
			chaser.ball_timing = CatchPlan.grade(due)
			_note("%s goes for it %.2fs before it gets there: %s" % [chaser.role, due, CatchState.GRADE_NAMES[chaser.ball_timing].to_lower()])
		# Holding the button takes him there unless the stick says otherwise.
		var spot := ball.land_point
		if on_ball == FC.PLAY_RECEIVER and ball.target != null:
			spot = ball.target.position + ball.target.vel * 0.15
		if not moving:
			var to := Steering.flat(spot - chaser.position)
			chaser.want_vel = to.normalized() * top if to.length() > 0.3 else Vector3.ZERO
			if on_ball != FC.PLAY_RECEIVER:
				var cut := CatchResolver.cut_off(chaser, ball)
				if not cut.is_empty():
					chaser.want_vel = CatchResolver.cut_velocity(chaser, cut)
		if on_ball != FC.PLAY_RECEIVER:
			# Go up for it as it gets to him.
			var gap := FieldGeo.hdist(chaser.position, ball.position)
			if gap < Steering.flat(ball.vel).length() * 0.3 + CatchResolver.HANDS_DEF_JUMP:
				var grounded := chaser.jump_t <= 0.0
				chaser.start_jump("catch_high" if on_ball == FC.PLAY_INT else "swat")
				if grounded and chaser.jump_t > 0.0 and CatchResolver.timed(chaser) > 0.0:
					# Well timed: he goes up to the ball, not wherever he was drifting.
					chaser.vel = CatchPlan.leap(chaser, ball, CatchResolver.TIMED_LEAP * CatchResolver.timed(chaser))
					chaser.want_vel = chaser.vel

	match tackle:
		FC.TACKLE_AGGRESSIVE:
			var fl := cp.flick()
			var way := Vector3(fl.x, 0.0, -fl.y)
			if way.length() < 0.1:
				way = dir if moving else chaser.forward()
			chaser.start_lunge(way)
		FC.TACKLE_CONSERVATIVE:
			chaser.start_wrap()
	if chaser.wrap_t > 0.0 and ball.holder != null and ball.state == Ball.S.HELD and not moving:
		# Breaking down in front of him: close the last step.
		var to_c := Steering.flat(ball.holder.position - chaser.position)
		if to_c.length() < 4.0:
			chaser.want_vel = to_c.normalized() * top * 0.9


## The player in `pool` closest to the ball (or to where a pass will come
## down), leaving out `skip` and anyone on the ground.
func nearest_to_ball(pool: Array[Player], skip: Player) -> Player:
	var pt := ball.position
	if ball.state == Ball.S.PASS:
		pt = ball.land_point
	elif ball.holder != null:
		pt = ball.holder.position
	var best: Player = null
	var bd := INF
	for p: Player in pool:
		if p == skip or p.act == Player.Act.DOWN:
			continue
		var d := FieldGeo.hdist(p.position, pt)
		if d < bd:
			bd = d
			best = p
	return best


## Straight into the ground at his feet: an incomplete pass, and the clock stops.
func _spike() -> void:
	qb.play_timed("spike", 0.4)
	ball.position = qb.position + Vector3(0.0, 1.5, -0.5)
	ball.go_loose()
	ball.vel = Vector3(0.0, -9.0, -2.5)
	_tally.spiked = true
	_end_play("incomplete", ball.position)


## Down on one knee with it: the play is over where he is, and the clock runs on.
func _kneel() -> void:
	qb.play_timed("hold", KNEEL_FOR)
	_end_play("tackle", qb.position)


# ------------------------------------------------------------------ kicks

func _kick_stance(role: String, usual: String) -> String:
	if play.unit in ["fg"] and role == "QB":
		return "hold"
	if play.teed and play.kind == "kickoff":
		return "idle"
	if role == "QB" or (play.unit == "fg" and role == "RB"):
		return "idle"
	return usual


## Before the snap: aiming it, and changing it into the fake that starts out
## looking just the same.
func _ready_kick(dt: float) -> void:
	if kicking.aiming():
		kicking.turn(input.kick_aim(self), dt)
	var to := input.fake_pressed()
	if to != "" and not play.free:
		fake_kick(to)


## Switches a kick at the line to its fake, "run" or "pass", or back again if
## that is what it already is. Nobody moves, and nothing says so on screen.
func fake_kick(to: String) -> bool:
	if state != State.PRE_SNAP or play.unit not in ["punt", "fg"] or want_snap:
		return false
	var set_of := "punt" if play.unit == "punt" else "fg"
	var next: PlayData = specials["fake_%s_%s" % [set_of, to]]
	if play.id == next.id:
		next = pending_play if pending_play != null and pending_play.is_kick() else specials["punt" if set_of == "punt" else ("pat" if drive.is_try else "field_goal")]
	var aimed := kicking.aim
	play = next
	called = play
	_dress(play.unit, def_play.unit, Personnel.of(play), DefPersonnel.of(def_play))
	for role: String in play.assign:
		var pl: Player = off_by_role[role]
		pl.brain = null
	_remake_brains()
	for role: String in FC.OL_ROLES:
		var pl: Player = off_by_role[role]
		pl.brain = _make_off_brain(pl, play.assign[role])
	run_aim_x = play.aim_x
	kicking = KickPlay.new(self)
	kicking.aim = aimed
	return true


## True for a defender who still takes a fake for the kick it looks like. A
## rusher goes for where the ball would be kicked, and anybody else waits.
func _sold(d: Player) -> bool:
	if play.unit == "" or play.is_kick() or d.is_offense or returning:
		return false
	var seen: float = {"special.punt_safe": FAKE_WARY, "special.punt_return": FAKE_FIELD}.get(def_play.id, FAKE_SEEN)
	if time > seen + (99 - d.data.play_recognition) * FAKE_STEP:
		return false
	var b := d.brain as DefenderBrain
	d.face_dir = Vector3(0, 0, 1)
	if b == null or b.kind != DefenderBrain.Kind.RUSH:
		d.want_vel = Vector3.ZERO
	else:
		var spot := Vector3(ball_x, 0.0, los_z + (KickResolver.SPOT if play.unit == "fg" else 11.0))
		d.want_vel = Steering.flat(spot - d.position).normalized() * d.top_speed() * 0.8
	return true


## The kicker has the ball, or is on his way to it.
func _kick_phase() -> void:
	phase = Phase.KICK
	user = qb if play.moves else null
	user_manual = false


## True from the moment a kick is in the air until the play is over, however
## it is being run.
func kicked_away() -> bool:
	return kicking != null and play.is_kick() and kicking.stage in [KickPlay.Stage.AWAY, KickPlay.Stage.LOOSE, KickPlay.Stage.RUN] and (returning or phase == Phase.KICK)


## The man under a kick for the kicking side whom a person could take over, as
## long as he has not: he runs by himself until then.
func ball_hawk() -> Player:
	return user if phase == Phase.KICK and kicking.stage != KickPlay.Stage.HELD and not user_manual else null


## A person's stick, turned round when he is looking the other way.
func _stick(who: InputProvider) -> Vector2:
	return -who.move_vector() if turned() and is_human(who) else who.move_vector()


## True when the camera is behind the receiving team instead: one person,
## waiting for a kick.
func turned() -> bool:
	if kicking == null or play.unit in ["fg", "drop"] or state not in [State.PRE_SNAP, State.LIVE, State.POST_PLAY]:
		return false
	return is_human(def_input) and not is_human(input) and def_play.unit in ["punt_return", "kick_return", "hands"] and def_play.id != "special.punt_block"


## A kick is in the air. A person on the receiving side has the man under it;
## one on the kicking side has whoever will get there first.
func under_kick(back: Player) -> void:
	user = null
	user_manual = false
	if is_human(input):
		for o: Player in offense:
			if o != kicking.kicker and (user == null or FieldGeo.hdist(o.position, ball.land_point) < FieldGeo.hdist(user.position, ball.land_point)):
				user = o
	if chase_provider() != null:
		chaser = back
		chaser_manual = false


## The kicker has run over the line with it instead of kicking it.
func keep_kick() -> void:
	_set_carrier(qb, false)


## Somebody on the kicking side has picked up a kick that was blocked behind
## the line. It is still his side's down.
func pick_up(p: Player) -> void:
	_set_carrier(p, true)


## The receiving side has the ball and is off with it.
func start_return(p: Player) -> void:
	returning = true
	phase = Phase.RETURN
	carrier = p
	run_declared_at = time
	run_declared_fast = true
	catch_grace = 0.2
	last_broken_t = -10.0
	var wall := kicking.blocked_by == null
	for o: Player in offense:
		o.steps = ""
		if not (o.brain is KickBrains.Cover):
			o.release_block()
			o.brain = KickBrains.Cover.new() if wall else PursuitBrain.new()
	for d: Player in defense:
		d.steps = ""
		if d != p and not (d.brain is KickBrains.Wall):
			d.release_block()
			d.brain = KickBrains.Wall.new() if wall else EscortBrain.new()
	p.release_block()
	chaser = null
	chaser_manual = false
	user = null
	if ball_provider() != null:
		user = p
	else:
		p.brain = ReturnerBrain.new()
	_note("%s brings it back from the %.0f" % [p.role, FieldGeo.yards_from_z(p.position.z)])


func is_pressured() -> bool:
	for d: Player in defense:
		if d.act == Player.Act.FREE and d.engaged_with == null:
			if FieldGeo.hdist(d.position, qb.position) < 2.6:
				return true
	return false


## Where and when a pass of the given style would meet this receiver.
func solve_pass(recv: Player, style: int) -> Dictionary:
	var from := qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0)
	var sp := PassSolver.speed(style, qb.data.throw_power)
	return PassSolver.solve(from, sp, func(t: float) -> Vector3: return recv.brain.predict(recv, t))


## `style` is FC.LOB, TOUCH or BULLET as the person chose it. Without one, the
## power says (a bot or a test that only gives a power). `height` is FC.LEVEL,
## HIGH or LOW, where he may choose it.
func throw_to(index: int, power: float, style: int = -1, height: int = FC.LEVEL) -> void:
	if phase != Phase.QB or index < 0 or index >= receivers.size():
		return
	var recv: Player = receivers[index]
	if recv == null:
		return
	if style < 0:
		style = FC.BULLET
		if power < 0.45:
			style = FC.LOB
		elif power < 0.98:
			style = FC.TOUCH
	var sol := solve_pass(recv, style)
	var target: Vector3 = sol["point"]
	if not may_place():
		height = FC.LEVEL
	target.y = PassSolver.arrives_at(height)
	var from := qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0)
	var flat := Vector3(target.x - from.x, 0.0, target.z - from.z)
	var dist := flat.length()
	var limit := PassSolver.max_range(qb.data.throw_power)
	if dist > limit:
		# Out of his range: the ball comes up short.
		flat = flat.normalized() * limit
		target = Vector3(from.x + flat.x, target.y, from.z + flat.z)
		dist = limit
	# Steps in the pocket are taken with his feet under him: half the cost of
	# throwing on the run.
	var on_the_move := qb.vel.length() / qb.top_speed() * (0.5 if _pocket_walk else 1.0)
	var sigma := PassSolver.error_sigma(dist, qb.data.throw_acc, is_pressured(), on_the_move)
	target.x += rng.randfn(0.0, sigma)
	target.z += rng.randfn(0.0, sigma)
	var ft := maxf(dist / PassSolver.speed(style, qb.data.throw_power), 0.12)
	ball.throw_pass(from, target, ft, recv, qb, height)
	_note("throw to %s style %d dist %.1f flight %.2fs sigma %.2f" % [recv.role, style, dist, ft, sigma])
	qb.reading = false
	qb.play_timed("throw", 0.4)
	qb.brain = Brain.new()
	phase = Phase.AIR
	pass_thrown = true
	pass_style = style
	_pass_away()
	scramble_t = -1.0
	contain_spy = null
	user = null


func throw_away() -> void:
	if phase != Phase.QB:
		return
	var side := 1.0 if qb.position.x >= 0.0 else -1.0
	var from := qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0)
	var target := Vector3(side * (FC.HALF_WIDTH + 4.0), 0.5, qb.position.z - 14.0)
	var dist := FieldGeo.hdist(from, target)
	ball.throw_pass(from, target, dist / PassSolver.speed(FC.TOUCH, qb.data.throw_power), null, qb)
	qb.reading = false
	qb.play_timed("throw", 0.4)
	qb.brain = Brain.new()
	phase = Phase.AIR
	pass_thrown = true
	_pass_away()
	user = null


## A pass has just left the passer's hand: nothing has been called for it yet.
func _pass_away() -> void:
	if _tally != null:
		_tally.throw_t = time
		_tally.contact_depth = NAN      # from here it is whoever catches it that is met
	catch_style = FC.CATCH_NONE
	catch_grade = CatchState.Grade.NONE
	catch_called = -1.0
	incomplete_why = ""
	_catch_ready = false
	_loose_until = -1.0
	for p: Player in players:
		p.grab.clear()
		p.ball_timing = CatchState.Grade.NONE


## The receiver is told how to catch it. The first call is the one that
## counts, and when it is made matters: see CatchPlan.grade.
func _call_catch(style: int) -> void:
	if style == FC.CATCH_NONE or catch_style != FC.CATCH_NONE or ball.state != Ball.S.PASS or ball.target == null:
		return
	var recv := ball.target
	var left := recv.grab.eta if recv.grab.ball == ball and recv.grab.eta < 50.0 else ball.time_left()
	catch_style = style
	catch_called = left
	catch_grade = CatchPlan.grade(left)
	recv.grab.grade = catch_grade
	_note("catch type %d called %.2fs before it arrives: %s" % [style, left, CatchState.GRADE_NAMES[catch_grade].to_lower()])


## How long before the ball arrives the receiver starts a called catch. A
## catch called too soon is started too soon.
func _catch_lead() -> float:
	var lead := CatchPlan.JUMP_LEAD
	match catch_grade:
		CatchState.Grade.EARLY:
			lead += 0.11
		CatchState.Grade.GOOD:
			if catch_called > CatchPlan.PERFECT_FROM:
				lead += 0.05
	return lead


func _step_air() -> void:
	if ball.state != Ball.S.PASS:
		return
	var recv := ball.target
	_plan_catches(recv)
	_ready_receiver(recv)
	# Whoever the ball reaches first makes the play on it: a defender in its
	# path, or the receiver if he has got to it before them.
	if ball.t > CatchResolver.IN_HAND:
		for d: Player in defense:
			if d.act == Player.Act.FREE and d.engaged_with == null and d.ball_play != FC.PLAY_RECEIVER and not ball.checked.has(d):
				var coming := CatchResolver.about_to_arrive(d, ball)
				if coming != Vector3.INF:
					d.reach_for(coming)
		var attacking := catch_style == FC.CATCH_AGGRESSIVE
		var men: Array[Player] = []
		var hands := {}
		for d: Player in defense:
			if d.act != Player.Act.FREE or d.engaged_with != null or ball.checked.has(d):
				continue
			if CatchResolver.can_touch(d, ball.position, CatchResolver.hands(d, false, false, ball.position)):
				men.append(d)
				hands[d] = CatchResolver.hands(d, false)
		if recv != null and recv.act == Player.Act.FREE:
			if CatchResolver.can_touch(recv, ball.position, CatchResolver.hands(recv, true, attacking, ball.position)):
				men.append(recv)
				hands[recv] = CatchResolver.hands(recv, true, attacking)
		if men.size() > 1:
			var at := ball.position
			var way := Steering.flat(ball.vel).normalized()
			men.sort_custom(func(a: Player, b: Player) -> bool:
				return CatchResolver.arrival_key(a, at, way, hands[a]) < CatchResolver.arrival_key(b, at, way, hands[b]))
		for m: Player in men:
			ball.checked[m] = true
			if m == recv:
				_resolve_arrival(ball.position, true)
				return
			var contested := recv != null and recv.act == Player.Act.FREE and FieldGeo.hdist(recv.position, ball.position) < CatchResolver.CONTEST
			var play_on_ball := CatchResolver.in_flight(m, rng, contested, CatchResolver.placed_share(m.position, ball.land_point, ball.from, ball.height))
			_note("%s gets to the ball first at height %.1f%s: %s" % [m.role, ball.position.y, ", fighting the receiver for it" if contested else "", play_on_ball if play_on_ball != "" else "missed it"])
			match play_on_ball:
				"interception":
					_intercept(m)
					return
				"deflect":
					_break_up(m)
					return
			_touch(m, "miss")
			if m.ball_play == FC.PLAY_INT:
				m.stun(0.4)         # he went for it and came down with nothing
	if ball.t >= ball.T:
		_resolve_arrival(ball.land_point, false)


## Everybody who may get a hand to this pass works out where and how, so
## that they are ready for it when it comes (see CatchPlan).
func _plan_catches(recv: Player) -> void:
	if recv != null and recv.act == Player.Act.FREE:
		CatchPlan.plan_receiver(recv, ball, catch_style)
	if ball.t <= CatchResolver.IN_HAND:
		return
	for d: Player in defense:
		var can := d.act == Player.Act.FREE and d.engaged_with == null and d.ball_play != FC.PLAY_RECEIVER and not ball.checked.has(d)
		CatchPlan.plan_defender(d, ball, can, recv)
		# A covering man with a play on the ball goes up when the receiver
		# does: a jump ball is two men in the air. (A person's defender jumps
		# when he is told to.)
		if can and d != _ball_player and recv != null and recv.jump_t > 0.0 and d.jump_t <= 0.0 \
				and d.grab.phase == CatchState.Phase.REACH and d.grab.eta < CONTEST_LEAD \
				and FieldGeo.hdist(d.position, recv.position) < CONTEST_RANGE:
			d.start_jump("swat" if d.grab.kind == CatchState.Kind.SWAT else "catch_high")
		# And for one that is put up high, if it is not over him already.
		if can and ball.height == FC.HIGH and d != _ball_player and recv != null and recv.jump_t > 0.0 and d.jump_t <= 0.0 \
				and FieldGeo.hdist(d.position, recv.position) < CONTEST_RANGE \
				and CatchResolver.placed_share(d.position, ball.land_point, ball.from, ball.height) > PLACED_OVER:
			d.start_jump("swat")


## The receiver starts going for the ball the way he has been told to, a
## moment before it gets there, and leaves his feet for one he cannot run to.
func _ready_receiver(recv: Player) -> void:
	if recv == null or recv.act != Player.Act.FREE:
		return
	var st := recv.grab
	if recv.dive_t <= 0.0 and recv.jump_t <= 0.0 and catch_style != FC.CATCH_AGGRESSIVE \
			and st.miss > CatchPlan.DIVE_FROM and st.miss < CatchPlan.DIVE_REACH and st.eta <= CatchPlan.DIVE_LEAD:
		_note("%s dives for it, %.1f yds away" % [recv.role, st.miss])
		recv.start_catch_dive(ball.land_point)
	if _catch_ready:
		return
	if ball.height == FC.HIGH and catch_style == FC.CATCH_NONE and st.eta < CatchPlan.JUMP_LEAD:
		_catch_ready = true
		recv.start_jump("catch_high")
		return
	match catch_style:
		FC.CATCH_AGGRESSIVE:
			if st.eta < _catch_lead():
				_catch_ready = true
				recv.start_jump("catch_high")
		FC.CATCH_RAC, FC.CATCH_POSSESSION:
			if st.eta < 0.25:
				_catch_ready = true


## A man has got his hands to the ball. `how` is what came of it: "catch",
## "drop" (it went through them), "knocked" (a defender got it out), "deflect"
## (he batted it away), "miss", "jarred" (hit out of his arms) or "out" (caught
## out of bounds).
func _touch(p: Player, how: String, bobbled: bool = false) -> void:
	var st := p.grab
	if st.ball != ball or st.phase == CatchState.Phase.NONE:
		# Nobody saw this coming (a test, or a ball that fell to him).
		st.clear()
		st.ball = ball
		st.kind = CatchState.Kind.HANDS
		st.at = ball.position
		st.rel = ball.position - p.position
		st.secure = CatchPlan.secure_for(st.kind, p.data.catching, catch_style, catch_grade)
	st.eta = 0.0
	st.touched_at = ball.position
	st.touched_vel = ball.vel
	st.result = how
	st.bobble = bobbled
	st.bobble_t = 0.0
	if bobbled:
		st.bobble_t = 0.34 if how == "catch" else 0.22
	if how == "catch" or how == "out":
		st.carry_side = _carry_side(p)
		st.set_phase(CatchState.Phase.SECURE)
	else:
		st.set_phase(CatchState.Phase.LOST)
	# Everybody else going for it sees that it is gone.
	for o: Player in players:
		if o != p and o.grab.ball == ball and o.grab.phase <= CatchState.Phase.REACH and o.grab.phase != CatchState.Phase.NONE:
			o.grab.rival = p
			o.grab.result = "beaten"
			o.grab.set_phase(CatchState.Phase.LOST)


## The arm a ball goes under: the one away from the nearest man who wants it.
func _carry_side(p: Player) -> float:
	var near: Player = null
	var nd := 6.0
	for o: Player in players:
		if o.is_offense == p.is_offense or o.act == Player.Act.DOWN:
			continue
		var dd := FieldGeo.hdist(o.position, p.position)
		if dd < nd:
			nd = dd
			near = o
	if near == null:
		# Nobody about: the sideline side, as he is taught.
		return 1.0 if p.position.x >= 0.0 else -1.0
	return -1.0 if (near.position - p.position).dot(p.right_dir()) > 0.0 else 1.0


## The ball is at `spot` and it is the receiver's, or it has come down.
func _resolve_arrival(spot: Vector3, recv_first: bool) -> void:
	var recv := ball.target
	var out := CatchResolver.at_arrival(recv, spot, defense, rng, catch_style, ball.checked, recv_first, catch_grade, ball.height, ball.from)
	var first: Player = out["first"]
	_note("ball arrives: %s (first to it %s, receiver %.1f yds away, catch chance %.2f)%s" % [
		out["result"], first.role if first != null else "nobody", out["reach"], out["chance"], ", bobbled" if out["bobble"] else ""])
	match out["result"]:
		"catch":
			_complete_catch(recv, out["bobble"])
		"interception":
			_intercept(out["by"])
		_:
			var knocked: Player = out["broken_by"]
			var his := recv != null and recv.act == Player.Act.FREE and float(out["reach"]) <= CatchResolver.REACH and first == recv
			if his:
				_touch(recv, "knocked" if knocked != null else "drop", out["bobble"])
			_break_up(knocked, his)


## The pass is incomplete. `by` is the defender who knocked it away, if one
## did; `off_hands` = it got as far as the receiver's hands. The play is not
## over until the ball is on the ground.
func _break_up(by: Player = null, off_hands: bool = false) -> void:
	var was := ball.vel
	if ball.state == Ball.S.HELD and ball.holder != null:
		ball.position = ball.holder.position + Vector3(0, 1.25, 0)
	if by != null and by.act == Player.Act.FREE:
		_note("%s breaks it up" % by.role)
		ball.vel = by.break_up_pass(ball.position, was)
		if not off_hands:
			_touch(by, "deflect")
	elif off_hands:
		# Through his hands: it keeps some of its pace and pops up off them.
		var along := Steering.flat(was)
		ball.vel = along * 0.3 + Vector3(0.0, 2.2, 0.0) + along.normalized().cross(Vector3.UP) * rng.randf_range(-1.6, 1.6)
	else:
		ball.vel = Vector3(was.x * 0.25, 2.5, was.z * 0.25)
	ball.go_loose()
	if state != State.LIVE:
		return
	phase = Phase.AIR
	carrier = null
	user = null
	_loose_until = time + DEAD_BALL


## He has it. What happens next depends on how he went for it.
func _complete_catch(recv: Player, bobbled: bool = false) -> void:
	# At the edge of the field it only counts with his feet in it.
	var feet := CatchResolver.feet_in(recv, catch_style, catch_grade)
	if feet["out"] or (feet["tap"] and rng.randf() >= float(feet["chance"])):
		_note("%s has it but is out of bounds (chance of getting his feet in %.2f)" % [recv.role, feet["chance"]])
		_touch(recv, "out", bobbled)
		ball.give(recv)
		incomplete_why = "Out of bounds"
		recv.gather = 0.5
		_end_play("incomplete", recv.position)
		return
	_touch(recv, "catch", bobbled)
	if feet["tap"]:
		recv.grab.sideline = true
		_note("%s gets his feet down in bounds: a toe tap (chance %.2f)" % [recv.role, feet["chance"]])
	ball.give(recv)
	pass_caught = true
	caught_at = time
	# A defender who chose to play the man rather than the ball hits him now.
	if chaser != null and chaser.ball_play == FC.PLAY_RECEIVER and chaser.act == Player.Act.FREE:
		chaser.wrap_cd = 0.0
		chaser.start_wrap()
		chaser.hit_on_catch = chaser.wrap_t > 0.0
	if recv.dive_t > 0.0:
		# Laid out for it: he comes down with the ball where he is.
		recv.vel *= 0.7
		if recv.position.z <= -FC.GOAL_Z:
			_end_play("td", recv.position)
			return
		recv.knock_down(99.0, "catch_dive")
		_end_play("tackle", recv.position)
		return
	var share := CatchPlan.grade_share(catch_grade)
	match catch_style:
		FC.CATCH_POSSESSION:
			# Both hands on it and down he goes: nothing more, nothing lost.
			recv.vel *= 0.3
			if recv.position.z <= -FC.GOAL_Z:
				_end_play("td", recv.position)
				return
			recv.knock_down(99.0, "catch_fall")
			_end_play("tackle", recv.position)
			return
		FC.CATCH_AGGRESSIVE:
			# He comes down flat-footed.
			if recv.jump_t > 0.0:
				recv.land_slow = 0.25
			else:
				recv.vel *= 0.25
			catch_grace = 0.45
		FC.CATCH_RAC:
			# In stride, and already running: if it was called on time.
			recv.gather = lerpf(0.72, 1.0, share)
			catch_grace = lerpf(0.3, 0.0, share)
		_:
			recv.gather = 0.72          # securing the catch costs a step
			catch_grace = 0.3
			if ball.height == FC.HIGH:
				recv.land_slow = 0.25
			elif ball.height == FC.LOW:
				recv.vel *= 0.5         # he has had to go down for it
	_set_carrier(recv, true)


## The defense has the ball. Except on a try, the play carries on: the man who
## caught it runs it back and the offense has to get him down.
func _intercept(d: Player) -> void:
	_touch(d, "catch")
	ball.give(d)
	if drive.is_try:
		_end_play("interception", d.position)
		return
	returning = true
	phase = Phase.RETURN
	carrier = d
	_int_yards = FieldGeo.yards_from_z(d.position.z)
	run_declared_at = time
	run_declared_fast = true
	catch_grace = 0.3
	last_broken_t = -10.0
	for p: Player in players:
		p.release_block()
		p.block_target = null
		p.steps = ""
	for o: Player in offense:
		var chase := PursuitBrain.new()
		chase.react = 0.25 + (99 - o.data.awareness) * 0.01
		o.brain = chase
	for x: Player in defense:
		x.brain = EscortBrain.new()
	chaser = null
	chaser_manual = false
	if ball_provider() != null:
		user = d
	else:
		user = null
		d.brain = ReturnerBrain.new()
	_note("%s runs it back from the %.0f" % [d.role, _int_yards])


func _check_score() -> void:
	var h := ball.holder
	if h == null or ball.state != Ball.S.HELD:
		return
	if returning:
		if h.position.z >= FC.GOAL_Z:
			_end_play("td", h.position)
	elif h.is_offense and h.position.z <= -FC.GOAL_Z:
		_end_play("td", h.position)


func _check_tackles() -> void:
	var c := ball.holder
	if c == null or ball.state != Ball.S.HELD or (phase == Phase.KICK and kicking.stage != KickPlay.Stage.HELD):
		return
	if c.is_offense == returning:
		return          # the ball is with the side that is not meant to have it
	if phase == Phase.KICK and (kicking.swinging() or (kicking.placed() and time < KickPlay.TOO_LATE)):
		return          # it is on its way down to the ground: they are after the ball, not him
	var in_pocket := c == qb and (phase == Phase.QB or (phase == Phase.KICK and user != qb))
	for d: Player in tacklers():
		if d.act != Player.Act.FREE or d.tackle_cd > 0.0:
			continue
		var blocked := d.engaged_with != null
		var dist := FieldGeo.hdist(d.position, c.position)
		if d != chaser and d.brain is DefenderBrain and (d.brain as DefenderBrain).fooled(d, self):
			continue        # he thinks the other one has it
		# A person's choice of tackle; the computer's defenders just tackle.
		var style := FC.TACKLE_NONE
		if d.lunge_t > 0.0:
			style = FC.TACKLE_AGGRESSIVE
		elif d.wrap_t > 0.0 and not blocked:
			style = FC.TACKLE_CONSERVATIVE
		var reach := 0.95 if blocked else 1.05
		if style == FC.TACKLE_CONSERVATIVE:
			reach = 1.7 if d.hit_on_catch else 1.4
		var factor := 1.0
		if dist > reach:
			# Out of arm's reach. A free defender who is about to be run past
			# can still leave his feet: longer range, lower odds, and he is
			# on the ground if he misses.
			if blocked or dist > LUNGE_RANGE:
				continue
			if d.lunge_t > 0.0:
				factor = 0.85       # a person chose to dive: he gets his shot
			else:
				var rel := Steering.flat(c.position - d.position)
				var closing := -(c.vel - d.vel).dot(rel / maxf(dist, 0.01))
				if closing > 0.6:
					continue        # still gaining on him: wait for a better shot
				factor = lerpf(0.9, 0.6, (dist - reach) / (LUNGE_RANGE - reach))
		d.tackle_cd = 0.9
		var recent := time - last_broken_t < 0.7
		var chance := TackleResolver.chance(c, d, in_pocket, recent, style, d.eng_lev) * factor
		if d.hit_on_catch and style == FC.TACKLE_CONSERVATIVE:
			chance = maxf(chance, 0.9)      # he was waiting for him
		var made := rng.randf() < chance
		_tally_try(c, dist <= reach, made)
		_note("%s tackle attempt on %s at %.1f yds, style %d, chance %.2f: %s" % [d.role, c.role, dist, style, chance, "made" if made else "broken"])
		var big_hit := style == FC.TACKLE_AGGRESSIVE or d.hit_on_catch
		_feel_tackle(c, d, (1.0 if big_hit else 0.8) if made else 0.55)
		if made:
			if pass_caught and not returning and c.securing():
				# Hit before he had it put away.
				var p_jar := CatchResolver.jar_chance(c, d, catch_style, big_hit)
				if rng.randf() < p_jar:
					_note("%s jars the ball loose (chance %.2f)" % [d.role, p_jar])
					pass_caught = false
					var hit_way := Steering.flat(c.position - d.position).normalized()
					_touch(c, "jarred")
					_break_up()
					ball.vel = hit_way * 3.0 + Steering.flat(d.vel) * 0.4 + Vector3(0.0, 2.6, 0.0)
					d.knock_down(1.2, "hit")
					c.vel = c.vel * 0.3 + hit_way * 2.0
					c.knock_down(1.5, "down_back")
					return
				_note("%s holds on through the hit (chance of losing it %.2f)" % [c.role, p_jar])
			var going := c.vel.normalized() if c.vel.length() > 0.5 else Vector3.ZERO
			var spot := c.position
			if not in_pocket:
				# Where he goes down is up to the hit: a weak one carries him
				# on, a big one stops him there or drives him back.
				var fall := TackleResolver.fall_forward(c, d, style)
				spot += going * fall
				_note("%s goes down %.1f yds %s" % [c.role, absf(fall), "on" if fall >= 0.0 else "back"])
			match style:
				FC.TACKLE_AGGRESSIVE:
					# Stopped where he stands and driven back.
					c.vel *= 0.1
					d.knock_down(1.6, "hit")
					c.knock_down(99.0, "down_back")
				FC.TACKLE_CONSERVATIVE:
					# Brought down, but falling forward.
					c.vel *= 0.6
					d.knock_down(1.3, "tackle")
					c.knock_down(99.0, "down_front")
				_:
					d.knock_down(1.6, "tackle")
					c.vel *= 0.45
					c.knock_down(99.0, "down_front")
			_tally_tackler(d, blocked)
			_end_play("tackle", _spot_in_play(spot, c.position))
			return
		# Broken tackle.
		last_broken_t = time
		if c.move == Player.Move.TRUCK:
			d.knock_down(1.5, "down_back")
			c.vel *= 0.75
		elif style == FC.TACKLE_CONSERVATIVE:
			d.stun(0.4)             # still on his feet, a step behind
			c.vel *= 0.8
		else:
			if not blocked:
				d.knock_down(1.4 if factor < 1.0 else 1.0, "tackle")
			c.vel *= 0.55 if factor >= 1.0 else 0.85


## Where a tackle is marked, given where the hit moved the runner to: it may
## not carry him over a goal line or a sideline he had not reached himself.
func _spot_in_play(spot: Vector3, at: Vector3) -> Vector3:
	if absf(at.z) < FC.GOAL_Z:
		spot.z = clampf(spot.z, -FC.GOAL_Z + 0.2, FC.GOAL_Z - 0.2)
	if absf(at.x) < FC.HALF_WIDTH:
		spot.x = clampf(spot.x, -FC.HALF_WIDTH + 0.2, FC.HALF_WIDTH - 0.2)
	return spot


func _check_bounds() -> void:
	var c := ball.holder
	if c == null or ball.state != Ball.S.HELD or c.is_offense == returning or (phase == Phase.KICK and kicking.stage != KickPlay.Stage.HELD):
		return
	if absf(c.position.x) >= FC.HALF_WIDTH or absf(c.position.z) >= FC.GOAL_Z + FC.END_DEPTH:
		_end_play("oob", c.position)
	elif c.move == Player.Move.DIVE and c.move_t <= 0.0:
		c.knock_down(99.0, "down_front")
		_end_play("tackle", c.position)


func _separate() -> void:
	var n := players.size()
	var min_d := FC.PLAYER_RADIUS * 2.0
	for i in n:
		var a := players[i]
		if a.act == Player.Act.DOWN or a.act == Player.Act.STANCE:
			continue
		for j in range(i + 1, n):
			var b := players[j]
			if b.act == Player.Act.DOWN or b.act == Player.Act.STANCE:
				continue
			var dx := b.position.x - a.position.x
			var dz := b.position.z - a.position.z
			var l2 := dx * dx + dz * dz
			if l2 >= min_d * min_d or l2 < 0.000001:
				continue
			var l := sqrt(l2)
			var push := (min_d - l) * 0.5 / l
			a.position.x -= dx * push
			a.position.z -= dz * push
			b.position.x += dx * push
			b.position.z += dz * push
	# Only the ball carrier may leave the field.
	for p: Player in players:
		if p != ball.holder:
			p.position.x = clampf(p.position.x, -FC.HALF_WIDTH - 2.5, FC.HALF_WIDTH + 2.5)
			p.position.z = clampf(p.position.z, -FC.GOAL_Z - FC.END_DEPTH - 2.0, FC.GOAL_Z + FC.END_DEPTH + 2.0)


## Tells a person when the player he is steering runs into somebody or gets
## tied up in a block. It is told once for each meeting, not all the while
## they lean on each other, and men he was already touching when he took
## control of this player do not count.
func _feel_contact(p: Player, who: InputProvider) -> void:
	if not is_human(who):
		return
	if p == null or p.act == Player.Act.DOWN:
		_felt.erase(who)
		return
	var was: Dictionary = _felt.get(who, {})
	var fresh: bool = was.get("player") != p
	var met: Dictionary = {} if fresh else was["met"]
	var hardest := 0.0
	for o: Player in players:
		if o == p or o.act == Player.Act.DOWN:
			continue
		var held := p.engaged_with == o or o.engaged_with == p
		if not held and FieldGeo.hdist(p.position, o.position) > FC.PLAYER_RADIUS * 2.0 + 0.04:
			continue
		if not fresh and time - float(met.get(o, -9.0)) > CONTACT_GAP:
			var way := Steering.flat(o.position - p.position).normalized()
			var closing := maxf((p.vel - o.vel).dot(way), 0.0)
			var hard := clampf(0.2 + closing * 0.05, 0.2, 0.7)
			hardest = maxf(hardest, hard * (0.6 if o.is_offense == p.is_offense else 1.0))
		met[o] = time
	_felt[who] = {"player": p, "met": met}
	if hardest > 0.0:
		who.felt_contact(hardest)


## The same for a tackle, for whoever is steering either man in it.
func _feel_tackle(c: Player, d: Player, strength: float) -> void:
	if c == user and is_human(ball_provider()):
		ball_provider().felt_contact(strength)
	if d == chaser and chase_provider() != null:
		chase_provider().felt_contact(strength)


## What the blockers are protecting and the defense is hunting.
func protect_point() -> Vector3:
	if carrier != null:
		return carrier.position
	return qb.position


## True while the men up front are playing a run: somebody is running with
## the ball, or most of the offensive line is run blocking and the ball has not
## been thrown. It goes by what those linemen are doing, which is what
## anybody across from them can feel.
func is_run_context() -> bool:
	if phase == Phase.CARRIER and carrier != null:
		return true
	if phase == Phase.AIR:
		return false
	var n := 0
	for role: String in FC.OL_ROLES:
		var pl: Player = off_by_role.get(role)
		if pl == null:
			continue
		var b := pl.brain as Blocker
		var pb := pl.brain as PathBrain
		if b == null and pb != null:
			b = pb.then as Blocker        # a puller: he is on his way to a run block
		if b != null and b.mode == Blocker.Mode.RUN and time >= b.hold_until:
			n += 1
	return n >= RUN_BLOCKERS


# ---------------------------------------------------------------- the record of a play

## The ball is snapped: writes down what was called and how the defense stood.
func _start_tally() -> void:
	var t := PlayResult.new()
	t.def_id = def_play.id
	t.def_name = def_play.name
	t.def_formation = def_play.formation
	t.run_type = _run_drawn_up()
	t.fake = play.play_action
	if play.run_look():
		t.run_gap = _nearest_gap(play.aim_x)
	for d: Player in defense:
		if los_z - d.position.z <= BOX_DEPTH and absf(d.position.x - ball_x) <= BOX_HALF:
			t.box += 1
		var b := d.brain as DefenderBrain
		if b != null and b.kind == DefenderBrain.Kind.RUSH:
			t.rushers += 1
			if not d.down:
				t.blitzers += 1
		else:
			t.droppers += 1
	if not run_fits.is_empty():
		t.open_gaps = 0
		for w: Dictionary in fit_warnings:
			if w.get("type", "") == "open":
				t.open_gaps += 1
	_tally = t
	_tied_up.clear()
	_judged.clear()


## The run a play is drawn up as, before anybody knows who ends up with the
## ball (see PlayResult.run_type).
func _run_drawn_up() -> String:
	if not play.run_look():
		return ""
	match String(play.option.get("kind", "")):
		"handoff":
			return "read_option"
		"pitch":
			return "pitch_option"
		"rpo", "rpo_keep":
			return "rpo"
	var how: String = play.assign.get("QB", {}).get("type", "")
	if play.pass_look:
		return "draw"
	if how == "qb_toss":
		return "toss"
	if how == "qb_run":
		return "qb_run"
	if not play.guided:
		return "inside_zone"        # the one hand-off that is not drawn up man by man
	if play.motion.get("kind", "") == "jet" and play.motion.get("role", "") == play.carrier:
		return "jet"
	return "handoff"


## The gap nearest a point along the line, numbered as RunBlocks does. Halfway
## between two it is the wider one.
static func _nearest_gap(x: float) -> int:
	var best := 0
	var bd := INF
	for n: int in range(RunBlocks.OUTSIDE, 0, -1):
		for gap: int in [-n, n]:
			var d := absf(x - RunBlocks.gap_x(gap))
			if d < bd - 0.01:
				bd = d
				best = gap
	return best


## Each tick of a live play: who is tied up in a block, whether the rush has
## got to a quarterback who still has the ball to throw, and whether the
## protection has had to leave a rusher to nobody.
func _watch_rush() -> void:
	if _tally == null or returning:
		return
	for d: Player in defense:
		if d.engaged_with != null:
			_tied_up[d] = true
	var in_hand := ball.state == Ball.S.HELD and ball.holder == qb
	if not in_hand or not (phase == Phase.QB or (phase == Phase.MESH and play.kind == "pass")):
		return
	if _tally.free_rusher == "" and not protection.left_alone.is_empty():
		_tally.free_rusher = protection.left_alone[0].role
	if not _tally.pressure and is_pressured():
		_tally.pressure = true
		_tally.pressure_t = time


## Each tick of a live play: what each defender had made of the play as it
## stood FOOLED_AT seconds in, once that has reached him; and, when a run
## first crosses the line, which gap it came through and whether the man who
## had that gap was standing in it. Nothing here changes the play.
func _watch_fits() -> void:
	if _tally == null or returning or run_fits.is_empty():
		return
	for d: Player in defense:
		var b := d.brain as DefenderBrain
		if b == null or b.fit.is_empty() or _judged.has(d) or time < FOOLED_AT + b.lag:
			continue
		_judged[d] = true
		_tally.fooled = maxi(_tally.fooled, 0) + (1 if _is_fooled(b) else 0)
	if _tally.hole_gap != 0 or _tally.run_type == "" or pass_caught:
		return
	var c := carrier
	if phase != Phase.CARRIER or c == null or not c.is_offense or c.position.z >= los_z:
		return
	var bd := INF
	for gap: int in RunFits.gaps(play.positions):
		var off := absf(keys.gap_x_now(gap) - c.position.x)
		if off < bd:
			bd = off
			_tally.hole_gap = gap
	_tally.unblocked_l2 = 0
	for d: Player in defense:
		var b := d.brain as DefenderBrain
		if b == null:
			continue
		if PlayResult.group_of(d.home_role) in ["LB", "S"] and not _tied_up.has(d):
			_tally.unblocked_l2 += 1
		if not RunFits.kind_of(b.fit) in [RunFits.Kind.GAP, RunFits.Kind.TWO_GAP]:
			continue
		var first := int(b.fit.get("gap", 0)) == _tally.hole_gap
		if not first and int(b.fit.get("gap2", 0)) != _tally.hole_gap:
			continue
		if _tally.hole_owner == "" or first:
			_tally.hole_owner = d.role
		# In it, on his feet, and not walled off from the runner by a blocker.
		if d.act == Player.Act.FREE and FieldGeo.hdist(d.position, c.position) <= HOLE_REACH:
			if d.engaged_with == null or BlockSystem.ball_side(d, c):
				_tally.hole_filled = true


## True for a defender who has the play wrong: he takes a pass for a run or a
## run for a pass, or a run for one going the other way. A play that can be
## either fools nobody.
func _is_fooled(b: DefenderBrain) -> bool:
	if b.belief == DefenderBrain.Belief.READ or play.kind == "rpo":
		return false
	var is_run := play.kind == "run"
	if (b.belief == DefenderBrain.Belief.RUN) != is_run:
		return true
	return is_run and b.belief_side != 0 and absf(play.aim_x) >= 1.0 and b.belief_side != signi(int(signf(play.aim_x)))


## A defender has gone for the man with the ball. The first time one has him
## within reach is where contact was made. A dive from further off that comes
## up empty is not contact; one that brings him down is.
func _tally_try(c: Player, in_reach: bool, made: bool) -> void:
	if _tally == null or returning:
		return
	if (in_reach or made) and is_nan(_tally.contact_depth):
		_tally.contact_depth = FieldGeo.yards_from_z(c.position.z) - drive.ball_on
	if not made:
		_tally.missed += 1


## And this one has brought him down.
func _tally_tackler(d: Player, blocked: bool) -> void:
	if _tally == null or returning:
		return
	_tally.tackler = d.role
	_tally.tackler_pos = PlayResult.group_of(d.home_role)
	_tally.tackler_blocked = blocked
	_tally.tackler_unblocked = not _tied_up.has(d)
	var b := d.brain as DefenderBrain
	if b != null:
		_tally.tackler_fit = RunFits.kind_name(RunFits.kind_of(b.fit))


## The play is over and `res.type` is known: says which run it turned out to
## be, now that it is clear who had the ball.
func _tally_run(res: PlayResult) -> void:
	res.sacked = res.type == "sack"
	if res.type != "run" or res.kneeled:
		return
	var kept_it := ball.holder == qb
	match String(play.option.get("kind", "")):
		"handoff":
			res.run_type = "read_keep" if kept_it else "read_give"
		"pitch":
			res.run_type = "option_keep" if kept_it else "option_pitch"
		"rpo", "rpo_keep":
			if not kept_it:
				res.run_type = "rpo_give"
			else:
				res.run_type = "rpo_keep" if kept else "scramble"
		_:
			if not play.run_look():
				res.run_type = "scramble"


# ---------------------------------------------------------------- end of play

func _end_play(how: String, spot: Vector3) -> void:
	if state != State.LIVE:
		return
	var res := _tally if _tally != null else PlayResult.new()
	_tally = null
	res.play_id = play.id
	res.play_name = play.name
	res.play_kind = play.kind
	res.how = how
	res.free_kick = play.free
	if kicking != null and play.is_kick() and kicking.fill(res, how, spot):
		pass
	elif returning:
		res.type = "interception"
		res.returned = true
		res.end_yards = drive.ball_on
		res.end_x = spot.x
		res.return_end = FieldGeo.yards_from_z(spot.z)
		res.return_yards = _int_yards - res.return_end
	else:
		_fill_result(res, how, spot)
		_tally_run(res)
	if kicking != null:
		kicking.stage = KickPlay.Stage.DONE
	phase = Phase.DEAD
	user = null
	chaser = null
	last_result = res
	last_outcome = drive.apply(res)
	if not is_nan(res.contact_depth) and res.type in ["run", "complete", "sack"]:
		# A try counts for no yards, but he still had to get there.
		var went := minf(res.end_yards, 100.0) - res.start_yards if drive.is_try else res.gain
		res.yards_after_contact = went - res.contact_depth
	if rules != null and rules.record(res, drive) == "warning":
		_warn()
	play_log.append(res)
	_count_stats(res)
	var text := _describe(res)
	_set_state(State.POST_PLAY)
	play_ended.emit(text[0], text[1])


## Adds a finished play to the stats.
func _count_stats(res: PlayResult) -> void:
	var tackler: PlayerData = null
	if res.tackler != "":
		for d: Player in defense:
			if d.role == res.tackler:
				tackler = d.data
	var foot := kicking.kicker if kicking != null else null
	stats.record(res, poss, qb.data if qb != null else null, ball.holder.data if ball.holder != null else null,
		tackler, foot.data if foot != null else null)


func _fill_result(res: PlayResult, how: String, spot: Vector3) -> void:
	match how:
		"incomplete":
			res.type = "incomplete"
			res.end_yards = drive.ball_on
		"interception":
			res.type = "interception"
			res.end_yards = drive.ball_on
			res.end_x = spot.x
			res.return_end = FieldGeo.yards_from_z(spot.z)
		_:
			res.end_yards = FieldGeo.yards_from_z(spot.z)
			res.end_x = spot.x
			if how == "td":
				res.end_yards = 100.0
			if pass_caught:
				res.type = "complete"
			elif (play.kind == "pass" or (play.kind == "rpo" and phase == Phase.QB)) and ball.holder == qb and res.end_yards < drive.ball_on:
				res.type = "sack"
			else:
				res.type = "run"
				res.kneeled = play.kind == "kneel"


## Whoever has just scored on a kick shows it.
func _cheer(res: PlayResult, words: Array[String]) -> Array[String]:
	if res.points > 0:
		for p: Player in (defense if last_outcome == "return_td" else offense):
			if p.act == Player.Act.FREE:
				p.celebrate = true
	return words


## The banner for a finished play, as [title, subtitle].
func _describe(res: PlayResult) -> Array[String]:
	var title := ""
	var sub := ""
	var g := int(floor(absf(res.gain) + 0.5))
	if kicking != null and play.is_kick() and (res.ending != "" or res.type in ["field_goal", "pat"]):
		return _cheer(res, kicking.words(res))
	match last_outcome:
		"touchdown":
			title = "TOUCHDOWN!"
			sub = "%d-yard %s" % [g, "pass" if res.type == "complete" else "run"]
			for p: Player in offense:
				if p.act == Player.Act.FREE:
					p.celebrate = true
		"interception":
			var who := ball.holder.data.last_name() if ball.holder != null else "Defense"
			var ry := int(floor(res.return_yards + 0.5))
			title = "INTERCEPTED"
			sub = "%s picks it off" % who
			if res.how == "td":
				title = "PICK SIX!"
				sub = "%s takes it all the way back" % who
				for p: Player in defense:
					if p.act == Player.Act.FREE:
						p.celebrate = true
			elif res.returned and ry >= 1:
				sub = "%s brings it back %d" % [who, ry]
		"turnover_downs":
			title = "TURNOVER ON DOWNS"
			sub = "4th down conversion failed"
		"safety":
			var who := ball.holder.data.last_name() if ball.holder != null else "Ball carrier"
			title = "SAFETY"
			sub = "%s was tackled in the endzone"
		"try_good":
			title = "TWO-POINT TRY IS GOOD"
			sub = "+2 points"
		"try_failed":
			title = "TRY FAILED"
			sub = "Tough shit"
		_:
			match res.type:
				"incomplete":
					title = "SPIKE" if res.spiked else "INCOMPLETE"
					sub = "The clock is stopped" if res.spiked else incomplete_why
				"sack":
					title = "SACK"
					sub = "Loss of %d" % g
				_:
					if res.kneeled:
						title = "QB KNEEL"
					elif g == 0:
						title = "NO GAIN"
					elif res.gain < 0.0:
						title = "LOSS OF %d" % g
					else:
						title = "+%d YARDS" % g
					sub = "The clock keeps running" if res.kneeled else "Next down"
			if last_outcome == "first_down":
				sub = title.capitalize() if res.type != "incomplete" else ""
				title = "FIRST DOWN"
	var out: Array[String] = [title, sub]
	return out


func _coast(dt: float) -> void:
	for p: Player in players:
		p.want_vel = Vector3.ZERO
		p.face_dir = Vector3.ZERO
		p.steps = ""
		p.integrate(dt)
	ball.step(dt)


func _step_post(dt: float) -> void:
	_coast(dt)
	if rules != null and _step_tempo(dt):
		return
	if state_t < post_time or asking != "":
		return
	if rules != null:
		_apply_step(rules.next_step())
		return
	if drive.over:
		session["drives"] += 1
		if drive.outcome == "touchdown":
			session["touchdowns"] += 1
		_set_state(State.DRIVE_OVER)
	else:
		_huddle()
		_set_state(State.PLAY_CALL)
