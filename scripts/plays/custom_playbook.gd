class_name CustomPlaybook
extends RefCounted
## The formations and plays a person has made, for both sides of the ball,
## saved as JSON.
##
## A play keeps its own copy of the formation, so editing or deleting a
## formation never breaks a play that used it. Routes and defensive
## assignments are saved by name and drawn up again on load.

signal changed

## 1 had no defensive lists; 2 had no runs, options, motion or schemes. Both
## still load, and the old file is kept the first time it is replaced.
const VERSION := 3
const DEFAULT_PATH := "user://playbook.json"
const MAX_NAME := 24

var path := DEFAULT_PATH
var formations: Array[Dictionary] = []    # {name, positions}
## A pass is {name, formation, positions, routes, motion}. A run or an option
## play is {name, formation, positions, spec}: see RunPlays for the spec.
var plays: Array[Dictionary] = []
var schemes: Array[Dictionary] = []       # {name, blocks, toward}: which way it was drawn up
var def_formations: Array[Dictionary] = []    # {name, positions}
var def_plays: Array[Dictionary] = []         # {name, formation, positions, assigns}
var problems: Array[String] = []          # anything that could not be loaded
var _keep_old := false                    # back the file up before replacing it


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


# ------------------------------------------------------------------ queries

func play_data() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for e: Dictionary in plays:
		if e.has("spec"):
			out.append(RunPlays.build(e["name"], e["formation"], e["positions"], e["spec"]))
		else:
			out.append(OffensePlaybook.custom_pass(e["name"], e["formation"], e["positions"], e["routes"], e["motion"]))
	return out


func def_play_data() -> Array[DefPlayData]:
	var out: Array[DefPlayData] = []
	for e: Dictionary in def_plays:
		out.append(DefensePlaybook.custom(e["name"], e["formation"], e["positions"], e["assigns"]))
	return out


static func find(list: Array[Dictionary], name: String) -> int:
	for i in list.size():
		if String(list[i]["name"]).to_lower() == name.to_lower():
			return i
	return -1


## The first unused "Base 1", "Base 2", ...
static func free_name(list: Array[Dictionary], base: String) -> String:
	var n := 1
	while find(list, "%s %d" % [base, n]) >= 0:
		n += 1
	return "%s %d" % [base, n]


## Problems with a play, in plain words; empty means it can be saved.
static func check_play(positions: Dictionary, routes: Dictionary, motion: Dictionary = {}) -> Array[String]:
	var errs := Formations.validate(positions)
	if errs.is_empty():
		errs = RunPlays.check_motion(motion, positions)
	if not errs.is_empty():
		return errs
	positions = RunPlays.spots(positions, motion)
	var any_route := false
	for role: String in Formations.ELIGIBLE:
		var id: String = routes.get(role, "")
		if id == "":
			errs.append("Pick a route for %s." % role)
		elif id not in RouteLibrary.allowed(role, positions):
			errs.append("%s cannot run %s from there. Pick another route." % [role, RouteLibrary.label(id).to_lower()])
		elif id != RouteLibrary.BLOCK:
			any_route = true
	if errs.is_empty() and not any_route:
		errs.append("Send at least one player on a route.")
	return errs


## Problems with a defensive call, in plain words; empty means it can be saved.
static func check_def_play(positions: Dictionary, assigns: Dictionary) -> Array[String]:
	var errs := DefFormations.validate(positions)
	if not errs.is_empty():
		return errs
	for role: String in FC.DEF_ROLES:
		var id: String = assigns.get(role, "")
		if id == "":
			errs.append("Pick a job for %s." % role)
		elif not DefAssign.is_valid(id):
			errs.append("%s has a job this version does not know. Pick another." % role)
	return errs


static func _built_in_def_names() -> Array:
	return DefensePlaybook.for_people().map(func(p: DefPlayData) -> String: return p.name)


# ------------------------------------------------------------------ editing

## Saves a formation. `replacing` is the name of the one being edited, or ""
## for a new one. Returns an error message, or "" when it worked.
func save_formation(name: String, positions: Dictionary, replacing: String = "") -> String:
	name = name.strip_edges()
	var err := _name_error(formations, name, replacing, Formations.built_in().keys())
	if err == "":
		err = _first(Formations.validate(positions))
	if err != "":
		return err
	return _commit(formations, {"name": name, "positions": positions.duplicate()}, replacing)


func save_play(name: String, formation: String, positions: Dictionary, routes: Dictionary, replacing: String = "", motion: Dictionary = {}) -> String:
	name = name.strip_edges()
	var taken: Array = OffensePlaybook.for_people().map(func(p: PlayData) -> String: return p.name)
	var err := _name_error(plays, name, replacing, taken)
	if err == "":
		err = _first(check_play(positions, routes, motion))
	if err != "":
		return err
	var entry := {"name": name, "formation": formation, "positions": positions.duplicate(), "routes": {}, "motion": motion.duplicate()}
	for role: String in Formations.ELIGIBLE:
		entry["routes"][role] = routes[role]
	return _commit(plays, entry, replacing)


## Saves a run or an option play, described the way RunPlays does it.
func save_run(name: String, formation: String, positions: Dictionary, spec: Dictionary, replacing: String = "") -> String:
	name = name.strip_edges()
	var taken: Array = OffensePlaybook.for_people().map(func(p: PlayData) -> String: return p.name)
	var err := _name_error(plays, name, replacing, taken)
	if err == "":
		err = _first(RunPlays.check(positions, spec))
	if err != "":
		return err
	return _commit(plays, {"name": name, "formation": formation, "positions": positions.duplicate(), "spec": _trim(spec)}, replacing)


## Saves everybody's blocks to use again on other runs. `toward` is the side the
## run they were drawn up for goes to. One with the same name is replaced.
func save_scheme(name: String, blocks: Dictionary, toward: int) -> String:
	name = name.strip_edges()
	var taken: Array = RunPlays.SCHEMES.values().map(func(row: Array) -> String: return row[0])
	var err := _name_error(schemes, name, name if find(schemes, name) >= 0 else "", taken)
	if err != "":
		return err
	if blocks.is_empty():
		return "There are no blocks to save yet."
	for role: String in blocks:
		if not RunBlocks.is_valid(blocks[role]):
			return "Pick a block for %s first." % role
	return _commit(schemes, {"name": name, "blocks": blocks.duplicate(true), "toward": -1 if toward < 0 else 1}, name)


## Only what the play uses: a block somebody had before he was given the ball,
## say, is not kept.
static func _trim(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate(true)
	for role: String in spec["blocks"]:
		if RunPlays.duty(role, spec) != "":
			out["blocks"].erase(role)
	for role: String in spec["routes"]:
		if RunPlays.duty(role, spec) != "route":
			out["routes"].erase(role)
	return out


func save_def_formation(name: String, positions: Dictionary, replacing: String = "") -> String:
	name = name.strip_edges()
	var err := _name_error(def_formations, name, replacing, DefFormations.built_in().keys())
	if err == "":
		err = _first(DefFormations.validate(positions))
	if err != "":
		return err
	return _commit(def_formations, {"name": name, "positions": positions.duplicate()}, replacing)


func save_def_play(name: String, formation: String, positions: Dictionary, assigns: Dictionary, replacing: String = "") -> String:
	name = name.strip_edges()
	var err := _name_error(def_plays, name, replacing, _built_in_def_names())
	if err == "":
		err = _first(check_def_play(positions, assigns))
	if err != "":
		return err
	var entry := {"name": name, "formation": formation, "positions": positions.duplicate(), "assigns": {}}
	for role: String in FC.DEF_ROLES:
		entry["assigns"][role] = assigns[role]
	return _commit(def_plays, entry, replacing)


func remove(list: Array[Dictionary], name: String) -> String:
	var i := find(list, name)
	if i < 0:
		return ""
	var old := list[i]
	list.remove_at(i)
	var err := _write()
	if err != "":
		list.insert(i, old)
		return err
	changed.emit()
	return ""


func _commit(list: Array[Dictionary], entry: Dictionary, replacing: String) -> String:
	var before := list.duplicate()
	var i := find(list, replacing) if replacing != "" else -1
	if i >= 0:
		list[i] = entry
	else:
		list.append(entry)
	var err := _write()
	if err != "":
		list.assign(before)
		return err
	changed.emit()
	return ""


static func _first(errs: Array[String]) -> String:
	return "" if errs.is_empty() else errs[0]


static func _name_error(list: Array[Dictionary], name: String, replacing: String, reserved: Array) -> String:
	if name == "":
		return "Give it a name."
	if name.length() > MAX_NAME:
		return "Names can be at most %d characters." % MAX_NAME
	for r: String in reserved:
		# One they already have by that name may keep it when it is edited.
		if r.to_lower() == name.to_lower() and name.to_lower() != replacing.to_lower():
			return "%s is a built-in name. Pick another." % r
	var i := find(list, name)
	if i >= 0 and i != find(list, replacing):
		return "You already have one called %s." % list[i]["name"]
	return ""


# ------------------------------------------------------------------ storage

func _write() -> String:
	if _keep_old and FileAccess.file_exists(path):
		var bak := path + ".bak"
		var n := 2
		while FileAccess.file_exists(bak):
			bak = "%s.bak%d" % [path, n]
			n += 1
		if DirAccess.copy_absolute(_abs(path), _abs(bak)) != OK:
			return "Could not back up the old playbook, so nothing was saved."
	var data := {"version": VERSION, "formations": [], "plays": [], "def_formations": [], "def_plays": [], "schemes": []}
	for e: Dictionary in formations:
		data["formations"].append({"name": e["name"], "positions": _pack(e["positions"])})
	for e: Dictionary in plays:
		var out := {"name": e["name"], "formation": e["formation"], "positions": _pack(e["positions"])}
		for key: String in ["routes", "motion", "spec"]:
			if e.has(key):
				out[key] = e[key]
		data["plays"].append(out)
	for e: Dictionary in schemes:
		data["schemes"].append(e)
	for e: Dictionary in def_formations:
		data["def_formations"].append({"name": e["name"], "positions": _pack(e["positions"])})
	for e: Dictionary in def_plays:
		data["def_plays"].append({
			"name": e["name"], "formation": e["formation"],
			"positions": _pack(e["positions"]), "assigns": e["assigns"],
		})
	# Write beside the real file first, so a failure cannot damage it.
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Could not save the playbook: %s." % error_string(FileAccess.get_open_error())
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	var werr := f.get_error()
	f.close()
	if werr == OK:
		werr = DirAccess.rename_absolute(_abs(tmp), _abs(path))
	if werr != OK:
		return "Could not save the playbook: %s." % error_string(werr)
	_keep_old = false
	return ""


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


## Reads the saved file. Anything that does not make sense is skipped and
## listed in `problems`; the original file is then kept as a .bak when the
## playbook is next saved.
func load_file() -> void:
	formations.clear()
	plays.clear()
	def_formations.clear()
	def_plays.clear()
	schemes.clear()
	problems.clear()
	_keep_old = false
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	var data: Variant = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		data = json.data
	if not data is Dictionary or not (data as Dictionary).get("version") is float or int(data["version"]) not in [1, 2, VERSION]:
		_skip("The saved playbook could not be read.")
		return
	_keep_old = int(data["version"]) < VERSION
	for e: Variant in _list(data, "formations"):
		_load_formation(e)
	for e: Variant in _list(data, "plays"):
		_load_play(e)
	if int(data["version"]) < 2:
		return        # written before there was a defensive designer
	for e: Variant in _list(data, "def_formations"):
		_load_def_formation(e)
	for e: Variant in _list(data, "def_plays"):
		_load_def_play(e)
	if int(data["version"]) < 3:
		return
	for e: Variant in _list(data, "schemes"):
		_load_scheme(e)


func _list(data: Dictionary, key: String) -> Array:
	var v: Variant = data.get(key)
	if v is Array:
		return v
	_skip("The saved playbook has no list of %s." % key)
	return []


func _load_formation(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String:
		_skip("Skipped a formation that could not be read.")
		return
	var name: String = e["name"]
	var positions := _unpack(e.get("positions"))
	var err := _name_error(formations, name, "", Formations.built_in().keys())
	if err == "":
		err = _first(Formations.validate(positions))
	if err != "":
		_skip("Skipped formation %s: %s" % [name, err])
		return
	formations.append({"name": name, "positions": positions})


func _load_play(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("formation") is String or not (e.get("routes") is Dictionary or e.get("spec") is Dictionary):
		_skip("Skipped a play that could not be read.")
		return
	var name: String = e["name"]
	var positions := _unpack(e.get("positions"))
	if e.get("spec") is Dictionary:
		_load_run(name, e["formation"], positions, e["spec"])
		return
	var motion := _unpack_motion(e.get("motion"))
	var routes := {}
	for role: String in Formations.ELIGIBLE:
		var id: Variant = e["routes"].get(role)
		routes[role] = RouteLibrary.current_id(id) if id is String else ""
	# A play saved before a built-in one took its name is still theirs.
	var taken: Array = OffensePlaybook.core().map(func(p: PlayData) -> String: return p.name)
	var err := _name_error(plays, name, "", taken)
	if err == "":
		err = _first(check_play(positions, routes, motion))
	if err != "":
		_skip("Skipped play %s: %s" % [name, err])
		return
	plays.append({"name": name, "formation": e["formation"], "positions": positions, "routes": routes, "motion": motion})


func _load_run(name: String, formation: String, positions: Dictionary, raw: Dictionary) -> void:
	var taken: Array = OffensePlaybook.core().map(func(p: PlayData) -> String: return p.name)
	var err := _name_error(plays, name, "", taken)
	var spec := _unpack_spec(raw)
	if err == "":
		err = _first(RunPlays.check(positions, spec))
	if err != "":
		_skip("Skipped play %s: %s" % [name, err])
		return
	plays.append({"name": name, "formation": formation, "positions": positions, "spec": spec})


func _load_scheme(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("blocks") is Dictionary:
		_skip("Skipped a blocking scheme that could not be read.")
		return
	var name: String = e["name"]
	var blocks := _unpack_blocks(e["blocks"])
	var err := _name_error(schemes, name, "", [])
	if err == "" and blocks.is_empty():
		err = "It has no blocks this version knows."
	if err != "":
		_skip("Skipped blocking scheme %s: %s" % [name, err])
		return
	schemes.append({"name": name, "blocks": blocks, "toward": -1 if _whole(e.get("toward")) < 0 else 1})


func _load_def_formation(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String:
		_skip("Skipped a defensive formation that could not be read.")
		return
	var name: String = e["name"]
	var positions := _unpack(e.get("positions"))
	var err := _name_error(def_formations, name, "", DefFormations.built_in().keys())
	if err == "":
		err = _first(DefFormations.validate(positions))
	if err != "":
		_skip("Skipped defensive formation %s: %s" % [name, err])
		return
	def_formations.append({"name": name, "positions": positions})


func _load_def_play(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("formation") is String or not e.get("assigns") is Dictionary:
		_skip("Skipped a defensive play that could not be read.")
		return
	var name: String = e["name"]
	var positions := _unpack(e.get("positions"))
	var assigns := {}
	for role: String in FC.DEF_ROLES:
		var id: Variant = e["assigns"].get(role)
		assigns[role] = id if id is String else ""
	var err := _name_error(def_plays, name, "", _built_in_def_names())
	if err == "":
		err = _first(check_def_play(positions, assigns))
	if err != "":
		_skip("Skipped defensive play %s: %s" % [name, err])
		return
	def_plays.append({"name": name, "formation": e["formation"], "positions": positions, "assigns": assigns})


func _skip(why: String) -> void:
	_keep_old = true
	problems.append(why)


static func _pack(positions: Dictionary) -> Dictionary:
	var out := {}
	for role: String in positions:
		var v: Vector2 = positions[role]
		out[role] = [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	return out


## JSON has only one kind of number, and anything may be missing.
static func _whole(v: Variant) -> int:
	return int(v) if v is float or v is int else 0


static func _text(v: Variant) -> String:
	return v if v is String else ""


static func _unpack_motion(v: Variant) -> Dictionary:
	if not v is Dictionary or (v as Dictionary).is_empty():
		return {}
	var out := {"role": _text(v.get("role")), "kind": _text(v.get("kind"))}
	if v.get("x") is float:
		out["x"] = v["x"]
	return out


static func _unpack_blocks(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for role: Variant in v:
			var a: Variant = v[role]
			if role is String and role in FC.OFF_ROLES and a is Dictionary:
				var job := RunBlocks.job(_text(a.get("block")), _whole(a.get("way")), _whole(a.get("gap")), _text(a.get("who")), _text(a.get("then")))
				if RunBlocks.is_valid(job):
					out[role] = job
	return out


static func _unpack_spec(v: Dictionary) -> Dictionary:
	var spec := RunPlays.empty_spec()
	var run: Variant = v.get("run")
	if run is Dictionary:
		spec["run"] = {"type": _text(run.get("type")), "carrier": _text(run.get("carrier")), "track": _text(run.get("track")), "gap": _whole(run.get("gap"))}
	spec["blocks"] = _unpack_blocks(v.get("blocks"))
	var opt: Variant = v.get("option")
	if opt is Dictionary and not (opt as Dictionary).is_empty():
		spec["option"] = {"kind": _text(opt.get("kind")), "read": _text(opt.get("read")), "pitch": _text(opt.get("pitch"))}
	var routes: Variant = v.get("routes")
	if routes is Dictionary:
		for role: Variant in routes:
			if role is String and role in Formations.ELIGIBLE and routes[role] is String:
				spec["routes"][role] = RouteLibrary.current_id(routes[role])
	spec["motion"] = _unpack_motion(v.get("motion"))
	return spec


static func _unpack(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for role: Variant in v:
			var xy: Variant = v[role]
			if role is String and xy is Array and xy.size() == 2 and xy[0] is float and xy[1] is float:
				out[role] = Vector2(xy[0], xy[1])
	return out
