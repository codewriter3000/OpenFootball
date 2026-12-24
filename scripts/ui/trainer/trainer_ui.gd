class_name TrainerUi
extends RefCounted
## The pieces the trainer's screens are made of.

const GOLD := Color(1.0, 0.86, 0.3)
const SOFT := Color(0.75, 0.80, 0.88)
const DIM := Color(0.60, 0.66, 0.76)
const WON := Color(0.36, 0.92, 0.48)
const HALF := Color(1.0, 0.88, 0.2)
const LOST := Color(1.0, 0.42, 0.36)
const DARK := Color(0.05, 0.07, 0.11, 0.94)


static func panel(parent: Node, margin: float = 24.0) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = DARK
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(margin)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	return box


static func label(parent: Node, text: String, fs: int, col: Color = Color.WHITE, wrap_at: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if wrap_at > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap_at
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, action: Callable, high: float = 42.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, high)
	b.add_theme_font_size_override("font_size", 19)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## What each button does, in a column for each kind of device in `styles`.
static func controls(parent: Node, rows: Array, styles: Array, fs: int = 15) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 1 + styles.size()
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 1)
	parent.add_child(grid)
	if styles.size() > 1:
		label(grid, "", fs - 2)
		for s: int in styles:
			label(grid, ["Keyboard", "Xbox", "PlayStation"][s], fs - 2, DIM)
	for row: Array in rows:
		label(grid, row[0], fs, SOFT)
		for s: int in styles:
			label(grid, Glyphs.label(row[1], s), fs, Color.WHITE)
	return grid


static func best_text(best: Dictionary) -> String:
	if best.is_empty():
		return "no best yet"
	return "best %d  (%d of %d won)" % [best["points"], best["wins"], best["reps"]]
