class_name PlayerPreview
extends SubViewportContainer
## The man being made, standing in the light. He turns when he is dragged or
## the right stick is pushed, and a click on a part of him says which it was.

signal pointed(group: String)    # a part of him was clicked

const FACE := ["head", "eyes", "brows", "nose", "mouth", "ears", "skin", "hair", "beard"]
## Where the parts of his head are, from the middle of it, in yards.
const FACE_PARTS := [
	["eyes", Vector3(0.036, 0.008, -0.105)], ["eyes", Vector3(-0.036, 0.008, -0.105)],
	["brows", Vector3(0.036, 0.036, -0.108)], ["brows", Vector3(-0.036, 0.036, -0.108)],
	["nose", Vector3(0.0, -0.022, -0.13)], ["mouth", Vector3(0.0, -0.062, -0.115)],
	["ears", Vector3(0.09, -0.005, 0.0)], ["ears", Vector3(-0.09, -0.005, 0.0)],
	["hair", Vector3(0.0, 0.12, -0.04)], ["hair", Vector3(0.0, 0.05, 0.11)],
	["skin", Vector3(0.06, -0.028, -0.08)], ["skin", Vector3(-0.06, -0.028, -0.08)],
	["head", Vector3(0.0, -0.115, -0.09)], ["beard", Vector3(0.06, -0.085, -0.06)], ["beard", Vector3(-0.06, -0.085, -0.06)],
]
## And of the rest of him, as shares of how tall he is.
const BODY_PARTS := [
	["head", Vector3(0.0, 0.93, 0.0)], ["body", Vector3(0.0, 0.70, 0.0)], ["body", Vector3(0.0, 0.52, 0.0)],
	["body", Vector3(0.05, 0.38, 0.0)], ["body", Vector3(-0.05, 0.38, 0.0)], ["ink", Vector3(0.15, 0.62, 0.0)], ["ink", Vector3(-0.15, 0.62, 0.0)],
	["gear", Vector3(0.05, 0.03, 0.0)], ["gear", Vector3(-0.05, 0.03, 0.0)], ["gear", Vector3(0.16, 0.45, 0.0)], ["gear", Vector3(-0.16, 0.45, 0.0)],
]

var view := "body"               # face, chest or body
var helmet := false
var turn := 0.0
var closer := 1.0
var fig: PlayerFigure
var man: Player

var _port: SubViewport
var _stand: Node3D
var _cam: Camera3D
var _tall := 2.0
var _entry: PlayerFile.Entry
var _team: TeamData
var _stale := false
var _show_t := 0.0
var _from := Vector2.ZERO
var _down := false
var _dragged := false
var _at := Vector3.ZERO          # what the camera looks at, and from how far
var _far := 5.0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.gui_disable_input = true
	_port.msaa_3d = Viewport.MSAA_4X
	_port.scaling_3d_scale = 1.5     # hair is fine, and this is as near as anyone sees it
	add_child(_port)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Look.PANEL
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aebdd2")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	var world := WorldEnvironment.new()
	world.environment = env
	_port.add_child(world)
	for l: Array in [[Vector3(-0.65, 0.65, 0), "fff1df", 1.25, true], [Vector3(-0.25, -0.95, 0), "bcd2ff", 0.4, false], [Vector3(-0.7, 2.7, 0), "e4eeff", 0.8, false]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0] + Vector3(0, PI, 0)
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		light.shadow_enabled = l[3]
		light.directional_shadow_max_distance = 12.0
		_port.add_child(light)
	_stand = Node3D.new()
	_port.add_child(_stand)
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.85
	shape.bottom_radius = 0.92
	shape.height = 0.08
	shape.radial_segments = 64
	disc.mesh = shape
	disc.position.y = -0.04
	var m := StandardMaterial3D.new()
	m.albedo_color = Look.LINE
	m.roughness = 0.6
	disc.material_override = m
	_port.add_child(disc)
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.05
	_port.add_child(_cam)
	_cam.current = true
	man = Player.new()
	_aim(1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(man):
		man.free()


## Shows him as he is now. Drawn once a frame however often he changes.
func show_man(e: PlayerFile.Entry, team: TeamData) -> void:
	_entry = e
	_team = team
	_stale = true


func celebrate(seconds: float = 3.0) -> void:
	_show_t = seconds


func wear_helmet(on: bool) -> void:
	helmet = on
	if fig != null:
		fig.bare_head(not on)


func look_at_part(group: String) -> void:
	view = "face" if group in FACE else "chest" if group in ["ink", "demeanor"] else "body"
	closer = 1.0


func _build() -> void:
	_stale = false
	var old := fig
	var look := _entry.player.looks().copy()
	fig = PlayerFigure.new()
	_stand.add_child(fig)
	fig.build(_team, _entry.player.number, 1.0, _entry.player.skin, look)
	fig.face.always_near()
	fig.ring.visible = false
	fig.bare_head(not helmet)
	_tall = look.dial("height") / 36.0
	if old != null:
		fig.clock = old.clock
		fig._mood = old._mood
		fig._still_t = old._still_t
		old.queue_free()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _stale and _entry != null:
		_build()
	if fig == null:
		return
	turn += Input.get_axis("rs_left", "rs_right") * 2.6 * dt
	_show_t = maxf(_show_t - dt, 0.0)
	man.anim = "celebrate" if _show_t > 0.0 else "idle"
	var ease_was := PlayerFigure.at_ease
	PlayerFigure.at_ease = true
	fig.tick(dt, man)
	PlayerFigure.at_ease = ease_was
	_stand.rotation.y = turn
	_aim(1.0 - exp(-7.0 * dt))


func _aim(share: float) -> void:
	var to := Vector3(0, _tall * 0.47, 0)
	var far := _tall * 2.7
	if view == "face":
		to = Vector3(0, (_stand.global_transform.affine_inverse() * fig.head.global_position).y + PlayerFigure.HEAD_Y * 0.8, 0)
		far = 1.08
	elif view == "chest":
		to = Vector3(0, _tall * 0.76, 0)
		far = 2.5
	var wide := size.x / maxf(size.y, 1.0)
	far *= maxf(1.0, 0.62 / maxf(wide, 0.1)) * closer
	_at = _at.lerp(to, share)
	_far = lerpf(_far, far, share)
	_cam.look_at_from_position(_at + Vector3(0, _far * 0.035, -_far), _at)


## The part of him under that spot, or "".
func part_at(spot: Vector2) -> String:
	if fig == null:
		return ""
	var best := ""
	var near := 60.0 if view != "body" else 90.0
	var points: Array = []
	if view == "face" or view == "chest":
		var mid := fig.head.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, PlayerFigure.HEAD_Y, 0))
		for p: Array in FACE_PARTS:
			var at := mid * (p[1] as Vector3)
			# Not through the back of his head.
			if (at - mid.origin).normalized().dot((_cam.global_position - mid.origin).normalized()) > -0.05:
				points.append([p[0], at])
	if view != "face":
		for p: Array in BODY_PARTS:
			if view == "body" or p[0] != "head":
				points.append([p[0], _stand.global_transform * ((p[1] as Vector3) * _tall)])
	for p: Array in points:
		var away := _cam.unproject_position(p[1]).distance_to(spot)
		if away < near:
			near = away
			best = p[0]
	return best


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_from = e.position
				_dragged = false
			elif _down and not _dragged:
				var part := part_at(e.position)
				if part != "":
					pointed.emit(part)
			_down = e.pressed
			accept_event()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			closer = clampf(closer * (0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087), 0.55, 1.7)
			accept_event()
	elif e is InputEventMouseMotion and _down:
		if e.position.distance_to(_from) > 6.0:
			_dragged = true
		if _dragged:
			turn += e.relative.x * 0.011
		accept_event()
