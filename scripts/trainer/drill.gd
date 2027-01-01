class_name Drill
extends RefCounted
## One drill of the skills trainer: who is on the field, where they start, and
## what counts as winning. Everything that happens once the ball is live is
## left to the match (see DrillMatch), so nothing here moves, blocks, tackles
## or catches.
##
## Nothing here draws anything either. `props` and `view` only say what should
## be shown and from where.

const LEVELS := ["Rookie", "Starter", "All-Pro"]

var id := ""
var title := ""
var about := ""
## The sides a person can take, each {"id", "name", "defense": bool, "goal",
## "controls": [[what, a Glyphs control], ...]}.
var variants: Array[Dictionary] = []
var variant := 0
var level := 0
var reps := 8
## Numbers the person can set for himself: [{"name", "from", "to", "at"}],
## where `at` is what it is set to now.
var sizes: Array[Dictionary] = []


func side() -> Dictionary:
	return variants[variant]


## The levels it can be played at, the easiest first. The numbers are what the
## bests are saved under, so a level that is added takes a new one, wherever it
## comes in the order.
func levels() -> Array[int]:
	return [0, 1, 2]


func level_name(of: int = level) -> String:
	return LEVELS[of]


## `wanted` if it can be played at that level, and otherwise the nearest number.
func fit_level(wanted: int) -> int:
	return wanted if wanted in levels() else clampi(wanted, 0, LEVELS.size() - 1)


## The level after this one, or -1 at the hardest.
func harder() -> int:
	var all := levels()
	var i := all.find(level) + 1
	return all[i] if i < all.size() else -1


## True when the person is on defense.
func on_defense() -> bool:
	return side()["defense"]


## True when the computer starts the rep on its own count, so that the person
## has to react to it. Otherwise he starts it himself, as if snapping the ball.
func on_count() -> bool:
	return on_defense()


## True when somebody runs a route, so that it can be looked at before the snap.
func has_routes() -> bool:
	return false


## True where the throw is what is being practised: the receivers see to the
## catch by themselves, and there is nothing to press for it.
func auto_catch() -> bool:
	return false


## True where a receiver stays on his feet for the ball: a diving catch would
## end the rep with nobody having had to tackle him.
func stays_up() -> bool:
	return false


## True where the person has a block to get off, and is shown the button for it.
func sheds() -> bool:
	return false


## True where there is a ball in the air to go up for, and he has to be shown when.
func jumps() -> bool:
	return false


## True where the passer chooses to put it high or low as well.
func places() -> bool:
	return false


## False where the quarterback has to stay in the pocket: nothing but his small
## steps and his sidestep moves him.
func scrambles() -> bool:
	return true


## True where the ball is kicked, and there is a meter to show.
func kicks() -> bool:
	return false


## False while the quarterback has to hold on to the ball.
func may_throw(_g: DrillMatch) -> bool:
	return true


## Who runs the offense when the person does not. Null = nobody.
func cpu_offense() -> InputProvider:
	return null


## The value for the level being played.
func by_level(values: Array) -> Variant:
	return values[clampi(level, 0, values.size() - 1)]


## What the sizes are set to, and setting them.
func size_values() -> Array[int]:
	var out: Array[int] = []
	for s: Dictionary in sizes:
		out.append(int(s["at"]))
	return out


func set_sizes(to: Array) -> void:
	for i in mini(to.size(), sizes.size()):
		sizes[i]["at"] = clampi(int(to[i]), sizes[i]["from"], sizes[i]["to"])


## What a set is known by among the personal bests. Every size has its own;
## the smallest goes without saying.
func key() -> String:
	var k := "%s/%s/%d" % [id, side()["id"], level]
	if sizes.any(func(s: Dictionary) -> bool: return s["at"] != s["from"]):
		k += "/" + "v".join(size_values().map(func(n: int) -> String: return str(n)))
	return k


## Where the next rep is run from: how far from his own goal line the ball is,
## and how many yards to the right of the middle of the field.
func place_ball(_g: DrillMatch) -> Vector2:
	return Vector2(DrillMatch.SPOT, 0.0)


## Every tick before the rep is started.
func set_up(_g: DrillMatch, _dt: float) -> void:
	pass


## Puts the men and the ball where the rep starts.
func line_up(_g: DrillMatch) -> void:
	pass


## The rep is on: who has the ball, and what is he doing with it?
func go(_g: DrillMatch) -> void:
	pass


## Once a tick, before the match takes its step.
func before(_g: DrillMatch, _dt: float) -> void:
	pass


## In the middle of the step, when the blocks have been worked out but nobody
## has moved yet.
func blocks(_g: DrillMatch, _dt: float) -> void:
	pass


## Once a tick after the match's step. Ends the rep with `g.finish` if it is over.
func after(_g: DrillMatch, _dt: float) -> void:
	pass


## The match has blown the whistle: `how` is what FootballMatch._end_play was told.
func whistle(_g: DrillMatch, how: String, _spot: Vector3) -> DrillRep:
	return DrillRep.loss(0, how.to_upper(), "")


## What the end of a set shows besides the score, as [label, stat, format].
func averages() -> Array:
	return []


## A few words shown while the rep is on ("DEEP"), or "".
func call_out(_g: DrillMatch) -> String:
	return ""


## True while something is still going on that a press must not skip: he may
## be tapping that button for something else.
func busy(_g: DrillMatch) -> bool:
	return false


## Every step while the result is up.
func rest(_g: DrillMatch, _dt: float) -> void:
	pass


## Things standing on the field: [{"kind": "bag" | "dummy" | "line" | "cue", "at": Vector3}],
## with "turn": Basis for one that is not standing straight.
func props(_g: DrillMatch) -> Array[Dictionary]:
	return []


## Where the camera looks from: {"focus", "back", "height", "ahead"} (see
## GameCamera), and "turn": radians to the right of upfield, for one that does
## not look straight up the field.
func view(g: DrillMatch) -> Dictionary:
	return {"focus": Vector3(g.ball_x, 0.0, g.los_z), "back": 18.0, "height": 9.0, "ahead": -6.0}
