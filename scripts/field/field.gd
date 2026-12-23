class_name Field
extends Node3D
## Builds the stadium in code: turf, markings, numbers, end zones, goal posts,
## lighting, and the scrimmage / first-down lines. One world unit is a yard.

const TURF_A := Color(0.16, 0.42, 0.17)
const TURF_B := Color(0.19, 0.47, 0.20)
const LINE := Color(0.95, 0.95, 0.95)
const LINE_Y := 0.02

var game: FootballMatch
var los_line: MeshInstance3D
var fd_line: MeshInstance3D
var _stadium: Node3D         # everything that turns round when the teams swap ends


## `off` is the team whose end zone is behind the offense to begin with.
func build(off: TeamData, def: TeamData) -> void:
	_stadium = Node3D.new()
	_stadium.name = "Stadium"
	add_child(_stadium)
	_environment()
	_turf(off, def)
	_markings()
	_numbers()
	_end_zone_text(off, def)
	_goal_posts()
	_surround(off, def)
	los_line = _marker_line(Color(0.20, 0.45, 1.0, 0.85))
	fd_line = _marker_line(Color(1.0, 0.86, 0.10, 0.9))


## The offense always faces the same way, so when the ball changes hands it is
## the stadium that turns: each team keeps its own end zone and sideline.
func set_flipped(flipped: bool) -> void:
	_stadium.rotation.y = PI if flipped else 0.0


func _process(_dt: float) -> void:
	if game == null or game.drive == null:
		return
	var show := game.state != FootballMatch.State.DRIVE_OVER and game.state != FootballMatch.State.GAME_OVER
	los_line.visible = show
	fd_line.visible = show and not game.drive.goal_to_go()
	los_line.position.z = FieldGeo.z_from_yards(game.drive.ball_on)
	fd_line.position.z = FieldGeo.z_from_yards(game.drive.line_to_gain)


# ------------------------------------------------------------ helpers

func _quad(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, c: Color) -> void:
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var cc := Vector3(x1, y, z1)
	var d := Vector3(x0, y, z1)
	for v: Vector3 in [a, b, cc, a, cc, d]:
		st.set_normal(Vector3.UP)
		st.set_color(c)
		st.add_vertex(v)


func _commit(st: SurfaceTool, shaded: bool) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	if not shaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stadium.add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_stadium.add_child(mi)
	return mi


func _flat_label(text: String, pos: Vector3, yaw: float, font_size: int, pixel: float, c: Color) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = font_size
	lab.pixel_size = pixel
	lab.outline_size = 0
	lab.modulate = c
	lab.shaded = false
	lab.double_sided = true
	lab.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	lab.position = pos
	lab.rotation = Vector3(-PI * 0.5, yaw, 0.0)
	_stadium.add_child(lab)


# ------------------------------------------------------------ pieces

func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.42, 0.78)
	sky_mat.sky_horizon_color = Color(0.66, 0.78, 0.92)
	sky_mat.ground_bottom_color = Color(0.10, 0.14, 0.10)
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.72)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stadium.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.04
	_stadium.add_child(sun)


func _turf(off: TeamData, def: TeamData) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := FC.HALF_WIDTH
	# Five-yard mowing stripes between the goal lines.
	for i in 20:
		var z0 := -FC.GOAL_Z + i * 5.0
		_quad(st, -w, w, z0, z0 + 5.0, 0.0, TURF_A if i % 2 == 0 else TURF_B)
	# End zones in team colours, darkened so the players stand out.
	_quad(st, -w, w, -FC.GOAL_Z - FC.END_DEPTH, -FC.GOAL_Z, 0.0, def.primary.darkened(0.25))
	_quad(st, -w, w, FC.GOAL_Z, FC.GOAL_Z + FC.END_DEPTH, 0.0, off.primary.darkened(0.15))
	# Apron around the field.
	var apron := Color(0.13, 0.33, 0.14)
	var ez := FC.GOAL_Z + FC.END_DEPTH
	_quad(st, -w - 12.0, -w, -ez - 12.0, ez + 12.0, 0.0, apron)
	_quad(st, w, w + 12.0, -ez - 12.0, ez + 12.0, 0.0, apron)
	_quad(st, -w, w, -ez - 12.0, -ez, 0.0, apron)
	_quad(st, -w, w, ez, ez + 12.0, 0.0, apron)
	_commit(st, true)


func _markings() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := FC.HALF_WIDTH
	var ez := FC.GOAL_Z + FC.END_DEPTH
	var y := LINE_Y
	# Boundary.
	_quad(st, -w - 1.6, -w, -ez - 1.6, ez + 1.6, y, LINE)
	_quad(st, w, w + 1.6, -ez - 1.6, ez + 1.6, y, LINE)
	_quad(st, -w, w, -ez - 1.6, -ez, y, LINE)
	_quad(st, -w, w, ez, ez + 1.6, y, LINE)
	# Yard lines every five, heavier goal lines.
	for i in 21:
		var z := -FC.GOAL_Z + i * 5.0
		var half := 0.11 if (i == 0 or i == 20) else 0.06
		_quad(st, -w, w, z - half, z + half, y, LINE)
	# One-yard hash marks.
	for i in range(1, 100):
		if i % 5 == 0:
			continue
		var z := -FC.GOAL_Z + i
		for hx: float in [-FC.HASH_X, FC.HASH_X]:
			_quad(st, hx - 0.33, hx + 0.33, z - 0.05, z + 0.05, y, LINE)
		_quad(st, -w + 0.1, -w + 0.75, z - 0.05, z + 0.05, y, LINE)
		_quad(st, w - 0.75, w - 0.1, z - 0.05, z + 0.05, y, LINE)
	_commit(st, true)


func _numbers() -> void:
	var x := FC.HALF_WIDTH - 10.5
	for i in range(1, 10):
		var yards := i * 10
		var z := FieldGeo.z_from_yards(yards)
		var shown := yards if yards <= 50 else 100 - yards
		var text := "%d %d" % [shown / 10, shown % 10]
		# Read from the nearer sideline, as on a real field.
		_flat_label(text, Vector3(-x, LINE_Y + 0.01, z), -PI * 0.5, 180, 0.011, LINE)
		_flat_label(text, Vector3(x, LINE_Y + 0.01, z), PI * 0.5, 180, 0.011, LINE)


func _end_zone_text(off: TeamData, def: TeamData) -> void:
	var zc := FC.GOAL_Z + FC.END_DEPTH * 0.5
	_flat_label(def.nickname.to_upper(), Vector3(0, LINE_Y + 0.01, -zc), 0.0, 220, 0.026, Uniform.readable(def.secondary, def.primary.darkened(0.25), 1.8))
	_flat_label(off.nickname.to_upper(), Vector3(0, LINE_Y + 0.01, zc), PI, 220, 0.026, Uniform.readable(off.secondary, off.primary.darkened(0.15), 1.8))


func _goal_posts() -> void:
	var yellow := Color(0.95, 0.80, 0.10)
	for side: float in [-1.0, 1.0]:
		var z := side * (FC.GOAL_Z + FC.END_DEPTH + 0.3)
		_box(Vector3(0.22, 3.33, 0.22), Vector3(0, 1.67, z), yellow)
		_box(Vector3(6.4, 0.2, 0.2), Vector3(0, 3.33, z), yellow)
		_box(Vector3(0.16, 10.0, 0.16), Vector3(-3.08, 8.33, z), yellow)
		_box(Vector3(0.16, 10.0, 0.16), Vector3(3.08, 8.33, z), yellow)


func _surround(off: TeamData, def: TeamData) -> void:
	var w := FC.HALF_WIDTH + 12.0
	var l := FC.GOAL_Z + FC.END_DEPTH + 12.0
	# Ground beyond the apron.
	var ground := _box(Vector3(400, 0.1, 400), Vector3(0, -0.07, 0), Color(0.11, 0.24, 0.12))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Low boards in team colours.
	var board_a := off.primary.darkened(0.1)
	var board_b := def.primary.darkened(0.1)
	_box(Vector3(0.5, 1.3, l * 2.0), Vector3(-w, 0.65, 0), board_a)
	_box(Vector3(0.5, 1.3, l * 2.0), Vector3(w, 0.65, 0), board_b)
	_box(Vector3(w * 2.0, 1.3, 0.5), Vector3(0, 0.65, -l), board_b)
	_box(Vector3(w * 2.0, 1.3, 0.5), Vector3(0, 0.65, l), board_a)
	# Stepped stands.
	var concrete := Color(0.34, 0.36, 0.40)
	var seats := [Color(0.22, 0.26, 0.34), Color(0.27, 0.30, 0.38), Color(0.20, 0.23, 0.30)]
	for tier in 3:
		var h := 4.0 + tier * 5.0
		var depth := 9.0
		var off_x := w + 4.5 + tier * depth
		var c: Color = seats[tier]
		for side: float in [-1.0, 1.0]:
			_box(Vector3(depth, h, l * 2.0 + tier * 16.0), Vector3(side * off_x, h * 0.5, 0), c)
			var off_z := l + 4.5 + tier * depth
			_box(Vector3(w * 2.0 + tier * 16.0, h, depth), Vector3(0, h * 0.5, side * off_z), c)
	_box(Vector3(2.0, 22.0, 2.0), Vector3(-w - 30.0, 11.0, -l - 30.0), concrete)
	_box(Vector3(2.0, 22.0, 2.0), Vector3(w + 30.0, 11.0, -l - 30.0), concrete)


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
