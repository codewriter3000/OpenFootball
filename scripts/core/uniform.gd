class_name Uniform
extends RefCounted
## The one uniform pattern every team wears, worked out from its two colours.
##
##   Helmet   primary shell, secondary stripe
##   Home     primary jersey, secondary numbers and sleeve stripes,
##            secondary pants with a primary stripe, primary socks
##   Away     white jersey, primary numbers and sleeve stripes,
##            primary pants with a secondary stripe, secondary socks
##
## A number that would be hard to read on its jersey falls back to white or
## near-black, whichever stands out more.

const HOME := 0
const AWAY := 1

const WHITE := Color(0.95, 0.95, 0.94)
const INK := Color(0.08, 0.08, 0.10)
const MIN_CONTRAST := 2.2        # numbers against the jersey
const ALIKE := 0.22              # a team's own two colours must be further apart than this
const CLASH := 0.06              # two teams' primaries closer than this are easy to mix up


## Fills in the kit colours of `team` from its primary and secondary.
static func dress(team: TeamData, kit: int = HOME) -> void:
	var a := team.primary
	var b := team.secondary
	team.kit = kit
	team.helmet = a
	team.accent = b
	if kit == AWAY:
		team.jersey = WHITE
		team.numbers = readable(a, WHITE)
		team.trim = a
		team.pants = a
		team.pants_stripe = b
		team.socks = b
	else:
		team.jersey = a
		team.numbers = readable(b, a)
		team.trim = b
		team.pants = b
		team.pants_stripe = a
		team.socks = a


## Dresses both teams for a game. The home team wears its colours; the
## visitors wear white unless that would look like the home jersey, in which
## case they wear their own colours too.
static func dress_game(home: TeamData, away: TeamData) -> void:
	dress(home, HOME)
	dress(away, AWAY)
	if distance(home.jersey, away.jersey) < 0.35 and distance(home.primary, away.primary) > distance(home.jersey, away.jersey):
		dress(away, HOME)


## `fg` if it can be read on `bg`, otherwise white or near-black.
static func readable(fg: Color, bg: Color, need: float = MIN_CONTRAST) -> Color:
	if contrast(fg, bg) >= need:
		return fg
	return WHITE if contrast(WHITE, bg) >= contrast(INK, bg) else INK


static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## The WCAG contrast ratio, 1 (none) to 21 (black on white).
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## How far apart two colours look, 0 to about 1.
static func distance(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt((2.0 * dr * dr + 4.0 * dg * dg + 3.0 * db * db) / 9.0)


static func alike(a: Color, b: Color, limit: float = ALIKE) -> bool:
	return distance(a, b) < limit


## What is wrong with a pair of team colours, in plain words; empty if fine.
static func problems(primary: Color, secondary: Color) -> Array[String]:
	var out: Array[String] = []
	if alike(primary, secondary):
		out.append("The primary and secondary colours are too alike.")
	return out
