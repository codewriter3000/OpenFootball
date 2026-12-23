class_name PageSaves
extends FrPage
## The list of saved leagues: open one, start a new one, or delete one.

var _confirm := ""               # the save a first press of Delete has marked


func build() -> void:
	FrUI.heading(self, "YOUR LEAGUES")
	var saves := Franchise.list_saves(screen.dir)
	if saves.is_empty():
		FrUI.note(self, "No leagues yet. Start one: choose how many teams, name them, pick their colours, set the rules, then draft.")
	var list := FrUI.scroll(self)
	for s: Dictionary in saves:
		var row := FrUI.hbox(list)
		var open := FrUI.button(row, "%s     %s   ·   %s" % [s["name"], s["team"], s["status"]], screen.open_path.bind(String(s["path"])), "open " + String(s["path"]))
		open.alignment = HORIZONTAL_ALIGNMENT_LEFT
		open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sure := _confirm == String(s["path"])
		var del := FrUI.button(row, "Really delete?" if sure else "Delete", _delete.bind(String(s["path"])), "delete " + String(s["path"]))
		del.custom_minimum_size.x = 150
		if sure:
			del.add_theme_color_override("font_color", FrUI.BAD)
	var foot := FrUI.hbox(self)
	FrUI.button(foot, "New league", screen.new_franchise, "new").custom_minimum_size.x = 200
	FrUI.button(foot, "Back to the main menu", func() -> void: screen.exit_requested.emit(), "back").custom_minimum_size.x = 240


func _delete(path: String) -> void:
	if _confirm == path:
		screen.delete_save(path)
		_confirm = ""
	else:
		_confirm = path
	rebuild()
