extends RefCounted
## A made-up face, and a finder and a camera that see nothing else, so that
## everything after the face detector can be tried without fetching it.

const SIZE := Vector2i(960, 720)
## How each of the scan's steps is held: turn and lift in degrees.
const HELD := [Vector2(0, 0), Vector2(30, 0), Vector2(-30, 0), Vector2(0, 18), Vector2(0, -18)]
const OFF := 60.0


static func way(turn: float, lift: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, -deg_to_rad(lift))


## The camera's lens in pixels.
static func lens() -> float:
	return SIZE.x * FaceCamera.LENS


## What the detector would say of these points, held that way, `OFF` centimetres
## from a camera. Points are lined up with `FaceShape.used`.
static func seen(points: PackedVector3Array, held: Basis, size: Vector2i = SIZE) -> FaceFinder.Seen:
	var s := FaceFinder.Seen.new()
	s.size = size
	s.way = held
	var f := size.x * FaceCamera.LENS
	var middle := Vector3(size.x * 0.5, size.y * 0.5, 0.0)
	s.points.resize(FaceFinder.POINTS)
	s.points.fill(middle)
	for i in points.size():
		var p := held * points[i]
		var by := f / (OFF - p.z)
		s.points[FaceShape.used[i]] = middle + Vector3(p.x * by, -p.y * by, -p.z * f / OFF)
	return s


## The usual face, with a wider jaw and a longer chin: enough to tell that it has
## been put on somebody.
static func points() -> PackedVector3Array:
	var all := FaceMeasures.usual_points().duplicate()
	for i in all.size():
		var p := all[i]
		if p.y < 0.0:
			all[i] = Vector3(p.x * 1.12, p.y * 1.06, p.z)
	return all


## A grainy picture, so that it does not pass for a blurred one.
static func picture() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var all := PackedByteArray()
	all.resize(SIZE.x * SIZE.y * 4)
	for i in range(0, all.size(), 4):
		var by := rng.randf_range(0.7, 1.3)
		all[i] = int(180 * by)
		all[i + 1] = int(130 * by)
		all[i + 2] = int(100 * by)
		all[i + 3] = 255
	return Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, all)


class Finder extends FaceFinder:
	## Which of the scan's steps he is holding.
	static var step := 0
	static var faces := 1

	func look(shown: Image, _with_mask := false) -> Sight:
		await (Engine.get_main_loop() as SceneTree).process_frame
		var sight := Sight.new()
		var maker: GDScript = load("res://tests/face_stand_in.gd")
		for i in faces:
			var held: Vector2 = HELD[step]
			sight.faces.append(maker.call("seen", maker.call("points"), maker.call("way", held.x, held.y), shown.get_size()))
		return sight


class Camera extends FaceCamera:
	static var names: PackedStringArray = ["Stand-in"]
	static var running := 0
	static var silent := false
	static var shot: Image
	var _on := false

	func _process(dt: float) -> void:
		quiet = quiet + dt * 20.0 if silent else 0.0

	func find() -> PackedStringArray:
		return names

	func start(_which: int) -> bool:
		off()
		_on = true
		running += 1
		texture = ImageTexture.create_from_image(shot)
		return true

	func fresh() -> bool:
		return not silent

	func frame() -> Image:
		return shot

	func off() -> void:
		if _on:
			running -= 1
		_on = false


## Writes down what would have been said.
class Voice extends FaceVoice:
	static var said: Array[String] = []
	static var cut: Array[bool] = []     # whether each was said over the one before
	static var speaking := false

	func here() -> bool:
		return true

	func speak(what: String, over := true) -> void:
		said.append(what)
		cut.append(over)

	func talking() -> bool:
		return speaking
