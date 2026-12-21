class_name LineMenu
extends RefCounted
## What is on the two quick menus at the line of scrimmage, and how a press
## moves through them. It holds no input code, so it can be tested on its own
## and the HUD can draw it.
##
## Protection: left, up and right make the calls on a page, down turns it.
## Hot route: pick the receiver with his throw button, then a direction.

enum Open { NONE, PROTECTION, HOT }

## [left, up, right] on each page. The last one is for play action only.
const PAGES := [
	["slide_left", "man", "slide_right"],
	["half_left", "big", "half_right"],
	["tom", "fan", "stay"],
	["scan", "free", "mike"],
	["naked", "", "boot"],
]
const ROUTES := {"left": "slant", "right": "out_5", "up": "go", "down": "hitch", "south": "flat"}

var open: int = Open.NONE
var page := 0
var receiver := -1               # hot route: whose route is being changed


func close() -> void:
	open = Open.NONE
	page = 0
	receiver = -1


func show_protection() -> void:
	close()
	open = Open.PROTECTION


func show_hot() -> void:
	close()
	open = Open.HOT


func pages(play_action: bool) -> int:
	return PAGES.size() if play_action else PAGES.size() - 1


## A direction pressed ("left", "right", "up", "down", or "south" for the
## bottom button). Returns the call it makes, or {}.
func press(way: String, play_action: bool) -> Dictionary:
	match open:
		Open.PROTECTION:
			if way == "down":
				page = (page + 1) % pages(play_action)
				return {}
			var at := ["left", "up", "right"].find(way)
			if at < 0 or PAGES[page][at] == "":
				return {}
			var id: String = PAGES[page][at]
			if id != "mike":
				close()         # the Mike can be stepped along with more presses
			return {"kind": "protection", "id": id}
		Open.HOT:
			if receiver < 0 or not ROUTES.has(way):
				return {}
			var out := {"kind": "hot", "index": receiver, "route": ROUTES[way]}
			close()
			return out
	return {}
