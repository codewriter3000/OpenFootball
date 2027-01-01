class_name CowboysPlaybook
extends RefCounted
## The 2006 Dallas Cowboys offense: a power and lead running game out of two
## backs or two tight ends, the play action that goes with it, and a dropback
## game numbered by its protection.
##
## A call is the formation, any motion, a number and then the pattern. An even
## number goes to the right and an odd one to the left. The word in front of a
## run says how the back starts: Ride and Slant downhill, Sprint and Toss wide,
## Mid and Jab with a step the other way; H and the 40s are draws. 50s to 80s
## are dropbacks with five men blocking up to seven, and "Qk" has the ball out
## at once. The same run with a 1 in front of its number (Ride 134) is a fake
## and a pass from the pocket, with a 3 (Ride 335) a bootleg. 200s roll the
## quarterback out, and 500s are screens.
##
## The words after that are routes, with the man in front if it is only his:
## "X Glance" gives X the skinny post. The book's F is the fullback, second
## tight end or third receiver, whichever the formation makes him: he is H
## here. The book's H is the halfback, RB here.
##
## The book draws most calls both ways, once from each side. They are here the
## one way, mostly with the strength on the right, since any play can be
## flipped. What it only draws from the left is from the left.
##
## A row is the name, which of the formation's line-ups it is run from (0 is
## the formation as the designer has it), what the quarterback does, the
## motion, the jobs, the men it is run with where they are not the formation's
## usual ones, and the page of the PDF it is on. In the jobs a bare word is a
## route and "=" in front of one makes it a block, "<" or ">" the way. Whoever
## is left out blocks.

const NAME := "2006 Cowboys"
const PREFIX := "cowboys."
## The book's formations have names any playbook might use (Trips, Slot,
## Empty), so the game's name for each has this in front of it. PLAYS, RUNS
## and SPOTS, and a play's id, go by the book's own.
const FORMATION := "DAL "

## What the book's words for routes mean, for the line under a play's name.
## The last of them in a call is the one its card explains.
const CONCEPTS := {
	"Cougar": "Cougar: comebacks from both outside men, with quick outs inside them.",
	"Carolina": "Carolina: a quick slant outside, and the middle full of short hooks.",
	"Hunt": "Hunt: the tight end drags across under a seam from the other side.",
	"Oregon": "Oregon: a deep out with a short route in front of it on the weak side.",
	"Texaco": "Texaco: the deep in, with the weak flat cleared by the back.",
	"Hitch": "Hitch: the eight-yard hitch outside.",
	"Escape": "Escape: the man named starts in and breaks back out.",
	"Ohio": "Ohio: a fade outside with a quick out under it.",
	"Return": "Return: the inside men start out and come back in under the gos.",
	"Tosser": "Tosser: two quick slants on one side.",
	"Slant": "Slant: a quick slant from the man named.",
	"Read": "A middle read: the tight end bends across or turns up, as the safeties let him.",
	"Glance": "Glance: the skinny post.",
	"Sunoco": "Sunoco: a seam down the middle, a deep in behind it and a shallow cross under it.",
	"Indy": "Indy: three men cross the middle at three depths.",
	"Option": "Option: the tight end breaks in or out, away from the man on him.",
	"Go": "All go: seams inside, and comebacks or gos outside them.",
	"Red": "Red: a close seam, with the tight end curling outside it.",
	"Colt": "Colt: an in over an in on one side, and a post and a seam on the other.",
	"Topper": "Topper: a post over the top, behind a man who bends in to draw the safety.",
	"Hank": "Hank: curls outside, the tight end over the ball and a back in each flat.",
	"Ole": "Ole: an out at ten yards with a deeper route over it.",
	"Cafe": "Cafe: a deep out on one side, and a post and a corner on the other.",
	"Strut": "Strut: gos outside and the tight man reading the middle.",
	"Q": "Q: a deep rounded out at eighteen yards.",
	"Pylon": "Pylon: a post that turns into a corner, with a deep cross from the other side.",
	"Poker": "Poker: a post behind the linebackers, off a run to the same side.",
	"Snag": "Snag: a corner, a flat and a man sitting down between them.",
	"Razor": "Razor: two shallow crosses, and the tight end to the corner over them.",
	"Cop": "Cop: the corner route, which turns into a post if the middle is open.",
	"Exxon": "Exxon: a post and a deep in behind the linebackers, over a shallow cross.",
	"Domino": "Domino: the in at fifteen yards, behind linebackers who came up for the run.",
	"Scissors": "Scissors: a post and a corner that cross, over a drag.",
	"Harvey": "Harvey: a comeback outside, with a route on the other side to hold the safety.",
	"Winston": "Winston: comebacks and hooks, everybody turning round at the same time.",
	"Naked": "Naked: the quarterback fakes and comes out on the other side with nobody in front of him.",
	"Spinnaker": "Spinnaker: a deep out from the slot, with a man clearing it outside.",
	"Indigo": "Indigo: the deep in, under a man who takes the safeties with him.",
	"Disco": "Disco: a roll to three receivers: a post behind them, a hook, and an out.",
	"Twist": "Disco, with the two outside men trading places.",
	"Sail": "Sail: a go, a deep out under it and a flat, with the quarterback on the move.",
	"Pipe": "Pipe: the corner route, over a deep cross from the other side.",
	"Curl": "Curl: curls outside and the fullback in the flat.",
	"Smash": "Smash: a hitch outside and a corner over it, rolling that way.",
	"Spot": "Spot: a deep comeback on one side, and a post on the other.",
	"Basic": "Basic: the in at twelve yards, under a post.",
	"Stick": "Stick: a quick out from the tight end.",
	"Oscar": "Oscar: quick outs on both sides.",
	"Out": "Outs at the sticks.",
	"Fade": "Fades outside, and the tight end in the middle.",
	"Allstate": "Allstate: hooks outside, with a seam and a post between them.",
	"Yogi": "Yogi: a post, a seam and a curl, with the backs under them.",
	"Bison": "Bison: a shallow cross under an in and a post, and the fullback up the side.",
	"Seam": "Sluggo seam: a slant and go on one side, and a seam that reads the safeties.",
	"Pump": "Pump: a hitch and go, after the quarterback pumps the hitch.",
	"Scuba": "Scuba: gos and a post to take everybody away, and the tight end alone behind them.",
	"Pop": "Pop: straight up behind linebackers who came up for the run.",
	"Slide": "Slide: the wing blocks, then slips across under the line.",
	"Boot": "Boot: everybody blocks down, and the back and the wing get out to the side the quarterback goes.",
	"Cross": "All cross: two tight ends cross in the end zone, with a man in the flat.",
	"Flag": "Flag: a tight end to the corner of the end zone.",
	"Slow": "The slow screen: everybody else clears out, and the line goes in front of the back.",
	"Screen": "A screen: the line lets them come and gets in front of the man with the ball.",
	"Rocket": "Rocket: a fake toss one way and a quick throw to the man standing outside on the other.",
}
## The runs, by what is in the call. The last that fits is the one it is.
const RUN_WORDS := {
	"Base": "Base: the fullback goes through the hole for the linebacker, and the back follows him.",
	"Power": "Power: the fullback kicks out, the back-side guard pulls through, and the back goes off tackle.",
	"Load Power": "Goal-line power: everybody blocks down, the fullback kicks out and the guard pulls through.",
	"Trap": "Trap: a defensive tackle is let through, and the far guard traps him.",
	"Crack": "Crack: a toss to the split side. The end cracks in on the linebacker, and the tackle pulls round him.",
	"Gator": "Gator: a toss behind a tight flanker who cracks down, with the fullback and the tackle in front.",
	"Toss 39 Base": "The toss to the weak side, with the fullback out in front.",
	"Boss": "Boss: the fullback goes round the end for the force man, and the back follows him.",
	"Ted": "Ted: the play-side tackle pulls round the tight end, and the back gets outside behind him.",
	"Yam": "Yam: the tight end comes inside to wham a tackle nobody else blocks, and the fullback leads.",
	"Bong": "Bong: the second tight end comes inside to wham a tackle nobody else blocks.",
	"Bend": "Bend: it starts to the weak side, and the back may bend it back behind the center.",
	"Weak": "Weak: zone away from the tight end, with one back.",
	"Kick": "Kick: a counter step, then the fullback kicks out and the far guard wraps through.",
	"Tide": "Tide: a counter step, then zone, with the fullback cutting off the back side.",
	"Ctr": "Counter: the far guard pulls and kicks out, and another man wraps through for the linebacker.",
	"Opp": "A draw that starts away from the hole, with the fullback on a linebacker.",
	"H45 Base": "The two-back draw: it looks like a pass until the fullback goes up on the linebacker.",
	"40": "The draw with one back: it looks like a pass until he has the ball.",
	"Speed Sprint": "The slot comes across at full speed, takes the ball and goes round the far end.",
	"Slip": "Slip: the line goes strong, and the fullback slips through for the linebacker.",
	"39 G": "The play-side guard pulls round the end, away from the wing.",
	"Wham": "Straight ahead behind the fullback, for a yard.",
}

## The line-ups a formation has besides its usual one: who stands where, for
## whoever is not where the formation has him.
const SPOTS := {
	"Strong": [
		"X:-8 Z:7:-1.6",
	],
	"Weak": [
		"H:2.6:-4.5",
	],
	"Slot": [
		"H:2.6:-4.5",
		"H:-2.6:-4.5",
		"X:17 Z:10:-1.6 H:2.6:-4.5 Y:-4.3",
	],
	"Out": [
		"X:17 Z:-10 H:-18:-1.6 Y:-4.8:-1.6",
	],
	"Flood": [
		"Z:-10:-1.6",
	],
	"Half": [
		"Y:-4.3 Z:-17:-1.6 H:9:-1.6 X:17",
		"X:-9 H:-17:-1.6",
	],
	"Wide": [
		"H:2.6:-4.5",
		"Z:17 Y:9:-1.6 H:2.6:-4.5",
	],
	"Goal Line": [
		"H:2.6:-4.5",
		"Y:-4.3 X:4.3 Z:-5.4:-1.6 H:2.6:-4.5",
	],
	"Spread": [
		"RB:0:-7 QB:0:-1.8",
	],
	"Trips": [
		"RB:-1:-7 QB:0:-1.8",
	],
}

const PLAYS := {
	"I": [
		["Ride 134 Exxon", 0, "drop 1 RB", "Z short 8", "X:in_15 Y:drag Z:skinny_post H:slide_right RB:hook_left", "", 268],
		["Ride 132 Double Square Out", 0, "drop 1 RB", "", "X:out_12 Z:out_12 Y:in_12 H:hook_right RB:slide_right", "", 336],
		["Ride 132 Double Quick Hitch", 0, "drop 1 RB", "", "X:hitch_8 Z:hitch_8 Y:in_12 H:hook_right RB:slide_right", "", 336],
		["Ride 135 Stay X Spot", 0, "drop -1 RB", "", "X:comeback_18 Z:mills Y:delay H:flat_left RB:hook_left", "", 327],
	],
	"Weak": [
		["Qk 52 Cougar", 0, "quick 1", "", "X:comeback Z:comeback Y:out_5 H:flat_left RB:hook_right", "", 354],
		["52 Hunt", 0, "drop 1", "", "X:comeback H:seam_read Y:drag Z:hitch_8 RB:hook_right", "", 355],
		["50 Harvey Texaco", 0, "drop 1", "", "X:in_15 H:back_option Y:delay Z:comeback RB:hook_right", "", 356],
		["62 All Go Y", 0, "drop 1", "", "X:comeback H:seam Y:seam_read Z:comeback RB:hook_left", "", 300],
		["62 Sunoco", 0, "drop 1", "H across 8", "X:in_15 H:seam_read Y:drag Z:hitch_8 RB:cross_right", "", 406],
		["50 Glance Oregon", 0, "drop 1", "", "X:out_20 H:back_option Y:delay Z:skinny_post RB:hook_right", "", 337],
		["50 Square Out Texaco", 0, "drop 1", "", "X:in_15 H:back_option Y:delay Z:out_12 RB:hook_right", "", 337],
		["50 Hitch X Escape", 0, "drop 1", "", "X:zig_out H:corner Y:delay Z:hitch_8 RB:hook_right", "", 321],
		["Ride 135 Wk Z Domino", 0, "drop -1 RB", "", "X:out_20 Y:hitch Z:in_15 H:slide_left RB:hook_right", "", 269],
		["Ride 135 Wk Y Scissors Cross", 0, "drop -1 RB", "", "X:drag Y:corner Z:skinny_post H:hook_left RB:hook_right", "", 269],
		["Ride 135 Stay X/Z Pop", 0, "drop -1 RB", "", "X:deep_post Z:deep_post H:flat_left", "", 39],
		["Sprint 138 Sell It X Pylon", 0, "drop 1 RB", "", "X:ins_corner Z:deep_cross RB:slide_right", "", 266],
		["Jab 335 Counter Naked Rt", 1, "boot 1 RB", "", "X:crosser Y:flat Z:comeback_18 H:=middle< RG:=pull<", "", 39],
	],
	"Strong": [
		["Qk 52 Carolina X Slant", 0, "quick 1", "Z short 8", "X:slant Y:hitch Z:snag H:flat_right RB:slide_right", "", 354],
		["50 Hitch Oregon", 0, "drop 1", "H across -5.5", "X:out_20 H:flat Y:delay Z:hitch_8 RB:hook_right", "", 356],
		["62 Y Red", 0, "drop 1", "Z short 7", "X:out_20 Z:seam_read Y:hitch_8 H:flat_right RB:hook_left", "", 300],
		["82 Z Topper", 0, "drop 1", "Z short 8", "X:comeback_18 Y:fat_post Z:skinny_post H:slide_right RB:cross_right", "", 286],
		["82 Hank", 0, "drop 1", "", "X:curl Z:curl Y:snag H:slide_right RB:slide_left", "", 287],
		["82 Hank Glance", 0, "drop 1", "", "X:skinny_post Z:skinny_post Y:snag H:slide_right RB:slide_left", "", 287],
		["82 Ole Read", 0, "drop 1", "Z short 8", "X:in_15 Y:corner Z:out_10 H:hook_right RB:hook_left", "", 287],
		["Qk 62 Y Stick", 0, "quick 1", "", "X:hitch_8 Y:out_5 H:flat_right Z:go RB:hook_left", "", 329],
		["62 X Bison", 0, "drop 1", "", "X:drag Y:in_12 Z:skinny_post H:wheel RB:swing_left", "", 45],
		["Sprint 138 Sell It Z Poker", 0, "drop 1 RB", "H across -5.5", "X:comeback_18 Z:skinny_post RB:slide_right", "", 266],
		["K 136 Z Snag", 0, "drop 1 RB", "", "X:slant Y:corner Z:snag H:flat_right", "", 267],
		["K 136 Y Razor", 1, "drop 1 RB", "", "X:drag Z:drag Y:corner H:flat_right", "", 267],
		["582 Screen Lt", 0, "drop 1", "", "RB:screen_left H:flat_right Y:go LG:=screen< C:=screen< RG:=screen<", "", 407],
	],
	"Slot": [
		["82 X Topper Backs Lt", 2, "drop -1", "", "X:skinny_post Z:fat_post Y:corner H:slide_left RB:cross_left", "", 286],
		["82 X Ole", 1, "drop 1", "", "X:out_10 Z:corner Y:in_15 H:hook_right RB:hook_left", "", 306],
		["Ride 134 Y Cop", 0, "drop 1 RB", "Z across 9", "X:out_20 Y:corner Z:curl H:slide_right RB:hook_right", "", 268],
		["Ride 135 Wk Z Scissors Cross", 0, "drop -1 RB", "", "X:skinny_post Z:corner Y:drag H:hook_left RB:hook_right", "", 269],
		["Ride 335 Stay Z Spinnaker", 2, "solid 1 RB", "H across 9", "X:ins_corner Z:out_15 H:in_15 RB:slide_left", "", 254],
		["Slant 130 D Curl", 1, "drop 1 RB", "Z across 9", "X:curl Z:curl Y:delay H:flat_right RB:hook_right", "", 319],
		["218 Smash", 3, "sprint 1", "", "Z:corner X:hitch", "", 319],
	],
	"Out": [
		["62 Y Middle Read X Q", 0, "drop 1", "", "X:out_20 Y:middle Z:hitch H:comeback RB:slide_left", "", 297],
		["62 Y Middle Read X Glance", 0, "drop 1", "", "X:skinny_post Y:middle Z:hitch H:comeback RB:slide_left", "", 313],
		["62 Sunoco", 0, "drop 1", "", "X:in_15 Y:drag Z:seam_read H:hitch_8 RB:cross_right", "", 298],
		["62 Indy", 0, "drop 1", "", "X:go Y:in_15 Z:drag H:in_5 RB:slide_left", "", 298],
		["62 Y Option", 0, "drop 1", "", "X:out_12 Y:choice Z:hitch_8 H:go RB:swing_left", "", 299],
		["62 Allstate Special", 0, "drop 1", "", "X:comeback Y:fat_post Z:seam H:comeback RB:cross_right", "", 41],
		["Ride 335 Naked Rt", 0, "boot 1 RB", "", "X:crosser Y:flat Z:deep_cross H:mills", "", 253],
		["552 Hunt Screen Rt", 0, "drop -1", "", "RB:screen_right Y:go Z:drag H:skinny_post C:=screen> LG:=screen> RG:=screen>", "", 251],
	],
	"Out Slot": [
		["Qk 52 Cougar", 0, "quick 1", "", "X:comeback Z:out_5 Y:out_5 H:comeback RB:hook_right", "", 354],
		["50 Hitch Oregon", 0, "drop 1", "", "X:out_20 Z:out_8 Y:delay H:hitch_8 RB:hook_right", "", 356],
		["50 Glance Oregon", 0, "drop 1", "", "X:out_20 Z:out_8 Y:delay H:skinny_post RB:hook_right", "", 337],
		["Qk 62 Ohio Return", 0, "quick 1", "", "X:go Z:zig_in Y:zig_in H:go RB:hook_left", "", 296],
		["Qk 52 Ohio Tosser", 0, "quick 1", "", "X:slant Z:slant Y:out_5 H:go RB:hook_right", "", 307],
		["80 F Sluggo Seam", 0, "drop 1", "", "X:hitch_8 Z:seam_read H:sluggo Y:delay RB:hook_right", "", 45],
		["H 140 Harvey Z Out", 0, "drop 1 RB", "", "X:skinny_post Z:out_10 H:comeback Y:delay RB:hook_right", "", 402],
		["Sprint 138 Book It Z Spinnaker", 0, "drop 1 RB", "", "X:ins_corner Z:out_15 H:in_15 RB:slide_right", "", 312],
		["580 Slow Screen Lt", 0, "drop 1", "", "RB:screen_left LG:=screen< C:=screen< RG:=screen<", "", 250],
	],
	"Flood": [
		["62 Y Option", 0, "drop 1", "", "X:out_12 Y:choice H:flat Z:go RB:swing_left", "", 299],
		["Sprint 138 Book It X Pylon", 0, "drop 1 RB", "H across -9", "X:ins_corner H:fat_post Z:deep_cross RB:slide_right", "", 265],
		["Slot Sprint 138 Book It X Pylon", 1, "drop 1 RB", "", "X:ins_corner Z:fat_post H:deep_cross RB:slide_right", "", 265],
		["Sprint 138 Sell It Z Pylon", 0, "drop 1 RB", "H across -5.5", "X:deep_cross Z:ins_corner RB:slide_right", "", 266],
	],
	"Trump": [
		["82 Y Deep Topper", 0, "drop 1", "", "X:comeback_18 Z:fat_post Y:skinny_post H:flat RB:cross_right", "", 286],
		["82 Z Basic", 0, "drop 1", "", "X:comeback_18 Z:in_12 Y:skinny_post H:flat RB:slide_left", "", 328],
		["Ride 134 Z Cop", 0, "drop 1 RB", "", "X:out_20 Z:corner Y:curl H:flat RB:hook_left", "", 268],
		["Ride 134 Exxon", 0, "drop 1 RB", "", "X:in_15 Y:drag Z:skinny_post H:flat RB:hook_left", "", 335],
		["Jab 144 Ctr Double Q", 0, "drop 1 RB", "", "X:out_20 Z:out_20 Y:in_12 RB:slide_right", "", 264],
	],
	"On": [
		["Qk 52 Cougar", 0, "quick 1", "", "X:comeback H:out_5 Y:out_5 Z:comeback RB:hook_right", "", 338],
		["52 Hunt", 0, "drop 1", "", "X:comeback H:seam_read Y:drag Z:hitch_8 RB:hook_right", "", 355],
		["62 All Go", 0, "drop 1", "", "X:comeback H:seam_read Y:seam Z:comeback RB:hook_left", "", 300],
		["Qk 62 D Slant Ohio", 0, "quick 1", "", "X:go H:out_5 Y:flat Z:slant RB:hook_left", "", 307],
		["H 140 Harvey F Out", 0, "drop 1 RB", "", "X:skinny_post H:out_10 Y:delay Z:comeback RB:hook_right", "", 270],
		["Sprint 138 Sell It X Pylon", 0, "drop 1 RB", "", "X:ins_corner Z:deep_cross H:delay RB:slide_right", "", 305],
		["Sprint 339 Naked Rt", 0, "boot 1 RB", "", "X:skinny_post H:crosser Y:flat Z:comeback_18", "", 304],
		["Toss 39 Rocket Screen Rt Z", 0, "quick -1 RB", "", "Z:margie", "", 311],
	],
	"Half": [
		["Qk 52 Cougar", 0, "quick 1", "", "X:comeback H:out_5 Y:out_5 Z:comeback RB:hook_right", "", 338],
		["H 140 Winston", 0, "drop 1 RB", "", "X:comeback_18 H:hook_14 Y:delay Z:comeback_18 RB:hook_right", "", 270],
		["Sprint 138 Book It F Spinnaker", 0, "drop 1 RB", "", "X:ins_corner H:out_15 Z:in_15 RB:slide_right", "", 312],
		["Sprint 138 Book It Z Pipe", 0, "drop 1 RB", "", "X:comeback_18 H:deep_cross Z:corner RB:slide_right", "", 312],
		["Ride 335 Stay X Indigo", 0, "solid 1 RB", "", "X:in_15 H:fat_post Y:delay Z:comeback_18 RB:slide_left", "", 254],
		["Jab 144 Ctr Double Strut", 1, "drop 1 RB", "", "X:go Z:go H:in_12 RB:slide_right", "", 264],
	],
	"Wide": [
		["82 Y Basic", 1, "drop 1", "Y short 6", "X:comeback_18 Y:in_12 Z:skinny_post H:slide_right RB:slide_left", "21", 328],
		["Toss 339 Naked Rt", 0, "boot 1 RB", "Y short 5", "X:crosser Y:flat Z:comeback_18 H:flat_left", "21", 304],
		["Toss 39 Rocket Screen Rt Y", 0, "quick -1 RB", "", "Y:margie", "", 311],
	],
	"Wk Over": [
		["Qk 52 Ohio Tosser", 0, "quick 1", "H across 18", "X:slant Z:slant Y:out_5 H:go RB:hook_right", "", 307],
	],
	"Goal Line": [
		["Slant 134 Sell It Z Slide", 1, "drop 1 RB", "", "Z:late_drag", "", 38],
		["Ride 136 All Cross", 0, "drop 1 RB", "", "X:drag Y:drag Z:in_10 H:flat_right", "", 48],
		["Ride 136 X Flag", 2, "drop 1 RB", "", "X:corner Z:in_10 H:flat_right", "", 49],
		["Ride 130 Pop Pass", 0, "quick 1 RB", "", "X:seam", "", 399],
		["Slant 331 Stay Boot Rt", 1, "solid 1 H", "", "Z:corner RB:flat_right", "", 410],
	],
	"Spread": [
		["62 Key Winston", 0, "drop 1", "", "X:comeback_18 Z:hook_14 Y:hook_14 H:comeback_18 RB:back_option", "", 395],
		["62 Key All Go", 0, "drop 1", "", "X:comeback Z:seam_read Y:seam H:comeback RB:back_option", "", 395],
		["62 Key Y Scissors Cross", 0, "drop 1", "", "X:in_15 Z:drag Y:corner H:skinny_post RB:hook_left", "", 395],
	],
	"Trips": [
		["258 Disco", 0, "sprint 1", "", "X:mills Z:hook_14 H:out_up", "", 258],
		["258 Disco Twist", 0, "sprint 1", "", "X:mills Z:hook_18 H:hook_14", "", 258],
		["258 Pump", 0, "sprint 1", "", "X:out_15 Z:fat_post H:out_up", "", 46],
		["218 Z Sail", 1, "sprint 1", "", "X:in_5 Y:flat Z:out_15 H:go", "", 259],
		["82 Double Q", 0, "drop 1", "", "X:out_20 Y:flat Z:in_12 H:out_20 RB:slide_left", "", 394],
		["82 Double Square Out", 0, "drop 1", "", "X:out_12 Y:delay Z:in_12 H:out_12 RB:hook_left", "", 394],
		["82 Double Go", 0, "drop 1", "", "X:go Y:delay Z:in_12 H:go RB:hook_left", "", 394],
		["Swing Screen Rt", 0, "quick 1", "", "RB:screen_right C:=screen> RG:=screen>", "", 396],
	],
	"Jet": [
		["Qk 62 Oscar", 0, "quick 1", "", "X:out_5 Y:seam_read Z:out_5 H:go RB:hook_right", "", 392],
		["62 Cafe X Q", 0, "drop 1", "", "X:out_20 Y:fat_post Z:corner H:comeback RB:slide_left", "", 392],
		["62 F Indigo Special", 0, "drop 1", "", "X:out_20 Y:deep_post Z:seam_read H:in_15 RB:slide_left", "", 392],
	],
	"Empty": [
		["Qk 74 Y Stick Tosser", 0, "quick 1", "", "RB:slant X:slant Y:out_5 Z:out_5 H:go", "", 391],
		["Qk 74 X Cougar", 0, "quick 1", "", "RB:comeback X:out_5 Y:snag Z:out_5 H:comeback", "", 391],
		["Qk 74 All Slant Ohio", 0, "quick 1", "", "RB:go X:out_5 Y:slant Z:slant H:slant", "", 405],
		["74 Colt", 0, "drop 1", "", "RB:in_5 X:in_15 Y:fat_post Z:seam H:hitch", "", 405],
	],
}

## The runs: the name, the line-up, how the ball is given, the blocking, the
## motion, the jobs the call changes ("man:block/way/gap/who"), the men and
## the page.
const RUNS := {
	"I": [
		["Ride 33 Bend", 0, "handoff RB zone -1", "inside_zone", "", "", "", 378],
		["Ride 35 Base", 0, "handoff RB dive -3", "iso", "", "", "", 380],
		["Mid 35 Kick", 0, "handoff RB counter -3", "power", "", "", "", 382],
		["Mid 34 Tide", 0, "handoff RB counter 4", "split_zone", "", "", "", 383],
		["Mid 35 Tide", 0, "handoff RB counter -3", "split_zone", "", "", "", 383],
		["Mid 36 Ctr", 0, "handoff RB counter 4", "counter", "", "LT:hinge/-1 H:lead/1/0/backer", "", 384],
		["Toss 38 Boss", 0, "toss RB sweep 5", "toss", "", "Y:down/-1", "", 371],
		["H45 Base Opp", 0, "draw RB dive -1", "draw", "", "H:lead/-1/0/backer", "", 390],
	],
	"Weak": [
		["Toss 39 Base", 0, "toss RB sweep -5", "toss", "", "LT:reach/-1 H:lead/-1/0/db", "", 370],
		["H45 Base", 0, "draw RB dive -1", "draw", "", "H:lead/-1/0/backer", "", 340],
	],
	"Strong": [
		["Jab 36 Power", 0, "handoff RB dive 3", "power", "", "", "", 388],
		["Mid 35 Ctr", 0, "handoff RB counter -3", "counter", "", "RT:hinge/1 H:lead/-1/0/backer", "", 385],
	],
	"Slot": [
		["Ride 35 Base", 0, "handoff RB dive -3", "iso", "", "", "", 380],
		["Toss 38 Boss", 0, "toss RB sweep 5", "toss", "", "Y:down/-1", "", 371],
	],
	"Out": [
		["Mid 34 Ctr Y", 1, "handoff RB counter 3", "counter", "", "LT:hinge/-1 Y:pull/1", "", 386],
	],
	"Out Slot": [
		["Sprint 38 Ted", 0, "handoff RB stretch 5", "outside_zone", "", "RT:pull/1", "", 373],
		["Ride 35 Weak", 0, "handoff RB zone -3", "inside_zone", "", "", "", 379],
		["I31 Trap", 0, "handoff RB dive -1", "trap", "", "", "", 366],
		["40", 0, "draw RB dive 1", "draw", "", "", "", 302],
		["Speed Sprint Rt", 0, "jet Z sweep 5", "outside_zone", "Z jet 0", "", "", 314],
	],
	"Flood": [
		["Slant 32 Bong", 0, "handoff RB dive 2", "iso", "", "H:trap/-1 Y:drive", "", 376],
	],
	"Half": [
		["Toss 39 Crack", 2, "toss RB sweep -5", "toss", "H short -5.5", "X:crack H:down/1", "", 368],
	],
	"Box": [
		["Toss 38 Gator", 0, "toss RB sweep 5", "toss", "", "", "", 369],
	],
	"Off": [
		["Slant 32 Yam", 0, "handoff RB dive 2", "iso", "", "Y:trap/-1 H:lead/1/0/backer LT:hinge/-1", "", 375],
	],
	"Wide": [
		["Ride 35 Base", 2, "handoff RB dive -3", "iso", "", "", "", 380],
		["Mid 35 Ctr F", 2, "handoff RB counter -3", "counter", "", "RT:hinge/1 H:lead/-1/0/backer", "", 386],
	],
	"Goal Line": [
		["Jab 36 Load Power", 1, "handoff RB dive 4", "power", "", "", "", 243],
		["Ride 38 Boss", 1, "handoff RB sweep 5", "toss", "", "RT:reach/1 RG:pull/1", "", 244],
		["Slash 36 Slip", 0, "handoff RB stretch 4", "outside_zone", "", "H:lead/1/0/backer", "", 245],
		["Ride 39 G", 0, "handoff RB sweep -5", "toss", "", "LT:reach/-1 LG:pull/-1 H:lead/-1/0/backer", "", 411],
		["Ride 34 Wham", 1, "handoff RB dive 2", "iso", "", "", "", 36],
		["Toss 38 Boss", 1, "toss RB sweep 5", "toss", "", "RT:reach/1 RG:pull/1", "", 37],
	],
	"Spread": [
		["N40", 1, "draw RB dive 1", "draw", "", "", "", 315],
	],
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for full: String in Formations.COWBOYS:
		var formation := full.trim_prefix(FORMATION)
		for row: Array in PLAYS.get(formation, []):
			out.append(_make(formation, row))
		for row: Array in RUNS.get(formation, []):
			out.append(_run(formation, row))
	return out


## A run: the blocking is the scheme's, with the changes the call makes to it.
static func _run(formation: String, row: Array) -> PlayData:
	var at := spots(formation, row[1])
	var p := ActionPass.build_any(row[0], FORMATION + formation, at, run_spec(at, row))
	p.id = key(formation, row[0])
	if row[6] != "":
		p.group = row[6]
	for words: String in RUN_WORDS:
		if (row[0] as String).contains(words):
			p.blurb = RUN_WORDS[words]
	return p


static func run_spec(at: Dictionary, row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var spec := {
		"run": {"type": w[0], "carrier": w[1], "track": w[2], "gap": int(w[3])},
		"blocks": {}, "option": {}, "routes": {}, "motion": _motion(row[4]),
	}
	spec["blocks"] = RunPlays.scheme(row[3], spec, at)
	for one: String in (row[5] as String).split(" ", false):
		var job := one.get_slice(":", 1).split("/")
		spec["blocks"][one.get_slice(":", 0)] = RunBlocks.job(job[0], int(job[1]) if job.size() > 1 else 0,
				int(job[2]) if job.size() > 2 else 0, job[3] if job.size() > 3 else "auto")
	return spec


static func _make(formation: String, row: Array) -> PlayData:
	var at := spots(formation, row[1])
	var p := ActionPass.build_any(row[0], FORMATION + formation, at, _spec(at, row))
	p.id = key(formation, row[0])
	if row[5] != "":
		p.group = row[5]
	p.blurb = _told(row[0], p.spec)
	return p


## What a play is known by.
static func key(formation: String, name: String) -> String:
	var tidy := ""
	for c: String in (formation + "." + name).to_lower():
		tidy += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "." else "_"
	return PREFIX + tidy


## One of a formation's line-ups: 0 is the formation itself.
static func spots(formation: String, i: int) -> Dictionary:
	var at := Formations.cowboys(FORMATION + formation)
	if i == 0:
		return at
	for one: String in (SPOTS[formation][i - 1] as String).split(" "):
		var w := one.split(":")
		at[w[0]] = Vector2(float(w[1]), float(w[2]) if w.size() > 2 else Formations.LINE_Y)
	return at


static func _spec(at: Dictionary, row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var faked := w.size() > 2
	var spec := {
		"pass": {"action": w[0], "way": int(w[1]), "fake": w[2] if faked else ""},
		"routes": {}, "fakes": {}, "blocks": {}, "motion": _motion(row[3]),
	}
	for role: String in FC.OL_ROLES:
		spec["blocks"][role] = {"block": "fire" if faked else "cup", "way": 0}
	for one: String in (row[4] as String).split(" ", false):
		var role := one.get_slice(":", 0)
		var job := one.get_slice(":", 1)
		if job.begins_with("="):
			var way := -1 if job.ends_with("<") else (1 if job.ends_with(">") else 0)
			spec["blocks"][role] = {"block": job.trim_prefix("=").trim_suffix("<").trim_suffix(">"), "way": way}
		else:
			spec["routes"][role] = job
	var set := RunPlays.spots(at, spec["motion"])
	for role: String in Formations.ELIGIBLE:
		if not spec["routes"].has(role) and not spec["blocks"].has(role):
			spec["blocks"][role] = _usual_block(role, set, spec)
	return spec


## What a man does who is not sent anywhere: a back takes the edge the tight
## end does not, a man on the end of the line takes his own, and a wide man
## blocks whoever is over him.
static func _usual_block(role: String, at: Dictionary, spec: Dictionary) -> Dictionary:
	if ActionPass.in_backfield(role, at):
		var way := signf((at[role] as Vector2).x)
		if way == 0.0:
			way = -1.0
			for end: String in ["Y", "H"]:
				if end != role and RouteLibrary.is_attached(end, at) and not ActionPass.in_backfield(end, at) and not spec["routes"].has(end):
					way = -signf((at[end] as Vector2).x)
		return {"block": "edge", "way": int(way)}
	if RouteLibrary.is_attached(role, at):
		return {"block": "edge", "way": 0}
	return {"block": "stalk", "way": 0}


static func _motion(text: String) -> Dictionary:
	if text == "":
		return {}
	var w := text.split(" ")
	return {"role": w[0], "kind": w[1], "x": float(w[2])}


## The words on the card: the pattern where the book has a name for it, and
## who runs what where it does not.
static func _told(name: String, spec: Dictionary) -> String:
	var said := ""
	for word: String in name.split(" "):
		if CONCEPTS.has(word):
			said = CONCEPTS[word]
	if said == "":
		var parts: PackedStringArray = []
		for role: String in Formations.ELIGIBLE:
			var id: String = spec["routes"].get(role, "")
			if id != "":
				parts.append("%s %s" % [role, RouteLibrary.label(id).to_lower()])
		said = ", ".join(parts).capitalize().left(1) + ", ".join(parts).substr(1) + "."
	var how: Dictionary = spec["pass"]
	if how["fake"] != "":
		said += " It starts with a fake to the halfback."
	return said
