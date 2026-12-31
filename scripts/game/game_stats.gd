class_name GameStats
extends RefCounted
## What everybody has done so far in a game, added up play by play for the
## stats page. Nothing on the field reads any of it back.
##
## Tries after touchdowns count for no yards and no attempts, only for the kick.
## Every play counts in whole yards, or the parts would not add up to the total.
## Yards lost on sacks come off the passing yards, as the league counts them.

## One of these for each team.
const TEAM := {
	"pass_yards": 0.0, "rush_yards": 0.0, "plays": 0, "first_downs": 0, "thirds": 0, "thirds_made": 0,
	"turnovers": 0, "sacks": 0, "punts": 0, "punt_yards": 0.0,
}
## And one for each man who has done something.
const MAN := {
	"att": 0, "comp": 0, "pass_yards": 0.0, "pass_td": 0, "pass_int": 0,
	"rush": 0, "rush_yards": 0.0, "rush_td": 0,
	"rec": 0, "rec_yards": 0.0, "rec_td": 0,
	"tackles": 0, "sacks": 0, "int": 0, "int_yards": 0.0,
	"fg": 0, "fg_att": 0, "fg_long": 0.0, "pat": 0, "pat_att": 0,
	"punts": 0, "punt_yards": 0.0,
}

var team: Array[Dictionary] = [TEAM.duplicate(), TEAM.duplicate()]
var men: Array[Dictionary] = [{}, {}]      # PlayerData -> his line, for each team


func total_yards(side: int) -> float:
	return float(team[side]["pass_yards"]) + float(team[side]["rush_yards"])


## The men of a team with something in `key`, the most in `by` first.
func leaders(side: int, key: String, by: String) -> Array[PlayerData]:
	var out: Array[PlayerData] = []
	for p: PlayerData in men[side]:
		if men[side][p][key] > 0:
			out.append(p)
	out.sort_custom(func(a: PlayerData, b: PlayerData) -> bool:
		var x := float(men[side][a][by])
		var y := float(men[side][b][by])
		return x > y if x != y else a.number < b.number)
	return out


func line(side: int, p: PlayerData) -> Dictionary:
	if not men[side].has(p):
		men[side][p] = MAN.duplicate()
	return men[side][p]


## A play is over. `off` is the index of the team that had the ball when it was
## snapped, `had_it` whoever has it now, `tackler` who got him down. Any of the
## men may be null.
func record(res: PlayResult, off: int, passer: PlayerData, had_it: PlayerData, tackler: PlayerData, kicker: PlayerData) -> void:
	var def := 1 - off
	var gain := roundf(res.gain)
	var kick := roundf(res.kick_dist)
	if res.outcome in ["try_good", "try_failed"]:
		if res.type == "pat" and kicker != null:
			_add(off, kicker, "pat_att")
			_add(off, kicker, "pat", 1 if res.good else 0)
		return
	var ours := team[off]
	if res.type in ["run", "complete", "incomplete", "sack", "interception"]:
		ours["plays"] += 1
		if res.down == 3:
			ours["thirds"] += 1
			if res.outcome in ["first_down", "touchdown"]:
				ours["thirds_made"] += 1
		if res.outcome in ["first_down", "touchdown"]:
			ours["first_downs"] += 1
	var scored := 1 if res.outcome == "touchdown" else 0
	match res.type:
		"run" when not res.kneeled:      # a knee is nobody's carry and nobody's yards
			ours["rush_yards"] += gain
			_add(off, had_it, "rush")
			_add(off, had_it, "rush_yards", gain)
			_add(off, had_it, "rush_td", scored)
		"complete":
			ours["pass_yards"] += gain
			_add(off, passer, "att")
			_add(off, passer, "comp")
			_add(off, passer, "pass_yards", gain)
			_add(off, passer, "pass_td", scored)
			_add(off, had_it, "rec")
			_add(off, had_it, "rec_yards", gain)
			_add(off, had_it, "rec_td", scored)
		"incomplete":
			_add(off, passer, "att")
		"sack":
			ours["pass_yards"] += gain
			team[def]["sacks"] += 1
			_add(def, tackler, "sacks")
		"interception":
			ours["turnovers"] += 1
			_add(off, passer, "att")
			_add(off, passer, "pass_int")
			_add(def, had_it, "int")
			_add(def, had_it, "int_yards", roundf(res.return_yards))
		"field_goal":
			_add(off, kicker, "fg_att")
			if res.good:
				_add(off, kicker, "fg")
				if kicker != null:
					var his := line(off, kicker)
					his["fg_long"] = maxf(his["fg_long"], kick)
		"punt":
			ours["punts"] += 1
			ours["punt_yards"] += kick
			_add(off, kicker, "punts")
			_add(off, kicker, "punt_yards", kick)
	if res.type in ["run", "complete", "sack"] and not res.kneeled:
		_add(def, tackler, "tackles")


func _add(side: int, p: PlayerData, key: String, much: Variant = 1) -> void:
	if p != null:
		line(side, p)[key] += much
