class_name RatingsOverlay
extends Control
## Everybody's ratings before the snap, while the passer holds the ratings
## button: each player's overall, and beside it in smaller text the three
## ratings that matter most to him on the play that has been called.
##
## The offense's labels hang below its men and the defense's sit above theirs.
## The lines stand closer together than a label is wide, so labels are moved
## apart (see `arrange`) and joined back to their men with a thin line.

## What each group shows on a pass and on a run.
const PASS := {
	"QB": ["speed", "throw_power", "throw_acc"],
	"RB": ["speed", "route_running", "catching"],
	"WR": ["speed", "route_running", "catching"],
	"TE": ["speed", "route_running", "catching"],
	"OL": ["strength", "pass_block", "footwork"],
	"DL": ["strength", "pass_rush", "footwork"],
	"LB": ["speed", "man_coverage", "zone_coverage"],
	"DB": ["speed", "man_coverage", "zone_coverage"],
}
const RUN := {
	"QB": ["speed", "throw_power", "throw_acc"],
	"RB": ["speed", "agility", "break_tackle"],
	"WR": ["speed", "strength", "run_block"],
	"TE": ["speed", "strength", "run_block"],
	"OL": ["strength", "run_block", "footwork"],
	"DL": ["strength", "tackle", "footwork"],
	"LB": ["speed", "strength", "tackle"],
	"DB": ["speed", "strength", "tackle"],
}
const GROUP := {
	"QB": "QB", "RB": "RB", "WR": "WR", "TE": "TE", "OT": "OL", "OG": "OL", "C": "OL",
	"DE": "DL", "DT": "DL", "LB": "LB", "CB": "DB", "S": "DB",
}
const SHORT := {
	"speed": "SPD", "route_running": "RTE", "catching": "CTH", "strength": "STR", "pass_block": "PBK",
	"run_block": "RBK", "footwork": "FTW", "pass_rush": "PRS", "man_coverage": "MAN", "zone_coverage": "ZON",
	"agility": "AGI", "break_tackle": "BTK", "tackle": "TCK", "throw_power": "POW", "throw_acc": "ACC",
}

const BIG := 22                  # font sizes: the overall, and the ratings beside it
const SMALL := 12
const LINE := 13.0
const BOX := Vector2(84.0, 43.0)
const BOX_PLAIN := Vector2(38.0, 30.0)   # an overall with nothing beside it
const GAP := 3.0                 # clear space around a label
const TOP := 84.0                # below the score
const BOTTOM := 44.0             # above the hints
const BACK := Color(Look.NAVY, 0.90)

var game: FootballMatch
var camera: Camera3D

static var _spots: Array[Vector2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


## The position he is judged as, on this play.
static func position_of(p: Player) -> String:
	if Ratings.ROLE_POS.get(p.data.pos, p.data.pos) == "K":
		return "K"               # he stands in the quarterback's place to kick
	if p.data.pos in Personnel.BENCH or p.data.pos in DefPersonnel.BENCH or (p.visiting and Ratings.WEIGHTS.has(p.data.pos)) or (p.is_offense and p.home_role in Formations.ELIGIBLE and Ratings.WEIGHTS.has(p.data.pos)):
		return Ratings.ROLE_POS.get(p.data.pos, p.data.pos)     # a man of another position, on for this play
	return Ratings.ROLE_POS[p.home_role if p.home_role != "" else p.role]


## {"ovr": his overall, "lines": [[short name, rating], ...]}.
static func content(p: Player, play: PlayData) -> Dictionary:
	var pos := position_of(p)
	var lines: Array = []
	if play.unit == "":
		var table: Dictionary = PASS if play.can_throw() else RUN
		if play.kind == "rpo" and GROUP[pos] in ["OL", "DL"]:
			table = RUN              # the lines are playing a run whatever happens
		for key: String in table[GROUP[pos]]:
			lines.append([SHORT[key], int(p.data.get(key))])
	return {"ovr": Ratings.overall(p.data, pos), "lines": lines}


## Places labels without overlaps. `men` is a list of {"feet": his feet on the
## screen, "head": the top of his head, "up": label above him rather than
## below, "size": its size, "row": the name of the line he is in, or ""}, and
## `area` is the part of the screen to stay in. Returns a Rect2 for each.
##
## The men of a line get a row in the order they stand. After that the ones
## nearest the middle keep the best places, and a label only covers a player
## when there is nowhere else near.
static func arrange(men: Array, area: Rect2) -> Array[Rect2]:
	var bodies: Array[Rect2] = []
	var order: Array[int] = []
	var middle := 0.0
	for i in men.size():
		var feet: Vector2 = men[i]["feet"]
		var head: Vector2 = men[i]["head"]
		var w := maxf((feet.y - head.y) * 0.28, 5.0)
		bodies.append(Rect2(head.x - w, head.y, w * 2.0, feet.y - head.y))
		order.append(i)
		middle += feet.x / men.size()
	order.sort_custom(func(a: int, b: int) -> bool:
		var da := absf(men[a]["feet"].x - middle)
		var db := absf(men[b]["feet"].x - middle)
		return da < db if absf(da - db) > 0.5 else a < b)
	var out: Array[Rect2] = []
	out.resize(men.size())
	var placed: Array[Rect2] = []
	for row: String in ["OL", "DL"]:
		var line: Array[int] = []
		for i in men.size():
			if men[i]["row"] == row:
				line.append(i)
		for i: int in _row(men, line, area, out):
			placed.append(out[i])
			order.erase(i)
	for i: int in order:
		var m: Dictionary = men[i]
		var box: Vector2 = m["size"]
		var at: Vector2 = (m["head"] - Vector2(box.x * 0.5, box.y + 4.0)) if m["up"] else (m["feet"] + Vector2(-box.x * 0.5, 4.0))
		var away := -1.0 if m["up"] else 1.0
		var best := Rect2(at, box)
		var found := false
		for clear_of_men: bool in [true, false]:
			for s: Vector2 in _tries():
				var r := Rect2(at + Vector2(s.x, s.y * away), box)
				if not area.encloses(r):
					continue
				if clear_of_men and s.length() > 130.0:
					break
				if _hits(r.grow(GAP), placed) or (clear_of_men and _hits(r, bodies)):
					continue
				best = r
				found = true
				break
			if found:
				break
		out[i] = best
		placed.append(best)
	return out


## Puts the labels of one line of men side by side, each as near its man as the
## others allow. Returns the men placed: nobody, if they are not in a line.
static func _row(men: Array, line: Array[int], area: Rect2, out: Array[Rect2]) -> Array[int]:
	var none: Array[int] = []
	if line.size() < 2:
		return none
	line.sort_custom(func(a: int, b: int) -> bool: return men[a]["feet"].x < men[b]["feet"].x)
	var up: bool = men[line[0]]["up"]
	var box: Vector2 = men[line[0]]["size"]
	var low := -INF
	var high := INF
	for i: int in line:
		low = maxf(low, men[i]["feet"].y)
		high = minf(high, men[i]["head"].y)
	if low - high > (men[line[0]]["feet"].y - men[line[0]]["head"].y) + 20.0:
		return none
	var y := high - 4.0 - box.y if up else low + 4.0
	var pitch := box.x + GAP * 2.0
	# Groups of men whose labels touch, as [number of men, middle]. Two groups
	# that would overlap become one, centred on all of its men.
	var groups: Array = []
	for i: int in line:
		groups.append([1, men[i]["feet"].x])
		while groups.size() > 1:
			var b: Array = groups[-1]
			var a: Array = groups[-2]
			var n: int = a[0] + b[0]
			if b[1] - a[1] >= pitch * n * 0.5:
				break
			groups.pop_back()
			groups[-1] = [n, (a[1] * a[0] + b[1] * b[0]) / n]
	var at := 0
	for g: Array in groups:
		var x: float = g[1] - pitch * g[0] * 0.5 + GAP
		x = clampf(x, area.position.x, area.end.x - pitch * g[0])
		for k in int(g[0]):
			out[line[at]] = Rect2(Vector2(x + pitch * k, y), box)
			at += 1
	return line


static func _hits(r: Rect2, others: Array[Rect2]) -> bool:
	for o: Rect2 in others:
		if r.intersects(o):
			return true
	return false


## Offsets to try, nearest first. Down the screen from a man costs more than
## along it, and back over him costs most.
static func _tries() -> Array[Vector2]:
	if _spots.is_empty():
		for x in range(-250, 251, 10):
			for y in range(-64, 185, 8):
				_spots.append(Vector2(x, y))
		var cost := func(v: Vector2) -> float:
			return absf(v.x) + (v.y * 1.4 if v.y >= 0.0 else -v.y * 2.5)
		_spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			var ca: float = cost.call(a)
			var cb: float = cost.call(b)
			if ca != cb:
				return ca < cb
			return a.x < b.x if a.y == b.y else a.y < b.y)
	return _spots


## Every man on the field with where his label goes, for a screen this size.
## `project` turns a place on the field into one on the screen.
static func plan(g: FootballMatch, project: Callable, screen: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Player in g.offense + g.defense:
		var c := content(p, g.play)
		out.append({
			"player": p, "ovr": c["ovr"], "lines": c["lines"], "up": not p.is_offense,
			# A front with three linemen may stand its fourth man off the ball:
			# he is not one of the line then, and gets a label of his own.
			"row": "OL" if p.role in FC.OL_ROLES else ("DL" if p.role in FC.DL_ROLES and absf(p.position.z - g.los_z) <= RushFront.ON_LINE + 0.25 else ""),
			"feet": project.call(p.position),
			"head": project.call(p.position + Vector3(0, 2.0, 0)),
			"size": BOX if not c["lines"].is_empty() else BOX_PLAIN,
		})
	var rects := arrange(out, Rect2(8.0, TOP, screen.x - 16.0, screen.y - TOP - BOTTOM))
	for i in out.size():
		out[i]["rect"] = rects[i]
	return out


func _draw() -> void:
	if game == null or camera == null or not game.showing_ratings():
		return
	var men := plan(game, camera.unproject_position, size)
	for m: Dictionary in men:
		_leader(m)
	for m: Dictionary in men:
		_label(m)


## A thin line back to a man whose label could not stay beside him.
func _leader(m: Dictionary) -> void:
	var r: Rect2 = m["rect"]
	var from: Vector2 = m["head"] if m["up"] else m["feet"]
	var to := Vector2(clampf(from.x, r.position.x + 4.0, r.end.x - 4.0), clampf(from.y, r.position.y, r.end.y))
	if from.distance_to(to) > 7.0:
		draw_line(from, to, Color(0, 0, 0, 0.7), 3.5, true)
		draw_line(from, to, Color(1, 1, 1, 0.85), 1.5, true)
	draw_circle(from, 2.5, Color.WHITE)


func _label(m: Dictionary) -> void:
	var r: Rect2 = m["rect"]
	var p: Player = m["player"]
	var lines: Array = m["lines"]
	var font := ThemeDB.fallback_font
	draw_rect(r, BACK)
	draw_rect(Rect2(r.position, Vector2(3.0, r.size.y)), p.team.primary)
	draw_rect(r, Color(1, 1, 1, 0.22), false, 1.0)
	var x := r.position.x + 5.0
	draw_string(font, Vector2(x, r.get_center().y + BIG * 0.36), str(m["ovr"]), HORIZONTAL_ALIGNMENT_CENTER, 28.0, BIG, Look.GOLD)
	for i in lines.size():
		var y := r.position.y + 1.0 + LINE * (i + 1)
		draw_string(font, Vector2(x + 30.0, y - 1.0), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Look.SOFT)
		draw_string(font, Vector2(r.end.x - 19.0, y - 1.0), str(lines[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, 16.0, SMALL, Color.WHITE)
