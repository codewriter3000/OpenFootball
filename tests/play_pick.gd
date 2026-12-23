extends RefCounted
## Finds the play a test or a tool means by what it calls it. Shared by the
## unit tests and the play tracer. Load it with preload: it is not a named class.
##
## A play is asked for as "Name" or as "Formation/Name". A bare name that
## several plays share means the one that has always had it, when there is
## exactly one such; otherwise nothing is picked and the answer says why, so
## that a test never quietly runs against a different play from the one it
## was written for.

## The plays and defensive calls the game had before a name could be used in
## more than one formation, by id. This list is never added to.
const ORIGINALS := [
	"singleback.inside_zone", "singleback.outside_toss", "shotgun.slants", "singleback.curl_flat",
	"shotgun.four_verticals", "singleback.pa_post", "singleback.pa_naked", "singleback.pa_boot",
	"shotgun.shallow_cross", "shotgun.drive", "shotgun.post_wheel", "shotgun.strum", "shotgun.texas",
	"shotgun.smash", "shotgun.spot", "shotgun.y_cross", "shotgun.ohio",
	"shotgun.zone_read", "shotgun.power_read", "shotgun.speed_option", "shotgun.orbit_option",
	"shotgun.rpo_slant", "shotgun.rpo_bubble", "shotgun.rpo_flat_keeper", "shotgun.rpo_stick_keeper",
	"special.punt", "special.field_goal", "special.extra_point",
	"4_3_base.cover_2", "4_3_base.tampa_2", "4_3_base.cover_3", "4_3_base.cover_1_man",
	"4_3_pressure.man_blitz", "4_3_base.cover_4", "4_3_base.cover_2_man", "4_3_pressure.goal_line",
]


## {"play": the play in `list` that `text` means, or null, "why": why none
## was picked}. `list` holds PlayData or DefPlayData.
static func pick(list: Array, text: String) -> Dictionary:
	var found := _called(list, "", text)
	var formation := ""
	if found.is_empty() and text.contains("/"):
		formation = text.get_slice("/", 0)
		found = _called(list, formation, text.substr(formation.length() + 1))
	if found.is_empty():
		return {"play": null, "why": "There is no play called '%s'." % text}
	if found.size() == 1:
		return {"play": found[0], "why": ""}
	var first := found.filter(func(p: Variant) -> bool: return p.id in ORIGINALS)
	if formation == "" and first.size() == 1:
		return {"play": first[0], "why": ""}
	var ids: Array = found.map(func(p: Variant) -> String: return "%s/%s (%s)" % [p.formation, p.name, String(p.id).replace("\n", " ")])
	return {"play": null, "why": "'%s' could be any of %d plays; say which as Formation/Name: %s." % [text, found.size(), ", ".join(PackedStringArray(ids))]}


static func _called(list: Array, formation: String, name: String) -> Array:
	var out: Array = []
	for p: Variant in list:
		if p.name == name and (formation == "" or p.formation == formation):
			out.append(p)
	return out
