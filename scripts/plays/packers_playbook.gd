class_name PackersPlaybook
extends RefCounted
## The 1966 Green Bay Packers offense, Vince Lombardi's: a few runs, above all
## the sweep, a page of passes called by words, and the passes called at the
## line.
##
## A run is two digits. The first is the back's: 4 and 2 the halfback, 3 the
## fullback. The second is the hole, even on one side of the center and odd on
## the other. The word after it is how it is blocked. In this book the odd
## holes of most of the plays drawn are on the right, where the tight end is.
## The book blocks its runs by rules against several fronts; what is here is
## the drawing against a 4-3.
##
## A pass in words names a man and then his route: L is the left end, R the
## right end, W or Wing the flanker, A the halfback and B the fullback. "Fire"
## and a run's number mean that the run is faked first.
##
## A pass called at the line is a number in the 90s or the 80s. The 90s are
## the numbered passes 0 to 9 and go to the strong side, with the fullback the
## one who may get out. In the 80s the halfback goes out and the fullback
## stays; the tight end checks his man before he goes. Most of the routes depend on whether the defense plays man or zone.
## A man here runs one route, so each is drawn the way it is run against a zone,
## and the card says what the book changes against man.
##
## The book's men are the game's: L is X, R is Y, W is Z, A is H and B is RB.
## Everything is drawn with the tight end on the right; any play can be flipped.
##
## A row is the name, which of the formation's line-ups it is run from (0 is
## the formation as the designer has it), what the quarterback does, the jobs,
## the page of the PDF it is on, and the words on the card. For a run the
## second part is the type, the carrier, the track, the hole (negative on the
## left) and what the quarterback does afterwards, and every job is a block
## with "@" the hole, "/" whom he wants and "<" or ">" the way. For a pass a
## bare word is a route, with "+" and the fake he makes first, and "=" in
## front of one makes it a block. Whoever is left out of a pass blocks.

const NAME := "1966 Packers"
const PREFIX := "packers."
const FORMATION := "GB "

## The other line-ups of a formation: who stands somewhere else.
const SPOTS := {
	"Red": ["X:-4.9", "X:-4.9 Z:11:-1.6"],
	"Brown": ["X:-4.9 Z:11:-1.6", "Z:13:-1.6", "X:-9", "X:-7"],
	"Green": ["X:-4.9"],
}

const PLAYS := {
	"Red": [
		["49 Sweep", 0, "handoff H sweep 5 boot", "X:cutoff LT:cutoff LG:wall C:reach RG:kick RT:climb/backer Y:drive RB:lead@4/line Z:cutoff", 14, "The Packer sweep. Both guards pull: the right one kicks out the corner, the left one turns up inside and seals. The fullback takes the end, and H runs to daylight off the tight end's block."],
		["45 Trap", 1, "handoff H dive 3 boot", "X:cutoff LT:drive LG:trap C:down< RG:combo RT:combo Y:climb/backer RB:lead@4/backer Z:stalk", 19, "H runs off right tackle behind the pulling left guard, who traps the end. The right guard and tackle double the man inside, and the fullback leads to the linebacker."],
		["Sucker", 1, "handoff RB counter -2", "X:drive LT:drive LG:wall> C:climb/backer RG:kick> RT:drive Y:drive H:fake_sweep> Z:cutoff", 19, "Looks like the sweep: both guards pull right and H goes with them. The fullback jabs that way and comes back into the hole the left guard left."],
		["47 Power", 2, "handoff H dive 4 boot", "X:cutoff LT:cutoff LG:pull C:down< RG:drive RT:drive Y:down RB:kick Z:cutoff", 25, "H goes outside right tackle. The tight end blocks down, the fullback kicks out, and the left guard leads through the hole."],
		["41 Quick Trap", 0, "handoff H dive 1", "X:cutoff LT:drive LG:trap C:down< RG:fan RT:climb/backer Y:arc RB:lead@3/line Z:stalk", 27, "A quick handoff to H just right of the center. The right guard sets as if to pass, and the left guard traps the tackle who comes across."],
		["Fan Circle R Slant Out Wing Post", 0, "drop 1", "X:out_5 Y:waggle Z:fat_post RB:back_post", 8, "The tight end slants out to the corner as the flanker breaks inside him on a post. The fullback circles through the line to the middle, and H stays in."],
		["Backs Divide L Slant", 0, "drop 1", "X:slant Y:seam Z:fat_post H:slide_left RB:slide_right", 9, "The backs split, one out on each side, and pull the linebackers off the split end's slant. The flanker runs the post."],
		["90 Strong", 0, "drop 1", "X:hook_14 Y:seam Z:go RB:hook_right", 43, "Called at the line, the same as pass 0. Deep on the strong side, with the split end turning in behind it. The fullback checks his man first. Against man the book has the tight end hook instead of going up."],
		["91 Strong", 0, "drop 1", "X:hook_14 Y:hook_14 Z:curl RB:slide_right", 43, "Called at the line, the same as pass 1. Three men turn in across the field and the fullback is the outlet. Against man the book sends the flanker on a post."],
		["92 Strong", 0, "drop 1", "X:hook_14 Y:out_10 Z:go RB:hook_right", 43, "Called at the line, the same as pass 2. The flanker clears and the tight end breaks out under him. Against man the book sends the flanker on a post."],
		["93 Strong", 0, "drop 1", "X:deep_post Y:flat Z:curl RB:hook_right", 43, "Called at the line, the same as pass 3. The tight end draws the cover to the flat and the flanker curls behind it. Against man the book sends the flanker on a post and the tight end up the sideline."],
		["94 Strong", 0, "drop 1", "X:out_15 Y:curl Z:out_15 RB:fly_right", 44, "Called at the line, the same as pass 4. Both wide men break out deep, and the fullback goes out and up."],
		["95 Strong", 0, "quick 1", "X:fat_post Y:far_spot Z:slant", 44, "Called at the line, the same as pass 5. The line fires out and the ball goes quickly to the flanker's slant, with the tight end crossing in front of the linebackers."],
		["96 Strong", 0, "quick 1", "X:out_5 Y:curl Z:out_5", 44, "Called at the line, the same as pass 6. The line fires out for a quick out on either side. Against a blitz or tight cover the book has both wide men turn up."],
		["97 Strong", 0, "drop 1", "X:corner Y:corner Z:in_10 RB:slide_right", 44, "Called at the line, the same as pass 7. The tight end goes to the corner behind the flanker, who breaks in."],
		["99 Strong", 0, "quick 1", "X:hitch Y:curl Z:hitch", 45, "Called at the line, the same as pass 9. The line fires out and both wide men stop short. Against a blitz or tight cover the book has them go on up."],
		["80 Weak", 0, "drop -1", "X:hook_14 Y:curl+sell Z:go H:flat_left", 43, "Called at the line. The split end turns in over H in the flat. The tight end blocks first, then turns in."],
		["81 Weak", 0, "drop -1", "X:hook_14 Y:curl+sell Z:curl H:swing_left", 43, "Called at the line. Everybody turns in and H swings wide on the weak side. Against man the book sends the flanker on a post."],
		["82 Weak", 0, "drop -1", "X:hook_14 Y:out_10+sell Z:fat_post H:back_post", 43, "Called at the line. H goes up the middle past the linebackers, inside the split end and under the flanker's post."],
		["83 Weak", 0, "drop -1", "X:slant Y:flat+sell Z:corner H:wheel", 43, "Called at the line. The split end slants in and H goes out and up behind him."],
		["84 Weak", 0, "drop -1", "X:out_15 Y:curl+sell Z:out_15 H:fly_left", 44, "Called at the line. Both wide men break out deep, and H flares and turns up on the weak side."],
		["85 Weak", 0, "quick -1", "X:slant Y:curl Z:corner", 44, "Called at the line. The line fires out and the ball goes quickly to the split end's slant. Both backs stay in."],
		["87 Weak X Split", 0, "drop -1", "X:out_10 Y:flat+sell Z:in_15 H:corner", 44, "Called at the line. The split end breaks out and H goes up and to the corner over him."],
		["87 Weak X Tight", 1, "drop -1", "X:corner Y:flat+sell Z:in_15 H:graydog_left", 45, "Called at the line with the split end in tight. He goes to the corner, and H breaks out under him."],
	],
	"Brown": [
		["36 Slant", 0, "handoff RB zone -3", "X:stalk LT:combo LG:climb/backer C:reach RG:cutoff RT:cutoff Y:cutoff H:lead@-4/line Z:cutoff", 21, "The fullback slants to the weak side and cuts where it opens. H and the left tackle work together on the end and the linebacker."],
		["47 Power", 1, "handoff H dive 4 boot", "X:cutoff LT:cutoff LG:pull C:down< RG:drive RT:drive Y:down RB:fake_dive@1/backer Z:cutoff", 25, "H goes outside right tackle behind the left guard. The fullback fakes into the middle and takes the linebacker there."],
		["31 FB Trap", 0, "handoff RB dive 1 boot", "X:cutoff LT:drive LG:trap C:down< RG:fan RT:climb/backer Y:arc H:fake_sweep> Z:stalk", 27, "The quick trap with the fullback carrying, just right of the center. H goes outside as if for the sweep."],
		["31 FB Veer", 2, "handoff RB counter 1", "X:stalk LT:climb/backer LG:drive C:climb/backer RG:drive RT:drive Y:drive H:lead@-3/line Z:cutoff", 29, "The fullback starts left as if for the slant and veers back to the right of the center. Nobody pulls, and H takes the end on the weak side."],
		["39 Toss Weak", 3, "toss RB sweep -5", "X:crack/backer LT:climb/backer LG:kick C:reach RG:cutoff RT:cutoff Y:cutoff H:lead@-4/line Z:cutoff", 31, "A toss to the fullback around the weak side. The split end cracks back on the linebacker and the left guard pulls for the corner."],
		["Swing Left 4 Pass", 0, "drop -1", "X:slant Y:curl Z:hook_14 H:slide_left", 8, "H swings out of the backfield and the split end slants in behind the man who goes with him. The fullback stays in."],
		["Flood Left A Hook L Post", 0, "drop -1", "X:fat_post Y:seam+sell Z:corner H:hook_left RB:slide_left", 9, "Both backs go to the left, H hooking over the fullback, and the split end clears it with a post. The tight end blocks first."],
		["63 L & R Wing Fly", 0, "drop 1 RB", "X:deep_cross Y:deep_cross Z:go H:=edge>", 9, "The ends cross deep while the flanker takes the top off. The fullback fakes into the middle and H comes across to block."],
		["Fire 36 L Slant A Fly Outside", 0, "drop -1 RB", "X:slant Z:out_12 H:fly_left", 9, "Fakes the fullback's slant to the weak side. The split end slants in and H flares and turns up outside him."],
		["36 Slant Pass", 4, "drop -1 RB", "X:deep_post Y:curl Z:out_12 H:flat_left C:=fire> RG:=fire> RT:=fire>", 23, "Off the fullback's slant: he fakes it and blocks the linebacker. The split end, in close, runs a quick post and H goes to the flat."],
	],
	"Green": [
		["28 Sweep Weak", 1, "handoff H sweep -5 boot", "X:drive LT:climb/backer LG:kick C:reach RG:wall RT:cutoff Y:cutoff RB:lead@-4/line Z:run_off", 15, "The sweep to the side away from the tight end, with the backs switched so the fullback is there to lead. The left guard kicks out and the right guard turns up inside."],
	],
	"Goal Line": [
		["41 Play", 0, "handoff H dive 1 boot", "X:drive LT:drive LG:trap C:down< RG:climb/backer RT:drive Y:drive RB:fake_option> Z:run_off", 33, "The trap at the goal line. The left guard opens the hole next to the center for H, and the fullback runs for the flat."],
		["41 Quarterback Keep", 0, "qb_run QB sweep -5", "X:reach LT:drive LG:pull< C:down< RG:drive RT:drive Y:run_off H:fake_dive@1> RB:fake_option> Z:run_off", 35, "Off the goal line trap: the quarterback fakes it to H, keeps the ball and goes around the left end behind the pulling guard."],
		["141 Play Action Pass", 0, "solid 1 H", "Y:zig_out Z:corner RB:flat_right LG:=pull>", 34, "Off the goal line trap. The quarterback fakes it and stops behind the right guard, with the fullback in the flat and the tight end breaking out behind him."],
	],
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for full: String in Formations.PACKERS:
		var formation := full.trim_prefix(FORMATION)
		for row: Array in PLAYS.get(formation, []):
			out.append(_make(formation, row))
	return out


static func _make(formation: String, row: Array) -> PlayData:
	var at := spots(formation, row[1])
	var is_run := (row[2] as String).get_slice(" ", 0) in RunPlays.TYPES
	var p := ActionPass.build_any(row[0], FORMATION + formation, at, _run_spec(row) if is_run else _pass_spec(at, row))
	p.id = key(formation, row[0])
	p.blurb = row[5]
	return p


## What a play is known by.
static func key(formation: String, name: String) -> String:
	var tidy := ""
	for c: String in (formation + "." + name).to_lower():
		tidy += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "." else "_"
	return PREFIX + tidy


## One of a formation's line-ups: 0 is the formation itself.
static func spots(formation: String, i: int) -> Dictionary:
	var at := Formations.packers(FORMATION + formation)
	if i == 0:
		return at
	for one: String in (SPOTS[formation][i - 1] as String).split(" "):
		var w := one.split(":")
		at[w[0]] = Vector2(float(w[1]), float(w[2]) if w.size() > 2 else Formations.LINE_Y)
	return at


static func _run_spec(row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var run := {"type": w[0], "carrier": w[1], "track": w[2], "gap": int(w[3]), "after": w[4] if w.size() > 4 else ""}
	var blocks := {}
	for one: String in (row[3] as String).split(" ", false):
		blocks[one.get_slice(":", 0)] = _job(one.get_slice(":", 1))
	return {"run": run, "blocks": blocks, "option": {}, "routes": {}, "motion": {}}


## A man's block in a run, from "block@hole/whom" and the way.
static func _job(text: String) -> Dictionary:
	var way := -1 if text.ends_with("<") else (1 if text.ends_with(">") else 0)
	text = text.trim_suffix("<").trim_suffix(">")
	var who := text.get_slice("/", 1) if text.contains("/") else "auto"
	text = text.get_slice("/", 0)
	var gap := int(text.get_slice("@", 1)) if text.contains("@") else 0
	return RunBlocks.job(text.get_slice("@", 0), way, gap, who)


static func _pass_spec(at: Dictionary, row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var faked := w.size() > 2
	var spec := {
		"pass": {"action": w[0], "way": int(w[1]), "fake": w[2] if faked else ""},
		"routes": {}, "fakes": {}, "blocks": {}, "motion": {},
	}
	for role: String in FC.OL_ROLES:
		spec["blocks"][role] = {"block": "fire" if faked or w[0] == "quick" else "cup", "way": 0}
	for one: String in (row[3] as String).split(" ", false):
		var role := one.get_slice(":", 0)
		var job := one.get_slice(":", 1)
		if job.begins_with("="):
			var way := -1 if job.ends_with("<") else (1 if job.ends_with(">") else 0)
			spec["blocks"][role] = {"block": job.trim_prefix("=").trim_suffix("<").trim_suffix(">"), "way": way}
		else:
			spec["routes"][role] = job.get_slice("+", 0)
			if job.contains("+"):
				spec["fakes"][role] = {"block": job.get_slice("+", 1)}
	for role: String in Formations.ELIGIBLE:
		if not spec["routes"].has(role) and not spec["blocks"].has(role):
			spec["blocks"][role] = _usual_block(role, at, spec)
	return spec


## What a man does who is not sent anywhere: a back takes the edge the tight
## end does not, a man on the end of the line takes his own, and a wide man
## blocks whoever is over him.
static func _usual_block(role: String, at: Dictionary, spec: Dictionary) -> Dictionary:
	if ActionPass.in_backfield(role, at):
		var way := signf((at[role] as Vector2).x)
		if way == 0.0:
			way = 1.0 if spec["routes"].has("Y") else -1.0
		return {"block": "edge", "way": int(way)}
	if RouteLibrary.is_attached(role, at):
		return {"block": "edge", "way": 0}
	return {"block": "stalk", "way": 0}
