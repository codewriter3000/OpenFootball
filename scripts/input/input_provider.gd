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

## Called once per simulation tick before anything else is asked.
func tick(_g: FootballMatch, _dt: float) -> void:
	pass

## Called at the snap so held buttons do not leak into the new play.
func reset() -> void:
	pass

## x = right, y = upfield, length 0..1.
func move_vector() -> Vector2:
	return Vector2.ZERO

func sprint_held() -> bool:
	return false

func snap_pressed() -> bool:
	return false

func confirm_pressed() -> bool:
	return false

func show_art_held() -> bool:
	return false

## {} or {"index": receiver button, "power": 0..1} (low = lob, high = bullet).
func throw_request(_g: FootballMatch) -> Dictionary:
	return {}

func throw_away_pressed() -> bool:
	return false

## A Player.Move value.
func carrier_move() -> int:
	return Player.Move.NONE

## A play to call, or null to leave the choice to the play-call screen.
func pick_play(_g: FootballMatch) -> PlayData:
	return null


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

## Leave his feet for a tackle.
func dive_pressed() -> bool:
	return false

## Fight off the blocker he is tied up with.
func shed_pressed() -> bool:
	return false

## Run to where the pass is coming down.
func ball_hawk_held() -> bool:
	return false
