class_name CustomPlaybook
extends RefCounted
## The formations and plays a person has made, for both sides of the ball,
## saved as JSON.
##
## A play keeps its own copy of the formation, so editing or deleting a
## formation never breaks a play that used it. Routes and defensive
## assignments are saved by name and drawn up again on load.
##
## A play is known by the formation it is in together with its name (see
## `key`), so "Cover 3" may be saved in two formations and they are two plays.
## Each play also says whose formation its label means: one of the player's
## own, a built-in one, or one that is no longer there.
##
## A name that comes with the game is only refused when something new is
## saved. Whatever is already in a file is the player's and is always loaded,
## even when a later version of the game has taken the same name for
## something of its own: it is then shown as "Name (yours)".
##
## Nothing in a file is thrown away. An entry that cannot be used is set
## aside, and a part of an entry this version does not understand is kept
## beside it (under "_rest"); both are written back exactly as they were.

signal changed

## 1 had no defensive lists; 2 had no runs, options, motion or schemes; 3 knew
## a play by its name alone and had no stunts. All still load, and the old file
## is kept the first time it is replaced.
const VERSION := 4
const READS := [1, 2, 3, 4]
const DEFAULT_PATH := "user://playbook.json"
const MAX_NAME := 24

const SRC_BUILT := "built"       # the play's formation is one that comes with the game
const SRC_OWN := "own"           # it is one the player made
const SRC_LOST := "lost"         # it is not there any more
const SRCS := [SRC_BUILT, SRC_OWN, SRC_LOST]
const OWN_ID := "own:"           # what the id of every play made in the designer starts with
const YOURS := " (yours)"        # added, on screen, to a name the game also has for something of its own

## The lists in a file, in the order they are read, and the version each came in with.
const LISTS := ["formations", "plays", "def_formations", "def_plays", "schemes", "stunts"]
const SINCE := {"formations": 1, "plays": 1, "def_formations": 2, "def_plays": 2, "schemes": 3, "stunts": 4}
## What a defensive call may say besides where everybody stands and his job,
## and a defensive formation besides where everybody stands.
const DEF_EXTRAS := ["box", "tech", "gaps", "fits", "place", "stunt"]
const FORMATION_EXTRAS := ["box", "tech"]
const TITLES := {
	"formations": "formations", "plays": "plays", "def_formations": "defensive formations",
	"def_plays": "defensive plays", "schemes": "blocking schemes", "stunts": "stunts",
}
const REST := "_rest"            # where an entry keeps the parts of itself that were not understood
const KEPT := " It stays in the file as it is."

## The run fits that can be picked for a man by hand, and how he takes on a
## block there: RunFits says which there are, since it is what plays them.
const FIT_KINDS := RunFits.KIND_NAMES
const FIT_TAKES := RunFits.TAKE_NAMES

var path := DEFAULT_PATH
var formations: Array[Dictionary] = []    # {name, positions}
## A pass is {name, formation, in, positions, routes, motion}. A run or an
## option play is {name, formation, in, positions, spec}: see RunPlays for the
## spec. "in" is one of SRCS: whose formation the label means.
var plays: Array[Dictionary] = []
var schemes: Array[Dictionary] = []       # {name, blocks, toward}: which way it was drawn up
var def_formations: Array[Dictionary] = []    # {name, positions} and perhaps box, tech
## {name, formation, in, positions, assigns} and perhaps any of DEF_EXTRAS.
## "unknown" lists the men whose saved job is not one this version knows.
var def_plays: Array[Dictionary] = []
var stunts: Array[Dictionary] = []        # {name, toward, men}: see StuntPackage
## list name -> the entries of that list that could not be used, exactly as
## they were in the file. They are tried again every time the file is loaded.
var set_aside := {}
var kept := {}                            # anything else in the file this version does not read, as it was
var problems: Array[String] = []          # anything that could not be loaded
## The names that come with the game: formations, schemes and stunts by name,
## plays by key.
var built := shipped()
var _keep_old := false                    # back the file up before replacing it


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


# ------------------------------------------------------------------ identity

## What a play is known by: whose formation it is in, the formation and its
## name. Two plays with one key are the same play.
static func key(src: String, formation: String, name: String) -> String:
	return src + "\n" + formation.to_lower() + "\n" + name.to_lower()


## The key of a saved play or defensive call.
static func key_of(e: Dictionary) -> String:
	return key(String(e.get("in", SRC_BUILT)), String(e["formation"]), String(e["name"]))


static func find_key(list: Array[Dictionary], k: String) -> int:
	for i in list.size():
		if key_of(list[i]) == k:
			return i
	return -1


## The id a saved play or defensive call is called by on the field.
static func id_of(e: Dictionary) -> String:
	return OWN_ID + key_of(e)


## Where the saved play with this id is in its list, or -1. A formation that
## is saved or deleted can change the id of a play made in it, but never the
## play's place in the list: whoever has to keep track of one through that
## notes its place first, and reads its id from there afterwards.
static func find_id(list: Array[Dictionary], id: String) -> int:
	return find_key(list, id.trim_prefix(OWN_ID)) if id.begins_with(OWN_ID) else -1


## Whose formation a label means: the player's own comes first, then a
## built-in one, and failing both it is lost.
static func source_of(formation: String, own: Array[Dictionary], built_names: Array) -> String:
	if find(own, formation) >= 0:
		return SRC_OWN
	return SRC_BUILT if _named(built_names, formation) else SRC_LOST


## The names the game has for things of its own, as this version ships.
static func shipped() -> Dictionary:
	var out := {
		"formations": Formations.built_in().keys(), "def_formations": DefFormations.built_in().keys(),
		"plays": [], "def_plays": [], "schemes": [], "stunts": [],
	}
	for p: PlayData in OffensePlaybook.for_people():
		out["plays"].append(key(SRC_BUILT, p.formation, p.name))
	for p: DefPlayData in DefensePlaybook.for_people():
		out["def_plays"].append(key(SRC_BUILT, p.formation, p.name))
	for row: Array in RunPlays.SCHEMES.values():
		out["schemes"].append(row[0])
	for row: Array in StuntPackage.BUILT_IN.values():
		out["stunts"].append(row[0])
	return out


## The formation a play is in, as it is shown: one of the player's own that
## has a built-in formation's name is marked as theirs.
static func formation_shown(play: Variant) -> String:
	return formation_label(play.formation, play.src, play is DefPlayData)


## The same for a formation label and whose formation it means (one of SRCS).
static func formation_label(formation: String, src: String, defense: bool) -> String:
	var names: Array = (DefFormations.built_in() if defense else Formations.built_in()).keys()
	return formation + YOURS if src == SRC_OWN and _named(names, formation) else formation


static func _named(names: Array, name: String) -> bool:
	for n: String in names:
		if n.to_lower() == name.to_lower():
			return true
	return false


# ------------------------------------------------------------------ queries

func play_data() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for e: Dictionary in plays:
		var p: PlayData
		if e.has("spec"):
			p = RunPlays.build(e["name"], e["formation"], e["positions"], e["spec"])
		else:
			p = OffensePlaybook.custom_pass(e["name"], e["formation"], e["positions"], e["routes"], e["motion"])
		p.id = id_of(e)
		p.src = e["in"]
		p.own = true
		p.shown = _shown(e, built["plays"])
		out.append(p)
	return out


## The saved calls, ready to be played. Anything about one that the player
## should hear (a stunt that no longer fits it, say) is added to `notes`.
func def_play_data(notes: Array[String] = []) -> Array[DefPlayData]:
	var out: Array[DefPlayData] = []
	for e: Dictionary in def_plays:
		var p := DefensePlaybook.custom(e["name"], e["formation"], e["positions"], playable_jobs(e), extras(e), notes)
		p.id = id_of(e)
		p.src = e["in"]
		p.own = true
		p.shown = _shown(e, built["def_plays"])
		out.append(p)
	return out


## The built-in packages and the saved ones, to be laid over a call at the line.
func packages() -> Array[Dictionary]:
	var out := StuntPackage.built_in()
	for e: Dictionary in stunts:
		out.append({"name": e["name"], "toward": e["toward"], "men": (e["men"] as Dictionary).duplicate(true)})
	return out


## Everybody's job in a saved call as it is played: a man whose saved job is
## not one this version knows is given a plain one for where he stands.
static func playable_jobs(e: Dictionary) -> Dictionary:
	var out := {}
	for role: String in FC.DEF_ROLES:
		var id: String = e["assigns"].get(role, "")
		out[role] = id if DefAssign.is_valid(id) else DefensePlaybook.stand_in(e["positions"].get(role, Vector2.ZERO))
	return out


## Whatever a saved call says besides spots and jobs (see DEF_EXTRAS), as
## DefensePlaybook.custom and save_def_play take it.
static func extras(e: Dictionary) -> Dictionary:
	var out := {}
	for k: String in DEF_EXTRAS:
		if e.has(k):
			out[k] = e[k].duplicate(true)
	return out


## "Name (yours)" for a saved play that has the key of a built-in one, else "".
static func _shown(e: Dictionary, taken: Array) -> String:
	return String(e["name"]) + YOURS if key_of(e) in taken else ""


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


## True when the file on disk will be copied to a .bak before it is next
## replaced: it is from an older version, or part of it could not be read.
func will_back_up() -> bool:
	return _keep_old


# ------------------------------------------------------------------ editing

## Saves a formation. `replacing` is the name of the one being edited, or ""
## for a new one. Returns an error message, or "" when it worked.
##
## The plays made in a formation follow it when it is renamed, and plays
## whose formation had gone are taken in by a new one of that name. Neither
## may put two plays of one name in the same formation.
func save_formation(name: String, positions: Dictionary, replacing: String = "") -> String:
	name = name.strip_edges()
	var err := _name_error(formations, name, replacing, built["formations"])
	if err == "":
		err = _first(Formations.validate(positions))
	if err != "":
		return err
	return _commit_formation(formations, plays, {"name": name, "positions": positions.duplicate()}, replacing)


## Saves a pass. `replacing` is the key of the play being edited, or "" for a
## new one; a bare name means the play of that name in `formation`, or failing
## that the only play of that name. `src` says whose formation `formation` is
## (one of SRCS); left out, it is the player's own if they have one of that
## name, else the built-in one.
func save_play(name: String, formation: String, positions: Dictionary, routes: Dictionary, replacing: String = "", motion: Dictionary = {}, src: String = "") -> String:
	name = name.strip_edges()
	var slot := _slot(plays, formations, "formations", "plays", name, formation, replacing, src)
	var err: String = slot["err"]
	if err == "":
		err = _first(check_play(positions, routes, motion))
	if err != "":
		return err
	var entry := {"name": name, "formation": formation, "in": slot["in"], "positions": positions.duplicate(), "routes": {}, "motion": motion.duplicate()}
	for role: String in Formations.ELIGIBLE:
		entry["routes"][role] = routes[role]
	return _commit(plays, entry, slot["at"])


## Saves a run or an option play, described the way RunPlays does it.
## `replacing` and `src` are as for save_play.
func save_run(name: String, formation: String, positions: Dictionary, spec: Dictionary, replacing: String = "", src: String = "") -> String:
	name = name.strip_edges()
	var slot := _slot(plays, formations, "formations", "plays", name, formation, replacing, src)
	var err: String = slot["err"]
	if err == "":
		err = _first(RunPlays.check(positions, spec))
	if err != "":
		return err
	return _commit(plays, {"name": name, "formation": formation, "in": slot["in"], "positions": positions.duplicate(), "spec": _trim(spec)}, slot["at"])


## Saves everybody's blocks to use again on other runs. `toward` is the side the
## run they were drawn up for goes to. One with the same name is replaced.
func save_scheme(name: String, blocks: Dictionary, toward: int) -> String:
	name = name.strip_edges()
	var err := _name_error(schemes, name, name if find(schemes, name) >= 0 else "", built["schemes"])
	if err != "":
		return err
	if blocks.is_empty():
		return "There are no blocks to save yet."
	for role: String in blocks:
		if not RunBlocks.is_valid(blocks[role]):
			return "Pick a block for %s first." % role
	return _commit(schemes, {"name": name, "blocks": blocks.duplicate(true), "toward": -1 if toward < 0 else 1}, find(schemes, name))


## Saves a stunt or blitz package to lay over other calls (see StuntPackage).
## `toward` is the side it was drawn up for, 0 when it has none. One with the
## same name is replaced. A call that uses a package keeps its own copy.
func save_stunt(name: String, men: Dictionary, toward: int) -> String:
	name = name.strip_edges()
	var err := _name_error(stunts, name, name if find(stunts, name) >= 0 else "", built["stunts"])
	if err != "":
		return err
	if men.is_empty():
		return "There is nothing in the package yet."
	var read := StuntPackage.clean({"name": name, "toward": signi(toward), "men": men})
	var odd: Dictionary = (read["rest"] as Dictionary).get("men", {})
	for role: String in men:
		if odd.has(role):
			return "Pick a job for %s that this version knows." % role
	var entry: Dictionary = read["ok"]
	var at := find(stunts, name)
	# What was not understood of the package it replaces stays with it, but
	# not about the side or the men when those have been chosen again.
	var rest := {}
	if at >= 0:
		rest = (stunts[at].get(REST, {}) as Dictionary).duplicate(true)
		for part: String in ["toward", "men"]:
			if entry[part] != stunts[at][part]:
				rest.erase(part)
	entry[REST] = rest
	return _commit(stunts, entry, at)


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


## Saves a defensive formation. `extra` may give its "box" (who plays up at
## the line) and "tech" (role -> technique); one that is left out stays as it
## was in the formation being replaced. Its plays follow it as in
## save_formation.
func save_def_formation(name: String, positions: Dictionary, replacing: String = "", extra: Dictionary = {}) -> String:
	name = name.strip_edges()
	var err := _name_error(def_formations, name, replacing, built["def_formations"])
	if err == "":
		err = _first(DefFormations.validate(positions))
	if err != "":
		return err
	var entry := {"name": name, "positions": positions.duplicate()}
	var at := find(def_formations, replacing) if replacing != "" else -1
	_give_extras(FORMATION_EXTRAS, extra, entry, def_formations[at] if at >= 0 else {})
	return _commit_formation(def_formations, def_plays, entry, replacing)


## Saves a defensive call. `replacing` and `src` are as for save_play.
## `extra` holds whatever else was chosen for it (see DEF_EXTRAS); a part
## that is left out stays as it was in the call being replaced, and an empty
## one clears it.
func save_def_play(name: String, formation: String, positions: Dictionary, assigns: Dictionary, replacing: String = "", extra: Dictionary = {}, src: String = "") -> String:
	name = name.strip_edges()
	var slot := _slot(def_plays, def_formations, "def_formations", "def_plays", name, formation, replacing, src)
	var err: String = slot["err"]
	if err == "":
		err = _first(check_def_play(positions, assigns))
	if err != "":
		return err
	var entry := {"name": name, "formation": formation, "in": slot["in"], "positions": positions.duplicate(), "assigns": {}}
	for role: String in FC.DEF_ROLES:
		entry["assigns"][role] = assigns[role]
	var at: int = slot["at"]
	_give_extras(DEF_EXTRAS, extra, entry, def_plays[at] if at >= 0 else {})
	return _commit(def_plays, entry, at)


## Writes the playbook out as it stands. Nothing is changed, but a file from
## an older version becomes one of this version (and is kept as a .bak).
func save() -> String:
	return _write_or_undo(_snapshot())


## Takes a formation, a scheme or a package out. The plays that were made in
## a formation stay, as plays that have lost theirs. A play is taken out with
## remove_play: a name alone does not say which play is meant.
func remove(list: Array[Dictionary], name: String) -> String:
	if is_same(list, plays) or is_same(list, def_plays):
		return "A play is taken out by its key, not its name."
	var i := find(list, name)
	if i < 0:
		return ""
	var before := _snapshot()
	var gone: String = list[i]["name"]
	list.remove_at(i)
	if is_same(list, formations):
		_orphan(plays, gone)
	elif is_same(list, def_formations):
		_orphan(def_plays, gone)
	return _write_or_undo(before)


## Takes out the play or defensive call with this key.
func remove_play(list: Array[Dictionary], k: String) -> String:
	var i := find_key(list, k)
	if i < 0:
		return ""
	var before := _snapshot()
	list.remove_at(i)
	return _write_or_undo(before)


## The plays made in a formation of the player's own that is gone are now
## plays that have lost theirs.
func _orphan(its_plays: Array[Dictionary], formation: String) -> void:
	for i in its_plays.size():
		var e := its_plays[i]
		if e["in"] != SRC_OWN or String(e["formation"]).to_lower() != formation.to_lower():
			continue
		var to := e.duplicate()
		to["in"] = SRC_LOST
		its_plays[i] = to
		to["name"] = _free_copy(its_plays, i, e["name"])


## Where a play being saved goes: {"at": the place in the list of the play it
## replaces or -1, "in": whose formation it is in, "err": why it cannot be
## saved under this name, or ""}.
func _slot(list: Array[Dictionary], own: Array[Dictionary], formations_key: String, plays_key: String, name: String, formation: String, replacing: String, src: String) -> Dictionary:
	var out := {"at": -1, "in": src, "err": ""}
	if replacing.contains("\n"):
		out["at"] = find_key(list, replacing)
	elif replacing != "":
		var named: Array[int] = []
		var here: Array[int] = []
		for i in list.size():
			if String(list[i]["name"]).to_lower() == replacing.to_lower():
				named.append(i)
				if String(list[i]["formation"]).to_lower() == formation.to_lower():
					here.append(i)
		if here.size() == 1:
			out["at"] = here[0]
		elif here.is_empty() and named.size() == 1:
			out["at"] = named[0]
		elif not named.is_empty():
			out["err"] = "Two plays are called %s." % replacing
			return out
	var at: int = out["at"]
	if src not in SRCS:
		# A play that stays in its formation stays in the same one, whatever
		# else has come to share that formation's name.
		var stays := at >= 0 and String(list[at]["formation"]).to_lower() == formation.to_lower()
		out["in"] = list[at]["in"] if stays else source_of(formation, own, built[formations_key])
	if name == "":
		out["err"] = "Give it a name."
		return out
	if name.length() > MAX_NAME:
		out["err"] = "Names can be at most %d characters." % MAX_NAME
		return out
	var k := key(out["in"], formation, name)
	var i := find_key(list, k)
	# One they already have by that name may keep it when it is edited.
	if out["in"] == SRC_BUILT and k in built[plays_key] and not (at >= 0 and key_of(list[at]) == k):
		out["err"] = "%s is a built-in name in %s. Pick another." % [name, formation]
	elif i >= 0 and i != at:
		out["err"] = "There is already a play called %s in %s." % [list[i]["name"], formation]
	return out


## The parts of `extra` that are named in `keys`, sorted into `entry` and its
## unread rest. A part `extra` does not mention is taken from `old`, the entry
## being replaced, which also hands on everything it had that was not
## understood. A part that has been chosen again hands nothing on: `entry`
## always leaves here with its rest settled, even when that is nothing.
static func _give_extras(keys: Array, extra: Dictionary, entry: Dictionary, old: Dictionary) -> void:
	var rest: Dictionary = (old.get(REST, {}) as Dictionary).duplicate(true)
	for k: String in keys:
		if not extra.has(k):
			if old.has(k):
				entry[k] = old[k].duplicate(true)
			continue
		var part := _unpack_extra(k, extra[k])
		var same: bool = (old.has(k) and old[k] == part["ok"]) or (not old.has(k) and _nothing(part["ok"]))
		if not same:
			rest.erase(k)
		if part["rest"] != null:
			rest[k] = part["rest"]
		if not _nothing(part["ok"]):
			entry[k] = part["ok"]
	entry[REST] = rest


## What was not understood of `old`, the entry `entry` replaces, goes with it:
## unless `entry` has settled its own rest already (see _give_extras), for then
## whatever is missing from it was left out on purpose. An entry with nothing
## left over does not say so.
static func _hand_on(entry: Dictionary, old: Dictionary) -> void:
	if not entry.has(REST) and old.has(REST):
		entry[REST] = (old[REST] as Dictionary).duplicate(true)
	if entry.has(REST) and (entry[REST] as Dictionary).is_empty():
		entry.erase(REST)


func _commit(list: Array[Dictionary], entry: Dictionary, at: int) -> String:
	var before := _snapshot()
	_hand_on(entry, list[at] if at >= 0 else {})
	if at >= 0:
		list[at] = entry
	else:
		list.append(entry)
	return _write_or_undo(before)


## Saves a formation along with what it means for the plays made in it.
func _commit_formation(list: Array[Dictionary], its_plays: Array[Dictionary], entry: Dictionary, replacing: String) -> String:
	var name: String = entry["name"]
	var at := find(list, replacing) if replacing != "" else -1
	var was: String = list[at]["name"] if at >= 0 else ""
	var before := _snapshot()
	var moved := false
	for i in its_plays.size():
		var e := its_plays[i]
		var label := String(e["formation"]).to_lower()
		var follows: bool = at >= 0 and e["in"] == SRC_OWN and label == was.to_lower() and e["formation"] != name
		var taken_in: bool = e["in"] == SRC_LOST and label == name.to_lower()
		if follows or taken_in:
			var to := e.duplicate()
			to["formation"] = name
			to["in"] = SRC_OWN
			its_plays[i] = to
			moved = true
	if moved:
		var seen := {}
		for e: Dictionary in its_plays:
			if seen.has(key_of(e)):
				_restore(before)
				return "There is already a play called %s in %s." % [e["name"], name]
			seen[key_of(e)] = true
	_hand_on(entry, list[at] if at >= 0 else {})
	if at >= 0:
		list[at] = entry
	else:
		list.append(entry)
	return _write_or_undo(before)


func _lists() -> Dictionary:
	return {
		"formations": formations, "plays": plays, "def_formations": def_formations,
		"def_plays": def_plays, "schemes": schemes, "stunts": stunts,
	}


## Every list as it stands, to go back to if the file cannot be written. An
## entry is never changed where it is: it is replaced by a changed copy.
func _snapshot() -> Dictionary:
	var out := {}
	var all := _lists()
	for k: String in all:
		out[k] = (all[k] as Array).duplicate()
	return out


func _restore(before: Dictionary) -> void:
	var all := _lists()
	for k: String in all:
		var list: Array[Dictionary] = all[k]
		list.assign(before[k])
	_mark_formations()


func _write_or_undo(before: Dictionary) -> String:
	_mark_formations()
	var err := _write()
	if err != "":
		_restore(before)
		return err
	changed.emit()
	return ""


## A formation, a scheme or a package of the player's own that has the name
## of one that comes with the game says so when it is shown.
func _mark_formations() -> void:
	for k: String in ["formations", "def_formations", "schemes", "stunts"]:
		for e: Dictionary in _lists()[k]:
			if _named(built[k], e["name"]):
				e["shown"] = String(e["name"]) + YOURS
			else:
				e.erase("shown")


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
	var data := {"version": VERSION}
	var all := _lists()
	for k: String in LISTS:
		var rows: Array = []
		for e: Dictionary in all[k]:
			rows.append(_out(k, e))
		data[k] = rows
	data["set_aside"] = set_aside
	for k: Variant in kept:
		if not data.has(k):
			data[k] = kept[k]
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


## An entry as it is written: what was understood of it, with everything that
## was not put back where it came from.
static func _out(list_key: String, e: Dictionary) -> Variant:
	var out := _plain(list_key, e)
	var rest: Dictionary = e.get(REST, {})
	if list_key == "stunts":
		return StuntPackage.whole(out, rest)
	if list_key == "def_plays" and (e.has("stunt") or rest.has("stunt")):
		out["stunt"] = StuntPackage.whole(e.get("stunt", {}), rest.get("stunt", {}))
	_fill(out, rest)
	return out


## What this version understood of an entry, in the shape the file has it.
static func _plain(list_key: String, e: Dictionary) -> Dictionary:
	var out := {"name": e["name"]}
	match list_key:
		"formations", "def_formations":
			out["positions"] = _pack(e["positions"])
			for k: String in FORMATION_EXTRAS:
				if e.has(k):
					out[k] = e[k].duplicate(true)
		"plays":
			out["formation"] = e["formation"]
			out["in"] = e["in"]
			out["positions"] = _pack(e["positions"])
			for k: String in ["routes", "motion", "spec"]:
				if e.has(k):
					out[k] = (e[k] as Dictionary).duplicate(true)
		"schemes":
			out["blocks"] = (e["blocks"] as Dictionary).duplicate(true)
			out["toward"] = e["toward"]
		"def_plays":
			out["formation"] = e["formation"]
			out["in"] = e["in"]
			out["positions"] = _pack(e["positions"])
			var jobs := {}
			for role: String in FC.DEF_ROLES:
				if String(e["assigns"].get(role, "")) != "":
					jobs[role] = e["assigns"][role]
			out["assigns"] = jobs
			for k: String in DEF_EXTRAS:
				if e.has(k):
					out[k] = e[k].duplicate(true)
		"stunts":
			out["toward"] = e["toward"]
			out["men"] = (e["men"] as Dictionary).duplicate(true)
	return out


## Puts into `out` whatever `rest` has that it lacks, at any depth. What is
## already there is never replaced.
static func _fill(out: Dictionary, rest: Dictionary) -> void:
	for k: Variant in rest:
		var v: Variant = rest[k]
		if not out.has(k):
			out[k] = v.duplicate(true) if v is Dictionary or v is Array else v
		elif out[k] is Dictionary and v is Dictionary:
			_fill(out[k], v)


## What `raw` holds, at any depth, that `known` has no place for: null when
## there is nothing. A value `known` has in another form is not counted: the
## form that was understood is the one that is written.
static func _left_over(raw: Variant, known: Variant) -> Variant:
	if not raw is Dictionary or not known is Dictionary:
		return null
	var out := {}
	for k: Variant in raw:
		if not known.has(k):
			out[k] = raw[k]
		else:
			var sub: Variant = _left_over(raw[k], known[k])
			if sub != null:
				out[k] = sub
	return null if out.is_empty() else out


## True for a part of a file that says nothing.
static func _nothing(v: Variant) -> bool:
	return v == null or (v is String and v == "") or (v is Dictionary and v.is_empty()) or (v is Array and v.is_empty())


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


## Reads the saved file, without ever changing it. An entry that does not
## make sense is set aside and listed in `problems`, and the rest of the file
## still loads. Nothing here goes by the names the game has for its own
## plays and formations: what is in the file was there first.
func load_file() -> void:
	if not FileAccess.file_exists(path):
		load_text("")
		return
	var text := FileAccess.get_file_as_string(path)
	load_text(text if text != "" else " ")       # a file with nothing in it is a damaged one


## Reads a playbook from the text of its file. "" is one with nothing in it.
## An online opponent's comes this way, and is never saved.
func load_text(text: String) -> void:
	for list: Array in _lists().values():
		list.clear()
	set_aside.clear()
	kept.clear()
	problems.clear()
	_keep_old = false
	if text == "":
		return
	var json := JSON.new()
	var data: Variant = null
	if json.parse(text) == OK:
		data = json.data
	if not data is Dictionary or not (data as Dictionary).get("version") is float or int(data["version"]) not in READS:
		_skip("The saved playbook could not be read.")
		return
	var version := int(data["version"])
	_keep_old = version < VERSION
	for k: String in LISTS:
		if version < int(SINCE[k]):
			# Written before there was such a list: whatever is under that
			# name is not this version's to read, and is kept as it is.
			if data.has(k):
				for e: Variant in (data[k] if data[k] is Array else [data[k]]):
					_aside(k, e, "")
		elif k == "stunts" and not data.has(k):
			pass        # a list nobody has to have
		else:
			for e: Variant in _list(data, k):
				_load(k, e, version)
	var aside: Variant = data.get("set_aside")
	if aside is Dictionary:
		for k: String in LISTS:
			if aside.get(k) is Array:
				if not set_aside.get(k) is Array:
					set_aside[k] = []       # the file has the list, even with nothing in it
				for e: Variant in aside[k]:
					if version >= VERSION:
						_load(k, e, version)
					else:
						_aside(k, e, "")
		for k: Variant in aside:
			if not (k is String and k in LISTS):
				set_aside[k] = aside[k]
			elif not aside[k] is Array and aside[k] != null:
				# Not a list at all. It is kept as one more thing set aside
				# there, and never in place of what has just been put there.
				_skip("The saved playbook has no list of the %s that were set aside." % TITLES[k])
				_aside(k, aside[k], "")
	elif aside != null:
		_skip("The saved playbook has no list of what was set aside.")
	for k: Variant in data:
		if not (k is String and (k == "version" or k == "set_aside" or k in LISTS)):
			kept[k] = data[k]
	_mark_formations()


func _list(data: Dictionary, k: String) -> Array:
	var v: Variant = data.get(k)
	if v is Array:
		return v
	_skip("The saved playbook has no list of %s." % k)
	return []


func _load(list_key: String, e: Variant, version: int) -> void:
	match list_key:
		"formations": _load_formation(e)
		"plays": _load_play(e, version)
		"def_formations": _load_def_formation(e, version)
		"def_plays": _load_def_play(e, version)
		"schemes": _load_scheme(e)
		"stunts": _load_stunt(e)


func _load_formation(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String:
		_aside("formations", e, "A formation in the saved playbook could not be read.")
		return
	var entry := {"name": e["name"], "positions": _unpack(e.get("positions"))}
	var err := _loaded_name_error(entry["name"])
	if err == "":
		err = _first(Formations.validate(entry["positions"]))
	if err != "":
		_aside("formations", e, "Formation %s cannot be used: %s" % [entry["name"], err])
		return
	_admit("formations", entry, e, {})


func _load_play(e: Variant, version: int) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("formation") is String or not (e.get("routes") is Dictionary or e.get("spec") is Dictionary):
		_aside("plays", e, "A play in the saved playbook could not be read.")
		return
	var entry := {"name": e["name"], "formation": e["formation"], "in": _source(e, version, formations, "formations"), "positions": _unpack(e.get("positions"))}
	var err := _loaded_name_error(entry["name"])
	if e.get("spec") is Dictionary:
		entry["spec"] = _unpack_spec(e["spec"])
		if err == "":
			err = _first(RunPlays.check(entry["positions"], entry["spec"]))
	else:
		entry["routes"] = {}
		for role: String in Formations.ELIGIBLE:
			var id: Variant = e["routes"].get(role)
			entry["routes"][role] = RouteLibrary.current_id(id) if id is String else ""
		entry["motion"] = _unpack_motion(e.get("motion"))
		if err == "":
			err = _first(check_play(entry["positions"], entry["routes"], entry["motion"]))
	if err != "":
		_aside("plays", e, "Play %s cannot be used: %s" % [entry["name"], err])
		return
	_admit("plays", entry, e, {})


func _load_scheme(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("blocks") is Dictionary:
		_aside("schemes", e, "A blocking scheme in the saved playbook could not be read.")
		return
	var entry := {"name": e["name"], "blocks": _unpack_blocks(e["blocks"]), "toward": -1 if _whole(e.get("toward")) < 0 else 1}
	var err := _loaded_name_error(entry["name"])
	if err == "" and (entry["blocks"] as Dictionary).is_empty():
		err = "It has no blocks this version knows."
	if err != "":
		_aside("schemes", e, "Blocking scheme %s cannot be used: %s" % [entry["name"], err])
		return
	_admit("schemes", entry, e, {})


func _load_stunt(e: Variant) -> void:
	if not e is Dictionary or not e.get("name") is String:
		_aside("stunts", e, "A stunt in the saved playbook could not be read.")
		return
	var read := StuntPackage.clean(e)
	var entry: Dictionary = read["ok"]
	var err := _loaded_name_error(entry["name"])
	if err == "" and (entry["men"] as Dictionary).is_empty():
		err = "It has no jobs this version knows."
	if err != "":
		_aside("stunts", e, "Stunt %s cannot be used: %s" % [e["name"], err])
		return
	if not _nothing(read["rest"]):
		entry[REST] = read["rest"]
	_admit("stunts", entry, null, {})


func _load_def_formation(e: Variant, version: int) -> void:
	if not e is Dictionary or not e.get("name") is String:
		_aside("def_formations", e, "A defensive formation in the saved playbook could not be read.")
		return
	var entry := {"name": e["name"], "positions": _unpack(e.get("positions"))}
	var err := _loaded_name_error(entry["name"])
	if err == "":
		err = _first(DefFormations.validate(entry["positions"]))
	if err != "":
		_aside("def_formations", e, "Defensive formation %s cannot be used: %s" % [entry["name"], err])
		return
	_admit("def_formations", entry, e, _take_extras(FORMATION_EXTRAS, e, entry, version))


func _load_def_play(e: Variant, version: int) -> void:
	if not e is Dictionary or not e.get("name") is String or not e.get("formation") is String or not e.get("assigns") is Dictionary:
		_aside("def_plays", e, "A defensive play in the saved playbook could not be read.")
		return
	var entry := {"name": e["name"], "formation": e["formation"], "in": _source(e, version, def_formations, "def_formations"), "positions": _unpack(e.get("positions")), "assigns": {}}
	var err := _loaded_name_error(entry["name"])
	if err == "":
		err = _first(DefFormations.validate(entry["positions"]))
	if err != "":
		_aside("def_plays", e, "Defensive play %s cannot be used: %s" % [entry["name"], err])
		return
	# A job this version does not know does not cost them the play: it is
	# kept as it was written, and he is given a plain one until they pick.
	var unknown: Array[String] = []
	for role: String in FC.DEF_ROLES:
		var id: Variant = e["assigns"].get(role)
		entry["assigns"][role] = id if id is String else ""
		if not DefAssign.is_valid(entry["assigns"][role]):
			unknown.append(role)
	if not unknown.is_empty():
		entry["unknown"] = unknown
		var jobs := playable_jobs(entry)
		for role: String in unknown:
			problems.append("%s in defensive play %s has %s. He plays %s until another is picked." % [
				role, entry["name"], "no job" if entry["assigns"][role] == "" else "a job this version does not know (%s)" % entry["assigns"][role],
				DefAssign.label(jobs[role]).to_lower()])
	_admit("def_plays", entry, e, _take_extras(DEF_EXTRAS, e, entry, version))


## The optional parts of a defensive call or formation, read out of the file's
## entry into `entry`. Returns key -> what was in that part and was not
## understood. A file from before these parts existed has none of them to read.
static func _take_extras(keys: Array, raw: Dictionary, entry: Dictionary, version: int) -> Dictionary:
	var rests := {}
	if version < VERSION:
		return rests
	for k: String in keys:
		if not raw.has(k):
			continue
		var part := _unpack_extra(k, raw[k])
		if not _nothing(part["ok"]):
			entry[k] = part["ok"]
		rests[k] = part["rest"]
	return rests


## Puts a loaded entry in its list. `raw` is the entry as the file has it, and
## everything in it that `entry` has no place for is kept with the entry;
## `rests` is what has already been sorted out, part by part. Two of one name
## cannot both keep it: the second is given a number.
func _admit(list_key: String, entry: Dictionary, raw: Variant, rests: Dictionary) -> void:
	var list: Array[Dictionary] = _lists()[list_key]
	var rest: Dictionary = entry.get(REST, {})
	var more: Variant = _left_over(raw, _plain(list_key, entry))
	if more is Dictionary:
		rest.merge(more)
	for k: String in rests:
		rest.erase(k)
		if rests[k] != null:
			rest[k] = rests[k]
	if not rest.is_empty():
		entry[REST] = rest
	list.append(entry)
	var was: String = entry["name"]
	var now := _free_copy(list, list.size() - 1, was)
	if now != was:
		entry["name"] = now
		_keep_old = true
		var place := " in %s" % entry["formation"] if entry.has("formation") else ""
		problems.append("The saved playbook has two %s called %s%s. The second is now %s." % [TITLES[list_key], was, place, now])


## The name the entry at `at` can have: `name`, unless another entry in the
## list is known by the same thing, and then "name (2)", "name (3)", ...
static func _free_copy(list: Array[Dictionary], at: int, name: String) -> String:
	var by_key: bool = list[at].has("formation")
	var probe := list[at].duplicate()
	var out := name
	var n := 1
	while true:
		probe["name"] = out
		var clash := false
		for i in list.size():
			if i != at and ((key_of(list[i]) == key_of(probe)) if by_key else (String(list[i]["name"]).to_lower() == out.to_lower())):
				clash = true
		if not clash:
			return out
		n += 1
		out = "%s (%d)" % [name, n]
	return out


## Whose formation a loaded play's label means. A file of this version says;
## an older one is worked out from the formations loaded with it.
func _source(e: Dictionary, version: int, own: Array[Dictionary], formations_key: String) -> String:
	var said: Variant = e.get("in")
	if version >= VERSION and said is String and said in SRCS:
		return said
	var names: Array = built[formations_key]
	if version < VERSION and formations_key == "formations":
		names = names.filter(func(n: String) -> bool: return n not in Formations.LATER)
	return source_of(e["formation"], own, names)


## Why something already in a file cannot keep its name, or "". Only what
## would stop it being told apart or shown: never that the game has the name.
static func _loaded_name_error(name: String) -> String:
	if name.strip_edges() == "":
		return "It has no name."
	if name.length() > MAX_NAME:
		return "Its name is longer than %d characters." % MAX_NAME
	return ""


## Keeps an entry that cannot be used, exactly as the file has it, to be
## written back with everything else.
func _aside(list_key: String, raw: Variant, why: String) -> void:
	if not set_aside.get(list_key) is Array:
		set_aside[list_key] = []
	(set_aside[list_key] as Array).append(raw)
	if why != "":
		problems.append(why + KEPT)


## For a file, or a whole list in it, that cannot be read at all: the file is
## kept as a .bak when the playbook is next saved.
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


# ------------------------------------------------------------------ the optional parts of a call

## One optional part of a defensive call or formation, sorted into what this
## version understands and what it does not: {"ok", "rest"}. `ok` is ready to
## use and holds the defenders in the order they are always listed; `rest` is
## everything else in it exactly as it was written, or null. A man `ok` says
## nothing about is played as if nobody had chosen for him.
static func _unpack_extra(k: String, v: Variant) -> Dictionary:
	match k:
		"box": return _unpack_box(v)
		"tech": return _unpack_by_role(v, is_tech)
		"gaps": return _unpack_by_role(v, _is_gap, true)
		"place": return _unpack_by_role(v, func(x: Variant) -> bool: return x is String and x in [DefPlayData.PLACE_SPOT, DefPlayData.PLACE_MAN])
		"fits": return _unpack_fits(v)
		"stunt": return _unpack_stunt(v)
	return {"ok": {}, "rest": v}


## Who plays up at the line. It is understood whole or not at all: a box
## with a name in it that is no defender's is nobody's box.
static func _unpack_box(v: Variant) -> Dictionary:
	if not v is Array:
		return {"ok": [], "rest": v}
	var named := {}
	for role: Variant in v:
		if not role is String or role not in FC.DEF_ROLES or named.has(role):
			return {"ok": [], "rest": v}
		named[role] = true
	var ok: Array = []
	for role: String in FC.DEF_ROLES:
		if named.has(role):
			ok.append(role)
	return {"ok": ok, "rest": null}


## role -> one value, kept for the defenders whose value passes `good`.
static func _unpack_by_role(v: Variant, good: Callable, whole_number: bool = false) -> Dictionary:
	if not v is Dictionary:
		return {"ok": {}, "rest": v}
	var ok := {}
	for role: String in FC.DEF_ROLES:
		if v.has(role) and good.call(v[role]):
			ok[role] = int(v[role]) if whole_number else v[role]
	return {"ok": ok, "rest": _left_over(v, ok)}


## role -> {"kind", "gap", "take"}. A fit of a kind this version does not know
## is not understood at all; anything else odd about one is left out of it.
static func _unpack_fits(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {"ok": {}, "rest": v}
	var ok := {}
	for role: String in FC.DEF_ROLES:
		var f: Variant = v.get(role)
		if not f is Dictionary or not f.get("kind") is String or f["kind"] not in FIT_KINDS:
			continue
		var fit := {"kind": f["kind"]}
		if f.has("gap") and _is_side(f["gap"]):
			fit["gap"] = int(f["gap"])
		if f.get("take") is String and f["take"] in FIT_TAKES:
			fit["take"] = f["take"]
		ok[role] = fit
	return {"ok": ok, "rest": _left_over(v, ok)}


static func _unpack_stunt(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {"ok": {}, "rest": v}
	if (v as Dictionary).is_empty():
		return {"ok": {}, "rest": null}
	var read := StuntPackage.clean(v)
	return {"ok": read["ok"], "rest": null if _nothing(read["rest"]) else read["rest"]}


## True for a technique a man can be lined up in: "3", "L2i", "R30". RushFront
## says which there are, since it is what lines him up in one.
static func is_tech(v: Variant) -> bool:
	return RushFront.is_technique(v)


## A gap a man can be given: the same ones a stunt can send him to.
static func _is_gap(v: Variant) -> bool:
	return StuntPackage.is_gap(v)


## A gap, or for a fit that has none, only the side of the ball: a whole number.
static func _is_side(v: Variant) -> bool:
	return (v is int or (v is float and is_finite(v) and float(v) == floorf(v))) and absi(int(v)) <= RushFront.GAP_X.size()
