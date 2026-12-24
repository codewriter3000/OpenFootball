class_name OffensePlaybook
extends RefCounted
## The offensive plays available in the slice.
## Receiver buttons: 0 = X/J, 1 = A/K, 2 = B/L, 3 = Y/I, 4 = RB/O.

## Dropback passes that began as designer plays and are now in everybody's
## playbook, the CPU's included: name -> the route each man runs, all from the
## Shotgun. This is a fixed list. What a person saves in the designer stays in
## their own playbook and is never added here.
const REPERTOIRE := {
	"Shallow Cross": {"X": "go", "H": "in_10", "Z": "fat_post", "Y": "drag", "RB": "bump"},
	"Drive": {"X": "comeback", "H": "go", "Z": "drag", "Y": "in_10", "RB": "swing_right"},
	"Post Wheel": {"X": "fat_post", "H": "wheel", "Z": "in_10", "Y": "wheel", "RB": "bump"},
	"Strum": {"X": "comeback", "H": "go", "Z": "comeback", "Y": "go", "RB": "bump"},
	"Texas": {"X": "go", "H": "fat_post", "Z": "curl", "Y": "corner", "RB": "angle"},
	"Smash": {"X": "hitch", "H": "corner", "Z": "hitch", "Y": "corner", "RB": "pass_block"},
	"Spot": {"X": "fat_post", "H": "in_10", "Z": "hitch", "Y": "corner", "RB": "flat_right"},
	"Y Cross": {"X": "go", "H": "out_5", "Z": "curl", "Y": "crosser", "RB": "bump"},
	"Ohio": {"X": "go", "H": "out_5", "Z": "fat_post", "Y": "hitch", "RB": "flat_right"},
}
## What each of them is known by, whatever it comes to be called.
const REPERTOIRE_IDS := {
	"Shallow Cross": "shotgun.shallow_cross", "Drive": "shotgun.drive", "Post Wheel": "shotgun.post_wheel",
	"Strum": "shotgun.strum", "Texas": "shotgun.texas", "Smash": "shotgun.smash", "Spot": "shotgun.spot",
	"Y Cross": "shotgun.y_cross", "Ohio": "shotgun.ohio",
}


static func all() -> Array[PlayData]:
	var out := core()
	out.append_array(repertoire())
	out.append_array(RunPlays.options())
	return out


## The plays the game started with.
static func core() -> Array[PlayData]:
	var out: Array[PlayData] = [
		inside_zone(), outside_toss(), slants(),
		curl_flat(), four_verticals(), pa_post(),
	]
	return out


static func repertoire() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for name: String in REPERTOIRE:
		var p := custom_pass(name, "Shotgun", Formations.shotgun(), REPERTOIRE[name])
		p.id = REPERTOIRE_IDS[name]
		out.append(p)
	return out


## Everything a person may call. The CPU sticks to `all()` in a full game.
static func for_people() -> Array[PlayData]:
	var out := all()
	out.append_array([pa_naked(), pa_boot()])
	return out


## Everything a person may call along with the plays they saved themselves. A
## saved play that is the very one a built-in play is (the same name in the
## same built-in formation) stands in for it, so whoever designed it sees
## their own version, once. The same name in another formation is another
## play, and both are offered.
static func with_saved(saved: Array[PlayData]) -> Array[PlayData]:
	return merged(for_people(), saved)


## `built` with `saved` after it, less any built-in play a saved one stands in for.
static func merged(built: Array[PlayData], saved: Array[PlayData]) -> Array[PlayData]:
	var theirs := {}
	for p: PlayData in saved:
		theirs[CustomPlaybook.key(p.src, p.formation, p.name)] = true
	var out: Array[PlayData] = []
	for p: PlayData in built:
		if not theirs.has(CustomPlaybook.key("built", p.formation, p.name)):
			out.append(p)
	out.append_array(saved)
	return out


static func _base(name: String, formation: String, kind: String, blurb: String) -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = formation
	p.kind = kind
	p.blurb = blurb
	p.positions = Formations.singleback() if formation == "Singleback" else Formations.shotgun()
	p.qb_drop = -7.3 if formation == "Singleback" else -6.8
	var block := "run_block" if kind == "run" else "pass_block"
	for role: String in FC.OL_ROLES:
		p.assign[role] = {"type": block}
	return p


static func inside_zone() -> PlayData:
	var p := _base("Inside Zone", "Singleback", "run", "Downhill run behind the right guard.")
	p.id = "singleback.inside_zone"
	var mesh := Vector2(0.5, -3.8)
	p.aim_x = 1.4
	p.assign["QB"] = {"type": "qb_handoff", "mesh": mesh}
	p.assign["RB"] = {"type": "run", "path": [Vector2(0.5, -3.6), Vector2(1.4, 0.5), Vector2(1.6, 10.0)]}
	p.assign["Y"] = {"type": "run_block"}
	for role: String in ["X", "H", "Z"]:
		p.assign[role] = {"type": "stalk"}
	return p


static func outside_toss() -> PlayData:
	var p := _base("Outside Toss", "Singleback", "run", "Quick pitch to the right edge.")
	p.id = "singleback.outside_toss"
	p.aim_x = 11.0
	p.assign["QB"] = {"type": "qb_toss", "to": Vector2(1.2, -2.8)}
	p.assign["RB"] = {"type": "run", "path": [Vector2(5.0, -6.2), Vector2(10.0, -3.5), Vector2(12.5, 4.0)]}
	p.assign["Y"] = {"type": "run_block"}
	for role: String in ["X", "H", "Z"]:
		p.assign[role] = {"type": "stalk"}
	return p


static func slants() -> PlayData:
	var p := _base("Slants", "Shotgun", "pass", "Quick inside breaks. Beats the blitz.")
	p.id = "shotgun.slants"
	var f := p.positions
	p.assign["QB"] = {"type": "qb_pass"}
	p.assign["X"] = Routes.assign(f["X"], Routes.slant(), false, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.out(4.0), false, 1)
	p.assign["Z"] = Routes.assign(f["Z"], Routes.slant(), false, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.slant(), false, 3)
	p.assign["RB"] = {"type": "pass_block"}
	return p


static func curl_flat() -> PlayData:
	var p := _base("Curl Flat", "Singleback", "pass", "Curls outside, flats underneath. Reads the flat defender.")
	p.id = "singleback.curl_flat"
	var f := p.positions
	p.assign["QB"] = {"type": "qb_pass"}
	p.assign["X"] = Routes.assign(f["X"], Routes.curl(11.0), true, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.flat(), false, 1)
	p.assign["Z"] = Routes.assign(f["Z"], Routes.curl(11.0), true, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.flat(), false, 3)
	p.assign["RB"] = Routes.absolute([Vector2(1.6, -2.5), Vector2(0.5, 4.0)], true, 4)
	return p


static func four_verticals() -> PlayData:
	var p := _base("Four Verticals", "Shotgun", "pass", "Four deep. Stretches zone coverage.")
	p.id = "shotgun.four_verticals"
	var f := p.positions
	p.assign["QB"] = {"type": "qb_pass"}
	p.assign["X"] = RouteLibrary.build("go", "X", f, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.seam(), false, 1)
	p.assign["Z"] = RouteLibrary.build("go", "Z", f, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.seam(), false, 3)
	p.assign["RB"] = Routes.absolute([Vector2(4.0, -3.5), Vector2(6.5, 2.5)], true, 4)
	return p


static func pa_post() -> PlayData:
	var p := _base("PA Post", "Singleback", "pass", "Fake the run, throw the deep post.")
	p.id = "singleback.pa_post"
	var f := p.positions
	var mesh := Vector2(0.5, -3.8)
	p.play_action = true
	p.qb_drop = -7.6
	p.assign["QB"] = {"type": "qb_pa", "mesh": mesh, "fake": 1.0}
	p.assign["X"] = Routes.assign(f["X"], Routes.post(), false, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.seam(), false, 1)
	p.assign["Z"] = Routes.assign(f["Z"], Routes.dig(13.0), false, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.drag(), false, 3)
	p.assign["RB"] = Routes.absolute([Vector2(0.5, -3.6), Vector2(2.4, -1.3), Vector2(9.0, 2.0)], false, 4)
	return p


## Fake the run one way, roll the other with nobody in front. Quick throws at
## three depths on the side he rolls to.
static func pa_naked() -> PlayData:
	var p := _base("PA Naked", "Singleback", "pass", "Fake right, roll left alone. Throw on the move.")
	p.id = "singleback.pa_naked"
	var f := p.positions
	p.play_action = true
	p.protection = "naked"
	p.qb_drop = -7.0
	p.assign["QB"] = {"type": "qb_pa", "mesh": Vector2(0.5, -3.8), "fake": 1.0}
	p.assign["X"] = Routes.assign(f["X"], Routes.curl(13.0), true, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.flat(), false, 1)
	p.assign["Z"] = Routes.assign(f["Z"], Routes.post(), false, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.crosser(), false, 3)
	p.assign["RB"] = Routes.absolute([Vector2(0.5, -3.6), Vector2(2.4, -1.3), Vector2(9.0, 2.0)], false, 4)
	return p


## The same fake with a guard pulling out in front of him, and time to throw deep.
static func pa_boot() -> PlayData:
	var p := _base("PA Boot", "Singleback", "pass", "Fake right, roll left behind a pulling guard.")
	p.id = "singleback.pa_boot"
	var f := p.positions
	p.play_action = true
	p.protection = "boot"
	p.qb_drop = -7.0
	p.assign["QB"] = {"type": "qb_pa", "mesh": Vector2(0.5, -3.8), "fake": 1.0}
	p.assign["X"] = Routes.assign(f["X"], Routes.corner(), false, 0)
	p.assign["H"] = Routes.assign(f["H"], Routes.out(6.0), false, 1)
	p.assign["Z"] = Routes.assign(f["Z"], Routes.post(), false, 2)
	p.assign["Y"] = Routes.assign(f["Y"], Routes.crosser(), false, 3)
	p.assign["RB"] = Routes.absolute([Vector2(0.5, -3.6), Vector2(2.4, -1.3), Vector2(9.0, 2.0)], false, 4)
	return p


## Kicking plays. They are offered only when they make sense (fourth down, or
## the try after a touchdown), so they are kept out of `all()`.
static func special_teams() -> Dictionary:
	return {"punt": punt(), "field_goal": field_goal(), "pat": extra_point(), "spike": spike()}


static func _kick(name: String, kind: String, blurb: String, kicker_y: float) -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = "Special teams"
	p.kind = kind
	p.blurb = blurb
	p.positions = Formations._line()
	p.positions["QB"] = Vector2(0.0, kicker_y)       # the kicker takes the snap
	for role: String in FC.OFF_ROLES:
		p.assign[role] = {"type": "pass_block"}
	p.assign["QB"] = {"type": "kick"}
	return p


## Snap it and throw it into the ground: a down given up to stop the clock.
static func spike() -> PlayData:
	var p := PlayData.new()
	p.id = "special.spike"
	p.name = "Spike"
	p.formation = "Special teams"
	p.kind = "spike"
	p.blurb = "Throw it into the ground and stop the clock."
	p.positions = Formations.singleback()
	for role: String in FC.OFF_ROLES:
		p.assign[role] = {"type": "pass_block"}
	p.assign["QB"] = {"type": "qb_pass"}
	return p


static func punt() -> PlayData:
	var p := _kick("Punt", "punt", "Kick it away and make them go the long way.", -13.0)
	p.id = "special.punt"
	p.positions["Y"] = Vector2(4.3, Formations.LINE_Y)
	p.positions["X"] = Vector2(-18.0, Formations.LINE_Y)
	p.positions["Z"] = Vector2(18.0, Formations.OFF_Y)
	p.positions["H"] = Vector2(-4.4, Formations.OFF_Y)
	p.positions["RB"] = Vector2(1.6, -6.0)
	# The two outside men run down under the kick.
	for role: String in ["X", "Z"]:
		p.assign[role] = Routes.assign(p.positions[role], Routes.go(), false, -1)
	return p


static func field_goal() -> PlayData:
	var p := _kick("Field Goal", "field_goal", "Three points if it is good.", -7.5)
	p.id = "special.field_goal"
	_kick_wall(p)
	return p


static func extra_point() -> PlayData:
	var p := _kick("Extra Point", "pat", "Kick for one point.", -7.5)
	p.id = "special.extra_point"
	_kick_wall(p)
	return p


static func _kick_wall(p: PlayData) -> void:
	p.positions["Y"] = Vector2(4.2, Formations.LINE_Y)
	p.positions["X"] = Vector2(-4.2, Formations.LINE_Y)
	p.positions["Z"] = Vector2(5.5, Formations.OFF_Y)
	p.positions["H"] = Vector2(-5.5, Formations.OFF_Y)
	p.positions["RB"] = Vector2(1.4, -6.6)


## A dropback pass made in the designer. `routes` maps each eligible role to a
## RouteLibrary id. The caller checks that the formation and routes are legal.
static func custom_pass(name: String, formation: String, positions: Dictionary, routes: Dictionary, motion: Dictionary = {}) -> PlayData:
	var p := PlayData.new()
	p.name = name
	p.formation = formation
	p.positions = positions.duplicate()
	var qb_y: float = (positions["QB"] as Vector2).y
	p.qb_drop = -7.3 if qb_y > -3.0 else qb_y - 1.8
	for role: String in FC.OL_ROLES:
		p.assign[role] = {"type": "pass_block"}
	p.assign["QB"] = {"type": "qb_pass"}
	if not motion.is_empty() and Motions.LABELS.has(motion.get("kind", "")) and positions.has(motion.get("role", "")):
		p.motion = Motions.build(motion["kind"], motion["role"], positions, float(motion.get("x", INF)))
	var at := p.at_snap()
	var parts: Array[String] = []
	for role: String in routes:
		p.assign[role] = RouteLibrary.build(routes[role], role, at, RouteLibrary.BUTTONS[role])
		parts.append("%s %s" % [role, RouteLibrary.label(routes[role]).to_lower()])
	p.blurb = ", ".join(parts)
	return p
