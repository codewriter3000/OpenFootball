class_name InputProvider
extends Node
## What the match asks of whoever is controlling a team. HumanInput answers
## from the keyboard or a gamepad; BotInput answers with decisions, which lets
## the whole game play itself for testing.
##
## The same provider runs its team's offense and its defense. The match only
## asks the questions that apply to the side it is on at that moment.

## Colour of the ring under the player this provider is steering.
var tint := Color(1.0, 0.9, 0.2)

## His offense is chewing the clock, as the match goes by it (see wants_chew()).
var chewing := false

## Called once per simulation tick before anything else is asked.
func tick(_g: FootballMatch, _dt: float) -> void:
	pass

## Called at the snap so held buttons do not leak into the new play.
func reset() -> void:
	pass

## The player he is steering has just run into somebody, been blocked, or been
## in a tackle. `strength` is 0..1. Only for feel: nothing in the rules asks.
func felt_contact(_strength: float) -> void:
	pass

## x = right, y = upfield, length 0..1.
func move_vector() -> Vector2:
	return Vector2.ZERO

func sprint_held() -> bool:
	return false

func snap_pressed() -> bool:
	return false

## A call at the line this tick, or {}:
##   {"kind": "protection", "id": a PassProtection call}
##   {"kind": "hot", "index": receiver button, "route": a RouteLibrary.HOT id}
##   {"kind": "joker"}
func line_call(_g: FootballMatch) -> Dictionary:
	return {}

## Run the play the other way (see FootballMatch.flip_play).
func flip_pressed() -> bool:
	return false

## True while he is busy with a menu or the ratings at the line. A man in
## motion waits until he is not.
func at_menu() -> bool:
	return false

## Option plays: true once the quarterback has been told, since the snap, to
## keep it instead of handing it off.
func keep_called() -> bool:
	return false

## Option plays: pitch it, on the tick it is asked for.
func pitch_pressed() -> bool:
	return false

## The receiver whose button is being held, or -1: where the passer looks.
func eyeing() -> int:
	return -1

func confirm_pressed() -> bool:
	return false

func show_art_held() -> bool:
	return false

## Before the snap: show everybody's ratings.
func ratings_held() -> bool:
	return false

## {} or {"index": receiver button, "power": 0..1} (low = lob, high = bullet),
## with "style" if he picked one, and "height" (FC.HIGH or LOW) if he put it there.
func throw_request(_g: FootballMatch) -> Dictionary:
	return {}

## Where a pass thrown now would be put: FC.LEVEL, HIGH or LOW. It only counts
## where the match lets him choose (FootballMatch.may_place).
func pass_height() -> int:
	return FC.LEVEL

func throw_away_pressed() -> bool:
	return false

## A Player.Move value.
func carrier_move() -> int:
	return Player.Move.NONE

## The passer's small steps in the pocket (the right stick). x = right,
## y = upfield, length 0..1. He keeps his eyes downfield and his feet set.
func pocket_vector() -> Vector2:
	return Vector2.ZERO

## False when there is no right stick to do it with: a person at the keyboard.
func has_right_stick() -> bool:
	return true

## A flick of the right stick this tick, as a direction, else zero. A passer
## sidesteps that way; a defender throws himself that way at the runner.
func flick() -> Vector2:
	return Vector2.ZERO

## With the ball in the air: how the receiver should go for it (FC.CATCH_*),
## or FC.CATCH_NONE to leave it to him.
func catch_pressed() -> int:
	return FC.CATCH_NONE

## A play to call, or null to leave the choice to the play-call screen.
func pick_play(_g: FootballMatch) -> PlayData:
	return null

## He has picked a play, or a call, on the play-call screen. It is made at once
## here; NetInput sends it to the other machine first.
func choose_play(g: FootballMatch, p: PlayData) -> void:
	g.call_play(p)


func choose_defense(g: FootballMatch, d: DefPlayData) -> void:
	g.call_defense(d)


## True from when he has picked one until the match has it.
func has_chosen() -> bool:
	return false


# ------------------------------------------------------------- between plays

## Just after a play: "no_huddle" or "spike" for as long as he is asking for
## it, else "". It has to be held for a moment (FootballMatch.TEMPO_HOLD).
func tempo_held(_g: FootballMatch) -> String:
	return ""

## Call a timeout, on the tick it is asked for. Asked of both sides.
func timeout_pressed(_g: FootballMatch) -> bool:
	return false

## The seconds a huddle takes off a running clock before he lines up.
func huddle_time(g: FootballMatch) -> float:
	return g.rules.chew_time() if chewing else GameState.HUDDLE

## Whether he has asked for the clock to be chewed: his huddles then run the
## play clock down to GameState.CHEW_TO. `chewing` is what the match goes by.
## NetInput keeps what he has asked for apart from it until it has been sent.
func wants_chew() -> bool:
	return chewing

func set_chew(on: bool) -> void:
	chewing = on


# ------------------------------------------------------------------ kicks

## Turning the aim of a kick: -1 left to 1 right.
func kick_aim(_g: FootballMatch) -> float:
	return 0.0

## The meter's button, on the tick it is pressed: start, power, accuracy.
func kick_pressed(_g: FootballMatch) -> bool:
	return false

## At the line in a kicking formation: "run" or "pass" to make it a fake, else "".
func fake_pressed() -> String:
	return ""

## Waiting for a kick: wave for a fair catch.
func fair_catch_pressed() -> bool:
	return false

## With a kick in his own end zone: down on one knee.
func knee_pressed() -> bool:
	return false


# ------------------------------------------------------------------ defense

## True if this provider steers one defender itself. When false the whole
## defense plays its assignments (and a turnover is run back by the computer).
func manual_defense() -> bool:
	return false

## A defensive call, or null to leave the choice to the play-call screen.
func pick_defense(_g: FootballMatch) -> DefPlayData:
	return null

## Take over the defender nearest the ball.
func switch_pressed() -> bool:
	return false

## Before the snap: -1 or +1 to step through the defenders, else 0.
func cycle_defender() -> int:
	return 0

## Fight off the blocker he is tied up with.
func shed_pressed() -> bool:
	return false

## Stay square to the ball and shuffle: slower, but he changes direction at once.
func strafe_held() -> bool:
	return false

## With the ball in the air: what he does about it (FC.PLAY_*), for as long
## as it is held.
func ball_play_held() -> int:
	return FC.PLAY_NONE

## With a runner to bring down: FC.TACKLE_AGGRESSIVE or FC.TACKLE_CONSERVATIVE
## on the tick it is asked for, else FC.TACKLE_NONE.
func tackle_pressed() -> int:
	return FC.TACKLE_NONE
