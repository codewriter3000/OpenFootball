class_name KickAim
extends Node3D
## The way a kick is aimed, as a line on the turf from where the ball will be
## kicked. It is there until the ball is.

const NEAR := 3.0
const WIDTH := 0.3
const Y := 0.08

var game: FootballMatch
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1, 0.01, 1)
	_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.86, 0.3, 0.6)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func _process(_dt: float) -> void:
	var on := KickView.showing(game) and game.kicking.stage in [KickPlay.Stage.READY, KickPlay.Stage.HELD]
	_mesh.visible = on
	if not on:
		return
	var k := game.kicking
	var from := k.spot()
	var way := KickResolver.line_of(k.yaw())
	var length := (from.z - KickPlay.POSTS_Z) / maxf(-way.z, 0.2) if k.at_goal() else 45.0
	var at := from + way * (NEAR + length) * 0.5
	_mesh.position = Vector3(at.x, Y, at.z)
	_mesh.rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)
	_mesh.scale = Vector3(WIDTH, 1.0, maxf(length - NEAR, 1.0))
