class_name ChargersPlaybook
extends RefCounted
## The 1983 San Diego Chargers offense, Don Coryell's: two backs, two wide men
## and a tight end, a number for every route, and a short list of runs.
##
## A pass is three digits, a protection and two more digits. The three are the
## routes of the split end, the tight end and the flanker. On most of the sheets
## they are read across the drawing from right to left, so with the tight end on
## the right the flanker's comes first. A letter in front is the man to look for
## first. A wide man's numbers are 1 a slant, 2 a quick out, 3 a quick post, 4
## a deep out that comes back to the sideline, 5 a hook, 6 the corner, 7 in, 8
## take off and 9 the post. A man next to the ball runs 1 over the ball, 2 a
## short out and 3 all the way across.
##
## The color is the protection: in Red the backs block first and go out if
## nobody comes, in Green and White they go at once, and in Black they stay.
## Lee and Ray leave one back in. The two digits after it are the backs'
## routes, the halfback's first: 0 flare, 1 check down, 2 flat, 3 circle, 5
## hook, 6 flag and 8 up. 50 to 57 in front of a pass is a run faked first, and
## the numbers in the 70s and 90s are short names to call a pass by at the line.
##
## A run is the back's digit and the hole's: 2 is the left back, 3 the one
## behind the quarterback, 4 the right back and 1 the quarterback; even holes
## are on the right. From the I it is the hole alone. The book draws its runs
## against several fronts; the blocking here is the one against a 4-3.
##
## The book's men are the game's: X, Y and Z, with A as H and B as RB. The tight
## end is always on the right here, so what the book draws the other way round
## is turned.
##
## A row is the name, which of the formation's line-ups it is run from (0 is
## the formation as the designer has it), what the quarterback does, the jobs,
## the page of the PDF it is on, and the words on the card. For a run the
## second part is the type, the carrier, the track, the hole (negative on the
## left) and what the quarterback does afterwards or whom he may pitch to, and
## every job is a block with "@" the hole, "/" whom he wants and "<" or ">" the
## way. For a pass a bare word is a route, with "+" and the fake he makes
## first, and "=" in front of one makes it a block. Whoever is left out of a
## pass blocks.

const NAME := "1983 Chargers"
const PREFIX := "chargers."
const FORMATION := "SD "

## The other line-ups of a formation: who stands somewhere else.
const SPOTS := {
	"I": ["X:-9"],
}

const PLAYS := {
	"Right": [
		["42 Pick", 0, "handoff RB dive 1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:drive H:lead@-1/backer Z:cutoff", 44, "A quick handoff to the fullback between the center and the right guard. H drives into the same gap on the other side, and the line blocks man on man."],
		["22 Iso", 0, "handoff H dive 1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:drive RB:lead@2/backer Z:cutoff", 46, "The fullback takes the linebacker by himself and H cuts off his block, wherever it opens."],
		["26 Strait", 0, "handoff H stretch 3", "X:cutoff LT:climb/backer LG:scoop/line C:climb/backer> RG:cut/line RT:climb/backer Y:reach RB:lead@5/db Z:run_off", 47, "To the tight end's side. He hooks his man in, the fullback goes round him for the support, and H takes the ball deep and picks his hole."],
		["47 Lock", 0, "handoff RB stretch -4 boot", "X:crack/backer LT:climb/backer LG:drive C:down> RG:pull@-4 RT:climb/backer Y:scoop/line H:lead@-4/line Z:cutoff", 48, "The fullback around the weak side. H blocks the end, the split end cracks back and the right guard pulls to lead, as the quarterback rolls the other way."],
		["28 Sweep", 0, "toss H sweep 5", "X:cutoff LT:scoop LG:scoop/line C:climb/backer> RG:cut/line RT:pull@5/backer Y:reach RB:lead@5/db Z:run_off", 49, "A toss to H around the tight end. The line reaches and the fullback leads him to the corner."],
		["19 Lead Option", 0, "qb_run QB sweep -5 pitch=RB", "X:crack/backer LT:climb/backer LG:drive C:climb/backer RG:scoop/line RT:climb/backer Y:scoop/line H:arc/db< Z:cutoff", 50, "The quarterback goes at the end on the weak side and keeps it or pitches to the fullback. H leads outside and the split end cracks back."],
		["45 Draw", 0, "draw RB dive 1", "X:run_off LT:draw LG:draw C:draw RG:draw RT:draw Y:scoop/line H:lead@-3/backer Z:run_off", 80, "Everybody shows pass. The fullback waits for the ball and runs up the middle, and H goes up to the linebacker on the weak side."],
		["90 Z Quick Screen", 0, "quick 1", "X:fat_post Z:margie H:flat_left RB:flat_left Y:=screen> RG:=screen> RT:=screen>", 60, "The flanker takes two steps, comes back and gets the ball at once. The tight end and the right side of the line go out in front of him."],
		["91 121 Green 66", 0, "drop 1", "X:slant Y:out_8 Z:slant H:corner RB:corner", 61, "Both wide men slant in where the linebackers were: the backs run up and out to the flags, and the tight end breaks out."],
		["92 X 202 Black", 0, "quick 1", "X:out_8 Y:waggle Z:out_8", 62, "A quick out on each side, thrown off three steps. The tight end clears on a long diagonal, and both backs stay in."],
		["93 X 313 White 00", 0, "quick 1", "X:deep_post Y:mid_spot Z:deep_post H:swing_left RB:swing_right", 65, "A quick post on each side off three steps. The backs flare to pull the cover wide, and the tight end turns in over the ball."],
		["94 X or Y 454 Red Check 55", 0, "drop 1", "X:comeback Y:hook_14 Z:comeback H:hook_left RB:hook_right", 63, "The wide men drive deep and come back to the sidelines, with the tight end hooking between them. The backs block first and then hook."],
		["95 Y 868 Red B Check 2", 0, "drop 1", "X:go Y:corner Z:go H:=edge< RB:slide_right", 64, "The wide men take off and the tight end breaks for the corner under the flanker. The fullback checks his man and goes to the flat."],
		["97 Y or Z 778 Red Check 22", 0, "drop 1", "X:go Y:in_12 Z:in_15 H:slide_left RB:slide_right", 66, "The tight end and the flanker both break in, one behind the other, and the split end takes off. The backs check and go to the flats."],
		["98 X 898 Red Check 00", 0, "drop 1", "X:go Y:skinny_post Z:go H:slide_left RB:slide_right", 67, "Three men deep: the wide men up the sidelines and the tight end up the middle. The backs check their men and then get out."],
		["99 X 929 Red Check 35", 0, "drop 1", "X:fat_post Y:flat Z:fat_post H:angle RB:hook_right", 68, "A post on each side, thrown away from the free safety. If the corners roll up, H is open circling into the middle."],
		["B Delay 858 Green 81", 0, "drop 1", "X:go Y:hook_14 Z:go H:go RB:hook_right", 69, "Everybody clears out deep and the tight end hooks. The fullback blocks, then slips out under them, and the ball is for him."],
		["Y Slow 419 Green 66", 0, "drop 1", "X:fat_post Y:mid_spot+sell Z:comeback H:corner RB:corner", 70, "The tight end blocks for two counts and then goes out over the ball. The backs take the linebackers away to the flags."],
		["51 Y 719 A Swing and Go", 0, "drop 1 RB", "X:in_15 Y:drag Z:fat_post H:fly_left RB:=middle", 78, "Fakes the draw to the fullback. The tight end drags across to the weak side, and H swings wide and turns up the sideline."],
		["57 Y 739", 0, "drop -1 RB", "X:fat_post Y:crosser Z:in_15 H:flat_left RB:=edge<", 79, "Fakes Lock to the weak side. The tight end goes all the way across behind the linebackers who chase it, over H in the flat."],
		["58 Safety Blitz", 0, "drop 1", "X:go Z:go Y:=edge H:=edge< RB:=edge>", 43, "Called at the line against a safety blitz. Everybody else blocks, and the two wide men take off."],
		["59 Safety Blitz", 0, "drop 1", "X:fat_post Z:fat_post Y:=edge H:=edge< RB:=edge<", 43, "Called at the line against a safety blitz. Everybody else blocks, with the fullback on the weak side, and the two wide men run posts."],
		["A Screen Left", 0, "drop 1", "X:go Y:hook_14 Z:go H:screen_left RB:slide_right LG:=screen< C:=screen< RG:=screen<", 81, "The quarterback drops deep and lets them come. H blocks for two counts and slips out to the left behind the guards and the center."],
		["B Screen Right", 0, "drop 1", "X:go Y:hook_14 Z:go H:slide_left RB:screen_right LG:=screen> C:=screen> RG:=screen>", 81, "The same screen on the other side. H checks and goes out to the left, and the fullback blocks and slips out to the right behind the guards and the center."],
	],
	"I": [
		["2 Pick", 0, "handoff RB dive 1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:drive H:lead@-1/backer Z:cutoff", 44, "The fullback hits the gap to the right of the center before anybody can move. H goes into the gap to the left of him."],
		["3 Pick", 0, "handoff RB dive -1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:scoop/line H:lead@1/backer Z:cutoff", 44, "The fullback hits the gap to the left of the center, and H goes into the gap to the right of him."],
		["2 Iso", 0, "handoff H dive 1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:drive RB:lead@2/backer Z:cutoff", 46, "The fullback leads through on the linebacker and H runs off his block."],
		["6 Strait", 0, "handoff H stretch 3", "X:cutoff LT:climb/backer LG:scoop/line C:climb/backer> RG:cut/line RT:climb/backer Y:reach RB:lead@5/db Z:run_off", 47, "To the tight end's side. He hooks his man in and the fullback goes round him for the support. H takes the ball deep and picks his hole."],
		["7 Lock", 0, "handoff H stretch -4 boot", "X:crack/backer LT:climb/backer LG:drive C:down> RG:pull@-4 RT:climb/backer Y:scoop/line RB:lead@-4/line Z:cutoff", 48, "Around the weak side. The fullback blocks the end, the split end cracks back and the right guard pulls to lead, as the quarterback rolls the other way."],
		["8 Sweep", 0, "toss H sweep 5", "X:cutoff LT:scoop LG:scoop/line C:climb/backer> RG:cut/line RT:pull@5/backer Y:reach RB:lead@5/db Z:run_off", 49, "A toss to H around the tight end, with the fullback ahead of him on the corner."],
		["9 Lead Option", 0, "qb_run QB sweep -5 pitch=H", "X:crack/backer LT:climb/backer LG:drive C:climb/backer RG:scoop/line RT:climb/backer Y:scoop/line RB:arc/db< Z:cutoff", 50, "The quarterback goes at the end on the weak side and keeps it or pitches to H. The fullback leads and the split end cracks back."],
		["5 Draw", 0, "draw RB dive 1", "X:run_off LT:draw LG:draw C:draw RG:draw RT:draw Y:scoop/line H:lead@-3/backer Z:run_off", 80, "Everybody shows pass. The fullback waits for the ball and runs up the middle, and H goes up to the linebacker on the weak side."],
		["52 Y 818", 0, "quick 1 H", "X:go Y:slant Z:go H:=middle RB:=middle>", 42, "Called at the line. The backs fake Iso, and the tight end looks for the ball at once behind the linebackers who step up."],
		["54 Y 719", 0, "drop 1 H", "X:fat_post Y:drag Z:in_15 H:mid_spot RB:=edge>", 76, "Fakes the draw to H. The tight end drags under the linebackers, with the flanker breaking in behind him and H as the outlet over the ball."],
		["54 Roll X 388", 1, "sprint 1 H", "X:deep_cross Y:go Z:go H:=middle> RB:=edge>", 77, "Fakes the draw and rolls right. The split end lines up close and comes all the way across into the space the other two clear."],
	],
	"Pro": [
		["32 Pick", 0, "handoff RB dive 1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:drive H:lead@-1/backer Z:cutoff", 44, "The fullback straight ahead, just to the right of the center, with H in the gap on the other side."],
		["28 Sweep", 0, "toss H sweep 5", "X:cutoff LT:scoop LG:scoop/line C:climb/backer> RG:cut/line RT:pull@5/backer Y:reach RB:lead@5/db Z:run_off", 49, "A toss to H, who comes across from the weak side and follows the fullback around the tight end."],
		["35 Draw", 0, "draw RB dive 1", "X:run_off LT:draw LG:draw C:draw RG:draw RT:draw Y:scoop/line H:lead@-3/backer Z:run_off", 80, "Everybody shows pass. The fullback waits for the ball and runs up the middle, and H goes up to the linebacker on the weak side."],
	],
	"Strong": [
		["33 Pick", 0, "handoff RB dive -1", "X:cutoff LT:climb/backer LG:drive C:climb/backer RG:drive RT:climb/backer Y:scoop/line H:lead@1/backer Z:cutoff", 44, "The fullback straight ahead, just to the left of the center, with H in the gap on the other side."],
		["47 Lock", 0, "handoff H stretch -4 boot", "X:crack/backer LT:climb/backer LG:drive C:down> RG:pull@-4 RT:climb/backer Y:scoop/line RB:lead@-4/line Z:cutoff", 48, "H goes from the strong side all the way around the weak one. The fullback blocks the end and the right guard pulls to lead."],
	],
	"Slot": [
		["169 X 696 Red Check 22", 0, "drop 1", "X:corner Y:corner Z:fat_post H:slide_left RB:slide_right", 71, "The slot man runs the post between two corner routes. The backs check their men and go to the flats."],
		["186 X 866 Red Check 22", 0, "drop 1", "X:go Y:corner Z:corner H:slide_left RB:slide_right", 72, "The split end takes off and the slot man breaks for the corner under him, over H in the flat. The tight end does the same on his side."],
	],
	"Goal Line": [
		["30 Wedge Dive", 0, "handoff RB dive 1", "X:wedge LT:wedge LG:wedge C:wedge RG:wedge RT:wedge Y:wedge H:lead@-3/line Z:run_off", 82, "The whole line wedges in and the fullback runs in behind it, a step to the right of the center. H takes the first man off the left side."],
		["Pass Sprint Left X 47 A 2", 0, "sprint -1", "X:out_12 Z:in_10 H:flat_left RB:=edge< Y:=edge LT:=fire< LG:=fire< C:=fire< RG:=fire< RT:=fire<", 83, "The quarterback sprints left behind the fullback, with the split end breaking out deep and H in the flat under him. He may run it in."],
	],
	"Gun": [
		["74 454 Ray", 0, "drop 1", "X:comeback H:hook_14 Y:hook_14 Z:comeback RB:=middle C:=drop", 73, "The wide men drive deep and come back to the sidelines, and the two slot men hook inside them."],
		["78 888 Ray", 0, "drop 1", "X:go H:go Y:go Z:go RB:=middle C:=drop", 74, "All four receivers go straight up the field."],
		["79 929 Ray", 0, "drop 1", "X:fat_post H:flat Y:flat Z:fat_post RB:=middle C:=drop", 75, "A post on each side, with the slot man breaking out short underneath it."],
	],
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for full: String in Formations.CHARGERS:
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
	var at := Formations.chargers(FORMATION + formation)
	if i == 0:
		return at
	for one: String in (SPOTS[formation][i - 1] as String).split(" "):
		var w := one.split(":")
		at[w[0]] = Vector2(float(w[1]), float(w[2]) if w.size() > 2 else Formations.LINE_Y)
	return at


static func _run_spec(row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var run := {"type": w[0], "carrier": w[1], "track": w[2], "gap": int(w[3]), "after": ""}
	var option := {}
	if w.size() > 4 and w[4].begins_with("pitch="):
		option = {"kind": "pitch", "read": "edge_left" if int(w[3]) < 0 else "edge_right", "pitch": w[4].trim_prefix("pitch=")}
	elif w.size() > 4:
		run["after"] = w[4]
	var blocks := {}
	for one: String in (row[3] as String).split(" ", false):
		blocks[one.get_slice(":", 0)] = _job(one.get_slice(":", 1))
	return {"run": run, "blocks": blocks, "option": option, "routes": {}, "motion": {}}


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
