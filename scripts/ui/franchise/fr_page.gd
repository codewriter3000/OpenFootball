class_name FrPage
extends VBoxContainer
## One page of the franchise screen. A page builds itself from the franchise
## whenever something changes, and hands the focus back to the control that
## had it (matched by the "key" the builder gave it).

var screen: FranchiseScreen
var fr: Franchise:
	get:
		return screen.fr


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


## Overridden by each page: add the controls.
func build() -> void:
	pass


## Rules can only be changed before the first draft and between seasons.
func locked() -> bool:
	return not (fr.phase in [Franchise.Phase.SETUP, Franchise.Phase.PRESEASON])


func rebuild() -> void:
	var key := ""
	if is_inside_tree():
		var owner_now := get_viewport().gui_get_focus_owner()
		if owner_now != null and is_ancestor_of(owner_now):
			key = String(owner_now.get_meta("key", ""))
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	build()
	focus(key)


## Gives the focus to the control called `key`, or to the first one there is.
func focus(key: String = "") -> void:
	(func() -> void:
		if not is_inside_tree():
			return
		var first: Control = null
		for c: Node in find_children("*", "Control", true, false):
			var ctl := c as Control
			if ctl.focus_mode != Control.FOCUS_ALL or not ctl.is_visible_in_tree():
				continue
			if ctl is BaseButton and (ctl as BaseButton).disabled:
				continue
			if first == null:
				first = ctl
			if key != "" and String(ctl.get_meta("key", "")) == key:
				ctl.grab_focus()
				return
		if first != null:
			first.grab_focus()).call_deferred()


## Call after changing the franchise: saves, and redraws what needs it.
func touch() -> void:
	screen.changed()


## A box for the name of a conference or a division (`holder`).
func name_box(parent: Node, holder: Dictionary, key: String, off: bool = false, renamed: Callable = Callable()) -> void:
	var e := LineEdit.new()
	e.text = holder["name"]
	e.max_length = 40
	e.editable = not off
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.set_meta("key", key)
	e.text_changed.connect(func(text: String) -> void:
		holder["name"] = text.strip_edges() if text.strip_edges() != "" else "?"
		if renamed.is_valid():
			renamed.call()
		screen.changed_quietly())
	parent.add_child(e)


## The number of divisions in the league's only conference, to step or type.
func division_count(parent: Node) -> void:
	var now: int = (fr.rules.conferences[0]["divisions"] as Array).size()
	# More divisions than teams would leave some empty; "+" is not held to that.
	FrUI.number_stepper(parent, "Divisions", now, 1, maxi(fr.teams.size(), now + 1), func(n: int) -> void:
		fr.rules.set_division_count(0, n)
		touch(), "divisions", 74.0, 64.0)


func team_label(id: int) -> String:
	var t := fr.team(id)
	return "?" if t == null else t.full_name()


func abbr(id: int) -> String:
	var t := fr.team(id)
	return "?" if t == null else t.abbr
