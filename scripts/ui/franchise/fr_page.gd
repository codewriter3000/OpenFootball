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


func team_label(id: int) -> String:
	var t := fr.team(id)
	return "?" if t == null else t.full_name()


func abbr(id: int) -> String:
	var t := fr.team(id)
	return "?" if t == null else t.abbr
