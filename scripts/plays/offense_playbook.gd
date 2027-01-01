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
	out.append_array(groupings())
	return out


## The plays that go with other men than the usual ones: two tight ends, two
## backs or four receivers (see Personnel). Each grouping can run it and throw
## it, so seeing who comes on says something but not everything.
static func groupings() -> Array[PlayData]:
	var out: Array[PlayData] = []
	var ace := Formations.ace()
	out.append(_run("ace.duo", "Duo", "Ace", ace, "dive", 1, "duo", "Double teams inside, with a tight end at each end of the line."))
	out.append(_run("ace.outside_zone", "Outside Zone", "Ace", ace, "stretch", 4, "outside_zone", "Stretch it to the right and cut when there is a crease."))
	out.append(_throw("ace.y_corner", "Y Corner", "Ace", ace, {"X": "in_10", "H": "flat", "Z": "go", "Y": "corner", "RB": "pass_block"}, "The tight end to the corner behind a deep route."))
	out.append(_after_a_fake(_throw("ace.pa_crossers", "PA Crossers", "Ace", ace, {"X": "comeback", "H": "crosser", "Z": "curl", "Y": "drag", "RB": "pass_block"}, "Fake the run and send both tight ends across.")))

	var eye := Formations.i_form()
	out.append(_run("i_form.iso", "Iso", "I-Form", eye, "dive", 2, "iso", "The lead back takes the linebacker in the hole."))
	out.append(_run("i_form.power", "Power", "I-Form", eye, "dive", 3, "power", "The lead back kicks out the end and a guard pulls through."))
	out.append(_throw("i_form.fullback_flat", "Fullback Flat", "I-Form", eye, {"X": "go", "H": "flat", "Z": "curl", "Y": "crosser", "RB": "pass_block"}, "Clear out the left side and slip the lead back into the flat."))
	out.append(_after_a_fake(_throw("i_form.pa_seam", "PA Seam", "I-Form", eye, {"X": "fat_post", "H": "pass_block", "Z": "comeback", "Y": "go", "RB": "pass_block"}, "Fake it up the middle with the lead back staying in, and throw over the top.")))

	var wide := Formations.spread()
	out.append(_run("spread.spread_zone", "Spread Zone", "Shotgun", wide, "zone", 1, "inside_zone", "Hand it off inside with the defense spread out."))
	out.append(_run("spread.draw", "Draw", "Shotgun", wide, "dive", 1, "draw", "Show a pass, then give it to the back.", "draw"))
	out.append(_throw("spread.slot_cross", "Slot Cross", "Shotgun", wide, {"X": "in_10", "H": "drag", "Z": "fat_post", "Y": "drag", "RB": "swing_left"}, "The two slots cross underneath, one off the other."))
	out.append(_throw("spread.levels", "Levels", "Shotgun", wide, {"X": "in_10", "H": "in_5", "Z": "curl", "Y": "out_5", "RB": "bump"}, "Two crossing at different depths on the left."))
	for p in out.slice(-4):
		p.group = "10"
	return out


static func _run(id: String, name: String, formation: String, f: Dictionary, track: String, gap: int, blocks: String, blurb: String, type: String = "handoff") -> PlayData:
	var p := RunPlays.build(name, formation, f, RunPlays._spec(type, "RB", track, gap, blocks, {}, {}, {}, f))
	p.id = id
	p.blurb = blurb
	return p


static func _throw(id: String, name: String, formation: String, f: Dictionary, routes: Dictionary, blurb: String) -> PlayData:
	var p := custom_pass(name, formation, f, routes)
	p.id = id
	p.blurb = blurb
	return p


## The same pass off a fake handoff to the back, who slips out to the flat after it.
static func _after_a_fake(p: PlayData) -> PlayData:
	p.play_action = true
	p.qb_drop = -7.6
	p.assign["QB"] = {"type": "qb_pa", "mesh": Vector2(0.5, -3.8), "fake": 1.0}
	p.assign["RB"] = Routes.absolute([Vector2(0.5, -3.6), Vector2(2.4, -1.3), Vector2(9.0, 2.0)], false, 4)
	return p


## The same from the gun, where the back is beside the quarterback: he comes
## across in front of him, the way he does on a zone run, and out the far side.
static func _after_a_gun_fake(p: PlayData) -> PlayData:
	var qb: Vector2 = p.positions["QB"]
	var side := signf((p.positions["RB"] as Vector2).x)
	p.play_action = true
	p.qb_drop = qb.y - 2.2
	p.assign["QB"] = {"type": "qb_pa", "mesh": Vector2(side * 0.25, qb.y + 0.35), "fake": -side}
	p.assign["RB"] = Routes.absolute([Vector2(side * 0.5, qb.y + 0.7), Vector2(-side * 2.4, -1.3), Vector2(-side * 9.0, 2.0)], false, 4)
	return p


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
	out.append_array(fakes())
	out.append_array(DelawarePlaybook.plays())
	out.append_array(FloridaPlaybook.plays())
	out.append_array(CardinalsPlaybook.plays())
	out.append_array(CowboysPlaybook.plays())
	out.append_array(EaglesPlaybook.plays())
	out.append_array(PackersPlaybook.plays())
	out.append_array(ChargersPlaybook.plays())
	return out


## Play action from every formation, for a person to call: the line and the
## back sell a run the formation really has, and the pass goes behind whoever
## comes up for it.
static func fakes() -> Array[PlayData]:
	var out: Array[PlayData] = []
	var gun := Formations.shotgun()
	out.append(_after_a_gun_fake(_throw("shotgun.pa_verticals", "PA Verticals", "Shotgun", gun, {"X": "go", "H": "go", "Z": "go", "Y": "skinny_post", "RB": "pass_block"}, "Freeze the linebackers with a fake and send four past them.")))
	out.append(_after_a_gun_fake(_throw("shotgun.pa_dagger", "PA Dagger", "Shotgun", gun, {"X": "in_10", "H": "go", "Z": "comeback", "Y": "drag", "RB": "pass_block"}, "The slot clears the middle and the receiver outside him cuts in behind the fake.")))
	out.append(_after_a_gun_fake(_throw("shotgun.pa_mills", "PA Mills", "Shotgun", gun, {"X": "comeback", "H": "drag", "Z": "fat_post", "Y": "in_10", "RB": "pass_block"}, "A post over the top of a slot cutting in. Throw to the one the safety leaves.")))
	var wide := Formations.spread()
	out.append(_after_a_gun_fake(_throw("spread.pa_flood", "PA Flood", "Shotgun", wide, {"X": "fat_post", "H": "crosser", "Z": "go", "Y": "out_10", "RB": "pass_block"}, "Fake it right and send three receivers right, at three depths.")))
	out[-1].group = "10"

	out.append(_after_a_fake(_throw("singleback.pa_comebacks", "PA Comebacks", "Singleback", Formations.singleback(), {"X": "comeback", "H": "go", "Z": "comeback", "Y": "crosser", "RB": "pass_block"}, "Fake the run, push the corners deep and throw underneath them.")))

	var ace := Formations.ace()
	out.append(_after_a_fake(_throw("ace.pa_yankee", "PA Yankee", "Ace", ace, {"X": "crosser", "H": "pass_block", "Z": "fat_post", "Y": "pass_block", "RB": "pass_block"}, "Both tight ends stay in to block. One deep post, and one crosser under it.")))
	out.append(_after_a_fake(_throw("ace.pa_corners", "PA Corners", "Ace", ace, {"X": "hitch", "H": "corner", "Z": "hitch", "Y": "corner", "RB": "pass_block"}, "Both tight ends break to the corners behind the fake.")))

	var eye := Formations.i_form()
	out.append(_after_a_fake(_throw("i_form.pa_slide", "PA Slide", "I-Form", eye, {"X": "fat_post", "H": "flat", "Z": "in_10", "Y": "corner", "RB": "pass_block"}, "The lead back slides out to the left flat while everybody looks at the fake.")))
	var boot := _after_a_fake(_throw("i_form.pa_boot", "PA Boot", "I-Form", eye, {"X": "comeback", "H": "flat", "Z": "fat_post", "Y": "crosser", "RB": "pass_block"}, "Fake right, roll left behind a pulling guard."))
	boot.protection = "boot"
	boot.qb_drop = -7.0
	out.append(boot)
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


## Kicking plays, and the fakes that look like them. They are offered only when
## they make sense (fourth down, a try, a kickoff), so they are kept out of
## `all()`.
static func special_teams() -> Dictionary:
	return {
		"punt": punt(), "pooch": pooch(), "rugby": rugby(), "fake_punt_run": fake_punt_run(), "fake_punt_pass": fake_punt_pass(),
		"field_goal": field_goal(), "drop_kick": drop_kick(), "fake_fg_run": fake_fg_run(), "fake_fg_pass": fake_fg_pass(),
		"pat": extra_point(), "pat_drop": extra_point_drop(),
		"free_place": free_place(), "free_drop": free_drop(),
		"kick_deep": kick_deep(), "squib": squib(), "onside": onside(),
		"spike": spike(), "kneel": kneel(),
	}


static func _kick(name: String, id: String, kind: String, how: String, unit: String, blurb: String) -> PlayData:
	var p := PlayData.new()
	p.id = id
	p.name = name
	p.formation = "Special teams"
	p.kind = kind
	p.how = how
	p.unit = unit
	p.blurb = blurb
	p.positions = Formations._line()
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


## Take the snap and go down on a knee: a down given up to keep the clock
## running.
static func kneel() -> PlayData:
	var p := spike()
	p.id = "special.kneel"
	p.name = "QB kneel"
	p.formation = "Victory"
	p.kind = "kneel"
	p.blurb = "Take a knee. Gives up a yard or two and the down, and the clock keeps running."
	return p


# ------------------------------------------------------------------- punts

const PUNTER_Y := -13.0


static func _punt(name: String, id: String, kind: String, how: String, blurb: String) -> PlayData:
	var p := _kick(name, id, kind, how, "punt", blurb)
	p.positions["QB"] = Vector2(0.0, PUNTER_Y)       # the kicker stands where the quarterback would
	p.positions["Y"] = Vector2(4.3, Formations.LINE_Y)
	p.positions["X"] = Vector2(-18.0, Formations.LINE_Y)
	p.positions["Z"] = Vector2(18.0, Formations.OFF_Y)
	p.positions["H"] = Vector2(-4.4, Formations.OFF_Y)
	p.positions["RB"] = Vector2(1.6, -6.0)
	# The two outside men run down under the kick.
	for role: String in ["X", "Z"]:
		p.assign[role] = Routes.assign(p.positions[role], Routes.go(), false, -1)
	return p


static func punt() -> PlayData:
	return _punt("Punt", "special.punt", "punt", "punt", "Kick it away and make them go the long way.")


static func pooch() -> PlayData:
	return _punt("Pooch Punt", "special.pooch", "punt", "pooch", "High and short, to die near the goal line.")


## The punter runs to his right with it and may kick it whenever he likes, or
## keep it and go.
static func rugby() -> PlayData:
	var p := _punt("Rugby Punt", "special.rugby", "punt", "rugby", "Roll out with it: kick it on the run, or keep it.")
	p.moves = true
	p.aim = 0.12
	return p


static func fake_punt_run() -> PlayData:
	var p := _punt("Fake Punt Run", "special.fake_punt_run", "run", "punt", "Snap it to the up man and go.")
	p.snap_to = "RB"
	p.carrier = "RB"
	p.guided = true
	p.aim_x = 1.4
	for role: String in FC.OFF_ROLES:
		p.assign[role] = {"type": "run_block"}
	p.assign["QB"] = {"type": "fake", "path": [Vector2(-0.4, PUNTER_Y - 0.6)] as Array[Vector2]}
	p.assign["RB"] = {"type": "run", "path": [Vector2(1.5, -2.5), Vector2(1.9, 2.0), Vector2(3.0, 9.0)] as Array[Vector2]}
	for role: String in ["X", "Z"]:
		p.assign[role] = {"type": "stalk"}
	return p


static func fake_punt_pass() -> PlayData:
	var p := _punt("Fake Punt Pass", "special.fake_punt_pass", "pass", "punt", "The punter throws it.")
	p.qb_drop = PUNTER_Y + 0.4
	p.assign["QB"] = {"type": "qb_pass"}
	p.assign["X"] = Routes.assign(p.positions["X"], Routes.curl(11.0), true, 0)
	p.assign["Y"] = Routes.absolute([Vector2(5.0, 1.5), Vector2(12.0, 5.0)], true, 1)
	p.assign["Z"] = Routes.assign(p.positions["Z"], Routes.go(), false, 2)
	p.assign["H"] = Routes.absolute([Vector2(-5.0, 1.5), Vector2(-11.0, 6.0)], true, 3)
	return p


# ------------------------------------------------------------- tries at goal

const HOLDER_Y := -KickResolver.SPOT


## Nine men shoulder to shoulder. The quarterback holds, and the kicker is two
## steps behind him where the back would be.
static func _place(name: String, id: String, kind: String, how: String, blurb: String) -> PlayData:
	var p := _kick(name, id, kind, how, "fg", blurb)
	p.positions["Y"] = Vector2(4.2, Formations.LINE_Y)
	p.positions["X"] = Vector2(-4.2, Formations.LINE_Y)
	p.positions["Z"] = Vector2(5.5, Formations.OFF_Y)
	p.positions["H"] = Vector2(-5.5, Formations.OFF_Y)
	p.positions["QB"] = Vector2(0.35, HOLDER_Y)
	p.positions["RB"] = Vector2(-1.6, HOLDER_Y - 2.3)
	p.assign["RB"] = {"type": "kick"}
	return p


static func field_goal() -> PlayData:
	return _place("Field Goal", "special.field_goal", "field_goal", "place", "Three points if it is good.")


static func extra_point() -> PlayData:
	return _place("Extra Point", "special.extra_point", "pat", "place", "Kick for one point.")


## No holder: the kicker takes the snap himself, drops it and hits it off the
## ground. He can move first, but it is harder to hit and does not go as far.
static func _drop(name: String, id: String, kind: String, blurb: String) -> PlayData:
	var p := _place(name, id, kind, "drop", blurb)
	p.unit = "drop"
	p.moves = true
	p.positions["QB"] = Vector2(0.0, -8.0)
	p.positions["RB"] = Vector2(1.7, -4.2)
	p.assign["QB"] = {"type": "kick"}
	p.assign["RB"] = {"type": "pass_block"}
	return p


static func drop_kick() -> PlayData:
	return _drop("Drop Kick", "special.drop_kick", "field_goal", "Three points off the bounce, and he can run with it first.")


static func extra_point_drop() -> PlayData:
	return _drop("Drop Kick Point", "special.pat_drop", "pat", "One point off the bounce.")


static func fake_fg_run() -> PlayData:
	var p := _place("Fake FG Run", "special.fake_fg_run", "run", "place", "The holder gets up and runs.")
	p.snap_to = "QB"
	p.carrier = "QB"
	p.guided = true
	p.aim_x = 7.0
	for role: String in FC.OFF_ROLES:
		p.assign[role] = {"type": "run_block"}
	p.assign["QB"] = {"type": "run", "path": [Vector2(5.5, -6.0), Vector2(9.5, -1.0), Vector2(11.5, 7.0)] as Array[Vector2]}
	p.assign["RB"] = {"type": "fake", "path": [Vector2(-0.2, HOLDER_Y - 0.4)] as Array[Vector2]}
	return p


static func fake_fg_pass() -> PlayData:
	var p := _place("Fake FG Pass", "special.fake_fg_pass", "pass", "place", "The holder gets up and throws.")
	p.qb_drop = HOLDER_Y - 0.6
	p.assign["QB"] = {"type": "qb_pass"}
	p.assign["RB"] = {"type": "pass_block"}
	p.assign["Y"] = Routes.absolute([Vector2(4.8, 2.0), Vector2(10.0, 11.0)], false, 2)
	p.assign["Z"] = Routes.absolute([Vector2(7.5, -0.5), Vector2(15.0, 3.0)], true, 1)
	p.assign["X"] = Routes.absolute([Vector2(-4.0, 3.0), Vector2(3.0, 7.0)], false, 3)
	p.assign["H"] = Routes.absolute([Vector2(-7.5, 0.0), Vector2(-14.0, 4.0)], true, 0)
	return p


## After a fair catch the side that made it may kick for three from right
## there: no snap, and the other side has to stay ten yards away.
static func _free(p: PlayData, id: String, name: String, blurb: String) -> PlayData:
	p.id = id
	p.name = name
	p.blurb = blurb
	p.free = true
	p.teed = true
	p.moves = false
	p.positions["QB"] = Vector2(0.35, -0.3)
	p.positions["RB"] = Vector2(-1.8, -3.0)
	return p


static func free_place() -> PlayData:
	return _free(field_goal(), "special.free_place", "Fair Catch Kick", "Three points, held on the spot of the catch. Nobody may rush.")


static func free_drop() -> PlayData:
	var p := _free(drop_kick(), "special.free_drop", "Fair Catch Drop Kick", "Three points off the bounce. Nobody may rush.")
	p.teed = false
	p.positions["QB"] = Vector2(0.0, -1.2)
	p.positions["RB"] = Vector2(1.8, -1.6)
	return p


# ---------------------------------------------------------------- kickoffs

static func _off(name: String, id: String, how: String, blurb: String) -> PlayData:
	var p := _kick(name, id, "kickoff", how, "kickoff", blurb)
	p.teed = true
	var x := {"X": -22.0, "H": -17.0, "LT": -12.5, "LG": -8.0, "C": -4.0, "RG": 4.0, "RT": 8.0, "RB": 12.5, "Y": 17.0, "Z": 22.0}
	for role: String in x:
		p.positions[role] = Vector2(x[role], -1.2)
	p.positions["QB"] = Vector2(-1.4, -6.5)
	return p


static func kick_deep() -> PlayData:
	return _off("Kick Deep", "special.kick_deep", "deep", "As far as he can hit it. In the end zone it comes out to the 25.")


static func squib() -> PlayData:
	return _off("Squib Kick", "special.squib", "squib", "Low and bouncing: hard to field, and no time to set up a return.")


static func onside() -> PlayData:
	var p := _off("Onside Kick", "special.onside", "onside", "Go and get it back. It has to travel ten yards first.")
	p.unit = "onside"
	p.aim = 0.55
	var x := {"RB": -11.0, "LT": -5.0, "LG": 2.5, "C": 5.0, "RG": 7.5, "RT": 10.0, "H": 12.5, "Y": 15.0, "X": 17.5, "Z": 20.5}
	for role: String in x:
		p.positions[role] = Vector2(x[role], -1.2)
	return p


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
