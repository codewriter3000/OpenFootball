extends SceneTree
## Tests of the custom sliders: that every one of them stands for a number that
## is really there, and that sets go to disk and come back. No window needed.
##
##   godot --headless -s tests/sliders_tests.gd
##
## The sets go to a temporary folder. Exits non-zero if anything fails.

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	Tuning.dir = OS.get_cache_dir().path_join("open_football_sliders_%d" % OS.get_process_id())
	for t: Callable in [_catalog, _nothing_left_out, _putting, _round_trip, _by_hand, _names, _outside, _online]:
		Tuning.reset_all()
		Tuning.in_use = ""
		t.call()
	Tuning.reset_all()
	for f: String in Tuning.sets():
		DirAccess.remove_absolute(Tuning.file_of(f))
	DirAccess.remove_absolute(Tuning.path)
	DirAccess.remove_absolute(Tuning.dir)
	for f in _failures:
		print("FAIL  ", f)
	print("%d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _check(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(what)


func _write(called: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(Tuning.dir)
	var f := FileAccess.open(Tuning.file_of(called), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _catalog() -> void:
	_check(Tuning.all().size() > 600, "the sliders should be there")
	var seen := {}
	for d in Tuning.all():
		_check(not seen.has(d.id), d.id + " is in there twice")
		seen[d.id] = true
		_check(d.low < d.high and d.step > 0.0, d.id + " should have a range and a step")
		_check(d.standard >= d.low and d.standard <= d.high, d.id + " should have its default in its range")
		_check(d.title() != "" and d.says != "", d.id + " should say what it does")
		_check(Tuning.is_standard(d), d.id + " should start at its default")


## A number that was made a slider in one of these files has to be in the
## catalog, or nobody could reach it.
func _nothing_left_out() -> void:
	var line := RegEx.create_from_string("(?m)^static var ([A-Z][A-Z0-9_]*)\\b")
	for f: String in Tuning.files():
		var known := {}
		for d in Tuning.in_file(f):
			known[d.name] = true
		for m in line.search_all(FileAccess.get_file_as_string("res://scripts/%s.gd" % f)):
			_check(known.has(m.get_string(1)), "%s in %s.gd is no slider" % [m.get_string(1), f])


func _putting() -> void:
	var d := Tuning.find("ai/blocker/COMBO_TIME")
	Tuning.put(d, d.high + 100.0)
	_check(Tuning.value(d) == d.high, "a slider should stop at the end of its range")
	_check(Blocker.COMBO_TIME == d.high, "and the game should play by it")
	_check(Tuning.count_changed() == 1 and Tuning.count_changed("ai/blocker") == 1 and Tuning.count_changed("ai/defender") == 0, "one slider was changed")
	Tuning.reset(d)
	_check(Tuning.is_standard(d) and Blocker.COMBO_TIME == d.standard, "and reset")
	# Every one of them, there and back.
	for s in Tuning.all():
		Tuning.put(s, s.high if s.standard < s.high else s.low)
		_check(not Tuning.is_standard(s), s.id + " should have moved")
	_check(Tuning.count_changed() == Tuning.all().size(), "all of them should be changed")
	Tuning.reset_all()
	for s in Tuning.all():
		_check(Tuning.is_standard(s), s.id + " should be back at its default")


func _round_trip() -> void:
	for s in Tuning.all():
		Tuning.put(s, s.low if s.standard > s.low else s.high)
	var was := {}
	for s in Tuning.all():
		was[s.id] = Tuning.value(s)
	_check(Tuning.unsaved(), "changes should count as not saved")
	_check(Tuning.save("Wild") == "" and not Tuning.unsaved(), "it should save")
	_check(Tuning.sets() == (["Wild"] as Array[String]), "and be on the list")
	Tuning.use("")
	_check(Tuning.count_changed() == 0 and Tuning.in_use == "", "the default set should have nothing changed")
	_check(Tuning.use("Wild").is_empty(), "it should load without a complaint: %s" % [Tuning.notes])
	for s in Tuning.all():
		_check(is_equal_approx(Tuning.value(s), was[s.id]), "%s should come back as %s, not %s" % [s.id, was[s.id], Tuning.value(s)])
	Tuning.put(Tuning.find("ai/blocker/COMBO_TIME"), 1.0)
	Tuning.revert()
	_check(not Tuning.unsaved(), "revert should go back to what was saved")


## What somebody with a text editor might write.
func _by_hand() -> void:
	_write("Hand", "# mine\r\nsliders:\r\n  ai/blocker:\r\n    COMBO_TIME: 1.1   # shorter\r\n    HOLD_AT: 900\r\n    NOT_A_THING: 3\r\n    SELL_TIME: soon\r\nwhat is this\r\n")
	var said := Tuning.use("Hand")
	_check(is_equal_approx(Blocker.COMBO_TIME, 1.1), "the good line should count")
	var hold := Tuning.find("ai/blocker/HOLD_AT")
	_check(Tuning.value(hold) == hold.high, "a number out of range should stop at the end")
	_check(Tuning.is_standard(Tuning.find("ai/blocker/SELL_TIME")), "and a word should be left out")
	_check(said.size() == 4, "each of the other lines should be told about: %s" % [said])
	_write("Empty", "")
	Tuning.use("Empty")
	_check(Tuning.count_changed() == 0, "an empty file changes nothing")


func _names() -> void:
	for typed: String in ["../x", "a/b", "a\\b", "c:d", "..", " . "]:
		var called := Tuning.clean_name(typed)
		_check(called == "" or Tuning.file_of(called).get_base_dir() == Tuning.dir, "'%s' should stay in the folder" % typed)
	_check(Tuning.clean_name("   ") == "", "blanks are no name")


func _outside() -> void:
	Tuning.path = Tuning.dir.path_join("in_use.cfg")
	var d := Tuning.find("ai/blocker/COMBO_TIME")
	Tuning.put(d, 1.0)
	Tuning.save("Edited")
	_check(not Tuning.changed_outside(), "nobody has touched the file")
	_write("Edited", "sliders:\n  ai/blocker:\n    COMBO_TIME: 1.25\n# longer than it was, so it can be told apart\n")
	_check(Tuning.changed_outside(), "now somebody has")
	Tuning.refresh()
	_check(is_equal_approx(Tuning.value(d), 1.25), "and the next game should play by it")
	# The next time the game is started.
	Tuning.reset_all()
	Tuning.in_use = ""
	Tuning.load_saved()
	_check(Tuning.in_use == "Edited" and is_equal_approx(Blocker.COMBO_TIME, 1.25), "the set in use should be remembered")
	DirAccess.remove_absolute(Tuning.file_of("Edited"))
	Tuning.load_saved()
	_check(Tuning.count_changed() == 0, "a set whose file is gone leaves the defaults")


func _online() -> void:
	var d := Tuning.find("ai/blocker/COMBO_TIME")
	Tuning.put(d, 1.0)
	Tuning.suspend()
	Tuning.suspend()
	_check(Blocker.COMBO_TIME == d.standard, "an online game is played by the defaults")
	Tuning.resume()
	_check(Blocker.COMBO_TIME == 1.0, "and the sliders are back after it")
