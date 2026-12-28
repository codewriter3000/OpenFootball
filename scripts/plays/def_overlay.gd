class_name DefOverlay
extends RefCounted
## What the defense has chosen at the line, on top of the call it made in the
## huddle. It is kept apart from the call so that the call itself is never
## altered, and so that the choices are still there after the offense flips
## its play or sends a man in motion and the defense has to line up again.
##
## The package belongs to the call: it is kept as the call was drawn, and goes
## over to the other side with it when the offense flips. A commit is a guess
## about where the ball is going on the field in front of the player: its side
## is a side of the screen, and no flip turns it round.

const COMMIT_RUN := "run"
const COMMIT_PASS := "pass"

var stunt := {}          # the package laid over the call (see StuntPackage); empty = none
var stunt_side := 0      # the side of the call it is wanted on: -1, 1, or 0 for as it is drawn
var commit := ""         # "" (no guess), COMMIT_RUN or COMMIT_PASS
var commit_side := 0     # a run commit: -1 left, 0 up the middle, 1 right, as the screen has it
var show_fits := false   # the player has asked to see who fits where


## An overlay with nothing chosen.
static func plain() -> DefOverlay:
	return DefOverlay.new()


## True when nothing has been chosen: the call is played exactly as called.
func is_plain() -> bool:
	return stunt.is_empty() and stunt_side == 0 and commit == "" and commit_side == 0 and not show_fits


## True when the call's assignments are the huddle's: no package is laid over them.
func keeps_the_call() -> bool:
	return stunt.is_empty()


## Forgets everything, for the next play.
func clear() -> void:
	stunt = {}
	stunt_side = 0
	commit = ""
	commit_side = 0
	show_fits = false
