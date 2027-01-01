class_name ActionEditor
extends VBoxContainer
## The part of the play designer that sets up a pass thrown off a fake or from a
## moving pocket: what the picked player does, then what the quarterback does,
## which way, and who he fakes to. It edits the draft it is given (`spec`, see
## ActionPass) and says so with `changed`.

signal changed

const DIM := Look.SOFT
const SIDES := {-1: "Left", 1: "Right"}

var spec := {}
var positions := {}
var role := "X"

var route := Stepper.new("Route")
var fake := Stepper.new("First")
var fake_way := Stepper.new("Fake to")
var fake_gap := Stepper.new("Fake gap")
var block := Stepper.new("Block")
var way := Stepper.new("Direction")
var everybody := Button.new()
var action := Stepper.new("Quarterback")
var side := Stepper.new("Comes out")
var fake_to := Stepper.new("Fakes to")

var _about := Label.new()
var _action_about := Label.new()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)


func build() -> void:
	for s: Stepper in [route, fake, fake_way, fake_gap, block, way]:
		add_child(s)
	everybody.text = "The whole line does this"
	everybody.custom_minimum_size.y = 32
	everybody.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	everybody.pressed.connect(_whole_line)
	add_child(everybody)
	_note(_about)
	var l := Label.new()
	l.text = "The play"
	_note(l)
	for s: Stepper in [action, side, fake_to]:
		add_child(s)
	_note(_action_about)

	route.chosen.connect(func(id: String) -> void:
		spec["routes"][role] = id
		_done())
	fake.chosen.connect(_on_fake)
	fake_way.chosen.connect(func(id: int) -> void:
		spec["fakes"][role]["way"] = id
		spec["fakes"][role]["gap"] = absi(int(spec["fakes"][role].get("gap", 0))) * (id if id != 0 else 1)
		_done())
	fake_gap.chosen.connect(func(id: int) -> void:
		spec["fakes"][role]["gap"] = id
		if id != 0:
			spec["fakes"][role]["way"] = signi(id)
		_done())
	block.chosen.connect(func(id: String) -> void:
		spec["blocks"][role] = {"block": id, "way": _job().get("way", 0) if id in ActionPass.SIDED else 0}
		_done())
	way.chosen.connect(func(id: int) -> void:
		spec["blocks"][role] = {"block": _job()["block"], "way": id}
		_done())
	action.chosen.connect(func(id: String) -> void:
		spec["pass"]["action"] = id
		if id == "boot" and spec["pass"]["fake"] == "":
			spec["pass"]["fake"] = _back()
		_done())
	side.chosen.connect(func(_id: int) -> void:
		turn_round()
		_done())
	fake_to.chosen.connect(func(id: String) -> void:
		spec["pass"]["fake"] = id
		_done())


func _note(l: Label) -> void:
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)


## Points it at a draft.
func edit(p_spec: Dictionary, p_positions: Dictionary) -> void:
	spec = p_spec
	positions = p_positions
	settle()


func show_player(p_role: String) -> void:
	role = p_role
	refresh()


func focus_first() -> void:
	for c: Control in [route, block, action]:
		if c.visible:
			c.grab_focus()
			return


## The play as it will be saved: no blocks for men on routes, and no blanks.
func finished() -> Dictionary:
	var out := spec.duplicate(true)
	for r: String in FC.OFF_ROLES:
		if String(out["routes"].get(r, "")) == "":
			out["routes"].erase(r)
		else:
			out["blocks"].erase(r)
		if String(out["fakes"].get(r, {}).get("block", "")) == "":
			out["fakes"].erase(r)
		elif out["fakes"][r]["block"] == ActionPass.SELL and not out["routes"].has(r):
			out["fakes"].erase(r)        # he is blocking anyway
	return out


## The same, less anything that cannot be drawn from where the men are.
func drawable() -> Dictionary:
	var out := finished()
	var at := _spots()
	for r: String in out["routes"].keys():
		if out["routes"][r] not in ActionPass.routes_for(r, at):
			out["routes"].erase(r)
	for r: String in out["fakes"].keys():
		if out["fakes"][r]["block"] not in ActionPass.fakes_for(r, at):
			out["fakes"].erase(r)
	for r: String in out["blocks"].keys():
		if out["blocks"][r].get("block", "") not in ActionPass.blocks_for(r, at):
			out["blocks"].erase(r)
	return out


func _spots() -> Dictionary:
	return RunPlays.spots(positions, spec["motion"])


## What he is told to do when he has no route.
func _job() -> Dictionary:
	return spec["blocks"].get(role, {"block": "cup", "way": 0})


## Somebody to fake to: the running back if he is there.
func _back() -> String:
	var at := _spots()
	for r: String in ["RB", "H", "Z", "Y", "X"]:
		if ActionPass.in_backfield(r, at):
			return r
	return ""


# ------------------------------------------------------------------- changes

func _done() -> void:
	settle()
	refresh()
	changed.emit()


## Gives a block to anybody who has neither that nor a route. What no longer
## fits where a man lines up is left alone: the designer points it out.
func settle() -> void:
	var at := _spots()
	for r: String in FC.OFF_ROLES:
		if r == "QB" or spec["blocks"].has(r) or String(spec["routes"].get(r, "")) != "":
			continue
		var fit := ActionPass.blocks_for(r, at)
		if not fit.is_empty():
			spec["blocks"][r] = {"block": "edge" if ActionPass.in_backfield(r, at) else fit[0], "way": 0}


func _on_fake(id: String) -> void:
	if id == "":
		spec["fakes"].erase(role)
	elif id == ActionPass.SELL:
		spec["fakes"][role] = {"block": id}
	else:
		var was: Dictionary = spec["fakes"].get(role, {})
		spec["fakes"][role] = RunBlocks.job(id, int(was.get("way", 0)), int(was.get("gap", 0)))
	_done()


## The quarterback comes out on the other side now, and so does everybody
## who was fooling somebody or blocking for him.
func turn_round() -> void:
	spec["pass"]["way"] = -int(spec["pass"]["way"])
	spec["blocks"] = RunEditor.mirror(spec["blocks"])
	for r: String in spec["fakes"]:
		spec["fakes"][r] = PlayData.mirror_job(spec["fakes"][r])


func _whole_line() -> void:
	for r: String in FC.OL_ROLES:
		spec["blocks"][r] = _job().duplicate()
	_done()


# ------------------------------------------------------------------- display

## Puts what the draft says on every line, and hides the lines that do not
## apply to this man.
func refresh() -> void:
	if spec.is_empty():
		return
	var at := _spots()
	var how: Dictionary = spec["pass"]
	var on_line := role in FC.OL_ROLES
	var id: String = spec["routes"].get(role, "")
	var fakes := ActionPass.fakes_for(role, at) if role in Formations.ELIGIBLE else ([""] as Array[String])
	var mine: Dictionary = spec["fakes"].get(role, {})
	var fits := ActionPass.blocks_for(role, at)

	route.visible = role in Formations.ELIGIBLE
	if route.visible:
		route.offer([["", "None, he blocks" if not fits.is_empty() else "None"]] + RunEditor._pairs(ActionPass.routes_for(role, at), RouteLibrary.label), id)
		if route.at < 0:
			route.text = "◀  Route: %s (not from there)  ▶" % RouteLibrary.label(id)
	fake.visible = fakes.size() > 1 or not mine.is_empty()
	fake.offer(RunEditor._pairs(fakes, ActionPass.fake_label), mine.get("block", ""))
	if fake.at < 0:
		fake.text = "◀  First: %s (not from there)  ▶" % ActionPass.fake_label(mine["block"])
	fake_way.visible = fake.visible and String(mine.get("block", "")) not in ["", ActionPass.SELL]
	fake_gap.visible = fake_way.visible and mine["block"] in ["fake_dive", "fake_counter"]
	fake_way.offer(RunEditor._pairs([-1, 0, 1], func(v: int) -> String: return RunBlocks.WAYS[v]), int(mine.get("way", 0)))
	fake_gap.offer(RunEditor._pairs(RunBlocks.GAPS, RunBlocks.gap_label), int(mine.get("gap", 0)))

	var a := _job()
	block.visible = id == "" and role != "QB" and not fits.is_empty()
	block.offer(RunEditor._pairs(fits, func(v: String) -> String: return ActionPass.BLOCK_LABELS[v]), a["block"])
	if block.at < 0:
		block.text = "◀  Block: %s (not from there)  ▶" % ActionPass.BLOCK_LABELS.get(a["block"], "?")
	way.visible = block.visible and a["block"] in ActionPass.SIDED
	way.offer(RunEditor._pairs([-1, 0, 1], func(v: int) -> String: return RunBlocks.WAYS[v]), int(a.get("way", 0)))
	everybody.visible = on_line
	_about.text = ActionPass.BLOCK_HELP.get(a["block"], "") if block.visible else ""
	if fake_way.visible:
		_about.text = RunBlocks.HELP.get(mine["block"], "")
	elif fake.visible and mine.get("block", "") == ActionPass.SELL and id != "":
		_about.text = "He blocks for a moment, then runs his route."
	_about.visible = _about.text != ""

	action.offer(RunEditor._pairs(ActionPass.ACTIONS, func(v: String) -> String: return ActionPass.LABELS[v]), how["action"])
	side.offer(RunEditor._pairs([-1, 1], func(v: int) -> String: return SIDES[v]), int(how["way"]))
	var men: Array = Formations.ELIGIBLE.filter(func(r: String) -> bool: return ActionPass.in_backfield(r, at))
	fake_to.offer([["", "Nobody"]] + RunEditor._pairs(men, func(v: String) -> String: return v), how["fake"])
	if fake_to.at < 0:
		fake_to.text = "◀  Fakes to: %s (not in the backfield)  ▶" % how["fake"]
	_action_about.text = ActionPass.HELP[how["action"]]
