class_name Checkpoint
extends RefCounted
## The state of an online game at a quiet moment: in the huddle, at a break
## and at the final whistle, when there is little to it but the score, the
## clock, the down and the dice.
##
## Two machines playing the same game from the same input should never differ,
## but different systems may round a sine or a cosine differently, and in time
## that can turn a tackle into a miss. So the host sends one of these at every
## such moment, and a guest whose own is not the same takes the host's.

const STATES: Array[int] = [FootballMatch.State.PLAY_CALL, FootballMatch.State.BREAK, FootballMatch.State.GAME_OVER]
const KINDS: Array[String] = ["down", "over", "break", "try", "drive", "kickoff"]
const MAX_BYTES := 65536
## What is left out: the teams are the same all game, and the list of a
## drive's plays is only there to be read.
const NOT_RULES: Array[String] = ["teams"]
const NOT_DRIVE: Array[String] = ["log"]
## What a player still has from the last play when he lines up for the next one
## (Player.reset_for_play leaves it) and somebody may look at.
const LEFT_OVER: Array[String] = ["eng_run", "eng_speed", "shed_time", "shed_prog", "down"]


## Whether the match is at such a moment. Not when it got there without a
## huddle: everybody is running to the line then.
static func can_take(g: FootballMatch) -> bool:
	if g.rules == null or g.state not in STATES:
		return false
	return g.state != FootballMatch.State.PLAY_CALL or (g.tempo == "" and g.pending_play == null)


static func take(g: FootballMatch) -> PackedByteArray:
	var d := {
		"state": g.state, "state_t": g.state_t, "time": g.time, "poss": g.poss,
		"rng": g.rng.state, "wind_rng": g._wind_rng.state, "mph": g.wind.mph, "toward": g.wind.toward,
		"rules": _read(g.rules, NOT_RULES), "drive": _read(g.drive, NOT_DRIVE),
		"chase_role": g.chase_role, "shed_cd": g._shed_cd, "last_outcome": g.last_outcome,
		"break_title": g.break_title, "break_sub": g.break_sub,
		"last_play": _name_play(g), "last_def": _name_defense(g),
		"left_over": g.players.map(func(p: Player) -> Array: return LEFT_OVER.map(func(f: String) -> Variant: return p.get(f))),
		"habits": [(g.controllers[0] as NetInput).habits(), (g.controllers[1] as NetInput).habits()],
	}
	return var_to_bytes(d)


## Puts the match where the checkpoint says. False, and nothing is changed,
## when it does not make sense: it came from somebody else's machine.
static func restore(g: FootballMatch, bytes: PackedByteArray) -> bool:
	if bytes.size() > MAX_BYTES:
		return false
	var d: Variant = bytes_to_var(bytes)
	# The match's own is the pattern: the same keys with the same kinds of thing.
	if not d is Dictionary or not _alike(d, bytes_to_var(take(g))) or not _sane(d):
		return false
	if d["poss"] != g.poss:
		g._give_ball_to(d["poss"])
	_write(g.rules, d["rules"])
	var drive := Drive.new()
	_write(drive, d["drive"])
	g.drive = drive
	g.wind = Wind.make(d["mph"], d["toward"])
	g.last_play = _find_play(g, d["last_play"])
	g.last_def = _find_defense(g, d["last_def"])
	g.last_outcome = d["last_outcome"]
	g.break_title = d["break_title"]
	g.break_sub = d["break_sub"]
	g._huddle()
	g._set_state(d["state"])
	g.state_t = d["state_t"]
	g.time = d["time"]
	g.chase_role = d["chase_role"]
	g._shed_cd = d["shed_cd"]
	g.asking = ""
	for i in g.players.size():
		for k in LEFT_OVER.size():
			g.players[i].set(LEFT_OVER[k], d["left_over"][i][k])
	for i in 2:
		(g.controllers[i] as NetInput).set_habits(d["habits"][i])
	g.rng.state = d["rng"]
	g._wind_rng.state = d["wind_rng"]
	return true


## A number for everything that matters on the field right now. Two matches
## that are in step have the same one on every tick.
static func fingerprint(g: FootballMatch) -> int:
	var all: Array = [g.state, g.state_t, g.phase, g.time, g.poss, g.rng.state, g.los_z, g.ball_x,
		g.ball.state, g.ball.position, g.ball.vel, g.drive.down, g.drive.ball_on, g.drive.line_to_gain,
		g.rules.clock, g.rules.play_clock, g.rules.score, g.rules.quarter, g.rules.timeouts]
	for p: Player in g.players:
		all.append_array([p.position, p.vel, p.heading, p.act, p.move, p.data.number])
	return hash(var_to_bytes(all))


# ------------------------------------------------------------------ plain data

static func _fields(o: Object, but: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in o.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["name"] not in but:
			out.append(p["name"])
	return out


static func _read(o: Object, but: Array[String]) -> Dictionary:
	var out := {}
	for f: String in _fields(o, but):
		var v: Variant = o.get(f)
		out[f] = v.duplicate(true) if v is Dictionary or v is Array else v
	return out


static func _write(o: Object, d: Dictionary) -> void:
	for f: String in d:
		if d[f] is Array:
			(o.get(f) as Array).assign(d[f])       # they are typed
		else:
			o.set(f, d[f])


## Which of the two people a play came from, and its id: they may each have
## made one of the same name. -1 for a call the computer filled in.
static func _name_play(g: FootballMatch) -> Array:
	for i in 2:
		if (g.controllers[i] as NetInput).owns_play(g.last_play):
			return [i, g.last_play.id, g.last_play.flipped]
	return [-1, "", false]


static func _find_play(g: FootballMatch, n: Array) -> PlayData:
	return (g.controllers[n[0]] as NetInput).play_of(n[1], n[2]) if n[0] >= 0 else null


static func _name_defense(g: FootballMatch) -> Array:
	for i in 2:
		if (g.controllers[i] as NetInput).owns_defense(g.last_def):
			return [i, g.last_def.id]
	return [-1, g.last_def.id if g.last_def != null else ""]


static func _find_defense(g: FootballMatch, n: Array) -> DefPlayData:
	if n[0] >= 0:
		return (g.controllers[n[0]] as NetInput).defense.get(n[1])
	for d: DefPlayData in g.def_plays:
		if d.id == n[1]:
			return d
	return null


# ------------------------------------------------------------------ checking

static func _alike(a: Variant, pattern: Variant) -> bool:
	if typeof(a) != typeof(pattern):
		return false
	if a is float:
		return is_finite(a)
	if a is PackedFloat64Array:
		return a.size() == pattern.size() and Array(a).all(func(x: float) -> bool: return is_finite(x))
	if a is Dictionary:
		if pattern.has("quarter_len"):
			# GameState: what comes next and the lines of scoring grow and shrink.
			a = a.duplicate()
			pattern = pattern.duplicate()
			if not _is_step(a.get("_pending")) or not _is_lines(a.get("scoring")):
				return false
			for k: String in ["_pending", "scoring"]:
				a.erase(k)
				pattern.erase(k)
		if a.size() != pattern.size():
			return false
		for k: Variant in pattern:
			if not a.has(k) or not _alike(a[k], pattern[k]):
				return false
	elif a is Array:
		if a.size() != pattern.size():
			return false
		for i in a.size():
			if not _alike(a[i], pattern[i]):
				return false
	return true


static func _is_lines(v: Variant) -> bool:
	return v is Array and v.size() < 200 and v.all(func(x: Variant) -> bool: return x is String and x.length() < 200)


## A step as GameState makes them (see GameState.next_step).
static func _is_step(v: Variant) -> bool:
	if not v is Dictionary:
		return false
	if v.is_empty():
		return true
	if not v.get("kind") is String or v["kind"] not in KINDS:
		return false
	var kind: String = v["kind"]
	if kind in ["try", "drive", "kickoff"] and not (v.get("team") is int and v["team"] in [0, 1]):
		return false
	if kind in ["drive", "kickoff"] and not (_is_number(v.get("ball_on"), 0.0, 100.0) and v.get("why") is String):
		return false
	if kind == "drive" and not _is_number(v.get("ball_x"), -FC.HALF_WIDTH, FC.HALF_WIDTH):
		return false
	for k: Variant in v:
		if k in ["fair", "free_only"] and not v[k] is bool or k in ["title", "sub"] and not v[k] is String:
			return false
	return true


static func _is_number(v: Variant, least: float, most: float) -> bool:
	return v is float and v >= least and v <= most


## Numbers that would break something if they were out of range.
static func _sane(d: Dictionary) -> bool:
	var r: Dictionary = d["rules"]
	var s: Dictionary = d["drive"]
	if d["state"] not in STATES or d["poss"] not in [0, 1] or r["poss"] not in [0, 1] or r["opening_receiver"] not in [0, 1]:
		return false
	if r["quarter"] < 1 or r["quarter"] > 99 or not _is_number(r["clock"], 0.0, 3600.0):
		return false
	if s["down"] < 1 or s["down"] > 4 or not _is_number(s["ball_on"], 0.0, 100.0) or not _is_number(s["ball_x"], -FC.HALF_WIDTH, FC.HALF_WIDTH):
		return false
	if d["last_play"][0] not in [-1, 0, 1] or d["last_def"][0] not in [-1, 0, 1]:
		return false
	return d["chase_role"] in FC.DEF_ROLES
