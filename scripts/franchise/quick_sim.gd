class_name QuickSim
extends RefCounted
## Decides a game in an instant from the two line-ups, for every game nobody
## plays by hand. It goes drive by drive: each one ends in a touchdown, a
## field goal try, a turnover or a punt, with the odds leaning toward the
## better offense or the better defense.
##
## The numbers are set to match what the real match engine produces (see
## tests/sim_games.gd), so simulated scores sit beside played ones.

static var DRIVES_AT_FIVE_MINUTES := 11.0  # per team, with five-minute quarters
static var TD_BASE := 0.31
static var FG_TRY := 0.11
static var TURNOVER_BASE := 0.21
static var HOME_EDGE := 0.12
static var TWO_POINT_RATE := 0.05


## `home` and `away` are role -> PlayerData line-ups.
## Returns {"hs", "as", "ot", "home": {"yards", "turnovers"}, "away": {...}}.
static func play(home: Dictionary, away: Dictionary, quarter_len: float, overtime: bool, must_have_winner: bool, rng: RandomNumberGenerator) -> Dictionary:
	var units := [Ratings.units(home), Ratings.units(away)]
	var score := [0, 0]
	var yards := [0, 0]
	var turnovers := [0, 0]
	var each := maxi(3, int(round(DRIVES_AT_FIVE_MINUTES * quarter_len / 300.0)) + rng.randi_range(-1, 1))
	var first := rng.randi() % 2
	for d in each * 2:
		var o := (first + d) % 2
		_drive(o, units, score, yards, turnovers, rng)
	var ot := false
	if score[0] == score[1] and (overtime or must_have_winner):
		ot = true
		# Sudden death: first score wins. One period unless there must be a winner.
		var limit := 400 if must_have_winner else 6
		var start := rng.randi() % 2
		for d in limit:
			_drive((start + d) % 2, units, score, yards, turnovers, rng)
			if score[0] != score[1]:
				break
		if score[0] == score[1] and must_have_winner:
			score[rng.randi() % 2] += 3
	return {
		"hs": score[0], "as": score[1], "ot": ot,
		"home": {"yards": yards[0], "turnovers": turnovers[0]},
		"away": {"yards": yards[1], "turnovers": turnovers[1]},
	}


static func _drive(o: int, units: Array, score: Array, yards: Array, turnovers: Array, rng: RandomNumberGenerator) -> void:
	var off: Dictionary = units[o]
	var def: Dictionary = units[1 - o]
	var edge := (float(off["offense"]) - float(def["defense"])) / 10.0 + (HOME_EDGE if o == 0 else -HOME_EDGE)
	var p_td := clampf(TD_BASE + 0.11 * edge, 0.06, 0.62)
	var p_fg := clampf(FG_TRY + 0.01 * edge, 0.05, 0.18)
	var p_to := clampf(TURNOVER_BASE - 0.05 * edge, 0.05, 0.38)
	var kick := float(off["kick"])
	var r := rng.randf()
	if r < p_td:
		yards[o] += rng.randi_range(45, 80)
		score[o] += 6
		if rng.randf() < TWO_POINT_RATE:
			if rng.randf() < 0.45:
				score[o] += 2
		elif rng.randf() < clampf(0.90 + (kick - 70.0) * 0.004, 0.75, 0.995):
			score[o] += 1
	elif r < p_td + p_fg:
		yards[o] += rng.randi_range(25, 55)
		if rng.randf() < clampf(0.74 + (kick - 70.0) * 0.009, 0.45, 0.97):
			score[o] += 3
	elif r < p_td + p_fg + p_to:
		yards[o] += rng.randi_range(0, 40)
		turnovers[o] += 1
		# Now and then it comes straight back.
		if rng.randf() < 0.07:
			score[1 - o] += 7
	else:
		yards[o] += rng.randi_range(-5, 30)
