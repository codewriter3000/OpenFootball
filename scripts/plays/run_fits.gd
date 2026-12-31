class_name RunFits
extends RefCounted
## Run fits: what each defender is answerable for when the offense runs.
##
## Every gap the offense's line presents has to be somebody's, and on each
## side somebody has to turn a run back inside. Who that is depends only on
## where the eleven stand, what each was sent to do against the pass, and
## where the offense has its tight end and its receivers. Nothing here knows
## a man by his name or a call by its name, and nothing here knows about a
## match: the same line-up always gets the same answer.
##
## A fit is a dictionary:
##   kind   a Kind: what he does against a run
##   gap    the gap he owns (RushFront's numbers, negative on the offense's
##          left), or 0. For a FORCE man it is the outside gap he closes when
##          nobody on the line has it; for a FOLD man the gap he falls back into
##   gap2   a second gap: the other one of a man who plays two, or the gap a
##          FORCE man falls back into when the run goes away from him
##   side   the side he works on: -1 the offense's left, 1 its right, 0 both
##   take   a Take: how he meets a blocker who comes for him
##   then   the Kind he turns into once his first job is done: a man in
##          coverage who becomes the force when his receiver blocks
##   away   the Kind he plays when the run goes to the other side
##   src    "auto" worked out here, "user" chosen for him in the call, "stunt"
##          from a stunt or a blitz laid over it
##   cls    a Cls: where he lines up
##   key    the receiver he watches first, for a man who has one, or ""
##
## A fit that is saved with a call is the short form {"kind", "gap", "take"}
## with the names in KIND_NAMES and TAKE_NAMES (see `saved` and `from_saved`).

enum Kind { NONE, GAP, TWO_GAP, FORCE, FOLD, CUTBACK, BCR, ALLEY, DEEP, MAN_FIRST }
## DENT takes a blocker square. SPILL takes his inside half, so the run has to
## bounce outside to the man waiting there. BOX takes his outside half and
## turns the run back in.
enum Take { DENT, SPILL, BOX }
## LINE is up on the ball, BOX off it behind the line, OVERHANG outside the
## box and inside the widest receiver, WIDE out over a receiver, DEEP behind
## everybody.
enum Cls { LINE, BOX, OVERHANG, WIDE, DEEP }

## The names a fit is saved under, in the order of Kind after NONE.
const KIND_NAMES := ["gap", "two_gap", "force", "fold", "cutback", "bcr", "alley", "deep", "man_first"]
const TAKE_NAMES := ["spill", "box", "dent"]
const TAKE_BY_NAME := {"dent": Take.DENT, "spill": Take.SPILL, "box": Take.BOX}

static var FIT_BOX_DEPTH := 6.5  # no deeper than this,
static var FIT_BOX_PAD := 2.0    # and no further outside the offense's end man than this, he is in the box
static var LINE_PAD := 3.5       # a man up on the ball this far outside the end man is still part of the front
static var DEEP_FROM := 9.0      # deeper than this he is a deep man
static var WIDE_OVER := 3.0      # less than this far inside the widest receiver, he is out over him
static var WIDE_DEPTH := 10.5    # and no deeper than this
static var SQUAT_DEPTH := 6.5    # a man out wide no deeper than this, with a short zone, is up to stop the run
static var QUARTERS_DEPTH := 14.0  # a safety with a deep quarter no deeper than this still comes up to be the force
static var MIDDLE := 1.0         # a man behind the front this close to the ball belongs to neither side
static var INTERIOR_X := 3.6     # the line from tackle to tackle
static var OVER_CENTER := 0.35   # this close to the ball a man is head up on the center
static var STRENGTH_MIN_X := 2.8  # a receiver counts toward a side only outside the tackles
static var LEAN_MIN := 0.5       # how far the front has to lean to say which way it is set
static var D_GAP_OUT := 0.9      # the D gap is this far outside the tight end
static var ALLEY_REACH := 9.0    # a safety this near an open gap comes down to fill it
static var FOLD_REACH := 6.0     # a man with no gap of his own falls back into one this near
static var FORCE_REACH := 6.0    # a force man this near the outside gap closes it himself
static var FOLD_BACK_REACH := 9.0  # and falls back into an open gap this near when the run goes away
static var FLOW_REACH := 4.5     # a man who goes where the back goes gets to a gap this far along the line
## What it costs to leave a gap with nobody in it, when there are not enough
## men in the box to go round: the nearer the ball the worse, and worse on the
## strong side, where most runs go. OPEN_COST is so much more than any walk to
## a gap that no gap is left open while a man is free to take it.
static var OPEN_COST := 20.0
static var LETTER_COST := {1: 3.0, 2: 2.5, 3: 1.5, 4: 0.5}
static var STRONG_COST := 2.5
static var SHARE_COST := 1.0     # a gap a lineman playing two already has: only a man right behind it takes it
static var HINT := 0.05          # how much nearer the gap his technique is named for counts as
static var SENT := 0.5           # and the gap a man who comes if his back stays in is sent through
static var BACK_COST := 0.25     # a man covering the back is the last to be given a gap of two as near,
static var CROSS_COST := 4.0     # and nobody is sent across the path of a teammate who is coming

const TEMPLATE := {
	"kind": Kind.NONE, "gap": 0, "gap2": 0, "side": 0, "take": Take.DENT,
	"then": Kind.NONE, "away": Kind.NONE, "src": "auto", "cls": Cls.BOX, "key": "",
}


# ------------------------------------------------------------------ names

## The name a kind is saved under: "gap" for Kind.GAP. "" for NONE.
static func kind_name(kind: int) -> String:
	if kind <= Kind.NONE or kind > KIND_NAMES.size():
		return ""
	return KIND_NAMES[kind - 1]


## The kind a saved name means, or Kind.NONE for one this version does not know.
static func kind_from(name: Variant) -> int:
	if not name is String:
		return Kind.NONE
	return KIND_NAMES.find(name) + 1


static func take_name(take: int) -> String:
	for name: String in TAKE_BY_NAME:
		if int(TAKE_BY_NAME[name]) == take:
			return name
	return ""


## The take a saved name means, or -1 for one this version does not know.
static func take_from(name: Variant) -> int:
	if not name is String or not TAKE_BY_NAME.has(name):
		return -1
	return int(TAKE_BY_NAME[name])


## The kind of a fit in either form: worked out here or saved with a call.
static func kind_of(fit: Dictionary) -> int:
	var k: Variant = fit.get("kind", Kind.NONE)
	if k is String:
		return kind_from(k)
	return int(k) if (k is int or k is float) else Kind.NONE


static func take_of(fit: Dictionary) -> int:
	var t: Variant = fit.get("take", Take.DENT)
	if t is String:
		return maxi(take_from(t), Take.DENT)
	return int(t) if (t is int or t is float) else Take.DENT


## A fit as it is saved with a call: {"kind", "gap", "take"}. A fit of no
## kind saves as nothing.
static func saved(fit: Dictionary) -> Dictionary:
	var kind := kind_of(fit)
	if kind == Kind.NONE:
		return {}
	var gap := int(fit.get("gap", 0))
	if gap == 0:
		gap = int(fit.get("side", 0))
	return {"kind": kind_name(kind), "gap": gap, "take": take_name(take_of(fit))}


## A saved fit as it is played by a man who stands at `at`. For a fit that has
## no gap, the saved "gap" only says which side: with none he works the side he
## stands on. A man told to play two gaps has the one named and the next one
## out; over the center he has both A gaps. Empty for a kind this version does
## not know, or a gap fit that names no gap.
static func from_saved(raw: Dictionary, at: Vector2 = Vector2.ZERO, off_positions: Dictionary = {}) -> Dictionary:
	var kind := kind_of(raw)
	if kind == Kind.NONE:
		return {}
	var fit := TEMPLATE.duplicate()
	var named: Variant = raw.get("gap", 0)
	var gap := int(named) if (named is int or named is float) else 0
	fit["kind"] = kind
	fit["take"] = take_of(raw)
	if kind == Kind.GAP or kind == Kind.TWO_GAP:
		if gap == 0:
			return {}
		fit["gap"] = gap
		fit["side"] = signi(gap)
		if kind == Kind.TWO_GAP:
			fit["gap2"] = _second_gap(gap, at, off_positions)
			if fit["gap2"] == -gap:
				fit["side"] = 0
	else:
		fit["side"] = signi(gap) if gap != 0 else _side_of_x(at.x, 0.0)
	return fit


## A fit on the other side of the ball: the same job in the gap across from it.
static func mirror_fit(f: Dictionary) -> Dictionary:
	var out := f.duplicate(true)
	for key: String in ["gap", "gap2", "side"]:
		if out.has(key):
			out[key] = -int(out[key])
	return out


## "B gap left", "Force right, box", "Cutback": a fit in a few words, for a
## menu or a label. Left and right are as the offense sees them.
static func describe(fit: Dictionary) -> String:
	var kind := kind_of(fit)
	var gap := int(fit.get("gap", 0))
	var gap2 := int(fit.get("gap2", 0))
	var side := int(fit.get("side", signi(gap)))
	var how := ""
	match take_of(fit):
		Take.SPILL: how = ", spill"
		Take.BOX: how = ", box"
	var after := ""
	if kind_name(int(fit.get("then", Kind.NONE))) != "":
		after = ", then %s" % _kind_word(int(fit["then"])).to_lower()
	match kind:
		Kind.GAP:
			return "%s%s" % [_gap_words(gap), how]
		Kind.TWO_GAP:
			if gap2 == -gap and absi(gap) == 1:
				return "Both A gaps%s" % how
			if gap2 == 0 or absi(gap2) >= RushFront.LETTERS.size() or absi(gap) >= RushFront.LETTERS.size():
				return "%s%s" % [_gap_words(gap), how]
			if signi(gap) != signi(gap2):
				return "%s and %s%s" % [_gap_words(gap), _gap_words(gap2), how]
			return "%s and %s gaps %s%s" % [RushFront.LETTERS[mini(absi(gap), absi(gap2))], RushFront.LETTERS[maxi(absi(gap), absi(gap2))], _side_word(signi(gap)), how]
		Kind.FORCE:
			return "Force%s%s" % ["" if side == 0 else " " + _side_word(side), how]
		Kind.FOLD:
			return "Fold" if gap == 0 else "Fold, %s" % _gap_words(gap)
		Kind.NONE:
			return ""
	return "%s%s" % [_kind_word(kind), after]


static func _kind_word(kind: int) -> String:
	match kind:
		Kind.GAP: return "Gap"
		Kind.TWO_GAP: return "Two gaps"
		Kind.FORCE: return "Force"
		Kind.FOLD: return "Fold"
		Kind.CUTBACK: return "Cutback"
		Kind.BCR: return "Backside contain"
		Kind.ALLEY: return "Alley"
		Kind.DEEP: return "Deep"
		Kind.MAN_FIRST: return "Man first"
	return ""


static func _side_word(side: int) -> String:
	if side == 0:
		return ""
	return "left" if side < 0 else "right"


## "B gap left".
static func _gap_words(gap: int) -> String:
	if gap == 0:
		return "Gap"
	if absi(gap) >= RushFront.LETTERS.size():
		return "Outside %s" % _side_word(signi(gap))
	return "%s gap %s" % [RushFront.LETTERS[absi(gap)], _side_word(signi(gap))]


## "the B gap on the left", for a warning.
static func _gap_text(gap: int) -> String:
	if absi(gap) >= RushFront.LETTERS.size() or gap == 0:
		return "the outside on the %s" % _side_word(signi(gap))
	return "the %s gap on the %s" % [RushFront.LETTERS[absi(gap)], _side_word(signi(gap))]


# ------------------------------------------------------------------ the offense's line-up

## The offense's strong side: 1 for its right, -1 for its left, 0 when neither
## is. It is the side with a tight end on the line; with one on both sides or
## on neither, the side with more receivers outside the tackles.
static func strength(off_positions: Dictionary) -> int:
	var left := RushFront.has_tight_end(-1.0, off_positions)
	var right := RushFront.has_tight_end(1.0, off_positions)
	if left != right:
		return 1 if right else -1
	var lean := 0
	for role: String in Formations.ELIGIBLE:
		if off_positions.has(role):
			var x: float = (off_positions[role] as Vector2).x
			if absf(x) > STRENGTH_MIN_X:
				lean += 1 if x > 0.0 else -1
	return signi(lean)


## The gaps this line-up really has, from the offense's left to its right: A,
## B and C on both sides, and a D gap outside a tight end wherever there is
## one. A second tight end, on the other side, gives that side its D gap too.
static func gaps(off_positions: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for side: int in [-1, 1]:
		var most := RushFront.OUTSIDE_GAP if RushFront.has_tight_end(float(side), off_positions) else RushFront.EDGE_GAP
		for n in range(1, most + 1):
			out.append(side * n)
	out.sort()
	return out


## How far from the ball a gap is, in yards to the offense's right. Given the
## offense's line-up, the D gap goes with the tight end wherever he really is.
## The gap outside everybody (RushFront.WIDE_GAP) has a place too.
static func gap_x(gap: int, off_positions: Dictionary = {}) -> float:
	if absi(gap) == RushFront.OUTSIDE_GAP and not off_positions.is_empty():
		var te := RushFront.tight_end_x(signf(gap), off_positions)
		if te > 0.0:
			return signf(gap) * (te + D_GAP_OUT)
	if gap == 0:
		return 0.0
	return RushFront.gap_x(gap)


## The outside gap on one side of a list of gaps (`gaps`), or 0 with none there.
static func edge_gap(real: Array, side: int) -> int:
	var most := 0
	for g: int in real:
		if g * side > most * side:
			most = g
	return most


## How far out the offense's last man on the line is on one side: the tight
## end, or with none the tackle.
static func _end_x(side: int, off_positions: Dictionary) -> float:
	var te := RushFront.tight_end_x(float(side), off_positions)
	if te > 0.0:
		return te
	var out := 2.8
	for role: String in FC.OL_ROLES:
		if off_positions.has(role):
			out = maxf(out, (off_positions[role] as Vector2).x * side)
	return out


## The receivers on one side, the widest first: everybody split out from the
## formation, and a tight end on the line. A back is not one.
static func receivers(side: int, off_positions: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for role: String in Formations.ELIGIBLE:
		if not off_positions.has(role):
			continue
		var v: Vector2 = off_positions[role]
		if v.x * side > 0.0 and (absf(v.x) > Formations.ATTACHED_X or Formations.on_line(v)):
			out.append(role)
	out.sort_custom(func(a: String, b: String) -> bool:
		return absf((off_positions[a] as Vector2).x) > absf((off_positions[b] as Vector2).x))
	return out


## How far out the widest receiver split from the formation is on one side, or
## 0 with nobody split out there.
static func _widest_x(side: int, off_positions: Dictionary) -> float:
	var widest := 0.0
	for role: String in Formations.ELIGIBLE:
		if off_positions.has(role):
			var x: float = (off_positions[role] as Vector2).x * side
			if x > Formations.ATTACHED_X:
				widest = maxf(widest, x)
	return widest


## True for a man who is split out from the formation.
static func _is_split(role: String, off_positions: Dictionary) -> bool:
	return off_positions.has(role) and absf((off_positions[role] as Vector2).x) > Formations.ATTACHED_X


## True for a man in the backfield: close to the ball and off the line.
static func _is_back(role: String, off_positions: Dictionary) -> bool:
	if not off_positions.has(role):
		return false
	var v: Vector2 = off_positions[role]
	return absf(v.x) <= Formations.ATTACHED_X and not Formations.on_line(v)


# ------------------------------------------------------------------ the defense's line-up

## Where a man lines up, as a Cls.
static func classify(at: Vector2, off_positions: Dictionary) -> int:
	var side := -1 if at.x < 0.0 else 1
	var x := absf(at.x)
	var end := _end_x(side, off_positions)
	if at.y <= RushFront.ON_LINE and x <= end + LINE_PAD + 0.05:
		return Cls.LINE
	if at.y <= FIT_BOX_DEPTH and x <= end + FIT_BOX_PAD + 0.05:
		return Cls.BOX
	var widest := _widest_x(side, off_positions)
	if widest > 0.0 and x > widest - WIDE_OVER and at.y <= WIDE_DEPTH:
		return Cls.WIDE
	return Cls.OVERHANG if at.y <= DEEP_FROM else Cls.DEEP


## What the coverage is, counted from the jobs and never read from a name:
##   deep    how many men have a deep zone with no floor to it
##   hole    how many have a deep zone that stops (the middle hole of a Tampa 2)
##   under   how many have a short zone
##   man     how many cover a man
##   rush    how many rush
##   deep_roles  the deep men, from the offense's left to its right
##   family  "cover_0", "cover_1", "cover_2", "cover_2_man", "cover_3" or
##           "cover_4": the usual name for that many deep, with men or zones
##           under them
static func shell(spots: Dictionary, jobs: Dictionary) -> Dictionary:
	var out := {"deep": 0, "hole": 0, "under": 0, "man": 0, "rush": 0, "deep_roles": [], "family": ""}
	var deep: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if not jobs.has(role) or not spots.has(role):
			continue
		var job: Dictionary = jobs[role]
		match String(job.get("type", "")):
			"rush":
				out["rush"] += 1
			"man":
				out["man"] += 1
			"zone":
				if _is_deep_zone(job):
					deep.append(role)
				elif job.get("deep", false):
					out["hole"] += 1
				else:
					out["under"] += 1
	deep.sort_custom(func(a: String, b: String) -> bool: return _left_to_right(spots[a], spots[b]))
	out["deep"] = deep.size()
	out["deep_roles"] = deep
	var men: bool = int(out["man"]) > int(out["under"]) + int(out["hole"])
	match deep.size():
		0: out["family"] = "cover_0"
		1: out["family"] = "cover_1" if men else "cover_3"
		2: out["family"] = "cover_2_man" if men else "cover_2"
		3: out["family"] = "cover_3"
		_: out["family"] = "cover_4"
	return out


## A deep zone with no floor: a half, a third or a quarter of the field. The
## middle hole of a Tampa 2 stops, so the man in it is no deep safety.
static func _is_deep_zone(job: Dictionary) -> bool:
	return job.get("type", "") == "zone" and job.get("deep", false) and not job.has("max_depth")


## The side the fits call strong. It is the offense's strong side; when the
## offense has none, the side the front itself leans to, then the side its
## back stands on, and with nothing at all to go by, its right.
static func strong_side(spots: Dictionary, off_positions: Dictionary) -> int:
	var s := strength(off_positions)
	if s != 0:
		return s
	var lean := 0.0
	for role: String in FC.DEF_ROLES:
		if spots.has(role) and classify(spots[role], off_positions) <= Cls.BOX:
			lean += (spots[role] as Vector2).x
	if absf(lean) > LEAN_MIN:
		return 1 if lean > 0.0 else -1
	var deepest := 0.0
	var back_x := 0.0
	for role: String in Formations.ELIGIBLE:
		if _is_back(role, off_positions):
			var v: Vector2 = off_positions[role]
			if v.y < deepest and absf(v.x) > 0.01:
				deepest = v.y
				back_x = v.x
	if back_x != 0.0:
		return 1 if back_x > 0.0 else -1
	return 1


# ------------------------------------------------------------------ who has what

## A run fit for every defender: role -> fit.
##
## `spots` is where the eleven stand against this offense (DefPlayData.resolve,
## or where they really are), `jobs` what each was sent to do (a call's
## `assign`, with any stunt already laid over it), `off_positions` where the
## offense stands, and `overrides` the fits picked by hand for the call
## (role -> the saved form). Nothing given is changed.
##
## In order:
##  - a fit picked by hand is his, whatever it does to the others;
##  - every rusher has the gap he rushes (RushFront.assign). On a stunt the
##    man who goes first has the gap he is sent to and the man who comes round
##    has the one his partner lined up in, so the two have only traded;
##  - a man up on the line who drops out of the rush has no gap (FOLD); any
##    other man on the line plays the gap of the technique he stands in;
##  - a man head up on a blocker plays the gap either side of him when the
##    line has three men or fewer from tackle to tackle, and a man head up on
##    the center always does unless a teammate on the line has an A gap;
##  - behind them, the widest man with a short zone outside the box is the
##    FORCE on his side, and anybody else out there fills the ALLEY inside
##    him. A man covering a split receiver stays with him (MAN_FIRST) and the
##    widest of those is the force once his man blocks, on a side with no
##    other. Of the deep men, the outside two stay DEEP and the safeties
##    between them come up: with four deep each is the force on his side;
##  - a man in the box who covers a tight end has the gap outside him when
##    nobody up front does. The other men in the box take the gaps that are
##    left, each the nearest he can without crossing a teammate. With too few
##    men the gap left over is the one that costs least (see OPEN_COST); with
##    too many, the spare man on the weak side is a FOLD player and one on the
##    strong side has the CUTBACK;
##  - a man who covers the back takes a gap that is still open, and otherwise
##    has the cutback;
##  - a gap still open goes to a safety near enough to come down into it, else
##    to a man who can only fall back into it or play it along with his own,
##    and `check` calls that soft;
##  - the last man on each side boxes a block when nobody is outside him to
##    force, and spills it when somebody is; he stays home for the boot, the
##    counter and the reverse (BCR) when the run goes away.
static func assign(spots: Dictionary, jobs: Dictionary, off_positions: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var strong := strong_side(spots, off_positions)
	var real := gaps(off_positions)
	var roles: Array[String] = []
	var cls := {}
	for role: String in FC.DEF_ROLES:
		if spots.has(role):
			roles.append(role)
			cls[role] = classify(spots[role], off_positions)
	var fits := {}
	var chose_take := {}

	# Picked by hand.
	for role: String in roles:
		if not overrides.get(role) is Dictionary:
			continue
		var f := from_saved(overrides[role], spots[role], off_positions)
		if f.is_empty():
			continue
		f["src"] = "user"
		f["cls"] = cls[role]
		fits[role] = f
		if take_from((overrides[role] as Dictionary).get("take")) >= 0:
			chose_take[role] = true

	# The rushers, and the rest of the men up on the line.
	var front := RushFront.assign(spots, jobs, off_positions)
	for role: String in roles:
		if fits.has(role) or not front.has(role):
			continue
		var job: Dictionary = jobs[role]
		var gap := int(front[role]["gap"])
		var src := "auto"
		if job.get("stunt") is Dictionary:
			src = "stunt"
			var behind := String(job["stunt"].get("behind", ""))
			if String(job["stunt"].get("job", "")) == "loop" and spots.has(behind):
				var lined := _lined_up_gap(spots[behind], off_positions, strong)
				if lined != 0:
					var last := edge_gap(real, signi(lined))
					gap = lined if absi(lined) <= absi(last) else last
		fits[role] = _fit(Kind.GAP, gap, signi(gap), cls[role], src)
	var standing: Array[String] = []
	for role: String in roles:
		if fits.has(role) or cls[role] != Cls.LINE:
			continue
		var job: Dictionary = jobs.get(role, {})
		if _covers_split(job, off_positions):
			continue
		if job.get("dropper", false):
			fits[role] = _fit(Kind.FOLD, 0, _side_of_x((spots[role] as Vector2).x, 0.0), Cls.LINE, "stunt")
		else:
			standing.append(role)
	var interior := 0
	for role: String in roles:
		var on_it: bool = cls[role] == Cls.LINE and (standing.has(role) or (fits.has(role) and fits[role]["kind"] == Kind.GAP))
		if on_it and absf((spots[role] as Vector2).x) <= INTERIOR_X:
			interior += 1
	_play_two_gaps(fits, spots, off_positions, strong, interior)
	standing.sort_custom(func(a: String, b: String) -> bool: return _inside_first(spots[a], spots[b]))
	for role: String in standing:
		var want := _lined_up_gap(spots[role], off_positions, strong)
		var gap := _free_gap_near(fits, real, want, spots[role], off_positions)
		fits[role] = _fit(Kind.GAP, gap, signi(gap), Cls.LINE, "auto")
	_play_two_gaps(fits, spots, off_positions, strong, interior)

	# Everybody behind the front who is not in the box.
	var box: Array[String] = []
	var backs: Array[String] = []
	var under: Array[String] = []
	var deep: Array[String] = []
	for role: String in roles:
		var job: Dictionary = jobs.get(role, {})
		var type := String(job.get("type", ""))
		var target := String(job.get("target", ""))
		var c: int = cls[role]
		if fits.has(role):
			# A deep man whose fit is already settled still counts as one of
			# the deep men when the others are sorted out.
			if _is_deep_zone(job) and c > Cls.BOX:
				deep.append(role)
			continue
		if type == "man" and _is_split(target, off_positions):
			var f := _fit(Kind.MAN_FIRST, 0, _side_of_x((off_positions[target] as Vector2).x, 0.0), c, "auto")
			f["key"] = target
			fits[role] = f
		elif type == "man" and _is_back(target, off_positions) and c != Cls.LINE:
			if c == Cls.WIDE or c == Cls.DEEP:
				var f := _fit(Kind.MAN_FIRST, 0, _side_of_x((spots[role] as Vector2).x, MIDDLE), c, "auto")
				f["key"] = target
				f["then"] = Kind.ALLEY
				fits[role] = f
			else:
				backs.append(role)
		elif c == Cls.BOX:
			box.append(role)
		elif _is_deep_zone(job):
			deep.append(role)
		else:
			under.append(role)
	_fit_the_deep(fits, deep, spots, cls, off_positions)
	_fit_the_edges(fits, under, spots, cls, off_positions)
	_late_force(fits, off_positions)
	_close_the_edge(fits, real, spots, off_positions)

	# The box, and whoever has the back.
	_fit_off_the_tight_end(fits, box, cls, real, spots, jobs, off_positions)
	var spare := _fill_gaps(fits, box, backs, cls, real, spots, jobs, off_positions, strong)
	for role: String in spare:
		var x: float = (spots[role] as Vector2).x
		if backs.has(role):
			fits[role] = _fit(Kind.CUTBACK, 0, _side_of_x(x, MIDDLE), cls[role], "auto")
		else:
			fits[role] = _fit(Kind.FOLD if x * strong < 0.0 else Kind.CUTBACK, 0, _side_of_x(x, 0.0), cls[role], "auto")
	for role: String in box + backs:
		if jobs.get(role, {}).get("stunt") is Dictionary:
			fits[role]["src"] = "stunt"
		if backs.has(role):
			fits[role]["key"] = String(jobs[role].get("target", ""))

	_cover_what_is_left(fits, real, spots, jobs, off_positions, strong)
	_set_takes(fits, real, spots, chose_take)

	var out := {}
	for role: String in roles:
		out[role] = fits[role] if fits.has(role) else _fit(Kind.NONE, 0, 0, cls[role], "auto")
	return out


static func _fit(kind: int, gap: int, side: int, cls: int, src: String) -> Dictionary:
	var f := TEMPLATE.duplicate()
	f["kind"] = kind
	f["gap"] = gap
	f["side"] = side
	f["cls"] = cls
	f["src"] = src
	return f


## -1 or 1 for the side of the ball a man stands on, and 0 within `middle` of it.
static func _side_of_x(x: float, middle: float) -> int:
	if absf(x) < middle or x == 0.0:
		return 0
	return -1 if x < 0.0 else 1


## Sorts men from the offense's left to its right. Of two as far out, the
## deeper counts as the wider one, on either side: the man nearer the line is
## the one who comes up.
static func _left_to_right(a: Vector2, b: Vector2) -> bool:
	if a.x != b.x:
		return a.x < b.x
	return a.y > b.y if a.x < 0.0 else a.y < b.y


## Sorts the nearer man to the ball first, and of two as near, the shallower.
static func _inside_first(a: Vector2, b: Vector2) -> bool:
	if absf(a.x) != absf(b.x):
		return absf(a.x) < absf(b.x)
	return a.y < b.y


## True for a man covering a receiver who is split out: he goes where that
## man goes, wherever he lines up.
static func _covers_split(job: Dictionary, off_positions: Dictionary) -> bool:
	return job.get("type", "") == "man" and _is_split(String(job.get("target", "")), off_positions)


## The gap a man standing here on the line plays: the one his technique is
## named for, on the side he stands on. Head up on the center it is the strong
## side's A gap. A man outside the tackle on a side with no tight end is given
## the D gap all the same: it is not there, and `_free_gap_near` says what he
## does about that. 0 for a man off the line.
static func _lined_up_gap(at: Vector2, off_positions: Dictionary, strong: int) -> int:
	var tech := RushFront.technique(at, off_positions)
	if tech == "":
		return 0
	var side := float(strong) if absf(at.x) < 0.01 else signf(at.x)
	return RushFront.default_gap(tech, side, true)


## The gap a man on the line takes when he does not rush. It is the one he
## wants if no teammate has it to himself. A man who wants a gap further out
## than the offense has takes the last one it does have, and if a teammate has
## that he is simply outside everybody, with the gap he wanted. Anybody else
## takes the nearest gap nobody has, and with none of those the one he wants.
static func _free_gap_near(fits: Dictionary, real: Array, want: int, at: Vector2, off_positions: Dictionary) -> int:
	var edge := edge_gap(real, signi(want))
	if want != 0 and absi(want) > absi(edge):
		return edge if _cover(fits, edge) < 2 else want
	if want != 0 and _cover(fits, want) < 2:
		return want
	var best := want
	var best_d := INF
	for g: int in real:
		if _cover(fits, g) == 2:
			continue
		var d := absf(at.x - gap_x(g, off_positions))
		if d < best_d - 0.001:
			best_d = d
			best = g
	return best


## A man head up on a blocker has the gap on either side of him: the inside
## one is `gap` and the outside one `gap2`; over the center they are the two A
## gaps. He plays both only where the front is built for it: `interior` is
## how many men it has on the line from tackle to tackle. A man on a stunt or
## with a fit picked by hand is left alone.
static func _play_two_gaps(fits: Dictionary, spots: Dictionary, off_positions: Dictionary, strong: int, interior: int) -> void:
	for role: String in FC.DEF_ROLES:
		if not fits.has(role):
			continue
		var f: Dictionary = fits[role]
		if f["cls"] != Cls.LINE or f["kind"] != Kind.GAP or f["src"] != "auto":
			continue
		var at: Vector2 = spots[role]
		var tech := RushFront.technique(at, off_positions)
		if tech not in RushFront.TWO_GAP:
			continue
		if tech == "0":
			if _line_has(fits, role, 1) or _line_has(fits, role, -1):
				continue
			var first: int = f["gap"] if absi(f["gap"]) == 1 else strong
			f["kind"] = Kind.TWO_GAP
			f["gap"] = first
			f["gap2"] = -first
			f["side"] = 0
		elif interior <= 3:
			var side := -1 if at.x < 0.0 else 1
			var inside := int(RushFront.TECH_GAP[tech])
			var outside := inside + 1
			if outside > RushFront.EDGE_GAP and not RushFront.has_tight_end(float(side), off_positions):
				continue
			f["kind"] = Kind.TWO_GAP
			f["gap"] = side * inside
			f["gap2"] = side * outside
			f["side"] = side


## True when a man on the line other than `but` has this gap to himself.
static func _line_has(fits: Dictionary, but: String, gap: int) -> bool:
	for role: String in fits:
		var f: Dictionary = fits[role]
		if role != but and f["cls"] == Cls.LINE and f["kind"] == Kind.GAP and f["gap"] == gap:
			return true
	return false


## The second gap of a man told by hand to play two: the next one out, or the
## other A gap for a man over the center.
static func _second_gap(gap: int, at: Vector2, off_positions: Dictionary) -> int:
	if absi(gap) == 1 and absf(at.x) < OVER_CENTER:
		return -gap
	var out := gap + signi(gap)
	if absi(out) > RushFront.OUTSIDE_GAP or (absi(out) == RushFront.OUTSIDE_GAP and not off_positions.is_empty() and not RushFront.has_tight_end(signf(gap), off_positions)):
		out = gap - signi(gap)
		if out == 0:
			out = -gap
	return out


## The deep men. With four or more the outside two are the corners: each
## stays with the widest receiver on his side until that man blocks, then
## stays deep. The safeties between them come up into the alley and are the
## force, and have the cutback when the run goes the other way. With three
## deep the outside two stay deep and the middle one fills the alley; with
## two, or one, they fill the alley, but a man out over a receiver never does:
## he stays deep. A man who already has a fit keeps it.
static func _fit_the_deep(fits: Dictionary, deep: Array[String], spots: Dictionary, cls: Dictionary, off_positions: Dictionary) -> void:
	var men := deep.duplicate()
	men.sort_custom(func(a: String, b: String) -> bool: return _left_to_right(spots[a], spots[b]))
	var n := men.size()
	for i in n:
		var role: String = men[i]
		if fits.has(role):
			continue
		var at: Vector2 = spots[role]
		var outer: bool = n >= 3 and (i == 0 or i == n - 1)
		var side := _side_of_x(at.x, MIDDLE)
		var f := _fit(Kind.DEEP, 0, side, cls[role], "auto")
		var out_there: Array[String] = []
		if side != 0:
			out_there = receivers(side, off_positions)
		if outer:
			if n >= 4 and cls[role] == Cls.WIDE and not out_there.is_empty():
				f["kind"] = Kind.MAN_FIRST
				f["then"] = Kind.DEEP
				f["key"] = out_there[0]
		elif n >= 4:
			if at.y <= QUARTERS_DEPTH:
				f["kind"] = Kind.ALLEY
				f["then"] = Kind.FORCE
				f["away"] = Kind.CUTBACK
				if out_there.size() >= 2:
					f["key"] = out_there[1]
		elif cls[role] != Cls.WIDE:
			f["kind"] = Kind.ALLEY
			if n == 2 and not out_there.is_empty():
				f["key"] = out_there[0]
		fits[role] = f


## Everybody else behind the front and outside the box. On each side the
## widest of them who stands outside the box, up where he can get to a run,
## is the FORCE: he turns it back in, and falls back inside when it goes away
## from him (a corner out wide stays where he is). A man still further off the
## ball out there is the force late. Anybody else fills the alley inside him.
static func _fit_the_edges(fits: Dictionary, under: Array[String], spots: Dictionary, cls: Dictionary, off_positions: Dictionary) -> void:
	for role: String in under:
		var at: Vector2 = spots[role]
		fits[role] = _fit(Kind.ALLEY, 0, _side_of_x(at.x, MIDDLE), cls[role], "auto")
	for side: int in [-1, 1]:
		if _has_force(fits, side):
			continue
		var edge := _end_x(side, off_positions) + FIT_BOX_PAD
		var best := ""
		var late := ""
		for role: String in under:
			var at: Vector2 = spots[role]
			if at.x * side <= edge or cls[role] == Cls.DEEP:
				continue
			var up: bool = cls[role] == Cls.OVERHANG or at.y <= SQUAT_DEPTH
			if up:
				if best == "" or absf(at.x) > absf((spots[best] as Vector2).x):
					best = role
			elif late == "" or absf(at.x) > absf((spots[late] as Vector2).x):
				late = role
		if best != "":
			var f: Dictionary = fits[best]
			f["kind"] = Kind.FORCE
			f["side"] = side
			f["take"] = Take.BOX
			if cls[best] != Cls.WIDE:
				f["away"] = Kind.FOLD
		elif late != "":
			fits[late]["then"] = Kind.FORCE
			fits[late]["side"] = side


## True when somebody on this side is the force from the snap.
static func _has_force(fits: Dictionary, side: int) -> bool:
	for role: String in fits:
		if fits[role]["kind"] == Kind.FORCE and fits[role]["side"] == side:
			return true
	return false


## True when somebody on this side becomes the force once his first job is done.
static func _has_late_force(fits: Dictionary, side: int) -> bool:
	for role: String in fits:
		if fits[role]["then"] == Kind.FORCE and fits[role]["side"] == side:
			return true
	return false


## The men who cover a receiver split out from the formation. On a side with
## no force, the one on the widest receiver is the force once his man blocks.
## Anybody inside him fills the alley when his own man blocks, and a man
## outside a force who is already there stays deep.
static func _late_force(fits: Dictionary, off_positions: Dictionary) -> void:
	for side: int in [-1, 1]:
		var widest := ""
		var widest_x := 0.0
		for role: String in FC.DEF_ROLES:
			if not fits.has(role):
				continue
			var f: Dictionary = fits[role]
			if f["kind"] != Kind.MAN_FIRST or f["src"] != "auto" or f["then"] != Kind.NONE or f["side"] != side:
				continue
			var x := absf((off_positions[f["key"]] as Vector2).x)
			f["then"] = Kind.ALLEY
			if x > widest_x:
				widest_x = x
				widest = role
		if widest == "":
			continue
		if _has_force(fits, side) or _has_late_force(fits, side):
			fits[widest]["then"] = Kind.DEEP
		else:
			fits[widest]["then"] = Kind.FORCE


## A force man who stands near the outside gap on his side closes it himself
## when nobody up front has it.
static func _close_the_edge(fits: Dictionary, real: Array, spots: Dictionary, off_positions: Dictionary) -> void:
	for side: int in [-1, 1]:
		var edge := edge_gap(real, side)
		if edge == 0 or _cover(fits, edge) > 0:
			continue
		for role: String in FC.DEF_ROLES:
			if not fits.has(role):
				continue
			var f: Dictionary = fits[role]
			if f["kind"] == Kind.FORCE and f["side"] == side and f["gap"] == 0 and absf((spots[role] as Vector2).x - gap_x(edge, off_positions)) <= FORCE_REACH:
				f["gap"] = edge
				break


## A man in the box who covers a tight end stands right over him and goes
## where his block goes. When nobody up front has the gap outside that tight
## end, it is his, and he is taken out of `box`.
static func _fit_off_the_tight_end(fits: Dictionary, box: Array[String], cls: Dictionary, real: Array, spots: Dictionary, jobs: Dictionary, off_positions: Dictionary) -> void:
	for side: int in [-1, 1]:
		var edge := edge_gap(real, side)
		if absi(edge) != RushFront.OUTSIDE_GAP or _cover(fits, edge) > 0:
			continue
		var his := ""
		for role: String in box:
			var job: Dictionary = jobs.get(role, {})
			var target := String(job.get("target", ""))
			if job.get("type", "") != "man" or not off_positions.has(target):
				continue
			var v: Vector2 = off_positions[target]
			if v.x * side <= 0.0 or not Formations.on_line(v) or absf(v.x) > Formations.ATTACHED_X:
				continue
			if his == "" or absf((spots[role] as Vector2).x - v.x) < absf((spots[his] as Vector2).x - v.x):
				his = role
		if his != "":
			fits[his] = _fit(Kind.GAP, edge, side, cls[his], "auto")
			fits[his]["key"] = String(jobs[his].get("target", ""))
			box.erase(his)


## How well a gap is looked after so far: 2 when a man has it as his own, 1
## when only a lineman playing two gaps has it, 0 when nobody has.
static func _cover(fits: Dictionary, gap: int) -> int:
	var best := 0
	for role: String in fits:
		var f: Dictionary = fits[role]
		match int(f["kind"]):
			Kind.GAP, Kind.FORCE:
				if f["gap"] == gap:
					return 2
			Kind.TWO_GAP:
				if f["cls"] == Cls.LINE:
					if f["gap"] == gap or f["gap2"] == gap:
						best = 1
				elif f["gap"] == gap:
					return 2
	return best


## Gives the gaps nobody has yet to the men in the box (`men`) and the men
## who cover a back (`backs`), each the nearest he can take without crossing a
## teammate, and returns the men left without one. When there are more gaps
## than men, the gaps left over are the ones that cost least to leave (see
## OPEN_COST). A gap that a lineman playing two already has is taken only by a
## man standing right behind it. A man equally near two gaps takes the one his
## technique is named for; of two men equally near one gap, the one who covers
## the back is left free to go with him.
static func _fill_gaps(fits: Dictionary, men: Array[String], backs: Array[String], cls: Dictionary, real: Array, spots: Dictionary, jobs: Dictionary, off_positions: Dictionary, strong: int) -> Array[String]:
	var who: Array[String] = men + backs
	if who.is_empty():
		return who
	# Everything is laid out from the weak side to the strong side, so that the
	# same line-up seen in a mirror is filled the same way.
	who.sort_custom(func(a: String, b: String) -> bool:
		var va: Vector2 = spots[a]
		var vb: Vector2 = spots[b]
		if va.x * strong != vb.x * strong:
			return va.x * strong < vb.x * strong
		return va.y < vb.y)
	var open: Array[int] = []
	var price: Array[float] = []
	for g: int in real:
		if _cover(fits, g) < 2:
			open.append(g)
	open.sort_custom(func(a: int, b: int) -> bool: return a * strong < b * strong)
	for g: int in open:
		if _cover(fits, g) == 1:
			price.append(SHARE_COST)
		else:
			price.append(OPEN_COST + _gap_worth(g, strong))
	var m := who.size()
	var n := open.size()
	# best[i][j]: the least it costs to deal with the first i men and the first j gaps.
	var best: Array = []
	var how: Array = []
	for i in m + 1:
		var row: Array[float] = []
		var steps: Array[int] = []
		row.resize(n + 1)
		steps.resize(n + 1)
		best.append(row)
		how.append(steps)
	for j in range(1, n + 1):
		best[0][j] = float(best[0][j - 1]) + price[j - 1]
		how[0][j] = 2
	for i in range(1, m + 1):
		best[i][0] = 0.0
		how[i][0] = 1
		var role: String = who[i - 1]
		for j in range(1, n + 1):
			# 0: he takes this gap. 1: he is left without one. 2: the gap is left.
			var take: float = float(best[i - 1][j - 1]) + _walk(fits, role, backs.has(role), open[j - 1], spots, jobs, off_positions)
			var skip_man: float = best[i - 1][j]
			var skip_gap: float = float(best[i][j - 1]) + price[j - 1]
			var pick := 0
			var cost := take
			if skip_man < cost - 0.0001:
				cost = skip_man
				pick = 1
			if skip_gap < cost - 0.0001:
				cost = skip_gap
				pick = 2
			best[i][j] = cost
			how[i][j] = pick
	var left: Array[String] = []
	var i := m
	var j := n
	while i > 0:
		var pick: int = how[i][j] if j > 0 else 1
		if pick == 0:
			var g: int = open[j - 1]
			fits[who[i - 1]] = _fit(Kind.GAP, g, signi(g), cls[who[i - 1]], "auto")
			i -= 1
			j -= 1
		elif pick == 1:
			left.append(who[i - 1])
			i -= 1
		else:
			j -= 1
	return left


## How much an open gap matters: more the nearer the ball, and more on the
## strong side.
static func _gap_worth(gap: int, strong: int) -> float:
	return float(LETTER_COST.get(absi(gap), 0.0)) + (STRONG_COST if gap * strong > 0 else 0.0)


## What it costs a man to be given a gap: how far along the line it is from
## him, a little less for the gap his technique is named for or the one he is
## sent through, more for a man who covers the back or stands deeper than the
## box, and much more if he would cross a teammate off the ball who is already
## on his way to a gap.
static func _walk(fits: Dictionary, role: String, has_back: bool, gap: int, spots: Dictionary, jobs: Dictionary, off_positions: Dictionary) -> float:
	var at: Vector2 = spots[role]
	var to := gap_x(gap, off_positions)
	var cost := absf(at.x - to)
	var named := _named_gap(at)
	if named != 0 and absi(gap) == named and (gap * at.x > 0.0 or absf(at.x) < 0.01):
		cost -= HINT
	var sent: Variant = jobs.get(role, {}).get("stunt")
	if sent is Dictionary and int(sent.get("gap", 0)) == gap:
		cost -= SENT
	if has_back:
		cost += BACK_COST + maxf(0.0, at.y - FIT_BOX_DEPTH)
	for other: String in fits:
		var f: Dictionary = fits[other]
		if f["kind"] != Kind.GAP or f["cls"] == Cls.LINE or f["gap"] == 0:
			continue
		if (at.x - (spots[other] as Vector2).x) * (to - gap_x(int(f["gap"]), off_positions)) < 0.0:
			cost += CROSS_COST
	return cost


## The gap a linebacker's place is named for, counted out from the ball: 2
## for a man in a 30, behind the B gap. 0 for a man it has no name for.
static func _named_gap(at: Vector2) -> int:
	var tech := RushFront.off_technique(at)
	return int(RushFront.OFF_GAP.get(tech, 0))


## The gaps still open, the dearest first. Each goes to the nearest safety
## who fills the alley and stands near enough to come down into it: he owns
## it. Failing that it is only covered softly: by the nearest man who has no
## gap and can fall back into it, else by a man off the ball who plays it
## along with his own (the man in the next gap over, or the man who covers the
## back and goes where he goes), else by a force man on that side who falls
## back into it when the run goes away from him. Failing all of those it stays
## open.
static func _cover_what_is_left(fits: Dictionary, real: Array, spots: Dictionary, jobs: Dictionary, off_positions: Dictionary, strong: int) -> void:
	var open: Array[int] = []
	for g: int in real:
		if _cover(fits, g) == 0 and _soft_owners(fits, g).is_empty():
			open.append(g)
	open.sort_custom(func(a: int, b: int) -> bool:
		return _gap_worth(a, strong) > _gap_worth(b, strong))
	for g: int in open:
		var at := Vector2(gap_x(g, off_positions), 0.0)
		var role := _nearest(fits, spots, at, ALLEY_REACH, func(f: Dictionary, _r: String) -> bool:
			return f["kind"] == Kind.ALLEY and f["then"] == Kind.NONE and f["src"] == "auto" and f["cls"] != Cls.WIDE)
		if role != "":
			fits[role]["kind"] = Kind.GAP
			fits[role]["gap"] = g
			fits[role]["side"] = signi(g)
			continue
		role = _nearest(fits, spots, at, FOLD_REACH, func(f: Dictionary, _r: String) -> bool:
			return f["kind"] == Kind.FOLD and f["gap"] == 0 and f["src"] != "user")
		if role != "":
			fits[role]["gap"] = g
			fits[role]["side"] = signi(g)
			continue
		role = _nearest(fits, spots, at, INF, func(f: Dictionary, r: String) -> bool:
			if f["kind"] != Kind.GAP or f["cls"] == Cls.LINE or f["src"] == "user" or jobs.get(r, {}).get("type", "") == "rush":
				return false
			return _next_to(int(f["gap"]), g) or (_is_back(String(f["key"]), off_positions) and absf((spots[r] as Vector2).x - at.x) <= FLOW_REACH))
		if role != "":
			fits[role]["kind"] = Kind.TWO_GAP
			fits[role]["gap2"] = g
			if g == -int(fits[role]["gap"]):
				fits[role]["side"] = 0
			continue
		role = _nearest(fits, spots, at, FOLD_BACK_REACH, func(f: Dictionary, _r: String) -> bool:
			return f["kind"] == Kind.FORCE and f["away"] == Kind.FOLD and f["gap2"] == 0 and f["side"] == signi(g))
		if role != "":
			fits[role]["gap2"] = g


## True for two gaps side by side: B and C on one side, or the two A gaps.
static func _next_to(a: int, b: int) -> bool:
	if a == 0 or b == 0:
		return false
	if signi(a) == signi(b):
		return absi(a - b) == 1
	return absi(a) == 1 and absi(b) == 1


## The man nearest to a spot, of those `fair` passes, no further than `reach`.
static func _nearest(fits: Dictionary, spots: Dictionary, at: Vector2, reach: float, fair: Callable) -> String:
	var best := ""
	var best_d := INF
	for role: String in FC.DEF_ROLES:
		if not fits.has(role) or not fair.call(fits[role], role):
			continue
		var d := at.distance_to(spots[role])
		if d <= reach and d < best_d - 0.0001:
			best_d = d
			best = role
	return best


## How each man meets a blocker, and who stays home when the run goes away.
## On each side the man with the outside gap boxes when no force man is out
## there from the snap, and spills when one is: so does a man off the ball
## inside him. He is the one who stays for the boot, the counter and the
## reverse when the run goes the other way. A take picked by hand is kept.
static func _set_takes(fits: Dictionary, real: Array, spots: Dictionary, chose_take: Dictionary) -> void:
	for side: int in [-1, 1]:
		var forced := _has_force(fits, side)
		var last := ""
		var last_on_line := ""
		for role: String in FC.DEF_ROLES:
			if not fits.has(role):
				continue
			var f: Dictionary = fits[role]
			var g := _widest_gap(f, side)
			if g == 0:
				continue
			if f["cls"] != Cls.LINE and f["src"] != "stunt" and forced and not chose_take.has(role):
				f["take"] = Take.SPILL
			if last == "" or _further_out(f, spots[role], fits[last], spots[last], side):
				last = role
			if f["cls"] == Cls.LINE and (last_on_line == "" or _further_out(f, spots[role], fits[last_on_line], spots[last_on_line], side)):
				last_on_line = role
		if last == "":
			continue
		if not chose_take.has(last):
			fits[last]["take"] = Take.SPILL if forced else Take.BOX
		var stays := last_on_line if last_on_line != "" and _widest_gap(fits[last_on_line], side) >= RushFront.EDGE_GAP else last
		if fits[stays]["away"] == Kind.NONE and fits[stays]["src"] != "user":
			fits[stays]["away"] = Kind.BCR


## The outermost gap a man owns on one side, counted out from the ball, or 0
## when he owns none there. A second gap counts only for a man on the line.
static func _widest_gap(f: Dictionary, side: int) -> int:
	if f["kind"] != Kind.GAP and f["kind"] != Kind.TWO_GAP:
		return 0
	var most := 0
	for g: int in [int(f["gap"]), int(f["gap2"]) if f["cls"] == Cls.LINE else 0]:
		if g * side > most:
			most = g * side
	return most


## True when one gap man is further out on a side than another: in a wider
## gap, or in the same one and standing wider.
static func _further_out(a: Dictionary, at_a: Vector2, b: Dictionary, at_b: Vector2, side: int) -> bool:
	var ga := _widest_gap(a, side)
	var gb := _widest_gap(b, side)
	if ga != gb:
		return ga > gb
	return at_a.x * side > at_b.x * side


# ------------------------------------------------------------------ is it sound

## Who has each gap: gap -> {"roles", "firm", "soft", "state"}. `firm` are the
## men who own it, `soft` the men who only get to it late (a man playing two
## from off the ball, a man who falls back into it), `roles` both, and `state`
## is "open" with nobody, "soft" with only soft owners, "double" when two men
## each have it as their one gap, and otherwise "owned". A lineman who plays
## two gaps shares his with whoever else has them: that is no double.
static func gap_state(fits: Dictionary, real: Array) -> Dictionary:
	var out := {}
	for g: int in real:
		var firm: Array[String] = []
		var single := 0
		for role: String in FC.DEF_ROLES:
			if not fits.has(role):
				continue
			var f: Dictionary = fits[role]
			var kind := kind_of(f)
			var gap := int(f.get("gap", 0))
			var gap2 := int(f.get("gap2", 0))
			if (kind == Kind.GAP or kind == Kind.FORCE) and gap == g:
				firm.append(role)
				single += 1
			elif kind == Kind.TWO_GAP and int(f.get("cls", Cls.BOX)) == Cls.LINE and (gap == g or gap2 == g):
				firm.append(role)
			elif kind == Kind.TWO_GAP and gap == g:
				firm.append(role)
				single += 1
		var soft := _soft_owners(fits, g)
		var state := "owned"
		if firm.is_empty():
			state = "open" if soft.is_empty() else "soft"
		elif single >= 2:
			state = "double"
		var all: Array[String] = firm.duplicate()
		all.append_array(soft)
		out[g] = {"roles": all, "firm": firm, "soft": soft, "state": state}
	return out


## The men who only get to a gap late.
static func _soft_owners(fits: Dictionary, gap: int) -> Array[String]:
	var out: Array[String] = []
	for role: String in FC.DEF_ROLES:
		if not fits.has(role):
			continue
		var f: Dictionary = fits[role]
		var kind := kind_of(f)
		if kind == Kind.FOLD and int(f.get("gap", 0)) == gap:
			out.append(role)
		elif kind == Kind.FORCE and int(f.get("gap2", 0)) == gap:
			out.append(role)
		elif kind == Kind.TWO_GAP and int(f.get("cls", Cls.BOX)) != Cls.LINE and int(f.get("gap2", 0)) == gap:
			out.append(role)
	return out


## What is wrong with a set of fits against the gaps the offense presents
## (`gaps`). Each warning is {"type", "gap", "side", "roles", "text"}:
##   open      nobody has this gap
##   double    two men have this gap while another is open, or covered only late
##   soft      this gap is covered only by a man who gets to it late
##   no_force  nobody on this side turns a run back inside: no force man, now
##             or once his first job is done, and no man on the line or in the
##             box boxing the outside gap
##   no_edge   somebody is the force once his first job is done, and until
##             then nobody has the outside of this side
## The text is for the player. None of it stops a call being saved or played.
static func check(fits: Dictionary, real: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var state := gap_state(fits, real)
	var open: Array[int] = []
	for g: int in real:
		if state[g]["state"] == "open":
			open.append(g)
			out.append({"type": "open", "gap": g, "side": signi(g), "roles": [], "text": "Nobody has %s." % _gap_text(g)})
	var wanting: Array[int] = open.duplicate()
	if wanting.is_empty():
		for g: int in real:
			if state[g]["state"] == "soft":
				wanting.append(g)
	if not wanting.is_empty():
		for g: int in real:
			if state[g]["state"] != "double":
				continue
			var near: int = wanting[0]
			for o: int in wanting:
				if absi(o - g) < absi(near - g):
					near = o
			out.append({"type": "double", "gap": g, "side": signi(g), "roles": state[g]["firm"],
				"text": "%s men have %s while %s is %s." % [_count_word((state[g]["firm"] as Array).size()), _gap_text(g), _gap_text(near), "open" if not open.is_empty() else "left to a man who has another job first"]})
	for g: int in real:
		if state[g]["state"] == "soft":
			out.append({"type": "soft", "gap": g, "side": signi(g), "roles": state[g]["soft"],
				"text": "%s is covered only by a man who has another job first." % _capped(_gap_text(g))})
	for side: int in [-1, 1]:
		var force := false
		var late := false
		var boxed := false
		var boxed_close := false
		var edge := edge_gap(real, side)
		for role: String in FC.DEF_ROLES:
			if not fits.has(role):
				continue
			var f: Dictionary = fits[role]
			var kind := kind_of(f)
			var on_side: bool = int(f.get("side", 0)) == side or int(f.get("gap", 0)) * side > 0
			if kind == Kind.FORCE and on_side:
				force = true
			if int(f.get("then", Kind.NONE)) == Kind.FORCE and on_side:
				late = true
			if (kind == Kind.GAP or kind == Kind.TWO_GAP) and take_of(f) == Take.BOX:
				if maxi(int(f.get("gap", 0)) * side, int(f.get("gap2", 0)) * side) >= RushFront.EDGE_GAP:
					boxed = true
					if int(f.get("cls", Cls.BOX)) <= Cls.BOX:
						boxed_close = true
		var where := _side_word(side)
		if not force and not late and not boxed_close:
			out.append({"type": "no_force", "gap": edge, "side": side, "roles": [], "text": "Nobody turns the run back in on the %s." % where})
		elif not force and not boxed:
			out.append({"type": "no_edge", "gap": edge, "side": side, "roles": [], "text": "Nobody has the outside on the %s until a man in coverage comes up." % where})
	return out


static func _capped(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func _count_word(n: int) -> String:
	match n:
		2: return "Two"
		3: return "Three"
		4: return "Four"
	return "%d" % n
