class_name DelawarePlaybook
extends RefCounted
## The 1975 Delaware offense: Tubby Raymond's Wing-T, as the coaches' manual of
## that year has it.
##
## A call is three digits. The first is the formation: 1 puts the wing on the
## right, 9 on the left. The second is what the backs do: 2 is the buck sweep,
## 3 the power, 8 the belly, and so on. The third is where it goes, from 1
## round the right end to 9 round the left. A word in front changes the
## formation, and one behind changes the blocking.
##
## The manual draws every play both ways. They are written down here once, and
## turned round for the other side. H is its left halfback, Z its right
## halfback, RB the fullback, X the left end and Y the right end.
##
## Jobs are written "LG:kick RT:down@2/backer>": the block, then the gap, who
## to look for and which way (< or >), where the block alone does not say.

const NAME := "1975 Delaware"
const PREFIX := "delaware."

const SWAP := {"X": "Y", "Y": "X", "H": "Z", "Z": "H", "LT": "RT", "RT": "LT", "LG": "RG", "RG": "LG"}

## [name, the name the other way, formation, run "type carrier track gap after via",
##  motion "role kind", jobs, what it is]
const RUNS := [
	["121 Sweep", "929 Sweep", "Wing-T Right", "handoff H sweep 5 boot", "",
		"LT:cutoff LG:wall C:reach RG:kick RT:down X:cutoff Y:down Z:down RB:fake_dive@-1<",
		"The buck sweep. One guard kicks out, the other pulls through and walls off the chase."],
	["921 Sweep", "129 Sweep", "Wing-T Left", "handoff H sweep 5 boot", "H extended",
		"LT:cutoff LG:wall C:reach RG:kick RT:down X:cutoff Y:stalk Z:arc RB:fake_dive@-1<",
		"The sweep to the side without a wing: he comes back across in motion and takes it."],
	["131 Sweep", "939 Sweep", "Wing-T Right", "handoff H sweep 5 keep", "",
		"LT:pull LG:reach C:reach RG:reach RT:reach X:cutoff Y:reach Z:down RB:kick",
		"Power sweep. The fullback kicks out the first man outside the wing's block."],
	["181 Option", "989 Option", "Wing-T Right", "qb_run QB sweep 5 pitch=H", "H step",
		"LT:scoop LG:reach C:reach RG:reach RT:reach X:cutoff Y:out Z:arc RB:fake_dive@3>",
		"Ride the fullback, then keep it or pitch it to the halfback."],
	["Slot 181 Pitch", "Slot 989 Pitch", "Wing-T Slot Right", "qb_run QB sweep 5 pitch=H", "H step",
		"LT:reach LG:reach C:reach RG:kick RT:down X:cutoff Y:crack Z:influence RB:fake_dive@3>",
		"Belly option with a guard out in front of the pitch."],
	["Slot 141 Pitch", "Slot 949 Pitch", "Wing-T Slot Right", "qb_run QB sweep 5 pitch=H", "H step",
		"LT:reach LG:reach C:reach RG:kick RT:down X:cutoff Y:crack Z:influence RB:fake_dive@2/backer>",
		"The same pitch behind a quicker dive fake."],
	["No Mo Spr 981 Pitch", "No Mo Spr 189 Pitch", "Wing-T Spread Left", "qb_run QB sweep 5 pitch=Z", "",
		"LT:reach LG:reach C:reach RG:kick RT:down X:cutoff Y:down H:cutoff RB:fake_dive@3>",
		"No motion: the near halfback flares for the pitch himself."],
	["Spr 141 Option", "Spr 949 Option", "Wing-T Spread Right", "qb_run QB sweep 5 pitch=H", "H step",
		"LT:scoop LG:zone C:zone RG:zone RT:zone X:cutoff Y:stalk Z:arc RB:fake_dive@2/backer>",
		"Quick dive fake, then option the end man."],
	["921 Option", "129 Option", "Wing-T Left", "qb_run QB sweep 5 pitch=H", "H extended",
		"LT:scoop LG:zone C:zone RG:zone RT:zone X:cutoff Y:stalk Z:arc RB:fake_dive@1/backer>",
		"Option away from the wing, who comes across in motion for the pitch."],
	["Spread 991 Option", "Spread 199 Option", "Wing-T Spread Left", "qb_run QB sweep 5 pitch=RB", "",
		"LT:reach LG:reach C:reach RG:reach RT:reach X:cutoff Y:out Z:arc H:cutoff",
		"Sprint at the flank and pitch to the fullback."],
	["132 Power", "938 Power", "Wing-T Right", "handoff H dive 3", "",
		"LT:pull LG:wall C:reach RG:double> RT:double< X:cutoff Y:climb/backer Z:influence RB:kick",
		"Off tackle. The fullback kicks out and a guard walls off the inside."],
	["Spr 982 Belly", "Spr 188 Belly", "Wing-T Spread Left", "handoff RB belly 3 option", "H extended",
		"LT:scoop LG:reach C:reach RG:zone RT:down X:cutoff Y:down Z:lead@3 H:fake_option>",
		"The fullback bends off tackle behind the halfback, while the option goes on outside."],
	["182 Down", "988 Down", "Wing-T Right", "handoff RB belly 3 option", "H step",
		"LT:reach LG:reach C:reach RG:kick RT:down X:cutoff Y:down Z:influence H:fake_option>",
		"The end and tackle block down, the guard kicks out, and the fullback runs inside him."],
	["122 Sweep Cut", "928 Sweep Cut", "Wing-T Right", "handoff H stretch 3 boot", "",
		"LT:cutoff LG:kick C:reach RG:down RT:down X:cutoff Y:down Z:influence RB:fake_dive@-1<",
		"Starts like the buck sweep, and cuts up inside the guard's kick out."],
	["Spr 932 CT XX", "Spr 138 CT XX", "Wing-T Spread Left", "handoff H reverse 3 keep via=Z", "",
		"LT:scoop LG:kick C:down< RG:double> RT:double< X:cutoff Y:climb RB:fake_dive@-3<",
		"Criss-cross: one halfback starts round the end and hands it inside to the wing."],
	["983 Belly", "187 Belly", "Wing-T Left", "handoff RB belly 2 keep", "H extended",
		"LT:cutoff LG:wall C:reach RG:down RT:out X:cutoff Y:stalk Z:lead@2/backer H:fake_option>",
		"The fullback bends to the inside foot of the tackle. The keep pass looks the same."],
	["983 XBL", "187 XBL", "Wing-T Left", "handoff RB belly 2 keep", "H extended",
		"LT:cutoff LG:reach C:reach RG:cross> RT:down X:cutoff Y:stalk Z:lead@2/backer H:fake_option>",
		"The belly with a cross block: the tackle goes down and the guard comes round to kick out."],
	["983 Gut", "187 Gut", "Wing-T Left", "handoff RB belly 2 keep", "H extended",
		"LT:cutoff LG:reach C:reach RG:gut> RT:down X:cutoff Y:stalk Z:arc H:fake_option>",
		"The belly with the guard round the tackle and up to a linebacker."],
	["No Mo Slot 983 Wham", "No Mo Slot 187 Wham", "Wing-T Slot Left", "handoff RB belly 2 boot", "",
		"LT:cutoff LG:reach C:reach RG:down< RT:climb/backer X:cutoff Y:out H:cutoff Z:wham@2",
		"The near halfback hits the lineman nobody has blocked, and the belly goes by him."],
	["187 QB at 3", "983 QB at 7", "Wing-T Right", "qb_counter QB dive 2", "Z extended",
		"LT:out LG:down> C:down< RG:gut> RT:down X:cutoff Y:climb/backer H:lead@-2/backer RB:fake_dive@-2< Z:fake_option<",
		"Shows the belly one way. The quarterback keeps it back the other."],
	["Spr 143 On", "Spr 947 On", "Wing-T Spread Right", "handoff RB dive 2 option", "H step",
		"LT:cutoff LG:zone C:zone RG:drive RT:out X:cutoff Y:stalk Z:climb H:fake_option>",
		"A quick dive to the fullback, with the option faked outside him."],
	["Split 933 CT XX", "Split 137 CT XX", "Wing-T Split Left", "handoff H reverse 2 keep via=Z", "",
		"LT:scoop LG:kick C:down< RG:double< RT:climb/backer X:wall Y:stalk RB:fake_dive@-3<",
		"The criss-cross one hole further in, with the end pulling up through it."],
	["134 CT", "936 CT", "Wing-T Right", "handoff H counter 2 boot", "Z extended",
		"LT:trap LG:down> C:double> RG:double< RT:climb/backer X:cutoff Y:out Z:kick< RB:fake_dive@-2<",
		"Counter: everything goes one way and the tackle pulls to trap for the halfback."],
	["134 CT Gut", "936 CT Gut", "Wing-T Right", "handoff H counter 2 boot", "Z extended",
		"LT:wall LG:down> C:double> RG:double< RT:out X:cutoff Y:out Z:kick< RB:fake_dive@-2<",
		"The counter with the tackle pulling up through the hole."],
	["134 CT Special", "936 CT Special", "Wing-T Right", "handoff H counter 2 boot", "Z extended",
		"LT:trap LG:down> C:down> RG:kick RT:pull X:cutoff Y:down Z:kick< RB:fake_dive@-2<",
		"The counter with the whole right side pulling to open the hole."],
	["934 Counter", "136 Counter", "Wing-T Left", "handoff H reverse 2 boot", "",
		"LT:trap LG:down> C:double> RG:double< RT:climb/backer X:cutoff Y:stalk Z:kick< RB:fake_dive@-2<",
		"The counter to the wing, coming back inside."],
	["154 CT Draw", "956 CT Draw", "Wing-T Right", "draw H counter 1", "",
		"LT:wall LG:draw C:draw RG:fan RT:fan X:cutoff Y:cutoff Z:cutoff RB:fake_dive@-2<",
		"The line sets as if to pass, and the halfback comes back late through the middle."],
	["134 CT Draw", "936 CT Draw", "Wing-T Right", "draw H counter 2 boot", "",
		"LT:wall LG:draw C:draw RG:fan RT:fan X:cutoff Y:cutoff Z:cutoff RB:fake_dive@-2<",
		"The counter path at the speed of a draw."],
	["924 Gut", "126 Gut", "Wing-T Left", "handoff RB dive 1 boot", "H extended",
		"LT:pull LG:gut> C:down< RG:pull> RT:climb/backer X:cutoff Y:cutoff Z:fake_sweep> H:fake_sweep>",
		"The sweep is faked and the fullback goes straight up the middle behind a guard."],
	["924 GT", "126 GT", "Wing-T Left", "handoff RB dive 1 boot", "H extended",
		"LT:pull LG:trap C:down< RG:climb/backer RT:climb/backer X:cutoff Y:cutoff Z:fake_sweep> H:fake_sweep>",
		"Guard trap to the fullback, off the sweep."],
	["Slot 989 Sal at 4", "Slot 181 Sal at 6", "Wing-T Slot Left", "draw H reverse 1 boot", "Z step",
		"LT:wall LG:down> C:down< RG:fan RT:fan X:cutoff Y:cutoff Z:lead@-5 RB:fake_dive@-3<",
		"Sally. It looks like the keep pass until the wing takes it back through the middle."],
	["944 Wedge", "146 Wedge", "Wing-T Tight Left", "handoff RB dive 1", "",
		"LT:wedge LG:wedge C:wedge RG:wedge RT:wedge X:wedge Y:wedge Z:lead@5 H:down",
		"Shoulder to shoulder and straight ahead, for a yard."],
]

## [name, the name the other way, formation, "action way fake", motion,
##  routes (a route after "+" follows the fake in front of it), jobs, what it is]
const PASSES := [
	["Spr 111 Switch", "Spr 919 Switch", "Wing-T Spread Right", "sprint 1", "",
		"Y:out_8 Z:seam H:fly_left X:deep_cross",
		"RG:fire> RT:fire> RB:edge>",
		"Sprint out. The end breaks out under the wing, who goes up the seam."],
	["Spr I 151", "Spr I 959", "Wing-T I Right", "sprint 1", "",
		"Y:weave Z:flat X:late_drag",
		"RG:fire> RT:fire> RB:edge> H:edge>",
		"Sprint out behind both backs. Throw to the wing in the flat or the end behind him."],
	["Spr 171", "Spr 979", "Wing-T Spread Right", "drop 1", "",
		"Y:out_12 Z:curl X:hook_14",
		"RB:middle> H:middle<",
		"Straight drop. Two hooks inside an out."],
	["129 Waggle", "921 Waggle", "Wing-T Right", "boot 1 Z", "Z extended",
		"Y:waggle X:fat_post H:fake_sweep<+cross_right RB:fake_dive@1>+slide_right",
		"LG:pull> RG:pull> RT:fire< Z:fake_sweep<+edge<",
		"Fake the sweep left, then roll right behind both guards."],
	["121 Wag Solid", "929 Wag Solid", "Wing-T Right", "solid -1 H", "",
		"Y:deep_cross Z:sell+go X:waggle H:fake_sweep>+fly_right",
		"RG:fire> RT:fire> RB:fake_dive@-1<+middle<",
		"The waggle with everybody home: he stops behind the tackle and throws it deep."],
	["121 Wag Hitch", "929 Wag Hitch", "Wing-T Right", "quick -1 H", "",
		"X:hitch Z:crosser Y:drag",
		"LT:screen< LG:screen< C:fire< RG:fire< RT:fire< H:fake_sweep>+edge> RB:fake_dive@-1<+middle<",
		"One step and throw the hitch, with two linemen on their way out to it."],
	["Split 121 Waggle", "Split 929 Waggle", "Wing-T Split Right", "boot -1 H", "",
		"X:waggle Y:deep_cross Z:sell+deep_post RB:fake_dive@-1<+slide_left",
		"LG:pull< RG:pull< RT:fire> H:fake_sweep>+edge>",
		"Fake the buck sweep, then boot the other way behind both guards."],
	["Slot 181 Waggle", "Slot 989 Waggle", "Wing-T Slot Right", "boot -1 RB", "H step",
		"Y:deep_post Z:skinny_post X:waggle",
		"RG:pull< RT:fire> LG:fire< LT:fire< RB:fake_dive@2>+middle> H:edge>",
		"Fake the belly and roll away from it, with two posts coming across."],
	["Spr 181 Keep Pass", "Spr 989 Keep Pass", "Wing-T Spread Right", "keep 1 RB", "H step",
		"Y:out_12 Z:flat X:late_drag RB:fake_dive@3>+curl",
		"RG:fire> RT:fire> H:edge>",
		"Ride the fullback and keep it. The option play, with a throw at the end."],
	["Spread 141 KP Jet", "Spread 949 KP Jet", "Wing-T Spread Right", "drop 1 RB", "H step",
		"Y:out_20 Z:out_10 RB:fake_dive@2>+curl",
		"RG:fire> RT:fire> H:edge> X:cup",
		"Quick dive fake and two outs, one over the other. The far end stays in."],
	["Spread 141 KP Streak", "Spread 949 KP Streak", "Wing-T Spread Right", "drop 1 RB", "H step",
		"Y:out_20 Z:out_10 X:go RB:fake_dive@2>+curl",
		"RG:fire> RT:fire> H:edge>",
		"The same two outs, with the far end going deep."],
	["121 Keep Pass", "929 Keep Pass", "Wing-T Right", "keep 1 H", "",
		"Y:sell+seam Z:sell+flat X:deep_cross H:fake_sweep>+fly_right",
		"LG:pull> RG:fire> RT:fire> RB:fake_dive@-1<+middle<",
		"The buck sweep, except that the quarterback still has it."],
	["121 Keep Pass Flood", "929 Keep Pass Flood", "Wing-T Spread Right", "keep 1 H", "",
		"Y:out_15 Z:sell+flat X:deep_cross H:fake_sweep>+fly_right",
		"LG:pull> RG:fire> RT:fire> RB:fake_dive@-1<+middle<",
		"The keep pass with the end split, for three receivers at three depths."],
	["131 KP Flood", "939 KP Flood", "Wing-T Right", "keep 1 H", "",
		"Y:sell+seam Z:go X:drag RB:fake_dive@3>+slide_right",
		"RG:fire> RT:fire> H:fake_sweep>+edge>",
		"Two men clear the side out and the fullback slides into the flat under them."],
	["134 CT Bootleg", "936 CT Bootleg", "Wing-T Right", "boot -1 H", "Z extended",
		"X:angle_flag Y:deep_cross RB:fake_dive@-2<+slide_left",
		"LT:fire< RG:fire> RT:fire> H:fake_counter>+middle> Z:edge<",
		"Fake the counter and bootleg the other way, with the wing out in front."],
	["Spr 134 CT Boot Opp", "Spr 936 CT Boot Opp", "Wing-T Spread Right", "boot -1 H", "Z extended",
		"X:angle_flag Y:fat_post",
		"LT:fire< RG:fire> RT:fire> H:fake_counter>+middle> Z:edge< RB:fake_dive@-2<+edge<",
		"The counter bootleg with the fullback staying in to block."],
	["Spr 151 Screen LH", "Spr 959 Screen RH", "Wing-T Spread Right", "throwback 1", "",
		"H:screen_left X:seam Y:weave Z:seam",
		"LT:screen< LG:screen< C:screen< RG:fire> RT:fire> RB:middle>",
		"Sprint out one way and throw back to the halfback behind three linemen."],
]


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for row: Array in RUNS + PASSES:
		var spec := _run_spec(row) if row in RUNS else _pass_spec(row)
		out.append(_make(row[0], row[2], spec, row[-1]))
		out.append(_make(row[1], _other(row[2]), flipped(spec), row[-1]))
	return out


## A spec turned round: everybody's job goes to the man on the other side.
static func flipped(spec: Dictionary) -> Dictionary:
	var out := {}
	for part: String in spec:
		var from: Dictionary = spec[part]
		var to := {}
		match part:
			"blocks", "fakes":
				for role: String in from:
					var a: Dictionary = from[role].duplicate()
					for key: String in ["way", "gap"]:
						if a.has(key):
							a[key] = -int(a[key])
					to[SWAP.get(role, role)] = a
			"routes":
				for role: String in from:
					to[SWAP.get(role, role)] = PlayData.SIDES.get(from[role], from[role])
			_:
				for key: String in from:
					var v: Variant = from[key]
					if key in ["way", "gap", "x"]:
						v = -v
					elif key == "read":
						v = RunPlays.other_side(v)
					elif v is String:
						v = SWAP.get(v, v)
					to[key] = v
		out[part] = to
	return out


static func _other(formation: String) -> String:
	return formation.replace("Right", "@").replace("Left", "Right").replace("@", "Left")


static func _make(name: String, formation: String, spec: Dictionary, blurb: String) -> PlayData:
	var at: Dictionary = Formations.built_in()[formation]
	var p := ActionPass.build_any(name, formation, at, spec)
	p.id = PREFIX + name.to_lower().replace(" ", "_")
	p.blurb = blurb
	return p


static func _run_spec(row: Array) -> Dictionary:
	var w: PackedStringArray = (row[3] as String).split(" ")
	var run := {"type": w[0], "carrier": w[1], "track": w[2], "gap": int(w[3])}
	var option := {}
	for i in range(4, w.size()):
		if w[i].begins_with("pitch="):
			option = {"kind": "pitch", "read": "edge_right", "pitch": w[i].trim_prefix("pitch=")}
		elif w[i].begins_with("via="):
			run["via"] = w[i].trim_prefix("via=")
		else:
			run["after"] = w[i]
	var blocks := {}
	for one: PackedStringArray in _pairs(row[5]):
		blocks[one[0]] = _job(one[1])
	return {"run": run, "blocks": blocks, "option": option, "routes": {}, "motion": _motion(row[4])}


static func _pass_spec(row: Array) -> Dictionary:
	var w: PackedStringArray = (row[3] as String).split(" ")
	var spec := {
		"pass": {"action": w[0], "way": int(w[1]), "fake": w[2] if w.size() > 2 else ""},
		"routes": {}, "fakes": {}, "blocks": {}, "motion": _motion(row[4]),
	}
	for role: String in FC.OL_ROLES:
		spec["blocks"][role] = {"block": "cup", "way": 0}
	for part: String in ["routes", "blocks"]:
		for one: PackedStringArray in _pairs(row[5 if part == "routes" else 6]):
			var last := one[1]
			if last.contains("+"):
				spec["fakes"][one[0]] = _job(last.get_slice("+", 0))
				last = last.get_slice("+", 1)
			if part == "routes":
				spec["routes"][one[0]] = last
			else:
				var a := _job(last)
				spec["blocks"][one[0]] = {"block": a["block"], "way": a["way"]}
	return spec


static func _motion(text: String) -> Dictionary:
	return {} if text == "" else {"role": text.get_slice(" ", 0), "kind": text.get_slice(" ", 1)}


static func _pairs(text: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for one: String in text.split(" ", false):
		out.append(one.split(":"))
	return out


static func _job(text: String) -> Dictionary:
	var way := 0
	if text.ends_with("<") or text.ends_with(">"):
		way = -1 if text.ends_with("<") else 1
		text = text.left(-1)
	var who := "auto"
	if text.contains("/"):
		who = text.get_slice("/", 1)
		text = text.get_slice("/", 0)
	var gap := int(text.get_slice("@", 1)) if text.contains("@") else 0
	return RunBlocks.job(text.get_slice("@", 0), way, gap, who)
