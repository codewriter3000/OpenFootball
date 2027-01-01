class_name FaceFit
## Turns what was measured on a face into the dials that would draw it.

## Below this a dial is not touched at all: guessing would only spoil it.
const BELIEVED := 0.2
## These bend a face out of true. Nobody is quite even, and nobody wants it
## pointed out, so only half of what is seen is used.
const LOPSIDED := ["crook", "nose_crooked"]
## How far to go from the game's usual man towards the average person.
const PEOPLE := 0.5


## The dials that can be set from this shape, each -1 to 1. A dial the measures
## say little about comes back close to the usual.
##
## The game's usual man is not quite the average person: his nose is wider and his
## eyes more open. Copied as they are, nearly everybody would end up at the same
## end of those dials, so for `people` the starting point is moved part of the way.
static func dials(m: Dictionary, solid: bool, people := true) -> Dictionary:
	var says: Array = FaceMeasures.MANY_SAYS if solid else FaceMeasures.ONE_SAYS
	var usual: Array = FaceMeasures.MANY_USUAL if solid else FaceMeasures.ONE_USUAL
	var worth: Array = FaceMeasures.MANY_WORTH if solid else FaceMeasures.ONE_WORTH
	var all := {}
	for d in FaceMeasures.DIALS.size():
		if worth[d] < BELIEVED:
			continue
		var id: String = FaceMeasures.DIALS[d]
		var sum := 0.0
		for a in FaceMeasures.MEASURES.size():
			var from: float = lerpf(usual[a], FaceMeasures.PERSON[a], PEOPLE) if people else usual[a]
			sum += (m[FaceMeasures.MEASURES[a]] - from) * says[d][a]
		if id in LOPSIDED:
			sum *= 0.5
		all[id] = clampf(sum, -1.0, 1.0)
	return all


## What a head with these dials should measure.
static func expected(set_to: Dictionary, solid: bool) -> Dictionary:
	var does: Array = FaceMeasures.MANY_DOES if solid else FaceMeasures.ONE_DOES
	var usual: Array = FaceMeasures.MANY_USUAL if solid else FaceMeasures.ONE_USUAL
	var m := {}
	for a in FaceMeasures.MEASURES.size():
		var sum: float = usual[a]
		for d in FaceMeasures.DIALS.size():
			sum += set_to.get(FaceMeasures.DIALS[d], 0.0) * does[d][a]
		m[FaceMeasures.MEASURES[a]] = sum
	return m


static func put_on(look: PlayerLook, shape: FaceShape, people := true) -> void:
	var set_to := dials(shape.measures(), shape.solid, people)
	for id: String in set_to:
		look.put(id, roundi(set_to[id] * 100.0))
