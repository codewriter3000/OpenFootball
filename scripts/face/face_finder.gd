class_name FaceFinder
extends RefCounted
## Finds faces in a picture. The only file that knows about the detector: it is
## reached by name, so the game still opens and runs without it.
##
## A picture is looked at on a worker thread, one at a time. Nothing is kept.

## How many points the detector puts on a face. The last ten are the irises.
const POINTS := 478
const FACES := 2

## What each number in a mask means.
enum { BACKGROUND, HAIR, BODY, FACE, CLOTHES, OTHER }


## One face, as found in one picture.
class Seen:
	## In pixels, x across and y down. z is on the same scale and only a guess:
	## less is nearer the camera.
	var points := PackedVector3Array()
	## Which way the head is held, x across the picture, y up it and z out of it
	## towards the camera.
	var way := Basis.IDENTITY:
		set(to):
			way = to
			turn = rad_to_deg(atan2(way.z.x, way.z.z))
			lift = rad_to_deg(asin(clampf(way.z.y, -1.0, 1.0)))
			roll = rad_to_deg(atan2(way.x.y, way.x.x))
	## The same in degrees. Turning to the person's own left is plus, and so is
	## lifting the chin.
	var turn := 0.0
	var lift := 0.0
	var roll := 0.0
	## What the face is doing, 0 to 1: jawOpen, mouthSmileLeft and so on.
	var moods := {}
	## The size of the picture it came from.
	var size := Vector2i.ZERO

	func box() -> Rect2:
		var r := Rect2(points[0].x, points[0].y, 0, 0)
		for p in points:
			r = r.expand(Vector2(p.x, p.y))
		return r

	func mood(id: String) -> float:
		return moods.get(id, 0.0)


## What came of looking at a picture.
class Sight:
	var faces: Array[Seen] = []
	## One byte a pixel, or null when it was not asked for.
	var mask: Image


var busy := false

var _points: Object
var _masks: Object


## Looks at a picture and comes back with what it saw. Only one at a time: null
## means it was still busy with the last.
func look(picture: Image, with_mask := false) -> Sight:
	if busy:
		return null
	busy = true
	var got: Array = [null]
	var id := WorkerThreadPool.add_task(func() -> void: got[0] = _work(picture, with_mask), true)
	var tree := Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	busy = false
	return got[0]


func _work(picture: Image, with_mask: bool) -> Sight:
	var sight := Sight.new()
	if _points == null:
		_points = ClassDB.instantiate("MediaPipeFaceLandmarker")
		if _points == null or not _points.initialize(_options(FaceParts.POINTS), 1, FACES, 0.5, 0.5, 0.5, true, true):
			_points = null
			return sight
	var plain := picture
	if picture.get_format() != Image.FORMAT_RGBA8 or picture.has_mipmaps():
		plain = picture.duplicate()
		plain.clear_mipmaps()
		plain.convert(Image.FORMAT_RGBA8)
	var shown: Object = ClassDB.instantiate("MediaPipeImage")
	shown.image = plain
	var found: Object = _points.detect(shown)
	if found != null:
		for i: int in found.face_landmarks.size():
			sight.faces.append(_seen(found, i, plain.get_size()))
	if with_mask and not sight.faces.is_empty():
		sight.mask = _mask(shown)
	return sight


func _options(part: Dictionary) -> Object:
	var o: Object = ClassDB.instantiate("MediaPipeTaskBaseOptions")
	o.model_asset_buffer = FaceParts.model(part)
	return o


func _seen(found: Object, i: int, size: Vector2i) -> Seen:
	var s := Seen.new()
	s.size = size
	for p: Object in found.face_landmarks[i].landmarks:
		s.points.append(Vector3(p.x * size.x, p.y * size.y, p.z * size.x))
	if i < found.face_blendshapes.size():
		for c: Object in found.face_blendshapes[i].categories:
			s.moods[String(c.category_name)] = float(c.score)
	if i < found.facial_transformation_matrixes.size():
		# The matrix comes the other way over, rows for columns.
		var m: Projection = found.facial_transformation_matrixes[i]
		s.way = Basis(Vector3(m.x.x, m.y.x, m.z.x), Vector3(m.x.y, m.y.y, m.z.y), Vector3(m.x.z, m.y.z, m.z.z)).orthonormalized()
	return s


func _mask(shown: Object) -> Image:
	if _masks == null:
		_masks = ClassDB.instantiate("MediaPipeImageSegmenter")
		if _masks == null or not _masks.initialize(_options(FaceParts.MASKS), 1, "en", false, true):
			_masks = null
			return null
	var got: Object = _masks.segment(shown)
	if got == null or not got.has_category_mask():
		return null
	return got.get_category_mask().image
