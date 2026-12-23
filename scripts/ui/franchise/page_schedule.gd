class_name PageSchedule
extends FrPage
## The season week by week, with results once games are played. Before the
## season starts each game can be changed: flip home and away, or trade
## opponents between two games of the same week.

var week := -1
var picked := -1                 # a game waiting to trade opponents
var mine := false


func build() -> void:
	var weeks := fr.schedule
	if week < 0:
		week = fr.week if fr.phase == Franchise.Phase.REGULAR_SEASON else 0
	week = clampi(week, 0, maxi(weeks.size() - 1, 0))
	var can_edit := not locked()
	FrUI.heading(self, "SCHEDULE")
	if weeks.is_empty():
		FrUI.note(self, "There is no schedule yet.")
		return
	var top := FrUI.hbox(self)
	FrUI.choice(top, "Showing", "your games, all season" if mine else "every game, week by week", func() -> void:
		mine = not mine
		picked = -1
		rebuild(), "mine")
	if can_edit:
		FrUI.button(top, "Draw up a new schedule", func() -> void:
			fr.make_schedule()
			picked = -1
			touch(), "remake")
	if mine:
		_my_games()
		return
	FrUI.stepper(self, "Week", "%d of %d" % [week + 1, weeks.size()], func(by: int) -> void:
		week = clampi(week + by, 0, weeks.size() - 1)
		picked = -1
		rebuild(), "week", false, 60.0)
	if can_edit:
		FrUI.note(self, "Flip swaps home and away. To trade opponents, press Trade on two games of this week: they swap visiting teams. A new schedule, or a change to the alignment or the number of games, undoes these changes.")
	var list := FrUI.scroll(self, 4)
	var games: Array = weeks[week]
	var busy := {}
	for i in games.size():
		var g: Dictionary = games[i]
		busy[g["h"]] = true
		busy[g["a"]] = true
		var row := FrUI.hbox(list)
		var text := FrUI.label(row, _line(g))
		text.custom_minimum_size.x = 560
		if int(g["h"]) == fr.user_team or int(g["a"]) == fr.user_team:
			text.add_theme_color_override("font_color", FrUI.GOLD)
		if can_edit and not bool(g["done"]):
			FrUI.button(row, "Flip", func() -> void:
				ScheduleMaker.flip(fr.schedule, week, i)
				touch(), "flip %d" % i)
			var label := "Trade"
			if picked == i:
				label = "Cancel"
			elif picked >= 0:
				label = "Trade with this"
			FrUI.button(row, label, _trade.bind(i), "trade %d" % i)
	var resting: Array[String] = []
	for t: FranchiseTeam in fr.teams:
		if not busy.has(t.id):
			resting.append(t.full_name())
	if not resting.is_empty():
		FrUI.note(list, "Week off: %s" % ", ".join(resting))


func _line(g: Dictionary) -> String:
	var away := fr.team(int(g["a"]))
	var home := fr.team(int(g["h"]))
	if bool(g["done"]):
		return "%s  %d   at   %s  %d%s" % [away.full_name(), g["as"], home.full_name(), g["hs"], "   (OT)" if bool(g["ot"]) else ""]
	return "%s   at   %s" % [away.full_name(), home.full_name()]


func _trade(i: int) -> void:
	if picked < 0:
		picked = i
		rebuild()
	elif picked == i:
		picked = -1
		rebuild()
	else:
		ScheduleMaker.swap(fr.schedule, week, picked, i)
		picked = -1
		touch()


func _my_games() -> void:
	var list := FrUI.scroll(self, 3)
	var me := fr.user_team
	for w in fr.schedule.size():
		var found := false
		for g: Dictionary in fr.schedule[w]:
			if int(g["h"]) != me and int(g["a"]) != me:
				continue
			found = true
			var home := int(g["h"]) == me
			var them := fr.team(int(g["a"]) if home else int(g["h"]))
			var text := "Week %d     %s %s" % [w + 1, "vs" if home else "at", them.full_name()]
			var color := Color.WHITE
			if bool(g["done"]):
				var us := int(g["hs"]) if home else int(g["as"])
				var they := int(g["as"]) if home else int(g["hs"])
				var res := "W" if us > they else ("L" if us < they else "T")
				text += "     %s %d-%d%s" % [res, us, they, " (OT)" if bool(g["ot"]) else ""]
				color = FrUI.GOOD if res == "W" else (FrUI.BAD if res == "L" else FrUI.SOFT)
			elif w == fr.week and fr.phase == Franchise.Phase.REGULAR_SEASON:
				color = FrUI.GOLD
			FrUI.label(list, text, FrUI.FONT, color)
		if not found:
			FrUI.label(list, "Week %d     week off" % (w + 1), FrUI.FONT, FrUI.DIM)
