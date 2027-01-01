class_name RunEditor
extends VBoxContainer
## The part of the play designer that sets up a run or an option play: what the
## picked player does, then what kind of play it is, who gets the ball and where
## it goes, and the blocking schemes to start from. It edits the draft it is
## given (`spec`, see RunPlays) and says so with `changed`.

signal changed
signal told(text: String, good: bool)

const DIM := Look.SOFT
const OPTION_HELP := {
	"handoff": "At the handoff: do nothing and he gives it, or press Keep (F / A / Cross) after the snap.",
	"pitch": "The quarterback runs with it. Press Pitch (F / LB / L1) to pitch it.",
	"rpo": "Do nothing and he hands it off, or press a receiver's button to pull it and throw.",
	"rpo_keep": "He hands it off, throws it, or keeps it if you press Keep (F / A / Cross).",
}

## The runs the quarterback gives up the ball on, and so has something to do after.
const AFTER_TYPES := ["handoff", "draw", "toss", "jet"]

var spec := {}
var positions := {}
var option := false              # an option play rather than a plain run
var role := "LT"
var book: CustomPlaybook
var scheme_id := "inside_zone"   # the one last used; fills in for anybody without a job
var scheme_name: LineEdit

var block := Stepper.new("Block")
var way := Stepper.new("Direction")
var gap := Stepper.new("Gap")
var target := Stepper.new("Target")
var next := Stepper.new("Next")
var route := Stepper.new("Route")
var option_kind := Stepper.new("Option")
var read := Stepper.new("Read")
var pitch_man := Stepper.new("Pitch to")
var type := Stepper.new("Type")
var carrier := Stepper.new("Carrier")
var track := Stepper.new("Path")
var hole := Stepper.new("Hole")
var via := Stepper.new("First to")
var after := Stepper.new("Then the QB")
var scheme := Stepper.new("Scheme")
var use_button := Button.new()
var save_scheme := Button.new()
var delete_scheme := Button.new()

var _about := Label.new()
var _option_about := Label.new()
var _armed := ""


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)


func build() -> void:
	for s: Stepper in [route, block, way, gap, target, next]:
		add_child(s)
	_note(_about)
	_heading("The play")
	for s: Stepper in [option_kind, read, pitch_man]:
		add_child(s)
	_note(_option_about)
	for s: Stepper in [type, carrier, via, track, hole, after]:
		add_child(s)
	_heading("Blocking for everybody")
	add_child(scheme)
	var row := HBoxContainer.new()
	add_child(row)
	_push(use_button, "Use this scheme", row, _use_scheme)
	_push(delete_scheme, "Delete it", row, _drop_scheme)
	scheme_name = LineEdit.new()
	scheme_name.placeholder_text = "Name for your own scheme"
	scheme_name.max_length = CustomPlaybook.MAX_NAME
	scheme_name.text_submitted.connect(func(_t: String) -> void: save_scheme.grab_focus())
	add_child(scheme_name)
	_push(save_scheme, "Save these blocks as a scheme", self, _keep_scheme)

	block.chosen.connect(func(id: String) -> void: _job(func(a: Dictionary) -> void: a["block"] = id))
	way.chosen.connect(func(id: int) -> void: _job(func(a: Dictionary) -> void: a["way"] = id))
	gap.chosen.connect(func(id: int) -> void: _job(func(a: Dictionary) -> void: a["gap"] = id))
	target.chosen.connect(func(id: String) -> void: _job(func(a: Dictionary) -> void: a["who"] = id))
	next.chosen.connect(func(id: String) -> void: _job(func(a: Dictionary) -> void: a["then"] = id))
	route.chosen.connect(func(id: String) -> void:
		spec["routes"][role] = id
		_done())
	option_kind.chosen.connect(_on_option)
	read.chosen.connect(func(id: String) -> void:
		spec["option"]["read"] = id
		_done())
	pitch_man.chosen.connect(func(id: String) -> void:
		spec["option"]["pitch"] = id
		_done())
	type.chosen.connect(_on_type)
	carrier.chosen.connect(func(id: String) -> void:
		spec["run"]["carrier"] = id
		_done())
	track.chosen.connect(func(id: String) -> void:
		spec["run"]["track"] = id
		_done())
	hole.chosen.connect(_on_hole)
	via.chosen.connect(func(id: String) -> void:
		_extra("via", id)
		_done())
	after.chosen.connect(func(id: String) -> void:
		_extra("after", id)
		_done())
	scheme.chosen.connect(func(_id: String) -> void: refresh())


func _heading(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", DIM)
	add_child(l)


func _note(l: Label) -> void:
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)


func _push(b: Button, text: String, parent: Control, action: Callable) -> void:
	b.text = text
	b.custom_minimum_size.y = 32
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)


## Points it at a draft. `is_option` says which of the two kinds of play.
func edit(p_spec: Dictionary, p_positions: Dictionary, is_option: bool) -> void:
	spec = p_spec
	positions = p_positions
	option = is_option
	if option and spec["option"].is_empty():
		spec["option"] = {"kind": "handoff", "read": "edge_left" if _side() > 0 else "edge_right", "pitch": ""}
		_suit_option()
	settle()


func show_player(p_role: String) -> void:
	role = p_role
	refresh()


func focus_first() -> void:
	for c: Control in [route, block, option_kind, type]:
		if c.visible:
			c.grab_focus()
			return


## The play as it will be saved: nothing left over from the other kinds.
func finished() -> Dictionary:
	return clean(spec, option)


static func clean(from: Dictionary, is_option: bool) -> Dictionary:
	var out := from.duplicate(true)
	if not is_option:
		out["option"] = {}
	var run: Dictionary = out["run"]
	if is_option or run["type"] != "handoff":
		run.erase("via")
	if is_option or run["type"] not in AFTER_TYPES:
		run.erase("after")
	if not RunPlays.is_rpo(out):
		out["routes"] = {}
	return out


func _side() -> int:
	return -1 if int(spec["run"]["gap"]) < 0 else 1


func _pitches() -> bool:
	return option and spec["option"].get("kind", "") == "pitch"


func _spots() -> Dictionary:
	return RunPlays.spots(positions, spec["motion"])


# ------------------------------------------------------------------- changes

func _done() -> void:
	settle()
	refresh()
	changed.emit()


## Something a run may have or not: "" takes it out again.
func _extra(what: String, id: String) -> void:
	if id == "":
		spec["run"].erase(what)
	else:
		spec["run"][what] = id


func _job(change: Callable) -> void:
	var a: Dictionary = spec["blocks"].get(role, RunBlocks.job("drive"))
	change.call(a)
	spec["blocks"][role] = a
	_done()


## Gives a block to anybody who has just come to need one. Blocks that no longer
## fit where a man lines up are left alone: the designer points them out.
func settle() -> void:
	var now := clean(spec, option)
	var usual := {}
	for r: String in FC.OFF_ROLES:
		if RunPlays.duty(r, now) != "" or spec["blocks"].has(r):
			continue
		if usual.is_empty():
			usual = RunPlays.scheme(scheme_id, now, positions)
		var fit := RunBlocks.allowed(r, _spots())
		var a: Dictionary = usual.get(r, {})
		spec["blocks"][r] = a if a.get("block", "") in fit else RunBlocks.job(fit[0])


func _on_type(id: String) -> void:
	var run: Dictionary = spec["run"]
	run["type"] = id
	if id in ["sneak", "qb_run", "qb_counter"]:
		run["carrier"] = "QB"
	elif id == "jet":
		var m: Dictionary = spec["motion"]
		if m.get("kind", "") != "jet":
			for r: String in ["H", "Z", "Y", "X"]:
				if r in Motions.movers(positions) and absf((positions[r] as Vector2).x) > Motions.CLEAR_X:
					spec["motion"] = {"role": r, "kind": "jet"}
					break
		var who: String = spec["motion"].get("role", "")
		if who != "":
			run["carrier"] = who
			if signf(run["gap"]) == signf((positions[who] as Vector2).x):
				_turn_round()
			run["gap"] = RunBlocks.OUTSIDE * _side()
	elif run["carrier"] == "QB" and id != "draw":
		run["carrier"] = _back()
	_done()


## Somebody to hand it to.
func _back() -> String:
	var at := _spots()
	for r: String in ["RB", "H", "Y", "X", "Z"]:
		if RunPlays._in_backfield(r, at):
			return r
	return "RB"


func _on_hole(id: int) -> void:
	if signf(id) != signf(spec["run"]["gap"]):
		_turn_round()
	spec["run"]["gap"] = id
	_done()


## The run goes the other way now, and so does everybody blocking for it.
func _turn_round() -> void:
	spec["run"]["gap"] = -int(spec["run"]["gap"])
	spec["blocks"] = mirror(spec["blocks"])
	if String(spec["option"].get("read", "")) != "":
		spec["option"]["read"] = RunPlays.other_side(spec["option"]["read"])


static func mirror(blocks: Dictionary) -> Dictionary:
	var out := {}
	for r: String in blocks:
		out[PlayData.SWAP.get(r, r)] = PlayData.mirror_job(blocks[r])
	return out


func _on_option(id: String) -> void:
	spec["option"]["kind"] = id
	_suit_option()
	_done()


## The kind of option decides some of the rest.
func _suit_option() -> void:
	var opt: Dictionary = spec["option"]
	var run: Dictionary = spec["run"]
	var s := _side()
	if opt["kind"] == "pitch":
		run.merge({"type": "qb_run", "carrier": "QB", "track": "sweep", "gap": RunBlocks.OUTSIDE * s}, true)
		scheme_id = "outside_zone"
		opt["read"] = "edge_right" if s > 0 else "edge_left"
		if opt["pitch"] == "":
			opt["pitch"] = spec["motion"]["role"] if spec["motion"].get("kind", "") == "orbit" else _back()
		return
	if run["type"] not in ["handoff", "jet"]:
		run.merge({"type": "handoff", "carrier": _back(), "track": "zone", "gap": s}, true)
	if RunPlays.is_rpo(spec):
		var any := false
		for r: String in spec["routes"]:
			any = any or spec["routes"][r] != ""
		if not any:
			for r: String in ["Z", "X", "H", "Y"]:
				if r != run["carrier"] and "slant" in RouteLibrary.allowed(r, _spots()):
					spec["routes"][r] = "slant"
					break


func _use_scheme() -> void:
	var id: Variant = scheme.value()
	if id == null or id == "":
		told.emit("Pick a scheme with the arrows first.", false)
		return
	apply(id)
	changed.emit()
	told.emit("Everybody has his block from %s. Change any man you like." % _scheme_label(id), true)


func apply(id: String) -> void:
	if id.begins_with("own:"):
		var e: Dictionary = book.schemes[CustomPlaybook.find(book.schemes, id.trim_prefix("own:"))]
		var blocks: Dictionary = e["blocks"].duplicate(true)
		spec["blocks"] = blocks if int(e["toward"]) == _side() else mirror(blocks)
	else:
		scheme_id = id
		var row: Array = RunPlays.SCHEMES[id]
		var run: Dictionary = spec["run"]
		if not option and run["type"] != "jet":
			run.merge({"type": row[1], "track": row[2], "gap": row[3]}, true)
			if row[1] == "sneak":
				run["carrier"] = "QB"
			elif run["carrier"] == "QB":
				run["carrier"] = _back()
		spec["blocks"] = {}
	settle()
	refresh()


func _scheme_label(id: String) -> String:
	return id.trim_prefix("own:") if id.begins_with("own:") else RunPlays.SCHEMES[id][0]


func _keep_scheme() -> void:
	var now := clean(spec, option)
	var blocks := {}
	for r: String in spec["blocks"]:
		if RunPlays.duty(r, now) == "":
			blocks[r] = spec["blocks"][r]
	var n := scheme_name.text.strip_edges()
	var err := book.save_scheme(n, blocks, _side())
	if err != "":
		told.emit(err, false)
		return
	scheme_name.text = ""
	refresh("own:" + n)
	told.emit("Saved the scheme %s. You can use it on any run." % n, true)


func _drop_scheme() -> void:
	var id: Variant = scheme.value()
	if id == null or not String(id).begins_with("own:"):
		return
	var n := String(id).trim_prefix("own:")
	if _armed != n:
		_armed = n
		told.emit("Press Delete it again to remove the scheme %s. Plays that use it keep their blocks." % n, false)
		return
	_armed = ""
	var err := book.remove(book.schemes, n)
	refresh("")
	scheme.grab_focus()
	told.emit(err if err != "" else "Deleted the scheme %s." % n, err == "")


# ------------------------------------------------------------------- display

static func _pairs(ids: Array, labels: Callable) -> Array:
	return ids.map(func(id: Variant) -> Array: return [id, labels.call(id)])


## Puts what the draft says on every line, and hides the lines that do not
## apply. `pick` moves the scheme line to that scheme.
func refresh(pick: Variant = null) -> void:
	if spec.is_empty():
		return
	var now := clean(spec, option)
	var at := _spots()
	var run: Dictionary = spec["run"]
	var duty := RunPlays.duty(role, now)
	var rpo := RunPlays.is_rpo(now)

	route.visible = rpo and role in Formations.ELIGIBLE and duty in ["", "route"]
	if route.visible:
		var ids: Array = RouteLibrary.allowed(role, at).filter(func(id: String) -> bool: return id != RouteLibrary.BLOCK)
		route.offer([["", "None, he blocks"]] + _pairs(ids, RouteLibrary.label), spec["routes"].get(role, ""))
	var blocks := duty == ""
	var a: Dictionary = spec["blocks"].get(role, {})
	var plain: bool = a.get("block", "") in ["run_off", "fake"]
	var faking: bool = a.get("block", "") in RunBlocks.FAKES
	block.visible = blocks
	for s: Stepper in [way, gap, target, next]:
		s.visible = blocks and not plain and not (faking and s in [target, next])
	if blocks:
		block.offer(_pairs(RunBlocks.allowed(role, at), RunBlocks.label), a.get("block", ""))
		if block.at < 0:
			block.text = "◀  Block: %s (not from there)  ▶" % RunBlocks.label(a.get("block", ""))
		way.offer(_pairs([-1, 0, 1], func(v: int) -> String: return RunBlocks.WAYS[v]), a.get("way", 0))
		gap.offer(_pairs(RunBlocks.GAPS, RunBlocks.gap_label), a.get("gap", 0))
		target.offer(_pairs(RunBlocks.WHO, func(v: String) -> String: return RunBlocks.WHO_LABELS[v]), a.get("who", "auto"))
		next.offer(_pairs(RunBlocks.THEN, func(v: String) -> String: return RunBlocks.THEN_LABELS[v]), a.get("then", "look"))
		_about.text = RunBlocks.HELP.get(a.get("block", ""), "")
	else:
		_about.text = {
			"carry": "He carries the ball.", "pitch": "He is the pitch man: he stays outside the quarterback.",
			"exchange": "He takes the first handoff and gives it to the carrier coming back the other way.",
			"route": "He runs his route, and the quarterback can throw to him.", "quarterback": "",
		}.get(duty, "")

	for c: Control in [option_kind, read, _option_about]:
		c.visible = option
	pitch_man.visible = _pitches()
	if option:
		var opt: Dictionary = spec["option"]
		option_kind.offer(_pairs(RunPlays.OPTIONS, func(v: String) -> String: return RunPlays.OPTION_LABELS[v]), opt["kind"])
		read.offer([["", "Nobody"]] + _pairs(RunPlays.READS.keys(), func(v: String) -> String: return RunPlays.READS[v]), opt["read"])
		pitch_man.offer(_pairs(Formations.ELIGIBLE, func(v: String) -> String: return v), opt["pitch"])
		_option_about.text = OPTION_HELP[opt["kind"]]

	for s: Stepper in [type, carrier]:
		s.visible = not _pitches()
	carrier.visible = carrier.visible and run["type"] not in ["sneak", "qb_run", "qb_counter"]
	track.visible = not _pitches() and run["type"] in ["handoff", "draw", "qb_run", "qb_counter"]
	via.visible = not option and run["type"] == "handoff"
	after.visible = not option and run["type"] in AFTER_TYPES
	var others: Array = Formations.ELIGIBLE.filter(func(r: String) -> bool: return r != run["carrier"] and RunPlays._in_backfield(r, at))
	via.offer([["", "Straight to him"]] + _pairs(others, func(v: String) -> String: return v), run.get("via", ""))
	if via.at < 0:
		via.text = "◀  First to: %s (not from there)  ▶" % run["via"]
	after.offer(_pairs(RunPlays.AFTERS, func(v: String) -> String: return RunPlays.AFTER_LABELS[v]), run.get("after", ""))
	type.offer(_pairs(["handoff", "jet"] if option else RunPlays.TYPES, func(v: String) -> String: return RunPlays.TYPE_LABELS[v]), run["type"])
	carrier.offer(_pairs(Formations.ELIGIBLE + (["QB"] if run["type"] == "draw" else []), func(v: String) -> String: return v), run["carrier"])
	track.offer(_pairs(RunPlays.TRACKS, func(v: String) -> String: return RunPlays.TRACK_LABELS[v]), run["track"])
	hole.offer(_pairs([-5, 5] if _pitches() else RunBlocks.GAPS.filter(func(v: int) -> bool: return v != 0), RunBlocks.gap_label), run["gap"])

	var was: Variant = scheme.value() if pick == null else pick
	var list := [["", "Pick one"]] + _pairs(RunPlays.SCHEMES.keys(), _scheme_label)
	for e: Dictionary in book.schemes:
		list.append(["own:" + String(e["name"]), "%s (yours)" % e["name"]])
	scheme.offer(list, was if was != null else "")
	if scheme.at < 0:
		scheme.offer(list, "")
	delete_scheme.visible = String(scheme.value()).begins_with("own:")
