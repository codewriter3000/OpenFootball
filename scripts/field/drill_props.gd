class_name DrillProps
extends Node3D
## Draws what a drill has standing on the field: bags, the dummy, a finish
## line, a ring on the grass. The drill only says what and where.

const BAG := Color(0.13, 0.28, 0.62)
const TAPE := Color(0.92, 0.93, 0.95)
const DUMMY := Color(0.80, 0.22, 0.16)
const MARK := Color(1.0, 0.86, 0.3)

var game: DrillMatch
var _kinds: Array[String] = []
var _nodes: Array[Node3D] = []


func _process(_dt: float) -> void:
	if game == null or game.drill == null:
		return
	var list := game.drill.props(game)
	var kinds: Array[String] = []
	for p: Dictionary in list:
		kinds.append("%s %.2f" % [p["kind"], float(p.get("wide", 0.0))])
	if kinds != _kinds:
		_kinds = kinds
		for n: Node3D in _nodes:
			n.queue_free()
		_nodes.clear()
		for p: Dictionary in list:
			var n := _make(p["kind"], float(p.get("wide", 1.0)), String(p.get("says", "")), float(p.get("thick", 0.12)))
			add_child(n)
			_nodes.append(n)
	for i in list.size():
		_nodes[i].transform = Transform3D(list[i].get("turn", Basis.IDENTITY), list[i]["at"])


func _make(kind: String, wide: float, says: String, thick: float) -> Node3D:
	var n := Node3D.new()
	match kind:
		"bag":           # a long bag lying along the lane
			_part(n, _roll(0.24, 1.6), Vector3(0.0, 0.24, 0.0), BAG, true)
			for z: float in [-0.55, 0.55]:
				_part(n, _roll(0.247, 0.09), Vector3(0.0, 0.24, z), TAPE, true)
		"dummy":
			_part(n, _roll(0.42, 0.16), Vector3(0.0, 0.08, 0.0), Color(0.15, 0.15, 0.17))
			_part(n, _roll(0.30, 1.35), Vector3(0.0, 0.83, 0.0), DUMMY)
			_part(n, _roll(0.306, 0.12), Vector3(0.0, 1.05, 0.0), TAPE)
			var head := SphereMesh.new()
			head.radius = 0.2
			head.height = 0.4
			_part(n, head, Vector3(0.0, 1.65, 0.0), DUMMY)
		"line":
			var strip := BoxMesh.new()
			strip.size = Vector3(wide, 0.02, 0.22)
			_glow(_part(n, strip, Vector3(0.0, 0.03, 0.0), MARK), 0.9)
		"spot":          # a box painted on the grass, with a sign standing over it
			for side: Array in [[Vector3(wide * 2.0, 0.02, 0.22), Vector3(0.0, 0.03, 1.0)], [Vector3(wide * 2.0, 0.02, 0.22), Vector3(0.0, 0.03, -1.0)],
					[Vector3(0.22, 0.02, 2.2), Vector3(-wide, 0.03, 0.0)], [Vector3(0.22, 0.02, 2.2), Vector3(wide, 0.03, 0.0)]]:
				var edge := BoxMesh.new()
				edge.size = side[0]
				_glow(_part(n, edge, side[1], MARK), 0.95)
			var fill := BoxMesh.new()
			fill.size = Vector3(wide * 2.0, 0.01, 2.0)
			_glow(_part(n, fill, Vector3(0.0, 0.02, 0.0), MARK), 0.3)
			var sign := Label3D.new()
			sign.text = says
			sign.font_size = 96
			sign.pixel_size = 0.013
			sign.outline_size = 24
			sign.modulate = MARK
			sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sign.position = Vector3(0.0, 3.4, -1.0)
			n.add_child(sign)
		"ring":
			var ring := TorusMesh.new()
			ring.outer_radius = wide
			ring.inner_radius = wide - thick
			ring.rings = 48
			var m := _part(n, ring, Vector3(0.0, 0.04, 0.0), MARK)
			m.scale.y = 0.2
			_glow(m, 0.75)
	return n


func _roll(r: float, length: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = length
	c.radial_segments = 16
	return c


func _part(to: Node3D, mesh: Mesh, at: Vector3, col: Color, lying: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	if lying:
		m.rotation.x = PI * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	m.material_override = mat
	to.add_child(m)
	return m


## Paint, not a thing: no shading and no shadow.
func _glow(m: MeshInstance3D, alpha: float) -> void:
	var mat: StandardMaterial3D = m.material_override
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = alpha
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
