class_name Hud
extends CanvasLayer
## Everything drawn over the field: the scorebug, receiver icons, result
## banner, contextual control hints, play-call panels, the drive / quarter /
## final summaries and the pause menu.

signal menu_requested

const GOLD := Look.GOLD
const SOFT := Look.SOFT

var game: FootballMatch
var camera: Camera3D
var book: CustomPlaybook
var online: NetSession = null    # the game is played with somebody on another machine

var _down: Label
var _spot: Label
var _drive: Label
var _session: Label
var _clock: Label
var _play_clock: Label           # seconds left to snap the ball
var _timeouts: Array[HBoxContainer] = []     # a pip for each timeout a team has left
var _tempo: TempoPrompt
var _team_boxes: Array[PanelContainer] = []
var _team_scores: Array[Label] = []
var _team_dots: Array[ColorRect] = []
var _band: Control
var _banner: Label
var _banner_sub: Label
var _banner_t := 0.0
var _banner_after: Array[String] = []     # what to say once the play's result has been read
var _hints: Array[Label] = []
var _hint_for: Array[InputProvider] = []
var _summary: PanelContainer
var _summary_title: Label
var _summary_body: Label
var _summary_foot: Label
var _away: ColorRect             # covers the field while the computer plays the other side
var _away_title: Label
var _away_body: Label
var _away_from := -1             # plays run when it began; -1 = the person is on the field
var _pause: PauseMenu
var _panels: Array[PlayCallScreen] = []
var _designer: PlayDesigner


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var art := FieldArt.new()
	art.game = game
	game.get_parent().add_child.call_deferred(art)

	var icons := ReceiverIcons.new()
	icons.game = game
	icons.camera = camera
	root.add_child(icons)
	var on_defense := DefenderIcons.new()
	on_defense.game = game
	on_defense.camera = camera
	root.add_child(on_defense)

	var line := LineCallPanel.new()
	line.game = game
	line.camera = camera
	root.add_child(line)

	var ratings := RatingsOverlay.new()
	ratings.game = game
	ratings.camera = camera
	root.add_child(ratings)

	_build_away(root)
	_build_scorebug(root)
	_build_banner(root)
	_build_hints(root)
	_build_summary(root)
	_tempo = TempoPrompt.new()
	_tempo.game = game
	root.add_child(_tempo)
	var meter := KickView.new()
	meter.game = game
	root.add_child(meter)
	var aim := KickAim.new()
	aim.game = game
	game.get_parent().add_child.call_deferred(aim)

	var people := humans()
	if people.size() >= 2:
		_add_panel(root, people[0], PlayCallScreen.Where.LEFT)
		_add_panel(root, people[1], PlayCallScreen.Where.RIGHT)
	else:
		_add_panel(root, people[0] if people.size() == 1 else null, PlayCallScreen.Where.CENTRE)

	_designer = PlayDesigner.new()
	_designer.book = book
	root.add_child(_designer)
	_designer.build()
	_designer.closed.connect(func(saved_id: String) -> void:
		for p: PlayCallScreen in _panels:
			p.rebuild(saved_id))

	_pause = PauseMenu.new()
	_pause.game = game
	_pause.book = book
	_pause.full_game = game.rules != null
	_pause.franchise = not game.replay
	_pause.online = online != null
	root.add_child(_pause)
	_pause.build()
	_pause.restart_requested.connect(func() -> void:
		if game.rules != null:
			game.new_game()
		else:
			game.start_drive())
	_pause.menu_requested.connect(func() -> void: menu_requested.emit())
	Input.joy_connection_changed.connect(_on_joy_changed)

	game.play_ended.connect(_on_play_ended)
	game.state_changed.connect(_on_state_changed)
	game.announced.connect(_on_announced)
	_on_state_changed(game.state)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.disconnect(_on_joy_changed)


## The people playing at this screen, player one first.
func humans() -> Array[InputProvider]:
	if game.viewer != null:
		return [game.viewer]
	var out := game.people()
	out.sort_custom(func(a: InputProvider, b: InputProvider) -> bool:
		return (a as HumanInput).label < (b as HumanInput).label if a is HumanInput and b is HumanInput else false)
	return out


func _add_panel(root: Control, who: InputProvider, where: int) -> void:
	var pcs := PlayCallScreen.new()
	pcs.game = game
	pcs.who = who
	pcs.where = where
	pcs.book = book
	root.add_child(pcs)
	pcs.build()
	pcs.designer_requested.connect(func(defense: bool) -> void: _designer.open(defense))
	_panels.append(pcs)


## A controller that someone is playing with has been unplugged: stop the game
## until they sort it out.
func _on_joy_changed(device: int, connected: bool) -> void:
	if connected:
		return
	for h: InputProvider in humans():
		var hi := h as HumanInput
		if hi != null and hi.device == device and not _pause.visible and not _designer.visible:
			_pause.open("%s's controller was disconnected. Plug it back in and resume." % (hi.label if hi.label != "" else "Your"))


func _label(text: String, fs: int, col: Color = Color.WHITE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _team_box(team: TeamData, left_round: bool) -> PanelContainer:
	var box := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = team.primary
	if left_round:
		tsb.corner_radius_top_left = 6
		tsb.corner_radius_bottom_left = 6
	tsb.content_margin_left = 14
	tsb.content_margin_right = 14
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", tsb)
	return box


func _build_scorebug(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	var sb := Look.panel(0.92, 0)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 0
	sb.content_margin_right = 14
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)

	if game.rules != null:
		var teams_box := HBoxContainer.new()
		teams_box.add_theme_constant_override("separation", 0)
		hb.add_child(teams_box)
		for i in 2:
			var t := game.teams[i]
			var ink := Uniform.readable(t.secondary, t.primary, 3.0)
			var box := _team_box(t, i == 0)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			box.add_child(row)
			# A small block beside whoever has the ball.
			var dot := ColorRect.new()
			dot.color = ink
			dot.custom_minimum_size = Vector2(8, 8)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_team_dots.append(dot)
			row.add_child(dot)
			row.add_child(_label(t.abbr, 23, ink, Look.heavy))
			var sc := _label("0", 27, ink, Look.heavy)
			sc.custom_minimum_size.x = 30
			sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_team_scores.append(sc)
			row.add_child(sc)
			var pips := HBoxContainer.new()
			pips.add_theme_constant_override("separation", 3)
			pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			for n in GameState.TIMEOUTS:
				var pip := ColorRect.new()
				pip.color = ink
				pip.custom_minimum_size = Vector2(4, 14)
				pips.add_child(pip)
			row.add_child(pips)
			_timeouts.append(pips)
			_team_boxes.append(box)
			teams_box.add_child(box)
		_clock = _label("1st 5:00", 22, Look.WHITE, Look.heavy)
		_clock.custom_minimum_size.x = 104
		hb.add_child(_clock)
		_play_clock = _label("", 19, SOFT, Look.heavy)
		_play_clock.custom_minimum_size.x = 30
		hb.add_child(_play_clock)
	else:
		var team := _team_box(game.off_team, true)
		team.add_child(_label(game.off_team.abbr, 23, Uniform.readable(game.off_team.secondary, game.off_team.primary, 3.0), Look.heavy))
		hb.add_child(team)

	_down = _label("1st & 10", 22, Look.WHITE, Look.heavy)
	hb.add_child(_down)
	_spot = _label("OWN 25", 22, GOLD, Look.heavy)
	hb.add_child(_spot)
	_drive = _label("", 15, SOFT)
	hb.add_child(_drive)
	_session = _label("", 15, SOFT)
	hb.add_child(_session)

	if game.rules == null:
		# In practice on defense the player is the other team.
		var theirs := game.is_human(game.def_input) and not game.is_human(game.input)
		hb.add_child(_label("Your defense: %s" % game.def_team.full_name() if theirs else "vs %s" % game.def_team.full_name(), 15, SOFT))


func _build_banner(root: Control) -> void:
	# A dark band across the field that fades out at both ends, so that the
	# result can be read over grass, sky or stands.
	_band = Control.new()
	_band.anchor_right = 1.0
	_band.anchor_top = 0.2
	_band.anchor_bottom = 0.2
	_band.offset_top = -4
	_band.offset_bottom = 136
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	root.add_child(_band)

	_banner = _label("", 62, Look.WHITE, Look.display)
	_banner.anchor_left = 0.0
	_banner.anchor_right = 1.0
	_banner.anchor_top = 0.2
	_banner.anchor_bottom = 0.2
	_banner.offset_bottom = 86
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", 6)
	_banner.add_theme_color_override("font_outline_color", Color(Look.NAVY, 0.9))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner)

	_banner_sub = _label("", 26, Look.WHITE, Look.strong)
	_banner_sub.anchor_left = 0.0
	_banner_sub.anchor_right = 1.0
	_banner_sub.anchor_top = 0.2
	_banner_sub.anchor_bottom = 0.2
	_banner_sub.offset_top = 88
	_banner_sub.offset_bottom = 128
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_constant_override("outline_size", 8)
	_banner_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_banner_sub)
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_band.modulate.a = 0.0


func _draw_band() -> void:
	var mid := _band.size.x / 2.0
	var high := _band.size.y
	var clear := Color(Look.NAVY, 0.0)
	var dark := Color(Look.NAVY, 0.82)
	var from := 0.0 if _banner.text != "" else 84.0      # only the small line
	for line: Array in [[from, high - from, clear, dark], [high - 3.0, 3.0, Color(Look.CRIMSON, 0.0), Look.CRIMSON]]:
		Look.shaded(_band, Rect2(0, line[0], mid, line[1]), line[2], line[3])
		Look.shaded(_band, Rect2(mid, line[0], mid, line[1]), line[3], line[2])


## One line of hints along the bottom for a single player (or the demo); one
## in each bottom corner when two people are playing.
func _build_hints(root: Control) -> void:
	var people := humans()
	var two := people.size() >= 2
	var who: Array = people if two else [people[0] if people.size() == 1 else null]
	for i in who.size():
		var l := _label("", 16 if not two else 14, Color(1, 1, 1, 0.92))
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
		l.offset_top = -38
		l.offset_bottom = -12
		if not two:
			l.anchor_left = 0.0
			l.anchor_right = 1.0
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif i == 0:
			l.anchor_left = 0.0
			l.anchor_right = 0.5
			l.offset_left = 16
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			l.anchor_left = 0.5
			l.anchor_right = 1.0
			l.offset_right = -16
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.clip_text = true
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(l)
		_hints.append(l)
		_hint_for.append(who[i])


func _build_summary(root: Control) -> void:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(centre)
	_summary = PanelContainer.new()
	_summary.add_theme_stylebox_override("panel", Look.panel(0.95, 24))
	_summary.custom_minimum_size = Vector2(520, 0)
	centre.add_child(_summary)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_summary.add_child(vb)
	_summary_title = _label("", 32, Look.WHITE, Look.display)
	vb.add_child(_summary_title)
	_summary_body = _label("", 18, Look.SOFT)
	vb.add_child(_summary_body)
	_summary_foot = _label("", 16, GOLD)
	vb.add_child(_summary_foot)
	_summary.visible = false


## What somebody who plays one side of the ball sees while the computer plays
## the other: whose possession it is and how it is going. The scorebug stays on
## top of it.
func _build_away(root: Control) -> void:
	_away = ColorRect.new()
	_away.color = Color(Look.NAVY, 0.95)
	_away.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_away.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_away.visible = false
	root.add_child(_away)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_away.add_child(centre)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(620, 320)
	vb.add_theme_constant_override("separation", 12)
	centre.add_child(vb)
	_away_title = _label("", 30, Look.WHITE, Look.display)
	vb.add_child(_away_title)
	_away_body = _label("", 18, Look.SOFT)
	vb.add_child(_away_body)


func _update_away() -> void:
	var on := game.skipping()
	_away.visible = on
	if on:
		if _away_from < 0:
			_away_from = game.play_log.size()
		_summary.visible = false
		_banner_t = 0.0
		_away_title.text = "%s HAVE THE BALL" % game.off_team.nickname.to_upper()
		var lines: Array[String] = []
		for i in range(maxi(_away_from, game.play_log.size() - 9), game.play_log.size()):
			lines.append("%s   %s" % [_down_short(game.play_log[i]), game.play_log[i].summary()])
		_away_body.text = "\n".join(lines)
	elif _away_from >= 0:
		# Back on the field: say how it ended.
		var n := game.play_log.size() - _away_from
		_away_from = -1
		if n > 0 and game.state != FootballMatch.State.GAME_OVER:
			_banner.text = ""
			_banner_sub.text = "%d play%s: %s" % [n, "" if n == 1 else "s", game.play_log.back().summary()]
			_banner_t = 4.0


func _on_play_ended(title: String, sub: String) -> void:
	_banner.text = title
	_banner_sub.text = sub
	_banner_t = 2.4
	var col := Color.WHITE
	match game.last_outcome:
		"touchdown", "field_goal", "try_good", "kick_td", "return_td", "recovered":
			col = Look.GOLD
		"interception", "turnover_downs", "safety", "missed_fg", "try_failed", "blocked_kick", "return_safety":
			col = Look.BAD
		"first_down":
			col = Look.GOOD
	_banner.add_theme_color_override("font_color", col)


## A timeout, the two-minute warning, a delay of game. It takes the place of
## the last play's result, which has been up for a while by then, except when
## it came with it.
func _on_announced(title: String, sub: String) -> void:
	if game.state == FootballMatch.State.LIVE or (game.state == FootballMatch.State.POST_PLAY and game.state_t < 0.05):
		_banner_after = [title, sub]
		return
	_banner.text = title
	_banner_sub.text = sub
	_banner.add_theme_color_override("font_color", GOLD)
	_banner_t = 2.0


func _score_line() -> String:
	var r := game.rules
	return "%s  %d     %s  %d" % [game.teams[0].full_name(), r.score[0], game.teams[1].full_name(), r.score[1]]


func _on_state_changed(s: int) -> void:
	_summary.visible = s in [FootballMatch.State.DRIVE_OVER, FootballMatch.State.BREAK, FootballMatch.State.GAME_OVER]
	match s:
		FootballMatch.State.DRIVE_OVER:
			var d := game.drive
			var titles := {
				"touchdown": "TOUCHDOWN DRIVE",
				"interception": "DRIVE ENDED: INTERCEPTION",
				"turnover_downs": "DRIVE ENDED: TURNOVER ON DOWNS",
				"safety": "DRIVE ENDED: SAFETY",
			}
			_summary_title.text = titles.get(d.outcome, "DRIVE OVER")
			var lines: Array[String] = []
			lines.append("%d plays, %d yards" % [d.plays, int(floor(d.yards_gained() + 0.5))])
			lines.append("")
			var first := maxi(0, d.log.size() - 10)
			for i in range(first, d.log.size()):
				var r := d.log[i]
				lines.append("%s   %s" % [_down_short(r), r.summary()])
			_summary_body.text = "\n".join(lines)
			_summary_foot.text = "Enter / Space / (A): new drive"
		FootballMatch.State.BREAK:
			_summary_title.text = game.break_title
			var lines: Array[String] = [_score_line()]
			if game.break_sub != "":
				lines.append("")
				lines.append(game.break_sub)
			_summary_body.text = "\n".join(lines)
			_summary_foot.text = "Enter / Space / (A): continue" if not humans().is_empty() else ""
		FootballMatch.State.GAME_OVER:
			var r := game.rules
			var w := r.winner()
			_summary_title.text = "FINAL: TIE GAME" if w < 0 else "FINAL: %s WIN" % game.teams[w].nickname.to_upper()
			var lines: Array[String] = [_score_line(), ""]
			var first := maxi(0, r.scoring.size() - 12)
			for i in range(first, r.scoring.size()):
				lines.append(r.scoring[i])
			_summary_body.text = "\n".join(lines)
			if humans().is_empty():
				_summary_foot.text = ""
			elif game.replay:
				_summary_foot.text = "Enter / Space / (A): play again   ·   Esc / Start: menu"
			else:
				_summary_foot.text = "Enter / Space / (A): continue"
	if s == FootballMatch.State.PLAY_CALL and game.rules != null:
		_announce_arrival()


## A new possession gets a line of its own, so nobody is surprised to find
## themselves on the other side of the ball.
func _announce_arrival() -> void:
	var text := ""
	match game.arrival:
		"kickoff":
			text = "KICKOFF: touchback"
		"free_kick":
			text = "Free kick after the safety"
		"kick_from_kickoff":
			text = "%s kick off" % game.off_team.nickname
		"kick_from_free_kick":
			text = "%s kick off from their 20 after the safety" % game.off_team.nickname
		"kick_out":
			text = "Out of bounds: %s ball at the %s" % [game.off_team.nickname, FieldGeo.yard_line_text(game.drive.ball_on)]
		"downs", "interception", "punt", "missed_fg", "touchback", "kick_return", "recovered", "blocked_kick":
			text = "%s ball" % game.off_team.nickname
			if game.drive.free_only:
				text = "No time left, but %s may still kick from the spot of the fair catch" % game.off_team.nickname
			elif game.drive.after_fair:
				text += ". They may kick for three from here"
		"try":
			text = "%s: kick for one or play for two" % game.off_team.nickname
	if text == "":
		return
	_banner_sub.text = text
	if _banner_t <= 0.0:
		_banner.text = ""
	_banner_t = maxf(_banner_t, 2.0)
	game.arrival = ""


func _down_short(r: PlayResult) -> String:
	if r.type == "kickoff":
		return "Kickoff"
	var ord: String = ["1st", "2nd", "3rd", "4th"][clampi(r.down, 1, 4) - 1]
	return "%s & %d at %s" % [ord, maxi(1, int(floor(r.to_go + 0.5))), FieldGeo.yard_line_text(r.start_yards)]


func _process(dt: float) -> void:
	if online != null:
		online.muted = _pause.visible
		for p: PlayCallScreen in _panels:
			p.hushed = _pause.visible
	var d := game.drive
	_down.text = d.down_text()
	_spot.text = FieldGeo.yard_line_text(d.ball_on)
	if game.rules != null:
		var r := game.rules
		_clock.text = "%s  %s" % [r.quarter_text(), r.clock_text()]
		_clock.add_theme_color_override("font_color", GOLD if r.last_two() else Color.WHITE)
		var waiting := game.state in [FootballMatch.State.POST_PLAY, FootballMatch.State.PLAY_CALL, FootballMatch.State.PRE_SNAP] and not d.is_try and not r.period_done()
		_play_clock.text = ":%02d" % int(ceil(r.play_clock)) if waiting else ""
		_play_clock.add_theme_color_override("font_color", Look.BAD if r.play_clock <= 5.0 else SOFT)
		for i in 2:
			for n in _timeouts[i].get_child_count():
				(_timeouts[i].get_child(n) as ColorRect).modulate.a = 1.0 if n < r.timeouts[i] else 0.2
			_team_scores[i].text = str(r.score[i])
			_team_dots[i].modulate.a = 1.0 if game.poss == i else 0.0
		_drive.text = ""
		_session.text = ""
	else:
		_drive.text = "Drive: %d plays, %d yds" % [d.plays, int(floor(d.yards_gained() + 0.5))]
		var given := game.is_human(game.def_input) and not game.is_human(game.input)
		_session.text = "%s: %d of %d drives" % ["Touchdowns given up" if given else "Touchdowns", game.session["touchdowns"], game.session["drives"]]

	_update_away()
	_banner_t = maxf(0.0, _banner_t - dt)
	if not _banner_after.is_empty() and _banner_t < 0.9 and game.state != FootballMatch.State.LIVE:
		var next := _banner_after
		_banner_after = []
		_on_announced(next[0], next[1])
	var a := clampf(_banner_t / 0.5, 0.0, 1.0)
	_banner.modulate.a = a
	_banner_sub.modulate.a = a
	_band.modulate.a = a
	_band.queue_redraw()

	for i in _hints.size():
		var text := _hint_text(_hint_for[i])
		if _hints.size() > 1:
			# Two of these share the bottom of the screen: set them tighter.
			text = text.replace("   ·   ", "  ·  ").replace("Protection", "Protect").replace("Hot route", "Route").replace("Play art", "Art")
		_hints[i].text = text


## At the line in a kicking formation. A fake says exactly what the kick does.
func _kick_hint(human: HumanInput) -> String:
	var k := game.kicking
	var snap := "Start the kick" if k.seems.teed or k.how == "place" else "Snap"
	var line := "%s: Aim   ·   %s: %s" % [_g(human, "move"), _g(human, "snap"), snap]
	if game.play.unit in ["punt", "fg"] and not k.seems.free:
		line += "   ·   %s: Fake run   ·   %s: Fake pass" % [_g(human, "lb"), _g(human, "rb_line")]
	return line + "   ·   %s: Pause" % _g(human, "pause")


## With the kicker on the ball, or a kick on its way down.
func _live_kick_hint(who: InputProvider, human: HumanInput) -> String:
	var k := game.kicking
	if k.stage == KickPlay.Stage.HELD:
		if game.input == who:
			var next: String = {KickMeter.Stage.WAIT: "Start the kick", KickMeter.Stage.POWER: "Set the power", KickMeter.Stage.ACCURACY: "Set the accuracy"}.get(k.meter.stage, "")
			var line := "%s: %s" % [_g(human, "snap"), next] if next != "" else ""
			return line + "   ·   %s: Run with it" % _g(human, "move") if k.seems.moves and next != "" else line
		return "%s: Switch" % _g(human, "east")
	if game.def_input == who and k.stage == KickPlay.Stage.AWAY and not k.at_goal():
		return "%s: Fair catch   ·   %s: Move under it   ·   %s: Switch" % [_g(human, "north"), _g(human, "move"), _g(human, "east")]
	return ""


func _g(who: HumanInput, control: String) -> String:
	return Glyphs.label(control, who.style())


## What this person can do right now, in the names of their own device.
func _hint_text(who: InputProvider) -> String:
	var busy := [FootballMatch.State.PLAY_CALL, FootballMatch.State.DRIVE_OVER, FootballMatch.State.BREAK, FootballMatch.State.GAME_OVER]
	if game.state in busy:
		return ""
	var human := who as HumanInput
	if human == null:
		return "Demo: the computer is playing both sides"
	var tag := "%s  " % human.label if human.label != "" else ""
	var on_ball := game.ball_provider() == who
	var chasing := game.chase_provider() == who
	match game.state:
		FootballMatch.State.PRE_SNAP:
			if game.input == who:
				if human.menu.open != LineMenu.Open.NONE:
					return ""
				if game.can_call() and _hints.size() > 1:
					# Half a screen each: the rest is in the pause menu.
					return "%s%s: Snap   ·   %s: Protection   ·   %s: Hot route   ·   %s: Flip   ·   %s: Ratings" % [
						tag, _g(human, "snap"), _g(human, "lb"), _g(human, "rb_line"), _g(human, "flip"), _g(human, "ratings")]
				if game.can_call():
					return "%s%s: Snap   ·   %s: Protection   ·   %s: Hot route   ·   %s: Joker   ·   %s: Flip   ·   %s: Play art   ·   %s: Ratings" % [
						tag, _g(human, "snap"), _g(human, "lb"), _g(human, "rb_line"), _g(human, "away"), _g(human, "flip"), _g(human, "art"), _g(human, "ratings")]
				if game.kicking != null:
					return tag + _kick_hint(human)
				return "%s%s: Snap   ·   %s: Flip   ·   %s: Play art   ·   %s: Ratings   ·   %s: Pause" % [
					tag, _g(human, "snap"), _g(human, "flip"), _g(human, "art"), _g(human, "ratings"), _g(human, "pause")]
			if chasing:
				return "%s%s: Pick your defender   ·   %s: Pause" % [tag, _g(human, "bumpers"), _g(human, "pause")]
		FootballMatch.State.LIVE:
			if game.phase == FootballMatch.Phase.KICK:
				return tag + _live_kick_hint(who, human)
			if on_ball and game.kicking != null and game.returning and game.carrier != null and game.carrier.position.z < -FC.GOAL_Z:
				return "%s%s: Take a knee   ·   %s: Sprint out of it" % [tag, _g(human, "west"), _g(human, "sprint")]
			if game.input == who and game.option_open() and not game.play.option.is_empty():
				match game.play.option["kind"]:
					"handoff":
						return "%sDo nothing: Hand off   ·   %s: Keep it" % [tag, _g(human, "keep")]
					"rpo":
						return "%sDo nothing: Hand off   ·   A receiver's button: Pull it and throw" % tag
					"rpo_keep":
						return "%sDo nothing: Hand off   ·   %s: Keep it   ·   A receiver's button: Throw" % [tag, _g(human, "keep")]
					"pitch":
						return "%s%s: Pitch   ·   %s: Sprint   ·   %s: Juke   ·   %s: Dive" % [
							tag, _g(human, "pitch"), _g(human, "sprint"), _g(human, "juke"), _g(human, "west")]
			if on_ball and game.phase == FootballMatch.Phase.QB:
				return "%sThrow: tap lob / press touch / hold bullet   ·   %s: Sidestep   ·   %s: Sprint   ·   %s: Throw away" % [
					tag, _g(human, "pocket"), _g(human, "sprint"), _g(human, "away")]
			if game.input == who and game.phase == FootballMatch.Phase.AIR and not game.returning:
				return "%sCatch, as the ring closes into the green   ·   %s: Aggressive   ·   %s: Run after catch   ·   %s: Possession" % [
					tag, _g(human, "north"), _g(human, "west"), _g(human, "south")]
			if on_ball and game.phase in [FootballMatch.Phase.CARRIER, FootballMatch.Phase.RETURN] and game.user != null:
				return "%s%s: Sprint   ·   %s: Juke   ·   %s: Spin   ·   %s: Truck   ·   %s: Dive" % [
					tag, _g(human, "sprint"), _g(human, "juke"), _g(human, "east"), _g(human, "south"), _g(human, "west")]
			if chasing and game.ball.state == Ball.S.PASS:
				return "%sHold   ·   %s: Intercept   ·   %s: Swat   ·   %s: Hit the receiver   ·   %s: Switch" % [
					tag, _g(human, "north"), _g(human, "west"), _g(human, "south"), _g(human, "east")]
			if chasing:
				return "%s%s: Switch   ·   %s: Big hit   ·   %s: Wrap up / shed   ·   %s: Strafe   ·   %s: Sprint" % [
					tag, _g(human, "east"), _g(human, "hitstick"), _g(human, "south"), _g(human, "strafe"), _g(human, "sprint")]
	return ""
