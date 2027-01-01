class_name PlayGroups
extends RefCounted
## Plays sorted by the formation they are run from, for a call screen that
## asks for the formation first. Works the same for either side of the ball.
##
## A group is {"key", "label", "positions", "plays"}. The key says whose
## formation it is as well as what it is called, so a formation made in the
## designer and a built-in one of the same name are two groups:
##   b:<name>     a formation that comes with the game
##   own:<name>   one made in the designer
##   lost:<name>  plays whose formation is no longer there
## The name in a key is in lower case.

const BUILT := "b:"
const OWN := "own:"
const LOST := "lost:"
const YOURS := " (yours)"     # added to a designer formation that shares a built-in one's name


## The groups for `plays` (PlayData or DefPlayData), in the order they are
## offered: the built-in formations, then the player's own in the order they
## are saved, then plays that have lost theirs. A formation with no play is
## left out; the plays in a group keep the order they came in.
##
## `own_formations` is a list of {"name", "positions"}. `built_in` is the
## same, or a dictionary of name -> positions. `names` is what the player calls
## the built-in ones they have renamed: the game's name -> theirs.
static func build(plays: Array, own_formations: Array, built_in: Variant, names: Dictionary = {}) -> Array[Dictionary]:
	var by_key := {}
	var order: Array[String] = []
	var built := {}
	for f: Dictionary in _listed(built_in):
		var key := BUILT + String(f["name"]).to_lower()
		built[key] = true
		if not by_key.has(key):
			by_key[key] = _group(key, names.get(f["name"], f["name"]), f.get("positions", {}))
			order.append(key)
	var mine := {}
	var own_order: Array[String] = []
	for f: Variant in own_formations:
		if not f is Dictionary or not f.get("name") is String:
			continue
		var lower := String(f["name"]).to_lower()
		var key := OWN + lower
		if by_key.has(key):
			continue
		mine[key] = true
		var label := String(f.get("shown", ""))
		if label == "":
			label = String(f["name"]) + (YOURS if built.has(BUILT + lower) else "")
		by_key[key] = _group(key, label, f.get("positions", {}))
		own_order.append(key)
	var stray: Array[String] = []
	var lost: Array[String] = []
	for p: Variant in plays:
		var key := key_of(p, mine, built)
		if not by_key.has(key):
			by_key[key] = _group(key, p.formation, p.positions)
			if key.begins_with(BUILT):
				stray.append(key)
			else:
				lost.append(key)
		(by_key[key]["plays"] as Array).append(p)
	var out: Array[Dictionary] = []
	for key: String in order + stray + own_order + lost:
		if not (by_key[key]["plays"] as Array).is_empty():
			out.append(by_key[key])
	return out


## The group a play belongs to. `mine` and `built` hold the keys of the
## formations there are.
##
## A built-in play is always with the built-in formations. One made in the
## designer on a built-in formation (its `src`) stays with it while it is
## there. Any other goes to a formation of the player's own with that name,
## failing that to a built-in one, and failing both it is lost.
static func key_of(play: Variant, mine: Dictionary, built: Dictionary) -> String:
	var lower := String(play.formation).to_lower()
	if not play.own or (play.src == "built" and built.has(BUILT + lower)):
		return BUILT + lower
	if mine.has(OWN + lower):
		return OWN + lower
	if built.has(BUILT + lower):
		return BUILT + lower
	return LOST + lower


static func _group(key: String, label: String, positions: Dictionary) -> Dictionary:
	return {"key": key, "label": label, "positions": positions, "plays": []}


## The built-in formations as a list of {"name", "positions"}, however they
## were handed over.
static func _listed(built_in: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if built_in is Dictionary:
		for name: Variant in built_in:
			out.append({"name": String(name), "positions": built_in[name]})
	elif built_in is Array:
		for f: Variant in built_in:
			if f is Dictionary and f.get("name") is String:
				out.append(f)
	return out
