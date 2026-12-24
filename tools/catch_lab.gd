extends Node3D
## The catch lab. Stages each catch situation with the real match code and
## saves contact sheets of it from three cameras, so catching can be judged by
## looking at it rather than by whether the tests pass.
##
##   godot --path . --fixed-fps 60 res://tools/catch_lab.tscn -- --out=DIR
##
## Options after `--`:
##   --out=DIR        where the sheets go (needed)
##   --cases=a,b      which cases (see catch_cases.gd); all of them if left out
##   --views=a,b      side, front, game; all three if left out
##   --tight          also a sheet of every frame round the catch
##   --frames         also every frame as its own picture
##   --list           print the cases and stop
##   --dist=N         how far off the close cameras stand, in yards (6.2)
##   --gallery        instead: one picture of every pose that is not a catch
##
## Each case throws one fixed pass. The catch itself is a roll of the dice, so
## the lab first plays the case without a window on one seed after another until
## the roll comes out the way the case is meant to show, then plays that seed
## again with the cameras on. Nothing in the game knows it is being staged.
##
## `side` looks across the ball's path, `front` back up it toward the passer,
## and `game` is the real game camera with the receiver icons over it, cut
## down to the area round the catch.

const DT := 1.0 / 60.0
const VIEW := Vector2i(400, 400)
const GAME := Vector2i(1280, 720)
const CROP := Vector2i(240, 180)             # of the game camera's picture, round the receiver
const TILE := Vector2i(300, 300)
const GAME_TILE := Vector2i(300, 225)
const COLS := 6
const WIDE := [-27, 45, 3]          # first frame, last frame and step, from the touch
const TIGHT := [-9, 15, 1]
const MAX_SEEDS := 400
const LEAD := 0.75                  # seconds before the touch the pictures start

var out_dir := ""
var want_cases: Array[String] = []
var want_views: Array[String] = ["side", "front", "game"]
var tight := false
var every_frame := false
var gallery := false
var dist := 6.2                     # how far the close cameras stand off

var _world: Node3D
var _views := {}                    # name -> SubViewport
var _cams := {}                     # name -> Camera3D
var _labels := {}                   # name -> Label
var _report: Array[String] = []


## Does what a case tells it to and nothing else.
class LabInput extends InputProvider:
	var style: int = FC.CATCH_NONE
	var press := 0.3
	var on_ball: int = FC.PLAY_NONE
	var _pressed := false
	var _run := false

	func tick(g: FootballMatch, _dt: float) -> void:
		_run = g.pass_caught and g.phase == FootballMatch.Phase.CARRIER

	func manual_defense() -> bool:
		return true

	func snap_pressed() -> bool:
		return true

	func move_vector() -> Vector2:
		return Vector2(0, 1) if _run else Vector2.ZERO

	func sprint_held() -> bool:
		return true

	func ball_play_held() -> int:
		return on_ball

	var left := 9.0             # seconds until the ball gets there, kept up to date by the lab

	func catch_pressed() -> int:
		if _pressed or style == FC.CATCH_NONE or left > press:
			return FC.CATCH_NONE
		_pressed = true
		return style


## Runs in a straight line at one speed, whatever the ball does.
class LineRunner extends RouteRunner:
	var line_vel := Vector3.ZERO

	func tick(p: Player, g: FootballMatch, dt: float) -> void:
		if g.ball.state == Ball.S.PASS and g.ball.target == p:
			super(p, g, dt)             # for where he looks
			p.want_vel = line_vel
			return
		super(p, g, dt)


## Goes straight at the receiver and hits him.
class Hunter extends Brain:
	var prey: Player

	func tick(p: Player, _g: FootballMatch, _dt: float) -> void:
		var to := Steering.flat(prey.position + prey.vel * 0.12 - p.position)
		p.want_vel = to.normalized() * p.top_speed()


## Numbers that point at frames worth looking at. They are not the pass mark.
class Measure:
	var gap_touch := 9.0        # nearest palm to the ball in the first frames it is his
	var gap_held := 0.0         # the furthest the ball gets from the nearer palm while he secures it
	var gap_held_at := 0
	var ball_pop := 0.0         # the furthest the drawn ball moves in one frame once it is his
	var ball_pop_at := 0
	var palm_pop := 0.0         # the furthest a palm moves in one frame, in his own space
	var palm_pop_at := 0
	var slip := 0.0             # how far a foot on the ground is dragged, in all
	var slip_worst := 0.0
	var slip_before := 0.0      # the same, up to the touch, and over how many foot-frames
	var low_before := 0
	var slip_at := 0
	var where := ""
	var _ball := Vector3.INF
	var _body := Vector3.INF
	var _palm: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var _ankle: Array[Vector3] = [Vector3.INF, Vector3.INF]

	func frame(n: int, g: FootballMatch, recv: Player) -> void:
		var f := recv.figure
		if f == null or g.ball.mesh == null:
			return
		var ball: Vector3 = g.ball.mesh.global_position
		var held := g.ball.holder == recv
		var near := 9.0
		for i in 2:
			near = minf(near, f.palm_world(i).distance_to(ball))
			if n > -25 and _palm[i] != Vector3.INF:
				var d := f.palm_at[i].distance_to(_palm[i])
				if d > palm_pop:
					palm_pop = d
					palm_pop_at = n
			_palm[i] = f.palm_at[i]
			var a: Vector3 = f.global_transform * f.ankle_at[i]
			if _ankle[i] != Vector3.INF and a.y < PlayerFigure.SOLE + 0.035 and _ankle[i].y < PlayerFigure.SOLE + 0.035 and n > -25:
				var d := Vector2(a.x - _ankle[i].x, a.z - _ankle[i].z).length()
				slip += d
				if n < 0:
					slip_before += d
					low_before += 1
				if d > slip_worst:
					slip_worst = d
					slip_at = n
			_ankle[i] = a
		if held:
			if n >= 0 and n <= 2:
				gap_touch = minf(gap_touch, near)
			if recv.grab.phase == CatchState.Phase.SECURE and near > gap_held:
				gap_held = near
				gap_held_at = n
			if _ball != Vector3.INF:
				var d := (ball - _ball - (recv.global_position - _body)).length()
				if d > ball_pop:
					ball_pop = d
					ball_pop_at = n
		if n == 0:
			var r := f.to_figure(recv.grab.touched_at)
			where = "ball at touch: right %+.2f up %.2f ahead %+.2f" % [r.x, r.y, -r.z]
		_ball = ball
		_body = recv.global_position

	func summary() -> String:
		return "%s | palm-ball at touch %.2f, worst while securing %.2f (%+d) | ball pop %.2f (%+d) | palm pop %.2f (%+d) | foot slip %.2f (%.2f in %d foot-frames before the touch), worst %.2f (%+d)" % [
			where, gap_touch, gap_held, gap_held_at, ball_pop, ball_pop_at, palm_pop, palm_pop_at, slip, slip_before, low_before, slip_worst, slip_at]


func _ready() -> void:
	var list := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--cases="):
			for n: String in a.trim_prefix("--cases=").split(",", false):
				want_cases.append(n)
		elif a.begins_with("--views="):
			want_views.clear()
			for n: String in a.trim_prefix("--views=").split(",", false):
				want_views.append(n)
		elif a.begins_with("--dist="):
			dist = float(a.trim_prefix("--dist="))
		elif a == "--tight":
			tight = true
		elif a == "--frames":
			every_frame = true
		elif a == "--list":
			list = true
		elif a == "--gallery":
			gallery = true
	if list:
		for c: Dictionary in CatchCases.ALL:
			print("%-16s %s" % [c["name"], c["about"]])
		get_tree().quit()
		return
	if out_dir == "":
		print("catch lab: give it --out=DIR")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	InputSetup.ensure()
	get_window().size = Vector2i(480, 300)
	get_window().title = "Open Football catch lab"
	get_viewport().disable_3d = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if gallery:
		_run_gallery.call_deferred()
	else:
		_run_all.call_deferred()


func _run_all() -> void:
	var cases: Array = []
	if want_cases.is_empty():
		cases = CatchCases.ALL
	else:
		for n: String in want_cases:
			var c := CatchCases.named(n)
			if c.is_empty():
				print("catch lab: no case called '%s'" % n)
			else:
				cases.append(c)
	for c: Dictionary in cases:
		await _run_case(c)
	var f := FileAccess.open(out_dir.path_join("summary.txt"), FileAccess.WRITE)
	for line: String in _report:
		f.store_line(line)
	f.close()
	print("")
	for line: String in _report:
		print(line)
	get_tree().quit()


# ------------------------------------------------------------------ staging

func _new_match(seed_value: int, visual: bool, parent: Node) -> FootballMatch:
	var g := FootballMatch.new()
	g.visual = visual
	g.manual_step = true
	g.post_time = 99.0
	g.trace = true
	g.rng.seed = seed_value
	g.input = LabInput.new()
	parent.add_child(g)
	g.setup()
	return g


func _play_named(g: FootballMatch, n: String) -> PlayData:
	for p: PlayData in g.plays:
		if p.name == n:
			return p
	return null


## Lines the teams up, snaps the ball and puts everybody where the case wants
## them with the pass on its way. Returns what the run needs to know.
func _stage(g: FootballMatch, c: Dictionary) -> Dictionary:
	g.call_play(_play_named(g, "Four Verticals"))
	# The first call of that name is the base front's.
	for dp: DefPlayData in g.def_plays:
		if dp.name == "Cover 1 Man":
			g.def_play = dp
			break
	g._setup_play()
	var guard := 0
	while g.phase != FootballMatch.Phase.QB and guard < 600:
		g.step(DT)
		guard += 1
	for i in 20:
		g.step(DT)
	var inp := g.input as LabInput
	inp.style = c.get("style", FC.CATCH_NONE)
	inp.press = c.get("press", 0.3)

	var recv: Player = g.off_by_role["X"]
	for key: String in ["catching", "agility", "awareness", "strength"]:
		if c.has(key):
			recv.data.set(key, int(c[key]))
	var top := recv.top_speed()
	var dir2: Vector2 = c.get("run_dir", Vector2(0, -1))
	var d := Vector3(dir2.x, 0.0, dir2.y).normalized()
	var sp: float = float(c.get("run_speed", 1.0)) * top
	var right := Vector3(-d.z, 0.0, d.x)
	var spot2: Vector2 = c.get("spot", Vector2(8, 15))
	var at := Vector3(g.ball_x + spot2.x, 0.0, g.los_z - spot2.y)
	var from := g.qb.position + Vector3(0, PassSolver.RELEASE_HEIGHT, 0)
	if sp < 0.1:
		# Standing: "ahead" is toward the passer.
		d = Steering.flat(from - at).normalized()
		right = Vector3(-d.z, 0.0, d.x)
	var miss: Vector3 = c.get("miss", Vector3.ZERO)
	var target := at + right * miss.x + d * miss.z + Vector3(0, PassSolver.CATCH_HEIGHT + miss.y, 0)
	var style: int = c.get("pass", FC.TOUCH)
	var flight: float = c.get("flight", FieldGeo.hdist(from, target) / PassSolver.speed(style, g.qb.data.throw_power))

	recv.position = at - d * sp * flight if sp >= 0.1 else at
	recv.vel = d * sp if sp >= 0.1 else Vector3.ZERO
	recv.want_vel = recv.vel
	recv.heeded = recv.vel
	recv.heading = atan2(-d.x, -d.z)
	recv.rotation.y = recv.heading
	recv.plant_left = 0.0
	if c.get("line", false):
		var lr := LineRunner.new()
		lr.line_vel = recv.vel
		recv.brain = lr

	# Everybody who has no part in it stands well out of the picture.
	var used := {recv: true, g.qb: true}
	var defs: Array[Player] = []
	for spec: Dictionary in c.get("defs", []):
		var dp: Player = null
		if spec["role"] == "man":
			for x: Player in g.defense:
				var b := x.brain as DefenderBrain
				if b != null and b.kind == DefenderBrain.Kind.MAN and b.man == recv:
					dp = x
		else:
			dp = g.def_by_role[spec["role"]]
		if dp == null:
			continue
		var rel: Vector3 = spec.get("at", Vector3.ZERO)
		dp.release_block()
		dp.position = recv.position + right * rel.x + d * rel.z
		dp.vel = recv.vel * float(spec.get("pace", 1.0))
		dp.want_vel = dp.vel
		dp.heeded = dp.vel
		dp.heading = recv.heading
		dp.steps = ""
		if spec.get("brain", "keep") == "still":
			dp.brain = Brain.new()
		if spec.get("hunt", false):
			var h := Hunter.new()
			h.prey = recv
			dp.brain = h
		var b2 := dp.brain as DefenderBrain
		if b2 != null:
			b2.air_t = 1.0              # he has seen it thrown
		if spec.has("play"):
			var def_in := LabInput.new()
			def_in.on_ball = spec["play"]
			g.def_input = def_in
			g.add_child(def_in)
			g.chaser = dp
			g.chaser_manual = true
		used[dp] = true
		defs.append(dp)
	var n := 0
	for p: Player in g.players:
		if used.has(p) or p.role in FC.OL_ROLES or p.role in FC.DL_ROLES:
			continue
		p.release_block()
		p.brain = Brain.new()
		p.vel = Vector3.ZERO
		p.position = Vector3(-24.0 + n * 3.0, 0.0, g.los_z + 22.0)
		n += 1
	# The rush has done its job by being there: it stops, so nothing happens
	# behind the play while the pictures are taken.
	for p: Player in g.players:
		if p.role in FC.DL_ROLES:
			p.brain = Brain.new()

	g.ball.throw_pass(from, target, flight, recv, g.qb)
	g.qb.reading = false
	g.qb.play_timed("throw", 0.4)
	g.qb.brain = Brain.new()
	g.phase = FootballMatch.Phase.AIR
	g.pass_thrown = true
	g.pass_style = style
	g._pass_away()
	g.user = null
	g.events.clear()
	return {"recv": recv, "defs": defs, "at": at, "flight": flight, "way": Steering.flat(target - from).normalized()}


## One tick of a staged case. Returns true on the tick the ball is touched for good.
func _tick(g: FootballMatch, info: Dictionary) -> bool:
	var was := g.ball.state
	var inp := g.input as LabInput
	inp.left = _time_left(g, info["recv"])
	g.step(DT)
	return was == Ball.S.PASS and g.ball.state != Ball.S.PASS


## Seconds until the ball gets to him, as near as the game can tell.
func _time_left(g: FootballMatch, recv: Player) -> float:
	if g.ball.state != Ball.S.PASS:
		return 0.0
	var st: Variant = recv.get("grab")
	if st != null and st.get("eta") != null and float(st.get("eta")) < 50.0:
		return float(st.get("eta"))
	return g.ball.time_left()


func _result(g: FootballMatch) -> String:
	if g.state == FootballMatch.State.LIVE:
		if g.returning:
			return "interception"
		return "complete" if g.pass_caught else "live"
	return g.last_result.type


func _meets(g: FootballMatch, info: Dictionary, c: Dictionary) -> bool:
	var e: Dictionary = c.get("expect", {})
	var recv: Player = info["recv"]
	if e.has("type") and _result(g) != e["type"]:
		return false
	var log := "\n".join(g.events)
	if e.has("event") and not log.contains(e["event"]):
		return false
	if e.has("not_event") and log.contains(e["not_event"]):
		return false
	if e.get("no_tackle", false) and log.contains("tackle attempt"):
		return false
	if e.has("down") and (recv.act == Player.Act.DOWN) != bool(e["down"]):
		return false
	if e.has("kind"):
		if _kind_of(recv) != e["kind"]:
			return false
	return true


## The kind of catch he made, as the game names it ("" before it has kinds).
func _kind_of(recv: Player) -> String:
	var st: Variant = recv.get("grab")
	if st == null or not st.has_method("kind_name"):
		return ""
	return st.kind_name()


## Plays a case with no window on one seed. Returns {"ok", "touch": the tick
## the ball was touched, "result"}.
func _try_seed(c: Dictionary, seed_value: int) -> Dictionary:
	var holder := Node.new()
	add_child(holder)
	var g := _new_match(seed_value, false, holder)
	var info := _stage(g, c)
	var touch := -1
	var post: int = c.get("post", 80)
	var i := 0
	while i < 900:
		if _tick(g, info) and touch < 0:
			touch = i
		if g.ball.state == Ball.S.PASS and touch >= 0:
			touch = -1                  # only tipped: it is still coming down
		if touch >= 0 and i - touch >= post:
			break
		i += 1
	var out := {"ok": touch >= 0 and _meets(g, info, c), "touch": touch, "result": _result(g), "kind": _kind_of(info["recv"])}
	remove_child(holder)
	holder.free()
	return out


# ------------------------------------------------------------------ pictures

func _build_views() -> void:
	for n: String in ["side", "front", "game"]:
		var vp := SubViewport.new()
		vp.size = GAME if n == "game" else VIEW
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_2X
		_world.add_child(vp)
		_views[n] = vp
		var lab := Label.new()
		lab.position = Vector2(8, 4)
		lab.add_theme_font_size_override("font_size", 20 if n != "game" else 16)
		lab.add_theme_color_override("font_color", Color(1, 1, 0.4))
		lab.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		lab.add_theme_constant_override("outline_size", 6)
		_labels[n] = lab
		if n != "game":
			var cam := Camera3D.new()
			cam.fov = 36.0
			cam.near = 0.2
			cam.far = 300.0
			vp.add_child(cam)
			cam.current = true
			_cams[n] = cam
			vp.add_child(lab)


## A grid of marks on the turf round the catch, a yard apart, so that a foot
## sliding over the grass can be seen. The close cameras see it and the game
## camera does not.
func _ground_marks(at: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.orientation = PlaneMesh.FACE_Y
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.95, 0.5)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	var span := 14
	mm.instance_count = (span * 2 + 1) * (span * 2 + 1)
	var i := 0
	for ix in range(-span, span + 1):
		for iz in range(-span, span + 1):
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(roundf(at.x) + ix, 0.03, roundf(at.z) + iz)))
			i += 1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(mi)


func _aim(recv: Player, way: Vector3) -> void:
	var f := recv.global_position + Vector3(0, 1.25, 0)
	var across := Vector3(-way.z, 0.0, way.x)
	var side: Camera3D = _cams["side"]
	side.global_position = f + across * dist + Vector3(0, 0.5, 0)
	side.look_at(f, Vector3.UP)
	var front: Camera3D = _cams["front"]
	front.global_position = f + way * dist + across * 1.2 + Vector3(0, 0.6, 0)
	front.look_at(f, Vector3.UP)


func _shot(n: String) -> Image:
	var img: Image = (_views[n] as SubViewport).get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _sheet(frames: Array, touch: int, span: Array, path: String, tile: Vector2i = TILE) -> void:
	var offs: Array[int] = []
	var o: int = span[0]
	while o <= int(span[1]):
		offs.append(o)
		o += int(span[2])
	var rows := int(ceil(float(offs.size()) / COLS))
	var sheet := Image.create(COLS * tile.x, rows * tile.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.08, 0.1))
	for i in offs.size():
		var at := touch + offs[i]
		if at < 0 or at >= frames.size():
			continue
		var pic: Image = (frames[at] as Image).duplicate()
		pic.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(pic, Rect2i(Vector2i.ZERO, tile), Vector2i((i % COLS) * tile.x, (i / COLS) * tile.y))
	sheet.save_png(path)


func _run_case(c: Dictionary) -> void:
	var cname: String = c["name"]
	var seed_value := -1
	var found := {}
	var seen := {}
	for s in range(1, MAX_SEEDS + 1):
		var r := _try_seed(c, s)
		var key := "%s%s" % [r["result"], "/" + r["kind"] if r["kind"] != "" else ""]
		seen[key] = int(seen.get(key, 0)) + 1
		if r["ok"]:
			seed_value = s
			found = r
			break
	if seed_value < 0:
		_report.append("%-16s NOT STAGED: no seed in %d gave %s (saw %s)" % [cname, MAX_SEEDS, c.get("expect", {}), seen])
		return

	_world = Node3D.new()
	add_child(_world)
	_views.clear()
	_cams.clear()
	_labels.clear()
	var g := _new_match(seed_value, true, _world)
	var field := Field.new()
	_world.add_child(field)
	field.build(g.teams[0], g.teams[1])
	field.game = g
	_build_views()
	var gcam := GameCamera.new()
	gcam.game = g
	(_views["game"] as SubViewport).add_child(gcam)
	gcam.cull_mask = 1
	var icons := ReceiverIcons.new()
	icons.game = g
	icons.camera = gcam
	(_views["game"] as SubViewport).add_child(icons)
	(_views["game"] as SubViewport).add_child(_labels["game"])
	var info := _stage(g, c)
	var recv: Player = info["recv"]
	_ground_marks(info["at"])
	var touch: int = found["touch"]
	var first := maxi(touch - int(LEAD * 60.0), 0)
	var post: int = c.get("post", 80)
	var frames := {"side": [], "front": [], "game": []}
	var fulls := {}
	var worst_dt := 0.0
	var m := Measure.new()
	for i in range(0, touch + post + 1):
		_tick(g, info)
		_aim(recv, info["way"])
		var word := "%s  %+d  %s" % [cname, i - touch, recv.anim]
		for n: String in _labels:
			(_labels[n] as Label).text = word
		if i < first:
			# Nothing to keep yet, but the figures still have to move.
			await get_tree().process_frame
			continue
		await RenderingServer.frame_post_draw
		worst_dt = maxf(worst_dt, absf(get_process_delta_time() - DT))
		m.frame(i - touch, g, recv)
		for n: String in want_views:
			if n == "game":
				var full := _shot("game")
				var p := gcam.unproject_position(recv.global_position + Vector3(0, 1.2, 0))
				var x := clampi(int(p.x) - CROP.x / 2, 0, GAME.x - CROP.x)
				var y := clampi(int(p.y) - CROP.y / 2, 0, GAME.y - CROP.y)
				frames["game"].append(full.get_region(Rect2i(x, y, CROP.x, CROP.y)))
				if (i - touch) in [-12, 0, 12, 40]:
					fulls[i - touch] = full
			else:
				frames[n].append(_shot(n))
	var at := touch - first
	for n: String in want_views:
		var tile := GAME_TILE if n == "game" else TILE
		_sheet(frames[n], at, WIDE, out_dir.path_join("%s_%s.png" % [cname, n]), tile)
		if tight:
			_sheet(frames[n], at, TIGHT, out_dir.path_join("%s_%s_tight.png" % [cname, n]), tile)
		if every_frame:
			var arr: Array = frames[n]
			for k in arr.size():
				(arr[k] as Image).save_png(out_dir.path_join("%s_%s_%03d.png" % [cname, n, k - at + 100]))
	for off: int in fulls:
		(fulls[off] as Image).save_png(out_dir.path_join("%s_full_%+03d.png" % [cname, off]))
	var notes := ""
	for e: String in g.events:
		notes += "\n      * " + e
	var warn := "" if worst_dt < 0.0005 else "  (frame time off by %.4f: run with --fixed-fps 60)" % worst_dt
	_report.append("%-16s seed %-3d %s%s%s%s\n      %s" % [cname, seed_value, _result(g), "  kind " + _kind_of(recv) if _kind_of(recv) != "" else "", warn, notes, m.summary()])
	remove_child(_world)
	_world.queue_free()
	_world = null
	await get_tree().process_frame


# ------------------------------------------------------------------ gallery

const POSES := [
	"stance3", "stance2", "stance_qb", "block", "read", "throw", "strafe", "sidestep",
	"cut", "read_lb", "read_db", "break_lb", "break_db", "wrap", "hit", "juke_l",
	"truck", "dive", "down_front", "down_back", "stumble", "celebrate", "run", "run_ball",
]


## Every pose that has nothing to do with catching, from the front and the
## side, to check that work on the figure has not disturbed them.
func _run_gallery() -> void:
	_world = Node3D.new()
	add_child(_world)
	var g := _new_match(1, true, _world)
	var field := Field.new()
	_world.add_child(field)
	field.build(g.teams[0], g.teams[1])
	var vp := SubViewport.new()
	vp.size = Vector2i(1800, 1200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	_world.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	cam.current = true
	var men: Array[Player] = []
	for i in POSES.size():
		for view in 2:
			var p: Player = g.players[(i * 2 + view) % g.players.size()]
			if men.has(p):
				p = Player.new()
				p.setup(g.offense[2].data, "X", true, g.teams[0], true)
				_world.add_child(p)
			p.set_process(false)
			p.act = Player.Act.FREE
			p.position = Vector3((i % 8) * 3.2 - 11.2 + view * 1.3, 0.0, -(i / 8) * 4.0)
			p.heading = 0.6 if view == 0 else -PI * 0.5
			p.rotation.y = p.heading
			var a: String = POSES[i]
			p.vel = Vector3.ZERO
			if a in ["run", "run_ball", "block", "cut", "strafe", "juke_l", "truck", "break_lb", "break_db", "wrap", "stumble"]:
				p.vel = p.forward() * 7.0
			p.has_ball = a == "run_ball"
			p.anim = "run" if a == "run_ball" else a
			p.plant_left = Player.PLANT_TIME * 0.6
			p.timed_total = 0.4
			p.timed_left = 0.3
			p.set_meta("pose", a)
			men.append(p)
	for p: Player in g.players:
		if not men.has(p):
			p.visible = false
	g.ball.visible = false
	cam.global_position = Vector3(0.0, 9.0, 13.0)
	cam.look_at(Vector3(0.0, 0.8, -4.0), Vector3.UP)
	for n in 40:
		for p: Player in men:
			p.figure.tick(DT * 0.25, p)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out_dir.path_join("gallery.png"))
	print("gallery: %s" % ", ".join(POSES))
	get_tree().quit()
