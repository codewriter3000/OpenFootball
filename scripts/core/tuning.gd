class_name Tuning
extends RefCounted
## Custom sliders: the numbers in TuningCatalog, what they are now, and the
## YAML files they are kept in.
##
## Every slider is a `static var` in the file its game code is in, so changing
## one here changes it for the next thing that reads it. A set of sliders is one
## file in `dir`, named after the set. The standard values are taken from the
## scripts before anything is changed, and no slider set is ever written there.
##
## Online both sides have to play by the same numbers, so suspend() goes back to
## the standard ones for as long as such a game lasts.

const DIR := "user://sliders"
const PATH := "user://sliders.cfg"
const LONGEST_NAME := 40
## Words in a number's name that are written in capitals.
const CAPITALS := ["ai", "bcr", "db", "fg", "lb", "pat", "rpo", "td"]


## One number that can be changed.
class Dial extends RefCounted:
	var id: String              # "ai/defender/DRIVE/bull_rush"
	var file: String            # "ai/defender"
	var name: String            # "DRIVE"
	var words: Array            # ["bull_rush"], empty for a number on its own
	var keys: Array             # what leads to it inside the table
	var says: String
	var low: float
	var high: float
	var step: float
	var whole: bool             # a count: no parts of one
	var standard: float

	## Its name as a person would write it: "Drive: bull rush".
	func title() -> String:
		if words.is_empty():
			return Tuning.spoken(name)
		return "%s: %s" % [Tuning.spoken(name), ", ".join(words.map(
				func(w: String) -> String: return Tuning.spoken(w).to_lower()))]

	func show(v: float) -> String:
		return Tuning.number(v, whole)

	## The nearest value it can have.
	func fit(v: float) -> float:
		v = clampf(v, low, high)
		return roundf(v) if whole else snappedf(v, 0.000001)


static var dir := DIR
static var path := ""            # remembers which set is in use; "" = never read or written
static var in_use := ""        # the set in use, "" for the standard sliders
static var suspended := false
static var notes: Array[String] = []   # what in the file could not be used when it was last read

static var _all: Array[Dial] = []
static var _by_id := {}
static var _scripts := {}        # file -> its script, held so that its numbers stay
static var _values := {}         # id -> value, only for those that are not standard
static var _saved := {}          # the same, as the file has them
static var _stamp := ""          # what the file looked like when it was last read


static func all() -> Array[Dial]:
	if not _all.is_empty():
		return _all
	for file: String in TuningCatalog.FILES:
		var script: GDScript = load("res://scripts/%s.gd" % file)
		_scripts[file] = script
		for row: Array in TuningCatalog.FILES[file]:
			var s := Dial.new()
			s.file = file
			s.name = row[TuningCatalog.NAME]
			s.says = row[TuningCatalog.SAYS]
			s.low = row[TuningCatalog.LOW]
			s.high = row[TuningCatalog.HIGH]
			s.step = row[TuningCatalog.STEP]
			if row.size() > TuningCatalog.WORDS:
				s.words = row[TuningCatalog.WORDS]
				s.keys = row[TuningCatalog.KEYS]
			s.id = "/".join([file, s.name] + s.words)
			var now: Variant = _read(s)
			s.whole = now is int
			s.standard = float(now)
			_all.append(s)
			_by_id[s.id.to_lower()] = s
	return _all


static func files() -> Array:
	return TuningCatalog.FILES.keys()


static func in_file(file: String) -> Array[Dial]:
	return all().filter(func(s: Dial) -> bool: return s.file == file)


static func find(id: String) -> Dial:
	all()
	return _by_id.get(id.to_lower())


# --- changing them ------------------------------------------------------------

static func value(s: Dial) -> float:
	return _values.get(s.id, s.standard)


static func is_standard(s: Dial) -> bool:
	return not _values.has(s.id)


static func put(s: Dial, v: float) -> void:
	v = s.fit(v)
	if is_equal_approx(v, s.standard):
		_values.erase(s.id)
		v = s.standard
	else:
		_values[s.id] = v
	if not suspended:
		_write(s, v)


static func reset(s: Dial) -> void:
	put(s, s.standard)


static func reset_all() -> void:
	_take({})


## How many are not standard, in one file or in all of them.
static func count_changed(file: String = "") -> int:
	if file == "":
		return _values.size()
	var n := 0
	for id: String in _values:
		if _by_id[id.to_lower()].file == file:
			n += 1
	return n


## Whether there is anything the file does not have yet.
static func unsaved() -> bool:
	return _values != _saved


## Back to what the file has.
static func revert() -> void:
	_take(_saved)


## The standard numbers until resume(), whatever the sliders say.
static func suspend() -> void:
	if suspended:
		return
	suspended = true
	for id: String in _values:
		var s := find(id)
		_write(s, s.standard)


static func resume() -> void:
	if not suspended:
		return
	suspended = false
	for id: String in _values:
		_write(find(id), _values[id])


static func _take(values: Dictionary) -> void:
	for s in all():
		if values.has(s.id):
			put(s, values[s.id])
		elif _values.has(s.id):
			reset(s)


static func _read(s: Dial) -> Variant:
	var at: Variant = _scripts[s.file].get(s.name)
	for k: Variant in s.keys:
		at = at[k]
	return at


static func _write(s: Dial, v: float) -> void:
	var what: Variant = int(v) if s.whole else v
	if s.keys.is_empty():
		_scripts[s.file].set(s.name, what)
		return
	var at: Variant = _scripts[s.file].get(s.name)
	for i in s.keys.size() - 1:
		at = at[s.keys[i]]
	at[s.keys[-1]] = what


# --- the sets on disk ---------------------------------------------------------

## The names of the sets there are, in order.
static func sets() -> Array[String]:
	var out: Array[String] = []
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			var called := f.get_basename()
			if f.get_extension().to_lower() in ["yaml", "yml"] and not out.has(called):
				out.append(called)
	out.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return out


## The file a set is in, or would be in.
static func file_of(called: String) -> String:
	for ext: String in ["yaml", "yml", "YAML", "YML"]:
		var at := dir.path_join("%s.%s" % [called, ext])
		if FileAccess.file_exists(at):
			return at
	return dir.path_join(called + ".yaml")


## A name a file can have, out of what somebody typed.
static func clean_name(typed: String) -> String:
	return typed.validate_filename().replace("_", " " if not "_" in typed else "_") \
			.strip_edges().lstrip(".").left(LONGEST_NAME).strip_edges()


## Writes the sliders as they are now to the set of that name and goes on using
## it. Returns what went wrong, or "".
static func save(called: String) -> String:
	called = clean_name(called)
	if called == "":
		return "A set of sliders needs a name."
	DirAccess.make_dir_recursive_absolute(dir)
	var at := file_of(called)
	var f := FileAccess.open(at, FileAccess.WRITE)
	if f == null:
		return "Could not write %s: %s." % [at, error_string(FileAccess.get_open_error())]
	f.store_string(to_yaml(_values))
	var wrong := f.get_error()
	f.close()
	if wrong != OK:
		return "Could not write %s: %s." % [at, error_string(wrong)]
	in_use = called
	_saved = _values.duplicate()
	_stamp = FileAccess.get_md5(at)
	_remember()
	return ""


## Takes up a set, or the standard sliders for "". Returns what in the file
## could not be used, a line for each; everything else in it counts.
static func use(called: String) -> Array[String]:
	notes = []
	var values := {}
	var stamp := ""
	if called != "":
		var at := file_of(called)
		var text := FileAccess.get_file_as_string(at)
		if FileAccess.get_open_error() != OK:
			notes.append("%s could not be read, so the standard sliders are used." % at.get_file())
			called = ""
		else:
			var got := from_yaml(text)
			values = got["values"]
			notes.assign(got["notes"])
			stamp = FileAccess.get_md5(at)
	in_use = called
	_stamp = stamp
	_take(values)
	_saved = _values.duplicate()
	_remember()
	return notes


## Whether somebody has edited the file of the set in use since it was read.
static func changed_outside() -> bool:
	if in_use == "":
		return false
	var at := file_of(in_use)
	return FileAccess.file_exists(at) and FileAccess.get_md5(at) != _stamp


## Reads the set in use again if its file has been edited, unless that would
## lose changes made here. Returns whether it did.
static func refresh() -> bool:
	if not changed_outside() or unsaved():
		return false
	use(in_use)
	for note in notes:
		push_warning("%s: %s" % [file_of(in_use), note])
	return true


## The set that was in use the last time the game ran.
static func load_saved() -> void:
	if path == "":
		return
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	var called := str(c.get_value("sliders", "set", ""))
	if called != "":
		use(called)


static func _remember() -> void:
	if path == "":
		return
	var c := ConfigFile.new()
	c.set_value("sliders", "set", in_use)
	c.save(path)


# --- YAML ---------------------------------------------------------------------

## Every slider with its value, or the word default for one left alone, so that
## the whole list is there to edit.
static func to_yaml(values: Dictionary) -> String:
	var out := PackedStringArray([
		"# OpenFootball custom sliders.",
		"# Write a number in place of the word default to change a slider, and default",
		"# to put it back. A slider that is not here is at its default too. The game",
		"# reads this file again whenever a game or a drill starts. Saving in the game",
		"# writes the whole file again, without any comments you have added.",
		"",
		"sliders:",
	])
	var file := ""
	var above: Array = []
	for s in all():
		if s.file != file:
			if file != "":
				out.append("")
			file = s.file
			above = []
			out.append("  %s:" % file)
		var steps: Array = [s.name] + s.words
		for i in steps.size() - 1:
			if above.size() <= i or above.slice(0, i + 1) != steps.slice(0, i + 1):
				out.append("%s%s:" % ["  ".repeat(i + 2), steps[i]])
		above = steps
		var line := "%s%s: %s" % ["  ".repeat(steps.size() + 1), steps[-1],
				s.show(values[s.id]) if values.has(s.id) else "default"]
		out.append("%s  # %s, from %s to %s: %s" % [line.rpad(32), s.show(s.standard), s.show(s.low), s.show(s.high), s.says])
	return "\n".join(out) + "\n"


## Reads what to_yaml writes and what a person is likely to make of it: any
## depth of indenting, comments, quotes and {one: 1, line: 2} tables. Gives
## "values" by slider id, and "notes" on what it could not use.
static func from_yaml(text: String) -> Dictionary:
	var values := {}
	var bad: Array[String] = []
	var open: Array = []         # [how far in, key] of each table the line is inside
	var n := 0
	for raw in text.trim_prefix("\ufeff").replace("\r", "").split("\n"):
		n += 1
		var line := _uncommented(raw).strip_edges(false, true)
		var body := line.strip_edges()
		if body == "" or body == "---" or body == "..." or body.begins_with("%"):
			continue
		var indent := line.substr(0, line.length() - line.lstrip(" \t").length())
		if "\t" in indent:
			bad.append("Line %d: indent with spaces, not tabs." % n)
			indent = indent.replace("\t", "  ")
		while not open.is_empty() and open[-1][0] >= indent.length():
			open.pop_back()
		var above: Array = open.map(func(o: Array) -> String: return o[1])
		var pair := _pair(body)
		if pair.is_empty():
			bad.append("Line %d: expected a name, a colon and a number." % n)
			continue
		if pair[1] == "":
			open.append([indent.length(), pair[0]])
		else:
			_entry(above + [pair[0]], pair[1], n, values, bad)
	return {"values": values, "notes": bad}


## One key and what it is set to, a table on one line included.
static func _entry(at: Array, what: String, n: int, values: Dictionary, bad: Array[String]) -> void:
	if what.begins_with("{"):
		if not what.ends_with("}"):
			bad.append("Line %d: the { has no } on the same line." % n)
			return
		for part in _split(what.substr(1, what.length() - 2)):
			var pair := _pair(part.strip_edges())
			if pair.is_empty() or pair[1] == "":
				bad.append("Line %d: expected a name, a colon and a number between the braces." % n)
			else:
				_entry(at + [pair[0]], pair[1], n, values, bad)
		return
	if at.size() == 1 and at[0].to_lower() in ["name", "version"]:
		return
	var id := "/".join(at.slice(1) if at[0].to_lower() == "sliders" else at)
	var s := find(id)
	if s == null:
		bad.append("Line %d: there is no slider called %s." % [n, id])
		return
	what = _unquoted(what)
	if what.to_lower() in ["default", "~", "null"]:
		values.erase(s.id)
		return
	if not what.is_valid_float() or not is_finite(what.to_float()):
		bad.append("Line %d: %s is not a number, so %s stays at its default." % [n, what, s.name])
		return
	var v := what.to_float()
	var fits: float = s.fit(v)
	if not is_equal_approx(v, fits):
		bad.append("Line %d: %s goes from %s to %s%s, so %s became %s." % [n, "/".join([s.name] + s.words),
				s.show(s.low), s.show(s.high), " in whole numbers" if s.whole else "", what, s.show(fits)])
	if is_equal_approx(fits, s.standard):
		values.erase(s.id)
	else:
		values[s.id] = fits


## "key: value" as [key, value], with "" for a key that opens a table.
static func _pair(body: String) -> Array:
	var from := 0
	if body.begins_with("\"") or body.begins_with("'"):
		from = body.find(body[0], 1)
		if from < 0:
			return []
	var colon := body.find(":", from)
	while colon >= 0 and colon + 1 < body.length() and not body[colon + 1] in " \t{":
		colon = body.find(":", colon + 1)
	if colon <= 0:
		return []
	return [_unquoted(body.left(colon).strip_edges()), body.substr(colon + 1).strip_edges()]


static func _unquoted(t: String) -> String:
	if t.length() >= 2 and t[0] == t[-1] and t[0] in "\"'":
		return t.substr(1, t.length() - 2)
	return t


## A quote only opens where a value starts: 6'2" and D'Andre have none.
static func _uncommented(line: String) -> String:
	var quote := ""
	for i in line.length():
		var c := line[i]
		if quote != "":
			if c == quote:
				quote = ""
		elif (c == "\"" or c == "'") and line.left(i).strip_edges().right(1) in ["", ":", ",", "{", "[", "-"]:
			quote = c
		elif c == "#" and (i == 0 or line[i - 1] in " \t"):
			return line.left(i)
	return line


## The parts of a one-line table, whose commas may be inside another one.
static func _split(inside: String) -> PackedStringArray:
	var out := PackedStringArray()
	var deep := 0
	var from := 0
	for i in inside.length():
		match inside[i]:
			"{":
				deep += 1
			"}":
				deep -= 1
			",":
				if deep == 0:
					out.append(inside.substr(from, i - from))
					from = i + 1
	if inside.substr(from).strip_edges() != "":
		out.append(inside.substr(from))
	return out


# --- words --------------------------------------------------------------------

## 0.70 as "0.7", 3.0 as "3".
static func number(v: float, whole: bool = false) -> String:
	if whole or is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return String.num(v, 6)


## "COMBO_TIME" as "Combo time".
static func spoken(name: String) -> String:
	var parts := name.to_lower().split("_", false)
	for i in parts.size():
		if parts[i] in CAPITALS:
			parts[i] = parts[i].to_upper()
		elif i == 0:
			parts[i] = parts[i][0].to_upper() + parts[i].substr(1)
	return " ".join(parts)
