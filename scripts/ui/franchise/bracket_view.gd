class_name BracketView
extends Control
## Draws one playoff bracket: a column per round, a box per game, and in a
## fixed bracket the lines that show who meets whom next. A team that came
## back through the rescue rule is marked R in place of its seed.

const COL_W := 196.0
const BOX_W := 168.0
const BOX_H := 46.0
const ROW_H := 60.0
const TOP := 28.0

var bracket: Bracket
var teams := {}                  # team id -> FranchiseTeam
var mine := -1


func show_bracket(b: Bracket, by_id: Dictionary, user_team: int) -> void:
	bracket = b
	teams = by_id
	mine = user_team
	var first: int = (b.rounds[0] as Array).size()
	custom_minimum_size = Vector2(COL_W * float(_columns()), TOP + ROW_H * float(maxi(first, 1)) + 8.0)
	queue_redraw()


func _centre(round_index: int, game: int, games: int) -> Vector2:
	var first: int = (bracket.rounds[0] as Array).size()
	var height := ROW_H * float(maxi(first, 1))
	return Vector2(COL_W * float(round_index) + BOX_W * 0.5, TOP + height * (float(game) + 0.5) / float(games))


func _columns() -> int:
	return bracket.round_sizes().size()


func _draw() -> void:
	if bracket == null:
		return
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, 16), bracket.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FrUI.SOFT)
	var sizes := bracket.round_sizes()
	for r in sizes.size():
		var games := sizes[r]
		var known: Array = bracket.rounds[r] if r < bracket.rounds.size() else []
		# Lines only where the winners of neighbouring games are sure to meet.
		var joined := not bracket.reseed and r + 1 < sizes.size() and games > 1 and games % 2 == 0
		for i in games:
			var c := _centre(r, i, games)
			var rect := Rect2(c - Vector2(BOX_W, BOX_H) * 0.5, Vector2(BOX_W, BOX_H))
			draw_rect(rect, Color(Look.RAISED, 0.8))
			draw_rect(rect, Look.LINE, false, 1.0)
			if joined:
				var to := _centre(r + 1, i / 2, sizes[r + 1])
				var mid := (c.x + BOX_W * 0.5 + to.x - BOX_W * 0.5) * 0.5
				var line := Look.LINE
				draw_line(Vector2(c.x + BOX_W * 0.5, c.y), Vector2(mid, c.y), line, 1.0)
				draw_line(Vector2(mid, c.y), Vector2(mid, to.y), line, 1.0)
				draw_line(Vector2(mid, to.y), Vector2(to.x - BOX_W * 0.5, to.y), line, 1.0)
			if i < known.size():
				var g: Dictionary = known[i]
				_side(font, rect.position + Vector2(6, 18), g, "a", r)
				_side(font, rect.position + Vector2(6, 38), g, "b", r)


func _side(font: Font, at: Vector2, g: Dictionary, which: String, round_index: int) -> void:
	var seed_index := int(g[which])
	if seed_index < 0:
		draw_string(font, at, "bye", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FrUI.DIM)
		return
	var id := bracket.team(seed_index)
	var t: FranchiseTeam = teams.get(id)
	var won := bool(g["done"]) and int(g["win"]) == seed_index
	var lost := bool(g["done"]) and int(g["win"]) != seed_index
	var color := Color.WHITE
	if lost:
		color = FrUI.DIM
	elif id == mine:
		color = FrUI.GOLD
	if t != null:
		var chip := Rect2(at + Vector2(0, -11), Vector2(6, 13))
		draw_rect(chip, t.primary)
		draw_rect(chip, FrUI.SWATCH_EDGE, false, 1.0)
	var place := "R" if bracket.came_back(seed_index, round_index) else str(seed_index + 1)
	draw_string(font, at + Vector2(10, 0), "%s  %s" % [place, t.abbr if t != null else "?"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
	var score := int(g["sa" if which == "a" else "sb"])
	if score >= 0:
		draw_string(font, at + Vector2(BOX_W - 44, 0), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, FrUI.GOLD if won else color)
