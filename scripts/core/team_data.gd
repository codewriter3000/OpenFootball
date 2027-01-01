class_name TeamData
extends RefCounted
## A fictional team: identity, uniform colours and a role -> PlayerData roster.

var city := ""
var nickname := ""
var abbr := ""
var primary := Color.WHITE       # the two colours the whole uniform is made from
var secondary := Color.BLACK
var kit := 0                     # Uniform.HOME or Uniform.AWAY
# The kit itself, filled in by Uniform.dress.
var jersey := Color.WHITE
var numbers := Color.BLACK
var helmet := Color.WHITE
var pants := Color.WHITE
var accent := Color.GRAY         # helmet stripe
var trim := Color.GRAY           # sleeve stripes
var pants_stripe := Color.GRAY
var socks := Color.GRAY
var roster := {}
var bench := {}                  # who comes on for another grouping (Personnel.BENCH, DefPersonnel.BENCH) -> PlayerData
var scheme := DefScheme.DEFAULT  # the coverage its defense is built on


func full_name() -> String:
	return "%s %s" % [city, nickname]
