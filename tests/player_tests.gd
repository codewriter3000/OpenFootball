extends SceneTree
## Tests of the players people make: their looks, their YAML files and how they
## come into a game.
##
##   godot --headless -s tests/player_tests.gd
##
## Takes a few seconds. Exits non-zero on failure.

const Haircuts := preload("res://scripts/players/haircuts.gd")

var failures := 0


func _initialize() -> void:
	PlayerFile.dir = OS.get_cache_dir().path_join("open_football_player_tests_%d" % OS.get_process_id())
	for t: Callable in [_shader_order, _haircuts, _hair_mix, _round_trip, _usual_man, _clamping, _measures, _bad_files, _bmi, _build, _line_up, _joining, _saves, _same_every_time]:
		var was := failures
		t.call()
		print("%s  %s" % ["ok  " if failures == was else "FAIL", t.get_method().trim_prefix("_").replace("_", " ")])
	for f in PlayerFile.files():
		DirAccess.remove_absolute(PlayerFile.path_of(f))
	DirAccess.remove_absolute(PlayerFile.dir)
	print("RESULT: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("    ", what)


func _man(n: int, role: String = "X") -> PlayerFile.Entry:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	var p := Teams.make_player(role, rng)
	p.look = PlayerLook.random(rng, PlayerFile.ROLES[role], p.number, -1, 26)
	p.skin = PlayerFile.tone(p.look.colour("skin_colour"))
	return PlayerFile.entry_of(p, "BHH")


## The head shader finds each dial by a number, which has to be its place in FACE.
func _shader_order() -> void:
	var code := FileAccess.get_file_as_string("res://scripts/players/head.gdshaderinc")
	var re := RegEx.create_from_string("const int ([A-Z_]+) = (\\d+);")
	var found := 0
	for m in re.search_all(code):
		var i := PlayerLook.FACE.find(m.get_string(1).to_lower())
		if i >= 0:
			found += 1
			_check(i == int(m.get_string(2)), "%s is %s in the shader and %d in PlayerLook.FACE" % [m.get_string(1), m.get_string(2), i])
	_check(found == PlayerLook.FACE.size(), "%d of %d dials are in the shader" % [found, PlayerLook.FACE.size()])


## Every style has its cut, and the shader takes as many dials as a cut has.
func _haircuts() -> void:
	var styles: Array = PlayerLook.entry("hair_style")[1][3]
	for style: String in styles:
		_check(Haircuts.CUTS.has(style), "no cut for %s" % style)
		_check(Haircuts.dials(style).size() == Haircuts.FIELDS.size(), "%s has the wrong number of dials" % style)
	for style: String in Haircuts.CUTS:
		_check(styles.has(style), "%s has a cut and cannot be picked" % style)
	var code := FileAccess.get_file_as_string("res://scripts/players/head.gdshaderinc")
	_check(code.contains("uniform float cut[%d];" % Haircuts.FIELDS.size()), "the shader has another number of cut dials than Haircuts.FIELDS")


## Players made at random wear all sorts of hair, with no one kind taking over.
func _hair_mix() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var worn := {}
	for n in 2000:
		var style: String = PlayerLook.random(rng, "WR", 1, -1, 25).choice("hair_style")
		worn[style] = worn.get(style, 0) + 1
	var roped: int = worn.get("locs", 0) + worn.get("braids", 0) + worn.get("cornrows", 0)
	_check(roped > 0 and roped < 300, "%d of 2000 wear locs, braids or cornrows" % roped)
	_check(worn.size() >= 25, "only %d styles are worn" % worn.size())
	for style: String in ["low taper fade", "mullet"]:
		_check(worn.has(style), "nobody wears a %s" % style)
	for style: String in worn:
		_check(worn[style] < 400, "%d of 2000 wear a %s" % [worn[style], style])


func _round_trip() -> void:
	var roles := PlayerFile.ROLES.keys()
	for n in 60:
		var e := _man(n, roles[n % roles.size()])
		var text := PlayerFile.to_yaml(e)
		var got := PlayerFile.from_yaml(text)
		_check(got["notes"].is_empty(), "man %d: his own file has something wrong with it: %s" % [n, got["notes"]])
		if got["entry"] == null:
			_check(false, "man %d did not come back" % n)
			return
		_check(PlayerFile.to_yaml(got["entry"]) == text, "man %d came back different" % n)
		_check(got["entry"].player.look.same_as(e.player.look), "man %d looks different" % n)
	var odd := _man(1)
	odd.player.full_name = "Zoë \"Ox\" O'Dell: #1"
	_check(PlayerFile.from_yaml(PlayerFile.to_yaml(odd))["entry"].player.full_name == PlayerFile.clean(odd.player.full_name), "a name with odd marks in it")


func _usual_man() -> void:
	var got := PlayerFile.from_yaml("name: Sam Field\n")
	_check(got["entry"] != null and got["entry"].player.full_name == "Sam Field", "a name should be enough")
	_check(got["entry"] != null and got["entry"].player.look.dial("nose_width") == PlayerLook.usual("nose_width"), "the rest is as usual")


func _clamping() -> void:
	var got := PlayerFile.from_yaml("name: Big Man\nage: 400\nratings:\n  speed: 250\n  agility: -4\nbody:\n  height: 200\n  neck: 900\nhair:\n  hair_style: a bird\n")
	var p: PlayerData = got["entry"].player
	_check(p.speed == 99 and p.agility == 1 and p.age == PlayerFile.AGES[1], "ratings and age come into range (%d, %d, %d)" % [p.speed, p.agility, p.age])
	_check(p.look.dial("height") <= 83 and p.look.dial("neck") == 100, "and so does his body")
	_check(got["notes"].size() >= 5, "and he is told of each: %s" % [got["notes"]])


func _measures() -> void:
	for t: Array in [["6'5\"", 77], ["6'5\"   # how tall", 77], ["5'8   # or 173 cm", 68], ["196 cm", 77], ["77", 77]]:
		var got := PlayerFile.from_yaml("name: A B\nbody:\n  height: %s\n" % t[0])
		_check(got["entry"] != null and got["entry"].player.look.dial("height") == t[1], "height %s: %s" % [t[0], got["notes"]])
	_check(PlayerFile.from_yaml("name: D'Andre Holt   # who he is\n")["entry"].player.full_name == "D'Andre Holt", "an apostrophe in a name is not a quote")
	_check(PlayerFile.from_yaml("name: \"A # B\"   # who he is\n")["entry"].player.full_name == "A # B", "nor is a hash inside quotes a comment")
	var kilos := PlayerFile.from_yaml("name: A B\nbody:\n  height: 74\n  weight: 100 kg\n")
	_check(absi(kilos["entry"].player.look.dial("weight") - 220) <= 1, "100 kg is 220 lb")
	var by_bmi := PlayerFile.from_yaml("name: A B\nbody:\n  height: 74\n  bmi: 30\n")
	_check(absf(by_bmi["entry"].player.look.bmi() - 30.0) < 0.2, "bmi in place of weight")


func _bad_files() -> void:
	for text: String in ["", "\t\t:::", "[1, 2, 3]", "name:\n  - a\n  - b\n", "{{{{", "name: \"never closed\n", "ratings: 7\nbody: tall\n"]:
		var got := PlayerFile.from_yaml(text)
		_check(got["entry"] != null or not got["notes"].is_empty(), "a refusal should say why: %s" % text.c_escape())
	_check(PlayerFile.read(PlayerFile.dir.path_join("nobody.yaml"))["entry"] == null, "a missing file")
	var bits := PackedByteArray()
	for i in 4000:
		bits.append((i * 7919) % 256)
	DirAccess.make_dir_recursive_absolute(PlayerFile.dir)
	var f := FileAccess.open(PlayerFile.dir.path_join("bits.yaml"), FileAccess.WRITE)
	f.store_buffer(bits)
	f.close()
	var got := PlayerFile.read(PlayerFile.dir.path_join("bits.yaml"))
	_check(got["entry"] != null or not got["notes"].is_empty(), "a file that is not text")
	DirAccess.remove_absolute(PlayerFile.dir.path_join("bits.yaml"))


func _bmi() -> void:
	_check(absf(PlayerLook.bmi_of(72, 200) - 27.1) < 0.1, "6'0\" and 200 lb is 27.1")
	var l := PlayerLook.new()
	for inches in [64, 72, 83]:
		l.put("height", inches)
		for b in [18.0, 25.0, 33.0, 48.0]:
			l.set_bmi(b)
			var w := l.weights()
			_check(l.dial("weight") >= w[0] and l.dial("weight") <= w[1], "his weight stays within his height's")
			_check(absf(l.bmi() - b) < 0.2 or l.dial("weight") in w, "BMI %.0f at %d in came out %.1f" % [b, inches, l.bmi()])


## Heavier has to look heavier, taller taller.
func _build() -> void:
	var at := func(h: int, bmi: float) -> PlayerFigure:
		var l := PlayerLook.new()
		l.put("height", h)
		l.set_bmi(bmi)
		var fig := PlayerFigure.new()
		root.add_child(fig)
		fig.build(_teams()[0], 50, 1.0, 1, l)
		return fig
	var small: PlayerFigure = at.call(66, 24.0)
	var tall: PlayerFigure = at.call(80, 24.0)
	_check(tall.size > small.size * 1.15, "80 inches should stand taller than 66 (%.2f, %.2f)" % [tall.size, small.size])
	small.free()
	tall.free()


func _teams() -> Array[TeamData]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	return Teams.both(rng)


func _line_up() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for t in _teams():
		for role: String in t.roster:
			var e := PlayerFile.entry_of(t.roster[role], t.abbr)
			if PlayerFile.ROLES.has(role):
				_check(e.player.pos in PlayerFile.POSITIONS and PlayerFile.ROLES[e.role] == e.player.pos, "%s became %s at %s" % [role, e.player.pos, e.role])
	for role: String in PlayerFile.ROLES:
		_check(PlayerFile.ROLES[role] in PlayerFile.POSITIONS, "%s is not at a position" % role)


func _joining() -> void:
	var a := _man(5, "QB")
	a.player.full_name = "Joined Up"
	a.player.speed = 71
	var b := _man(6, "CB1")
	b.team = "GRS"
	var c := _man(7, "QB")
	c.team = "none"
	for e: PlayerFile.Entry in [a, b, c]:
		_check(PlayerFile.write(PlayerFile.path_of(PlayerFile.free_name(e.player.full_name)), e) == "", "writing him")
	var teams := _teams()
	var was: PlayerData = teams[0].roster["RB"]
	_check(PlayerFile.join(teams) == 2, "two of the three have a team")
	_check(teams[0].roster["QB"].full_name == "Joined Up" and teams[0].roster["QB"].speed == 71, "the Herons have a new passer")
	_check(teams[1].roster["CB1"].full_name == b.player.full_name, "and the Stags a cornerback")
	_check(teams[0].roster["RB"] == was, "and nobody else has moved")
	_check(teams[0].roster["QB"].id != teams[1].roster["CB1"].id, "each with an id of his own")


## A franchise keeps what was changed about a man.
func _saves() -> void:
	var p := _man(9).player
	var back := PlayerData.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(back.look != null and back.look.same_as(p.look), "his look should come through a save")
	p.look = null
	_check(PlayerData.from_dict(p.to_dict()).look == null, "and nobody has one until it is made")


func _same_every_time() -> void:
	var p := _man(11).player
	p.look = null
	var q := PlayerData.from_dict(p.to_dict())
	_check(p.looks().same_as(q.looks()), "a man nobody has touched should look the same every time")
