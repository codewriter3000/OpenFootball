class_name Brain
extends RefCounted
## Base class for AI assignments. A brain's only job is to set the player's
## `want_vel` (and optionally `face_dir`) each tick. The default stands still.

func tick(p: Player, _g: FootballMatch, _dt: float) -> void:
	p.want_vel = Vector3.ZERO


## Where this player expects to be in `t` seconds. Used to lead passes.
func predict(p: Player, t: float) -> Vector3:
	return p.position + p.vel * t


## How good he is at changing direction, for what he is doing (0-99).
func turn_skill(p: Player) -> float:
	return (p.data.agility + p.data.awareness) * 0.5


## The share of his speed a man gives up in a right-angle turn.
func turn_loss(_p: Player) -> float:
	return Player.TURN_LOSS


## The footwork shown when he plants to change direction: "cut", "break_lb",
## "break_db" or "" for none.
func cut_anim(_p: Player) -> String:
	return ""
