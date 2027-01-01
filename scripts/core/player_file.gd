class_name PlayerFile
## Players written out as YAML and read back in: who a man is, how good he is,
## what he looks like and how he carries himself. The shelf is the folder the
## player creator keeps them in; a file from anywhere else reads the same way.

const DIR := "user://players"
const POSITIONS := ["QB", "RB", "FB", "WR", "TE", "OT", "OG", "C", "DE", "DT", "LB", "CB", "S", "K"]
const TEAMS := ["none", "BHH", "GRS"]
## Where on a team a man can line up, and the position that goes with it.
const ROLES := {
	"QB": "QB", "RB": "RB", "RB2": "FB", "RB3": "RB", "RB4": "FB", "RB5": "RB", "X": "WR", "Z": "WR", "H": "WR", "WR4": "WR", "WR5": "WR",
	"Y": "TE", "TE2": "TE", "TE3": "TE", "TE4": "TE", "TE5": "TE",
	"LT": "OT", "LG": "OG", "C": "C", "RG": "OG", "RT": "OT",
	"DE1": "DE", "DE2": "DE", "DT1": "DT", "DT2": "DT", "WLB": "LB", "MLB": "LB", "SLB": "LB",
	"CB1": "CB", "CB2": "CB", "FS": "S", "SS": "S", "K": "K",
	"DL5": "DT", "DL6": "DE", "DL7": "DT", "DL8": "DE", "DL9": "DT", "DL10": "DE", "DL11": "DT",
	"LB4": "LB", "LB5": "LB", "LB6": "LB", "LB7": "LB", "LB8": "LB", "LB9": "LB", "LB10": "LB", "LB11": "LB",
	"DB5": "CB", "DB6": "S", "DB7": "CB", "DB8": "S", "DB9": "CB", "DB10": "S", "DB11": "CB",
}
const LONGEST_NAME := 28
const LONGEST_FILE := 262144
const AGES := [18, 45]
const RATING := [1, 99]

## Other names people are likely to write for the same thing.
const SPELLINGS := {
	"pos": "position", "jersey": "number", "acceleration": "accel", "throw_accuracy": "throw_acc",
	"kick_accuracy": "kick_acc", "demeanour": "demeanor",
}

static var dir := DIR


## What a file holds: the man, and where he plays outside a franchise.
class Entry:
	var player: PlayerData
	var team := "none"
	var role := "QB"

	func copy() -> Entry:
		var e := Entry.new()
		e.player = PlayerData.from_dict(player.to_dict())
		e.team = team
		e.role = role
		return e


static func entry_of(p: PlayerData, team: String = "none", role: String = "") -> Entry:
	var e := Entry.new()
	e.player = PlayerData.from_dict(p.to_dict())
	e.player.look = p.looks().copy()
	if e.player.potential <= 0:
		e.player.potential = maxi(p.ovr, 1)
	e.team = team
	# In a line-up a man's position is his place in it, "LT" or "X".
	if ROLES.has(p.pos) and not p.pos in POSITIONS:
		e.player.pos = ROLES[p.pos]
		role = p.pos if role == "" else role
	e.role = role if ROLES.has(role) else role_for(e.player.pos)
	return e


## The first role a man of that position can fill.
static func role_for(pos: String) -> String:
	for r: String in ROLES:
		if ROLES[r] == pos:
			return r
	return "QB"


# ---------------------------------------------------------------- the shelf ---

## The names of the players on the shelf.
static func files() -> Array[String]:
	var out: Array[String] = []
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() in ["yaml", "yml"] and not f.get_basename() in out:
				out.append(f.get_basename())
	out.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return out


static func path_of(called: String) -> String:
	for ext: String in ["yaml", "yml", "YAML", "YML"]:
		var at := dir.path_join("%s.%s" % [called, ext])
		if FileAccess.file_exists(at):
			return at
	return dir.path_join(called + ".yaml")


## A file name on the shelf that nobody has yet, from the man's own name.
static func free_name(called: String) -> String:
	var base := Tuning.clean_name(called)
	if base == "":
		base = "Player"
	var taken := files().map(func(f: String) -> String: return f.to_lower())
	var out := base
	var n := 2
	while out.to_lower() in taken:
		out = "%s %d" % [base, n]
		n += 1
	return out


## Writes him to a file anywhere. Returns what went wrong, or "".
static func write(at: String, e: Entry) -> String:
	DirAccess.make_dir_recursive_absolute(at.get_base_dir())
	var f := FileAccess.open(at, FileAccess.WRITE)
	if f == null:
		return "Could not write %s: %s." % [at.get_file(), error_string(FileAccess.get_open_error())]
	f.store_string(to_yaml(e))
	var wrong := f.get_error()
	f.close()
	return "" if wrong == OK else "Could not write %s: %s." % [at.get_file(), error_string(wrong)]


## Reads a file from anywhere: {"entry": Entry or null, "notes": Array[String]}.
static func read(at: String) -> Dictionary:
	var notes: Array[String] = []
	var f := FileAccess.open(at, FileAccess.READ)
	if f == null:
		notes.append("Could not open %s: %s." % [at.get_file(), error_string(FileAccess.get_open_error())])
		return {"entry": null, "notes": notes}
	if f.get_length() > LONGEST_FILE:
		notes.append("%s is too big to be a player." % at.get_file())
		return {"entry": null, "notes": notes}
	var bytes := f.get_buffer(f.get_length())
	if bytes.has(0):
		notes.append("%s is not a text file." % at.get_file())
		return {"entry": null, "notes": notes}
	return from_yaml(bytes.get_string_from_utf8())


## Puts the men on the shelf who have a place on one of the two teams into it.
## Only for games on one computer: both sides of an online game must be dealt
## the same players.
static func join(teams: Array) -> int:
	var joined := 0
	var next_id := 900001
	for called in files():
		var e: Entry = read(path_of(called))["entry"]
		if e == null or e.team == "none":
			continue
		for t: TeamData in teams:
			if t.abbr != e.team or not t.roster.has(e.role):
				continue
			var p := e.player
			p.id = next_id
			next_id += 1
			p.pos = ROLES[e.role]
			Ratings.refresh(p)
			t.roster[e.role] = p
			joined += 1
	return joined


# ----------------------------------------------------------------- writing ---

static func to_yaml(e: Entry) -> String:
	var p := e.player
	var l := p.looks()
	var out := PackedStringArray([
		"# A player for Open Football. Change what you like and import him in the player",
		"# creator. Lines left out keep their usual value; ones out of range are brought in.",
		"",
		"name: \"%s\"" % clean(p.full_name),
		"number: %d" % p.number,
		"position: %s%s" % [p.pos, _says(", ".join(POSITIONS))],
		"age: %d" % p.age,
		"potential: %d%s" % [p.potential, _says("the overall he can grow into in a franchise")],
		"",
		"# Where he plays in games outside a franchise.",
		"exhibition:",
		"  team: %s%s" % [e.team, _says(", ".join(TEAMS))],
		"  role: %s%s" % [e.role, _says(", ".join(ROLES.keys()))],
		"",
		"# %d to %d." % RATING,
		"ratings:",
	])
	for key: String in PlayerData.RATINGS:
		out.append("  %s: %d" % [key, p.get(key)])
	for group: String in PlayerLook.GROUPS:
		out.append("")
		out.append("# %s" % PlayerLook.GROUPS[group])
		if group == "body":
			out.append("# His BMI is %.1f. Write bmi instead of weight to set it that way. Height can also be" % l.bmi())
			out.append("# 6'2\" or 188 cm, and weight 98 kg.")
		out.append("%s:" % group)
		for id in PlayerLook.ids(group):
			var kind := PlayerLook.entry(id)
			var what: Array = kind[1]
			match kind[0]:
				"dial":
					out.append("  %s: %d%s" % [id, l.dial(id), _says("%d to %d: %s" % [what[3], what[4], what[6]])])
				"choice":
					out.append("  %s: %s%s" % [id, l.choice(id), _says(", ".join(what[3]))])
				"colour":
					out.append("  %s: \"%s\"%s" % [id, l.colour(id).to_html(false), _says(what[4])])
	return "\n".join(out) + "\n"


static func _says(what: String) -> String:
	return "   # " + what


## A name with nothing in it that a file or the scoreboard would trip over.
static func clean(typed: String) -> String:
	var out := ""
	for c in typed:
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 and not c in "\"\\":
			out += c
	while "  " in out:
		out = out.replace("  ", " ")
	return out.strip_edges().left(LONGEST_NAME).strip_edges()


# ----------------------------------------------------------------- reading ---

## Everything in the text that makes sense, and a line for each thing that does
## not. A text with no player in it gives no entry.
static func from_yaml(text: String) -> Dictionary:
	var notes: Array[String] = []
	var found := {}              # "ratings/speed" -> [what it is set to, line]
	var open: Array = []
	var n := 0
	for raw in text.trim_prefix("\ufeff").replace("\r", "").split("\n"):
		n += 1
		var line := Tuning._uncommented(raw).strip_edges(false, true)
		var body := line.strip_edges()
		if body == "" or body == "---" or body == "..." or body.begins_with("%"):
			continue
		var indent := line.substr(0, line.length() - line.lstrip(" \t").length())
		if "\t" in indent:
			notes.append("Line %d: indent with spaces, not tabs." % n)
			indent = indent.replace("\t", "  ")
		while not open.is_empty() and open[-1][0] >= indent.length():
			open.pop_back()
		var pair := Tuning._pair(body)
		if pair.is_empty():
			notes.append("Line %d: expected a name, a colon and a value." % n)
			continue
		var key := _key(pair[0])
		var above: String = open[-1][1] if not open.is_empty() else ""
		var what: String = pair[1]
		if what == "":
			open.append([indent.length(), key])
		elif what.begins_with("{") and what.ends_with("}"):
			for part in Tuning._split(what.substr(1, what.length() - 2)):
				var inner := Tuning._pair(part.strip_edges())
				if inner.is_empty():
					notes.append("Line %d: expected a name, a colon and a value." % n)
				else:
					_found(found, key, _key(inner[0]), inner[1], n, notes)
		else:
			_found(found, above, key, what, n, notes)
	if found.is_empty():
		notes.append("There is no player in it.")
		return {"entry": null, "notes": notes}
	return {"entry": _made(found, notes), "notes": notes}


static func _key(typed: String) -> String:
	var k := typed.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	return SPELLINGS.get(k, k)


## Every item has one name of its own, so it counts under whichever heading it
## is written.
static func _found(found: Dictionary, above: String, key: String, what: String, n: int, notes: Array[String]) -> void:
	var known := key in ["name", "number", "position", "age", "potential", "bmi"] \
			or key in PlayerData.RATINGS or not PlayerLook.entry(key).is_empty() \
			or (above == "exhibition" and key in ["team", "role"])
	if not known:
		notes.append("Line %d: there is nothing called %s." % [n, key])
		return
	if found.has(key):
		notes.append("Line %d: %s was already set on line %d; this one counts." % [n, key, found[key][1]])
	found[key] = [Tuning._unquoted(what), n]


static func _made(found: Dictionary, notes: Array[String]) -> Entry:
	var e := Entry.new()
	var p := PlayerData.new()
	e.player = p
	p.full_name = clean(found["name"][0]) if found.has("name") else ""
	if p.full_name == "":
		p.full_name = "New Player"
	p.pos = _one_of(found, "position", POSITIONS, "QB", notes)
	p.number = _whole(found, "number", 0, 99, 0, notes)
	p.age = _whole(found, "age", AGES[0], AGES[1], 25, notes)
	for key: String in PlayerData.RATINGS:
		p.set(key, _whole(found, key, RATING[0], RATING[1], p.get(key), notes))
	Ratings.refresh(p)
	p.potential = _whole(found, "potential", RATING[0], RATING[1], p.ovr, notes)
	e.team = _one_of(found, "team", TEAMS, "none", notes)
	e.role = _one_of(found, "role", ROLES.keys(), role_for(p.pos), notes)

	var l := PlayerLook.new()
	# The temperament moves the dials after it, and the height the weight.
	var order: Array = ["temperament", "height"]
	for key: String in found:
		if not PlayerLook.entry(key).is_empty() and not key in order:
			order.append(key)
	for id: String in order:
		if found.has(id):
			_put(l, id, found[id][0], found[id][1], notes)
	if found.has("bmi"):
		if found.has("weight"):
			notes.append("Line %d: weight is set too, so bmi is left out." % found["bmi"][1])
		elif not (found["bmi"][0] as String).is_valid_float() or not is_finite(float(found["bmi"][0])):
			notes.append("Line %d: bmi should be a number." % found["bmi"][1])
		else:
			l.set_bmi(float(found["bmi"][0]))
	elif not found.has("weight"):
		l.set_bmi(27.0)
	p.look = l
	p.skin = tone(l.colour("skin_colour"))
	return e


static func _put(l: PlayerLook, id: String, what: String, n: int, notes: Array[String]) -> void:
	var kind := PlayerLook.entry(id)
	var item: Array = kind[1]
	match kind[0]:
		"dial":
			var v := measure(id, what)
			if not is_finite(v):
				notes.append("Line %d: %s should be a number." % [n, id])
				return
			l.put(id, v)
			if absf(l.dial(id) - v) > 0.5001:
				var most: Array = l.weights() if id == "weight" else [item[3], item[4]]
				notes.append("Line %d: %s goes from %d to %d%s, so it is set to %d." % [n, id, most[0], most[1],
						" at his height" if id == "weight" else "", l.dial(id)])
		"choice":
			if not l.put(id, what.to_lower()):
				notes.append("Line %d: %s can be %s." % [n, id, ", ".join(item[3])])
		"colour":
			if not l.put(id, what.trim_prefix("#")):
				notes.append("Line %d: %s should be a colour such as \"%s\"." % [n, id, item[3]])


## A dial out of what was written, feet, centimetres and kilos included. NAN
## if it is not a number.
static func measure(id: String, what: String) -> float:
	var t := what.strip_edges().to_lower()
	if t.is_valid_float():
		return float(t)
	if id == "height":
		var feet := RegEx.create_from_string("^(\\d+)\\s*(?:'|ft)\\s*(?:(\\d+(?:\\.\\d+)?)\\s*(?:\"|''|in)?)?$").search(t)
		if feet:
			return float(feet.get_string(1)) * 12.0 + float(feet.get_string(2))
	for unit: Array in ([["cm", 1.0 / 2.54], ["inches", 1.0], ["in", 1.0]] if id == "height" else
			[["kg", 2.2046226], ["lbs", 1.0], ["lb", 1.0]] if id == "weight" else []):
		if t.ends_with(unit[0]):
			var number := t.trim_suffix(unit[0]).strip_edges()
			if number.is_valid_float():
				return float(number) * unit[1]
	return NAN


static func _whole(found: Dictionary, key: String, low: int, high: int, usual: int, notes: Array[String]) -> int:
	if not found.has(key):
		return clampi(usual, low, high)
	var what: String = found[key][0]
	if not what.is_valid_float() or not is_finite(float(what)):
		notes.append("Line %d: %s should be a number." % [found[key][1], key])
		return clampi(usual, low, high)
	var v := clampf(float(what), low, high)
	if v != float(what):
		notes.append("Line %d: %s goes from %d to %d, so it is set to %d." % [found[key][1], key, low, high, roundi(v)])
	return roundi(v)


static func _one_of(found: Dictionary, key: String, all: Array, usual: String, notes: Array[String]) -> String:
	if not found.has(key):
		return usual
	for one: String in all:
		if one.to_lower() == (found[key][0] as String).to_lower():
			return one
	notes.append("Line %d: %s can be %s." % [found[key][1], key, ", ".join(all)])
	return usual


## Which of the four tones the rest of the game knows is nearest a colour.
static func tone(c: Color) -> int:
	var best := 0
	for i in PlayerFigure.SKIN.size():
		var a: Color = PlayerFigure.SKIN[i]
		var b: Color = PlayerFigure.SKIN[best]
		if absf(a.get_luminance() - c.get_luminance()) < absf(b.get_luminance() - c.get_luminance()):
			best = i
	return best
