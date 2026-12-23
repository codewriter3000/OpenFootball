class_name Routes
extends RefCounted
## Route shapes. Each returns points as (inside, depth): x is yards toward the
## ball from the receiver's alignment (negative = toward the sideline), y is
## yards upfield of the line of scrimmage.

static func go() -> Array:
	return [Vector2(0, 45)]

static func slant() -> Array:
	return [Vector2(0, 2.5), Vector2(8, 9)]

static func curl(depth: float = 11.0) -> Array:
	return [Vector2(0, depth + 1.5), Vector2(1.3, depth)]

static func flat() -> Array:
	return [Vector2(-2.0, 1.2), Vector2(-7.5, 2.8)]

## Straight out behind the line, to be thrown to at once.
static func bubble() -> Array:
	return [Vector2(-2.0, -2.6), Vector2(-6.5, -1.4), Vector2(-9.0, 2.5)]

static func out(depth: float = 5.0) -> Array:
	return [Vector2(0, depth), Vector2(-8, depth + 0.3)]

static func post() -> Array:
	return [Vector2(0, 12), Vector2(10, 30)]

static func corner() -> Array:
	return [Vector2(0, 11), Vector2(-7, 24)]

static func dig(depth: float = 12.0) -> Array:
	return [Vector2(0, depth), Vector2(14, depth + 0.5)]

static func drag() -> Array:
	return [Vector2(1.5, 2.0), Vector2(18, 4.5)]

static func seam() -> Array:
	return [Vector2(0.8, 12), Vector2(1.5, 45)]

static func cross_in(depth: float) -> Array:
	return [Vector2(0, depth), Vector2(14, depth + 0.3)]

static func crosser() -> Array:
	return [Vector2(1.0, 5.0), Vector2(11, 10.5), Vector2(24, 14)]

static func skinny_post() -> Array:
	return [Vector2(0, 12), Vector2(4.5, 32)]

static func fat_post() -> Array:
	return [Vector2(0, 12), Vector2(14, 25)]

static func hitch() -> Array:
	return [Vector2(0, 6.2), Vector2(0.8, 5)]

## Angles inside like a slant, then sits down in the first hole he finds.
static func snag() -> Array:
	return [Vector2(1.0, 1.5), Vector2(5.5, 5.8), Vector2(5.0, 5.0)]

static func comeback() -> Array:
	return [Vector2(0, 15), Vector2(-3, 12)]

static func fade() -> Array:
	return [Vector2(-1.5, 4), Vector2(-4, 16), Vector2(-4.5, 45)]

static func wheel() -> Array:
	return [Vector2(-4, 1.2), Vector2(-7, 4), Vector2(-8, 10), Vector2(-8, 45)]


## Turns a route shape into an assignment for a receiver lined up at `pos`.
static func assign(pos: Vector2, shape: Array, settle: bool, button: int) -> Dictionary:
	var inside := 1.0 if pos.x <= 0.0 else -1.0
	var pts: Array[Vector2] = []
	for r: Vector2 in shape:
		pts.append(Vector2(pos.x + r.x * inside, r.y))
	return {"type": "route", "points": pts, "settle": settle, "button": button}


## A route given directly in play space (used for backs).
static func absolute(points: Array, settle: bool, button: int) -> Dictionary:
	var pts: Array[Vector2] = []
	for r: Vector2 in points:
		pts.append(r)
	return {"type": "route", "points": pts, "settle": settle, "button": button}
