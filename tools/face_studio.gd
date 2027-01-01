extends RefCounted
## A small photographic studio for the game's own heads. It sits one down, turns
## it, and hands back the picture, so that the face finder can be shown faces
## whose every dial is known.

const PICTURE := 640
const CM := 1.0 / 91.44

var port: SubViewport
var stand: Node3D
var camera: Camera3D
var head: HeadModel
var env: Environment
var lights: Array[DirectionalLight3D] = []

var _tree: SceneTree


func _init(tree: SceneTree) -> void:
	_tree = tree
	port = SubViewport.new()
	port.size = Vector2i(PICTURE, PICTURE)
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(port)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.5, 0.55)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6e9f0")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	port.add_child(world)
	for l: Array in [[Vector3(-0.65, 0.65, 0), "fff6ea", 0.75], [Vector3(-0.25, -0.95, 0), "eef3ff", 0.4]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0] + Vector3(0, PI, 0)
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		lights.append(light)
		port.add_child(light)
	stand = Node3D.new()
	port.add_child(stand)
	camera = Camera3D.new()
	camera.near = 0.05
	port.add_child(camera)
	camera.current = true


func sit(look: PlayerLook) -> void:
	if head != null:
		head.free()
	head = HeadModel.new()
	stand.add_child(head)
	head.wear(look, Color.BLUE, 1)
	head.always_near()
	head.show_hair(true)
	head.set_alive(false)


## `way` is turn, lift and roll in degrees, turning to his own left being plus.
func snap(way: Vector3, off_cm: float) -> Image:
	stand.rotation = Vector3(deg_to_rad(way.y), deg_to_rad(way.x), deg_to_rad(way.z))
	camera.look_at_from_position(Vector3(0, 0, -off_cm * CM), Vector3.ZERO)
	camera.fov = rad_to_deg(2.0 * atan(21.0 / off_cm))
	for i in 3:
		await _tree.process_frame
	var picture := port.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	return picture


## The camera's lens in pixels, as `FaceShape` wants it.
static func lens(off_cm: float) -> float:
	return PICTURE * 0.5 * off_cm / 21.0


func close() -> void:
	port.free()
