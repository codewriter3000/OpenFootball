class_name Formations
extends RefCounted
## Offensive formations in play space. Seven players are on the line
## (y = LINE_Y); everyone else is at least a yard deeper.
##
## Receiver roles keep the same side in every formation so defensive
## matchups can refer to them by name:
##   X  split end, left      H  slot, left
##   Z  flanker, right       Y  tight end / slot, right

const LINE_Y := -0.7
const OFF_Y := -1.6

# Limits for formations made in the designer.
const MAX_X := 22.0          # still in bounds with the ball on either hash
const MAX_DEPTH := -8.5
const QB_MIN_Y := -7.0
const QB_MAX_Y := -1.8       # under centre
const MIN_GAP := 1.0
const ATTACHED_X := 5.5      # this close to the ball he is part of the line or backfield
## The men each formation is run with, where they are not the usual ones (see
## Personnel).
const PERSONNEL := {
	"Ace": "12", "I-Form": "21",
	"Wing-T Right": "31", "Wing-T Left": "31",
	"Wing-T Spread Right": "31", "Wing-T Spread Left": "31",
	"Wing-T Split Right": "31", "Wing-T Split Left": "31",
	"Wing-T Slot Right": "31", "Wing-T Slot Left": "31",
	"Wing-T Tight Right": "31", "Wing-T Tight Left": "31",
	"Wing-T I Right": "31", "Wing-T I Left": "31",
	"Wing-T Pro Right": "31", "Wing-T Pro Left": "31",
	"Tiger": "00", "Quads": "10", "Quads Trips": "10", "Tech": "12", "Tech Twins": "12",
	"Slot": "20", "Regular": "21", "Over": "21", "Flex": "21",
	"AZ Bunch": "12", "AZ Fax": "12", "AZ Trey": "12", "AZ Wk": "21", "AZ Str": "21",
	"AZ Deuce": "12", "AZ Duo": "10", "AZ Firm": "12", "AZ Over": "12", "AZ Toy": "10",
	"AZ I": "21", "AZ Duke": "10", "AZ Trump": "10",
	"DAL I": "21", "DAL Weak": "21", "DAL Strong": "21", "DAL Slot": "21", "DAL Off": "21", "DAL Wk Over": "21",
	"DAL Wide": "20", "DAL Flood": "12", "DAL Trump": "12", "DAL On": "12", "DAL Box": "12", "DAL Goal Line": "23",
	"DAL Spread": "10",
	"PHI Red": "21", "PHI Brown": "21", "PHI Blue": "21", "PHI I": "21", "PHI Slot": "21", "PHI Twin Split": "21",
	"PHI Ace": "21", "PHI Ace Slot": "21", "PHI Double": "12", "PHI Dual": "10",
	"GB Red": "21", "GB Brown": "21", "GB Green": "21", "GB Goal Line": "21",
	"SD Right": "21", "SD I": "21", "SD Pro": "21", "SD Strong": "21", "SD Slot": "21", "SD Goal Line": "21", "SD Gun": "21",
}
## The formations that came later. A play saved before a file said whose
## formation it was in cannot have meant one of these.
const LATER := [
	"Ace", "I-Form",
	"Wing-T Right", "Wing-T Left",
	"Wing-T Spread Right", "Wing-T Spread Left",
	"Wing-T Split Right", "Wing-T Split Left",
	"Wing-T Slot Right", "Wing-T Slot Left",
	"Wing-T Tight Right", "Wing-T Tight Left",
	"Wing-T I Right", "Wing-T I Left",
	"Wing-T Pro Right", "Wing-T Pro Left",
	"Tiger", "Quads", "Quads Trips", "Bandit", "B Over", "B Trips",
	"Tech", "Tech Twins", "Slot", "Regular", "Over", "Flex",
	"AZ Trips", "AZ Dice", "AZ Bunch", "AZ Trouble", "AZ Empty", "AZ Fax", "AZ Trey", "AZ Wk",
	"AZ Str", "AZ Dbl", "AZ Trout", "AZ Deuce", "AZ Duo", "AZ Firm", "AZ Box", "AZ Tix",
	"AZ Flip", "AZ Tex", "AZ Pro", "AZ Over", "AZ Toy", "AZ I", "AZ Duke", "AZ Troy", "AZ Fred",
	"AZ Trump", "AZ Doc", "AZ Wing",
	"DAL I", "DAL Weak", "DAL Strong", "DAL Slot", "DAL Out", "DAL Out Slot", "DAL Flood", "DAL Trump", "DAL On", "DAL Half",
	"DAL Box", "DAL Off", "DAL Wide", "DAL Wk Over", "DAL Goal Line", "DAL Spread", "DAL Trips", "DAL Jet", "DAL Empty",
	"PHI Red", "PHI Brown", "PHI Blue", "PHI I", "PHI Slot", "PHI Twin Split", "PHI Ace", "PHI Ace Slot",
	"PHI Duce", "PHI Double", "PHI Dual",
	"GB Red", "GB Brown", "GB Green", "GB Goal Line",
	"SD Right", "SD I", "SD Pro", "SD Strong", "SD Slot", "SD Goal Line", "SD Gun",
]
## Formations that are part of another one now: the old name ->
## the one it is in, and the men a play made in the old one keeps.
const MERGED := {"Spread": ["Shotgun", "10"]}
const ELIGIBLE := ["X", "H", "Z", "Y", "RB"]


static func _line() -> Dictionary:
	return {
		"LT": Vector2(-2.8, LINE_Y),
		"LG": Vector2(-1.4, LINE_Y),
		"C": Vector2(0.0, LINE_Y),
		"RG": Vector2(1.4, LINE_Y),
		"RT": Vector2(2.8, LINE_Y),
	}


## QB under centre, one back, tight end right, three wide.
static func singleback() -> Dictionary:
	var f := _line()
	f["Y"] = Vector2(4.3, LINE_Y)
	f["X"] = Vector2(-18.0, LINE_Y)
	f["H"] = Vector2(-10.0, OFF_Y)
	f["Z"] = Vector2(17.0, OFF_Y)
	f["QB"] = Vector2(0.0, -1.8)
	f["RB"] = Vector2(0.0, -6.5)
	return f


## QB five yards deep, back beside him, two receivers each side.
static func shotgun() -> Dictionary:
	var f := _line()
	f["X"] = Vector2(-18.0, LINE_Y)
	f["Z"] = Vector2(18.0, LINE_Y)
	f["H"] = Vector2(-9.0, OFF_Y)
	f["Y"] = Vector2(9.0, OFF_Y)
	f["QB"] = Vector2(0.0, -5.0)
	f["RB"] = Vector2(1.8, -5.0)
	return f


## Under centre with a tight end on each side of the line.
static func ace() -> Dictionary:
	var f := singleback()
	f["H"] = Vector2(-4.4, OFF_Y)
	return f


## Under centre with one back in front of the other.
static func i_form() -> Dictionary:
	var f := singleback()
	f["H"] = Vector2(0.0, -4.4)
	f["RB"] = Vector2(0.0, -7.2)
	return f


## Shotgun with four receivers, as wide as the field allows. It is a way to line
## up in Shotgun, not a formation of its own.
static func spread() -> Dictionary:
	var f := shotgun()
	f["X"] = Vector2(-20.0, LINE_Y)
	f["Z"] = Vector2(20.0, LINE_Y)
	f["H"] = Vector2(-11.0, OFF_Y)
	f["Y"] = Vector2(11.0, OFF_Y)
	f["RB"] = Vector2(-1.8, -5.0)
	return f


## Where a new formation made for a grouping starts from (see Personnel): each
## man somewhere his kind of player lines up, and legal as it stands.
static func start(group: String) -> Dictionary:
	var kind := {}
	for role: String in ELIGIBLE:
		kind[role] = Personnel.kind(group, role)
	var f := spread() if kind["Y"] == "WR" else singleback()
	# Somebody has to be on the line at each end: X on the left, and on the
	# right Y, unless Z is split out there and Y is no tight end.
	var ends := ["X", "Y"]
	if kind["X"] != "WR":
		f["X"] = Vector2(-4.3, LINE_Y)
	if kind["Z"] == "WR" and kind["Y"] != "TE":
		ends = ["X", "Z"]
		f["Z"].y = LINE_Y
	# More tight ends stand just outside those: H on the left, Z on the right.
	var wings := {"H": Vector2(-4.4 if kind["X"] == "WR" else -5.4, OFF_Y), "Z": Vector2(5.4, OFF_Y)}
	# The other backs stand in front of the deep one and either side of him.
	var backs: Array[Vector2] = [Vector2(0.0, -4.4), Vector2(2.0, -6.0), Vector2(-2.0, -6.0)]
	for role: String in ["H", "Z", "Y"]:
		if role in ends:
			continue
		if kind[role] == "TE":
			f[role] = wings[role]
		elif kind[role] == "RB":
			f[role] = backs.pop_front()
			f["RB"] = Vector2(0.0, -7.2)
	# With no back the quarterback is in the shotgun, and whoever has the back's
	# place goes where there is room.
	if kind["RB"] != "RB":
		f["QB"] = Vector2(0.0, -5.0)
	if kind["RB"] == "WR":
		f["RB"] = Vector2(10.0 if kind["Y"] == "TE" else -6.0, OFF_Y)
	elif kind["RB"] == "TE":
		f["RB"] = wings["H"] if kind["H"] != "TE" else (wings["Z"] if kind["Z"] != "TE" else Vector2(-2.0, -4.0))
	return f


## The Wing-T, with the wing on the right (`s` = 1) or the left (-1), as
## Delaware lined up in it: the fullback right behind the quarterback, one
## halfback behind the tackle, and the other just outside the end as a wing.
## `kind` is what the call puts in front of the formation's number:
##   ""       the end away from the wing is out wide
##   spread   the end on the wing's side is out wide, the other one is tight
##   split    the end away from the wing is only a few yards out
##   slot     the end on the wing's side is a little way out, the wing inside him
##   tight    both ends are tight
##   i        as spread, with the halfback behind the fullback
##   pro      the wing goes out wide as well
static func wing_t(s: float, kind: String = "") -> Dictionary:
	var f := _line()
	var near := "Y" if s > 0.0 else "X"       # the end on the wing's side
	var far := "X" if s > 0.0 else "Y"
	var wing := "Z" if s > 0.0 else "H"
	var half := "H" if s > 0.0 else "Z"
	f[near] = Vector2(s * 4.3, LINE_Y)
	f[far] = Vector2(-s * 13.0, LINE_Y)
	f[wing] = Vector2(s * 5.4, OFF_Y)
	f[half] = Vector2(-s * 2.6, -4.6)
	f["QB"] = Vector2(0.0, QB_MAX_Y)
	f["RB"] = Vector2(0.0, -4.8)
	match kind:
		"spread", "i":
			f[near] = Vector2(s * 13.0, LINE_Y)
			f[far] = Vector2(-s * 4.3, LINE_Y)
			f[wing] = Vector2(s * 4.2, OFF_Y)
			if kind == "i":
				f[half] = Vector2(0.0, -6.6)
		"split":
			f[far] = Vector2(-s * 7.8, LINE_Y)
		"slot":
			f[near] = Vector2(s * 9.8, LINE_Y)
			f[far] = Vector2(-s * 4.3, LINE_Y)
			f[wing] = Vector2(s * 4.2, OFF_Y)
		"tight":
			f[far] = Vector2(-s * 4.3, LINE_Y)
		"pro":
			f[wing] = Vector2(s * 12.0, OFF_Y)
	return f


## The name each of them goes by, in the order they are listed.
const WING_T := {
	"Wing-T Right": [1.0, ""], "Wing-T Left": [-1.0, ""],
	"Wing-T Spread Right": [1.0, "spread"], "Wing-T Spread Left": [-1.0, "spread"],
	"Wing-T Split Right": [1.0, "split"], "Wing-T Split Left": [-1.0, "split"],
	"Wing-T Slot Right": [1.0, "slot"], "Wing-T Slot Left": [-1.0, "slot"],
	"Wing-T Tight Right": [1.0, "tight"], "Wing-T Tight Left": [-1.0, "tight"],
	"Wing-T I Right": [1.0, "i"], "Wing-T I Left": [-1.0, "i"],
	"Wing-T Pro Right": [1.0, "pro"], "Wing-T Pro Left": [-1.0, "pro"],
}


## Where Florida lined up in 2000. Its book names a formation for who is on the
## field and which side the extra receiver is on:
##   Tiger               five receivers and nobody in the backfield
##   Quads, Quads Trips  four receivers, two and two or three on one side
##   Bandit, B Over, B Trips  three receivers and a tight end; the two together
##                       are away from him, all three are, or two are on his side
##   Tech, Tech Twins    two tight ends
##   Slot                three receivers and two backs
##   Regular, Over, Flex  two receivers, a tight end and two backs; Over has both
##                       receivers on the left, Flex the tight end out in the slot
const FLORIDA := {
	"Tiger": {"X": Vector2(-19.0, LINE_Y), "H": Vector2(-9.5, OFF_Y), "Y": Vector2(6.0, OFF_Y), "RB": Vector2(12.0, OFF_Y), "Z": Vector2(19.0, LINE_Y), "QB": Vector2(0.0, -5.0)},
	"Quads": {"X": Vector2(-19.0, LINE_Y), "H": Vector2(-10.0, OFF_Y), "Y": Vector2(10.0, OFF_Y), "Z": Vector2(19.0, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"Quads Trips": {"X": Vector2(-19.0, LINE_Y), "H": Vector2(-13.0, OFF_Y), "Y": Vector2(-7.0, OFF_Y), "Z": Vector2(15.0, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"Bandit": {"X": Vector2(-19.0, LINE_Y), "H": Vector2(-10.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "Z": Vector2(17.0, OFF_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"B Over": {"X": Vector2(-20.0, LINE_Y), "H": Vector2(-13.5, OFF_Y), "Z": Vector2(-7.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"B Trips": {"X": Vector2(-17.0, LINE_Y), "Y": Vector2(4.3, LINE_Y), "H": Vector2(10.5, OFF_Y), "Z": Vector2(19.0, OFF_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"Tech": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-4.4, OFF_Y), "Y": Vector2(4.3, LINE_Y), "Z": Vector2(17.0, OFF_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"Tech Twins": {"X": Vector2(-19.0, LINE_Y), "Z": Vector2(-11.5, OFF_Y), "H": Vector2(-4.4, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"Slot": {"X": Vector2(-19.0, LINE_Y), "H": Vector2(-10.5, OFF_Y), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(-2.0, -5.6), "RB": Vector2(2.0, -5.6), "QB": Vector2(0.0, QB_MAX_Y)},
	"Regular": {"X": Vector2(-17.0, LINE_Y), "Y": Vector2(4.3, LINE_Y), "Z": Vector2(17.0, OFF_Y), "H": Vector2(0.0, -4.4), "RB": Vector2(0.0, -7.2), "QB": Vector2(0.0, QB_MAX_Y)},
	"Over": {"X": Vector2(-19.0, LINE_Y), "Z": Vector2(-10.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "H": Vector2(0.0, -4.4), "RB": Vector2(0.0, -7.2), "QB": Vector2(0.0, QB_MAX_Y)},
	"Flex": {"X": Vector2(-17.0, LINE_Y), "Y": Vector2(9.0, OFF_Y), "Z": Vector2(18.0, LINE_Y), "H": Vector2(0.0, -4.4), "RB": Vector2(0.0, -7.2), "QB": Vector2(0.0, QB_MAX_Y)},
}


## Where the 2016 Cardinals lined up. Their book names a formation for where
## the three receivers and the tight end are, and says which side its strength
## is on: these are all strength right, as it draws most of them. Each has
## "AZ" in front of its name here, since the names are ones anybody might give
## a formation of their own.
##   Trips, Trey, Bunch  three on one side: spread out, tight to the end, or
##                       in a cluster
##   Trouble, Troy, Trout, Trump, Toy  three on one side with two of them
##                       stacked or switched
##   Dice, Deuce, Dbl, Duo, Duke, Doc  two and two
##   Pro, Str, Wk, I, Fax, Firm, Flip, Fred, Wing  two backs, or a second
##                       tight end, and where he sets
##   Box, Tix, Tex       the gun with a back beside the quarterback and the
##                       receivers tight, square or stacked
##   Over                both receivers on the tight end's side
##   Empty               nobody in the backfield
const CARDINALS := {
	"AZ Trips": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(9.0, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Dice": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-8.5, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Bunch": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(4.2, OFF_Y), "Z": Vector2(8.5, OFF_Y), "Y": Vector2(7.0, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Trouble": {"X": Vector2(-15.5, LINE_Y), "H": Vector2(10.5, OFF_Y), "Z": Vector2(9.0, LINE_Y), "Y": Vector2(4.6, OFF_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Empty": {"X": Vector2(-16.5, LINE_Y), "H": Vector2(9.5, OFF_Y), "Z": Vector2(20.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(-7.0, OFF_Y), "QB": Vector2(0.0, -5.0)},
	"AZ Fax": {"X": Vector2(-5.8, LINE_Y), "H": Vector2(5.6, OFF_Y), "Z": Vector2(-7.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Trey": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(5.7, OFF_Y), "Z": Vector2(20.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Wk": {"X": Vector2(-16.0, LINE_Y), "H": Vector2(-2.0, -4.0), "Z": Vector2(20.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Str": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(2.6, -4.0), "Z": Vector2(15.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Dbl": {"X": Vector2(-8.0, LINE_Y), "H": Vector2(-9.5, OFF_Y), "Z": Vector2(16.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Trout": {"X": Vector2(-16.0, LINE_Y), "H": Vector2(20.0, OFF_Y), "Z": Vector2(10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Deuce": {"X": Vector2(-14.5, OFF_Y), "H": Vector2(-4.3, LINE_Y), "Z": Vector2(20.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Duo": {"X": Vector2(-5.1, LINE_Y), "H": Vector2(-6.5, OFF_Y), "Z": Vector2(7.0, OFF_Y), "Y": Vector2(5.3, LINE_Y), "RB": Vector2(2.4, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Firm": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(6.1, OFF_Y), "Z": Vector2(-7.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Box": {"X": Vector2(-7.5, LINE_Y), "H": Vector2(-5.5, OFF_Y), "Z": Vector2(-10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.2, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Tix": {"X": Vector2(-14.5, LINE_Y), "H": Vector2(-8.5, OFF_Y), "Z": Vector2(-10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.4, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Flip": {"X": Vector2(-16.0, LINE_Y), "H": Vector2(16.0, OFF_Y), "Z": Vector2(-5.1, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Tex": {"X": Vector2(-16.0, OFF_Y), "H": Vector2(-9.0, OFF_Y), "Z": Vector2(-7.5, LINE_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Pro": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(6.2, LINE_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(2.6, -5.0), "RB": Vector2(-2.2, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Over": {"X": Vector2(20.0, OFF_Y), "H": Vector2(-4.3, LINE_Y), "Z": Vector2(9.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -6.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Toy": {"X": Vector2(-16.0, LINE_Y), "H": Vector2(5.0, OFF_Y), "Z": Vector2(7.5, LINE_Y), "Y": Vector2(16.0, OFF_Y), "RB": Vector2(-2.6, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ I": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"AZ Duke": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-5.9, OFF_Y), "Z": Vector2(5.1, OFF_Y), "Y": Vector2(4.2, LINE_Y), "RB": Vector2(2.6, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Troy": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(7.5, OFF_Y), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(11.0, OFF_Y), "RB": Vector2(-2.4, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Fred": {"X": Vector2(-8.5, LINE_Y), "H": Vector2(17.0, OFF_Y), "Z": Vector2(-12.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.6, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Trump": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(9.0, LINE_Y), "Z": Vector2(10.5, OFF_Y), "Y": Vector2(5.3, OFF_Y), "RB": Vector2(-1.8, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Doc": {"X": Vector2(-5.4, LINE_Y), "H": Vector2(-16.0, OFF_Y), "Z": Vector2(4.2, LINE_Y), "Y": Vector2(20.0, OFF_Y), "RB": Vector2(-2.4, -5.0), "QB": Vector2(0.0, -5.0)},
	"AZ Wing": {"X": Vector2(-15.5, OFF_Y), "H": Vector2(-9.5, LINE_Y), "Z": Vector2(-6.5, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(5.5, OFF_Y), "QB": Vector2(0.0, -5.0)},
}


## Where the 2006 Cowboys lined up, with the strength on the right. Each has
## "DAL" in front of its name here, since the names are ones anybody might
## give a formation of their own.
##   I, Weak, Strong     two backs, and where the fullback sets
##   Slot, Wk Over       two backs, with both receivers away from the tight end
##   Off, Wide           two backs, with the tight end off the line or split out
##   Out, Out Slot, Half three receivers and a tight end
##   Flood, On, Trump, Box  two tight ends: on a wing, on both sides, or with
##                       one of them split a little
##   Goal Line           three tight ends
##   Spread, Trips, Jet, Empty  the gun
const COWBOYS := {
	"DAL I": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Weak": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.6, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Strong": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(2.6, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Slot": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(-10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Out": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(18.0, OFF_Y), "Z": Vector2(10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Out Slot": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(18.0, OFF_Y), "Z": Vector2(-10.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Flood": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(5.4, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Trump": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(4.3, OFF_Y), "Z": Vector2(10.5, OFF_Y), "Y": Vector2(9.0, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL On": {"X": Vector2(-17.0, OFF_Y), "H": Vector2(-4.3, LINE_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Half": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-9.0, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Box": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(4.5, OFF_Y), "Z": Vector2(8.5, OFF_Y), "Y": Vector2(6.5, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Off": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(4.8, OFF_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Wide": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(10.0, LINE_Y), "Y": Vector2(18.0, OFF_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Wk Over": {"X": Vector2(-9.0, LINE_Y), "H": Vector2(-2.6, -4.5), "Z": Vector2(-17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Goal Line": {"X": Vector2(-4.3, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(5.4, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"DAL Spread": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(17.0, LINE_Y), "Z": Vector2(-9.0, OFF_Y), "Y": Vector2(9.0, OFF_Y), "RB": Vector2(-2.2, -5.0), "QB": Vector2(0.0, -5.0)},
	"DAL Trips": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(18.0, LINE_Y), "Z": Vector2(10.0, OFF_Y), "Y": Vector2(5.3, OFF_Y), "RB": Vector2(-2.2, -5.0), "QB": Vector2(0.0, -5.0)},
	"DAL Jet": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(18.0, OFF_Y), "Z": Vector2(11.0, LINE_Y), "Y": Vector2(6.5, OFF_Y), "RB": Vector2(-2.2, -5.0), "QB": Vector2(0.0, -5.0)},
	"DAL Empty": {"X": Vector2(-9.0, OFF_Y), "H": Vector2(18.0, LINE_Y), "Z": Vector2(11.0, OFF_Y), "Y": Vector2(6.0, OFF_Y), "RB": Vector2(-18.0, LINE_Y), "QB": Vector2(0.0, -5.0)},
}


## Where the 1981 Eagles lined up, with the strength on the right. Each has
## "PHI" in front of its name here. The colors say where the two backs are:
##   Red, Brown, Blue, I   behind the tackles, behind the left tackle and the
##                         quarterback, the same the other way, and in line
##   Slot, Twin Split      two backs, and two men wide to the right: with the
##                         tight end on the other side, and as the inner one
##   Ace, Ace Slot         the halfback up on a wing, outside the left tackle
##                         or outside the tight end
##   Duce, Double, Dual    one back with a man in the slot, two tight ends, or
##                         a slot on both sides
const EAGLES := {
	"PHI Red": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Brown": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Blue": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI I": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -7.0), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Slot": {"X": Vector2(17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(10.0, OFF_Y), "Y": Vector2(-4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Twin Split": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(10.0, OFF_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Ace": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-5.0, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Ace Slot": {"X": Vector2(17.0, LINE_Y), "H": Vector2(-5.5, OFF_Y), "Z": Vector2(10.0, OFF_Y), "Y": Vector2(-4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Duce": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-10.0, OFF_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Double": {"X": Vector2(-17.0, OFF_Y), "H": Vector2(-4.3, LINE_Y), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"PHI Dual": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-9.0, OFF_Y), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(9.0, OFF_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
}
## The formations of the 1966 Packers book that it draws plays from. The split
## end is on the left and the tight end and flanker on the right in all of them:
##   Red, Green            a back behind each tackle: the halfback left and the
##                         fullback right, and the two of them switched
##   Brown                 the fullback behind the quarterback and the halfback
##                         behind the left tackle
##   Goal Line             Red with the split end in tight
const PACKERS := {
	"GB Red": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"GB Brown": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"GB Green": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(-2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"GB Goal Line": {"X": Vector2(-4.3, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(13.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
}
## The formations of the 1983 Chargers book that it draws plays from, with the
## tight end on the right:
##   Right, I, Pro, Strong   a back behind each tackle; the fullback in front of
##                           the halfback; and the fullback behind the
##                           quarterback with the halfback to his left or right
##   Slot                    Right with the flanker inside the split end
##   Goal Line               Pro with the split end in tight
##   Gun                     the shotgun, with a man in the slot on both sides
const CHARGERS := {
	"SD Right": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD I": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(0.0, -7.0), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD Pro": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD Strong": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(2.8, -4.5), "Z": Vector2(17.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD Slot": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(-9.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(2.8, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD Goal Line": {"X": Vector2(-4.3, LINE_Y), "H": Vector2(-2.8, -4.5), "Z": Vector2(13.0, OFF_Y), "Y": Vector2(4.3, LINE_Y), "RB": Vector2(0.0, -4.5), "QB": Vector2(0.0, QB_MAX_Y)},
	"SD Gun": {"X": Vector2(-17.0, LINE_Y), "H": Vector2(-6.5, OFF_Y), "Z": Vector2(17.0, LINE_Y), "Y": Vector2(6.5, OFF_Y), "RB": Vector2(1.6, -3.8), "QB": Vector2(0.0, -5.0)},
}


static func florida(name: String) -> Dictionary:
	var f := _line()
	f.merge(FLORIDA[name])
	return f


static func cardinals(name: String) -> Dictionary:
	var f := _line()
	f.merge(CARDINALS[name])
	return f


static func cowboys(name: String) -> Dictionary:
	var f := _line()
	f.merge(COWBOYS[name])
	return f


static func eagles(name: String) -> Dictionary:
	var f := _line()
	f.merge(EAGLES[name])
	return f


static func packers(name: String) -> Dictionary:
	var f := _line()
	f.merge(PACKERS[name])
	return f


static func chargers(name: String) -> Dictionary:
	var f := _line()
	f.merge(CHARGERS[name])
	return f


static func built_in() -> Dictionary:
	var out := {"Singleback": singleback(), "Shotgun": shotgun(), "Ace": ace(), "I-Form": i_form()}
	for name: String in WING_T:
		out[name] = wing_t(WING_T[name][0], WING_T[name][1])
	for name: String in FLORIDA:
		out[name] = florida(name)
	for name: String in CARDINALS:
		out[name] = cardinals(name)
	for name: String in COWBOYS:
		out[name] = cowboys(name)
	for name: String in EAGLES:
		out[name] = eagles(name)
	for name: String in PACKERS:
		out[name] = packers(name)
	for name: String in CHARGERS:
		out[name] = chargers(name)
	return out


static func on_line(pos: Vector2) -> bool:
	return pos.y >= -1.0


## The nearest spot to `pos` this player may be dragged to: linemen do not
## move, the QB only moves back and forth, everyone else is either on the line
## or clearly off it.
static func snap(role: String, pos: Vector2) -> Vector2:
	if role in FC.OL_ROLES:
		return _line()[role]
	if role == "QB":
		return Vector2(0.0, snappedf(clampf(pos.y, QB_MIN_Y, QB_MAX_Y), 0.1))
	var x := snappedf(clampf(pos.x, -MAX_X, MAX_X), 0.1)
	if pos.y > (LINE_Y + OFF_Y) * 0.5:
		return Vector2(x, LINE_Y)
	return Vector2(x, snappedf(clampf(pos.y, MAX_DEPTH, OFF_Y), 0.1))


## Plain-language problems with a formation; empty means it is legal.
static func validate(positions: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	for role: String in FC.OFF_ROLES:
		if not positions.has(role):
			errs.append("%s is missing." % role)
	if not errs.is_empty():
		return errs
	if positions.size() != FC.OFF_ROLES.size():
		errs.append("A formation needs exactly 11 players.")
		return errs

	var line := _line()
	for role: String in line:
		if not (positions[role] as Vector2).is_equal_approx(line[role]):
			errs.append("%s has to stay in the offensive line." % role)
	var qb: Vector2 = positions["QB"]
	if absf(qb.x) > 0.01 or qb.y > QB_MAX_Y + 0.01 or qb.y < QB_MIN_Y - 0.01:
		errs.append("The QB has to be behind the center, at most 7 yards deep.")

	var left: Array[String] = []
	var right: Array[String] = []
	for role: String in ELIGIBLE:
		var p: Vector2 = positions[role]
		if absf(p.x) > MAX_X + 0.01:
			errs.append("%s is too close to the sideline." % role)
		if p.y > -0.2:
			errs.append("%s is offside." % role)
		elif p.y < MAX_DEPTH - 0.01:
			errs.append("%s is too deep." % role)
		elif on_line(p):
			if absf(p.x) < (line["RT"] as Vector2).x:
				errs.append("%s cannot line up inside the offensive line." % role)
			elif p.x < 0.0:
				left.append(role)
			else:
				right.append(role)
	for side: Array in [["left", left], ["right", right]]:
		var who: Array[String] = side[1]
		if who.is_empty():
			errs.append("Put one receiver on the line on the %s." % side[0])
		elif who.size() > 1:
			errs.append("Only one receiver can be on the line on the %s (%s are)." % [side[0], " and ".join(who)])

	for i in FC.OFF_ROLES.size():
		for j in range(i + 1, FC.OFF_ROLES.size()):
			var a: String = FC.OFF_ROLES[i]
			var b: String = FC.OFF_ROLES[j]
			if (positions[a] as Vector2).distance_to(positions[b]) < MIN_GAP - 0.01:
				errs.append("%s and %s are too close together." % [a, b])
	return errs
