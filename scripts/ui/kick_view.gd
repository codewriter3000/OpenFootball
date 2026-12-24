class_name KickView
extends Control
## The kicking meter: a power bar up the side and an accuracy bar along the
## bottom, drawn from the KickMeter of the kick that is being lined up. A fake
## shows just what the real kick would.

const WIDE := 320.0
const TALL := 170.0
const BAR := 20.0
const GREEN := Color(0.30, 0.85, 0.42)
const PALE := Color(0.95, 0.80, 0.30)
const RED := Color(0.95, 0.30, 0.26)
const SIDE := 44.0               # how far in from the right: the kicker is in the middle
const BACK := Color(0.03, 0.05, 0.09, 0.82)

var game: FootballMatch
var above := 74.0                # how far off the bottom of the screen it sits


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


## Whether there is a meter to show. In a one-player game the computer's is
## not: there would be nothing to do about it.
static func showing(g: FootballMatch) -> bool:
	if g == null or g.kicking == null or g.state not in [FootballMatch.State.PRE_SNAP, FootballMatch.State.LIVE]:
		return false
	if g is DrillMatch and not (g as DrillMatch).begun:
		return false             # how to play it is still up
	if not g.is_human(g.input) and not g.people().is_empty():
		return false
	return g.kicking.shows_meter()


## The words over the meter: what the next press does, or how it was hit.
static func prompt(k: KickPlay) -> String:
	match k.meter.stage:
		KickMeter.Stage.POWER:
			return "POWER"
		KickMeter.Stage.ACCURACY:
			return "ACCURACY"
		KickMeter.Stage.DONE:
			return k.meter.verdict()
	return "AIM"


func _text(at: Vector2, what: String, fs: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.85))
	draw_string(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw() -> void:
	if not showing(game):
		return
	var k := game.kicking
	var m := k.meter
	var o := Vector2(size.x - WIDE - SIDE, size.y - above - TALL)
	draw_rect(Rect2(o - Vector2(14, 12), Vector2(WIDE + 28, TALL + 24)), BACK)

	# Power, from the bottom up. The top of it is red: too much of a good thing.
	var up := Rect2(o, Vector2(BAR, TALL))
	draw_rect(up, Color(1, 1, 1, 0.12))
	var red := TALL * (1.0 - KickMeter.RED)
	draw_rect(Rect2(up.position, Vector2(BAR, red)), Color(RED, 0.55))
	var full := m.at if m.stage == KickMeter.Stage.POWER else m.power
	draw_rect(Rect2(up.position + Vector2(0, TALL * (1.0 - full)), Vector2(BAR, TALL * full)), RED if full > KickMeter.RED else GREEN)
	var need := k.power_needed()
	if need > 0.0:
		var y := up.position.y + TALL * (1.0 - clampf(need, 0.0, 1.0))
		draw_line(Vector2(up.position.x - 7, y), Vector2(up.end.x + 7, y), Color.WHITE, 3.0)
		if need > 1.0:
			_text(Vector2(up.end.x + 26, up.position.y + 14), "Out of range", 15, RED)
	draw_rect(up, Color(1, 1, 1, 0.5), false, 1.5)

	# Accuracy, from one end to the other.
	var along := Rect2(o + Vector2(BAR + 26.0, TALL - 34.0), Vector2(WIDE - BAR - 26.0, 24.0))
	var mid := along.get_center().x
	var half := along.size.x * 0.5
	draw_rect(along, Color(1, 1, 1, 0.12))
	var band := func(b: float, c: Color) -> void:
		draw_rect(Rect2(mid - half * minf(b, 1.0), along.position.y, along.size.x * minf(b, 1.0), along.size.y), c)
	band.call(m.good(), Color(PALE, 0.5))
	band.call(m.perfect, GREEN)
	draw_rect(along, Color(1, 1, 1, 0.5), false, 1.5)
	if m.stage in [KickMeter.Stage.ACCURACY, KickMeter.Stage.DONE]:
		var x := mid + half * (m.at if m.stage == KickMeter.Stage.ACCURACY else m.err)
		draw_line(Vector2(x, along.position.y - 7), Vector2(x, along.end.y + 7), Color.WHITE, 4.0)

	var col := Color.WHITE
	if m.stage == KickMeter.Stage.DONE:
		col = GREEN if m.verdict() == "PERFECT" else (PALE if m.verdict() == "GOOD" else RED)
	_text(Vector2(along.position.x, o.y + 62.0), prompt(k), 28, col)
	_text(Vector2(along.position.x, o.y + 90.0), _line(k), 15, Color(1, 1, 1, 0.8))


## What is being kicked, in one line.
func _line(k: KickPlay) -> String:
	if k.at_goal():
		return "%d yards: past the white line" % int(floor(KickResolver.kick_length(game.drive.ball_on, game.play.free) + 0.5))
	var off := rad_to_deg(k.yaw())
	return "straight" if absf(off) < 1.0 else "%d degrees %s" % [int(round(absf(off))), "right" if off > 0.0 else "left"]
