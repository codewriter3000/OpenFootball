class_name PageStandings
extends FrPage
## The league table by division, the playoff picture, and past champions.


func build() -> void:
	# During the rookie draft and the cut-down the table is still last season's.
	if fr.phase in [Franchise.Phase.ROOKIE_DRAFT, Franchise.Phase.CUTS]:
		FrUI.heading(self, "FINAL STANDINGS  ·  SEASON %d" % (fr.season - 1))
	else:
		FrUI.heading(self, "STANDINGS  ·  SEASON %d" % fr.season)
	var table := fr.standings()
	var r := fr.rules
	var formula := r.seed_mode == "formula"
	var cols := FrUI.hbox(self, 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.scroll(cols, 4)
	var seeded := {}
	for s: Dictionary in r.scopes():
		var field := Seeding.field(table, s["teams"])
		for i in field.size():
			seeded[field[i]] = i + 1
	for c: Dictionary in r.conferences:
		for d: Dictionary in c["divisions"]:
			var title := "%s  ·  %s" % [c["name"], d["name"]] if r.conferences.size() > 1 else String(d["name"])
			FrUI.label(left, title.to_upper(), 14, FrUI.SOFT)
			var grid := GridContainer.new()
			grid.columns = 9 + int(formula) - int(r.single())
			grid.add_theme_constant_override("h_separation", 16)
			grid.add_theme_constant_override("v_separation", 1)
			left.add_child(grid)
			var heads := ["Team", "Record", "Pct", "PF", "PA", "Div", "Conf", "Streak", "Seed"]
			if r.single():
				heads.erase("Conf")      # the same as the record
			if formula:
				heads.append("Score")
			for h: String in heads:
				var hl := FrUI.label(grid, h, 12, FrUI.DIM)
				hl.custom_minimum_size.x = 250 if h == "Team" else 46
			for id: int in table.rank(d["teams"]):
				var row: Dictionary = table.rows[id]
				var color := FrUI.GOLD if id == fr.user_team else Color.WHITE
				FrUI.label(grid, team_label(id), 14, color)
				FrUI.label(grid, table.record(id), 14, color)
				FrUI.label(grid, "%.3f" % table.win_pct(id), 14, color)
				FrUI.label(grid, str(row["pf"]), 14, color)
				FrUI.label(grid, str(row["pa"]), 14, color)
				FrUI.label(grid, "%d-%d" % [row["dw"], row["dl"]], 14, color)
				if not r.single():
					FrUI.label(grid, "%d-%d" % [row["cw"], row["cl"]], 14, color)
				FrUI.label(grid, table.streak(id), 14, color)
				FrUI.label(grid, str(seeded[id]) if seeded.has(id) else "", 14, FrUI.GOOD)
				if formula:
					FrUI.label(grid, "%.3f" % table.score(id), 14, color)
			FrUI.gap(left, 6)

	var right := FrUI.vbox(cols)
	right.custom_minimum_size.x = 360
	FrUI.heading(right, "CHAMPIONS")
	var list := FrUI.scroll(right, 2)
	if fr.history.is_empty():
		FrUI.note(list, "No season has finished yet.")
	for i in range(fr.history.size() - 1, -1, -1):
		var h: Dictionary = fr.history[i]
		FrUI.label(list, "Season %d   %s (%s)" % [h["season"], h["champion"], h["record"]], 14,
			FrUI.GOLD if int(h.get("champion_id", -1)) == fr.user_team else Color.WHITE)
	FrUI.note(right, "Seed: where a team would be seeded if the playoffs started now. See the Seeding page for how that is worked out.")
