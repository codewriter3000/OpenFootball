class_name Field
extends Node3D
## Builds the ground in code: turf with everything painted on it, sky and
## lighting, the stadium round it (Stadium), and the scrimmage / first-down
## lines. One world unit is a yard.

const OUTLINE := 0.22             # yards of edge round the lettering
const TURF := preload("res://scripts/field/turf.gdshader")
const PAINT := preload("res://scripts/field/paint.gdshader")
const SKY := preload("res://scripts/field/sky.gdshader")
const LINE := Color(0.95, 0.95, 0.95)
const LINE_Y := 0.02

static var _grain: Texture2D

var game: FootballMatch
var los_line: MeshInstance3D
var fd_line: MeshInstance3D
var _stadium: Node3D         # everything that turns round when the teams swap ends
var _bowl: Stadium


## `off` is the team whose end zone is behind the offense to begin with.
func build(off: TeamData, def: TeamData) -> void:
	_stadium = Node3D.new()
	_stadium.name = "Stadium"
	add_child(_stadium)
	_environment()
	_turf(off, def)
	_lettering(off, def)
	_ground()
	_bowl = Stadium.new()
	_stadium.add_child(_bowl)
	_bowl.build(off, def)
	los_line = _marker_line(Color(0.20, 0.45, 1.0, 0.85))
	fd_line = _marker_line(Color(1.0, 0.86, 0.10, 0.9))


## The offense always faces the same way, so when the ball changes hands it is
## the stadium that turns: each team keeps its own end zone and sideline.
func set_flipped(flipped: bool) -> void:
	_stadium.rotation.y = PI if flipped else 0.0


## Something that belongs to the stadium, and turns round with it.
func furnish(thing: Node3D) -> void:
	_stadium.add_child(thing)


## How wild the crowd is, from 0 to 1.
func cheer(how: float) -> void:
	_bowl.cheer(how)


func _process(_dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and _bowl != null:
		_bowl.clear_for(_stadium.to_local(camera.global_position))
	if game == null or game.drive == null:
		return
	_bowl.show_score(game.rules)
	var show := game.visible and game.state != FootballMatch.State.DRIVE_OVER and game.state != FootballMatch.State.GAME_OVER
	los_line.visible = show
	fd_line.visible = show and not game.drive.goal_to_go()
	los_line.position.z = FieldGeo.z_from_yards(game.drive.ball_on)
	fd_line.position.z = FieldGeo.z_from_yards(game.drive.line_to_gain)


# ------------------------------------------------------------ pieces

## The one noise picture the grass, the paint and the clouds are all made from.
static func grain() -> Texture2D:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 3
		var img := n.get_seamless_image(512, 512)
		img.generate_mipmaps()
		_grain = ImageTexture.create_from_image(img)
	return _grain


func _environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY
	sky_mat.set_shader_parameter("grain", grain())
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	_stadium.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_color = Color(1.0, 0.965, 0.90)
	sun.light_energy = 1.45
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.04
	_stadium.add_child(sun)


## The turf and all its lines are one sheet and one shader; only lettering is
## laid on top of it.
func _turf(off: TeamData, def: TeamData) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(Stadium.FRONT_X, Stadium.FRONT_Z) * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = TURF
	mat.set_shader_parameter("grain", grain())
	mat.set_shader_parameter("digits", BlockDigits.texture())
	mat.set_shader_parameter("end_far", _end_colour(def))
	mat.set_shader_parameter("end_near", _end_colour(off))
	mat.set_shader_parameter("line_colour", LINE)
	mat.set_shader_parameter("half_width", FC.HALF_WIDTH)
	mat.set_shader_parameter("goal_z", FC.GOAL_Z)
	mat.set_shader_parameter("end_depth", FC.END_DEPTH)
	mat.set_shader_parameter("hash_x", FC.HASH_X)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stadium.add_child(mi)


## Darker than the shirts, so the players stand out against it.
func _end_colour(team: TeamData) -> Color:
	return team.primary.darkened(0.2)


func _lettering(off: TeamData, def: TeamData) -> void:
	var zc := FC.GOAL_Z + FC.END_DEPTH * 0.5
	for side: float in [-1.0, 1.0]:
		var team := def if side < 0.0 else off
		var under := _end_colour(team)
		var ink := Uniform.readable(team.secondary, under, 1.8)
		var edge := LINE if Uniform.contrast(ink, LINE) > 1.5 else Color(0.05, 0.05, 0.06)
		_painted(team.nickname, Vector3(0, 0.0, side * zc), PI if side > 0.0 else 0.0, 5.2, 42.0, ink, edge)
	var ink_mid := off.primary
	_painted(off.abbr, Vector3.ZERO, 0.0, 4.6, 14.0, ink_mid, LINE if Uniform.contrast(ink_mid, LINE) > 1.5 else Color(0.05, 0.05, 0.06))


## Words on the grass with an outline, as big as fits in `high` by `wide` yards.
func _painted(words: String, at: Vector3, yaw: float, high: float, wide: float, ink: Color, edge: Color) -> void:
	var face := FontVariation.new()
	face.base_font = Stadium.font()
	face.spacing_glyph = 7
	var tm := TextMesh.new()
	tm.text = words.to_upper()
	tm.font = face
	tm.font_size = 64
	tm.pixel_size = 0.1
	tm.depth = 0.0
	var box := tm.get_aabb()
	if box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	var size := minf(high / box.size.y, wide / box.size.x)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	var middle := turn * Vector3(box.get_center().x * size, box.get_center().y * size, 0.0)
	# The outline is the same words again underneath, moved out every way.
	var ring := MultiMesh.new()
	ring.transform_format = MultiMesh.TRANSFORM_3D
	ring.mesh = tm
	ring.instance_count = 16
	for i in 16:
		var out := turn * (Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 16.0) * OUTLINE)
		ring.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(size, size, 1.0)), out - middle))
	var under := MultiMeshInstance3D.new()
	under.multimesh = ring
	under.position = at + Vector3(0, 0.010, 0)
	var over := MeshInstance3D.new()
	over.mesh = tm
	over.transform = Transform3D(turn.scaled_local(Vector3(size, size, 1.0)), at + Vector3(0, 0.018, 0) - middle)
	for piece: GeometryInstance3D in [under, over]:
		var mat := ShaderMaterial.new()
		mat.shader = PAINT
		mat.set_shader_parameter("grain", grain())
		mat.set_shader_parameter("colour", ink if piece == over else edge)
		piece.material_override = mat
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stadium.add_child(piece)


func _ground() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.22, 0.21)
	mat.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position.y = -0.06
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stadium.add_child(mi)


func _marker_line(c: Color) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(FC.HALF_WIDTH * 2.0, 0.28)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0, LINE_Y + 0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
