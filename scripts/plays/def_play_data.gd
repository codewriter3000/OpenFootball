class_name DefPlayData
extends RefCounted
## A defensive call. Positions use the offense's play space: x = yards right
## of the ball as the offense sees it, y = yards upfield of the line (so
## defenders have positive y).
##
## Assignment dictionaries, by "type":
##   rush   gap: int (optional; see RushFront, otherwise worked out from where
##          he lines up), move: DefenderBrain.Rush (optional)
##   man    target: offensive role
##   zone   at: Vector2 landmark, deep: bool, radius: float,
##          max_depth: float (optional; a deep zone that stops this far downfield),
##          carry: bool (optional; a vertical hook: he runs with a slot receiver
##          or tight end who goes straight up through his zone),
##          match: String (optional; a match zone: the MatchReads rule he takes
##          a receiver by. The side he counts receivers on is the landmark's)
##
## A man the call sends on a stunt or a blitz package (see StuntPackage) keeps
## his rush or man assignment and carries the details in "stunt"; a rusher the
## package drops into a zone has "dropper": true.

const SWAP := {"DE1": "DE2", "DE2": "DE1", "DT1": "DT2", "DT2": "DT1"}
const PLACE_SPOT := "spot"      # he lines up where the play has him, whatever the offense does
const PLACE_MAN := "man"        # he lines up across from the man he covers
static var OVER_MIN_DEPTH := 1.8  # a man lined up over his man is never nearer the line than this,
static var OVER_MAX_DEPTH := 9.0  # or further off it than this,
static var OVER_SHADE := 0.5    # and stands this far inside him

var id := ""          # what the call is known by, whatever it is called: the same from one game to the next
var name := ""
var formation := ""
var blurb := ""
var src := "built"    # whose formation the label means: "built" (one that comes with the game), "own" or "lost"
var own := false      # made in the play designer
var shown := ""       # the name to show when it is not the plain one; "" = `name`
var positions := {}   # role -> Vector2
var align := {}       # role -> {"over": offensive role, "depth": float, "shade": float}
var assign := {}      # role -> Dictionary
var box: Array[String] = []   # who plays up at the line; empty = DefFormations.default_box(positions)
var tech := {}        # role -> the technique he lines up in: "R3", "L2i", "5", "R30"; a man not in it is called by where he stands
var fits := {}        # role -> {"kind", "gap", "take"}: a run fit chosen for him; a man not in it gets the usual one
var place := {}       # role -> PLACE_SPOT or PLACE_MAN; a man not in it lines up by the rules in resolve()
var stunt := {}       # the package laid over the call (see StuntPackage), or empty
var base_assign := {} # everybody's job before a built-in package was laid over the call, or empty
var unit := ""        # the men who come on for a kick (SpecialTeams.UNITS); "" = the defense
var group := ""       # the linemen, linebackers and backs it is run with (see DefPersonnel); "" = the usual men
var to_strength := false      # the front is set to the offense's strong side, not to the way its play was drawn


## An independent copy, so a call can be changed for one snap.
func copy() -> DefPlayData:
	var p := DefPlayData.new()
	p.id = id
	p.name = name
	p.formation = formation
	p.blurb = blurb
	p.src = src
	p.own = own
	p.shown = shown
	p.positions = positions.duplicate(true)
	p.align = align.duplicate(true)
	p.assign = assign.duplicate(true)
	p.box = box.duplicate()
	p.tech = tech.duplicate(true)
	p.fits = fits.duplicate(true)
	p.place = place.duplicate(true)
	p.stunt = stunt.duplicate(true)
	p.base_assign = base_assign.duplicate(true)
	p.to_strength = to_strength
	p.unit = unit
	p.group = group
	return p


## The same call set to the other side, for an offense that has flipped its
## play: its strong side still faces the tight end. The down linemen stay where
## they are and trade jobs, and everything else that is theirs goes with the
## job; everybody behind them trades sides.
func mirrored() -> DefPlayData:
	var p := copy()
	var swap := swaps()
	for role: String in positions:
		var v: Vector2 = positions[swap.get(role, role)]
		p.positions[role] = Vector2(-v.x, v.y)
	for role: String in assign:
		p.assign[role] = mirror_job(assign[swap.get(role, role)], swap)
	p.align = _traded(align, swap)
	p.place = _traded(place, swap)
	p.tech = _traded(tech, swap)
	for role: String in p.tech:
		p.tech[role] = mirror_tech(p.tech[role])
	p.fits = _traded(fits, swap)
	for role: String in p.fits:
		p.fits[role] = mirror_fit(p.fits[role])
	p.box.clear()
	for role: String in box:
		p.box.append(swap.get(role, role))
	p.stunt = StuntPackage.flipped(stunt, swap)
	return p


## Which linemen trade jobs. A pair that is not two of a kind in this grouping
## does not: a linebacker who stands in for an end crosses the field himself.
func swaps() -> Dictionary:
	var out := {}
	var men := DefPersonnel.of(self)
	for role: String in SWAP:
		if DefPersonnel.kind(men, role) == DefPersonnel.kind(men, SWAP[role]):
			out[role] = SWAP[role]
	return out


## What is kept for each man, with the down linemen's entries traded.
func _traded(by_role: Dictionary, swap: Dictionary) -> Dictionary:
	var out := {}
	for role: String in by_role:
		var v: Variant = by_role[role]
		out[swap.get(role, role)] = v.duplicate(true) if v is Dictionary else v
	return out


## One defender's assignment, set to the other side. `swap` says which
## linemen trade jobs.
static func mirror_job(a: Dictionary, swap: Dictionary = SWAP) -> Dictionary:
	var out := a.duplicate(true)
	if out.has("at"):
		out["at"] = Vector2(-(out["at"] as Vector2).x, (out["at"] as Vector2).y)
	if out.has("gap"):
		out["gap"] = -int(out["gap"])
	if out.get("stunt") is Dictionary:
		var s: Dictionary = out["stunt"]
		if s.has("gap"):
			s["gap"] = -int(s["gap"])
		if s.has("behind"):
			s["behind"] = swap.get(s["behind"], s["behind"])
		if s.has("to"):
			s["to"] = DefAssign.other_side(s["to"])
	return out


## A technique on the other side of the ball: "L3" for "R3". One that names
## no side means the side he stands on, and still does.
static func mirror_tech(t: String) -> String:
	if t.begins_with("L"):
		return "R" + t.substr(1)
	if t.begins_with("R"):
		return "L" + t.substr(1)
	return t


## A run fit on the other side of the ball: the same job in the gap across
## from it (see RunFits, which owns what a fit is).
static func mirror_fit(f: Dictionary) -> Dictionary:
	return RunFits.mirror_fit(f)


## How a man lines up across from the receiver he covers: the entry `align`
## keeps for him. He stays at the depth he was drawn at, within reason.
static func over_man(target: String, spot: Vector2) -> Dictionary:
	return {"over": target, "depth": clampf(spot.y, OVER_MIN_DEPTH, OVER_MAX_DEPTH), "shade": OVER_SHADE}


## Final alignment against a given offensive play. Anything about it that the
## player should be told is added to `notes`.
##
## A man with a technique lines up in it (see RushFront.spot): where that is
## depends only on which side the offense has a tight end. He, and a man the
## play pins to his spot, is not moved by anything else the offense does; when
## somebody else would stand on the same spot it is the other who backs off.
func resolve(off: PlayData, notes: Array[String] = []) -> Dictionary:
	var out := {}
	for role: String in positions:
		out[role] = positions[role]
	for role: String in align:
		if _stays(role):
			continue
		var a: Dictionary = align[role]
		var over: String = a["over"]
		if not off.positions.has(over):
			continue
		var op: Vector2 = off.positions[over]
		if assign.get(role, {}).get("type", "") == "zone":
			# A zone corner stays on his side of the field, over whoever is
			# widest there.
			op.x = _widest_x(off, signf((positions[role] as Vector2).x))
		out[role] = Vector2(op.x - signf(op.x) * float(a.get("shade", 0.0)), float(a["depth"]))
	for role: String in assign:
		var m: Dictionary = assign[role]
		if m["type"] == "man" and not align.has(role) and off.positions.has(m["target"]):
			if _stays(role):
				continue
			var tp: Vector2 = off.positions[m["target"]]
			if place.get(role, "") == PLACE_MAN:
				# The play wants him across from his man wherever that man is.
				var a := over_man(m["target"], positions[role])
				out[role] = Vector2(tp.x - signf(tp.x) * float(a["shade"]), float(a["depth"]))
			elif absf(tp.x) > Formations.ATTACHED_X:
				# Whoever has a back split out wide in man coverage goes out with him.
				out[role] = Vector2(tp.x - signf(tp.x) * 0.5, 5.0)
	_seat_techniques(out, off, notes)
	var pinned: Array[String] = []
	for role: String in out:
		if _stays(role):
			pinned.append(role)
	_spread(out, pinned)
	return out


## True for a man nothing moves before the snap: he has a technique to line up
## in, or the play pins him to his spot.
func _stays(role: String) -> bool:
	return String(tech.get(role, "")) != "" or place.get(role, "") == PLACE_SPOT


## The men with a technique of their own are seated in it, in the order of
## FC.DEF_ROLES, and anything the player should hear about it goes in `notes`:
## a technique that needs a tight end who is not there, or two men sent to one
## spot, when it leaves a man somewhere other than where the play drew him.
## Whoever is seated first keeps the spot; so does a man the play pins.
func _seat_techniques(spots: Dictionary, off: PlayData, notes: Array[String]) -> void:
	if tech.is_empty():
		return
	var taken := {}
	for role: String in FC.DEF_ROLES:
		if spots.has(role) and place.get(role, "") == PLACE_SPOT and String(tech.get(role, "")) == "":
			taken[role] = spots[role]
	for role: String in FC.DEF_ROLES:
		var t := String(tech.get(role, ""))
		if t == "" or not spots.has(role):
			continue
		if not RushFront.is_technique(t):
			taken[role] = spots[role]
			continue
		var at: Vector2 = spots[role]
		var seat := RushFront.spot(t, RushFront.side_of(t, at), at, off.positions, role, taken)
		spots[role] = seat["at"]
		taken[role] = seat["at"]
		# Nothing is said about a man who ends up where the play drew him:
		# that is where the player expects him to be.
		if seat["note"] != "" and not (seat["at"] as Vector2).is_equal_approx(at):
			notes.append(seat["note"])


## The offense's strong side: 1 for its right, -1 for its left, 0 when neither
## is. It is the side with a tight end on the line; with one on both sides or
## on neither, the side with more receivers outside the tackles. The run fits
## go by the same side (see RunFits.strength).
static func strength(off_positions: Dictionary) -> int:
	return RunFits.strength(off_positions)


## Whether the call is set to the other side against this play. One whose
## front goes to the strong side (`to_strength`) turns when that is the
## offense's left; with no strong side to go by, and for every other call, it
## turns when the offense has flipped its play.
func turns_for(off: PlayData) -> bool:
	if to_strength:
		var strong := strength(off.positions)
		if strong != 0:
			return strong < 0
	return off.flipped


## The call as it lines up against this play: set to the other side if it is
## to be (see `turns_for`), otherwise itself.
func set_for(off: PlayData) -> DefPlayData:
	return mirrored() if turns_for(off) else self


## x of the widest player on one side, never closer than the edge of the box.
func _widest_x(off: PlayData, side: float) -> float:
	var widest := 7.0
	for role: String in Formations.ELIGIBLE:
		if off.positions.has(role):
			widest = maxf(widest, (off.positions[role] as Vector2).x * side)
	return widest * side


## Tight formations can put two defenders on the same spot: back one of them
## off. The `pinned` men are stood first and never moved.
static func _spread(spots: Dictionary, pinned: Array[String] = []) -> void:
	var placed: Array[Vector2] = []
	for role: String in spots:
		if role in pinned:
			placed.append(spots[role])
	for role: String in spots:
		if role in pinned:
			continue
		var v: Vector2 = spots[role]
		var clear := false
		while not clear:
			clear = true
			for other: Vector2 in placed:
				if v.distance_to(other) < Formations.MIN_GAP:
					v.y = other.y + Formations.MIN_GAP + 0.1
					clear = false
		placed.append(v)
		spots[role] = v


func validate() -> Array[String]:
	var errs: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if not positions.has(role):
			errs.append("%s: missing position for %s" % [name, role])
		if not assign.has(role):
			errs.append("%s: missing assignment for %s" % [name, role])
	for role: String in positions:
		var p: Vector2 = positions[role]
		if p.y < 0.5:
			errs.append("%s: %s is lined up offside" % [name, role])
	return errs
