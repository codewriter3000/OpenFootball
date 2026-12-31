class_name PlayerData
extends RefCounted
## One player's identity and ratings (0-99).

## Saved in this order, so a new one goes on the end.
const RATINGS := [
	"speed", "accel", "agility", "strength", "awareness", "throw_power", "throw_acc",
	"catching", "break_tackle", "tackle", "man_coverage", "pass_block", "run_block", "pass_rush",
	"kick_power", "kick_acc", "zone_coverage", "route_running", "footwork",
	"block_shed", "power_move", "finesse_move", "hit_power", "pursuit", "play_recognition",
	"press", "ball_skills",
]

var full_name := ""
var number := 0
var pos := ""
var skin := 0

# Franchise only.
var id := 0
var age := 25
var potential := 0               # the overall he can grow into
var ovr := 0                     # overall at his own position, kept by Ratings.refresh

var speed := 50
var accel := 50
var agility := 50
var strength := 50
var awareness := 50
var throw_power := 30
var throw_acc := 30
var catching := 40
var break_tackle := 40
var tackle := 40
var man_coverage := 30           # staying with one receiver
var zone_coverage := 30          # reading routes and throws from a zone
var route_running := 40          # how sharply he comes out of a cut
var footwork := 40               # linemen: getting their feet where the rush is won
var pass_block := 30
var run_block := 30
var pass_rush := 30
var kick_power := 30
var kick_acc := 30
var block_shed := 40             # getting off a block to make the play
var power_move := 30             # rushing the passer through his blocker
var finesse_move := 30           # rushing the passer around his blocker
var hit_power := 40              # how hard he hits when he gets there
var pursuit := 50                # the angle he takes to a man with the ball
var play_recognition := 50       # how soon he sees what the play is
var press := 30                  # jamming a receiver at the line
var ball_skills := 40            # playing the ball in the air


## How he was made to look, or null for a man nobody has touched, who looks the
## way his name says (see looks()).
var look: PlayerLook = null
var _own_look: PlayerLook
var _own_for := ""


## What he looks like, whether anyone has chosen it or not.
func looks() -> PlayerLook:
	if look != null:
		return look
	var who := "%d %s %s %d %d %d" % [id, full_name, pos, number, skin, age]
	if _own_look == null or _own_for != who:
		_own_look = PlayerLook.default_for(self)
		_own_for = who
	return _own_look


func last_name() -> String:
	var parts := full_name.split(" ")
	return parts[parts.size() - 1]


func to_dict() -> Dictionary:
	var r: Array[int] = []
	for key: String in RATINGS:
		r.append(get(key))
	var out := {"id": id, "name": full_name, "num": number, "pos": pos, "skin": skin, "age": age, "pot": potential, "r": r}
	if look != null:
		out["look"] = look.to_dict()
	return out


static func from_dict(d: Dictionary) -> PlayerData:
	var p := PlayerData.new()
	p.id = int(d.get("id", 0))
	p.full_name = String(d.get("name", ""))
	p.number = int(d.get("num", 0))
	p.pos = String(d.get("pos", ""))
	p.skin = int(d.get("skin", 0))
	p.age = int(d.get("age", 25))
	p.potential = int(d.get("pot", 0))
	var r: Array = d.get("r", [])
	for i in mini(r.size(), RATINGS.size()):
		p.set(RATINGS[i], int(r[i]))
	if d.get("look") is Dictionary:
		p.look = PlayerLook.from_dict(d["look"])
	return p
