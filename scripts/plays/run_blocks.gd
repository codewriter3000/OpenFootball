class_name RunBlocks
extends RefCounted
## Every block a man can be given on a run, who can be given it, and how it is
## set up. What each one does once the ball is snapped is up to RunScheme.
##
## A job is {"type": "block", "block": id, "way": -1 left, 0 automatic or
## 1 right, "gap": 0 automatic, or a RushFront gap (1 to 4, or 5 for outside,
## negative on the left), "who": a WHO id, "then": a THEN id}.

const LABELS := {
	"drive": "Drive", "zone": "Inside zone", "reach": "Reach", "down": "Down block",
	"out": "Turn out", "scoop": "Scoop", "hinge": "Hinge", "cut": "Cut",
	"double": "Double team", "combo": "Combo", "trap": "Trap", "kick": "Kick out",
	"pull": "Pull and lead", "log": "Log", "fold": "Fold", "climb": "Climb",
	"lead": "Lead", "sift": "Sift across", "arc": "Arc release", "crack": "Crack",
	"stalk": "Stalk", "run_off": "Run him off", "fake": "Fake the run",
	"draw": "Draw set", "leave": "Leave him",
	"gut": "Gut", "wall": "Wall off", "cutoff": "Cut off downfield", "cross": "Cross block",
	"wedge": "Wedge", "fan": "Fan set", "influence": "Influence", "wham": "Wham",
	"fake_dive": "Fake the dive", "fake_sweep": "Fake the sweep",
	"fake_counter": "Fake the counter", "fake_option": "Fake the pitch",
}
const HELP := {
	"drive": "Straight ahead: takes the man over him and moves him off the ball.",
	"zone": "Steps to his gap with the play and takes whoever comes into it.",
	"reach": "Gets across to the outside shoulder of the next man and seals him in.",
	"down": "Takes the man lined up to his inside.",
	"out": "Turns the man outside him away from the hole.",
	"scoop": "Back side: cuts off the man in the next gap toward the play.",
	"hinge": "Back side: steps back and guards the gap somebody pulled out of.",
	"cut": "Goes at his man's legs. Puts him on the ground, or misses him.",
	"double": "Two on one with the man beside him, all the way.",
	"combo": "Two on one to start with, then on to a linebacker.",
	"trap": "Pulls and hits a lineman nobody has blocked.",
	"kick": "Goes along behind the line and knocks the last man outward.",
	"pull": "Goes along behind the line and leads up through the hole.",
	"log": "Goes along behind the line and pins the last man inside.",
	"fold": "Steps round the man beside him and up to a linebacker.",
	"climb": "Lets the line go and goes straight up to a linebacker.",
	"lead": "Goes through the hole first and takes the first man in it.",
	"sift": "Comes across behind the line and kicks out the end on the far side.",
	"arc": "Goes round the end without touching him, to the man behind.",
	"crack": "Comes back inside to hit a linebacker or safety from the side.",
	"stalk": "Stays in front of the man covering him.",
	"run_off": "Runs a deep route to take his man out of the play.",
	"fake": "Takes a fake handoff, then finds somebody to block.",
	"draw": "Sets back as if it were a pass, then blocks the man who comes.",
	"leave": "Lets the nearest lineman come free, and goes up to a linebacker.",
	"gut": "Steps tightly round the tail of the man beside him and up through the hole.",
	"wall": "Pulls through the hole and turns back, to wall off whoever is chasing from inside.",
	"cutoff": "Lets the line go and gets across in front of a safety or corner downfield.",
	"cross": "Goes behind the man beside him to block out, while that man blocks down.",
	"wedge": "Shoulder to shoulder with the others, in toward the middle and straight ahead.",
	"fan": "Sets back and wide as if to pass, and rides his man outside.",
	"influence": "Steps wide to draw the end out, then turns in and walls off a linebacker.",
	"wham": "Comes from the backfield and hits a lineman nobody has blocked.",
	"fake_dive": "Takes a fake straight ahead, then fills the hole he runs into.",
	"fake_sweep": "Takes a fake and carries on round the end, then finds somebody to block.",
	"fake_counter": "Rocks one way, takes a fake coming back, then finds somebody to block.",
	"fake_option": "Runs out wide as if for a pitch, then finds somebody to block.",
}

const LINE := [
	"drive", "zone", "reach", "down", "out", "scoop", "hinge", "cut", "double", "combo",
	"trap", "kick", "pull", "log", "fold", "climb", "draw", "leave",
	"gut", "wall", "cutoff", "cross", "wedge", "fan",
]
const TIGHT := [
	"drive", "zone", "reach", "down", "out", "scoop", "hinge", "cut", "double", "combo",
	"trap", "kick", "pull", "log", "climb", "sift", "arc", "crack", "stalk", "run_off", "draw", "leave",
	"gut", "wall", "cutoff", "cross", "wedge", "fan", "influence",
]
const BACKS := [
	"lead", "kick", "log", "sift", "arc", "cut", "trap", "climb", "stalk", "run_off", "fake", "draw",
	"wall", "cutoff", "influence", "wham", "fake_dive", "fake_sweep", "fake_counter", "fake_option",
]
const WIDE := ["stalk", "crack", "run_off", "cut", "climb", "cutoff"]
## The blocks that begin with a fake: the man runs a path before he looks for
## somebody.
const FAKES := ["fake", "fake_dive", "fake_sweep", "fake_counter", "fake_option"]

const WAYS := {-1: "Left", 0: "Automatic", 1: "Right"}
const GAPS := [-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5]
const WHO := ["auto", "first", "line", "backer", "db"]
const WHO_LABELS := {
	"auto": "Automatic", "first": "First man in the gap", "line": "A lineman",
	"backer": "A linebacker", "db": "A defensive back",
}
const THEN := ["look", "stay", "climb"]
const THEN_LABELS := {"look": "Look for work", "stay": "Stay on him", "climb": "Climb"}
const OUTSIDE := 5
const OUTSIDE_X := 8.0


static func label(id: String) -> String:
	return LABELS.get(id, id)


static func gap_label(gap: int) -> String:
	if gap == 0:
		return "Automatic"
	var side := "Left" if gap < 0 else "Right"
	if absi(gap) == OUTSIDE:
		return "%s outside" % side
	return "%s %s gap" % [side, RushFront.LETTERS[absi(gap)]]


static func gap_x(gap: int) -> float:
	return signf(gap) * OUTSIDE_X if absi(gap) >= OUTSIDE else RushFront.gap_x(gap)


## The blocks a man may be given, from where he is when the ball is snapped.
static func allowed(role: String, spots: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if role in FC.OL_ROLES:
		out.assign(LINE)
	elif not RouteLibrary.is_attached(role, spots):
		out.assign(WIDE)
	elif (spots[role] as Vector2).y < -2.4 or absf((spots[role] as Vector2).x) < 2.8:
		out.assign(BACKS)
	else:
		out.assign(TIGHT)
	return out


## A whole job from a block and whichever settings are not automatic.
static func job(block: String, way: int = 0, gap: int = 0, who: String = "auto", then: String = "look") -> Dictionary:
	return {"type": "block", "block": block, "way": way, "gap": gap, "who": who, "then": then}


## True if this is a job this version of the game knows.
static func is_valid(a: Dictionary) -> bool:
	return LABELS.has(a.get("block", "")) and int(a.get("way", 9)) in WAYS and int(a.get("gap", 99)) in GAPS \
		and a.get("who", "") in WHO and a.get("then", "") in THEN


## The way a block goes when nobody has said: with the play, against it, or in
## or out from where he stands. `toward` is the side the run is going to.
static func way_of(a: Dictionary, x: float, toward: float) -> float:
	if int(a.get("way", 0)) != 0:
		return signf(a["way"])
	match a["block"]:
		"down", "crack", "fold", "wedge", "influence":
			return -signf(x) if absf(x) > 0.3 else toward
		"out", "arc", "cross", "fan":
			return signf(x) if absf(x) > 0.3 else toward
		"hinge":
			return -toward
		"double", "combo":
			# With the man beside him on the play's side, unless that is nobody.
			return toward if absf(x + toward * 1.4) < 3.0 else -toward
	return toward


## The line his block takes on a diagram, in play space, starting from where he
## stands. It shows the idea; the man he ends up on depends on the defense.
static func sketch(a: Dictionary, from: Vector2, aim_x: float) -> Array[Vector2]:
	var toward := 1.0 if aim_x >= 0.0 else -1.0
	var w := way_of(a, from.x, toward)
	var hole := gap_x(a["gap"]) if int(a["gap"]) != 0 else aim_x
	var pts: Array[Vector2] = [from]
	match a["block"]:
		"zone":
			pts.append(from + Vector2(w * 0.9, 1.7))
		"reach", "scoop":
			pts.append(from + Vector2(w * 1.5, 0.6))
			pts.append(from + Vector2(w * 1.7, 1.8))
		"down", "out", "double", "combo", "wedge":
			pts.append(from + Vector2(w * 1.1, 1.4))
			if a["block"] == "combo":
				pts.append(from + Vector2(w * 0.8, 4.2))
		"hinge":
			pts.append(from + Vector2(-w * 0.5, -0.9))
			pts.append(from + Vector2(w * 0.7, -1.5))
		"cross":
			pts.append(Vector2(from.x + w * 0.9, -1.8))
			pts.append(Vector2(from.x + w * 2.6, 0.7))
		"wham":
			pts.append(Vector2(hole, -1.6))
			pts.append(Vector2(hole, 0.6))
		"gut":
			pts.append(Vector2(from.x + w * 0.9, -1.8))
			pts.append(Vector2(hole, -1.0))
			pts.append(Vector2(hole, 3.6))
		"wall":
			if from.y > -2.4:
				pts.append(Vector2(from.x + w * 0.8, -2.5))
			pts.append(Vector2(hole, -1.6))
			pts.append(Vector2(hole, 2.0))
			pts.append(Vector2(hole - w * 1.2, 3.6))
		"cutoff":
			pts.append(from + Vector2(w * 1.0, 2.0))
			pts.append(from + Vector2(w * 4.0, 9.0))
		"influence":
			pts.append(from + Vector2(-w * 1.1, 0.5))
			pts.append(from + Vector2(w * 0.9, 3.6))
		"fan":
			pts.append(from + Vector2(w * 0.8, -1.1))
		"trap":
			pts.append(Vector2(from.x + w * 0.8, -2.0))
			pts.append(Vector2(from.x + w * 3.0, 0.6))
		"kick", "log", "sift":
			var end := w * 5.0
			pts.append(Vector2(from.x + w * 0.8, minf(from.y, -2.2)))
			pts.append(Vector2(end - w * 1.8, -1.7))
			pts.append(Vector2(end, 0.7) if a["block"] != "log" else Vector2(end + w * 1.4, 0.7))
		"pull", "lead":
			if from.y > -2.4:
				pts.append(Vector2(from.x + w * 0.8, -2.3))
			pts.append(Vector2(hole, -1.4))
			pts.append(Vector2(hole, 3.6))
		"fold":
			pts.append(Vector2(from.x + w * 1.2, -1.9))
			pts.append(Vector2(from.x + w * 1.7, 3.6))
		"climb", "leave":
			pts.append(Vector2(from.x + w * 0.5, 4.2))
		"arc":
			pts.append(Vector2(w * maxf(absf(from.x) + 1.8, 6.4), -0.2))
			pts.append(Vector2(w * maxf(absf(from.x) + 1.8, 6.6), 4.2))
		"crack":
			pts.append(Vector2(lerpf(from.x, w * -5.0, 0.6), 3.6))
		"draw":
			pts.append(from + Vector2(0.0, -1.3))
		_:
			pts.append(from + Vector2(0.0, 2.0))
	return pts
