class_name EaglesPlaybook
extends RefCounted
## The 1981 Philadelphia Eagles passing game, as Sid Gillman wrote it down: two
## backs, two receivers and a tight end, and a number for every route. It is
## nothing but passes.
##
## A call is the formation, any motion, the series, three digits and then the
## flares. The digits go across the field from the weak side to the strong one:
## the first is for the split end, the second for the inside man on the strong
## side (the tight end, or the slot man) and the third for the man outside him.
## Odd numbers break out and even ones in: 1 a quick out, 2 a slant, 3 and 5
## comebacks, 4 a hook, 6 in, 7 the corner, 8 the post and 9 straight up. "Dble"
## gives both sides the same two digits.
##
## The flares are for the backs, the weak one first and the strong one second:
## "Flare 866 Fan/Under". With "Backs" in front both run the same one. Fan goes
## through the line and out, Hash hooks over the ball, Wide and Loop swing,
## Shoot, Flat and Drift are short and outside, Close is straight up past the
## tackle, Fly is a flare that turns up, Pole the post and Flag the corner.
##
## The series is the drop and the protection. Quick (Qk) is three steps, Firm
## five, Flare seven with both backs out. In East and Buck the strong back
## stays in or blocks first, in Stub the strong back leaves at once. West sends
## both backs to the weak side and South both to the strong one.
##
## The book's HB is H here and its FB is RB. In the I it is the man in front
## who goes weak, so he is H and the tailback RB. In Slot and Ace Slot the
## tight end is alone on the left, where he runs the first digit; Z is in the
## slot and X outside him. Zoom, Zin, Tom, Tim, Hip and How are men moved or
## lined up somewhere else than usual, and come before the series in the name.
##
## The book draws everything with the strength on the right or both ways. It is
## all from the right here, since any play can be flipped.
##
## A row is the name, which of the formation's line-ups it is run from (0 is
## the formation as the designer has it), what the quarterback does, the
## motion, the jobs, and the page of the PDF it is on. In the jobs a bare word
## is a route, with "+" and the fake he makes first, and "=" in front of one
## makes it a block. Whoever is left out blocks.

const NAME := "1981 Eagles"
const PREFIX := "eagles."
const FORMATION := "PHI "

## What the routes of a pattern do together, by its number or its word. The
## weak man is the one alone on his side, the inside and outside man the two on
## the strong side.
const PATTERNS := {
	"181": "Quick outs by both wide men, with the inside man up the middle. Throw on the third step to the side with the softer corner.",
	"101": "Quick outs by both wide men while the tight end blocks. Throw on the third step to the side with the softer corner.",
	"222": "Three slants, with the backs pulling the defenders under them out to the sides.",
	"212": "Slants outside, with a quick out by the inside man. Throw it to whichever the outside linebacker leaves.",
	"414": "Hooks outside and an out by the inside man. Whoever covers the flat is wrong: the out if he drops, the hook behind him if he comes up.",
	"14": "The same two routes on both sides: a hook outside and an out inside. Pick a side and read the man in the flat.",
	"114": "The tight end and the slot man break out and the wide man hooks behind them.",
	"314": "A comeback by the weak man. On the strong side a hook with an out under it, where the backs' flood has left room.",
	"514": "A deep comeback by the weak man. On the strong side a hook with an out under it, where the backs' flood has left room.",
	"714": "A corner route by the weak man. On the strong side a hook with an out under it, where the backs' flood has left room.",
	"343": "Comebacks outside and a hook in the middle. Work the side away from the free safety: outside first, then the back, then the hook.",
	"43": "Comebacks outside and hooks inside, the same on both sides.",
	"444": "Three hooks. The linebackers cannot cover them and both backs: start away from the free safety and work in.",
	"44": "Hooks by the inside and the outside man. If the linebackers stay with the backs, one of them is open behind.",
	"545": "Deep comebacks outside and a hook in the middle. Work the side away from the free safety: outside first, then the back, then the hook.",
	"45": "Deep comebacks outside and hooks inside, the same on both sides.",
	"55": "All four receivers come back to the ball outside, with the back over the middle.",
	"999": "Everybody straight up. Throw it at the worse safety, or to a back underneath if they all run with it.",
	"866": "A post by the weak man clears the middle for two ins behind it, one deeper than the other.",
	"266": "Two ins from the strong side, one deeper than the other, while the tight end blocks and then drags under them.",
	"66": "Two ins from the strong side, one deeper than the other, with a drag coming the other way under them.",
	"639": "The outside man runs the corner off, and the out by the inside man comes in under him. The back in the flat is next.",
	"39": "The outside man runs the corner off, and the out by the inside man comes in under him.",
	"96/39": "On each side one man straight up and the other under him: an in on the weak side, an out on the strong one.",
	"853": "A post by the weak man, and comebacks by the two on the strong side. The backs break away from the men on them.",
	"683": "An in by the weak man under the inside man's post. The comeback outside is alone with his corner.",
	"693": "An in by the weak man under the inside man, who goes straight up. The comeback outside is alone with his corner.",
	"787": "Corner routes outside and a post inside: three men deep against two safeties.",
	"487": "A hook by the weak man. On the strong side a post inside and a corner route outside pull the safeties apart.",
	"272": "The wide men stop, then come under across the middle, behind linebackers chasing the two corner routes.",
	"772": "Two corner routes take the safeties away, and the wide man stops and then comes under across the middle.",
	"72": "The inside man goes to the corner, and the outside man stops and then comes under where he was.",
	"225": "Two men stop and then come under across the middle, with a deep comeback by the third. The backs go to the corners.",
	"595": "Comebacks outside with the inside man straight up between them. He holds the safety while the backs work underneath.",
	"995": "Two men straight up hold the safeties for the comeback outside, and for the backs underneath.",
	"695": "The slot man straight up, a comeback outside him and an in by the tight end behind the linebackers.",
	"873": "A post by the weak man and a corner route by the inside man, with a back flying up outside behind the post.",
	"872": "A post and a corner route go deep, and the outside man stops and then comes under across the middle.",
	"944": "The weak man runs off the top and a back bends out behind him. The two hooks on the strong side are next.",
	"548": "A deep comeback by the weak man, with a back up the seam inside him. Hook and post on the strong side.",
	"15": "A deep comeback outside the inside man's out on the strong side, and a hook by the weak man.",
	"16": "The outside man goes in behind the inside man's out, and the weak man hooks. Watch the free safety.",
	"17": "The outside man goes to the corner over the inside man's out, and the weak man hooks.",
	"18": "The outside man runs the post over the inside man's out, and the weak man hooks. Watch the free safety.",
	"53": "Both men on the strong side come back outside, one behind the other, and the weak man hooks.",
	"549": "A comeback by the weak man and a hook in the middle, while the outside man runs off the top for the strong back.",
	"519": "A comeback by the weak man. On the strong side one man straight up, one out under him, and a back to the corner between.",
	"965": "The weak man runs off the top for the back under him. The in and the comeback are on the other side.",
	"865": "A post by the weak man crosses with the back going to the corner. The in and the comeback are on the other side.",
	"568": "A back up the seam, an in behind him and a post behind that, with a comeback by the weak man.",
	"408": "A hook by the weak man and a post by the strong one off the fake, while the tight end stays in.",
	"326": "The quarterback comes out the other way from the fake. The comeback is in front of him, and two men cross the field to him.",
	"289": "The weak man crosses the field under the inside man's post, with a back dragging under both.",
	"288": "The weak man crosses the field under two posts, with a back dragging under everybody.",
	"287": "The tight end crosses the field between a post and a corner route.",
	"826": "A post by the weak man clears the way for two men crossing from the strong side, one over the other.",
	"Sneak": "The tight end blocks as if it were a run, then slips out to the flat by himself.",
}

## The other line-ups the book uses out of each formation: the men who stand
## somewhere else than usual.
const SPOTS := {
	"Red": ["Z:-5.5:-1.6"],
	"Brown": ["Z:-5.5:-1.6"],
	"Slot": ["H:-2.8:-4.5 RB:0:-4.5", "H:0:-4.5 RB:2.8:-4.5", "Z:-8:-1.6"],
	"Twin Split": ["RB:0:-4.5", "Y:-5:-1.6", "Y:21:-1.6", "Y:-5:-1.6 RB:0:-4.5"],
	"Ace": ["RB:2.8:-4.5"],
	"Ace Slot": ["H:-12:-1.6", "H:-2.8:-4.5"],
}

## The plays of each formation, in the order of the book.
const PLAYS := {
	"Red": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:out_5 Y:skinny_post H:slide_left RB:slide_right", 43],
		["Qk 222 Backs Shoot", 0, "quick 1", "", "X:slant Z:slant Y:slant H:flat_left RB:flat_right", 47],
		["Zin Qk 222 Backs Shoot", 0, "quick 1", "Z short 7", "X:slant Z:slant Y:slant H:flat_left RB:flat_right", 50],
		["Hip Qk 222 Backs Shoot", 0, "quick 1", "H short -7", "X:slant Z:slant Y:slant H:flat RB:flat_right", 50],
		["West Qk 414 Flat/Hash", 0, "quick 1", "", "X:curl Z:curl Y:out_5 H:slide_left RB:curl", 54],
		["Firm 343 Backs Hook", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_left RB:hook_right", 58],
		["Firm 444 Backs Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:graydog_left RB:graydog_right", 62],
		["Firm 414 Fan/Hash", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:graydog_left RB:curl", 69],
		["Firm 999 Backs Fan", 0, "drop 1", "", "X:go Z:go Y:go H:graydog_left RB:graydog_right", 70],
		["Firm 999 Backs Wide", 0, "drop 1", "", "X:go Z:go Y:go H:swing_left RB:swing_right", 73],
		["Flare 444 Backs Fan", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:graydog_left RB:graydog_right", 77],
		["Flare 545 Backs Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:hook_14 H:hook_left RB:hook_right", 81],
		["Flare 866 Fan/Under", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:graydog_left RB:angle", 85],
		["Flare 866 Under/Draw", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:late_drag RB:=middle", 88],
		["Flare 866 Draw/Fan", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:graydog_left RB:=middle", 88],
		["Flare 866 Under/Fan", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:late_drag RB:graydog_right", 88],
		["Flare 639 Under/Flat", 0, "drop 1", "", "X:in_15 Z:go Y:out_15 H:late_drag RB:slide_right", 89],
		["Flare 414 Check/Close", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:hook_left RB:go", 93],
		["Flare 853 Backs Choice", 0, "drop 1", "", "X:mills Z:comeback Y:weave H:back_option RB:back_option", 97],
		["Zoom Flare 853 Backs Choice", 1, "drop 1", "Z across 9", "X:mills Z:comeback Y:weave H:back_option RB:back_option", 100],
		["Flare 787 Backs Fan", 0, "drop 1", "", "X:corner Z:corner Y:skinny_post H:graydog_left RB:graydog_right", 104],
		["Flare Delay 272 Flag/Pole", 0, "drop 1", "", "X:under Z:under Y:corner H:corner RB:back_post", 110],
		["Delay 225 Backs Flag", 0, "drop 1", "", "X:under Z:comeback_18 Y:under H:corner RB:corner", 112],
		["West 548 Seam/Wide", 0, "drop 1", "", "X:comeback_18 Z:mills Y:hook_14 H:seam RB:swing_left", 140],
		["Stub 549 Hook/Option", 0, "drop 1", "", "X:comeback_18 Z:go Y:hook_14 H:hook_left RB:back_option", 154],
		["Zin Stub 549 Hook/Option", 0, "drop 1", "Z short 7", "X:comeback_18 Z:go Y:hook_14 H:hook_left RB:back_option", 157],
		["Stub 519 Hook/Fin", 0, "drop 1", "", "X:comeback_18 Z:go Y:out_12 H:hook_left RB:corner", 157],
		["Stub 595 Hook/Angle", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:hook_left RB:angle", 158],
		["Stub 595 Hook/Choice", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:hook_left RB:back_option", 161],
		["Buck 965 Option/Hook", 0, "drop 1", "", "X:go Z:comeback_18 Y:in_12 H:back_option RB:hook_right", 165],
		["Buck 965 Backs Hook", 0, "drop 1", "", "X:go Z:comeback_18 Y:in_12 H:hook_left RB:hook_right", 168],
		["Buck 965 Out/Hook", 0, "drop 1", "", "X:go Z:comeback_18 Y:in_12 H:out_8 RB:hook_right", 168],
		["Buck 965 Fin/Hook", 0, "drop 1", "", "X:go Z:comeback_18 Y:in_12 H:out_20 RB:hook_right", 168],
		["Buck 865 Flag/Hook", 0, "drop 1", "", "X:mills Z:comeback_18 Y:in_12 H:corner RB:hook_right", 168],
		["Buck 568 Seam/Draw", 0, "drop 1", "", "X:comeback_18 Z:mills Y:in_12 H:seam RB:=middle", 168],
		["Buck 595 Angle/Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:angle RB:hook_right", 169],
		["Buck 595 Choice/Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:back_option RB:hook_right", 172],
		["Buck 595 In/Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:in_10 RB:hook_right", 172],
		["Boot 56 326 Fly", 0, "boot -1 H", "", "X:comeback Z:in_15 Y:deep_cross H:=middle RB:fly_right", 11],
		["Zin Firm 414 Y Sneak", 0, "drop 1", "Z short 7", "X:hook_14 Z:hook_14 Y:flat+sell H:mid_spot RB:fly_right", 18],
		["Zin 31 Slant Y Sneak", 0, "drop 1 H", "Z short 7", "X:hook_14 Z:hook_14 Y:flat+sell H:=middle RB:fly_right", 18],
		["Zin 30 Slant Y Sneak", 0, "drop -1 RB", "Z short 7", "X:hook_14 Z:hook_14 Y:flat+sell H:mid_spot RB:=middle", 18],
		["Flare Cross 826 Under/Loop", 0, "drop 1", "", "X:mills Z:in_15 Y:crosser H:swing_left RB:angle", 20],
		["Draw Pass 826 Fan", 0, "drop -1 RB", "", "X:mills Z:in_15 Y:deep_cross H:graydog_left RB:=middle", 20],
	],
	"Brown": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:out_5 Y:skinny_post H:slide_left RB:slide_right", 46],
		["West Qk 101 Close/Drift", 0, "quick 1", "", "X:out_5 Z:out_5 H:go RB:slide_left", 46],
		["West Qk 222 Shoot/Check", 0, "quick 1", "", "X:slant Z:slant Y:slant H:flat_left RB:hook_left", 50],
		["West Qk 212 Shoot/Check", 0, "quick 1", "", "X:slant Z:slant Y:out_5 H:flat_left RB:hook_left", 50],
		["West Qk 414 Close/Wide", 0, "quick 1", "", "X:curl Z:curl Y:out_5 H:go RB:swing_left", 51],
		["Zin West Qk 414 Flat/Hash", 0, "quick 1", "Z short 7", "X:curl Z:curl Y:out_5 H:slide_left RB:curl", 54],
		["West Firm 414 Hide", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:flat_left RB:swing_left", 54],
		["Firm 343 Hook/Hash", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_left RB:curl", 61],
		["Firm 444 Fan/Hash", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:graydog_left RB:curl", 65],
		["West Firm 444 Stop/Wide", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:hook_left RB:swing_left", 65],
		["West Firm 444 Fan/Stop", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:graydog_left RB:hook_left", 65],
		["Firm 414 Fan/Hash", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:graydog_left RB:curl", 66],
		["West Firm 999 Fan/Check", 0, "drop 1", "", "X:go Z:go Y:go H:graydog_left RB:hook_left", 73],
		["Flare 444 Fan/Hash", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:graydog_left RB:curl", 80],
		["West 444 Fan/Stop", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:graydog_left RB:hook_left", 80],
		["Flare 545 Hook/Hash", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:hook_14 H:hook_left RB:curl", 84],
		["West 545 Hook/Check", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:hook_14 H:hook_left RB:hook_left", 84],
		["Flare 866 Draw/Under", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:=middle RB:angle", 88],
		["Flare 414 Close/Check", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:go RB:hook_right", 96],
		["West 414 Close/Check", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:go RB:hook_left", 96],
		["West 853 Choice/Wide", 0, "drop 1", "", "X:mills Z:comeback Y:weave H:back_option RB:swing_left", 100],
		["Flare 683 Under/Loop", 0, "drop 1", "", "X:in_15 Z:comeback Y:skinny_post H:late_drag RB:swing_right", 101],
		["Flare 693 Under/Loop", 0, "drop 1", "", "X:in_15 Z:comeback Y:go H:late_drag RB:swing_right", 105],
		["West 787 Fan/Under", 0, "drop 1", "", "X:corner Z:corner Y:skinny_post H:graydog_left RB:hook_left", 108],
		["West 487 Fan/Under", 0, "drop 1", "", "X:hook_18 Z:corner Y:skinny_post H:graydog_left RB:hook_left", 108],
		["Flare Delay 272 Flag/Pole", 0, "drop 1", "", "X:under Z:under Y:corner H:corner RB:back_post", 112],
		["West 595 Delay/Streak", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:zig_in RB:fly_left", 112],
		["East 873 Fly", 0, "drop 1", "", "X:mills Z:comeback Y:corner H:fly_left", 125],
		["Flare 872 Fly/Wide", 0, "drop 1", "", "X:mills Z:under Y:corner H:fly_left RB:swing_right", 128],
		["Flare 873 Fly/Draw", 0, "drop 1", "", "X:mills Z:comeback Y:corner H:fly_left RB:=middle", 128],
		["West 944 Fin/Wide", 0, "drop 1", "", "X:go Z:hook_18 Y:hook_14 H:out_20 RB:swing_left", 133],
		["Zoom West 944 Fin/Wide", 1, "drop 1", "Z across 9", "X:go Z:hook_18 Y:hook_14 H:out_20 RB:swing_left", 136],
		["West 548 Seam/Wide", 0, "drop 1", "", "X:comeback_18 Z:mills Y:hook_14 H:seam RB:swing_left", 137],
		["West 314 Hash/Wide", 0, "drop 1", "", "X:comeback Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["West 414 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["West 514 Hash/Wide", 0, "drop 1", "", "X:comeback_18 Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["West 714 Hash/Wide", 0, "drop 1", "", "X:corner Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["West 66 Under/Wide", 0, "drop 1", "", "X:comeback_18 Z:in_15 Y:in_12 H:drag RB:swing_left", 144],
		["West 44 Hook/Wide", 0, "drop 1", "", "X:comeback_18 Z:hook_18 Y:hook_14 H:hook_left RB:swing_left", 144],
		["West 15 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:comeback_18 Y:out_8 H:mid_spot RB:swing_left", 150],
		["West 16 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:in_15 Y:out_8 H:mid_spot RB:swing_left", 150],
		["West 17 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:corner Y:out_8 H:mid_spot RB:swing_left", 150],
		["West 18 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:mills Y:out_8 H:mid_spot RB:swing_left", 150],
		["West 39 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:go Y:out_15 H:mid_spot RB:swing_left", 150],
		["West 53 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:comeback Y:weave H:mid_spot RB:swing_left", 150],
		["West 72 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:under Y:corner H:mid_spot RB:swing_left", 150],
		["16 Pass 408 Fan", 0, "drop -1 RB", "", "X:hook_18 Z:mills H:graydog_left RB:=middle", 10],
		["Zin 16 Pass Y Sneak", 0, "drop -1 RB", "Z short 7", "X:hook_14 Z:hook_14 Y:flat+sell H:mid_spot RB:=middle", 18],
		["Flare Cross 289 Under/Loop", 0, "drop 1", "", "X:deep_cross Z:go Y:skinny_post H:late_drag RB:swing_right", 20],
	],
	"Blue": [
		["Firm 343 Backs Hook", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_left RB:hook_right", 61],
		["Firm 444 Backs Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:graydog_left RB:graydog_right", 65],
		["South Firm 999 Fan/Check", 0, "drop 1", "", "X:go Z:go Y:go H:hook_right RB:graydog_right", 73],
		["Flare 444 Backs Fan", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:graydog_left RB:graydog_right", 80],
		["Flare 545 Backs Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:hook_14 H:hook_left RB:hook_right", 84],
		["Flare 787 Backs Fan", 0, "drop 1", "", "X:corner Z:corner Y:skinny_post H:graydog_left RB:graydog_right", 108],
		["South 787 Fan/Under", 0, "drop 1", "", "X:corner Z:corner Y:skinny_post H:hook_right RB:graydog_right", 108],
		["Stub 549 Hook/Option", 0, "drop 1", "", "X:comeback_18 Z:go Y:hook_14 H:hook_left RB:back_option", 157],
		["Stub 595 Hook/Angle", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:hook_left RB:angle", 161],
	],
	"I": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:out_5 Y:skinny_post H:slide_left RB:slide_right", 46],
		["West Qk 414 Close/Wide", 0, "quick 1", "", "X:curl Z:curl Y:out_5 H:go RB:swing_left", 54],
		["West Firm 414 Close/Wide", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:go RB:swing_left", 69],
		["Firm 999 Backs Fan", 0, "drop 1", "", "X:go Z:go Y:go H:graydog_left RB:graydog_right", 73],
		["Flare 866 Fan/Draw", 0, "drop 1", "", "X:mills Z:in_15 Y:in_12 H:graydog_left RB:=middle", 88],
		["Flare 639 Under/Loop", 0, "drop 1", "", "X:in_15 Z:go Y:out_15 H:late_drag RB:swing_right", 92],
		["Flare 787 Backs Fan", 0, "drop 1", "", "X:corner Z:corner Y:skinny_post H:graydog_left RB:graydog_right", 108],
		["West 414 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
	],
	"Slot": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:skinny_post Y:out_5 H:slide_left RB:slide_right", 46],
		["Qk 212 Shoot/Under", 0, "quick 1", "", "X:slant Z:out_5 Y:slant H:flat_left RB:angle", 50],
		["Brown West Qk 414 Flat/Hash", 1, "quick 1", "", "X:curl Z:out_5 Y:curl H:slide_left RB:curl", 54],
		["Firm 343 Flash/Hook", 0, "drop 1", "", "X:comeback Z:hook_14 Y:weave H:hitch_8 RB:hook_right", 61],
		["Firm 444 Hook/Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:hook_left RB:graydog_right", 65],
		["Firm 414 Flash/Hash", 0, "drop 1", "", "X:hook_14 Z:out_8 Y:hook_14 H:hitch_8 RB:curl", 69],
		["Flare 444 Hook/Fan", 0, "drop 1", "", "X:hook_18 Z:hook_14 Y:hook_14 H:hook_left RB:graydog_right", 80],
		["Brown Flare 866 Draw/Under", 1, "drop 1", "", "X:in_15 Z:in_12 Y:skinny_post H:=middle RB:angle", 88],
		["Brown Flare 639 Under/Loop", 1, "drop 1", "", "X:go Z:out_15 Y:in_12 H:late_drag RB:swing_right", 92],
		["Brown Flare 414 Close/Check", 1, "drop 1", "", "X:hook_18 Z:out_8 Y:hook_14 H:go RB:hook_right", 96],
		["Blue South 414 Close/Check", 2, "drop 1", "", "X:hook_18 Z:out_8 Y:hook_14 H:hook_right RB:go", 96],
		["Flare 853 Backs Choice", 0, "drop 1", "", "X:comeback Z:weave Y:skinny_post H:back_option RB:back_option", 100],
		["Brown Delay 272 Flag/Pole", 1, "drop 1", "", "X:under Z:corner Y:under H:corner RB:back_post", 112],
		["Delay 225 Backs Flag", 0, "drop 1", "", "X:comeback_18 Z:under Y:under H:corner RB:corner", 112],
		["Brown East 873 Fly", 1, "drop 1", "", "X:comeback Z:corner Y:skinny_post H:fly_left", 128],
		["Blue South 944 Fin/Wide", 2, "drop 1", "", "X:go Z:go Y:hook_14 H:swing_right RB:corner", 136],
		["Stub 549 Hook/Option", 0, "drop 1", "", "X:go Z:hook_14 Y:weave H:hook_left RB:back_option", 157],
		["Stub 519 Hook/Fin", 0, "drop 1", "", "X:go Z:out_12 Y:weave H:hook_left RB:corner", 157],
		["Stub 595 Hook/Angle", 0, "drop 1", "", "X:comeback_18 Z:go Y:weave H:hook_left RB:angle", 161],
		["Stub 595 Flash/Angle", 0, "drop 1", "", "X:comeback_18 Z:go Y:weave H:hitch_8 RB:angle", 161],
		["Brown Buck 865 Flag/Hook", 1, "drop 1", "", "X:comeback_18 Z:in_12 Y:skinny_post H:corner RB:hook_right", 168],
		["Zin Firm 114 Q Sneak", 3, "drop 1", "Z across 9", "X:hook_14 Z:out_8 Y:flat+sell H:hitch_8 RB:curl", 18],
		["Brown Cross 289 Under/Loop", 1, "drop 1", "", "X:go Z:skinny_post Y:deep_cross H:late_drag RB:swing_right", 20],
		["Brown Cross 288 Under/Loop", 1, "drop 1", "", "X:mills Z:skinny_post Y:deep_cross H:late_drag RB:swing_right", 20],
	],
	"Twin Split": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:out_5 Y:skinny_post H:slide_left RB:slide_right", 46],
		["Qk 222 Backs Shoot", 0, "quick 1", "", "X:slant Z:slant Y:slant H:flat_left RB:flat_right", 50],
		["Tom Qk 212 Shoot/Under", 2, "quick 1", "Y across 5.5", "X:slant Z:slant Y:out_5 H:flat_left RB:angle", 50],
		["Firm 343 Backs Hook", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_left RB:hook_right", 61],
		["Firm 444 Backs Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:graydog_left RB:graydog_right", 65],
		["Flare 444 Backs Fan", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:graydog_left RB:graydog_right", 80],
		["Flare 545 Backs Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:hook_14 H:hook_left RB:hook_right", 84],
		["Flare 853 Backs Choice", 0, "drop 1", "", "X:mills Z:comeback Y:weave H:back_option RB:back_option", 100],
		["Tom Flare 853 Backs Choice", 2, "drop 1", "Y across 5.5", "X:mills Z:comeback Y:weave H:back_option RB:back_option", 100],
		["Tim Flare 853 Backs Choice", 3, "drop 1", "Y short 5.5", "X:mills Z:comeback Y:weave H:back_option RB:back_option", 100],
		["Brown Flare 683 Under/Loop", 1, "drop 1", "", "X:in_15 Z:comeback Y:skinny_post H:late_drag RB:swing_right", 105],
		["East 873 Fly", 0, "drop 1", "", "X:mills Z:comeback Y:corner H:fly_left", 128],
		["Brown West 944 Fin/Wide", 1, "drop 1", "", "X:go Z:hook_18 Y:hook_14 H:out_20 RB:swing_left", 136],
		["Brown Tom West 944 Fin/Wide", 4, "drop 1", "Y across 5.5", "X:go Z:hook_18 Y:hook_14 H:out_20 RB:swing_left", 136],
		["Brown West 548 Seam/Wide", 1, "drop 1", "", "X:comeback_18 Z:mills Y:hook_14 H:seam RB:swing_left", 140],
		["Brown West 414 Hash/Wide", 1, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["Brown West 66 Under/Wide", 1, "drop 1", "", "X:comeback_18 Z:in_15 Y:in_12 H:drag RB:swing_left", 146],
		["Brown West 44 Hook/Wide", 1, "drop 1", "", "X:comeback_18 Z:hook_18 Y:hook_14 H:hook_left RB:swing_left", 146],
		["Stub 549 Hook/Option", 0, "drop 1", "", "X:comeback_18 Z:go Y:hook_14 H:hook_left RB:back_option", 157],
		["Stub 595 Hook/Angle", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:hook_left RB:angle", 161],
	],
	"Ace": [
		["Str Qk 222 Backs Shoot", 1, "quick 1", "", "X:slant Z:slant Y:slant H:flat RB:flat_right", 50],
		["West Qk 414 Flat/Hash", 0, "quick 1", "", "X:curl Z:curl Y:out_5 H:flat RB:curl", 54],
		["Firm 414 Out/Hash", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:out_8 RB:curl", 69],
		["Flare 639 Under/Loop", 0, "drop 1", "", "X:in_15 Z:go Y:out_15 H:late_drag RB:swing_right", 92],
		["Flare 414 Close/Check", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:go RB:hook_right", 96],
		["Buck 683 In/Loop", 0, "drop 1", "", "X:in_15 Z:comeback Y:skinny_post H:in_5 RB:swing_right", 105],
		["Flare Delay 272 Flag/Pole", 0, "drop 1", "", "X:under Z:under Y:corner H:corner RB:back_post", 112],
		["Buck 873 Fly", 0, "drop 1", "", "X:mills Z:comeback Y:corner H:wheel", 128],
		["West 944 Fin/Wide", 0, "drop 1", "", "X:go Z:hook_18 Y:hook_14 H:out_20 RB:swing_left", 136],
		["West 548 Seam/Wide", 0, "drop 1", "", "X:comeback_18 Z:mills Y:hook_14 H:seam RB:swing_left", 140],
		["West 514 Hash/Wide", 0, "drop 1", "", "X:comeback_18 Z:hook_18 Y:out_8 H:mid_spot RB:swing_left", 143],
		["West 66 Under/Wide", 0, "drop 1", "", "X:comeback_18 Z:in_15 Y:in_12 H:drag RB:swing_left", 146],
		["West 44 Hook/Wide", 0, "drop 1", "", "X:comeback_18 Z:hook_18 Y:hook_14 H:hitch_8 RB:swing_left", 146],
		["Str Stub 549 Hook/Option", 1, "drop 1", "", "X:comeback_18 Z:go Y:hook_14 H:hitch_8 RB:back_option", 157],
		["Str Stub 595 Hook/Angle", 1, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:hitch_8 RB:angle", 161],
		["Buck 965 Option/Hook", 0, "drop 1", "", "X:go Z:comeback_18 Y:in_12 H:choice RB:hook_right", 168],
		["Buck 595 Angle/Hook", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:go H:slant RB:hook_right", 172],
	],
	"Ace Slot": [
		["Qk 181 Backs Drift", 0, "quick 1", "", "X:out_5 Z:skinny_post Y:out_5 H:flat RB:slide_right", 46],
		["How Qk 181 Backs Drift", 1, "quick 1", "", "X:out_5 Z:skinny_post Y:out_5 H:hitch RB:slide_right", 46],
		["Firm 343 Flash/Hook", 0, "drop 1", "", "X:comeback Z:hook_14 Y:weave H:hitch_8 RB:hook_right", 61],
		["Hip Firm 343 Flash/Hash", 2, "drop 1", "H short -9", "X:comeback Z:hook_14 Y:weave H:hitch_8 RB:hook_right", 61],
		["Firm 444 Flash/Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:hitch_8 RB:graydog_right", 65],
		["Firm Buck 414 Flash", 0, "drop 1", "", "X:hook_14 Z:out_8 Y:hook_14 H:hitch_8", 69],
		["Firm 999 Backs Fan", 0, "drop 1", "", "X:go Z:go Y:go H:out_8 RB:graydog_right", 73],
		["Flare 444 Flash/Fan", 0, "drop 1", "", "X:hook_18 Z:hook_14 Y:hook_14 H:hitch_8 RB:graydog_right", 80],
		["How Flare 444 Fan/Flash", 1, "drop 1", "", "X:hook_18 Z:hook_14 Y:hook_14 H:hitch_8 RB:graydog_right", 80],
		["Hip Flare 444 Fan/Flash", 2, "drop 1", "H short -9", "X:hook_18 Z:hook_14 Y:hook_14 H:hitch_8 RB:graydog_right", 80],
		["Flare 545 Flash/Hash", 0, "drop 1", "", "X:comeback_18 Z:hook_14 Y:weave H:hitch_8 RB:curl", 84],
		["How Flare 545 Flash/Hook", 1, "drop 1", "", "X:comeback_18 Z:hook_14 Y:weave H:hitch_8 RB:hook_right", 84],
		["Hip East 545 Flash", 2, "drop 1", "H short -9", "X:comeback_18 Z:hook_14 Y:weave H:hitch_8", 84],
		["East 266 Fly", 0, "drop 1", "", "X:in_15 Z:in_12 Y:late_drag H:wheel", 88],
		["Hip Buck 866 Flash", 2, "drop 1", "H short -9", "X:in_15 Z:in_12 Y:skinny_post H:hitch_8", 88],
		["Flare 639 Under/Loop", 0, "drop 1", "", "X:go Z:out_15 Y:in_12 H:drag RB:swing_right", 92],
		["Flare 414 Check/Close", 0, "drop 1", "", "X:hook_18 Z:out_8 Y:hook_14 H:delay RB:go", 96],
		["Flare 414 Close/Check", 0, "drop 1", "", "X:hook_18 Z:out_8 Y:hook_14 H:go RB:hook_right", 96],
		["Flare 683 Under/Loop", 0, "drop 1", "", "X:comeback Z:skinny_post Y:in_12 H:late_drag RB:swing_right", 105],
		["How Buck 683 In/Loop", 1, "drop 1", "", "X:comeback Z:skinny_post Y:in_12 H:in_12 RB:swing_right", 105],
		["Hip Buck 683 In/Loop", 2, "drop 1", "H short -9", "X:comeback Z:skinny_post Y:in_12 H:in_12 RB:swing_right", 105],
		["Flare 787 Backs Fan", 0, "drop 1", "", "X:corner Z:skinny_post Y:corner H:out_8 RB:graydog_right", 108],
		["Flare 772 Delay/Pole", 0, "drop 1", "", "X:under Z:corner Y:corner H:zig_in RB:back_post", 112],
		["How Buck Delay Dble 72 Pole", 1, "drop 1", "", "X:under Z:corner Y:corner H:under RB:back_post", 112],
		["Buck 873 Fly", 0, "drop 1", "", "X:comeback Z:corner Y:skinny_post H:wheel", 128],
		["West 944 Fin/Wide", 0, "drop 1", "", "X:hook_18 Z:hook_14 Y:go H:out_20 RB:swing_left", 136],
		["West 514 Hash/Wide", 0, "drop 1", "", "X:hook_18 Z:out_8 Y:weave H:mid_spot RB:swing_left", 143],
		["West 66 Under/Wide", 0, "drop 1", "", "X:in_15 Z:in_12 Y:weave H:drag RB:swing_left", 146],
		["West 44 Hook/Wide", 0, "drop 1", "", "X:hook_18 Z:hook_14 Y:weave H:hitch_8 RB:swing_left", 146],
		["Buck 965 Option/Hook", 0, "drop 1", "", "X:comeback_18 Z:in_12 Y:go H:choice RB:hook_right", 168],
		["Buck 995 Angle/Hook", 0, "drop 1", "", "X:comeback_18 Z:go Y:go H:slant RB:hook_right", 172],
		["Firm 114 Q Sneak", 0, "drop 1", "", "X:hook_14 Z:out_8 Y:flat+sell H:hitch_8 RB:curl", 18],
		["17 Pass Q Sneak", 0, "drop 1 RB", "", "X:hook_14 Z:out_8 Y:flat+sell H:hitch_8 RB:=middle", 18],
		["Buck Cross 289 Flash/Loop", 0, "drop 1", "", "X:go Z:skinny_post Y:deep_cross H:hitch_8 RB:swing_right", 20],
		["Buck Bluff 114 Q Sneak", 0, "drop 1", "", "X:hook_14 Z:out_8 Y:flat+sell H:drag", 173],
		["How Buck Bluff 114 Hook", 1, "drop 1", "", "X:hook_14 Z:out_8 Y:out_8 H:hook_14", 173],
		["Hip Buck Bluff 695 Hook", 2, "drop 1", "H short -9", "X:comeback_18 Z:go Y:in_12 H:hook_14", 173],
		["How Buck Bluff 866 Hook", 1, "drop 1", "", "X:in_15 Z:in_12 Y:skinny_post H:hook_14", 173],
		["How Buck Bluff 444 Hook", 1, "drop 1", "", "X:hook_18 Z:hook_14 Y:hook_14 H:hook_14", 173],
		["How Buck Bluff Q Cross 287 Hook", 1, "drop 1", "", "X:corner Z:skinny_post Y:deep_cross H:hook_14", 173],
	],
	"Duce": [
		["Firm Dble 44 Fan", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:hook_14 H:hook_14 RB:graydog_left", 65],
		["Firm Dble 45 Hook", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_14 RB:hook_left", 84],
		["Flare Dble 39 Loop", 0, "drop 1", "", "X:go Z:go Y:out_15 H:out_15 RB:swing_left", 92],
		["Flare Dble 14 Check", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:out_8 H:out_8 RB:hook_left", 96],
		["West Dble 44 Hash", 0, "drop 1", "", "X:hook_18 Z:hook_18 Y:hook_14 H:hook_14 RB:curl", 21],
	],
	"Double": [
		["West Qk Dble 14 Hash", 0, "quick 1", "", "X:curl Z:curl Y:out_5 H:out_5 RB:curl", 54],
		["Buck Dble 43", 0, "drop 1", "", "X:comeback Z:comeback Y:hook_14 H:hook_14", 61],
		["West Firm Dble 14 Hash", 0, "drop 1", "", "X:hook_14 Z:hook_14 Y:out_8 H:out_8 RB:curl", 69],
		["Buck Dble 55 Hash", 0, "drop 1", "", "X:comeback_18 Z:comeback_18 Y:weave H:weave RB:curl", 22],
	],
	"Dual": [
		["Buck 96/39 Hash", 0, "drop 1", "", "X:in_15 Z:go Y:out_15 H:go RB:curl", 21],
	],
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for full: String in Formations.EAGLES:
		var formation := full.trim_prefix(FORMATION)
		for row: Array in PLAYS.get(formation, []):
			out.append(_make(formation, row))
	return out


static func _make(formation: String, row: Array) -> PlayData:
	var at := spots(formation, row[1])
	var p := ActionPass.build_any(row[0], FORMATION + formation, at, _spec(at, row))
	p.id = key(formation, row[0])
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
	var at := Formations.eagles(FORMATION + formation)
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
			spec["routes"][role] = job.get_slice("+", 0)
			if job.contains("+"):
				spec["fakes"][role] = {"block": job.get_slice("+", 1)}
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


## The words on the card: what the pattern is for, and what the men in the
## backfield do with it.
static func _told(name: String, spec: Dictionary) -> String:
	var said := ""
	for word: String in name.split(" "):
		if PATTERNS.has(word):
			said = PATTERNS[word]
	var out: PackedStringArray = []
	for role: String in ["H", "RB"]:
		var id: String = spec["routes"].get(role, "")
		if id != "":
			out.append("%s: %s." % [role, RouteLibrary.label(id).to_lower()])
		elif spec["pass"]["fake"] == role:
			out.append("%s fakes a run." % role)
		else:
			out.append("%s stays in." % role)
	return "%s %s" % [said, " ".join(out)]
