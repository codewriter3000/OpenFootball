extends SceneTree
## Prints a text timeline of single plays, for debugging AI and tuning.
##
##   godot --headless -s tests/trace_play.gd -- --play="Inside Zone" --defense="Cover 2" --seed=3 --count=2
##   godot --headless -s tests/trace_play.gd -- --scheme=power --side=1 --front="4-3 Over/Cover 3" --seed=3
##
## --scheme=NAME runs one of the blocking schemes (RunPlays.SCHEMES:
## inside_zone, outside_zone, toss, power, counter, trap, draw, ...) from
## Singleback in place of a play from the playbook, to the offense's right
## unless --side=-1. --front="Formation/Call" puts the defense in exactly that
## call, lined up as the game lines it up.
##
## For a play the defense has run fits for it also prints each defender's fit,
## what each made of the play and when, where each was when the ball crossed
## the line, and the gap it came through.
##
## A play is asked for by its name, or as "Formation/Name" where more than
## one formation has a play of that name. A name that could be any of several
## plays, or is nobody's, stops the run with a word about why: it never goes
## on with some other play.

const PlayPick := preload("res://tests/play_pick.gd")
const DT := 1.0 / 60.0

const BELIEFS := ["read", "run", "pass"]
const STATES := ["read", "fit", "trigger", "pursue"]

var watch: Array[String] = []    # roles whose positions are printed each line
var _minds := {}                 # role -> what he last made of the play, as text
var _thought := {}               # role -> each change of mind, with its time
var _crossed := false


func _initialize() -> void:
	var play_name := "Inside Zone"
	var def_name := ""
	var seed_value := 1
	var count := 1
	var every := 0.25
	var scheme := ""
	var front := ""
	var side := 1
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
		elif a.begins_with("--scheme="):
			scheme = a.trim_prefix("--scheme=")
		elif a.begins_with("--front="):
			front = a.trim_prefix("--front=")
		elif a.begins_with("--side="):
			side = -1 if int(a.trim_prefix("--side=")) < 0 else 1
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
		if scheme != "":
			picked = {"play": _scheme_run(scheme, side), "why": "There is no blocking scheme called '%s'." % scheme}
		if picked["play"] == null:
			print(picked["why"])
			quit(1)
			return
		if front != "":
			var lined: Dictionary = PlayPick.pick(DefensePlaybook.for_people(), front)
			if lined["play"] == null:
				print(lined["why"])
				quit(1)
				return
			g.pending_play = picked["play"]
			g.pending_def = lined["play"]
			g._line_up_if_ready()
			def_name = ""
		var called: Dictionary = {"play": null} if def_name == "" else PlayPick.pick(g.user_def_plays, def_name)
		if def_name != "" and called["play"] == null:
			print(called["why"])
			quit(1)
			return
		if front == "":
			g.call_play(picked["play"])
		if called["play"] != null:
			g.def_play = called["play"]
			g._setup_play()
		print("\n=== %s vs %s [%s] ===" % [g.play.name, g.def_play.name, g.def_play.formation])
		var next_print := 0.0
		var guard := 0
		var shown := false
		_minds.clear()
		_thought.clear()
		_crossed = false
		while g.state != FootballMatch.State.POST_PLAY and guard < 4000:
			g.step(DT)
			guard += 1
			if g.state == FootballMatch.State.LIVE and not shown:
				shown = true
				_fits(g)
			if g.state == FootballMatch.State.LIVE:
				_follow(g)
			if g.state == FootballMatch.State.LIVE and g.time >= next_print:
				next_print += every
				_line(g)
		_reads(g)
		for e: String in g.events:
			print("   * %s" % e)
		var r := g.last_result
		print("--> %s  (%s, gain %.1f)" % [r.summary(), r.how, r.gain])
		_telemetry(r)
	quit(0)


## A run by one of the blocking schemes, from Singleback, to the side asked for.
func _scheme_run(id: String, side: int) -> PlayData:
	if not RunPlays.SCHEMES.has(id):
		return null
	var row: Array = RunPlays.SCHEMES[id]
	var f := Formations.singleback()
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": row[1], "carrier": "RB", "track": row[2], "gap": absi(row[3]) * side}
	spec["blocks"] = RunPlays.scheme(id, spec, f)
	return RunPlays.build(String(row[0]), "Singleback", f, spec)


## Each defender's run fit as the ball is snapped, and what is wrong with them.
func _fits(g: FootballMatch) -> void:
	if g.run_fits.is_empty():
		return
	print("    fits:")
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b == null or b.fit.is_empty():
			continue
		print("      %-4s (%5.1f, %4.1f) %-28s lag %.2f %s" % [
			d.role, d.position.x - g.ball_x, g.los_z - d.position.z, RunFits.describe(b.fit), b.lag,
			"goes by the back" if b.trusts_back else "goes by the line"])
	for w: Dictionary in g.fit_warnings:
		print("      ! %s" % w.get("text", ""))


## Writes down each defender's change of mind as it happens, and where they
## all were when the ball crossed the line.
func _follow(g: FootballMatch) -> void:
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		if b == null or b.fit.is_empty():
			continue
		var mind := "%s%s/%s" % [BELIEFS[b.belief], ["<", "", ">"][b.belief_side + 1] if b.belief == DefenderBrain.Belief.RUN else "", STATES[b.run_state]]
		if b.runner != null:
			mind += "*"
		if _minds.get(d.role, "") != mind:
			_minds[d.role] = mind
			if not _thought.has(d.role):
				_thought[d.role] = []
			(_thought[d.role] as Array).append("%.2f %s" % [g.time, mind])
	var c := g.carrier
	if _crossed or c == null or not c.is_offense or g.phase != FootballMatch.Phase.CARRIER or c.position.z >= g.los_z:
		return
	_crossed = true
	print("    the ball crosses the line at t=%.2f, x %+.1f:" % [g.time, c.position.x - g.ball_x])
	for d: Player in g.defense:
		var b := d.brain as DefenderBrain
		var gap := int(b.fit.get("gap", 0)) if b != null else 0
		var where := "" if gap == 0 else "  his gap is at %+.1f" % (g.keys.gap_x_now(gap) - g.ball_x)
		print("      %-4s (%5.1f, %4.1f) %4.1f yds off %s%s%s" % [
			d.role, d.position.x - g.ball_x, g.los_z - d.position.z, FieldGeo.hdist(d.position, c.position),
			"blocked by %s" % d.engaged_with.role if d.engaged_with != null else "free",
			"" if d.act == Player.Act.FREE else " (down)", where])


## What each defender made of the play, as it went: read, run (< left, > right)
## or pass, then what he was doing about it; * once he had seen the runner.
func _reads(g: FootballMatch) -> void:
	if _thought.is_empty():
		return
	print("    reads:")
	for d: Player in g.defense:
		if _thought.has(d.role):
			print("      %-4s %s" % [d.role, ", ".join(PackedStringArray(_thought[d.role] as Array))])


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
