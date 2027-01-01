class_name ScreenBlock
extends Blocker
## A screen: he pass blocks for a moment, lets his man go by, and gets out in
## front of the receiver to block downfield.

static var HOLD := 1.1       # seconds he blocks before he lets his man go

var way := 1.0               # the side the screen is thrown to, -1 left or 1 right
var wide := 5.0              # how far from the ball he sets up to lead


func tick(p: Player, g: FootballMatch, dt: float) -> void:
	if g.time < HOLD:
		super.tick(p, g, dt)
		return
	p.release_block()
	p.block_target = null
	var out := PathBrain.new()
	out.points.append(FieldGeo.play_to_world(Vector2(way * wide, -1.0), g.ball_x, g.los_z))
	out.then = Blocker.new()
	out.then.mode = Blocker.Mode.RUN
	p.brain = out
	out.tick(p, g, dt)
