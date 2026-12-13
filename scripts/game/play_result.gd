class_name PlayResult
extends RefCounted
## What happened on one play.

var play_name := ""
var play_kind := "pass"   # what was called: "run", "pass", "punt", "field_goal" or "pat"
# "run", "complete", "incomplete", "sack", "interception", "punt", "field_goal", "pat"
var type := "run"
var how := "tackle"       # "tackle", "oob", "td", "incomplete", "interception", "kick"
var end_yards := 0.0      # yards from own goal where the ball is next spotted
var end_x := 0.0
var gain := 0.0
var down := 1
var to_go := 10.0
var start_yards := 0.0
var outcome := ""         # filled in by Drive.apply
var good := false         # kicks: through the uprights
var kick_dist := 0.0      # kicks: yards the ball had to travel (or did, for a punt)
var points := 0           # points this play put on the board, filled in by GameState
var returned := false     # interception: the defender got to run with it
var return_yards := 0.0   # interception: yards gained on the return
var return_end := 0.0     # interception: where the return ended, in the offense's yards


func summary() -> String:
	var g := int(floor(absf(gain) + 0.5))
	match type:
		"incomplete":
			return "%s: incomplete" % play_name
		"interception":
			if how == "td":
				return "%s: intercepted, returned for a touchdown" % play_name
			return "%s: intercepted" % play_name
		"punt":
			return "Punt: %d yards" % int(floor(kick_dist + 0.5))
		"field_goal":
			return "%d-yard field goal: %s" % [int(floor(kick_dist + 0.5)), "good" if good else "no good"]
		"pat":
			return "Extra point: %s" % ("good" if good else "no good")
		"sack":
			return "%s: sacked, loss of %d" % [play_name, g]
	var what := "pass" if type == "complete" else "run"
	if outcome == "touchdown":
		return "%s: %d-yard touchdown %s" % [play_name, g, what]
	if g == 0:
		return "%s: %s for no gain" % [play_name, what]
	if gain < 0.0:
		return "%s: %s, loss of %d" % [play_name, what, g]
	return "%s: %s for %d" % [play_name, what, g]
