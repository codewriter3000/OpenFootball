class_name CatchResolver
extends RefCounted
## Decides what happens when a pass comes down: catch, incompletion or
## interception. A contest between the receiver's hands, how far he had to
## reach, and how tightly he is covered.

const REACH := 1.8
const CONTEST := 2.2


## Returns {"result": "catch" | "incomplete" | "interception", "by": Player or null,
## "reach": how far the receiver was from the ball, "chance": his catch probability}.
static func at_arrival(recv: Player, spot: Vector3, defenders: Array[Player], rng: RandomNumberGenerator) -> Dictionary:
	var out := {"result": "incomplete", "by": null, "reach": -1.0, "chance": 0.0}
	if absf(spot.x) > FC.HALF_WIDTH - 0.15 or spot.z < -(FC.GOAL_Z + FC.END_DEPTH) + 0.15:
		return out

	var rd := INF
	if recv != null and recv.act == Player.Act.FREE:
		rd = FieldGeo.hdist(recv.position, spot)

	var pen := 0.0
	var best_def: Player = null
	var best_c := 0.0
	for d: Player in defenders:
		if d.act != Player.Act.FREE or d.engaged_with != null:
			continue
		var dd := FieldGeo.hdist(d.position, spot)
		if dd >= CONTEST:
			continue
		var c := 1.0 - dd / CONTEST
		pen += c * (0.34 + (d.data.coverage - 70) * 0.006)
		if c > best_c:
			best_c = c
			best_def = d

	out["reach"] = rd
	if rd <= REACH:
		var p := clampf(0.52 + recv.data.catching * 0.0044 - pow(rd / REACH, 2.0) * 0.3 - pen, 0.03, 0.99)
		out["chance"] = p
		if rng.randf() < p:
			out["result"] = "catch"
			out["by"] = recv
			return out

	if best_def != null:
		var p_int := best_c * (0.20 + (best_def.data.coverage - 70) * 0.004)
		if rd > REACH:
			p_int = best_c * 0.5
		if rng.randf() < p_int:
			out["result"] = "interception"
			out["by"] = best_def
	return out


## A defender the ball passes close to on the way. Returns "", "deflect" or "interception".
static func in_flight(d: Player, rng: RandomNumberGenerator) -> String:
	var p_int := maxf(0.0, 0.12 + (d.data.coverage - 60) * 0.004)
	var r := rng.randf()
	if r < p_int:
		return "interception"
	if r < p_int + 0.42:
		return "deflect"
	return ""
