class_name PageStart
extends FrPage
## The last step of setting a league up: a summary, anything that still
## needs fixing, and the button that starts the fantasy draft.


func build() -> void:
	FrUI.heading(self, "READY TO DRAFT?")
	var r := fr.rules
	var lines: Array[String] = []
	lines.append("%d teams in %d conference%s. You run the %s." % [
		fr.teams.size(), r.conferences.size(), "" if r.conferences.size() == 1 else "s", fr.user().full_name()])
	var fewest := r.most_games()
	for ci in r.conferences.size():
		fewest = mini(fewest, int(r.sched(ci)["games"]))
	lines.append("%s games each over %d weeks, %d-minute quarters." % [
		str(fewest) if fewest == r.most_games() else "%d to %d" % [fewest, r.most_games()], fr.schedule.size(), int(r.quarter_len / 60.0)])
	var scopes := r.scopes()
	var per_bracket := r.field_size((scopes[0]["teams"] as Array).size())
	if scopes.size() == 1:
		lines.append("%d teams make the playoffs%s." % [per_bracket, ", in one bracket for every conference" if r.conferences.size() > 1 else ""])
	else:
		var names: Array[String] = []
		for sc: Dictionary in scopes:
			names.append(String(sc["name"]))
		lines.append("%d playoff brackets of up to %d teams (%s), then a championship." % [scopes.size(), per_bracket, "; ".join(names)])
	if r.rescue:
		lines.append("An odd team out in the playoffs is joined by the best loser of the round before.")
	lines.append("")
	lines.append("The fantasy draft is a snake draft of %d rounds: every team builds its whole roster from one pool of players. The order is drawn at random and turns round each round." % Ratings.ROSTER_SIZE)
	lines.append("Once it starts, the teams are fixed. The rules can still be changed before each season.")
	for line: String in lines:
		FrUI.note(self, line, Color.WHITE, 16)
	FrUI.gap(self)
	var problems := fr.setup_problems()
	FrUI.problems(self, problems)
	for line: String in fr.colour_clashes():
		FrUI.note(self, "•  %s" % line, FrUI.GOLD)
	for line: String in fr.schedule_notes:
		FrUI.note(self, "•  %s" % line, FrUI.SOFT)
	FrUI.gap(self)
	var row := FrUI.hbox(self)
	var go := FrUI.button(row, "Start the fantasy draft", _start, "start")
	go.custom_minimum_size = Vector2(280, 44)
	go.disabled = not problems.is_empty()
	FrUI.fill(self)


func _start() -> void:
	if fr.begin_fantasy_draft():
		touch()
