class_name BlockDigits
extends RefCounted
## The square-cut numerals on the shirts and the field, drawn in code as one
## strip of ten cells. What is stored is the distance to the edge of the stroke
## (half grey on the edge), so a shader can cut them sharp at any size and put
## an outline round them.

const CELL := Vector2i(40, 56)
const ACROSS := 1.0              # a cell in the units the strokes are given in
const DOWN := 1.4
const STROKE := 0.095            # half the width of a stroke
const REACH := 0.25              # the distance that is stored as full white

const L := 0.19
const R := 0.81
const T := 0.19
const B := 1.21
const M := 0.70
const C := 0.17                  # how much is cut off the corners

static var _texture: Texture2D


static func texture() -> Texture2D:
	if _texture == null:
		_texture = ImageTexture.create_from_image(_draw())
	return _texture


## Runs of points; the strokes go from each to the next.
static func _strokes(digit: int) -> Array:
	var top := [Vector2(L + C, T), Vector2(R - C, T), Vector2(R, T + C), Vector2(R, M - C), Vector2(R - C, M),
		Vector2(L + C, M), Vector2(L, M - C), Vector2(L, T + C), Vector2(L + C, T)]
	var bottom := [Vector2(L + C, M), Vector2(R - C, M), Vector2(R, M + C), Vector2(R, B - C), Vector2(R - C, B),
		Vector2(L + C, B), Vector2(L, B - C), Vector2(L, M + C), Vector2(L + C, M)]
	match digit:
		0:
			return [[Vector2(L + C, T), Vector2(R - C, T), Vector2(R, T + C), Vector2(R, B - C), Vector2(R - C, B),
				Vector2(L + C, B), Vector2(L, B - C), Vector2(L, T + C), Vector2(L + C, T)]]
		1:
			return [[Vector2(0.30, T + 0.17), Vector2(0.52, T), Vector2(0.52, B)], [Vector2(0.28, B), Vector2(0.76, B)]]
		2:
			return [[Vector2(L, T + C + 0.07), Vector2(L, T + C), Vector2(L + C, T), Vector2(R - C, T), Vector2(R, T + C),
				Vector2(R, M - 0.10), Vector2(L, B - 0.14), Vector2(L, B), Vector2(R, B)]]
		3:
			return [[Vector2(L, T + C + 0.05), Vector2(L, T + C), Vector2(L + C, T), Vector2(R - C, T), Vector2(R, T + C),
				Vector2(R, M - C), Vector2(R - C, M), Vector2(R, M + C), Vector2(R, B - C), Vector2(R - C, B),
				Vector2(L + C, B), Vector2(L, B - C), Vector2(L, B - C - 0.05)], [Vector2(0.42, M), Vector2(R - C, M)]]
		4:
			return [[Vector2(0.64, B), Vector2(0.64, T), Vector2(0.56, T), Vector2(L - 0.03, 0.88), Vector2(R + 0.03, 0.88)]]
		5:
			return [[Vector2(R, T), Vector2(L, T), Vector2(L, 0.62), Vector2(R - C, 0.62), Vector2(R, 0.62 + C),
				Vector2(R, B - C), Vector2(R - C, B), Vector2(L + C, B), Vector2(L, B - C)]]
		6:
			return [bottom, [Vector2(L, M + C), Vector2(L, T + C), Vector2(L + C, T), Vector2(R - C, T), Vector2(R, T + C)]]
		7:
			return [[Vector2(L, T + 0.06), Vector2(L, T), Vector2(R, T), Vector2(R, T + 0.12), Vector2(0.42, B)]]
		8:
			return [top, bottom]
	return [top, [Vector2(R, M - C), Vector2(R, B - C), Vector2(R - C, B), Vector2(L + C, B), Vector2(L, B - C)]]


static func _draw() -> Image:
	var wide := CELL.x * 10
	var bytes := PackedByteArray()
	bytes.resize(wide * CELL.y)
	for d in 10:
		var from := PackedVector2Array()
		var to := PackedVector2Array()
		for run: Array in _strokes(d):
			for i in run.size() - 1:
				from.append(run[i])
				to.append(run[i + 1])
		for y in CELL.y:
			for x in CELL.x:
				var p := Vector2((x + 0.5) / CELL.x * ACROSS, (y + 0.5) / CELL.y * DOWN)
				var near := 9.0
				for i in from.size():
					# Measured eight-sided, so that corners come out cut and not round.
					var off := (p - Geometry2D.get_closest_point_to_segment(p, from[i], to[i])).abs()
					near = minf(near, maxf(maxf(off.x, off.y), (off.x + off.y) * 0.7071))
				var v := 0.5 + 0.5 * (STROKE - near) / REACH
				bytes[y * wide + d * CELL.x + x] = int(clampf(v, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(wide, CELL.y, false, Image.FORMAT_R8, bytes)
	img.generate_mipmaps()
	return img
