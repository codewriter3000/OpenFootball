extends SceneTree
## Prints a text timeline of single plays, for debugging AI and tuning.
##
##   godot --headless -s tests/trace_play.gd -- --play="Inside Zone" --defense="Cover 2" --seed=3 --count=2
##
## A play is asked for by its name, or as "Formation/Name" where more than
## one formation has a play of that name. A name that could be any of several
## plays, or is nobody's, stops the run with a word about why: it never goes
## on with some other play.

const PlayPick := preload("res://tests/play_pick.gd")
const DT := 1.0 / 60.0

var watch: Array[String] = []    # roles whose positions are printed each line


func _initialize() -> void:
	var play_name := "Inside Zone"
	var def_name := ""
	var seed_value := 1
	var count := 1
	var every := 0.25
	watch.clear()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--play="):
			play_name = a.trim_prefix("--play=")
		elif a.begins_with("--defense="):
			def_name = a.trim_prefix("--defense=")
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
		elif a.begins_with("--count="):
			count = int(a.trim_prefix("--count="))
		elif a.begins_with("--every="):
			every = float(a.trim_prefix("--every="))
		elif a.begins_with("--watch="):
			for w: String in a.trim_prefix("--watch=").split(","):
				watch.append(w)

	var g := FootballMatch.new()
	g.visual = false
	g.manual_step = true
	g.post_time = 0.0
	g.trace = true
	g.rng.seed = seed_value
	var bot := BotInput.new()
	bot.rng.seed = seed_value + 1000
	g.input = bot
	root.add_child(g)
	g.setup()

	for n in count:
		g.start_drive()
		var picked: Dictionary = PlayPick.pick(g.plays, play_name)
		if picked["play"] == null:
			print(picked["why"])
			quit(1)
			return
		var called: Dictionary = {"play": null} if def_name == "" else PlayPick.pick(g.user_def_plays, def_name)
		if def_name != "" and called["play"] == null:
			print(called["why"])
			quit(1)
			return
		g.call_play(picked["play"])
		if called["play"] != null:
			g.def_play = called["play"]
			g._setup_play()
		print("\n=== %s vs %s ===" % [g.play.name, g.def_play.name])
		var next_print := 0.0
		var guard := 0
		while g.state != FootballMatch.State.POST_PLAY and guard < 4000:
			g.step(DT)
			guard += 1
			if g.state == FootballMatch.State.LIVE and g.time >= next_print:
				next_print += every
				_line(g)
		for e: String in g.events:
			print("   * %s" % e)
		var r := g.last_result
		print("--> %s  (%s, gain %.1f)" % [r.summary(), r.how, r.gain])
		_telemetry(r)
	quit(0)


## What was written down about the play: the call, the front, the rush, the tackle.
func _telemetry(r: PlayResult) -> void:
	print("    call: play_id '%s' def_id '%s' def '%s' [%s] stunt '%s' protection '%s' commit '%s' side %d hit %d" % [
		r.play_id, r.def_id, r.def_name, r.def_formation, r.stunt_id, r.protection_id, r.commit, r.commit_side, r.commit_hit])
	print("    front: box %d rushers %d blitzers %d droppers %d open_gaps %d unblocked_l2 %d fooled %d" % [
		r.box, r.rushers, r.blitzers, r.droppers, r.open_gaps, r.unblocked_l2, r.fooled])
	print("    run: run_type '%s' run_gap %d hole_gap %d hole_filled %s hole_owner '%s'" % [
		r.run_type, r.run_gap, r.hole_gap, r.hole_filled, r.hole_owner])
	print("    rush: pressure %s at %s throw at %s free_rusher '%s' sacked %s" % [
		r.pressure, _when(r.pressure_t), _when(r.throw_t), r.free_rusher, r.sacked])
	var depth := "none" if is_nan(r.contact_depth) else "%+.1f" % r.contact_depth
	print("    tackle: tackler '%s' (%s) fit '%s' blocked %s unblocked %s contact_depth %s missed %d yards_after_contact %.1f" % [
		r.tackler, r.tackler_pos, r.tackler_fit, r.tackler_blocked, r.tackler_unblocked, depth, r.missed, r.yards_after_contact])


func _when(t: float) -> String:
	return "never" if t < 0.0 else "%.2fs" % t


func _line(g: FootballMatch) -> void:
	var h := g.ball.holder
	var who := "air" if h == null else h.role
	var bp := g.ball.position if h == null else h.position
	var near := ""
	var free := 0
	var engaged := 0
	var down := 0
	var nd := 99.0
	for d: Player in g.defense:
		if d.act == Player.Act.DOWN or d.act == Player.Act.STUNNED:
			down += 1
		elif d.engaged_with != null:
			engaged += 1
		else:
			free += 1
		var dist := FieldGeo.hdist(d.position, bp)
		if dist < nd and d.act == Player.Act.FREE:
			nd = dist
			near = "%s%s" % [d.role, "(blk)" if d.engaged_with != null else ""]
	if not watch.is_empty():
		var w := ""
		for role: String in watch:
			var pl: Player = g.off_by_role.get(role, g.def_by_role.get(role, null))
			if pl != null:
				w += "  %s(%.1f, %+.1f) v=(%.1f,%.1f) want=(%.1f,%.1f)" % [role, pl.position.x, g.los_z - pl.position.z, pl.vel.x, -pl.vel.z, pl.want_vel.x, -pl.want_vel.z]
		print("        watch%s" % w)
	if g.play.kind == "pass" and g.phase == FootballMatch.Phase.QB:
		# Separation: each receiver's depth and distance to the closest defender.
		var sep := ""
		for i in g.receivers.size():
			var r: Player = g.receivers[i]
			if r == null:
				continue
			var best := 99.0
			var who_d := ""
			for d: Player in g.defense:
				var dd := FieldGeo.hdist(d.position, r.position)
				if dd < best:
					best = dd
					who_d = d.role
			sep += "  %s@%+.0f:%.1f(%s)" % [r.role, g.los_z - r.position.z, best, who_d]
		print("        open%s" % sep)
	print("t=%.2f ph=%d ball=%-3s (%5.1f, %5.1f yds %+.1f) sp=%.1f | def free %d blocked %d down %d | nearest %s %.1f" % [
		g.time, g.phase, who, bp.x, FieldGeo.yards_from_z(bp.z),
		FieldGeo.yards_from_z(bp.z) - g.drive.ball_on,
		0.0 if h == null else h.vel.length(), free, engaged, down, near, nd])
