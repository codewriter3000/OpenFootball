class_name TeamEntrance
extends Node3D
## Before a full game: the person's team runs out of its tunnel and on to the
## field, with High School Hero on the loudspeakers. They break out on the beat
## the band comes in on. Any key, button or click cuts it short.
##
## The match stands still while it lasts, with everything of it put out of
## sight; these are other men, who only look like the ones who will play. It
## goes in the stadium, turned round for the team that has the far end, so in
## here the team always comes from the +Z end.

signal finished

const SONG_FROM := 4.7                 # seconds into the song that it starts at
const BURST := 4.0                     # and the band comes in this long after that
const LENGTH := 16.5
const FADE := 0.4
const PAIR_EVERY := 0.36               # seconds between two pairs out of the tunnel

const TUNNEL_X := -9.0                 # clear of the goal post
const BACK_Z := Stadium.FRONT_Z - 0.3
const MOUTH_Z := BACK_Z - 7.0
const TUNNEL_R := 3.0                  # yards, on the inside
const HUDDLE := Vector3(-2.0, 0.0, 16.0)     # where they gather

var team: TeamData
var sound: StadiumSound
var session: NetSession                # an online game's, or null
var t := 0.0
var leaving := false
var runners: Array[Player] = []
var camera: Camera3D
var _hidden: Array[Node] = []
var _held := {}                        # node -> the process mode it had
var _spots: Array[Vector3] = []
var _black: ColorRect
var _title: Control
var _puffs: Array[CPUParticles3D] = []


## `hold` are the parts of the game that stand still meanwhile, out of sight.
func build(p_team: TeamData, far_end: bool, p_sound: StadiumSound, hold: Array[Node], p_session: NetSession = null) -> void:
	name = "Entrance"
	team = p_team
	sound = p_sound
	session = p_session
	rotation.y = PI if far_end else 0.0
	for n: Node in hold:
		_put_away(n)
	if session != null:
		session.waiting = true
	_tunnel()
	_team()
	camera = Camera3D.new()
	camera.near = 0.2
	camera.far = 500.0
	add_child(camera)
	_look()
	_overlay()


func _put_away(n: Node) -> void:
	_held[n] = n.process_mode
	n.process_mode = Node.PROCESS_MODE_DISABLED
	if n.get("visible") == true:
		n.set("visible", false)
		_hidden.append(n)


# --------------------------------------------------------------- what is there

## A blown-up tunnel in the team's colours against the wall.
func _tunnel() -> void:
	const RIBS := 7
	var each := (BACK_Z - MOUTH_Z) / RIBS
	var stripe: Array[StandardMaterial3D] = []
	for c: Color in [team.primary, team.secondary]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.45
		stripe.append(m)
	for i in RIBS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Half a ring, round in section like anything full of air.
		for a in 24:
			for b in 14:
				for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var up: float = PI * (a + k[0]) / 24.0
					var round_: float = TAU * (b + k[1]) / 14.0
					var out := Vector3(cos(up), sin(up), 0)
					var n := out * cos(round_) + Vector3(0, 0, 1) * sin(round_)
					st.set_normal(n)
					st.add_vertex(out * (TUNNEL_R + each * 0.5) + n * each * 0.56)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat := stripe[i % 2]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.position = Vector3(TUNNEL_X, 0, MOUTH_Z + each * (i + 0.5))
		add_child(mi)
	# It is dark at the far end of it.
	var dark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(TUNNEL_R * 2.3, TUNNEL_R * 2.3)
	dark.mesh = quad
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.01, 0.01, 0.015)
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.material_override = black
	dark.position = Vector3(TUNNEL_X, 0.0, BACK_Z - 0.6)
	add_child(dark)
	# The name over the mouth of it.
	var tm := TextMesh.new()
	tm.text = team.nickname.to_upper()
	tm.font = Stadium.font()
	tm.font_size = 64
	tm.pixel_size = 0.022
	tm.depth = 0.12
	var name_ := MeshInstance3D.new()
	name_.mesh = tm
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color.WHITE
	name_.material_override = ink
	name_.position = Vector3(TUNNEL_X, TUNNEL_R + 1.75, MOUTH_Z + 0.3)
	name_.rotation.y = PI
	add_child(name_)
	for side: float in [-1.0, 1.0]:
		_puffs.append(_smoke(Vector3(TUNNEL_X + side * (TUNNEL_R + 1.5), 0.2, MOUTH_Z - 0.4)))


func _smoke(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 0.5))
	soft.gradient.set_color(1, Color(1, 1, 1, 0.0))
	var m := StandardMaterial3D.new()
	m.albedo_texture = soft
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = m
	p.mesh = quad
	p.amount = 60
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -1.2, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 3.0))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.96, 1.0, 0.8))
	ramp.set_color(1, Color(0.95, 0.96, 1.0, 0.0))
	p.color_ramp = ramp
	p.emitting = false
	p.position = at
	add_child(p)
	return p


## The starters, the quarterback and the leader of the defense at the front.
func _team() -> void:
	var roles: Array[String] = ["QB", "MLB"]
	for i in FC.OFF_ROLES.size():
		for r: String in [FC.OFF_ROLES[i], FC.DEF_ROLES[i]]:
			if r not in roles:
				roles.append(r)
	for i in roles.size():
		var p := Player.new()
		p.setup(team.roster[roles[i]], roles[i], roles[i] in FC.OFF_ROLES, team, true)
		add_child(p)
		@warning_ignore("integer_division")
		var pair := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		p.reset_for_play(Vector3(TUNNEL_X + side * 0.9, 0, MOUTH_Z + 1.2 + pair * 1.3), 0.0, "stance2")
		p.act = Player.Act.FREE
		runners.append(p)
		# Two rings, the first men out on the far side of them.
		var inner := i < 8
		var n := 8 if inner else roles.size() - 8
		var k := i if inner else i - 8
		var a := -PI * 0.5 + side * PI * (floorf(k / 2.0) + 0.5) / (n / 2.0)
		_spots.append(HUDDLE + Vector3(cos(a), 0, sin(a)) * (3.0 if inner else 5.6))


func _overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3                    # under what an online game has to say
	add_child(layer)
	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.modulate.a = 0.0
	layer.add_child(_title)
	_line(team.city.to_upper(), 34, Look.SOFT, -186.0)
	_line(team.nickname.to_upper(), 92, Look.WHITE, -152.0)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)


func _line(words: String, size: int, col: Color, y: float) -> void:
	var l := Look.label(words, size, col, Look.display)
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = 64.0
	l.offset_top = y
	l.add_theme_color_override("font_outline_color", Color(Look.NAVY, 0.85))
	l.add_theme_constant_override("outline_size", 12)
	_title.add_child(l)


# ------------------------------------------------------------------ as it runs

func _ready() -> void:
	camera.current = true
	sound.play_song(SONG_FROM)
	sound.roar(0.55)


func _process(delta: float) -> void:
	if session != null and session.manual:
		_end()                         # the game is over before it began
		return
	var dt := minf(delta, 0.05)
	var before := t
	t += dt
	if before < BURST and t >= BURST:
		sound.roar(0.8)
	if before < BURST - 0.3 and t >= BURST - 0.3:
		for p in _puffs:
			p.emitting = true
	if before < BURST + 5.0 and t >= BURST + 5.0:
		for p in _puffs:
			p.emitting = false
	_run(dt)
	_look()
	_black.color.a = maxf(1.0 - t / 0.6, clampf((t - LENGTH + FADE) / FADE, 0.0, 1.0))
	_title.modulate.a = smoothstep(BURST + 0.2, BURST + 0.6, t) * (1.0 - smoothstep(BURST + 4.0, BURST + 4.6, t))
	if t >= LENGTH:
		_end()


func _run(dt: float) -> void:
	for i in runners.size():
		var p := runners[i]
		@warning_ignore("integer_division")
		var go := BURST + (i / 2) * PAIR_EVERY
		p.want_vel = Vector3.ZERO
		if t >= go:
			var to := _spots[i]
			if p.position.z > MOUTH_Z - 2.0:
				to = Vector3(p.position.x, 0, MOUTH_Z - 4.0)     # straight out first
			var way := to - p.position
			way.y = 0.0
			var far := way.length()
			if far > 0.35 and not p.celebrate:
				p.want_vel = way / far * minf(8.4, 1.5 + far * 2.2)
			else:
				# There: he turns to the others and jumps.
				p.vel = Vector3.ZERO
				var in_ := HUDDLE - p.position
				p.heading = lerp_angle(p.heading, atan2(-in_.x, -in_.z), minf(1.0, dt * 8.0))
				p.rotation.y = p.heading
				p.celebrate = true
		p.integrate(dt)


## Three shots: the mouth of the tunnel, along with them down the field, and
## round them where they gather.
func _look() -> void:
	var from: Vector3
	var to: Vector3
	if t < BURST + 1.5:
		var k := smoothstep(0.0, BURST + 1.5, t)
		from = Vector3(TUNNEL_X + 3.4, lerpf(0.9, 1.5, k), lerpf(MOUTH_Z - 15.0, MOUTH_Z - 10.0, k))
		to = Vector3(TUNNEL_X, 2.3, MOUTH_Z)
		camera.fov = 52.0
	elif t < BURST + 6.2:
		var k := (t - BURST - 1.5) / 4.7
		from = Vector3(lerpf(3.0, 7.0, k), lerpf(1.8, 4.6, k), lerpf(42.0, 6.0, k))
		to = Vector3(lerpf(-7.5, -3.5, k), 1.1, lerpf(55.0, 22.0, k))
		camera.fov = 48.0
	else:
		var k := (t - BURST - 6.2) / (LENGTH - BURST - 6.2)
		var a := lerpf(-2.3, -1.2, k)
		from = HUDDLE + Vector3(cos(a) * 15.0, lerpf(2.2, 5.0, k), sin(a) * 15.0)
		to = HUDDLE + Vector3(0, 2.4, 0)
		camera.fov = 48.0
	camera.position = from
	camera.basis = Basis.looking_at(to - from)


func _input(e: InputEvent) -> void:
	if leaving or not SplashScreen.is_press(e) or session != null and session.manual:
		return
	get_viewport().set_input_as_handled()
	skip()


## Goes to the end of it, by way of the dark.
func skip() -> void:
	if not leaving and t < LENGTH - FADE:
		leaving = true
		t = LENGTH - FADE


func _end() -> void:
	set_process(false)
	leaving = true
	for n: Node in _held:
		n.process_mode = _held[n]
	for n in _hidden:
		n.set("visible", true)
	if session != null:
		session.waiting = false
	finished.emit()
	queue_free()
