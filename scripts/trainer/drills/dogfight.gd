class_name DogfightDrill
extends Drill
## A ball thrown up for grabs, as in the back yard: four men under it, every
## one for himself, and it belongs to whoever comes down with it. There is
## nobody to cover and nobody to help.
##
## The match only moves the men here. Who gets the ball is settled in `_settle`.

const RIVALS := [["CB1", false], ["Z", true], ["SS", false]]
const LANDS := Vector2(13.0, 21.0)       # yards past the line that it comes down, between these
const ACROSS := 7.0                      # and this far to either side
const RING := 6.5                        # how far from there everybody starts
const HANG := Vector2(2.7, 3.3)          # seconds in the air
const HEIGHT := 0.3                      # how high off the ground its flight is reckoned to
const REACH := 1.05                      # how far from him a man can take it, along the ground
const IN_IT := 1.7                       # and this near he is in the fight for it
const TOP := 3.0                         # the height a man who has timed his jump takes it at
const READS := [2.6, 1.5, 0.8]           # yards out in where they think it is coming down, at first
const TIMES := [0.17, 0.10, 0.055]       # and seconds out in when they go up
const TOUGHER := [-18, -8, 2]
const MEN := ["speed", "accel", "agility", "strength", "ball_skills", "catching"]
const JUMP_LEAD := 0.28                  # seconds before it is at `TOP` that a perfect jump starts
const BODY := 1.05                       # men closer than this are leaning on each other
const SHOVE := 2.2                       # yards a second that the stronger can move the other
const W_NEAR := 1.3                      # what it is worth to be right under it,
const W_HIGH := 1.5                      # to be at the top of a jump,
const W_HANDS := 0.012                   # each point of hands,
const W_STRONG := 0.008                  # each point of strength,
const W_LUCK := 0.22                     # and luck, typically

var lands := Vector3.ZERO
var grade: int = CatchState.Grade.NONE   # how the person's jump was timed
var _winner: Player = null


## The person's own man.
class Hands extends Brain:
	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		var m := g as DrillMatch
		var d := m.drill as DogfightDrill
		var ip := m.you
		var mv := ip.move_vector()
		p.want_vel = Vector3(mv.x, 0.0, -mv.y).limit_length(1.0) * p.top_speed() * (1.0 if ip.sprint_held() else 0.8)
		p.face_dir = Steering.flat(g.ball.position - p.position) if p.want_vel.length() < 1.0 else Vector3.ZERO
		if ip.catch_pressed() != FC.CATCH_NONE and p.jump_t <= 0.0 and p.jump_cd <= 0.0:
			if d.grade == CatchState.Grade.NONE:
				d.grade = CatchPlan.grade(d.due(g))
			p.start_jump("catch_high")


## Somebody else who wants it.
class Rival extends Brain:
	var off := Vector3.ZERO      # how far out he is in where he thinks it is coming down
	var late := 0.0              # and in when to go up for it

	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		var d := (g as DrillMatch).drill as DogfightDrill
		# The nearer it is the better he sees it.
		var guess := d.lands + off * clampf(d.due(g) / 2.2, 0.0, 1.0)
		var to := Steering.flat(guess - p.position)
		p.want_vel = Steering.arrive(p.position, guess, p.top_speed(), 9.0) if to.length() > 0.1 else Vector3.ZERO
		p.face_dir = Steering.flat(g.ball.position - p.position) if to.length() < 1.5 else Vector3.ZERO
		if d.due(g) <= DogfightDrill.JUMP_LEAD + late:
			p.start_jump("catch_high")


func _init() -> void:
	id = "jump_ball"             # not "dogfight": that is what Pass Protection's bests used to be called, near enough
	title = "Dogfight"
	about = "The quarterback throws it up as high as he can, and four of you are under it. Every man for himself: come down with it and it is yours. Get to the ring first, hold your ground while they lean on you, and go up when it is time."
	reps = 10
	variants = [{"id": "receiver", "name": "You against three", "defense": false,
		"goal": "Get under it, right in the middle of the ring. Then jump as the closing ring over your head turns green. Whoever is highest and nearest has the best of it.",
		"controls": [["Call for the ball", "snap"], ["Move, and lean on them", "move"], ["Sprint", "sprint"], ["Go up for it", "north"]]}]


func jumps() -> bool:
	return true


func auto_catch() -> bool:
	return true


func line_up(g: DrillMatch) -> void:
	grade = CatchState.Grade.NONE
	_winner = null
	var q := g.add_man("QB", true, Vector2(0.0, -4.0), "idle")
	g.qb = q
	g.ball.give(q)
	var at := Vector2(g.rng.randf_range(-ACROSS, ACROSS), g.rng.randf_range(LANDS.x, LANDS.y))
	lands = FieldGeo.play_to_world(at, g.ball_x, g.los_z) + Vector3(0.0, HEIGHT, 0.0)
	# All four the same way off, on the near side of it, in any order.
	var places: Array[float] = [-1.2, -0.4, 0.4, 1.2]
	for i in range(3, 0, -1):
		var j := g.rng.randi() % (i + 1)
		var was := places[i]
		places[i] = places[j]
		places[j] = was
	g.me = _under(g, "X", true, at, places[0])
	g.me.brain = Hands.new()
	for i in RIVALS.size():
		var p := _under(g, RIVALS[i][0], RIVALS[i][1], at, places[i + 1])
		DrillMatch.rate(p, MEN, by_level(TOUGHER))
		var b := Rival.new()
		b.off = Vector3(g.rng.randfn(0.0, 1.0), 0.0, g.rng.randfn(0.0, 1.0)).limit_length(1.8) * float(by_level(READS))
		b.late = g.rng.randfn(0.0, float(by_level(TIMES)))
		p.brain = b


## `round` is how far round the ring he starts, in radians from straight below it.
func _under(g: DrillMatch, role: String, on_offense: bool, at: Vector2, round: float) -> Player:
	var p := g.add_man(role, on_offense, at + Vector2(sin(round), -cos(round)) * RING)
	p.heading = atan2(-(g.qb.position.x - p.position.x), -(g.qb.position.z - p.position.z))
	p.rotation.y = p.heading
	return p


func go(g: DrillMatch) -> void:
	g.phase = FootballMatch.Phase.DEAD       # there is no play to run: only a ball in the air
	g.user = null
	g.ball.throw_pass(g.qb.position + Vector3(0.0, PassSolver.RELEASE_HEIGHT, 0.0), lands, g.rng.randf_range(HANG.x, HANG.y), null, g.qb)
	g.qb.play_timed("throw", 0.4)


## Seconds until it is low enough for a man at the top of his jump.
func due(g: FootballMatch) -> float:
	var b := g.ball
	if b.state != Ball.S.PASS:
		return INF
	var under := b.vel.y * b.vel.y + 2.0 * FC.GRAVITY * (b.position.y - TOP)
	return maxf((b.vel.y + sqrt(maxf(under, 0.0))) / FC.GRAVITY, 0.0)


func _men(g: DrillMatch) -> Array[Player]:
	var out: Array[Player] = []
	for p: Player in g.players:
		if p != g.qb:
			out.append(p)
	return out


## They lean on each other. The stronger man, and the one with more behind
## him, moves the other off his spot.
func blocks(g: DrillMatch, dt: float) -> void:
	var men := _men(g)
	for i in men.size():
		for j in range(i + 1, men.size()):
			var a := men[i]
			var b := men[j]
			var way := Steering.flat(b.position - a.position)
			if way.length() > BODY or way.length() < 0.01 or a.jump_t > 0.0 or b.jump_t > 0.0:
				continue
			way = way.normalized()
			var edge := (a.data.strength - b.data.strength) * 0.012 + (a.want_vel.dot(way) + b.want_vel.dot(way)) * 0.09
			var move := way * clampf(edge, -1.0, 1.0) * SHOVE * dt
			a.position += move
			b.position += move


func after(g: DrillMatch, _dt: float) -> void:
	var ball := g.ball
	if ball.state != Ball.S.PASS:
		return
	if ball.vel.y < 0.0:
		for p: Player in _men(g):
			if p.act == Player.Act.FREE and ball.position.y <= p.reach_height() and FieldGeo.hdist(p.position, ball.position) <= REACH:
				_settle(g)
				return
	if ball.t >= ball.T:
		g.ball.go_loose()
		g.finish(DrillRep.loss(0, "NOBODY GOT IT", "It came down in between you: be under it when it does"))


## How good a claim `p` has on the ball where it is now, before any luck.
func claim(p: Player, at: Vector3) -> float:
	var near := 1.0 - FieldGeo.hdist(p.position, at) / IN_IT
	return near * W_NEAR + p.jump_lift() * W_HIGH + ((p.data.catching if p.is_offense else p.data.ball_skills) - 75) * W_HANDS + (p.data.strength - 75) * W_STRONG


## Somebody can reach it. Everybody who is in the fight for it has his claim,
## and the best of them, with some luck, has the ball.
func _settle(g: DrillMatch) -> void:
	var at := g.ball.position
	var best := -INF
	for p: Player in _men(g):
		if p.act != Player.Act.FREE or FieldGeo.hdist(p.position, at) > IN_IT or at.y > p.reach_height() + 0.35:
			continue
		var c := claim(p, at) + g.rng.randfn(0.0, W_LUCK)
		if c > best:
			best = c
			_winner = p
	var me := g.me
	var off := FieldGeo.hdist(me.position, at)
	var lift := me.jump_lift()
	var stats := {"off": off, "high": lift * 100.0}
	g.ball.give(_winner)
	if _winner == me:
		var clean := clampf(1.0 - off / REACH, 0.0, 1.0)
		g.finish(DrillRep.win(60.0 + 20.0 * lift + 20.0 * clean, "YOU CAME DOWN WITH IT", "Up at the right time, over all of them" if lift > 0.8 else "You had the spot, and they could not move you", stats))
		return
	_winner.celebrate = true
	var why := "He got up higher than you did"
	if off > IN_IT:
		why = "You were %.1f yards from it: get to the ring first" % off
	elif grade == CatchState.Grade.NONE:
		why = "You never went up for it"
	elif grade == CatchState.Grade.EARLY:
		why = "You went up too early, and were on your way down"
	elif lift < 0.5:
		why = "You went up too late"
	elif off > 0.7:
		why = "He was right under it and you were not: take the middle of the ring"
	g.finish(DrillRep.loss(clampf(1.0 - off / 4.0, 0.0, 1.0) * 15.0, "SOMEBODY ELSE HAS IT", why, stats))


func averages() -> Array:
	return [["How far you were from under it", "off", "%.1f yds"], ["How much of your jump you had left to give", "high", "%.0f%%"]]


func props(g: DrillMatch) -> Array[Dictionary]:
	if g.state == FootballMatch.State.LIVE and g.ball.state == Ball.S.PASS:
		return [{"kind": "ring", "at": Vector3(lands.x, 0.0, lands.z), "wide": REACH}]
	return []


func view(g: DrillMatch) -> Dictionary:
	if g.state == FootballMatch.State.PRE_SNAP:
		return {"focus": Vector3(g.me.position.x * 0.5, 0.0, g.los_z - 8.0), "back": 20.0, "height": 9.5, "ahead": -6.0}
	return {"focus": Vector3(lerpf(g.me.position.x, lands.x, 0.6), 0.0, lerpf(g.me.position.z, lands.z, 0.6)), "back": 12.0, "height": 7.0, "ahead": -3.0}
