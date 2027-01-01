class_name FaceColours
## Reads the colours of a face and what hair is on it from one picture, taken
## as nearly straight on as there is.
##
## Hair is only a guess from its shape and how dark it is. A picture cannot tell
## braids from locs, and nothing is ever guessed from the colour of the skin, so
## whoever is making the man is asked to look it over.

## How bright the white of an eye usually comes out.
const EYE_WHITE := 0.68
## An iris fewer pixels across than this says nothing about its colour.
const IRIS_SEEN := 7.0
## Darker than the cheeks by this much is stubble, and by this much a beard.
const SHADOW := 0.13
const BEARD := 0.3
## The edge of the jaw is in shadow as well, so a chin strap has to be plainer.
const STRAP := 0.45
## The jaw turns away from the light, so it is darker than the cheeks anyway.
const JAW_SHADOW := 0.24
## The game lets skin show through brows and lips. These are how much further from
## the skin to go so that they come out the colour they were seen.
const BROW_THROUGH := 1.4
const LIP_THROUGH := 1.2

var picture: Image
var mask: Image
var seen: FaceFinder.Seen

## The chin, how far it is from there to the top of the forehead, and which ways
## are up and across the face, for however the head is tilted.
var _chin: Vector2
var _tall: float
var _wide: float
var _up: Vector2
var _along: Vector2


## Everything that could be told, by the ids `PlayerLook` knows. What could not
## be told is left out.
static func read(p_picture: Image, p_seen: FaceFinder.Seen, p_mask: Image) -> Dictionary:
	var c := FaceColours.new()
	c.picture = p_picture
	c.seen = p_seen
	if p_mask != null and p_mask.get_size() == p_picture.get_size():
		c.mask = p_mask
	return c._read()


static func put_on(look: PlayerLook, got: Dictionary) -> void:
	for id: String in got:
		look.put(id, got[id])


func _read() -> Dictionary:
	_chin = _at(152)
	_up = _at(10) - _chin
	_tall = _up.length()
	_up /= _tall
	_along = Vector2(-_up.y, _up.x)
	_wide = absf((_at(454) - _at(234)).dot(_along)) * 0.5
	var got := {}
	var fix := _light()
	var skin := _skin()
	got.skin_colour = _fixed(skin, fix)
	var lips := _middling(_patch(_between(0, 13), 0.012) + _patch(_between(14, 17), 0.016), 0.3, 0.7)
	got.lip_colour = _fixed(_through(skin, lips, LIP_THROUGH), fix)
	var brows: Array[Color] = []
	for pair: Array in [[105, 52], [66, 65], [63, 53], [334, 282], [296, 295], [293, 283]]:
		brows.append_array(_patch(_between(pair[0], pair[1]), 0.012))
	var brow := _through(skin, _middling(brows, 0.05, 0.4), BROW_THROUGH)
	got.brow_colour = _fixed(brow, fix)
	var iris := _iris()
	if iris.a > 0.0:
		got.eye_colour = _nearer(_fixed(iris, fix), PlayerLook.IRISES)
	got.merge(_hair(fix))
	got.merge(_beard(skin, fix, got.get("hair_colour", got.brow_colour)))
	return got


# ---- light ----

## What to multiply each colour by to undo the light in the room, going by the
## whites of the eyes. Only goes part of the way, since eyes are in shadow and
## are never quite white.
func _light() -> Color:
	var plain := Color(1, 1, 1)
	if _iris_across() < IRIS_SEEN:
		return plain
	var whites: Array[Color] = []
	for pair: Array in [[33, 471], [133, 469], [362, 476], [263, 474]]:
		# Whichever way round the iris's edges come, take the nearer.
		var other: int = {471: 469, 469: 471, 476: 474, 474: 476}[pair[1]]
		var corner := _at(pair[0])
		var edge := _at(pair[1]) if _at(pair[1]).distance_to(corner) < _at(other).distance_to(corner) else _at(other)
		if edge.distance_to(corner) > _iris_across() * 0.25:
			whites.append_array(_patch(edge.lerp(corner, 0.4), 0.006))
	if whites.is_empty():
		return plain
	var white := _middling(whites, 0.6, 0.95)
	if white.s > 0.35 or white.v < 0.25:
		return plain
	var bright := white.get_luminance()
	var lift := clampf(pow(EYE_WHITE / bright, 0.35), 0.88, 1.2)
	var by := Color()
	for i in 3:
		by[i] = clampf(pow(bright / maxf(white[i], 0.01), 0.5), 0.85, 1.18) * lift
	return by


static func _fixed(c: Color, by: Color) -> Color:
	return Color(minf(c.r * by.r, 1.0), minf(c.g * by.g, 1.0), minf(c.b * by.b, 1.0))


static func _through(skin: Color, c: Color, by: float) -> Color:
	var far := skin.lerp(c, by)
	return Color(clampf(far.r, 0.03, 1.0), clampf(far.g, 0.03, 1.0), clampf(far.b, 0.03, 1.0))


# ---- skin and eyes ----

func _skin() -> Color:
	var all: Array[Color] = []
	for id: int in [151, 9, 50, 280, 205, 425, 108, 337]:
		var some := _patch(_at(id), 0.03, FaceFinder.FACE)
		if some.size() > 8:
			all.append(_middling(some, 0.3, 0.7))
	if all.is_empty():
		return _middling(_patch(_at(4), 0.04), 0.3, 0.7)
	# One side is often in shadow, so lean towards the brighter patches.
	return _middling(all, 0.4, 0.85)


func _iris_across() -> float:
	return (_at(469).distance_to(_at(471)) + _at(474).distance_to(_at(476))) * 0.5


## Clear when it was too small to see.
func _iris() -> Color:
	if _iris_across() < IRIS_SEEN:
		return Color(0, 0, 0, 0)
	var some: Array[Color] = []
	for eye: Array in [[468, 469, 471, 159, 145], [473, 474, 476, 386, 374]]:
		var middle := _at(eye[0])
		var r := _at(eye[1]).distance_to(_at(eye[2])) * 0.5
		var top := (_at(eye[3]) - middle).dot(_up)
		var low := (_at(eye[4]) - middle).dot(_up)
		for turn in 32:
			for ring: float in [0.55, 0.65, 0.75, 0.85]:
				var to := Vector2.from_angle(TAU * turn / 32.0) * r * ring
				var high := to.dot(_up)
				if high < top - r * 0.25 and high > low + r * 0.1:
					some.append(_pixel(middle + to))
	if some.size() < 12:
		return Color(0, 0, 0, 0)
	return _middling(some, 0.25, 0.7)


## Halfway to the closest of some usual colours, for what is too small and too
## shaded to be taken at its word.
static func _nearer(c: Color, some: Array) -> Color:
	var best := Color(some[0])
	for s: String in some:
		if _apart(Color(s), c) < _apart(best, c):
			best = Color(s)
	return c.lerp(best, 0.5)


static func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


# ---- hair ----

func _hair(fix: Color) -> Dictionary:
	if mask == null:
		return {}
	var h := hair_seen()
	if h.covered or h.cut_off:
		return {}
	var got := {}
	if h.colours.size() > 20:
		var c := _fixed(_middling(h.colours, 0.25, 0.7), fix)
		got.hair_colour = c
		got.hair_tips = c
		# Whatever grey there is has been seen already.
		got.hair_grey = 0
	if h.top < 0.02 and h.sides < 0.15:
		got.hair_style = "shaved"
	elif h.top < 0.02:
		got.hair_style = "bald on top"
	elif h.low > 0.35:
		got.hair_style = "long"
		got.hair_length = clampi(roundi(remap(h.low, 0.35, 1.0, 35, 80)), 35, 80)
	elif h.top > 0.45 and h.wide > 0.2:
		got.hair_style = "afro"
		got.hair_length = clampi(roundi(remap(h.top, 0.45, 0.8, 40, 90)), 35, 90)
	elif h.corners > h.line + 0.09:
		got.hair_style = "receding"
	elif h.top < 0.24:
		got.hair_style = "buzz cut"
	elif h.top < 0.33:
		got.hair_style = "crew cut"
	else:
		got.hair_style = "swept back"
		got.hair_length = clampi(roundi(remap(h.top, 0.33, 0.55, 45, 85)), 40, 85)
	return got


## Where the hair is, in face heights: `line` is how far up from the chin it
## starts, `corners` the same over the outer ends of the brows, `top` how deep it
## is above that, `wide` how far it stands out at the sides, `sides` how much of
## the temples has any and `low` how much hangs beside the jaw.
func hair_seen() -> Dictionary:
	var out := {"line": 0.0, "corners": 0.0, "top": 0.0, "wide": 0.0, "sides": 0.0, "low": 0.0, "covered": false, "cut_off": false, "colours": [] as Array[Color]}
	var lines: Array[float] = []
	var corners: Array[float] = []
	var tops: Array[float] = []
	var hidden := 0
	for i in range(-6, 7):
		var u := i / 10.0
		var first := -1.0
		var deep := 0
		var other := 0
		for k in range(0, 50):
			var v := 0.75 + k * 0.02
			var p := _spot(u, v)
			if not _inside(p):
				out.cut_off = out.cut_off or (absi(i) < 3 and v < 1.1)
				break
			var what := _kind(p)
			if what == FaceFinder.HAIR:
				deep += 1
				if first < 0.0:
					first = v
				out.colours.append(_pixel(p))
			elif what == FaceFinder.OTHER or what == FaceFinder.CLOTHES:
				other += 1
		if other > 4 and other > deep:
			hidden += 1
		if absi(i) < 4:
			tops.append(deep * 0.02)
			if first > 0.0:
				lines.append(first)
		elif absi(i) > 4 and first > 0.0:
			corners.append(first)
	out.covered = hidden > 6
	out.top = _median(tops)
	out.line = _median(lines)
	out.corners = _median(corners)
	var sides := 0
	var wide := 0.0
	var low := 0
	for side: float in [-1.0, 1.0]:
		for k in 10:
			var v := 0.62 + k * 0.03
			var here := 0
			for j in 40:
				if _kind(_spot(side * (0.75 + j * 0.04), v)) == FaceFinder.HAIR:
					here += 1
			sides += 1 if here > 0 else 0
			wide += here * 0.04 * _wide / _tall / 20.0
		for k in 10:
			for j in 10:
				if _kind(_spot(side * (0.85 + j * 0.06), 0.3 - k * 0.04)) == FaceFinder.HAIR:
					low += 1
					break
	out.sides = sides / 20.0
	out.wide = wide
	out.low = low / 20.0
	return out


# ---- beard ----

func _beard(skin: Color, fix: Color, hair: Color) -> Dictionary:
	var dark := beard_seen(skin)
	var lip: float = dark.lip
	var chin: float = dark.chin
	var jaw: float = dark.jaw
	var got := {"beard_colour": hair.darkened(0.1), "beard_style": "none"}
	var some: Array[Color] = []
	if lip > BEARD:
		some.append_array(dark.lip_colours)
	if chin > BEARD:
		some.append_array(dark.chin_colours)
	if not some.is_empty():
		got.beard_colour = _fixed(_middling(some, 0.15, 0.6), fix)
	if jaw > BEARD and chin > BEARD:
		got.beard_style = "chin strap" if lip < SHADOW else ("long beard" if dark.below > 0.5 else "full beard" if jaw > 0.8 else "short beard")
	elif lip > BEARD and chin > BEARD:
		got.beard_style = "circle beard"
	elif lip > BEARD:
		got.beard_style = "moustache"
	elif chin > BEARD:
		got.beard_style = "goatee"
	elif dark.rim > STRAP:
		got.beard_style = "chin strap"
	elif lip > SHADOW and chin > SHADOW and jaw > JAW_SHADOW:
		got.beard_style = "stubble"
	return got


## How much darker than the skin it is over the lip, on the chin and along the
## jaw, 0 to 1, and how much hair hangs below the chin.
func beard_seen(skin: Color) -> Dictionary:
	var lip: Array[Color] = []
	for pair: Array in [[2, 0], [98, 37], [327, 267], [98, 40], [327, 270]]:
		lip.append_array(_patch(_between(pair[0], pair[1]), 0.012))
	var chin := _patch(_at(199), 0.03) + _patch(_at(175), 0.02) + _patch(_between(17, 199), 0.015)
	var sides: Array[float] = []
	for pair: Array in [[[172, 136], [397, 365]], [[136, 150], [365, 379]]]:
		for ids: Array in pair:
			var p := _between(ids[0], ids[1])
			sides.append(_darker(_patch(p.lerp(_between(13, 14), 0.2), 0.025), skin))
	# The very edge, which is all that a chin strap covers.
	var rim: Array[float] = []
	for id: int in [149, 176, 148, 152, 377, 400, 378]:
		rim.append(_darker(_patch(_at(id).lerp(_between(13, 14), 0.06), 0.012), skin))
	var below := 0
	for k in 10:
		if _kind(_spot(0.0, -0.05 - k * 0.02)) == FaceFinder.HAIR:
			below += 1
	return {"lip": _darker(lip, skin), "chin": _darker(chin, skin), "jaw": _median(sides), "rim": _median(rim), "below": below / 10.0, "lip_colours": lip, "chin_colours": chin}


func _darker(some: Array[Color], skin: Color) -> float:
	return clampf(1.0 - _middling(some, 0.25, 0.75).get_luminance() / maxf(skin.get_luminance(), 0.02), 0.0, 1.0)


# ---- pixels ----

func _at(id: int) -> Vector2:
	return Vector2(seen.points[id].x, seen.points[id].y)


func _between(a: int, b: int) -> Vector2:
	return (_at(a) + _at(b)) * 0.5


## A place on the head: across, where 1 is the side of the face, and up from the
## chin, where 1 is the top of the forehead.
func _spot(across: float, up: float) -> Vector2:
	return _chin + _up * _tall * up + _along * (_wide * across + (_at(168) - _chin).dot(_along) * minf(up, 1.0))


func _inside(p: Vector2) -> bool:
	return p.x >= 0.0 and p.y >= 0.0 and p.x < picture.get_width() and p.y < picture.get_height()


func _pixel(p: Vector2) -> Color:
	return picture.get_pixel(clampi(int(p.x), 0, picture.get_width() - 1), clampi(int(p.y), 0, picture.get_height() - 1))


func _kind(p: Vector2) -> int:
	if mask == null or not _inside(p):
		return FaceFinder.BACKGROUND
	return mask.get_pixel(int(p.x), int(p.y)).r8


## The pixels round a place, as far out as `size` face heights. With `only`, just
## the ones the mask says are that.
func _patch(p: Vector2, size: float, only := -1) -> Array[Color]:
	var some: Array[Color] = []
	var r := maxf(size * _tall, 1.0)
	var step := maxf(r / 5.0, 1.0)
	var y := -r
	while y <= r:
		var x := -r
		while x <= r:
			var q := p + Vector2(x, y)
			if x * x + y * y <= r * r and _inside(q) and (only < 0 or mask == null or _kind(q) == only):
				some.append(_pixel(q))
			x += step
		y += step
	return some


## The average of the colours that fall between two places when they are lined up
## from dark to light, which leaves out glare at one end and shadow at the other.
static func _middling(some: Array[Color], from: float, to: float) -> Color:
	if some.is_empty():
		return Color(0.5, 0.5, 0.5)
	var lined := some.duplicate()
	lined.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var first := int(from * lined.size())
	var last := maxi(int(ceilf(to * lined.size())), first + 1)
	var sum := Color(0, 0, 0, 0)
	for c: Color in lined.slice(first, last):
		sum += c
	sum /= mini(last, lined.size()) - first
	sum.a = 1.0
	return sum


static func _median(some: Array[float]) -> float:
	if some.is_empty():
		return 0.0
	some.sort()
	return some[some.size() / 2]
