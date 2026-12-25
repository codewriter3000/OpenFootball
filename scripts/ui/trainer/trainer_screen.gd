class_name TrainerScreen
extends Control
## The skills trainer's menu: the list of drills, and for each one what it is
## about, the side and the level to play it at, and the buttons it uses.
##
## Everything here works from the keyboard or from any controller.

signal play_requested(id: String, variant: int, level: int, sizes: Array)
signal exit_requested

enum Page { LIST, SETUP }

const COLUMNS := 2
const WIDE := 420.0              # of a drill in the list, in pixels

var records: TrainerRecords
var page: int = Page.LIST
var drills: Array[Drill] = []
var picked := 0                  # which drill
var level := 0                   # kept from one drill to the next
var _box: VBoxContainer


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drills = DrillCatalog.all()
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.07, 0.10)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = Color(0.10, 0.27, 0.13)
	stripe.anchor_right = 1.0
	stripe.anchor_top = 0.62
	stripe.anchor_bottom = 1.0
	add_child(stripe)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_box = TrainerUi.panel(centre)
	_box.custom_minimum_size = Vector2(860, 0)


## The list, on the drill that was picked last.
func show_list() -> void:
	show_page(Page.LIST, picked)


func show_page(to: int, focus: int = 0) -> void:
	page = to
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var buttons: Array[Button] = []
	if page == Page.LIST:
		TrainerUi.label(_box, "SKILLS TRAINER", 38)
		TrainerUi.label(_box, "One skill at a time. Pick a drill.", 16, TrainerUi.SOFT)
		# Two to a row, so that they all fit.
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		_box.add_child(grid)
		for i in drills.size():
			var b := TrainerUi.button(grid, drills[i].title, _pick.bind(i), 50.0)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.x = WIDE
			var l := TrainerUi.label(b, _progress(drills[i]), 15, TrainerUi.DIM)
			l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			buttons.append(b)
		buttons.append(TrainerUi.button(_box, "Main menu", func() -> void: exit_requested.emit()))
		if records != null and records.problem != "":
			TrainerUi.label(_box, records.problem, 14, TrainerUi.GOLD, 700)
		TrainerUi.label(_box, "Move: arrows / D-pad / stick     Choose: Enter / (A) / Cross     Back: Esc / (B) / Circle", 14, TrainerUi.DIM)
	else:
		var d := drills[picked]
		d.level = level
		TrainerUi.label(_box, d.title.to_upper(), 32)
		TrainerUi.label(_box, d.about, 16, TrainerUi.SOFT, 740)
		buttons.append(TrainerUi.button(_box, "Start   (%d reps)" % d.reps, func() -> void: play_requested.emit(d.id, d.variant, d.level, d.size_values())))
		if d.variants.size() > 1:
			buttons.append(TrainerUi.button(_box, "Play as:   %s" % d.side()["name"], _next_side))
		buttons.append(TrainerUi.button(_box, "Level:   %s" % Drill.LEVELS[level], _next_level))
		if not d.sizes.is_empty():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_box.add_child(row)
			for i in d.sizes.size():
				var b := TrainerUi.button(row, "%s:   %d" % [d.sizes[i]["name"], d.sizes[i]["at"]], _next_size.bind(i, buttons.size()))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				buttons.append(b)
		buttons.append(TrainerUi.button(_box, "Back to the drills", show_list))
		TrainerUi.label(_box, "%s, %s: %s" % [d.side()["name"], Drill.LEVELS[level], TrainerUi.best_text(_best(d))], 16, TrainerUi.GOLD)
		TrainerUi.label(_box, d.side()["goal"], 16, Color.WHITE, 740)
		TrainerUi.controls(_box, d.side()["controls"], [0, 1, 2])
	var b := buttons[clampi(focus, 0, buttons.size() - 1)]
	(func() -> void:
		if is_instance_valid(b) and b.is_inside_tree():
			b.grab_focus()).call_deferred()


func _best(d: Drill) -> Dictionary:
	return records.best(d.key()) if records != null else {}


## "best 640 at Starter": the hardest level with a best, whichever side it was.
func _progress(d: Drill) -> String:
	var x := DrillCatalog.make(d.id, 0, 0, d.size_values())
	for l in range(Drill.LEVELS.size() - 1, -1, -1):
		var top := 0
		for v in x.variants.size():
			x.level = l
			x.variant = v
			top = maxi(top, int(_best(x).get("points", 0)))
		if top > 0:
			return "best %d at %s" % [top, Drill.LEVELS[l]]
	return "not played yet"


func _pick(i: int) -> void:
	picked = i
	show_page(Page.SETUP)


func _next_side() -> void:
	var d := drills[picked]
	d.variant = (d.variant + 1) % d.variants.size()
	show_page(Page.SETUP, 1)


## One more, and from the most back to the fewest.
func _next_size(i: int, focus: int) -> void:
	var s: Dictionary = drills[picked].sizes[i]
	s["at"] = s["at"] + 1 if s["at"] < s["to"] else s["from"]
	show_page(Page.SETUP, focus)


func _next_level() -> void:
	level = (level + 1) % Drill.LEVELS.size()
	show_page(Page.SETUP, 2 if drills[picked].variants.size() > 1 else 1)


func _input(e: InputEvent) -> void:
	if is_visible_in_tree() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if page == Page.SETUP:
			show_list()
		else:
			exit_requested.emit()
