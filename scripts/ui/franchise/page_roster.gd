class_name PageRoster
extends FrPage
## Your players and your depth chart. In the cut-down and the preseason you
## can also release players and sign free agents.

var chosen := -1                 # player id selected in the table
var role := "QB"                 # the place on the depth chart being edited
var free := false                # showing free agents instead of the roster
var filter := ""
var _table: Tree
var _detail: Label


func build() -> void:
	var me := fr.user()
	var can_move := fr.can_change_roster()
	var drafting := fr.drafting()
	var cols := FrUI.hbox(self, 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var left := FrUI.vbox(cols)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.heading(left, "FREE AGENTS" if free else "%s  ·  %d PLAYERS" % [me.full_name().to_upper(), me.players.size()])
	var tools := FrUI.hbox(left)
	if can_move:
		FrUI.choice(tools, "Showing", "free agents" if free else "your roster", func() -> void:
			free = not free
			chosen = -1
			rebuild(), "free")
	FrUI.choice(tools, "Position", "all" if filter == "" else filter, func() -> void:
		var options: Array = [""] + Ratings.POSITIONS
		filter = options[(options.find(filter) + 1) % options.size()]
		rebuild(), "filter")
	if can_move and free:
		FrUI.button(tools, "Sign the selected player", func() -> void:
			if fr.sign_player(chosen):
				chosen = -1
				touch(), "sign")
	elif can_move:
		FrUI.button(tools, "Release the selected player", func() -> void:
			if fr.release_player(chosen):
				chosen = -1
				touch(), "release")
	if not free:
		FrUI.button(tools, "Edit the selected player", func() -> void:
			var man := me.find(chosen)
			if man != null:
				var taken := me.players.filter(func(p: PlayerData) -> bool: return p != man).map(func(p: PlayerData) -> int: return p.number)
				screen.edit_requested.emit(man, me.team_data(), taken), "edit")
	_table = FrUI.table(left, ["No.", "Player", "Pos", "Age", "Overall", "Potential", "Starts at"], [50, 0, 56, 56, 76, 86, 100])
	_table.set_meta("key", "players")
	var list: Array = (fr.free_agents if free else me.players).duplicate()
	list.sort_custom(func(a: PlayerData, b: PlayerData) -> bool:
		var pa := Ratings.POSITIONS.find(a.pos)
		var pb := Ratings.POSITIONS.find(b.pos)
		if pa != pb:
			return pa < pb
		return a.ovr > b.ovr if a.ovr != b.ovr else a.id < b.id)
	var root := _table.get_root()
	for p: PlayerData in list:
		if filter != "" and p.pos != filter:
			continue
		var item := _table.create_item(root)
		item.set_text(0, "" if free else str(p.number))
		item.set_text(1, p.full_name)
		item.set_text(2, p.pos)
		item.set_text(3, str(p.age))
		item.set_text(4, str(p.ovr))
		item.set_text(5, str(p.potential))
		item.set_text(6, "" if free else me.depth.starts_at(p.id))
		item.set_metadata(0, p.id)
		if p.id == chosen:
			item.select(0)
	_table.item_selected.connect(_selected)
	_detail = FrUI.note(left, "Choose a player to see his ratings.")
	if not drafting:
		FrUI.problems(left, me.problems())

	if drafting:
		_selected()
		return
	var right := FrUI.vbox(cols)
	right.custom_minimum_size.x = 440
	FrUI.heading(right, "DEPTH CHART")
	FrUI.stepper(right, DepthChart.LABELS[role], role, func(by: int) -> void:
		var at := DepthChart.ORDER.find(role)
		role = DepthChart.ORDER[posmod(at + by, DepthChart.ORDER.size())]
		rebuild(), "role", false, 230.0)
	var slots: Array = me.depth.slots.get(role, [])
	for i in slots.size():
		var p := me.find(int(slots[i]))
		if p == null:
			continue
		var row := FrUI.hbox(right, 4)
		var text := FrUI.label(row, "%d.  %s   %s %d" % [i + 1, p.full_name, p.pos, DepthChart.fit(role, p)],
			FrUI.FONT, FrUI.GOLD if i == 0 else Color.WHITE)
		text.custom_minimum_size.x = 270
		text.clip_text = true
		FrUI.button(row, "Up", func() -> void:
			me.depth.move(role, i, -1, me.players)
			touch(), "up %d" % i).disabled = i == 0
		FrUI.button(row, "Down", func() -> void:
			me.depth.move(role, i, 1, me.players)
			touch(), "down %d" % i).disabled = i == slots.size() - 1
		FrUI.button(row, "Out", func() -> void:
			me.depth.remove(role, i, me.players)
			touch(), "out %d" % i)
	var adders := FrUI.hbox(right)
	FrUI.button(adders, "Start the selected player here", func() -> void:
		if me.depth.place(role, chosen, 0, me.players):
			touch(), "start here")
	FrUI.button(adders, "Add him as a backup", func() -> void:
		if me.depth.place(role, chosen, 99, me.players):
			touch(), "back up")
	FrUI.note(right, "The first name starts; the number is how good he is here. Can play here: %s. A player starts in one place only." % ", ".join(DepthChart.ALLOWED[role]))
	FrUI.button(right, "Best man everywhere (redo the whole chart)", func() -> void:
		me.depth.auto(me.players)
		touch(), "auto chart")
	FrUI.gap(right, 4)
	FrUI.heading(right, "STARTERS  ·  %d OVERALL" % me.overall())
	var all := FrUI.scroll(right, 1)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	all.add_child(grid)
	for r: String in FC.OFF_ROLES + FC.DEF_ROLES + [FC.KICKER]:
		var p := me.find(me.depth.starter(r))
		FrUI.label(grid, "%-4s %s" % [r, ("%s  %d" % [p.last_name(), DepthChart.fit(r, p)]) if p != null else "nobody"], 13,
			FrUI.BAD if p == null else (FrUI.GOLD if r == role else Color.WHITE))
	_selected()


func _selected() -> void:
	var item := _table.get_selected()
	chosen = -1 if item == null else int(item.get_metadata(0))
	var pool: Array = fr.free_agents if free else fr.user().players
	for p: PlayerData in pool:
		if p.id == chosen:
			_detail.text = "%s, %s, age %d:   %s" % [p.full_name, p.pos, p.age, FrUI.ratings_line(p)]
