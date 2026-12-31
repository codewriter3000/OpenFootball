class_name GameCamera
extends Camera3D
## The broadcast-style camera behind the offense. It frames the whole
## formation before the snap, backs up with the quarterback, and tightens on
## whoever has the ball.

## Where it sits while the ratings are being shown.
const RATINGS_BACK := 19.0
const RATINGS_HEIGHT := 18.0
const RATINGS_AHEAD := -5.0

var game: FootballMatch
var focus := Vector3.ZERO
var back := 21.0
var height := 9.5
var overhead := false      # debug: look straight down at the play
var ahead := -7.0          # how far past the focus the camera looks (-Z is upfield)
var _first := true
var _turned := false       # it is behind the receiving side, looking the other way


func _ready() -> void:
	fov = 55.0
	near = 0.3
	far = 500.0
	current = true


## Cuts straight to the new spot instead of gliding there (change of possession).
func cut() -> void:
	_first = true


func _process(dt: float) -> void:
	if game == null or game.ball == null:
		return
	var tf := Vector3(game.ball_x, 0.0, game.los_z)
	var tb := 21.0
	var th := 9.5
	var ta := -7.0
	var rate := 3.5
	if game.turned() != _turned:
		_turned = not _turned
		_first = true          # it cuts: swinging round would only be dizzying
	var way := -1.0 if _turned else 1.0
	match game.state:
		FootballMatch.State.PLAY_CALL:
			tb = 23.0
			th = 11.0
		FootballMatch.State.PRE_SNAP:
			if game.play != null and game.play.unit != "":
				var v := kick_view()
				tf = v["focus"]
				tb = v["back"]
				th = v["height"]
				ta = v["ahead"]
			elif game.showing_ratings():
				# Higher, so the two lines and the men behind them spread out.
				tb = RATINGS_BACK
				th = RATINGS_HEIGHT
				ta = RATINGS_AHEAD
				rate = 7.0
		_:
			var ball := game.ball
			if _turned:
				# Behind the man waiting for the kick, and then behind whoever has it.
				tf = game.carrier.position if game.returning and game.carrier != null else game.kicking.returner.position if game.kicking.returner != null else tf
				tb = 15.0
				th = 7.5
				rate = 5.0
			elif game.kicking != null and game.kicking.stage in [KickPlay.Stage.HELD, KickPlay.Stage.AWAY] and (game.kicking.at_goal() or game.play.teed and game.kicking.stage == KickPlay.Stage.HELD):
				# It stays where it was, to watch it go.
				var v := kick_view()
				tf = v["focus"]
				tb = v["back"]
				th = v["height"]
				ta = v["ahead"]
			elif game.returning and game.carrier != null and game.state == FootballMatch.State.LIVE:
				# He is running at the camera: sit higher and further back, and
				# look less far upfield, so he can see what is in front of him.
				tf = game.carrier.position
				tb = 20.0
				th = 13.0
				ta = -2.0
				rate = 4.0
			elif ball.state == Ball.S.PASS or ball.state == Ball.S.LOOSE or ball.state == Ball.S.KICK:
				tf = Vector3(ball.position.x, 0.0, ball.position.z).lerp(ball.land_point, 0.35)
				tf.y = 0.0
				tb = 18.0
				th = 9.5
				rate = 5.0
			elif game.phase == FootballMatch.Phase.CARRIER and game.carrier != null:
				tf = game.carrier.position
				tb = 14.0
				th = 7.5
				rate = 5.0
			elif ball.holder != null and game.state == FootballMatch.State.LIVE:
				var q := game.qb.position
				tf = Vector3(lerpf(game.ball_x, q.x, 0.7), 0.0, q.z - 6.0)
			elif ball.holder != null:
				tf = ball.holder.position
				tb = 14.0
				th = 7.5
			else:
				tf = Vector3(ball.position.x, 0.0, ball.position.z)
				tb = 16.0
				th = 8.0
	tf.x = clampf(tf.x, -FC.HALF_WIDTH, FC.HALF_WIDTH)
	if _first:
		_first = false
		focus = tf
		back = tb
		height = th
		ahead = ta
	else:
		var w := 1.0 - exp(-rate * dt)
		focus = focus.lerp(tf, w)
		back = lerpf(back, tb, w)
		height = lerpf(height, th, w)
		ahead = lerpf(ahead, ta, w)
	if overhead:
		position = focus + Vector3(0.0, 48.0, -6.0)
		look_at(focus + Vector3(0.0, 0.0, -6.01), Vector3(0, 0, -1))
		return
	var far := GameSettings.reach()
	position = focus + Vector3(0.0, height * far, back * far * way)
	look_at(focus + Vector3(0.0, 1.0, ahead * way), Vector3.UP)


## Where it looks at a kicking formation from: behind the kicker, low enough
## to see the posts over the line when that is where it is going, or behind
## whoever is waiting for it.
func kick_view() -> Dictionary:
	var k := game.kicking
	var line := Vector3(game.ball_x, 0.0, game.los_z)
	if _turned:
		var at := k.returner.position if k != null and k.returner != null else line
		return {"focus": at, "back": 15.0, "height": 7.5, "ahead": -7.0}
	if k != null and k.at_goal():
		var from := Vector3(game.ball_x, 0.0, k.spot().z)
		return {"focus": from, "back": 11.0, "height": 5.0, "ahead": -24.0}
	return {"focus": line, "back": 30.0, "height": 13.0, "ahead": -7.0}
