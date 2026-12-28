class_name DrillRep
extends RefCounted
## What came of one repetition of a drill.

var won := false
var half := false            # neither won nor lost: worth half
var points := 0              # 0 to 100
var title := ""              # what happened, in a word or two
var why := ""                # and why, in one short sentence
var stats := {}              # name -> float, for the averages at the end of the set
var early := false           # he went before he was allowed to: it counts for nothing


static func win(p_points: float, p_title: String, p_why: String, p_stats: Dictionary = {}) -> DrillRep:
	return _make(true, p_points, p_title, p_why, p_stats)


static func loss(p_points: float, p_title: String, p_why: String, p_stats: Dictionary = {}) -> DrillRep:
	return _make(false, p_points, p_title, p_why, p_stats)


## Half of what a rep can be worth, whatever else happened.
static func split(p_title: String, p_why: String, p_stats: Dictionary = {}) -> DrillRep:
	var r := _make(false, 50.0, p_title, p_why, p_stats)
	r.half = true
	return r


static func _make(p_won: bool, p_points: float, p_title: String, p_why: String, p_stats: Dictionary) -> DrillRep:
	var r := DrillRep.new()
	r.won = p_won
	r.points = clampi(int(round(p_points)), 0, 100)
	r.title = p_title
	r.why = p_why
	r.stats = p_stats
	return r
