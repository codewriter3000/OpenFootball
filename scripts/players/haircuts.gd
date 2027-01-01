extends RefCounted
## How each hair style is cut, for hair.gdshader and the scalp under it.
## Lengths are in cm; the second of a pair is what his hair length adds.
##
## top, side     how thick it lies on top, and round the sides
## seam          the height the sides end at, and over how many cm they do
## fade          NATURAL, LEVEL (a band round the head), TAPER (only the
##               sideburns and the nape) or BURST (round the ear); where it is
##               skin, and where it is full again
## comb          FORWARD from the crown, BACK from the forehead, from a PART at
##               the side, or from the MIDDLE
## front         how much higher it stands over the forehead
## slide         how far it lies along the way it is combed: on top, the sides
## curl, clump   0 to 1: how curly, and how much it holds together in points
## shine         0 to 1
## crest         half the width of a strip down the middle it is kept to
## back          longer at the back by this

const NATURAL := 0.0
const LEVEL := 1.0
const TAPER := 2.0
const BURST := 3.0
const FORWARD := 0.0
const BACK := 1.0
const PART := 2.0
const MIDDLE := 3.0

const FIELDS := ["top", "top_grow", "side", "side_grow", "seam", "soft", "fade", "low", "high", "comb", "front", "slide", "side_slide",
	"curl", "clump", "shine", "crest", "back"]

const USUAL := {
	"top": 0.8, "top_grow": 1.4, "side": 0.6, "side_grow": 0.5, "seam": 6.0, "soft": 2.5, "fade": NATURAL, "low": 0.0, "high": 3.0,
	"comb": FORWARD, "front": 0.0, "slide": 0.8, "side_slide": 0.5, "curl": 0.0, "clump": 0.35, "shine": 0.45, "crest": 0.0, "back": 0.0,
}

const CUTS := {
	"buzz cut": {"top": 0.20, "top_grow": 0.5, "side": 0.16, "side_grow": 0.35, "slide": 0.0, "side_slide": 0.0, "clump": 0.0, "shine": 0.2},
	"shaved": {},
	"crew cut": {"top": 0.7, "top_grow": 1.4, "side": 0.35, "side_grow": 0.3, "front": 0.5, "slide": 0.3, "side_slide": 0.2, "clump": 0.25},
	"fade": {"top": 0.6, "top_grow": 1.5, "side": 0.5, "side_grow": 0.2, "fade": LEVEL, "low": 0.0, "high": 6.4, "slide": 0.4, "side_slide": 0.1, "clump": 0.2},
	"short curls": {"top": 1.2, "top_grow": 2.2, "side": 0.8, "side_grow": 0.8, "slide": 0.2, "side_slide": 0.2, "curl": 0.9, "clump": 0.5, "shine": 0.3},
	"waves": {"top": 0.35, "top_grow": 0.35, "side": 0.30, "side_grow": 0.2, "fade": TAPER, "high": 2.4, "slide": 0.0, "side_slide": 0.0, "clump": 0.0, "shine": 0.5},
	"afro": {"curl": 1.0, "clump": 0.35, "shine": 0.15},
	"flat top": {"side": 0.4, "side_grow": 0.2, "fade": LEVEL, "low": 0.5, "high": 5.0, "slide": 0.0, "side_slide": 0.0, "clump": 0.1, "shine": 0.2},
	"mohawk": {"top": 2.0, "top_grow": 5.5, "side": 0.12, "side_grow": 0.0, "crest": 2.0, "slide": 0.0, "side_slide": 0.0, "clump": 0.6},
	"swept back": {"top": 1.3, "top_grow": 1.8, "side": 0.7, "side_grow": 0.6, "comb": BACK, "front": 0.6, "slide": 1.6, "side_slide": 1.4, "shine": 0.6},
	"cornrows": {}, "locs": {}, "braids": {},
	"long": {"top": 1.0, "top_grow": 0.8, "side": 1.0, "side_grow": 0.8, "comb": MIDDLE, "slide": 1.4, "side_slide": 2.4, "shine": 0.6},
	"ponytail": {"top": 0.7, "top_grow": 0.2, "side": 0.6, "side_grow": 0.1, "comb": BACK, "slide": 1.0, "side_slide": 1.0, "clump": 0.15, "shine": 0.65},
	"bun": {"top": 0.7, "top_grow": 0.2, "side": 0.6, "side_grow": 0.1, "comb": BACK, "slide": 1.0, "side_slide": 1.0, "clump": 0.15, "shine": 0.65},
	"receding": {"top": 0.5, "top_grow": 1.1, "side": 0.5, "side_grow": 0.5, "comb": BACK, "slide": 0.9},
	"bald on top": {"top": 0.05, "top_grow": 0.0, "side": 0.4, "side_grow": 0.9, "seam": 6.6, "soft": 0.9},

	"low taper fade": {"top": 1.4, "top_grow": 2.0, "side": 0.9, "side_grow": 0.7, "fade": TAPER, "low": 1.4, "high": 5.4, "front": 0.5, "slide": 1.4,
		"clump": 0.55},
	"high fade": {"top": 0.9, "top_grow": 2.0, "side": 0.6, "side_grow": 0.2, "seam": 7.6, "soft": 1.5, "fade": LEVEL, "low": 2.5, "high": 8.0, "slide": 0.6,
		"side_slide": 0.1, "clump": 0.4},
	"skin fade": {"top": 0.7, "top_grow": 1.5, "side": 0.4, "side_grow": 0.1, "seam": 7.0, "soft": 1.6, "fade": LEVEL, "low": 3.2, "high": 6.8, "front": 0.5,
		"slide": 0.4, "side_slide": 0.0, "clump": 0.4},
	"burst fade": {"top": 1.0, "top_grow": 2.2, "side": 0.8, "side_grow": 0.6, "fade": BURST, "low": 3.2, "high": 7.0, "slide": 0.6, "curl": 0.6, "clump": 0.45},
	"curly fade": {"top": 1.8, "top_grow": 3.2, "side": 0.5, "side_grow": 0.2, "seam": 7.2, "soft": 1.6, "fade": LEVEL, "low": 0.2, "high": 6.4, "front": 0.6,
		"slide": 0.8, "side_slide": 0.1, "curl": 1.0, "clump": 0.7, "shine": 0.35},
	"tapered afro": {"top": 2.4, "top_grow": 4.0, "side": 1.6, "side_grow": 1.8, "seam": 5.0, "soft": 4.0, "fade": TAPER, "low": 0.4, "high": 5.4, "slide": 0.0,
		"side_slide": 0.0, "curl": 1.0, "clump": 0.35, "shine": 0.15},
	"textured crop": {"top": 1.3, "top_grow": 1.4, "side": 0.5, "side_grow": 0.2, "seam": 7.0, "soft": 1.4, "fade": LEVEL, "low": 0.6, "high": 6.4, "slide": 1.7,
		"side_slide": 0.1, "clump": 0.8, "shine": 0.3},
	"french crop": {"top": 0.9, "top_grow": 1.0, "side": 0.5, "side_grow": 0.2, "seam": 7.0, "soft": 1.2, "fade": LEVEL, "low": -0.4, "high": 5.4, "slide": 2.3,
		"side_slide": 0.1, "clump": 0.4},
	"caesar": {"top": 0.6, "top_grow": 0.7, "side": 0.5, "side_grow": 0.4, "slide": 1.4, "clump": 0.4},
	"ivy league": {"top": 0.9, "top_grow": 1.3, "side": 0.4, "side_grow": 0.3, "comb": PART, "front": 0.6, "slide": 0.9, "side_slide": 0.3, "clump": 0.25, "shine": 0.55},
	"side part": {"top": 1.3, "top_grow": 1.7, "side": 0.7, "side_grow": 0.5, "comb": PART, "front": 0.8, "slide": 1.7, "side_slide": 0.7, "clump": 0.25, "shine": 0.7},
	"comb over": {"top": 1.5, "top_grow": 2.0, "side": 0.5, "side_grow": 0.2, "seam": 7.0, "soft": 1.0, "fade": LEVEL, "low": 0.2, "high": 6.0, "comb": PART,
		"front": 1.0, "slide": 2.0, "side_slide": 0.1, "clump": 0.3, "shine": 0.7},
	"slick back": {"top": 1.0, "top_grow": 1.2, "side": 0.4, "side_grow": 0.3, "comb": BACK, "front": 0.3, "slide": 2.0, "side_slide": 1.2, "clump": 0.45, "shine": 1.0},
	"pompadour": {"top": 1.4, "top_grow": 1.4, "side": 0.5, "side_grow": 0.4, "seam": 7.0, "soft": 1.4, "comb": BACK, "front": 3.6, "slide": 1.6, "side_slide": 1.0,
		"clump": 0.2, "shine": 0.85},
	"quiff": {"top": 1.4, "top_grow": 1.4, "side": 0.5, "side_grow": 0.2, "seam": 7.0, "soft": 1.6, "fade": TAPER, "high": 4.0, "comb": BACK, "front": 3.0, "slide": 0.4,
		"side_slide": 0.6, "clump": 0.65},
	"undercut": {"top": 1.5, "top_grow": 2.0, "side": 0.25, "side_grow": 0.1, "seam": 7.0, "soft": 1.0, "fade": LEVEL, "low": -2.0, "high": 7.6, "comb": BACK, "front": 1.2, "slide": 2.4, "side_slide": 0.0,
		"clump": 0.4, "shine": 0.7},
	"faux hawk": {"top": 1.0, "top_grow": 0.8, "side": 0.5, "side_grow": 0.1, "seam": 7.0, "soft": 1.6, "fade": LEVEL, "low": 0.0, "high": 6.0, "slide": 0.0,
		"side_slide": 0.1, "clump": 0.85, "crest": -3.2, "front": 0.8},
	"spiky": {"top": 1.8, "top_grow": 2.6, "side": 0.7, "side_grow": 0.4, "seam": 6.4, "front": 0.7, "slide": 0.0, "side_slide": 0.2, "clump": 1.0, "shine": 0.7},
	"messy": {"top": 1.8, "top_grow": 2.0, "side": 1.2, "side_grow": 0.9, "slide": 1.6, "side_slide": 1.0, "curl": 0.2, "clump": 0.85},
	"curtains": {"top": 1.6, "top_grow": 1.4, "side": 1.0, "side_grow": 0.7, "comb": MIDDLE, "front": 0.8, "slide": 3.4, "side_slide": 1.6, "clump": 0.45, "shine": 0.6},
	"bowl cut": {"top": 1.4, "top_grow": 0.8, "side": 1.8, "side_grow": 0.9, "seam": 5.6, "soft": 1.5, "slide": 2.8, "side_slide": 2.6, "clump": 0.12, "shine": 0.7},
	"mullet": {"top": 1.5, "top_grow": 1.6, "side": 0.6, "side_grow": 0.4, "seam": 6.4, "soft": 2.0, "front": 0.4, "slide": 1.4, "side_slide": 0.7, "clump": 0.6, "back": 1.3},
	"curly mullet": {"top": 1.8, "top_grow": 2.4, "side": 0.5, "side_grow": 0.2, "seam": 7.0, "soft": 1.6, "fade": BURST, "low": 2.6, "high": 6.4, "slide": 1.0,
		"side_slide": 0.2, "curl": 1.0, "clump": 0.6, "shine": 0.35, "back": 1.6},
	"shag": {"top": 1.7, "top_grow": 1.5, "side": 1.4, "side_grow": 0.9, "slide": 2.4, "side_slide": 2.4, "clump": 0.8, "back": 0.6},
	"shoulder length": {"top": 1.2, "top_grow": 0.9, "side": 1.3, "side_grow": 0.7, "comb": PART, "front": 0.5, "slide": 1.8, "side_slide": 2.6, "shine": 0.7},
	"man bun": {"top": 0.9, "top_grow": 0.3, "side": 0.25, "side_grow": 0.1, "seam": 6.0, "soft": 0.6, "fade": LEVEL, "low": -2.5, "high": 5.0, "comb": BACK, "slide": 1.2, "side_slide": 0.0, "clump": 0.2, "shine": 0.65},
}


static func dials(style: String) -> PackedFloat32Array:
	var cut: Dictionary = CUTS.get(style, {})
	var out := PackedFloat32Array()
	for id: String in FIELDS:
		out.append(cut.get(id, USUAL[id]))
	return out
