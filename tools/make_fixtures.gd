extends SceneTree
## Writes the saved files the tests load to prove that old saves still work.
##
##   godot --headless -s tools/make_fixtures.gd -- --out=DIR
##
## THE FILES IN tests/fixtures ARE FROZEN. They were written once, by the build
## whose saves they stand for (playbook version 3, franchise version 3), using
## the game's own save code, and they are only worth anything as long as they
## stay exactly as that build left them. Do not run this again over
## tests/fixtures with a later build: a file a newer build writes proves
## nothing about files an older one wrote. If a new kind of old save needs
## covering, write it to another folder with the build that made such saves
## and add it beside these.
##
## Everything goes into DIR and nowhere else. DIR may not be the folder the
## game keeps its saves in, or anywhere inside it, however the path is
## written. What it writes:
##
##   playbook_v3_under.json       a playbook with a custom "4-3 Under" front,
##                                a "Big Nickel", an offensive formation with a
##                                pass (with motion), a run, an option and an
##                                RPO, a blocking scheme, and plays saved under
##                                the built-in formations
##   playbook_v3_clash.json       a playbook whose formations and plays have
##                                names a later build may want for its own
##   franchise_v3.json            a four-team league part of the way through
##                                its second season
##   franchise_v3_overalls.json   every player in it as this build loads him:
##                                id -> {ovr, potential, pos, r: his ratings}
##   legacy_resolve.json          where every built-in defensive call lines up
##                                against every built-in offensive play, as
##                                called and with both flipped, to the last
##                                digit

const LEAGUE_SEED := 4301
const LEAGUE_TEAMS := LeagueRules.MIN_TEAMS
const SAVES_PARENT := "app_userdata"    # the engine's folder of every game's saves: nothing under one is ever written to

var _out := ""
var _failed := false


const MADE_BY := 3       # the save version these files stand for


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	var why := refusal(_out)
	if why == "":
		why = too_new()
	if why != "":
		print(why)
		quit(1)
		return
	_out = full_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_under_playbook()
	_clash_playbook()
	_franchise()
	_legacy_resolve()
	print("RESULT: %s" % ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)


## Why this build may not write these files at all, or "" when it may. They
## stand for version 3 saves, so only a build that still writes version 3 can
## make them.
static func too_new() -> String:
	if CustomPlaybook.VERSION != MADE_BY or Franchise.VERSION != MADE_BY:
		return "These files stand for version %d saves, and this build writes playbook version %d and franchise version %d. Use the build that made such saves." % [
				MADE_BY, CustomPlaybook.VERSION, Franchise.VERSION]
	return ""


## Why nothing may be written to `out`, or "" when it may be. The game's own
## save folder is refused whichever way it is spelled: as user://, as the
## full path of that folder, or as a path that only ends up there.
static func refusal(out: String) -> String:
	if out == "":
		return "Say where to write them: -- --out=DIR (a folder of your own, never the game's save folder)"
	var folder := full_path(out)
	var saves := full_path("user://")
	if out.begins_with("user://") or folder == saves or folder.begins_with(saves + "/") or SAVES_PARENT in folder.split("/"):
		return "%s is where the game keeps its saves. Give a folder of your own: -- --out=DIR" % folder
	return ""


## A folder's whole path from the root, with no "..", no doubled or trailing
## slash, and a path that is not whole counted from the folder this was run in.
static func full_path(folder: String) -> String:
	var path := ProjectSettings.globalize_path(folder)
	if path.is_relative_path():
		var here := DirAccess.open(".")
		if here != null:
			path = here.get_current_dir().path_join(path)
	return path.simplify_path()


## Records a save that was refused. `err` is what the save call returned.
func _must(err: String, what: String) -> void:
	if err != "":
		_failed = true
		print("FAIL %s: %s" % [what, err])


func _fresh(file: String) -> CustomPlaybook:
	var path := _out.path_join(file)
	for p: String in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	return CustomPlaybook.new(path)


## Loads what was just written and checks that all of it comes back.
func _check_book(book: CustomPlaybook) -> void:
	var again := CustomPlaybook.new(book.path)
	again.load_file()
	var same := again.formations.size() == book.formations.size() and again.plays.size() == book.plays.size() \
		and again.schemes.size() == book.schemes.size() and again.def_formations.size() == book.def_formations.size() \
		and again.def_plays.size() == book.def_plays.size()
	if not again.problems.is_empty() or not same:
		_failed = true
		print("FAIL %s does not load back whole: %s" % [book.path.get_file(), again.problems])
	for p: PlayData in again.play_data():
		if not p.validate().is_empty():
			_failed = true
			print("FAIL %s: %s" % [p.name, p.validate()])
	for d: DefPlayData in again.def_play_data():
		if not d.validate().is_empty():
			_failed = true
			print("FAIL %s: %s" % [d.name, d.validate()])
	print("%s: %d formations, %d plays, %d schemes, %d defensive formations, %d defensive plays" % [
		book.path.get_file(), again.formations.size(), again.plays.size(), again.schemes.size(),
		again.def_formations.size(), again.def_plays.size()])


static func _moved(base: Dictionary, moves: Dictionary) -> Dictionary:
	var f := base.duplicate()
	for role: String in moves:
		f[role] = moves[role]
	return f


static func _routes(over: Dictionary = {}) -> Dictionary:
	var r := {"X": "slant", "H": "drag", "Z": "curl", "Y": "in_5", "RB": "flat_right"}
	r.merge(over, true)
	return r


## Every defender's job: the front four rush and `over` says what the rest do.
static func _jobs(over: Dictionary) -> Dictionary:
	var j := {}
	for role: String in FC.DEF_ROLES:
		j[role] = DefAssign.RUSH if role in FC.DL_ROLES else "hook_mid"
	j.merge(over, true)
	return j


## A run from a built-in blocking scheme.
static func _run(scheme: String, f: Dictionary, type: String, track: String, gap: int, option: Dictionary = {}, routes: Dictionary = {}, motion: Dictionary = {}) -> Dictionary:
	var spec := RunPlays.empty_spec()
	spec["run"] = {"type": type, "carrier": "RB", "track": track, "gap": gap}
	spec["option"] = option
	spec["routes"] = routes
	spec["motion"] = motion
	spec["blocks"] = RunPlays.scheme(scheme, spec, f)
	return spec


# ------------------------------------------------------------------ playbooks

## A 4-3 Under as somebody would draw it: the strong end head up on the
## tackle, a nose in the strong A gap, and the Sam up on the line outside the
## tight end.
static func _under_front() -> Dictionary:
	return _moved(DefFormations.base(), {
		"DE1": Vector2(-4.4, 0.9), "DT1": Vector2(-2.0, 0.9), "DT2": Vector2(0.8, 0.9), "DE2": Vector2(3.3, 0.9),
		"WLB": Vector2(-2.6, 4.6), "MLB": Vector2(1.6, 4.6), "SLB": Vector2(5.0, 1.0),
	})


func _under_playbook() -> void:
	var book := _fresh("playbook_v3_under.json")
	var under := _under_front()
	_must(book.save_def_formation("4-3 Under", under), "4-3 Under")
	_must(book.save_def_play("4-3 Under Cover 2", "4-3 Under", under, _jobs({
		"WLB": "man_RB", "MLB": "hook_mid_short", "SLB": "man_Y",
		"CB1": "flat_left", "CB2": "flat_right", "FS": "deep_half_left", "SS": "deep_half_right",
	})), "4-3 Under Cover 2")
	_must(book.save_def_play("4-3 Under Tampa 2", "4-3 Under", _moved(under, {"MLB": Vector2(1.0, 5.6)}), _jobs({
		"WLB": "vhook_left", "MLB": "deep_mid_hole", "SLB": "vhook_right",
		"CB1": "flat_left", "CB2": "flat_right", "FS": "deep_half_left", "SS": "deep_half_right",
	})), "4-3 Under Tampa 2")
	_must(book.save_def_play("4-3 Under Cover 3", "4-3 Under", _moved(under, {"FS": Vector2(0.0, 14.5), "SS": Vector2(9.0, 7.0)}), _jobs({
		"WLB": "hook_left", "MLB": "hook_mid", "SLB": "flat_right",
		"CB1": "deep_third_left", "CB2": "deep_third_right", "FS": "deep_third_mid", "SS": "man_Y",
	})), "4-3 Under Cover 3")

	var nickel := _moved(DefFormations.base(), {
		"WLB": Vector2(-2.4, 4.6), "MLB": Vector2(2.4, 4.6), "SLB": Vector2(-9.0, 5.0), "SS": Vector2(7.0, 9.0), "FS": Vector2(0.0, 14.0),
	})
	_must(book.save_def_formation("Big Nickel", nickel), "Big Nickel")
	_must(book.save_def_play("Big Nickel Fire", "Big Nickel", nickel, _jobs({
		"WLB": "man_RB", "MLB": "rush", "SLB": "man_H",
		"CB1": "man_X", "CB2": "man_Z", "FS": "deep_third_mid", "SS": "man_Y",
	})), "Big Nickel Fire")

	var gun := Formations.shotgun()
	var trips := _moved(gun, {"H": Vector2(13, -1.6), "Z": Vector2(18, -1.6), "Y": Vector2(4.3, -0.7)})
	_must(book.save_formation("Trips Right", trips), "Trips Right")
	_must(book.save_play("Trips Flood", "Trips Right", trips, _routes({"X": "comeback"}), "", {"role": "H", "kind": "short", "x": 9.0}), "Trips Flood")
	var counter := _run("counter", trips, "handoff", "counter", -3)
	_must(book.save_run("Trips Counter", "Trips Right", trips, counter), "Trips Counter")
	var read := _run("inside_zone", trips, "handoff", "zone", -1, {"kind": "handoff", "read": "edge_right", "pitch": ""})
	_must(book.save_run("Trips Read", "Trips Right", trips, read), "Trips Read")
	var rpo := _run("inside_zone", trips, "handoff", "zone", -1, {"kind": "rpo", "read": "backer_right", "pitch": ""}, {"Z": "slant", "H": "bubble"})
	_must(book.save_run("Trips RPO", "Trips Right", trips, rpo), "Trips RPO")
	_must(book.save_scheme("My Blocks", counter["blocks"], -1), "My Blocks")

	# Plays kept under the formations everybody has.
	_must(book.save_play("Gun Mesh", "Shotgun", gun, _routes({"H": "drag", "Y": "drag", "Z": "corner"})), "Gun Mesh")
	var keeper := _run("inside_zone", gun, "handoff", "zone", 1, {"kind": "rpo_keep", "read": "edge_left", "pitch": ""}, {"Z": "slant", "Y": "flat"}, {"role": "H", "kind": "short", "x": -6.0})
	_must(book.save_run("Gun Keeper", "Shotgun", gun, keeper), "Gun Keeper")
	var single := Formations.singleback()
	_must(book.save_run("Single Iso", "Singleback", single, _run("iso", single, "handoff", "dive", 2)), "Single Iso")
	# "Drive" is in everybody's playbook now, so a new play cannot take the
	# name. One saved before that still loads and can be saved again under it,
	# which is how such a file comes to exist: write it under another name,
	# change the name in the file, then load it and let the game save it.
	_must(book.save_play("Drive Mine", "Shotgun", gun, _routes({"X": "comeback"})), "Drive (first saved under another name)")
	var text := FileAccess.get_file_as_string(book.path)
	if text.count("\"Drive Mine\"") != 1:
		_must("the stand-in name is not in the file once", "Drive")
	var f := FileAccess.open(book.path, FileAccess.WRITE)
	f.store_string(text.replace("\"Drive Mine\"", "\"Drive\""))
	f.close()
	var renamed := CustomPlaybook.new(book.path)
	renamed.load_file()
	if not renamed.problems.is_empty():
		_must(str(renamed.problems), "Drive")
	_must(renamed.save_play("Drive", "Shotgun", gun, _routes({"X": "comeback"}), "Drive"), "Drive")
	_check_book(renamed)
	if CustomPlaybook.find(renamed.plays, "Drive") < 0:
		_must("it is not in the playbook", "Drive")


func _clash_playbook() -> void:
	var book := _fresh("playbook_v3_clash.json")
	var base := DefFormations.base()

	var over := _moved(base, {
		"DT1": Vector2(-0.8, 0.9), "DT2": Vector2(2.0, 0.9), "DE2": Vector2(5.2, 0.9),
		"WLB": Vector2(-3.4, 4.6), "MLB": Vector2(0.6, 4.8), "SLB": Vector2(4.4, 4.2),
	})
	_must(book.save_def_formation("4-3 Over", over), "4-3 Over")
	_must(book.save_def_play("Sam Fire Zone", "4-3 Over", over, _jobs({
		"DE1": "vhook_left", "SLB": "rush", "MLB": "rush", "WLB": "hook_mid_short", "SS": "vhook_right",
		"CB1": "deep_third_left", "CB2": "deep_third_right", "FS": "deep_third_mid",
	})), "Sam Fire Zone")

	var nickel := _moved(base, {
		"DE2": Vector2(3.4, 0.9), "WLB": Vector2(-2.2, 4.6), "MLB": Vector2(2.2, 4.6), "SLB": Vector2(-9.0, 5.0),
		"FS": Vector2(-8.0, 13.0), "SS": Vector2(8.0, 13.0),
	})
	_must(book.save_def_formation("Nickel 4-2-5", nickel), "Nickel 4-2-5")
	_must(book.save_def_play("Nickel Fire", "Nickel 4-2-5", nickel, _jobs({
		"SLB": "rush", "WLB": "man_RB", "MLB": "hook_mid_short",
		"CB1": "man_X", "CB2": "man_Z", "FS": "man_H", "SS": "man_Y",
	})), "Nickel Fire")

	var bear := _moved(base, {
		"DE1": Vector2(-3.4, 0.9), "DT1": Vector2(-2.0, 0.9), "DT2": Vector2(0.0, 0.9), "DE2": Vector2(2.0, 0.9),
		"WLB": Vector2(5.3, 1.0), "MLB": Vector2(-0.8, 4.4), "SLB": Vector2(3.9, 1.0),
		"SS": Vector2(-2.8, 4.5), "FS": Vector2(0.0, 12.0), "CB1": Vector2(-18.0, 2.5), "CB2": Vector2(18.0, 2.5),
	})
	_must(book.save_def_formation("Bear 46", bear), "Bear 46")
	_must(book.save_def_play("Bear Zero", "Bear 46", bear, _jobs({
		"WLB": "rush", "SLB": "rush", "MLB": "man_RB",
		"CB1": "man_X", "CB2": "man_Z", "FS": "man_H", "SS": "man_Y",
	})), "Bear Zero")

	var under := _under_front()
	_must(book.save_def_formation("Under Front", under), "Under Front")
	_must(book.save_def_play("Tex Cover 1", "Under Front", under, _jobs({
		"WLB": "man_H", "MLB": "man_RB", "SLB": "man_Y",
		"CB1": "man_X", "CB2": "man_Z", "FS": "deep_third_mid", "SS": "hook_mid_short",
	})), "Tex Cover 1")
	# One kept under a formation everybody has, the way a person saves a call
	# of his own from the built-in Prevent.
	var prevent := DefFormations.prevent()
	_must(book.save_def_play("Prevent Quarters", "Prevent", prevent, _jobs({
		"DT2": "hook_mid_short", "WLB": "flat_left", "MLB": "hook_mid", "SLB": "flat_right",
		"CB1": "deep_third_left", "CB2": "deep_third_right", "FS": "deep_half_left", "SS": "deep_half_right",
	})), "Prevent Quarters")

	var single := Formations.singleback()
	var gun := Formations.shotgun()
	var wing := _moved(single, {"H": Vector2(5.6, -1.6), "Z": Vector2(17.0, -0.7), "Y": Vector2(-4.3, -0.7), "X": Vector2(-18.0, -1.6)})
	_must(book.save_formation("Heavy Wing", wing), "Heavy Wing")
	_must(book.save_run("Counter", "Heavy Wing", wing, _run("counter", wing, "handoff", "counter", 3)), "Counter")
	_must(book.save_run("Trap", "Heavy Wing", wing, _run("trap", wing, "handoff", "dive", -1)), "Trap")
	_must(book.save_run("Power", "Singleback", single, _run("power", single, "handoff", "dive", 3)), "Power")
	_must(book.save_run("Draw", "Shotgun", gun, _run("draw", gun, "draw", "dive", 1)), "Draw")
	_must(book.save_play("RB Screen", "Shotgun", gun, _routes({"X": "go", "H": "go", "Z": "go", "Y": "drag", "RB": "swing_right"})), "RB Screen")
	_must(book.save_scheme("My Trap", _run("trap", wing, "handoff", "dive", -1)["blocks"], -1), "My Trap")
	_check_book(book)


# ------------------------------------------------------------------ franchise

func _franchise() -> void:
	var path := _out.path_join("franchise_v3.json")
	var f := Franchise.create("Fixture League", LEAGUE_TEAMS, LEAGUE_SEED)
	var ok := f.begin_fantasy_draft()
	f.draft_finish()
	ok = ok and f.start_season()
	f.sim_season()
	f.sim_playoffs()
	ok = ok and f.begin_rookie_draft()
	f.draft_finish()
	f.auto_manage()
	ok = ok and f.finish_cuts()
	if f.schedule_stale():
		f.make_schedule()
	ok = ok and f.start_season()
	f.sim_week()
	f.sim_week()
	f.path = path
	ok = ok and f.save()
	var back := Franchise.load_file(path) if ok else null
	if back == null:
		_failed = true
		print("FAIL the league was not saved or does not load (season %d, phase %d)" % [f.season, f.phase])
		return
	var table := {}
	for p: PlayerData in everybody(back):
		var r: Array[int] = []
		for key: String in PlayerData.RATINGS:
			r.append(p.get(key))
		table[str(p.id)] = {"ovr": p.ovr, "potential": p.potential, "pos": p.pos, "r": r}
	_write_json("franchise_v3_overalls.json", table)
	print("franchise_v3.json: %d teams, season %d, week %d, %d players" % [back.teams.size(), back.season, back.week + 1, table.size()])


## Every player a league holds, whoever he belongs to.
static func everybody(f: Franchise) -> Array[PlayerData]:
	var out: Array[PlayerData] = []
	for t: FranchiseTeam in f.teams:
		out.append_array(t.players)
	out.append_array(f.free_agents)
	if f.draft != null:
		for p: PlayerData in f.draft.pool:
			if not out.has(p):
				out.append(p)
	return out


# ------------------------------------------------------------------ alignment

func _legacy_resolve() -> void:
	var table := resolve_table()
	# Every spot has to read back from its text as the very number it was.
	for d: DefPlayData in DefensePlaybook.for_people():
		for p: PlayData in OffensePlaybook.for_people():
			var spots := d.resolve(p)
			var row: Dictionary = table[resolve_key(d, p, false)]
			for role: String in FC.DEF_ROLES:
				if spot_from(row[role]) != spots[role]:
					_must("%s does not read back as %s" % [row[role], spots[role]], "legacy_resolve.json")
	_write_json("legacy_resolve.json", table)
	print("legacy_resolve.json: %d line-ups" % table.size())


## Where each built-in call puts its eleven against each built-in play:
## "formation/call|formation/play|called or mirrored" -> role -> "x,y".
static func resolve_table() -> Dictionary:
	var out := {}
	for d: DefPlayData in DefensePlaybook.for_people():
		for p: PlayData in OffensePlaybook.for_people():
			out[resolve_key(d, p, false)] = spots_text(d.resolve(p))
			out[resolve_key(d, p, true)] = spots_text(d.mirrored().resolve(p.mirrored()))
	return out


static func resolve_key(d: DefPlayData, p: PlayData, mirrored: bool) -> String:
	return "%s/%s|%s/%s|%s" % [d.formation, d.name, p.formation, p.name, "mirrored" if mirrored else "called"]


## Each defender's spot as text.
static func spots_text(spots: Dictionary) -> Dictionary:
	var out := {}
	for role: String in FC.DEF_ROLES:
		out[role] = spot_text(spots[role])
	return out


## A spot as "x,y", each number written with every digit it takes to tell it
## from the numbers either side of it, so that a spot that has moved at all
## reads differently. Adding nothing takes the minus sign off a zero.
static func spot_text(v: Vector2) -> String:
	return "%s,%s" % [var_to_str(v.x + 0.0), var_to_str(v.y + 0.0)]


## The spot such a text stands for.
static func spot_from(text: String) -> Vector2:
	var xy := text.split(",")
	return Vector2(xy[0].to_float(), xy[1].to_float()) if xy.size() == 2 else Vector2.INF


func _write_json(file: String, data: Dictionary) -> void:
	var f := FileAccess.open(_out.path_join(file), FileAccess.WRITE)
	if f == null:
		_failed = true
		print("FAIL could not write %s" % file)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
