extends SceneTree
## Says what the game makes of a saved playbook, without changing it.
##
##   godot --headless -s tools/check_playbook.gd -- --file=PATH
##
## The file is only ever read. A copy is made in the cache folder, the game's
## own loader is run on the copy, and the copy is thrown away. It prints the
## file's version, how many of each thing it holds and how many of them
## loaded, every formation, play and scheme by name, and everything the loader
## had to say.
##
## What loaded is then held against the file, part by part: a play that came
## back without one of its routes, a scheme short of a block, a number that is
## not the number in the file, a list this build does not read. Each is
## listed. Exits non-zero if anything in the file did not load, whole or in
## part.
##
## The game keeps what it cannot use (an entry it set aside, a part of an
## entry it did not understand) and writes it back as it was. That is still
## listed here, since the game plays without it, and the line says it is kept.

const LISTS := ["formations", "plays", "schemes", "def_formations", "def_plays", "stunts"]
const ASIDE := "set_aside"       # where a file keeps the entries the game could not use
const NUMBER_SLACK := 0.0001     # a number loaded this close to the one in the file is that number
const WITHOUT := "LOADED WITHOUT"
const CHANGED := "LOADED CHANGED"
const STAYS := "   (it stays in the file as it is)"
const TITLES := {
	"formations": "offensive formations", "plays": "offensive plays", "schemes": "blocking schemes",
	"def_formations": "defensive formations", "def_plays": "defensive plays", "stunts": "stunts and blitzes",
}


func _initialize() -> void:
	var source := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			source = a.trim_prefix("--file=")
	if source == "":
		print("Say which playbook: -- --file=PATH")
		quit(2)
		return
	if not FileAccess.file_exists(source):
		print("There is no file at %s" % source)
		quit(2)
		return
	var text := FileAccess.get_file_as_string(source)
	var copy := OS.get_cache_dir().path_join("open_football_check_%d.json" % OS.get_process_id())
	var out := FileAccess.open(copy, FileAccess.WRITE)
	if out == null:
		print("Could not make a copy to work on in %s" % OS.get_cache_dir())
		quit(2)
		return
	out.store_string(text)
	out.close()

	var book := CustomPlaybook.new(copy)
	book.load_file()
	DirAccess.remove_absolute(copy)

	var json := JSON.new()
	var raw: Variant = json.data if json.parse(text) == OK else null
	var in_file := {}
	var version := "unreadable"
	if raw is Dictionary:
		var v: Variant = raw.get("version", "missing")
		version = str(int(v)) if v is float and v == floorf(v) else str(v)
		for key: String in LISTS:
			in_file[key] = in_list(raw, key)

	print("%s" % source)
	print("  version %s (this build writes version %d), %d bytes" % [version, CustomPlaybook.VERSION, text.length()])
	var loaded := lists_of(book)
	var wrong := 0
	for key: String in LISTS:
		var entries: Array = loaded[key]
		var had: Array = in_file.get(key, [])
		print("")
		print("  %s: %d in the file, %d loaded" % [TITLES[key], had.size(), entries.size()])
		for e: Dictionary in entries:
			print("    %s" % _line(key, e))
		for line: String in list_findings(had, entries, book.set_aside.get(key, [])):
			wrong += 1
			print("    %s" % line)
	if raw is Dictionary:
		for line: String in unread(raw, book):
			wrong += 1
			print("")
			print("  %s" % line)

	print("")
	if book.problems.is_empty():
		print("  the loader reported no problems")
	else:
		print("  the loader reported %d problem%s:" % [book.problems.size(), "" if book.problems.size() == 1 else "s"])
		for line: String in book.problems:
			print("    %s" % line)
	var skipped := wrong > 0 or not book.problems.is_empty()
	print("RESULT: %s" % ("SKIPPED SOMETHING" if skipped else "EVERYTHING LOADED"))
	quit(1 if skipped else 0)


## One entry as it is listed: its name, where it belongs and what it is.
static func _line(key: String, e: Dictionary) -> String:
	match key:
		"plays":
			var what := "pass"
			if e.has("spec"):
				var opt: String = e["spec"].get("option", {}).get("kind", "")
				what = "run" if opt == "" else "option (%s)" % opt
			var motion: Dictionary = e["spec"].get("motion", {}) if e.has("spec") else e.get("motion", {})
			if not motion.is_empty():
				what += ", motion"
			return "%s   [%s]   %s" % [e["name"], _where(e), what]
		"def_plays":
			var more := ""
			for part: String in CustomPlaybook.DEF_EXTRAS:
				if e.has(part):
					more += ", %s" % part
			return "%s   [%s]   %s%s" % [e["name"], _where(e), _jobs(e["assigns"]), more]
		"schemes":
			return "%s   (%d blocks, drawn going %s)" % [e["name"], e["blocks"].size(), "left" if int(e["toward"]) < 0 else "right"]
		"stunts":
			return "%s   (%d %s, drawn going %s)" % [e.get("shown", e["name"]), e["men"].size(), "man" if e["men"].size() == 1 else "men", ["left", "either way", "right"][clampi(int(e["toward"]), -1, 1) + 1]]
		"def_formations":
			if e.has("box"):
				return "%s   (%d in the box)" % [e.get("shown", e["name"]), e["box"].size()]
	return String(e.get("shown", e["name"]))


## The formation a saved play is in, and whose formation that is when it is
## not simply one of the game's.
static func _where(e: Dictionary) -> String:
	match String(e.get("in", "")):
		CustomPlaybook.SRC_OWN: return "%s, their own" % e["formation"]
		CustomPlaybook.SRC_LOST: return "%s, which is gone" % e["formation"]
	return e["formation"]


## "4 rush, 3 man, 4 zone" for a saved call's jobs.
static func _jobs(assigns: Dictionary) -> String:
	var rush := 0
	var man := 0
	var zone := 0
	var odd := 0
	for role: String in assigns:
		var id: String = assigns[role]
		if id == DefAssign.RUSH:
			rush += 1
		elif DefAssign.man_target(id) != "":
			man += 1
		elif DefAssign.is_valid(id):
			zone += 1
		else:
			odd += 1
	return "%d rush, %d man, %d zone%s" % [rush, man, zone, "" if odd == 0 else ", %d with no job this build knows" % odd]


## The lists of a loaded playbook, under the names the file gives them.
static func lists_of(book: CustomPlaybook) -> Dictionary:
	return {
		"formations": book.formations, "plays": book.plays, "schemes": book.schemes,
		"def_formations": book.def_formations, "def_plays": book.def_plays, "stunts": book.stunts,
	}


## The version a file says it is, or 0.
static func version_of(raw: Dictionary) -> int:
	var v: Variant = raw.get("version")
	return int(v) if v is float or v is int else 0


## True when a file of this version has such a list for the game to read.
static func is_read(key: String, version: int) -> bool:
	return key in LISTS and version >= int(CustomPlaybook.SINCE[key])


## Everything a file holds for one list: what is in the list itself, and what
## the game set aside from it the last time the file was saved. A list the
## file's version never had holds nothing the game reads.
static func in_list(raw: Dictionary, key: String) -> Array:
	var out: Array = []
	if not is_read(key, version_of(raw)):
		return out
	if raw.get(key) is Array:
		out.append_array(raw[key])
	var aside: Variant = raw.get(ASIDE)
	if version_of(raw) >= CustomPlaybook.VERSION and aside is Dictionary and aside.get(key) is Array:
		out.append_array(aside[key])
	return out


## Everything a playbook file holds that did not come through the loader as it
## was written, one line each. `raw` is the file as parsed. Empty when all of
## it loaded.
static func findings(raw: Dictionary, book: CustomPlaybook) -> Array[String]:
	var out: Array[String] = []
	var loaded := lists_of(book)
	for key: String in LISTS:
		out.append_array(list_findings(in_list(raw, key), loaded[key], book.set_aside.get(key, [])))
	out.append_array(unread(raw, book))
	return out


## One list of the file against what loaded from it. An entry in the file
## goes with the first loaded one of the same name (and formation, when it
## has one) that nothing else has claimed. One with no partner did not load;
## one with a partner is checked part by part. An entry with no name of its
## own is listed by its place in the list. `aside` is what the game has set
## aside from this list: an entry that did not load and is in there is kept.
static func list_findings(had: Array, entries: Array, aside: Array = []) -> Array[String]:
	var out: Array[String] = []
	var claimed := {}
	for i in had.size():
		var e: Variant = had[i]
		var name := ""
		var formation: Variant = null
		if e is Dictionary:
			if e.get("name") is String:
				name = e["name"]
			formation = e.get("formation")
		var label := "entry %d (no name)" % (i + 1) if name == "" else name
		if formation is String:
			label += "   [%s]" % formation
		var at := -1
		for j in entries.size():
			var got: Dictionary = entries[j]
			if name == "" or claimed.has(j) or got.get("name") != name:
				continue
			if formation is String and got.has("formation") and got["formation"] != formation:
				continue
			at = j
			break
		if at < 0:
			out.append("NOT LOADED: %s%s" % [label, STAYS if e in aside else ""])
			continue
		claimed[at] = true
		for found: Array in _held_against(e, entries[at], []):
			var kept := _is_kept(entries[at], found[2])
			out.append("%s: %s   %s%s" % [found[0], label, found[1], STAYS if kept else ""])
	return out


## True when the part of an entry at `path` is among what the game kept of it
## without understanding it.
static func _is_kept(entry: Dictionary, path: Array) -> bool:
	var at: Variant = entry.get(CustomPlaybook.REST)
	for step: Variant in path:
		if not at is Dictionary or not at.has(step):
			return false
		at = at[step]
	return true


## Anything at the top of the file that is not one of the lists this build
## reads from a file of that version, and so is not in the playbook it loaded.
static func unread(raw: Dictionary, book: CustomPlaybook = null) -> Array[String]:
	var out: Array[String] = []
	var version := version_of(raw)
	for key: Variant in raw:
		if key is String and (key == "version" or is_read(key, version)):
			continue
		if _nothing(raw[key]):
			continue
		var size := ""
		if raw[key] is Array or raw[key] is Dictionary:
			size = " (%d in it)" % raw[key].size()
		if key is String and key == ASIDE and version >= CustomPlaybook.VERSION:
			# What was set aside from the lists has been counted with them.
			for part: Variant in raw[key]:
				if not (part is String and part in LISTS and raw[key][part] is Array) and not _nothing(raw[key][part]):
					out.append("NOT READ: \"%s.%s\" is not something this build loads%s" % [key, part, STAYS if book != null and book.set_aside.has(part) else ""])
			continue
		var stays: bool = book != null and (book.kept.has(key) or (key is String and key in LISTS and book.set_aside.has(key)))
		out.append("NOT READ: \"%s\"%s is not something this build loads%s%s" % [
			key, size, " from a version %d file" % version if key is String and key in LISTS else "", STAYS if stays else ""])
	return out


## One part of an entry as the file has it, `was`, against the same part as it
## loaded, `now`. `path` is where in the entry this is. Returns, for each thing
## the file has that the loaded entry lacks or has differently: what went wrong
## (WITHOUT or CHANGED), where in words, and where as a path. What the loader
## adds of its own is no concern, and neither is anything the file left empty.
static func _held_against(was: Variant, now: Variant, path: Array) -> Array[Array]:
	var out: Array[Array] = []
	if _nothing(was):
		return out
	var where := ".".join(PackedStringArray(path))
	if was is Dictionary:
		if not now is Dictionary:
			out.append([WITHOUT, where, path])
			return out
		for key: Variant in was:
			if _nothing(was[key]):
				continue
			if not now.has(key):
				out.append([WITHOUT, ".".join(PackedStringArray(path + [str(key)])), path + [key]])
			else:
				out.append_array(_held_against(was[key], now[key], path + [str(key)]))
		return out
	if was is Array:
		# A spot is saved as [x, y] and loaded as a point on the field.
		var items: Array = [now.x, now.y] if now is Vector2 else (now if now is Array else [])
		if items.size() != was.size():
			out.append([CHANGED, "%s (%s in the file, %s loaded)" % [where, JSON.stringify(was), str(now)], path])
			return out
		for i in was.size():
			out.append_array(_held_against(was[i], items[i], path + [str(i)]))
		return out
	if not _same(was, now, path.has("routes")):
		out.append([CHANGED, "%s (%s in the file, %s loaded)" % [where, JSON.stringify(was), str(now)], path])
	return out


## True for a part of a file that says nothing: there is nothing in it to lose.
static func _nothing(v: Variant) -> bool:
	return v == null or (v is String and v == "") or (v is Dictionary and v.is_empty()) or (v is Array and v.is_empty())


## True when a loaded value is the one the file has. A number is the same
## when it is within a hair of it, since a spot on the field cannot hold
## every number a file can; and a route saved under a name it has since lost
## is the same route.
static func _same(was: Variant, now: Variant, is_route: bool) -> bool:
	if (was is float or was is int) and (now is float or now is int):
		return absf(float(was) - float(now)) < NUMBER_SLACK
	if was is String and now is String:
		return was == now or (is_route and RouteLibrary.current_id(was) == now)
	if was is bool and now is bool:
		return was == now
	return false
