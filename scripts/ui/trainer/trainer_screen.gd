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
var level := 0                   # kept from one drill to the next, also through one that has no such level
var _box: VBoxContainer
var _prompts: PromptBar


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drills = DrillCatalog.all()
	add_child(Look.backdrop("bowl", false))
	add_child(MenuShell.brand("SKILLS TRAINER"))
	var foot := Control.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -MenuShell.FOOT
	add_child(foot)
	_prompts = MenuShell.fill_foot(foot, "")
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.offset_top = 92.0
	centre.offset_bottom = -MenuShell.FOOT
	add_child(centre)
	_box = TrainerUi.panel(centre, 20)
	_box.custom_minimum_size = Vector2(900, 0)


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
		_prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Main menu"]]
		TrainerUi.label(_box, "One skill at a time. Pick a drill.", 17, TrainerUi.SOFT)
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
	else:
		var d := drills[picked]
		d.level = d.fit_level(level)
		_prompts.items = [["move", "Navigate"], ["south", "Select"], ["east", "Back"]]
		TrainerUi.head(_box, d.title.to_upper(), 30)
		TrainerUi.label(_box, d.about, 16, TrainerUi.SOFT, 850)
		# What to set on the left; what it takes, and with which buttons, on the right.
		var sides := HBoxContainer.new()
		sides.add_theme_constant_override("separation", 28)
		_box.add_child(sides)
		var left := VBoxContainer.new()
		left.custom_minimum_size.x = 350
		left.add_theme_constant_override("separation", 8)
		sides.add_child(left)
		var right := VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_theme_constant_override("separation", 8)
		sides.add_child(right)
		buttons.append(TrainerUi.button(left, "Start   (%d reps)" % d.reps, func() -> void: play_requested.emit(d.id, d.variant, d.level, d.size_values())))
		if d.variants.size() > 1:
			buttons.append(TrainerUi.button(left, "Play as:   %s" % d.side()["name"], _next_side))
		buttons.append(TrainerUi.button(left, "Level:   %s" % d.level_name(), _next_level))
		if not d.sizes.is_empty():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			left.add_child(row)
			for i in d.sizes.size():
				var b := TrainerUi.button(row, "%s:   %d" % [d.sizes[i]["name"], d.sizes[i]["at"]], _next_size.bind(i, buttons.size()))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				buttons.append(b)
		buttons.append(TrainerUi.button(left, "Back to the drills", show_list))
		TrainerUi.label(right, "%s, %s: %s" % [d.side()["name"], d.level_name(), TrainerUi.best_text(_best(d))], 16, TrainerUi.GOLD)
		TrainerUi.label(right, d.side()["goal"], 16, Color.WHITE, 480)
		TrainerUi.controls(right, d.side()["controls"], [0, 1, 2])
	var b := buttons[clampi(focus, 0, buttons.size() - 1)]
	(func() -> void:
		if is_instance_valid(b) and b.is_inside_tree():
			b.grab_focus()).call_deferred()


func _best(d: Drill) -> Dictionary:
	return records.best(d.key()) if records != null else {}


## "best 640 at Starter": the hardest level with a best, whichever side it was.
func _progress(d: Drill) -> String:
	var x := DrillCatalog.make(d.id, 0, 0, d.size_values())
	var hardest_first := x.levels()
	hardest_first.reverse()
	for l: int in hardest_first:
		var top := 0
		for v in x.variants.size():
			x.level = l
			x.variant = v
			top = maxi(top, int(_best(x).get("points", 0)))
		if top > 0:
			return "best %d at %s" % [top, x.level_name(l)]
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
	var d := drills[picked]
	var harder := d.harder()
	level = harder if harder >= 0 else d.levels()[0]
	show_page(Page.SETUP, 2 if d.variants.size() > 1 else 1)


func _input(e: InputEvent) -> void:
	if is_visible_in_tree() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if page == Page.SETUP:
			show_list()
		else:
			exit_requested.emit()
