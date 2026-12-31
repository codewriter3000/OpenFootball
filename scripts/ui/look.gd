class_name Look
extends RefCounted
## How everything on the screen looks: the colours, the fonts, the icons, and
## the boxes and buttons the menus and the panels over the field are made of.
##
## `apply` writes the look into Godot's default theme, so a plain Button or
## Label made anywhere already has it. Anything that needs a box or a colour of
## its own takes it from here.

const NAVY := Color("061224")          # behind everything
const PANEL := Color("0a1a31")         # panels
const RAISED := Color("142845")        # buttons and rows on a panel
const LINE := Color("34486a")          # borders and rules
const CRIMSON := Color("c8102e")       # what is chosen
const CRIMSON_DEEP := Color("8f0b21")
const CRIMSON_EDGE := Color("f0566d")
const WHITE := Color("f4f7fb")
const SOFT := Color("b3c1d4")
const DIM := Color("7a8ca6")
const GOLD := Color("ffd05a")          # figures and marks worth noticing
const GOOD := Color("5bd68a")
const BAD := Color("ff6b6b")

const FONTS := "res://assets/fonts/"
const ICONS := "res://assets/icons/"
const ART := "res://assets/backgrounds/"

static var body: Font
static var strong: Font
static var heavy: Font            # condensed bold: rows, tabs, figures
static var display: Font          # titles
static var _applied := false


static func apply() -> void:
	if _applied:
		return
	_applied = true
	var old := ThemeDB.fallback_font
	body = _font("IBMPlexSansCondensed-Medium.ttf", old)
	strong = _font("IBMPlexSansCondensed-SemiBold.ttf", old)
	heavy = _font("IBMPlexSansCondensed-Bold.ttf", old)
	display = _font("IBMPlexSans-Bold.ttf", old)
	ThemeDB.fallback_font = body
	var t := ThemeDB.get_default_theme()
	t.default_font = body
	t.set_color("font_color", "Label", WHITE)
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		_button_theme(t, type)
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())
	t.set_stylebox("panel", "PopupMenu", panel(1.0, 6))
	t.set_stylebox("panel", "TooltipPanel", panel(1.0, 8))
	t.set_stylebox("hover", "PopupMenu", box(CRIMSON, 3))
	t.set_stylebox("normal", "LineEdit", _pad(box(Color(NAVY, 0.9), 4, LINE), 12, 6))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), 4, CRIMSON_EDGE, 2))
	t.set_color("font_color", "LineEdit", WHITE)
	t.set_color("font_placeholder_color", "LineEdit", DIM)
	t.set_color("caret_color", "LineEdit", CRIMSON_EDGE)
	t.set_color("selection_color", "LineEdit", Color(CRIMSON, 0.6))
	t.set_stylebox("panel", "Tree", _pad(box(Color(NAVY, 0.55), 4, Color(LINE, 0.6)), 4, 4))
	t.set_stylebox("focus", "Tree", box(Color(0, 0, 0, 0), 4, CRIMSON_EDGE))
	t.set_stylebox("selected", "Tree", box(Color(CRIMSON, 0.55), 3))
	t.set_stylebox("selected_focus", "Tree", box(CRIMSON, 3))
	t.set_color("font_color", "Tree", WHITE)
	t.set_color("font_selected_color", "Tree", Color.WHITE)
	for bar: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, _pad(box(Color(NAVY, 0.6), 3), 3, 3))
		t.set_stylebox("grabber", bar, box(LINE, 3))
		t.set_stylebox("grabber_highlight", bar, box(DIM, 3))
		t.set_stylebox("grabber_pressed", bar, box(CRIMSON, 3))


static func _font(file: String, old: Font) -> Font:
	var f := load(FONTS + file) as Font
	if f == null:
		return old
	# The arrows and marks these fonts have no letters for.
	f.fallbacks = [old]
	return f


static func _button_theme(t: Theme, type: String) -> void:
	t.set_font("font", type, strong)
	t.set_stylebox("normal", type, button_box(Color(RAISED, 0.88), Color(LINE, 0.9)))
	t.set_stylebox("hover", type, button_box(Color("1d3558"), DIM))
	t.set_stylebox("pressed", type, button_box(CRIMSON_DEEP, CRIMSON_EDGE))
	t.set_stylebox("hover_pressed", type, button_box(CRIMSON_DEEP, CRIMSON_EDGE))
	t.set_stylebox("disabled", type, button_box(Color(PANEL, 0.6), Color(LINE, 0.4)))
	t.set_stylebox("focus", type, button_box(CRIMSON, CRIMSON_EDGE))
	t.set_color("font_color", type, WHITE)
	for state: String in ["hover", "pressed", "hover_pressed", "focus"]:
		t.set_color("font_%s_color" % state, type, Color.WHITE)
	t.set_color("font_disabled_color", type, Color(DIM, 0.7))


# ------------------------------------------------------------------ boxes

static func box(fill: Color, radius: int = 4, edge: Color = Color(0, 0, 0, 0), width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	if edge.a > 0.0:
		s.border_color = edge
		s.set_border_width_all(width)
	return s


static func _pad(s: StyleBoxFlat, across: float, down: float) -> StyleBoxFlat:
	s.content_margin_left = across
	s.content_margin_right = across
	s.content_margin_top = down
	s.content_margin_bottom = down
	return s


## A panel: over a picture or over the field.
static func panel(alpha: float = 0.9, margin: int = 18) -> StyleBoxFlat:
	var s := box(Color(PANEL, alpha), 8, Color(LINE, 0.85))
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	return s


static func button_box(fill: Color, edge: Color) -> StyleBoxFlat:
	return _pad(box(fill, 4, edge), 12, 5)


# ------------------------------------------------------------------ pieces

static func icon(name: String) -> Texture2D:
	return load(ICONS + name + ".svg") as Texture2D


static func label(text: String, size: int, col: Color = WHITE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## A picture that fills the screen, darkened for the words that go over it.
## `side` darkens the left, for a menu there; without it the whole is dimmed.
static func backdrop(art: String, side: bool) -> Control:
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var under := ColorRect.new()
	under.color = NAVY
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(under)
	var pic := TextureRect.new()
	pic.texture = load(ART + art + ".webp")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(pic)
	if side:
		all.add_child(_shade(Vector2(0, 0), Vector2(1, 0), [0.0, 0.34, 0.62], [0.90, 0.62, 0.0]))
		all.add_child(_shade(Vector2(0, 1), Vector2(0, 0), [0.0, 0.16, 0.5], [0.92, 0.55, 0.0]))
	else:
		var dim := ColorRect.new()
		dim.color = Color(NAVY, 0.62)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		all.add_child(dim)
		all.add_child(_shade(Vector2(0, 0), Vector2(0, 1), [0.0, 0.3], [0.7, 0.0]))
	for c: Control in all.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return all


## Over a stopped game: it goes out of focus, and dark where the words are.
static func veil() -> Control:
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glass := ColorRect.new()
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = """shader_type canvas_item;
uniform sampler2D under : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 tint : source_color;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.0;
	vec3 c = vec3(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += textureLod(under, SCREEN_UV + vec2(float(x), float(y)) * px, 1.5).rgb;
		}
	}
	COLOR = vec4(mix(c / 25.0, tint, 0.42), 1.0);
}"""
	m.shader = s
	m.set_shader_parameter("tint", NAVY)
	glass.material = m
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.add_child(glass)
	all.add_child(_shade(Vector2(0, 0), Vector2(1, 0), [0.0, 0.34, 0.8], [0.90, 0.62, 0.0]))
	all.add_child(_shade(Vector2(0, 1), Vector2(0, 0), [0.0, 0.16, 0.5], [0.85, 0.5, 0.0]))
	for c: Control in all.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return all


static func _shade(from: Vector2, to: Vector2, at: Array, alphas: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(at)
	var cols := PackedColorArray()
	for a: float in alphas:
		cols.append(Color(NAVY, a))
	g.colors = cols
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256 if from.x != to.x else 4
	tex.height = 256 if from.y != to.y else 4
	tex.fill_from = from
	tex.fill_to = to
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


## A rectangle shaded from one colour at the left to another at the right.
static func shaded(on: CanvasItem, r: Rect2, left: Color, right: Color) -> void:
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([left, right, right, left]))
