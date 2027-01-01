class_name FieldArt
extends Node3D
## Play art painted on the turf before the snap: each receiver's route in his
## button colour and the run path. Shown briefly when the offense comes to the
## line, and whenever the play-art button is held.

const WIDTH := 0.26
const Y := 0.07
const SHOW_TIME := 2.5

var game: FootballMatch
var _mesh: MeshInstance3D
var _built_for: PlayData = null
var _built_at := Vector2.ZERO


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func _process(_dt: float) -> void:
	var show := false
	if game != null and game.state == FootballMatch.State.PRE_SNAP and game.play != null and game.play.unit == "":
		show = game.input.show_art_held()
		# The offense sees its own play for a moment as it comes to the line.
		# Not when the computer has the ball and a person is defending: that
		# would hand him the play.
		# And again for a moment whenever he changes something.
		if minf(game.state_t, game.state_t - game.line_note_at) < SHOW_TIME and (game.is_human(game.input) or not game.is_human(game.def_input)):
			show = true
		if game.showing_ratings() or game.hides_offense():
			show = false
		var at := Vector2(game.ball_x, game.los_z)
		if show and (_built_for != game.play or _built_at != at):
			_rebuild()
			_built_for = game.play
			_built_at = at
	_mesh.visible = show


func _world(v: Vector2) -> Vector3:
	var p := FieldGeo.clamp_to_field(FieldGeo.play_to_world(v, game.ball_x, game.los_z), 0.5)
	p.y = Y
	return p


func _rebuild() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var play := game.play
	if not play.motion.is_empty():
		var last := _world(play.positions[play.motion["role"]])
		for v: Vector2 in play.motion["path"]:
			_ribbon(st, last, _world(v), Color(0.62, 0.90, 1.0, 0.55), 0.5)
			last = _world(v)
		any = true
	for role: String in play.assign:
		var a: Dictionary = play.assign[role]
		var pts: Array[Vector3] = []
		for v: Vector2 in PlayArt.trace(play, role):
			pts.append(_world(v))
		var col := Color(1, 1, 1, 0.8)
		var wide := 1.0
		var arrow := true
		match a["type"]:
			"route":
				var button: int = a.get("button", -1)
				if button >= 0:
					var bc: Color = FC.BUTTON_COLORS[button]
					col = Color(bc.r, bc.g, bc.b, 0.85)
				arrow = not a["settle"]
			"run", "qb_run":
				pass
			"qb_option":
				col = Color(1.0, 0.86, 0.3, 0.6)
				wide = 0.6
			"pitch", "fake", "via":
				col = Color(1, 1, 1, 0.5)
				wide = 0.6
			"block", "pass_block":
				col = Color(0.80, 0.86, 0.92, 0.5)
				wide = 0.5
				arrow = false
			"qb_handoff", "qb_toss", "qb_pa", "qb_pass":
				col = Color(1.0, 0.86, 0.3, 0.45)
				wide = 0.5
			_:
				continue
		for i in range(1, pts.size()):
			_ribbon(st, pts[i - 1], pts[i], col, wide)
			any = true
		if pts.size() >= 2:
			_tip(st, pts[pts.size() - 2], pts[pts.size() - 1], col, arrow)
	_mesh.mesh = st.commit() if any else null


func _ribbon(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, wide: float = 1.0) -> void:
	var dir := b - a
	if dir.length() < 0.01:
		return
	var side := Vector3(-dir.z, 0, dir.x).normalized() * WIDTH * wide * 0.5
	for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
		st.set_color(col)
		st.add_vertex(v)


func _tip(st: SurfaceTool, a: Vector3, b: Vector3, col: Color, arrow: bool) -> void:
	var dir := (b - a).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var verts: Array[Vector3] = []
	if arrow:
		verts = [b + dir * 1.1, b + side * 0.6, b - side * 0.6]
	else:
		verts = [b - side * 0.7 - dir * 0.13, b + side * 0.7 - dir * 0.13, b + side * 0.7 + dir * 0.13,
			b - side * 0.7 - dir * 0.13, b + side * 0.7 + dir * 0.13, b - side * 0.7 + dir * 0.13]
	for v: Vector3 in verts:
		st.set_color(col)
		st.add_vertex(v)
