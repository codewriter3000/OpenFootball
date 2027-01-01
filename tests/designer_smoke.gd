extends SceneTree
## Opens every play of the game's own playbooks in the play designer, looks at
## each man on it, saves it and checks that it is still the same play. The same
## goes for the calls of the Bears' book, of Alabama's and of Wisconsin's. Then
## draws a play action pass from nothing.
##
##   godot --headless -s tests/designer_smoke.gd
##
## Takes a few seconds. Exits non-zero on failure.

var path := OS.get_cache_dir().path_join("open_football_designer_smoke_%d.json" % OS.get_process_id())
var book: CustomPlaybook
var d: PlayDesigner
var failures: Array[String] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	book = CustomPlaybook.new(path)
	d = PlayDesigner.new()
	d.book = book
	root.add_child(d)
	d.build()
	await process_frame
	await _opens_built()
	await _opens_calls()
	await _fits_the_window()
	_play_action()
	await _down_to_save()
	for p: String in [path, path + ".bak", path + ".bak2", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	for f in failures:
		print("FAIL  ", f)
	print("designer smoke: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)


## Every play in the book can be opened in the designer, and saved from there
## as the play it was.
func _opens_built() -> void:
	for p: PlayData in DelawarePlaybook.plays() + FloridaPlaybook.plays() + CardinalsPlaybook.plays() + CowboysPlaybook.plays() + EaglesPlaybook.plays() + PackersPlaybook.plays() + ChargersPlaybook.plays():
		var draft := PlayDraft.from_play(p)
		_expect(draft["notes"].is_empty() and not draft["entry"].is_empty(), "%s can be drawn as it is" % p.name)
		d.open_play(false, draft["entry"], true)
		_expect(d.play_kind == ("action" if p.kind == "pass" else ("run" if p.spec["option"].is_empty() else "option")), "%s opens as the right kind (%s)" % [p.name, d.play_kind])
		_expect(d._errors().is_empty(), "%s has nothing wrong with it (%s)" % [p.name, d._errors()])
		for r: String in FC.OFF_ROLES:
			d._select(r)
		d._set_name("Copy")         # the game's own names are taken
		d._on_save(false)
		var q: PlayData = book.play_data()[-1]
		_expect(q.name == "Copy" and q.assign == p.assign and q.qb_spot == p.qb_spot and q.motion == p.motion, "%s is the same play once saved (%s)" % [p.name, d._status.text])
		_expect(book.remove_play(book.plays, d.play_editing) == "", "%s: the copy can be deleted" % p.name)
		await process_frame
	d.close()


## The same for every call in the Bears' book, in Alabama's and in Wisconsin's.
func _opens_calls() -> void:
	for p: DefPlayData in BearsPlaybook.calls() + AlabamaPlaybook.calls() + WisconsinPlaybook.calls():
		var draft := PlayDraft.from_def(p)
		_expect(not draft["entry"].is_empty() and draft["notes"].all(func(n: String) -> bool: return n.begins_with("The front is not set") or n.contains("will not follow")), "%s can be drawn as it is %s" % [p.id, draft["notes"]])
		d.open_play(true, draft["entry"], true)
		_expect(d._errors().is_empty(), "%s has nothing wrong with it (%s)" % [p.id, d._errors()])
		for r: String in FC.DEF_ROLES:
			d._select(r)
		d._set_name("Copy")
		d._on_save(false)
		var saved := book.def_play_data()
		if saved.is_empty():
			_expect(false, "%s can be saved (%s)" % [p.id, d._status.text])
			continue
		var q: DefPlayData = saved[-1]
		var changed := FC.DEF_ROLES.filter(func(r: String) -> bool: return q.assign[r] != _plain(p.assign[r]))
		for r: String in FC.DEF_ROLES:
			if p.assign[r].get("dropper", false) and p.stunt.is_empty():
				_expect(q.fits.get(r, {}).get("kind", "") == "fold", "%s: %s still drops off the line in a run" % [p.id, r])
		_expect(q.name == "Copy" and changed.is_empty(), "%s: everybody has the same job once saved %s" % [p.id, changed.map(func(r: String) -> Array: return [r, p.assign[r], q.assign[r]])])
		_expect(q.box == p.box and q.tech == p.tech and q.group == p.group, "%s is the same front once saved" % p.id)
		_expect(book.remove_play(book.def_plays, d.dplay_editing) == "", "%s: the copy can be deleted" % p.id)
		await process_frame
	d.close()


## However long the list of routes or jobs is, Save stays on the screen, and
## what the selected player has now can be seen in the list.
func _fits_the_window() -> void:
	root.size = Vector2i(1280, 720)
	var most := 720.0
	for defense: bool in [false, true]:
		for tab: int in [PlayDesigner.Tab.PLAYS, PlayDesigner.Tab.FORMATIONS]:
			d.open(defense)
			d._show_tab(tab)
			var roles: Array = FC.DEF_ROLES if defense else ["X", "H", "Z", "Y", "RB"]
			for r: String in roles:
				d._select(r)
				if defense and tab == PlayDesigner.Tab.PLAYS:
					d._on_route(DefAssign.ids()[-1])     # the last in the list: a match zone
					d._select(r)
					_expect(d._about.visible and d._about.text == DefAssign.about(DefAssign.ids()[-1]) and d._about.text != "", "%s: a match zone says what it is under his name" % r)
				for i in 4:
					await process_frame
				var where := "%s, tab %d, %s" % ["defense" if defense else "offense", tab, r]
				_expect(d.save_button.get_global_rect().end.y < most and d._delete.get_global_rect().end.y <= most, "%s: Save and Delete are on the screen (%s)" % [where, d._delete.get_global_rect()])
				var b: Button = d.route_buttons.get(d._choice()) if tab == PlayDesigner.Tab.PLAYS else null
				if b != null:
					_expect(d._routes_scroll.get_global_rect().grow(1.0).encloses(b.get_global_rect()), "%s: what he has is in sight" % where)
	d.close()


## A job without the mark of a lineman who drops: a saved call says that in his
## run fit instead.
func _plain(job: Dictionary) -> Dictionary:
	var out := job.duplicate(true)
	if out["type"] == "zone" and not out.has("stunt"):
		out.erase("dropper")
	return out


## A pass thrown off a fake is made from nothing, a line at a time.
func _play_action() -> void:
	d.open()
	var routes := d.play_routes.duplicate()
	d._on_kind(PlayDesigner.KINDS.find("action"))
	_expect(d.play_kind == "action" and d.play_name.begins_with("Custom Action"), "it has a name of its own to start with (%s)" % d.play_name)
	var e := d.action_editor
	e.action.chosen.emit("boot")
	e.side.chosen.emit(-1)
	_expect(d.play_spec["pass"]["action"] == "boot" and d.play_spec["pass"]["fake"] != "", "a boot is given somebody to fake to")
	d._select("LG")
	_expect(e.block.visible and e.everybody.visible and not e.route.visible, "a lineman has a block and no route")
	e.block.chosen.emit("fire")
	e.everybody.pressed.emit()
	_expect(FC.OL_ROLES.all(func(r: String) -> bool: return d.play_spec["blocks"][r]["block"] == "fire"), "and can hand it to the whole line")
	d._select("X")
	e.route.chosen.emit("drag")
	_expect(e.route.visible and not e.block.visible and d.play_spec["routes"]["X"] == "drag", "a receiver has a route")
	for r: String in ["Z", "H", "Y"]:
		d._select(r)
		e.route.chosen.emit(ActionPass.routes_for(r, d.play_positions)[0])
	d._select("QB")
	_expect(not e.block.visible and not e.route.visible and e.action.visible, "the quarterback has neither")
	_expect(d._errors().is_empty(), "nothing is wrong with it (%s)" % [d._errors()])
	d._on_save(false)
	var again := CustomPlaybook.new(path)
	again.load_file()
	_expect(again.play_data().size() == 1, "it is in the file (%s)" % d._status.text)
	if again.play_data().is_empty():
		return
	var p: PlayData = again.play_data()[-1]
	_expect(p.kind == "pass" and p.play_action and p.spec["pass"]["action"] == "boot" and p.spec["routes"]["X"] == "drag", "it is saved as it was drawn")

	# Going to another kind and back loses nothing.
	var was := d.play_spec.duplicate(true)
	d._on_kind(PlayDesigner.KINDS.find("run"))
	_expect(not ActionPass.is_spec(d.play_spec) and d._errors().is_empty(), "it can be made a run")
	d._on_kind(PlayDesigner.KINDS.find("action"))
	_expect(d.play_spec == was, "and back into the pass it was")
	d._on_kind(PlayDesigner.KINDS.find("pass"))
	_expect(d.play_routes == routes, "a plain pass still has its routes")
	d.close()


## Pressing Down gets from the first line of a man's job to Save, whatever kind
## of play it is and whoever is picked, and Up gets back out to the top row.
func _down_to_save() -> void:
	d.open()
	# Finished plays: Save cannot be picked on one that is not.
	var plays := {"pass": "singleback.curl_flat", "run": "delaware.121_sweep", "option": "delaware.181_option", "action": ""}
	for p: PlayData in DelawarePlaybook.plays():
		if p.kind == "pass" and plays["action"] == "":
			plays["action"] = p.id
	for kind: String in PlayDesigner.KINDS:
		for p: PlayData in OffensePlaybook.for_people():
			if p.id == plays[kind]:
				d.open_play(false, PlayDraft.from_play(p)["entry"], true)
		_expect(d.play_kind == kind and not d.save_button.disabled, "a finished %s is open" % kind)
		for r: String in ["LT", "C", "QB", "X", "Y", "RB"]:
			d._select(r)
			await process_frame
			await process_frame
			d._focus_route()
			var first := root.gui_get_focus_owner()
			var end := _walk(first, SIDE_BOTTOM, [d.save_button])
			_expect(end == null, "%s, %s: Down gets to Save (it ends on %s)" % [kind, r, end])
			end = _walk(first, SIDE_TOP, d._kind_buttons + d._tab_buttons + d._side_buttons + [d._close_button])
			_expect(end == null, "%s, %s: Up gets to the top row (it ends on %s)" % [kind, r, end])


## Goes one way from this control until it meets one of `ends`. Null when it
## does, and the last one it got to when it does not.
func _walk(from: Control, way: Side, ends: Array) -> Control:
	var at := from
	for i in 60:
		if at in ends:
			return null
		var next := at.find_valid_focus_neighbor(way)
		if next == null or next == at:
			return at
		at = next
	return at
