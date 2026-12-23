class_name UniformPreview
extends SubViewportContainer
## Shows a team's home and away uniforms on two of the real player figures,
## so what you pick is what takes the field.

var _root: Node3D
var _figures: Array[Node3D] = []


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(380, 250)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_root = Node3D.new()
	vp.add_child(_root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.33, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 2.6, 0.0)
	sun.light_energy = 0.9
	_root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	_root.add_child(cam)
	cam.position = Vector3(0.0, 1.25, -5.4)
	cam.rotation = Vector3(-0.03, PI, 0.0)
	cam.current = true


## Dresses the figures in these two colours: home on the left, away on the right.
func show_colours(primary: Color, secondary: Color) -> void:
	for f: Node3D in _figures:
		_root.remove_child(f)
		f.queue_free()
	_figures.clear()
	# Home facing us, home from behind, away facing us. The camera looks along +Z,
	# so +X is the left of the picture.
	for spec: Array in [[Uniform.HOME, 1.35, -0.35], [Uniform.HOME, 0.0, PI - 0.5], [Uniform.AWAY, -1.35, 0.35]]:
		var t := TeamData.new()
		t.primary = primary
		t.secondary = secondary
		Uniform.dress(t, spec[0])
		var fig := PlayerFigure.new()
		_root.add_child(fig)
		fig.build(t, 12, 1.0, 1)
		fig.position = Vector3(spec[1], 0.0, 0.0)
		fig.rotation.y = spec[2]
		_figures.append(fig)
