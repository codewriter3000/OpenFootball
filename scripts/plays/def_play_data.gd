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
##          or tight end who goes straight up through his zone)

const SWAP := {"DE1": "DE2", "DE2": "DE1", "DT1": "DT2", "DT2": "DT1"}

var name := ""
var formation := ""
var blurb := ""
var positions := {}   # role -> Vector2
var align := {}       # role -> {"over": offensive role, "depth": float, "shade": float}
var assign := {}      # role -> Dictionary


## The same call set to the other side, for an offense that has flipped its
## play: its strong side still faces the tight end. The down linemen stay where
## they are and trade jobs; everybody behind them trades sides.
func mirrored() -> DefPlayData:
	var p := DefPlayData.new()
	p.name = name
	p.formation = formation
	p.blurb = blurb
	p.align = align.duplicate(true)
	for role: String in positions:
		var v: Vector2 = positions[SWAP.get(role, role)]
		p.positions[role] = Vector2(-v.x, v.y)
	for role: String in assign:
		var a: Dictionary = (assign[SWAP.get(role, role)] as Dictionary).duplicate(true)
		if a.has("at"):
			a["at"] = Vector2(-(a["at"] as Vector2).x, (a["at"] as Vector2).y)
		if a.has("gap"):
			a["gap"] = -int(a["gap"])
		p.assign[role] = a
	return p


## Final alignment against a given offensive play.
func resolve(off: PlayData) -> Dictionary:
	var out := {}
	for role: String in positions:
		out[role] = positions[role]
	for role: String in align:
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
	# Whoever has a back split out wide in man coverage goes out with him.
	for role: String in assign:
		var m: Dictionary = assign[role]
		if m["type"] == "man" and not align.has(role) and off.positions.has(m["target"]):
			var tp: Vector2 = off.positions[m["target"]]
			if absf(tp.x) > Formations.ATTACHED_X:
				out[role] = Vector2(tp.x - signf(tp.x) * 0.5, 5.0)
	_spread(out)
	return out


## x of the widest player on one side, never closer than the edge of the box.
func _widest_x(off: PlayData, side: float) -> float:
	var widest := 7.0
	for role: String in Formations.ELIGIBLE:
		if off.positions.has(role):
			widest = maxf(widest, (off.positions[role] as Vector2).x * side)
	return widest * side


## Tight formations can put two defenders on the same spot: back one of them off.
static func _spread(spots: Dictionary) -> void:
	var placed: Array[Vector2] = []
	for role: String in spots:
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
