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

## Outside the man over him, then sits down behind him.
static func weave() -> Array:
	return [Vector2(-2.5, 4), Vector2(-3.0, 14.8), Vector2(-1.8, 13.5)]

static func deep_cross() -> Array:
	return [Vector2(0.5, 6), Vector2(9, 13), Vector2(26, 18)]

## Breaks for the post as soon as he is past the linebackers.
static func deep_post() -> Array:
	return [Vector2(0, 5), Vector2(7, 20), Vector2(12, 38)]

## In as if to cross, then out to the corner.
static func angle_flag() -> Array:
	return [Vector2(3, 5), Vector2(3.5, 9), Vector2(-6, 20)]

## The end who goes with a waggle: up, then a long way out.
static func waggle() -> Array:
	return [Vector2(0.5, 7), Vector2(-5, 14), Vector2(-13, 22)]

## Inside the man over him, straight up to 15 yards, and one of three cuts from
## there: the defense sees the same thing until he makes it.
static func inside_release(last: Array) -> Array:
	return [Vector2(4, 5), Vector2(4, 15)] + last

static func ins_post() -> Array:
	return inside_release([Vector2(9, 27), Vector2(11, 40)])

static func ins_corner() -> Array:
	return inside_release([Vector2(-4, 27)])

static func middle() -> Array:
	return inside_release([Vector2(14, 17.5)])

## Straight up to 15 yards, then the post.
static func mills() -> Array:
	return [Vector2(0, 15), Vector2(8, 30)]

## Up the hash, then across the face of a lone safety.
static func cov2_post() -> Array:
	return [Vector2(0, 13), Vector2(6, 22), Vector2(9, 34)]

## In at an angle, sticks at 10 yards as if to turn out, then all the way over.
static func kresser() -> Array:
	return [Vector2(4, 5.5), Vector2(8, 11), Vector2(26, 20)]

## Stops as if to curl, then in behind the man who jumps it.
static func shake() -> Array:
	return [Vector2(0, 12), Vector2(7, 16)]

## Hitches, then comes in under everybody.
static func under() -> Array:
	return [Vector2(0, 6.5), Vector2(0.8, 5.2), Vector2(14, 5.5)]

## In or out at six yards, and back the other way.
static func zig(way: float) -> Array:
	return [Vector2(0, 5), Vector2(way * 3.0, 6), Vector2(-way * 7.0, 6.3)]

## The 12-yard out, and up behind the man who drives on it.
static func out_up() -> Array:
	return [Vector2(0, 12), Vector2(-4, 13), Vector2(-6, 18), Vector2(-6, 45)]

## One jab upfield and he turns round for the ball.
static func stay() -> Array:
	return [Vector2(0, 1.8), Vector2(0.4, 0.8)]

## Two steps and back behind the line, for the others to block for him.
static func margie() -> Array:
	return [Vector2(0, 1.5), Vector2(1.5, -1.2)]

## Shows a block, then slips up behind the linebackers who have gone.
static func delay() -> Array:
	return [Vector2(-1.5, 1), Vector2(-1, 6.5)]

## Three steps of a slant, and up the field behind the man who jumps it.
static func sluggo() -> Array:
	return [Vector2(0, 2.5), Vector2(3.5, 5.5), Vector2(4.0, 10), Vector2(4.0, 45)]

## Stops as if for the hitch, and goes.
static func hitch_go() -> Array:
	return [Vector2(0, 6.0), Vector2(0.6, 5.2), Vector2(-0.5, 9), Vector2(-0.5, 45)]

## A hitch run deeper, to the sticks on second and eight.
static func hitch_8() -> Array:
	return [Vector2(0, 9.2), Vector2(0.8, 8)]

## The comeback, run three yards deeper.
static func comeback_18() -> Array:
	return [Vector2(0, 19.5), Vector2(-3, 16.5)]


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
