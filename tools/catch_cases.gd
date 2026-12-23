class_name CatchCases
extends RefCounted
## The situations the catch lab stages (see catch_lab.gd). Each is one pass to
## the X receiver, described in his own terms so it reads the same wherever it
## is put on the field.
##
##   run_dir    which way he is running, as (x, z) on the field (-z is upfield)
##   run_speed  share of his top speed (0 = standing, facing the passer)
##   spot       where he will be when the ball arrives: (yards right of the
##              ball's spot, yards past the line of scrimmage)
##   pass       FC.LOB, TOUCH or BULLET (sets the flight time), or "flight" in seconds
##   miss       how far off him the ball is thrown: (to his right, up, ahead of him)
##   line       true = he holds his line and speed whatever the ball does;
##              false = he goes and gets it, as he would in a game
##   style      the catch that is called (FC.CATCH_*), and
##   press      how long before the ball gets there it is called
##   catching   his catching rating for this pass (and "agility", "awareness")
##   defs       defenders: {"role", "at": (to his right, 0, ahead of him),
##              "pace": share of his speed, "brain": "keep" or "still",
##              "play": FC.PLAY_* for one a person is steering}
##   expect     what has to happen for a seed to be used: "type" is complete,
##              incomplete or interception; "event" a piece of the play's trace;
##              "kind" the catch kind; "down" true if he ends on the ground
##   post       frames to carry on after the ball is touched

const ALL := [
	{
		"name": "stride", "about": "Crossing route, ball on his chest, taken in stride",
		"run_dir": Vector2(1, 0), "run_speed": 0.95, "spot": Vector2(2, 9), "pass": FC.TOUCH,
		"style": FC.CATCH_RAC, "expect": {"type": "complete"},
	},
	{
		"name": "curl", "about": "Standing, facing the passer, ball at his chest",
		"run_speed": 0.0, "spot": Vector2(8, 11), "pass": FC.BULLET,
		"expect": {"type": "complete"},
	},
	{
		"name": "high", "about": "Standing, ball over his head",
		"run_speed": 0.0, "spot": Vector2(-7, 12), "pass": FC.TOUCH, "miss": Vector3(0, 0.85, 0),
		"expect": {"type": "complete"},
	},
	{
		"name": "low", "about": "Coming back to it, ball at his shins",
		"run_dir": Vector2(0, 1), "run_speed": 0.45, "spot": Vector2(9, 12), "pass": FC.BULLET, "miss": Vector3(0, -1.0, 0),
		"expect": {"type": "complete"},
	},
	{
		"name": "jump", "about": "Lob, aggressive catch called on time",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(12, 22), "pass": FC.LOB,
		"style": FC.CATCH_AGGRESSIVE, "press": 0.36, "expect": {"type": "complete"},
	},
	{
		"name": "jump_early", "about": "The same lob with the catch called far too early",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(12, 22), "pass": FC.LOB,
		"style": FC.CATCH_AGGRESSIVE, "press": 0.8, "expect": {"type": "complete"},
	},
	{
		"name": "shoulder", "about": "Go route, lob dropping over his shoulder in stride",
		"run_dir": Vector2(0, -1), "run_speed": 0.97, "spot": Vector2(14, 34), "pass": FC.LOB,
		"expect": {"type": "complete"},
	},
	{
		"name": "back", "about": "Underthrown behind him: he has to turn back for it",
		"run_dir": Vector2(0, -1), "run_speed": 0.9, "spot": Vector2(-13, 20), "pass": FC.TOUCH, "miss": Vector3(-0.5, 0.1, -0.9),
		"line": true, "expect": {"type": "complete"},
	},
	{
		"name": "side_r", "about": "Standing, ball wide to his right",
		"run_speed": 0.0, "spot": Vector2(6, 11), "pass": FC.BULLET, "miss": Vector3(0.66, 0.0, 0),
		"line": true, "expect": {"type": "complete", "kind": "side"},
	},
	{
		"name": "side_l", "about": "Standing, ball wide to his left and a little high",
		"run_speed": 0.0, "spot": Vector2(-6, 13), "pass": FC.TOUCH, "miss": Vector3(-0.66, 0.3, 0),
		"line": true, "expect": {"type": "complete", "kind": "side"},
	},
	{
		"name": "one_hand", "about": "High and wide of him: one hand",
		"run_dir": Vector2(0, -1), "run_speed": 0.9, "spot": Vector2(9, 26), "pass": FC.TOUCH, "miss": Vector3(1.2, 0.45, 0.0),
		"line": true, "catching": 97, "expect": {"type": "complete", "kind": "one_hand"},
	},
	{
		"name": "dive", "about": "Overthrown ahead of him: laid out",
		"run_dir": Vector2(1, 0), "run_speed": 1.0, "spot": Vector2(4, 13), "pass": FC.TOUCH, "miss": Vector3(0.2, -0.5, 1.9),
		"line": true, "expect": {"type": "complete", "kind": "dive"},
	},
	{
		"name": "toe_tap", "about": "Out route at the sideline, feet in",
		"run_dir": Vector2(1, 0), "run_speed": 0.8, "spot": Vector2(25.8, 12), "pass": FC.BULLET,
		"style": FC.CATCH_POSSESSION, "expect": {"type": "complete", "event": "toe"},
	},
	{
		"name": "toe_out", "about": "The same out route, caught but not in bounds",
		"run_dir": Vector2(1, 0), "run_speed": 0.9, "spot": Vector2(26.2, 12), "pass": FC.BULLET,
		"style": FC.CATCH_RAC, "catching": 62, "expect": {"type": "incomplete", "event": "out of bounds"},
	},
	{
		"name": "possession", "about": "Possession catch over the middle: secures it and goes down",
		"run_dir": Vector2(1, 0), "run_speed": 0.7, "spot": Vector2(-2, 12), "pass": FC.TOUCH,
		"style": FC.CATCH_POSSESSION, "expect": {"type": "complete", "down": true},
	},
	{
		"name": "drop", "about": "Wide open and it goes through his hands",
		"run_dir": Vector2(1, 0), "run_speed": 0.8, "spot": Vector2(1, 10), "pass": FC.BULLET,
		"catching": 58, "expect": {"type": "incomplete", "not_event": "bobble"},
	},
	{
		"name": "bobble_catch", "about": "Bobbled, then pulled in",
		"run_dir": Vector2(1, 0), "run_speed": 0.75, "spot": Vector2(1, 10), "pass": FC.BULLET,
		"catching": 66, "expect": {"type": "complete", "event": "bobble"},
	},
	{
		"name": "bobble_drop", "about": "Bobbled and lost",
		"run_dir": Vector2(1, 0), "run_speed": 0.75, "spot": Vector2(1, 10), "pass": FC.BULLET,
		"catching": 62, "expect": {"type": "incomplete", "event": "bobble"},
	},
	{
		"name": "contest_win", "about": "Jump ball with a defender on his hip: the receiver comes down with it",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(-12, 24), "pass": FC.LOB,
		"style": FC.CATCH_AGGRESSIVE, "press": 0.36,
		"defs": [{"role": "man", "at": Vector3(0.75, 0, -0.5), "pace": 1.0}],
		"expect": {"type": "complete"},
	},
	{
		"name": "contest_deflect", "about": "A defender undercuts the throw and gets a hand to it first",
		"run_dir": Vector2(1, 0), "run_speed": 0.8, "spot": Vector2(2, 11), "pass": FC.TOUCH,
		"defs": [{"role": "man", "at": Vector3(-0.2, 0, -0.9), "pace": 1.0}],
		"expect": {"type": "incomplete", "event": "gets to the ball first"},
	},
	{
		"name": "contest_knock", "about": "He has his hands on it and the defender knocks it out",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(-12, 24), "pass": FC.LOB,
		"style": FC.CATCH_AGGRESSIVE, "press": 0.36,
		"defs": [{"role": "man", "at": Vector3(0.7, 0, 0.3), "pace": 1.0}],
		"expect": {"type": "incomplete", "event": "breaks it up"},
	},
	{
		"name": "pick", "about": "The defender steps in front and takes it",
		"run_dir": Vector2(1, 0), "run_speed": 0.8, "spot": Vector2(2, 11), "pass": FC.TOUCH,
		"defs": [{"role": "man", "at": Vector3(-0.2, 0, -0.9), "pace": 1.0}],
		"expect": {"type": "interception"},
	},
	{
		"name": "contact_hold", "about": "Hit as he catches it and he hangs on",
		"run_dir": Vector2(1, 0), "run_speed": 0.75, "spot": Vector2(0, 11), "pass": FC.BULLET,
		"catching": 95,
		"defs": [{"role": "FS", "at": Vector3(0.0, 0, 3.4), "pace": 0.0, "hunt": true}],
		"expect": {"type": "complete", "event": "holds on"},
	},
	{
		"name": "jarred", "about": "Hit as he catches it and it comes out",
		"run_dir": Vector2(1, 0), "run_speed": 0.75, "spot": Vector2(0, 11), "pass": FC.BULLET,
		"catching": 64,
		"defs": [{"role": "FS", "at": Vector3(0.0, 0, 3.4), "pace": 0.0, "hunt": true}],
		"expect": {"type": "incomplete", "event": "jars the ball loose"},
	},
	{
		"name": "user_swat", "about": "A person's defender goes up and swats it",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(10, 22), "pass": FC.LOB,
		"defs": [{"role": "man", "at": Vector3(0.3, 0, -0.9), "pace": 1.0, "play": FC.PLAY_SWAT}],
		"expect": {"type": "incomplete", "event": "gets to the ball first"},
	},
	{
		"name": "user_pick", "about": "A person's defender goes up and picks it off",
		"run_dir": Vector2(0, -1), "run_speed": 0.6, "spot": Vector2(10, 22), "pass": FC.LOB,
		"defs": [{"role": "man", "at": Vector3(0.3, 0, -0.9), "pace": 1.0, "play": FC.PLAY_INT}],
		"expect": {"type": "interception"},
	},
	{
		"name": "hands_60", "about": "An ordinary throw to poor hands",
		"run_dir": Vector2(1, 0), "run_speed": 0.85, "spot": Vector2(2, 12), "pass": FC.TOUCH,
		"catching": 60, "awareness": 60, "expect": {"type": "complete", "not_event": "bobble"},
	},
	{
		"name": "hands_97", "about": "The same throw to the best hands in the league",
		"run_dir": Vector2(1, 0), "run_speed": 0.85, "spot": Vector2(2, 12), "pass": FC.TOUCH,
		"catching": 97, "awareness": 97, "expect": {"type": "complete"},
	},
]


static func named(n: String) -> Dictionary:
	for c: Dictionary in ALL:
		if c["name"] == n:
			return c
	return {}
