class_name PlayerData
extends RefCounted
## One player's identity and ratings (0-99).

var full_name := ""
var number := 0
var pos := ""
var skin := 0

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
var coverage := 30
var pass_block := 30
var run_block := 30
var pass_rush := 30
var kick_power := 30
var kick_acc := 30


func last_name() -> String:
	var parts := full_name.split(" ")
	return parts[parts.size() - 1]
