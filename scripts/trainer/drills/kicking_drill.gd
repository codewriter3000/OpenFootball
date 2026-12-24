class_name KickingDrill
extends Drill
## What the two kicking drills have in common: a line to stand behind, a snap,
## and the match's own kick (see KickPlay).

const LINE := ["LT", "LG", "C", "RG", "RT"]
const TIME := 5.0                # seconds he has to get rid of it

var kicker: Player = null


## Goes for where the ball is kicked from, at whatever pace the level has.
class Rusher extends Brain:
	var pace := 0.6

	func tick(p: Player, g: FootballMatch, _dt: float) -> void:
		p.face_dir = Vector3.ZERO
		if g.phase == FootballMatch.Phase.DEAD or g.ball.state == Ball.S.KICK:
			p.want_vel = Vector3.ZERO
			return
		var to := g.kicking.spot() + Vector3(0.0, 0.0, -1.2)
		p.want_vel = Steering.arrive(p.position, to, p.top_speed() * pace, 6.0)


func kicks() -> bool:
	return true


## The men a kick needs, with the play it is lined up in. `leg` is how much
## better or worse than his own the kicker's accuracy is.
func _men(g: DrillMatch, play: PlayData, leg: int) -> void:
	g.play = play
	g.called = play
	g.def_play = DefPlayData.new()
	for role: String in LINE:
		g.add_man(role, true, play.positions[role], "stance3")
	var foot := "RB" if play.unit == "fg" else "QB"
	if play.unit == "fg":
		g.qb = g.add_man("QB", true, play.positions["QB"], "hold")
	kicker = g.add_man(FC.KICKER, true, play.positions[foot], "idle")
	DrillMatch.rate(kicker, ["kick_acc"], leg)
	g.off_by_role[foot] = kicker
	if foot == "QB":
		g.qb = kicker
	g.me = kicker
	g.kicking = KickPlay.new(g)


func set_up(g: DrillMatch, dt: float) -> void:
	if g.kicking != null and g.begun:
		g.kicking.turn(g.input.kick_aim(g), dt)


func go(g: DrillMatch) -> void:
	var c: Player = g.off_by_role["C"]
	g.phase = FootballMatch.Phase.SNAP
	g.ball.home_to(g.qb, c.position + Vector3(0, 0.3, 0), 0.1 + FieldGeo.hdist(g.qb.position, c.position) * 0.06)
	g.kicking.begin()


func after(g: DrillMatch, _dt: float) -> void:
	if g.kicking.stage == KickPlay.Stage.AWAY:
		g.user = null            # the men running down under it see to themselves
	elif g.time > TIME and g.kicking.stage == KickPlay.Stage.HELD and not g.kicking.meter.running():
		g.finish(DrillRep.loss(0, "TOO SLOW", "Get it away. Start the meter as soon as you have the ball."))


func whistle(g: DrillMatch, how: String, spot: Vector3) -> DrillRep:
	var k := g.kicking
	if how != "kick":
		return DrillRep.loss(0, "NEVER KICKED", "They got to you first.")
	var end := k.ending
	k.stage = KickPlay.Stage.DONE
	if k.blocked_by != null:
		return DrillRep.loss(0, "BLOCKED", "It took too long. Be quicker with the meter.")
	return _judge(g, end, spot)


## What a kick that got away was worth.
func _judge(_g: DrillMatch, _end: String, _spot: Vector3) -> DrillRep:
	return DrillRep.loss(0, "", "")


## How the meter was hit, for a rep that went wrong.
static func fault(m: KickMeter) -> String:
	if m.verdict() == "PERFECT":
		return "You hit the middle of the bar."
	return "You stopped the marker %s." % ("too early" if m.err < 0.0 else "too late")
