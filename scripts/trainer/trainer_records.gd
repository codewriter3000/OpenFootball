class_name TrainerRecords
extends RefCounted
## Personal bests in the skills trainer, one for each drill, side and level.
## They are kept in a file of their own, away from the franchise saves.

const PATH := "user://trainer.json"
const VERSION := 1
## Drills that have changed their name, and what their bests are kept under now.
const RENAMED := {"dog_fight": "pass_protection"}

var path := PATH
var problem := ""                # why the file could not be read or written, or ""
var _best := {}                  # Drill.key() -> {"points", "wins", "reps"}


func _init(p_path: String = PATH) -> void:
	path = p_path


## Reads the file. One that is missing or damaged is no bests at all; damaged
## ones are put aside, so that the next save does not write over them.
func load_file() -> void:
	_best = {}
	problem = ""
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	var ok := json.parse(FileAccess.get_file_as_string(path)) == OK
	var data: Variant = json.data if ok else null
	if not data is Dictionary or not (data as Dictionary).get("best") is Dictionary:
		problem = "The trainer's personal bests could not be read. The file has been kept as %s.damaged" % path
		DirAccess.rename_absolute(path, path + ".damaged")
		return
	var from: Dictionary = data["best"]
	for k: Variant in from:
		var b: Variant = from[k]
		if b is Dictionary and _number(b.get("points")) and _number(b.get("wins")) and _number(b.get("reps")):
			var known := current_key(str(k))
			if int(best(known).get("points", -1)) >= int(b["points"]):
				continue         # there is one under the new name as well, and it is better
			_best[known] = {"points": int(b["points"]), "wins": int(b["wins"]), "reps": int(b["reps"])}


## The key a best is kept under today, given the one it was saved with.
static func current_key(key: String) -> String:
	var id := key.get_slice("/", 0)
	return String(RENAMED.get(id, id)) + key.substr(id.length())


static func _number(v: Variant) -> bool:
	return v is float or v is int


## The best set, or {} when none has been finished.
func best(key: String) -> Dictionary:
	return _best.get(key, {})


## Hands in a finished set. True if it is a new best, which is then saved. A
## first set is one if it scored anything.
func hand_in(key: String, points: int, wins: int, reps: int) -> bool:
	if points <= int(best(key).get("points", 0)):
		return false
	_best[key] = {"points": points, "wins": wins, "reps": reps}
	_save()
	return true


func _save() -> void:
	problem = ""
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		problem = "The personal best could not be saved to %s" % path
		return
	f.store_string(JSON.stringify({"version": VERSION, "best": _best}, "\t", true))
	f.close()
	if DirAccess.rename_absolute(path + ".new", path) != OK:
		problem = "The personal best could not be saved to %s" % path
