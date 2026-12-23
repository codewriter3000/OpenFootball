class_name PageDraft
extends FrPage
## The draft room, for the opening fantasy draft and each year's rookie
## draft. The computer teams pick as soon as it is their turn; the page waits
## for you when it is yours.

const SHOWN := 120               # players listed at once

var filter := ""                 # a position, or "" for all
var chosen := -1                 # player id selected in the table
var _table: Tree
var _detail: Label
var _take: Button


func build() -> void:
	var d := fr.draft
	if d == null:
		FrUI.note(self, "There is no draft at the moment.")
		return
	if not fr.user_on_clock():
		fr.draft_run_cpu()
		screen.changed_quietly()
		if not fr.drafting() or fr.draft == null or fr.draft.done():
			screen.changed.call_deferred()
			return
	var me := fr.user()
	var rookie := d.kind == "rookie"
	FrUI.heading(self, "%s  ·  ROUND %d OF %d, PICK %d OF %d" % [
		"ROOKIE DRAFT" if rookie else "FANTASY DRAFT", d.round_now(), d.rounds, d.pick_in_round(), d.order.size()])
	var wait := d.picks_until(fr.user_team)
	var top := FrUI.hbox(self)
	if wait == 0:
		FrUI.label(top, "You are on the clock.", 17, FrUI.GOLD)
	elif wait < 0:
		FrUI.label(top, "You have no picks left.", 17, FrUI.SOFT)
	_take = FrUI.button(top, "Draft the selected player", _pick, "take")
	_take.disabled = true
	FrUI.button(top, "Pick for me", _auto, "auto").disabled = wait != 0
	FrUI.button(top, "Finish the whole draft for me", _finish, "finish")

	var cols := FrUI.hbox(self, 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := FrUI.vbox(cols)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FrUI.choice(left, "Showing", "every position" if filter == "" else filter, _next_filter, "filter")
	_table = FrUI.table(left, ["Player", "Pos", "Age", "Overall", "Potential"], [0, 60, 60, 80, 90])
	_table.set_meta("key", "pool")
	var root := _table.get_root()
	var shown := 0
	for p: PlayerData in d.pool:
		if filter != "" and p.pos != filter:
			continue
		var item := _table.create_item(root)
		item.set_text(0, p.full_name)
		item.set_text(1, p.pos)
		item.set_text(2, str(p.age))
		item.set_text(3, str(p.ovr))
		item.set_text(4, str(p.potential))
		item.set_metadata(0, p.id)
		if not d.can_pick(me, p):
			for c in 5:
				item.set_custom_color(c, FrUI.DIM)
		if p.id == chosen:
			item.select(0)
		shown += 1
		if shown >= SHOWN:
			break
	_table.item_selected.connect(_selected)
	_table.item_activated.connect(_pick)
	_detail = FrUI.note(left, "Choose a player to see what he does well. Greyed-out players cannot be taken: your remaining picks are needed for positions you have nobody at.")

	var right := FrUI.vbox(cols)
	right.custom_minimum_size.x = 400
	FrUI.heading(right, "YOUR ROSTER  ·  %d" % me.players.size())
	var have := me.counts()
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	right.add_child(grid)
	for pos: String in Ratings.POSITIONS:
		var n := int(have[pos])
		var color := FrUI.BAD if n < int(Ratings.MINIMUM[pos]) else (FrUI.GOOD if n >= int(Ratings.QUOTA[pos]) else Color.WHITE)
		FrUI.label(grid, "%s %d/%d" % [pos, n, Ratings.QUOTA[pos]], 14, color)
	FrUI.note(right, "Red: you cannot field a team without one. The second number is what a full roster usually carries.")
	FrUI.gap(right, 4)
	FrUI.heading(right, "LATEST PICKS")
	var list := FrUI.scroll(right, 1)
	for i in range(d.picks.size() - 1, maxi(d.picks.size() - 40, 0) - 1, -1):
		var e: Dictionary = d.picks[i]
		var mine := int(e["team"]) == fr.user_team
		FrUI.label(list, "%d.%d   %s   %s  (%s %d)" % [e["round"], e["pick"], abbr(int(e["team"])), e["name"], e["pos"], e["ovr"]], 13, FrUI.GOLD if mine else Color.WHITE)
	_selected()


func _selected() -> void:
	var item := _table.get_selected()
	chosen = -1 if item == null else int(item.get_metadata(0))
	var who: PlayerData = null
	for p: PlayerData in fr.draft.pool:
		if p.id == chosen:
			who = p
	_take.disabled = who == null or not fr.user_on_clock() or not fr.draft.can_pick(fr.user(), who)
	if who != null:
		_detail.text = "%s, %s, age %d:   %s" % [who.full_name, who.pos, who.age, FrUI.ratings_line(who)]


func _pick() -> void:
	if chosen >= 0 and fr.draft_pick(chosen):
		chosen = -1
		touch()


func _auto() -> void:
	if fr.user_on_clock() and fr.draft_auto_pick():
		touch()


func _finish() -> void:
	fr.draft_finish()
	touch()


func _next_filter() -> void:
	var options: Array = [""] + Ratings.POSITIONS
	filter = options[(options.find(filter) + 1) % options.size()]
	rebuild()
