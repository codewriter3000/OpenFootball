class_name NetNotice
extends CanvasLayer
## What is said over an online game about the connection: that the match is
## waiting for something to arrive, that one of the two has dropped out and
## how long he has to come back, and why it is over when it is.

signal done                      # he has read why it is over

const WAIT_FROM := 30            # ticks the match has stood still before anything is said

var session: NetSession
var client: NetClient
var over := false
var _line: Label                 # along the top while the game is still on
var _panel: PanelContainer
var _why: Label
var _button: Button
var _left := -1.0                # seconds the one who dropped has left; -1 = nobody has
var _who := ""


func _ready() -> void:
	layer = 5
	_line = Label.new()
	_line.anchor_right = 1.0
	_line.offset_top = 66
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("font_size", 20)
	_line.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3))
	_line.add_theme_constant_override("outline_size", 8)
	_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(_line)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.97)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(520, 0)
	_panel.visible = false
	centre.add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_panel.add_child(vb)
	_why = Label.new()
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why.add_theme_font_size_override("font_size", 22)
	vb.add_child(_why)
	_button = Button.new()
	_button.text = "Continue"
	_button.custom_minimum_size = Vector2(0, 44)
	_button.pressed.connect(func() -> void: done.emit())
	vb.add_child(_button)

	client.peer_dropped.connect(func(seconds: int) -> void: _away("The other player has lost their connection", seconds))
	client.peer_back.connect(func() -> void: _left = -1.0)
	client.dropped.connect(func() -> void: _away("Your connection was lost. Trying again", client.grace))
	client.back.connect(func() -> void: _left = -1.0)
	client.closed.connect(func(reason: String) -> void: finish(NetClient.words(reason)))
	client.offline.connect(finish)


func _away(who: String, seconds: int) -> void:
	_who = who
	_left = seconds


## The game is over. It stays on the screen as it was, with why over it.
func finish(why: String) -> void:
	if over:
		return
	over = true
	session.manual = true        # no more ticks
	session.muted = true
	_line.text = ""
	_why.text = why
	_panel.visible = true
	_button.grab_focus()


func _process(dt: float) -> void:
	if over:
		return
	if _left >= 0.0:
		_left = maxf(0.0, _left - dt)
		_line.text = "%s…  %d" % [_who, ceili(_left)]
	elif session.stalled > WAIT_FROM:
		_line.text = "Waiting for the other player…"
	else:
		_line.text = ""
