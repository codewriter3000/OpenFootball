class_name CardinalsPlaybook
extends RefCounted
## The 2016 Arizona Cardinals passing game and the runs that go with it: Bruce
## Arians' offense, as the install book for that spring has it.
##
## A call is the formation, the side its strength is on, any motion, the
## protection and then the pattern: "Trips Rt Z Pl 62 F Raider X Shave". A "G"
## in front puts the quarterback in the gun. 50s are five-man protections, 60s
## and 70s six, 80s seven; an even number sets it to the right. Kick, Act, K
## and T.P. are play action, Waggle and Naked are bootlegs, and a two-figure
## number with a word after it (36 Power) is a run. The words at the end name
## the pattern, or the one man whose route is changed: "F Raider" gives F the
## out at ten yards that the book calls a raider.
##
## F is the second tight end, the slot or the fullback, whichever the men on
## the field make him: he is H here. The book's H is the halfback, RB here.
##
## The plays are as the book draws them, a strength-left one from the left. A
## row is the name, which of the formation's line-ups it is run from (0 is the
## formation as the designer has it), what the quarterback does, the motion,
## the jobs, the men it is run with where they are not the formation's usual
## ones, and the page of the book it is on. In the jobs a bare word is a route
## and "=" in front of one makes it a block, "<" or ">" the way. Whoever is
## left out blocks.

const NAME := "2016 Cardinals"
const PREFIX := "cardinals."
## The book's formations have names any playbook might use (Trips, Bunch,
## Empty), so the game's name for each has this in front of it. PLAYS, RUNS
## and SPOTS, and a play's id, go by the book's own.
const FORMATION := "AZ "

## What the book's words for routes mean, for the line under a play's name.
## The last of them in a call is the one its card explains.
const CONCEPTS := {
	"Shave": "Shave: the man named comes across shallow, under an in from the other side.",
	"Scrape": "Scrape: the man named comes across shallow and the in breaks behind him.",
	"Drag": "Drag: a shallow cross, five yards deep.",
	"Shallow": "Shallow: he crosses under everything, five yards deep.",
	"Basic": "Basic: the in at fourteen yards.",
	"Poco": "Poco: an out at ten yards, with the back side holding the middle.",
	"Semi": "Semi: the out at ten yards.",
	"Raider": "Raider: an out at ten yards from the man named.",
	"Bench": "Bench: outs at sixteen yards from both outside men.",
	"Sailor": "Sailor: the deep out, with a go outside it.",
	"Turn": "Turn: a comeback at sixteen yards, and a hook between the hashes inside it.",
	"Cab": "Cab: comebacks at eighteen yards outside, the seam up the middle.",
	"Caddy": "Caddy: the comeback at eighteen yards for the man named.",
	"Drive": "Drive: hooks at eighteen yards, inside and out.",
	"Hitch": "Hitch: eight yards and turn, both sides.",
	"Hunt": "Hunt: the eight-yard hitch outside a seam.",
	"Stick": "Stick: the tight end sits at five yards with a flat route outside him.",
	"Curl": "Curl: curls at twelve yards with a flat under them.",
	"Go": "Go: four men straight up the field, the inside ones reading the safeties.",
	"Seam": "Seam: the inside men go up the hashes and read the safeties.",
	"Choice": "Choice: the man named breaks out or in at six to eight yards, away from whoever is on him.",
	"Shake": "Shake: the man named breaks out or in off the man covering him.",
	"Devil": "Devil: an out at eight to ten yards under an in at sixteen from the same side.",
	"Skunk": "Skunk: the man named pushes out to seven yards and breaks to the post.",
	"Bang": "Bang: a skinny post for the man named.",
	"Post": "Post: the man named runs the post.",
	"Pylon": "Pylon: a deep cross aimed at the far pylon.",
	"Cross": "Cross: the deep crossing route.",
	"Wheel": "Wheel: out to the flat and then up the sideline.",
	"Sluggo": "Sluggo: slant, then go.",
	"Slant": "Slant: three steps and in.",
	"Smash": "Smash: a hitch outside with a corner route over it.",
	"Level": "Level: the man named comes in at five yards under a deeper in.",
	"Sink": "Sink: an in at sixteen yards behind the short routes.",
	"Fish": "Fish: the in at fourteen for the man named.",
	"Flat": "Flat: the man named goes straight to the flat.",
	"Angle": "Angle: the man named starts out and breaks back in.",
	"Over": "Over: a crossing route at twelve yards.",
	"Screen": "A screen: let the rush come, and throw it behind them.",
	"Scr": "A screen: let the rush come, and throw it behind them.",
	"Jailbreak": "Jailbreak: a screen to the outside man coming back in behind the line.",
}

## The runs, by the word a call ends in.
const RUN_WORDS := {
	"Dbl": "Double: two double teams at the point, and the back downhill behind them.",
	"Power": "Power: the fullback kicks out, the back-side guard pulls through, and the back goes off tackle.",
	"Pike": "Pike: power with one back. The back-side guard pulls through the hole.",
	"Part": "Part: the back steps away and comes back, behind a man who comes across to kick out the end.",
	"Truck": "Truck: a toss round the end, with the play side out in front.",
	"Taxi": "Taxi: the toss against a nickel defense.",
	"Slash": "Slash: inside zone, with F coming back across to cut off the back side.",
	"Zone": "Zone: everybody steps play side, and the back picks his hole.",
	"Safety": "Safety: zone with two backs. The fullback goes through for the safety.",
	"Blunt": "Blunt: the inside run to the weak side.",
	"Bubble": "Blunt, or the bubble to the slot if nobody is out on him.",
	"Stretch": "Stretch: the wide zone, everybody reaching for the outside.",
	"Draw": "Draw: it looks like a pass until the back has the ball.",
	"Jackie": "A lead draw: the fullback goes up on a linebacker.",
	"Mike": "A lead draw, the fullback on the middle linebacker.",
	"Sam": "A lead draw, the fullback on the strong-side linebacker.",
	"Bob": "Bob: a draw with the back on a linebacker.",
	"Dive": "The quick dive, straight ahead.",
}

const SPOTS := {
	"Trips": [
		"X:-20 H:10:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:10:-1.6 Z:20:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:-17 H:9.5:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:11.5:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:10:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:10.5:-1.6 Z:20:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:-17 H:10.5:-1.6 Z:14.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:8.5 Z:17:-1.6 Y:4.4:-1.6 RB:-2.6:-5 QB:0:-5",
		"X:-16 H:9.5:-1.6 Z:17:-1.6 Y:4.3 RB:0:-6 QB:0:-1.8",
		"X:-15.5 H:7.5:-1.6 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-15.5 H:10:-1.6 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-15.5 H:8.5:-1.6 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:9.5:-1.6 Z:20:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-16 H:9.5:-1.6 Z:20:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-16 H:9.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-15.5 H:7.5:-1.6 Z:16:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-15.5 H:10:-1.6 Z:16:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-5.5 H:9.5:-1.6 Z:17:-1.6 Y:4.3 RB:-10:-1.6 QB:0:-5",
		"X:-5.6 H:10.5:-1.6 Z:20:-1.6 Y:4.3 RB:-7:-1.6 QB:0:-5",
		"X:-5.2 H:9:-1.6 Z:16:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-5.4 H:7.5 Z:17:-1.6 Y:4.6:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-6.5 H:9.5:-1.6 Z:20:-1.6 Y:4.7 RB:-8:-1.6 QB:0:-5",
		"X:-16 H:7.5 Z:16:-1.6 Y:5:-1.6 RB:-2.6:-5 QB:0:-5",
		"X:-16 H:9:-1.6 Z:16:-1.6 Y:4.8 RB:-2.6:-5 QB:0:-5",
		"X:-16 H:8:-1.6 Z:16:-1.6 Y:6.4 RB:-2.6:-5 QB:0:-5",
		"X:-16 H:9 Z:16:-1.6 Y:5.7:-1.6 RB:-2.6:-5 QB:0:-5",
		"X:-5.5 H:10:-1.6 Z:16:-1.6 Y:5.8 RB:-7:-1.6 QB:0:-5",
		"X:-6.2 H:9.5 Z:16:-1.6 Y:5.8:-1.6 RB:-12.5:-1.6 QB:0:-5",
		"X:-5.5 H:9:-1.6 Z:16:-1.6 Y:7.5 RB:-7:-1.6 QB:0:-5",
		"X:-5.5 H:9.5 Z:16:-1.6 Y:5.8:-1.6 RB:-7:-1.6 QB:0:-5",
		"X:-17 H:9.5 Z:16:-1.6 Y:4.9:-1.6 RB:-1.8:-5 QB:0:-5",
		"X:-17 H:9:-1.6 Z:20:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-14.5 H:10:-1.6 Z:17:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-17 H:11.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:8.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:9.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2.6:-5 QB:0:-5",
		"X:17 H:-12:-1.6 Z:-16.5:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:17 H:-9.5:-1.6 Z:-16:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:17 H:-9.5:-1.6 Z:-17:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:-17 H:10:-1.6 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:-7.5 Z:-16:-1.6 Y:-5:-1.6 RB:2.6:-5 QB:0:-5",
		"X:12.5 H:-10:-1.6 Z:-17:-1.6 Y:-4.7 RB:1.8:-5 QB:0:-5",
		"X:20 H:-9.5:-1.6 Z:-20:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:-17 H:8:-1.6 Z:17:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-18.5 H:8:-1.6 Z:18:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-17 H:9.5:-1.6 Z:16:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:10:-1.6 Z:18:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:17 H:-8:-1.6 Z:-17:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:-20 H:9.5:-1.6 Z:20:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:17 H:-9:-1.6 Z:-17:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Dice": [
		"X:-17 H:-9:-1.6 Z:14.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:-9:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-9.5:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-10:-1.6 Z:20:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-20 H:-9:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-9:-1.6 Z:17:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-20 H:-12:-1.6 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:17:-1.6 H:5.2 Z:-17 Y:-4.4:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-16 H:-5.2:-1.6 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20:-1.6 H:-4.6 Z:16:-1.6 Y:4.1 RB:2.2:-5 QB:0:-5",
		"X:-16:-1.6 H:-5.3 Z:20:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-16 H:0.2:-1.9 Z:16:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-16:-1.6 H:-7 Z:15.5:-1.6 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:-20.5 H:-11:-1.6 Z:20.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16:-1.6 H:-4.7 Z:20:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-16 H:10.5:-1.6 Z:20:-1.6 Y:5.2 RB:-5.7:-1.6 QB:0:-5",
		"X:-17 H:-10.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-20:-1.6 H:-5.5 Z:20:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-17 H:-6:-1.6 Z:20:-1.6 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:-17:-1.6 H:-5 Z:16:-1.6 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:-17 H:-5.5:-1.6 Z:17:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:-16:-1.6 H:-4 Z:17:-1.6 Y:4.3 RB:-2.6:-5 QB:0:-5",
		"X:-20:-1.6 H:-5.5 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-5.7:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:-8:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17:-1.6 H:-5.9 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20:-1.6 H:-6.3 Z:17 Y:4.6:-1.6 RB:-2.6:-5 QB:0:-5",
		"X:-17:-1.6 H:-5.7 Z:10.5:-1.6 Y:7 RB:18:-1.6 QB:0:-5",
		"X:-17:-1.6 H:-9 Z:17:-1.6 Y:4.3 RB:-1.8:-5 QB:0:-5",
		"X:-17:-1.6 H:-9.5 Z:16:-1.6 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:-17 H:-6.1:-1.6 Z:17:-1.6 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:17 H:8.5:-1.6 Z:-17:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
	],
	"Bunch": [
		"X:-17 H:4.3:-1.6 Z:9.5:-1.6 Y:7.5 RB:0:-7 QB:0:-1.8",
		"X:-17 H:5.2:-1.6 Z:9:-1.6 Y:8 RB:0:-7 QB:0:-1.8",
		"X:-14.5 H:4.3:-1.6 Z:9.5:-1.6 Y:7.5 RB:0:-7 QB:0:-1.8",
		"X:-14.5 H:4.6:-1.6 Z:8.5:-1.6 Y:5.7 RB:0:-7 QB:0:-1.8",
		"X:-15 H:4.6:-1.6 Z:8.5:-1.6 Y:5.8 RB:-2.2:-5 QB:0:-5",
		"X:-15 H:5.8 Z:8.5:-1.6 Y:4.6:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-6.5 H:6.3 Z:9:-1.6 Y:4.8:-1.6 RB:-10.5:-1.6 QB:0:-5",
		"X:-6.5 H:4.8:-1.6 Z:9:-1.6 Y:6.3 RB:-10.5:-1.6 QB:0:-5",
		"X:-5.5 H:5.6 Z:8.5:-1.6 Y:4.5:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-6.4 H:5.8 Z:8.5:-1.6 Y:4.7:-1.6 RB:-7.5:-1.6 QB:0:-5",
		"X:-16 H:5.6:-1.6 Z:11:-1.6 Y:8 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:8 Z:9.5:-1.6 Y:5.1:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:5.3 Z:8.5:-1.6 Y:4.4:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-9.5 H:5.1:-1.6 Z:8:-1.6 Y:6.4 RB:-10.5:-1.6 QB:0:-5",
		"X:-17 H:4.9:-1.6 Z:9.5:-1.6 Y:6.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:8 Z:10:-1.6 Y:4.5:-1.6 RB:0:-7 QB:0:-1.8",
		"X:17 H:-5.9 Z:-8.5:-1.6 Y:-4.6:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-17 H:6 Z:9:-1.6 Y:4.7:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:5.8 Z:7:-1.6 Y:4.8:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:17 H:-4.6:-1.6 Z:-6.5:-1.6 Y:-5.5 RB:0:-6.5 QB:0:-1.8",
		"X:-20 H:5.8 Z:7:-1.6 Y:4.8:-1.6 RB:-2.4:-5 QB:0:-5",
		"X:-17 H:5.2 Z:8.5:-1.6 Y:4.4:-1.6 RB:-2.4:-5 QB:0:-5",
		"X:-8.5 H:5.5:-1.6 Z:11.5:-1.6 Y:7.5 RB:-9.5:-1.6 QB:0:-5",
		"X:-17 H:5.4:-1.6 Z:10.5:-1.6 Y:7 RB:-2.2:-5 QB:0:-5",
		"X:5.6 H:-5.4:-1.6 Z:-10.5:-1.6 Y:-7 RB:7:-1.6 QB:0:-5",
		"X:17 H:-4.2:-1.6 Z:-8.5:-1.6 Y:-7 RB:0:-7 QB:0:-1.8",
	],
	"Trouble": [
		"X:-17 H:11:-1.6 Z:10 Y:4.5:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-14.5 H:11 Z:10:-1.6 Y:4.4:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-15.5 H:10.5:-1.6 Z:9 Y:4.6:-1.6 RB:-2.4:-5 QB:0:-5",
		"X:-6.5 H:9.5:-1.6 Z:8 Y:4.3:-1.6 RB:-10.5:-1.6 QB:0:-5",
		"X:-8 H:9.5:-1.6 Z:8.5 Y:5.1:-1.6 RB:-10.5:-1.6 QB:0:-5",
		"X:-5 H:9:-1.6 Z:8 Y:4.5:-1.6 RB:-6.2:-1.6 QB:0:-5",
		"X:-7 H:10:-1.6 Z:8.5 Y:4.4:-1.6 RB:-8:-1.6 QB:0:-5",
		"X:-5.4 H:10:-1.6 Z:9 Y:4.4:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:10.5:-1.6 Z:9 Y:4.4:-1.6 RB:-1.8:-5 QB:0:-5",
		"X:-20 H:10.5:-1.6 Z:9.5 Y:4.6:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-5.7 H:11:-1.6 Z:10 Y:4.6:-1.6 RB:-7:-1.6 QB:0:-5",
		"X:-16 H:9.5:-1.6 Z:8 Y:4.6:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:12.5:-1.6 Z:10 Y:4.4:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:7 H:-10.5:-1.6 Z:-9.5 Y:-4.5:-1.6 RB:8.5:-1.6 QB:0:-5",
		"X:17 H:-9.5:-1.6 Z:-8 Y:-4.6:-1.6 RB:2.2:-5 QB:0:-5",
		"X:-17 H:9.5:-1.6 Z:8.5 Y:4.3:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:20 H:-9.5:-1.6 Z:-8.5 Y:-4.3:-1.6 RB:2.4:-5 QB:0:-5",
		"X:17 H:-10.5:-1.6 Z:-9 Y:-4.4:-1.6 RB:1.8:-5 QB:0:-5",
	],
	"Empty": [
		"X:-16:-1.6 H:10:-1.6 Z:20:-1.6 Y:4 RB:-6.4 QB:0:-5",
		"X:-7 H:8.5:-1.6 Z:15.5:-1.6 Y:4.3 RB:-8.5:-1.6 QB:0:-5",
		"X:-17 H:10:-1.6 Z:20:-1.6 Y:4.3 RB:-5.9:-1.6 QB:0:-5",
		"X:-20 H:10.5:-1.6 Z:20:-1.6 Y:4.3 RB:-9:-1.6 QB:0:-5",
		"X:-4.1 H:0:-4.5 Z:16:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-6.4 H:11:-1.6 Z:20:-1.6 Y:5.5 RB:-7.5:-1.6 QB:0:-5",
		"X:-7.5 H:9.5:-1.6 Z:20:-1.6 Y:4.5 RB:-9:-1.6 QB:0:-5",
		"X:-17:-1.6 H:9.5 Z:16:-1.6 Y:5.3:-1.6 RB:-4 QB:0:-5",
		"X:-5.5 H:9.5 Z:16:-1.6 Y:5.3:-1.6 RB:-7:-1.6 QB:0:-5",
		"X:-17 H:9 Z:16:-1.6 Y:5:-1.6 RB:-5.5:-1.6 QB:0:-5",
		"X:-20 H:9.5 Z:15.5:-1.6 Y:5.3:-1.6 RB:-6:-1.6 QB:0:-5",
		"X:-5.5 H:9.5 Z:16:-1.6 Y:5.8:-1.6 RB:-7:-1.6 QB:0:-5",
		"X:-5.6 H:10:-1.6 Z:16:-1.6 Y:5.8 RB:-7:-1.6 QB:0:-5",
		"X:-5.5 H:10:-1.6 Z:16:-1.6 Y:5.8 RB:-7:-1.6 QB:0:-5",
		"X:-16 H:9.5:-1.6 Z:20:-1.6 Y:4.3 RB:-5.7:-1.6 QB:0:-5",
		"X:-16:-1.6 H:10:-1.6 Z:20:-1.6 Y:4.9 RB:-6.5 QB:0:-5",
		"X:-5 H:9:-1.6 Z:20:-1.6 Y:4.3 RB:-6.4:-1.6 QB:0:-5",
		"X:-17 H:9:-1.6 Z:18.5:-1.6 Y:4.3 RB:-5.1:-1.6 QB:0:-5",
		"X:-4.8 H:10:-1.6 Z:20:-1.6 Y:4.3 RB:-6.2:-1.6 QB:0:-5",
		"X:-5.7 H:10.5:-1.6 Z:20:-1.6 Y:7 RB:-17:-1.6 QB:0:-5",
		"X:-6 H:9.5:-1.6 Z:16:-1.6 Y:5 RB:-7.5:-1.6 QB:0:-5",
		"X:-7 H:8:-1.6 Z:17:-1.6 Y:4.3 RB:-17:-1.6 QB:0:-5",
		"X:6.5 H:-9.5 Z:-16:-1.6 Y:-5.7:-1.6 RB:8:-1.6 QB:0:-5",
	],
	"Fax": [
		"X:-4.4 H:5.4:-1.6 Z:-5.6:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-7 H:5.7:-1.6 Z:-8:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-6.4 H:5.7:-1.6 Z:-8:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:-4.8 H:5.8:-1.6 Z:-6.2:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-4.9 H:5.8:-1.6 Z:-6.3:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-7.5 H:5.7:-1.6 Z:-9:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:8.5 H:-5.7:-1.6 Z:10:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:8:-1.6 H:-5.7:-1.6 Z:9 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:-8 H:5.8:-1.6 Z:-9.5:-1.6 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:8 H:-5.8:-1.6 Z:9:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-10 H:5.7:-1.6 Z:-12.5:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-7 H:5.5:-1.6 Z:-8.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:5.8 H:-5.6:-1.6 Z:7.5:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Trey": [
		"X:-17 H:5.5:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:5.6:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-14.5 H:5.6:-1.6 Z:20 Y:4.3:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-14.5 H:5.7:-1.6 Z:14.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:5.4:-1.6 Z:7:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:5.4:-1.6 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-4.3 H:5.7:-1.6 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-4 H:0:-4.5 Z:16:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-16 H:5.7:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-4.3 H:5.7:-1.6 Z:20:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-8.5 H:5.7:-1.6 Z:12.5:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-17 H:5.8:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:5.8:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:5.5:-1.6 Z:20:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:8 H:-5.7:-1.6 Z:-12.5:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:17 H:-5.6:-1.6 Z:-17:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:17 H:-5.7:-1.6 Z:-20:-1.6 Y:-4.3 RB:0:-6 QB:0:-1.8",
	],
	"Wk": [
		"X:-16 H:-2.4:-3 Z:5.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:-2.4:-3.5 Z:5.8:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:4.3 H:2:-4 Z:-16 Y:-4.4:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-8.5 H:-3:-4 Z:16 Y:4.6:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-7 H:-3:-4 Z:-8:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-4.3 H:-3:-4 Z:16:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-8.5 H:-3:-4 Z:8 Y:4.6:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-7 H:-3:-4 Z:-16:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-17 H:-2.2:-4.5 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:2.6:-4.5 Z:-17 Y:-4.6:-1.6 RB:0:-7 QB:0:-1.8",
		"X:4.7 H:2.6:-4.5 Z:-8 Y:-4.5:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-2.6:-4 Z:-7:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17:-1.6 H:-1.8:-4 Z:-4.8 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:20 H:2.6:-4.5 Z:-5.8:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:20 H:2.4:-4.5 Z:-20 Y:-4.3:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-17 H:-2.2:-4 Z:5.7:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:17 H:2.2:-4 Z:9:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:17 H:2:-4.5 Z:-5.5:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:16 H:2:-4 Z:-20:-1.6 Y:-4.3 RB:0:-6 QB:0:-1.8",
	],
	"Str": [
		"X:-16 H:2.8:-4 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-8 H:2.2:-4 Z:-9.5:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:5.2 H:-2.4:-4 Z:6.5:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:10.5 H:-2.4:-3.5 Z:20:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:3:-4 Z:-5.1:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-4.3 H:2.8:-4 Z:12.5:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-17:-1.6 H:2.6:-4.5 Z:-6.2 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-7.5 H:2.8:-4 Z:12.5:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-17 H:2.8:-4 Z:-7.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:-2.4:-4.5 Z:-16:-1.6 Y:-4.3 RB:0:-7.5 QB:0:-1.8",
		"X:-7 H:2.4:-4.5 Z:-8.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:2.4:-4.5 Z:-6.2:-1.6 Y:4.3 RB:0:-7.5 QB:0:-1.8",
		"X:7 H:-3:-4.5 Z:8:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:-2.8:-4 Z:7:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Dbl": [
		"X:-9.5 H:-11:-1.6 Z:17:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:4.3 H:5.7:-1.6 Z:-16:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-9.5 H:-10.5:-1.6 Z:14.5:-1.6 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:-5.1 H:-6.5:-1.6 Z:16:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-7 H:-8:-1.6 Z:20:-1.6 Y:5.3 RB:-2.2:-5 QB:0:-5",
		"X:4.3 H:5.5:-1.6 Z:-16 Y:-4.4:-1.6 RB:0:-6.5 QB:0:-1.8",
		"X:-6.5 H:-8:-1.6 Z:10.5:-1.6 Y:4.9 RB:20:-1.6 QB:0:-5",
		"X:-6.5 H:-8:-1.6 Z:20:-1.6 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:-4.3 H:-5.6:-1.6 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:6.4 H:7.5:-1.6 Z:-17.5:-1.6 Y:-5.9 RB:-2.8:-5 QB:0:-5",
		"X:4.9 H:6.3:-1.6 Z:-10.5:-1.6 Y:-5.1 RB:-20:-1.6 QB:0:-5",
		"X:-4.3 H:-5.8:-1.6 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
	],
	"Trout": [
		"X:-12.5 H:14.5:-1.6 Z:9.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:14.5:-1.6 Z:9.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16 H:10:-1.6 Z:17:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:-15.5 H:16:-1.6 Z:10:-1.6 Y:4.3 RB:-2.4:-5 QB:0:-5",
		"X:-17 H:17:-1.6 Z:10.5:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-17 H:17.5:-1.6 Z:11.5:-1.6 Y:4.3 RB:-2.2:-5 QB:0:-5",
		"X:-12.5 H:17:-1.6 Z:11:-1.6 Y:4.3 RB:-1.8:-5 QB:0:-5",
		"X:-17:-1.6 H:17:-1.6 Z:8:-1.6 Y:4.3 RB:-7 QB:0:-5",
		"X:16 H:-17:-1.6 Z:-8:-1.6 Y:-4.3 RB:2:-5 QB:0:-5",
		"X:17 H:-17.5:-1.6 Z:-9.5:-1.6 Y:-4.3 RB:2.2:-5 QB:0:-5",
		"X:12.5 H:-16:-1.6 Z:-8.5:-1.6 Y:-4.3 RB:1.8:-5 QB:0:-5",
		"X:-16 H:17:-1.6 Z:8:-1.6 Y:4.3 RB:-2:-5 QB:0:-5",
		"X:17 H:-17:-1.6 Z:-8:-1.6 Y:-4.3 RB:2.8:-5 QB:0:-5",
		"X:16 H:-20:-1.6 Z:-10:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
	],
	"Deuce": [
		"X:-16.5:-1.6 H:-4.3 Z:16:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:20:-1.6 H:4.3 Z:-16:-1.6 Y:-4.3 RB:0:-6 QB:0:-1.8",
		"X:-16:-1.6 H:-4.3 Z:20:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:20:-1.6 H:4.3 Z:-16:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:9:-1.6 H:4.3 Z:-9:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:-17:-1.6 H:-4.3 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20:-1.6 H:-4.3 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16:-1.6 H:-4.3 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-20 H:0:-4.5 Z:15.5:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16:-1.6 H:-4.3 Z:17:-1.6 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:14.5:-1.6 H:4.3 Z:-20:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Duo": [
		"X:-9.5 H:-11:-1.6 Z:10:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-5.1 H:-6.5:-1.6 Z:8:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-4.8 H:-6.4:-1.6 Z:6.5 Y:4.4:-1.6 RB:2.6:-5 QB:0:-5",
		"X:-5.3 H:-6.5:-1.6 Z:7.5:-1.6 Y:4.3 RB:16:-1.6 QB:0:-5",
		"X:-6.5 H:-8:-1.6 Z:10:-1.6 Y:7 RB:2.6:-5 QB:0:-5",
		"X:-6.5 H:-8:-1.6 Z:8.5:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:6.5 H:8:-1.6 Z:-8.5:-1.6 Y:-4.3 RB:-2.4:-5 QB:0:-5",
	],
	"Firm": [
		"X:-17 H:5.6 Z:-9:-1.6 Y:4.3:-1.6 RB:0:-7 QB:0:-1.8",
		"X:-17 H:5.6:-1.6 Z:-9:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:20:-1.6 H:-5.5:-1.6 Z:10 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:-17 H:6:-1.6 Z:-4.9:-1.6 Y:4.3 RB:0:-6.5 QB:0:-1.8",
		"X:-16.5:-1.6 H:6.1:-1.6 Z:-6.4 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-17:-1.6 H:5.7:-1.6 Z:-5.7 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:17 H:-6:-1.6 Z:7:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:-5.6:-1.6 Z:5.7:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Box": [
		"X:7.5 H:5.5:-1.6 Z:10:-1.6 Y:-4.3 RB:-2.2:-5 QB:0:-5",
		"X:-9 H:-5.6:-1.6 Z:-11:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:8 H:5.7:-1.6 Z:11:-1.6 Y:-4.3 RB:0:-6.5 QB:0:-1.8",
		"X:8 H:5.6:-1.6 Z:11:-1.6 Y:-4.3 RB:-2.4:-5 QB:0:-5",
		"X:-7.5 H:-6.1:-1.6 Z:-9:-1.6 Y:4.3 RB:2.2:-5 QB:0:-5",
		"X:-7 H:-6:-1.6 Z:-8.5:-1.6 Y:4.3 RB:0.9:-6 QB:0:-5",
		"X:6.4 H:5.3:-1.6 Z:7.5:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Tix": [
		"X:20:-1.6 H:4.5 Z:9.5:-1.6 Y:-4.3 RB:-2.4:-5 QB:0:-5",
		"X:14.5 H:8.5:-1.6 Z:10:-1.6 Y:-4.3 RB:-2.4:-5 QB:0:-5",
		"X:16:-1.6 H:4.7 Z:6.2:-1.6 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:-20:-1.6 H:-4.3 Z:-10.5:-1.6 Y:4.3 RB:2.4:-5 QB:0:-5",
		"X:-16:-1.6 H:-6.5:-1.6 Z:-10 Y:4.3 RB:2.8:-5 QB:0:-5",
		"X:-16:-1.6 H:-5.5:-1.6 Z:-9 Y:4.3 RB:2.8:-5 QB:0:-5",
	],
	"Flip": [
		"X:-16:-1.6 H:8:-1.6 Z:-4.8 Y:4.3 RB:2.6:-5 QB:0:-5",
		"X:17 H:-17:-1.6 Z:5.9:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:20 H:-20:-1.6 Z:6.3:-1.6 Y:-4.3 RB:-2.4:-5 QB:0:-5",
		"X:20:-1.6 H:-17:-1.6 Z:5.4 Y:-4.3 RB:0:-7 QB:0:-1.8",
		"X:-17:-1.6 H:16.5:-1.6 Z:-9 Y:4.3 RB:0:-6.5 QB:0:-5",
		"X:-17:-1.6 H:16:-1.6 Z:-9.5 Y:4.3 RB:-2:-5 QB:0:-5",
	],
	"Tex": [
		"X:16:-1.6 H:10 Z:6.5:-1.6 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:16:-1.6 H:9:-1.6 Z:7.5 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:16:-1.6 H:9 Z:5.5:-1.6 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:16:-1.6 H:6.2:-1.6 Z:4.6 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:16:-1.6 H:9:-1.6 Z:4.7 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:20:-1.6 H:10:-1.6 Z:4.5 Y:-4.3 RB:-2.8:-5 QB:0:-5",
		"X:-20:-1.6 H:-9.5:-1.6 Z:-4.8 Y:4.3 RB:2.2:-5 QB:0:-5",
	],
	"Pro": [
		"X:-19.5 H:8 Z:10:-1.6 Y:1.8:-5 RB:-1.8:-5 QB:0:-5",
		"X:-17 H:6.3 Z:17:-1.6 Y:2.6:-5 RB:-2.2:-5 QB:0:-5",
		"X:17 H:-6.2 Z:-17:-1.6 Y:-2.6:-5 RB:2.2:-5 QB:0:-5",
		"X:-12.5 H:6.2 Z:17:-1.6 Y:2.6:-5 RB:-2.2:-5 QB:0:-5",
	],
	"Over": [
		"X:16:-1.6 H:-4.3 Z:10:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:18.5:-1.6 H:-4.3 Z:9:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:-16.5:-1.6 H:4.3 Z:-7.5 Y:0:-4.5 RB:0:-7 QB:0:-1.8",
	],
	"Toy": [
		"X:-5.5 H:5.6:-1.6 Z:8 Y:16:-1.6 RB:-7:-1.6 QB:0:-5",
		"X:-5.1 H:9.5:-1.6 Z:8.5 Y:17.5:-1.6 RB:-2.2:-5 QB:0:-5",
	],
	"I": [
		"X:-7.5 H:0:-5 Z:17:-1.6 Y:4.3 RB:0:-7 QB:0:-1.8",
		"X:17 H:0:-4.5 Z:-17:-1.6 Y:-4.3 RB:0:-7 QB:0:-1.8",
	],
	"Duke": [
		"X:17 H:5.9:-1.6 Z:-5.1:-1.6 Y:-4.2 RB:-2.6:-5 QB:0:-5",
		"X:17:-1.6 H:4.9 Z:-5.1:-1.6 Y:-4.2 RB:-2.6:-5 QB:0:-5",
		"X:17 H:4.9:-1.6 Z:-9:-1.6 Y:-5 RB:-2.2:-5 QB:0:-5",
	],
	"Troy": [
		"X:-16 H:4.8 Z:20:-1.6 Y:10:-1.6 RB:-2.4:-5 QB:0:-5",
	],
	"Fred": [
		"X:-7.5 H:15.5 Z:-8.5:-1.6 Y:4.4:-1.6 RB:-2.2:-5 QB:0:-5",
		"X:8.5 H:-17:-1.6 Z:12.5:-1.6 Y:-4.3 RB:-2.6:-5 QB:0:-5",
	],
	"Trump": [
		"X:-16 H:9 Z:10.5:-1.6 Y:4.6:-1.6 RB:-1.8:-5 QB:0:-5",
	],
}

const PLAYS := {
	"Trips": [
		["80 Go", 0, "drop 1", "", "X:go H:seam_read Z:go Y:flat RB:slide_left", "", 9],
		["62 Hitch Y Shake", 1, "drop 1", "", "X:hitch_8 H:seam_read Z:hitch_8 Y:choice RB:swing_left", "", 13],
		["62 Drive", 0, "drop 1", "", "X:hook_18 H:hook_18 Z:hook_18 Y:flat RB:swing_left", "", 15],
		["80 Cab", 0, "drop 1", "", "X:comeback_18 H:seam_read Z:comeback_18 Y:flat RB:slide_left", "", 16],
		["G 66 Y Stick", 2, "drop 1", "", "X:slant H:flat Z:go Y:hitch RB:slide_left", "", 27],
		["62 F Choice", 3, "drop 1", "", "X:out_10 H:choice Z:hook_14 Y:in_15 RB:slide_left", "", 29],
		["62 Devil", 4, "drop 1", "", "X:skinny_post H:out_8 Z:in_15 Y:in_15 RB:slide_left", "", 30],
		["62 Frisco X Dish", 5, "drop 1", "", "X:in_15 H:corner Z:out_10 Y:out_12 RB:slide_left", "", 33],
		["G 66 Jet", 6, "drop 1", "", "X:hook_14 H:seam_read Z:hook_14 Y:deep_cross RB:back_option", "", 35],
		["62 Taco", 7, "drop 1", "", "X:curl H:corner Z:in_5 Y:in_15 RB:swing_left", "", 61],
		["G 52 Pirate Combo", 8, "drop 1", "", "X:slant H:in_15 Z:in_15 Y:flat RB:flat_left", "", 75],
		["74 SC Lion Sink", 9, "drop 1", "", "X:in_15 H:corner Z:in_15 Y:in_15 RB:swing_right", "", 75],
		["Z Sh 62 F Wheel X Shave", 10, "drop 1", "Z short 9.8", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "", 78],
		["Z Sh 62 F Raider X Shave", 10, "drop 1", "Z short 9.8", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 78],
		["Z Pl 62 Z Raider X Shave", 11, "drop 1", "Z short 7.7", "X:drag H:drag Z:out_10 Y:in_15 RB:swing_left", "", 78],
		["62 F Raider X Shave", 12, "drop 1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 78],
		["Z Sh 62 Z Raider X Shave", 10, "drop 1", "Z short 10.0", "X:drag H:drag Z:out_10 Y:in_15 RB:swing_left", "12", 78],
		["Z Pl 62 F Bang X Shave", 11, "drop 1", "Z short 7.5", "X:drag H:skinny_post Z:drag Y:in_15 RB:swing_left", "", 78],
		["62 Z Hitch & Go X Shave", 13, "drop 1", "", "X:drag H:drag Z:hitch_go Y:in_15 RB:swing_left", "", 79],
		["G 66 Z Hitch & Go X Shave", 14, "drop 1", "", "X:drag H:drag Z:hitch_go Y:in_15 RB:swing_left", "", 79],
		["G 66 Z Go X Shave", 15, "drop 1", "", "X:drag H:drag Z:go Y:in_15 RB:swing_left", "", 79],
		["G Z Sh 66 Z Raider X Shave", 16, "drop 1", "Z short 10.0", "X:slant H:drag Z:out_10 Y:in_15 RB:swing_left", "", 79],
		["G 66 Z Hitch X Shave", 14, "drop 1", "", "X:drag H:drag Z:hitch_8 Y:in_15 RB:swing_left", "", 79],
		["G 66 Z Hunt X Shave", 14, "drop 1", "", "X:drag H:drag Z:hitch_8 Y:in_15 RB:swing_left", "", 79],
		["G Z Pl 66 Z Raider X Shave", 17, "drop 1", "Z short 7.7", "X:drag H:drag Z:out_10 Y:in_15 RB:swing_left", "", 79],
		["G Z Pl 66 Z Bench X Shave", 17, "drop 1", "Z short 7.9", "X:slant H:drag Z:out_15 Y:in_15 RB:swing_left", "", 79],
		["G Hex 52 Red Dbl Post H Scrape", 18, "drop 1", "", "X:in_15 H:skinny_post Z:skinny_post Y:in_5 RB:drag", "", 87],
		["G 66 Indigo Buc X Caddy", 2, "drop 1", "", "X:comeback_18 H:seam_read Z:in_15 Y:hitch_8 RB:slide_left", "", 88],
		["G Hex F Pl 52 Lk Tog Chin", 19, "drop 1", "H short 4.9", "X:in_15 H:out_10 Z:go Y:out_10 RB:choice", "", 91],
		["G Hex F Pl 52 Lk Tog Flounder", 19, "drop 1", "H short 5.9", "X:out_15 H:out_10 Z:go Y:out_10 RB:in_5", "00", 91],
		["G F Pl 66 F Skunk", 2, "drop 1", "H short 5.1", "X:middle H:deep_post Z:hook_14 Y:drag RB:swing_left", "", 104],
		["F Pl 62 F Skunk", 13, "drop 1", "H short 4.9", "X:middle H:deep_post Z:hook_14 Y:drag RB:swing_left", "", 106],
		["62 F Skunk", 13, "drop 1", "", "X:middle H:deep_post Z:hook_14 Y:drag RB:swing_left", "", 106],
		["G Nasty 80 SC Pin H Skunk", 20, "drop 1", "", "X:drag H:in_15 Z:fat_post Y:flat RB:hook_left", "", 107],
		["G Nasty Y Pl 77 Hot H Skunk Dig", 21, "drop -1", "Y short 2.0", "X:drag H:in_15 Z:in_15 Y:flat RB:flat_left", "", 107],
		["G F Pl 66 F Glance", 2, "drop 1", "H short 5.1", "X:middle H:deep_post Z:in_5 Y:drag RB:swing_left", "", 108],
		["62 F Glance", 13, "drop 1", "", "X:middle H:deep_post Z:in_5 Y:drag RB:swing_left", "", 109],
		["F Pl 62 F Glance", 13, "drop 1", "H short 4.9", "X:middle H:deep_post Z:in_5 Y:drag RB:swing_left", "", 109],
		["G Hex F Pl 52 F Glance", 22, "drop 1", "H short 3.4", "X:in_15 H:deep_post Z:in_5 Y:drag RB:out_12", "10", 109],
		["62 Y Fish", 11, "drop 1", "", "X:out_10 H:seam Z:zig_out Y:in_15 RB:flat_left", "", 111],
		["G 66 Y Fish", 23, "drop 1", "", "X:out_10 H:seam Z:zig_out Y:in_15 RB:flat_left", "10", 111],
		["G 66 F Fish", 24, "drop 1", "", "X:out_10 H:seam Z:zig_out Y:seam RB:flat_left", "10", 111],
		["G F Pl 66 F Fish", 25, "drop 1", "H short 5.1", "X:out_10 H:in_5 Z:zig_out Y:seam RB:flat_left", "10", 111],
		["G Y Pl 66 F Fish", 26, "drop 1", "Y short 2.2", "X:out_10 H:in_15 Z:zig_out Y:in_15 RB:flat_left", "10", 111],
		["G Hex 52 F Fish Control", 27, "drop 1", "", "X:in_15 H:in_15 Z:zig_out Y:seam RB:out_8", "10", 112],
		["G Hex 52 Y Fish Poach", 28, "drop 1", "", "X:slant H:seam Z:zig_out Y:in_15 RB:go", "10", 112],
		["G Y Pl 66 Y Steelhead", 23, "drop 1", "Y short 2.0", "X:out_10 H:seam Z:drag Y:in_15 RB:flat_left", "", 115],
		["G Hex 52 F Steelhead Control", 27, "drop 1", "", "X:in_15 H:in_15 Z:drag Y:seam RB:out_8", "10", 116],
		["G Hex F Pl 52 F Steelhead Control", 29, "drop 1", "H short 5.3", "X:in_15 H:in_15 Z:drag Y:seam RB:out_8", "10", 116],
		["G Hex 52 Y Steelhead Control", 30, "drop 1", "", "X:in_15 H:seam Z:drag Y:seam RB:out_8", "10", 116],
		["G Hex 52 F Steelhead Fox", 27, "drop 1", "", "X:out_15 H:in_15 Z:drag Y:seam RB:corner", "10", 116],
		["G Z Pl 66 Turn X Caddy", 31, "drop 1", "Z short 7.3", "X:comeback_18 H:comeback Z:hook_14 Y:flat RB:flat_left", "10", 118],
		["G 66 Whip Turn X Bench", 26, "drop 1", "", "X:out_15 H:out_15 Z:out_5 Y:hook_14 RB:flat_left", "01", 119],
		["G 66 Y Tier", 2, "drop 1", "", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 121],
		["F Pl 62 Y Tier", 13, "drop 1", "H short 4.9", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 122],
		["62 Y Tier", 13, "drop 1", "", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 122],
		["G F Pl 66 Y Tier", 14, "drop 1", "H short 4.9", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 122],
		["G 66 F Sailor", 32, "drop 1", "", "X:in_15 H:out_15 Z:go Y:out_8 RB:hook_right", "", 125],
		["62 F Sailor", 3, "drop 1", "", "X:in_15 H:out_15 Z:go Y:out_8 RB:hook_right", "", 126],
		["G 76 F Sailor", 32, "drop 1", "", "X:in_15 H:out_15 Z:go Y:out_8 RB:hook_right", "", 126],
		["G F Pl 66 F Sailor", 32, "drop 1", "H short 3.4", "X:in_15 H:out_8 Z:go Y:out_5 RB:hook_right", "", 126],
		["G 66 Y Sailor", 32, "drop 1", "", "X:in_15 H:out_8 Z:go Y:out_15 RB:hook_right", "", 127],
		["G 76 Y Sailor", 32, "drop 1", "", "X:in_15 H:out_8 Z:go Y:out_15 RB:hook_right", "", 127],
		["G Lizard (rat)", 33, "drop 1", "", "RB:swing_left", "", 141],
		["62 Curl", 0, "drop 1", "", "X:curl H:curl Z:curl Y:flat RB:swing_left", "", 159],
		["F Pl 62 F Choice (cherry)", 3, "drop 1", "H short 4.9", "X:out_10 H:choice Z:hook_14 Y:in_15 RB:flat_left", "", 159],
		["62 Devil (debbie)", 5, "drop 1", "", "X:skinny_post H:out_8 Z:in_15 Y:in_15 RB:flat_left", "", 159],
		["62 Hitch (heidi)", 1, "drop 1", "", "X:hitch_8 H:seam_read Z:hitch_8 Y:mid_spot RB:flat_left", "", 160],
		["G 66 Devil (debbie)", 34, "drop 1", "", "X:skinny_post H:out_8 Z:in_15 Y:in_15 RB:flat_left", "", 160],
		["G 66 Go", 35, "drop 1", "", "X:go H:seam_read Z:go Y:out_5 RB:flat_left", "", 160],
		["G 66 Drive", 36, "drop 1", "", "X:hook_18 H:hook_18 Z:hook_18 Y:flat RB:flat_left", "", 160],
		["G 66 Bench", 36, "drop 1", "", "X:out_15 H:seam_read Z:out_15 Y:flat RB:flat_left", "", 160],
		["G Lt Z Sh 77 Z Devil", 37, "drop -1", "Z short -13.2", "X:skinny_post H:in_15 Z:out_8 Y:in_15 RB:flat_right", "", 169],
		["G Lt Z Sh 77 Z Curl Sink", 38, "drop -1", "Z short -11.6", "X:in_15 H:seam Z:curl Y:flat RB:flat_right", "", 169],
		["G Lt Z Sh 77 Z Choice", 39, "drop -1", "Z short -12.2", "X:out_10 H:out_15 Z:choice Y:in_15 RB:flat_right", "", 169],
		["Z Pl 74 Z Raider F Level", 40, "drop 1", "Z short 7.7", "X:out_10 H:in_5 Z:out_10 Y:in_15 RB:angle", "12", 172],
		["G Lt 67 Y Fish", 41, "drop -1", "", "X:out_10 H:seam Z:zig_out Y:in_15 RB:flat_right", "10", 178],
		["G Lt 67 Poisin F Drag", 42, "drop -1", "", "X:go H:drag Z:in_15 Y:crosser RB:hook_left", "10", 178],
		["G Lt 67 Jesse (jet)", 43, "drop -1", "", "X:hook_14 H:seam_read Z:hook_14 Y:fat_post RB:back_option", "", 179],
		["G F Pl 66 Sally (sailor)", 32, "drop 1", "H short 3.4", "X:in_15 H:out_8 Z:go Y:out_5 RB:hook_right", "", 179],
		["F Pl 62 Tina (tier)", 3, "drop 1", "H short 4.9", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 179],
		["F Pl 62 Load F Angle", 44, "drop 1", "H short 3.7", "X:middle H:zig_in Z:fat_post Y:out_10 RB:flat_left", "", 179],
		["G F Pl 66 Tina (tier)", 2, "drop 1", "H short 4.9", "X:curl H:in_5 Z:in_5 Y:in_15 RB:swing_left", "", 179],
		["G 52 Pop Scr Lt H", 45, "drop -1", "", "H:go Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 187],
		["62 Dog", 0, "drop 1", "", "X:skinny_post H:corner Z:in_15 Y:in_15 RB:flat_left", "", 192],
		["62 F Choice (cherry)", 3, "drop 1", "", "X:out_10 H:choice Z:hook_14 Y:in_15 RB:flat_left", "", 192],
		["62 Hitch Y Shake (heidi)", 1, "drop 1", "", "X:hitch_8 H:seam_read Z:hitch_8 Y:choice RB:swing_left", "", 192],
		["G 66 Dog", 15, "drop 1", "", "X:skinny_post H:corner Z:in_15 Y:in_15 RB:flat_left", "", 192],
		["G 76 Dog", 36, "drop 1", "", "X:skinny_post H:corner Z:in_15 Y:in_15 RB:flat_left", "", 198],
		["G Z Sh 76 Lk Z Curl Sink", 46, "drop 1", "Z short 11.5", "X:in_15 H:seam Z:curl Y:flat RB:flat_left", "", 198],
		["G Z Sh 76 Z Choice", 47, "drop 1", "Z short 12.9", "X:out_10 H:out_15 Z:choice Y:in_15 RB:flat_left", "", 198],
		["Z Sh 74 F Raider Z Level", 40, "drop 1", "Z short 11.7", "X:out_10 H:out_10 Z:in_5 Y:in_15 RB:angle", "", 201],
		["G 66 Outlaw", 36, "drop 1", "", "X:go H:in_5 Z:drag Y:corner RB:flat_left", "", 204],
		["G 76 Curl Sink", 36, "drop 1", "", "X:in_15 H:curl Z:curl Y:flat RB:flat_left", "", 216],
		["G 76 Frisco", 36, "drop 1", "", "X:middle H:seam Z:out_10 Y:out_12 RB:hook_right", "", 216],
		["G Lt 77 Dixie", 48, "drop -1", "", "X:in_15 H:out_10 Z:fat_post Y:drag RB:hook_left", "", 216],
		["G Lt 77 Jet", 49, "drop -1", "", "X:hook_14 H:seam_read Z:hook_14 Y:fat_post RB:back_option", "", 216],
		["G Lt 77 Taco", 38, "drop -1", "", "X:curl H:seam Z:in_5 Y:in_15 RB:swing_right", "", 218],
	],
	"Dice": [
		["Blunt PS 5 X Pylon Z Cross", 1, "drop -1 RB", "", "X:deep_cross H:angle_flag Z:deep_cross RB:slide_left", "", 17],
		["QK 62 Slant Combo (storm)", 0, "quick 1", "", "X:slant H:flat Z:slant Y:slant RB:hook_left", "", 49],
		["74 Sluggo Seam", 2, "drop 1", "", "X:hook_14 H:seam_read Z:sluggo Y:flat RB:hook_right", "", 50],
		["74 Charlie Snatch", 3, "drop 1", "", "X:in_5 H:seam_read Z:curl Y:flat RB:hook_right", "", 51],
		["G 74 Bowout Chin", 4, "drop 1", "", "X:in_15 H:choice Z:go Y:out_10 RB:slide_right", "", 52],
		["74 Hunt Seam", 5, "drop 1", "", "X:hook_14 H:seam_read Z:hitch_8 RB:hook_left", "", 53],
		["74 F Dbl Seam", 5, "drop 1", "", "X:hook_14 H:seam_read Z:hook_14 Y:seam RB:back_option", "", 54],
		["G 74 Z Drag Pin", 6, "drop 1", "", "X:fat_post H:in_15 Z:drag Y:out_10 RB:angle", "", 57],
		["80 Switch Screen Lt H", 7, "drop -1", "", "Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 71],
		["Lt 74 SC Niner Combo", 8, "drop 1", "", "X:in_15 H:in_15 Z:deep_post Y:out_5 RB:swing_right", "", 75],
		["F Mo 62 F Raider X Shave", 9, "drop 1", "H across 10.7", "X:drag H:out_10 Z:in_5 Y:in_15 RB:swing_left", "", 81],
		["G 74 Z Scrape X Hunt", 10, "drop 1", "", "X:hitch_8 H:drag Z:drag Y:in_15 RB:swing_right", "10", 83],
		["G X Sh 76 Z Hitch X Scrape", 11, "drop 1", "X short -8.4", "X:in_5 H:in_15 Z:hitch_8 Y:drag RB:swing_left", "", 83],
		["G 76 Z Bench Y Scrape", 12, "drop 1", "", "X:drag H:in_15 Z:out_15 Y:drag RB:swing_left", "", 83],
		["G 74 Z Scrape X Hitch", 10, "drop 1", "", "X:hitch_8 H:drag Z:drag Y:in_15 RB:swing_right", "", 83],
		["G 76 Z Hitch X Scrape", 11, "drop 1", "", "X:drag H:in_15 Z:hitch_8 Y:drag RB:swing_left", "", 83],
		["G 76 Z Hunt X Scrape", 11, "drop 1", "", "X:drag H:in_15 Z:hitch_8 Y:drag RB:swing_left", "", 83],
		["G H Mo 52 Lk Charlie X Scrape", 13, "drop 1", "RB short 8.6", "X:drag H:in_15 Z:curl Y:in_5 RB:corner", "", 86],
		["53 Dbl Smash H Go", 14, "drop -1", "", "X:hitch_8 H:corner Z:hitch_8 Y:corner RB:back_post", "", 92],
		["X Mo 62 X Skunk", 15, "drop 1", "X across 9.2", "X:deep_post H:middle Z:hook_14 Y:in_5 RB:swing_left", "", 105],
		["G O.s. 52 Y Tier", 16, "drop 1", "", "X:curl H:in_5 Z:in_5 Y:in_15 RB:flat", "10", 123],
		["G FK 34 Pike Exit Lt X - Z Hot", 17, "drop 1 RB", "", "X:margie Z:slant LT:=screen< LG:=screen<", "", 139],
		["TP 5 X Pimp", 0, "drop -1 RB", "", "X:mills H:angle_flag Z:in_15 RB:slide_left", "", 145],
		["G 74 Hunt Seam", 18, "drop 1", "", "X:hook_14 H:seam_read Z:hitch_8 Y:hitch_8 RB:angle", "", 169],
		["G 77 Chin Bowout", 19, "drop -1", "", "X:in_15 H:choice Z:go Y:out_10 RB:flat_right", "", 170],
		["G 77 Seam Hunt", 18, "drop -1", "", "X:hook_14 H:seam_read Z:hitch_8 Y:hitch_8 RB:angle", "", 170],
		["G 77 Pin Z Drag", 20, "drop -1", "", "X:fat_post H:in_15 Z:drag Y:out_10 RB:angle", "", 170],
		["G 76 Z Under Charley", 21, "drop 1", "", "X:curl H:flat Z:in_5 Y:in_15 RB:hook_right", "", 170],
		["G 76 Pin X Drag", 22, "drop 1", "", "X:drag H:out_10 Z:fat_post Y:in_15 RB:angle", "", 171],
		["74 Lk Sluggo Seam", 23, "drop 1", "", "X:hook_14 H:seam_read Z:sluggo Y:flat RB:hook_right", "", 171],
		["62 Slant Combo", 24, "drop 1", "", "X:slant H:flat Z:slant Y:deep_post RB:hook_left", "", 171],
		["74 Y Dbl Seam", 25, "drop 1", "", "X:hook_14 H:seam Z:hook_14 Y:seam_read RB:back_option", "", 171],
		["TP 5 X Pylon Z Cross", 26, "drop -1 RB", "", "X:deep_cross H:angle_flag Z:deep_cross RB:flat_left", "", 193],
		["G 76 Chin Bowout", 27, "drop 1", "", "X:go H:out_10 Z:in_15 Y:choice RB:flat_left", "12", 200],
		["G O.s. 52 Snatch", 28, "drop 1", "", "X:in_5 H:seam Z:in_5 Y:seam RB:in_5", "", 203],
		["74 Z Level Top", 3, "drop 1", "", "X:fat_post H:out_10 Z:drag Y:in_15 RB:angle", "", 204],
		["G F34 Pike Exit Scr Lt X", 29, "drop 1 RB", "", "X:margie LT:=screen< LG:=screen<", "", 210],
		["G Nr Z Fl Liz Jailbreak Lt X", 30, "quick -1", "Z across -7.4", "X:margie LT:=screen< LG:=screen<", "", 210],
		["G Nr F Mo 80 SC Scr Lt H", 31, "drop -1", "H across 9.9", "H:go Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 211],
		["G 74 Charley X Under", 20, "drop 1", "", "X:in_5 H:in_15 Z:curl Y:flat RB:hook_left", "10", 214],
		["G F Mo 52 H Skunk F Seam", 19, "drop 1", "H across 10.4", "X:middle H:seam Z:hook_14 Y:drag RB:flat_right", "", 217],
		["G 53 Load Z Under", 21, "drop -1", "", "X:fat_post H:out_10 Z:in_5 Y:in_15 RB:swing_left", "", 217],
	],
	"Bunch": [
		["62 Bench", 0, "drop 1", "", "X:out_15 H:flat Z:out_15 Y:seam_read RB:swing_left", "", 11],
		["Waggle 5 X Ray Z Post", 1, "boot 1 RB", "", "X:deep_cross Z:fat_post Y:deep_cross RB:slide_left", "", 18],
		["62 Split Em Sink", 2, "drop 1", "", "X:in_15 H:mid_spot Z:out_5 Y:mid_spot RB:slide_left", "", 28],
		["Kick 2 Pinch", 3, "drop 1 RB", "", "X:out_15 Z:fat_post Y:in_15 RB:hook_left", "", 58],
		["62 F Wheel X Shave", 4, "drop 1", "", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "11", 80],
		["G 66 F Wheel X Shave", 5, "drop 1", "", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "11", 81],
		["G F 66 Y Wheel X Shave", 6, "drop 1", "", "X:drag H:in_15 Z:drag Y:wheel RB:swing_left", "11", 81],
		["G F Hex 52 Lk Charlie H Scrape", 7, "drop 1", "", "X:in_15 H:drag Z:curl Y:out_5 RB:in_15", "11", 86],
		["G Hex 52 Lk Charlie H Scrape", 8, "drop 1", "", "X:in_15 H:out_5 Z:curl Y:drag RB:in_15", "", 86],
		["G F 52 Smurf H Scrape", 7, "drop 1", "", "X:in_15 H:corner Z:out_10 Y:drag RB:in_15", "11", 86],
		["G F Nasty 80 SC Din H Skunk", 9, "drop 1", "", "X:in_5 H:deep_cross Z:in_15 Y:flat RB:hook_left", "11", 107],
		["G F Hex 52 F Fish Pipe", 10, "drop 1", "", "X:skinny_post H:in_15 Z:zig_out Y:seam RB:out_8", "11", 113],
		["G 66 Turn X Bench", 11, "drop 1", "", "X:out_15 H:flat Z:comeback Y:hook_14 RB:flat_left", "10", 120],
		["G F 66 Load", 12, "drop 1", "", "X:middle H:out_10 Z:skinny_post Y:flat RB:hook_right", "11", 124],
		["F Kick 2 Pin X Red Post", 13, "drop 1 RB", "", "X:skinny_post H:in_15 Z:fat_post Y:seam RB:hook_left", "11", 134],
		["G Hex 52 Charley H Scrape", 14, "drop 1", "", "X:in_15 H:flat Z:curl Y:drag RB:drag", "", 135],
		["62 Chase", 15, "drop 1", "", "X:slant H:out_5 Z:fade Y:flat RB:swing_left", "", 136],
		["F Kick 2 F Boomer X In", 16, "drop 1 RB", "", "X:in_15 H:angle_flag Z:go Y:out_5 RB:hook_left", "11", 144],
		["F Lt Bl PS 4 X Ray Z Post", 17, "drop 1 RB", "", "X:deep_cross H:deep_cross Z:fat_post Y:seam RB:flat_right", "11", 158],
		["G F 66 Y Choice (cherry)", 18, "drop 1", "", "X:out_10 H:in_15 Z:out_15 Y:choice RB:flat_left", "11", 160],
		["G F 66 Curl (sink) (connie)", 19, "drop 1", "", "X:in_15 H:curl Z:curl Y:flat RB:flat_left", "11", 160],
		["G F 66 Split Em Sink", 19, "drop 1", "", "X:in_15 H:mid_spot Z:out_5 Y:mid_spot RB:flat_left", "11", 160],
		["Lt Kick 3 Dixie", 20, "drop -1 RB", "", "X:in_15 H:mills Z:go Y:drag RB:hook_left", "", 176],
		["G F 66 Curl Sink (connie)", 19, "drop 1", "", "X:in_15 H:curl Z:curl Y:flat RB:flat_left", "11", 192],
		["G F 66 Split Em X Hitch (shelly)", 21, "drop 1", "", "X:hitch_8 H:mid_spot Z:out_5 Y:mid_spot RB:flat_left", "11", 192],
		["F Lt TP 4 X Ray Z Post", 17, "drop 1 RB", "", "X:deep_cross H:deep_cross Z:fat_post Y:seam RB:flat_right", "11", 193],
		["G F 66 Pin X Red Post", 22, "drop 1", "", "X:skinny_post H:in_15 Z:fat_post Y:out_8 RB:swing_left", "11", 203],
		["G Hex 52 Z Level Fox", 23, "drop 1", "", "X:out_15 H:in_5 Z:drag Y:in_15 RB:out_12", "", 203],
		["G Open 76 Couch", 24, "drop 1", "", "X:in_15 H:out_15 Z:go Y:drag RB:flat_right", "11", 216],
		["G Open Lt Hex 53 Couch", 25, "drop -1", "", "X:in_15 H:out_15 Z:go Y:in_15 RB:in_5", "11", 216],
		["G F 76 Salmon", 22, "drop 1", "", "X:out_10 H:in_15 Z:drag Y:drag RB:swing_left", "11", 217],
	],
	"Trouble": [
		["G 66 Dixie", 1, "drop 1", "", "X:in_15 H:out_10 Z:fat_post Y:drag RB:hook_right", "", 31],
		["G 80 SC Scr Lt H - F Hot", 1, "drop -1", "", "H:slant Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 70],
		["F Pl 62 F Raider X Shave", 2, "drop 1", "Z short 8.0", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 76],
		["62 F Pump X Shave", 0, "drop 1", "", "X:drag H:corner Z:drag Y:in_15 RB:swing_left", "", 80],
		["G F Pl 66 F Raider X Shave", 3, "drop 1", "H short 7.1", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 80],
		["62 F Semi X Shave", 0, "drop 1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 80],
		["F Pl 62 F Raider Pump X Shave", 0, "drop 1", "H short 7.1", "X:drag H:corner Z:drag Y:in_15 RB:swing_left", "", 80],
		["G Hex 52 Smurf H Scrape", 4, "drop 1", "", "X:in_15 H:out_10 Z:corner Y:drag RB:in_15", "", 86],
		["G Hex 52 Dbl Post H Scrape", 4, "drop 1", "", "X:in_15 H:skinny_post Z:skinny_post Y:drag RB:in_15", "", 86],
		["G Hex 52 Okie H Scrape", 4, "drop 1", "", "X:in_15 H:out_5 Z:corner Y:drag RB:in_15", "", 86],
		["G Hex 52 Red Dbl Post H Scrape", 4, "drop 1", "", "X:in_15 H:skinny_post Z:skinny_post Y:drag RB:in_15", "", 86],
		["G Hex 52 Pub H Scrape", 4, "drop 1", "", "X:in_15 H:skinny_post Z:drag Y:out_5 RB:in_15", "", 87],
		["G Hex 52 Stove H Scrape", 5, "drop 1", "", "X:drag H:out_8 Z:in_15 Y:in_5 RB:in_15", "01", 87],
		["G Hex 80 SC F Scrape H Skunk", 6, "drop 1", "", "X:in_5 H:drag Z:in_15 Y:out_5 RB:deep_post", "", 87],
		["G Hex 52 Z Tog H Scrape", 7, "drop 1", "", "X:in_15 H:corner Z:out_10 Y:drag RB:in_5", "", 91],
		["G Nasty 80 SC Pin H Skunk", 8, "drop 1", "", "X:drag H:fat_post Z:in_15 RB:hook_left", "", 107],
		["G 66 Z Turn X Cain", 9, "drop 1", "", "X:in_15 H:hook_14 Z:out_15 Y:flat RB:flat_left", "", 119],
		["G 66 Z Turn X Caddy", 9, "drop 1", "", "X:comeback_18 H:hook_14 Z:out_15 Y:flat RB:flat_left", "", 119],
		["G Y Pl 88 Turn Caddy", 9, "drop 1", "Y short 2.2", "X:comeback_18 H:comeback Z:hook_14 Y:flat RB:flat_left", "", 119],
		["G 66 Stoke H Win", 10, "drop 1", "", "X:hook_18 H:out_8 Z:in_15 Y:crosser RB:back_option", "", 134],
		["G Hex 52 Stoke X Win", 11, "drop 1", "", "X:choice H:out_8 Z:in_15 Y:crosser RB:hook_18", "", 134],
		["G Y Pl 77 Hot X Pick Pin", 12, "drop -1", "Y short 2.2", "X:snag H:fat_post Z:in_15 Y:out_8 RB:wheel", "", 136],
		["Y Pl Bl PS 5 Scr Lt H - F Now", 13, "drop -1 RB", "Y short 2.1", "H:slant Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 187],
		["G Lt Hex 53 Smurf H Scrape", 14, "drop -1", "", "X:in_15 H:out_10 Z:corner Y:drag RB:drag", "", 203],
		["G Lt Y Pl 76 Hot X Pic Pin", 15, "drop 1", "Y short -2.2", "X:snag H:fat_post Z:in_15 Y:out_8 RB:wheel", "", 204],
		["Y Pl Speed Scr Rt F", 16, "quick 1", "Y short 2.2", "H:margie RG:=screen> RT:=screen>", "", 211],
		["G Lt Y Pl 81 SC Dbl Out X Smash", 17, "drop -1", "", "X:hitch_8 H:out_10 Z:curl RB:corner", "", 214],
		["G 76 Devil", 1, "drop 1", "", "X:skinny_post H:out_8 Z:fat_post Y:hitch_8 RB:flat_left", "", 216],
		["G Lt 77 F Choice", 18, "drop -1", "", "X:out_10 H:choice Z:out_15 Y:in_15 RB:flat_right", "", 216],
	],
	"Empty": [
		["G F Pl 52 F Skunk X Scrape", 1, "drop 1", "H short 3.4", "X:drag H:deep_post Z:hook_14 Y:in_5 RB:in_15", "10", 87],
		["G Hex 52 Lk Charlie H Scrape", 2, "drop 1", "", "X:drag H:out_5 Z:curl Y:in_5 RB:drag", "", 87],
		["G 52 Indigo Buc Stove", 3, "drop 1", "", "X:in_15 H:seam Z:in_15 Y:corner RB:out_8", "01", 89],
		["G 52 Tog X Hitch", 4, "drop 1", "", "X:hitch_8 H:out_10 Z:go Y:out_12 RB:seam_read", "", 90],
		["Hop G Ho 52 Lk Debo H Drag", 5, "drop 1", "", "X:out_10 Z:skinny_post Y:drag RB:angle", "12", 94],
		["G F Pl 52 F Skunk", 0, "drop 1", "H short 4.9", "X:middle H:deep_post Z:hook_14 Y:drag RB:out_5", "", 107],
		["G Hex F Pl 52 F Skunk", 6, "drop 1", "", "X:middle H:deep_post Z:hook_14 Y:drag RB:corner", "00", 107],
		["G 52 F Glance H Switch", 0, "drop 1", "", "X:middle H:deep_post Z:in_5 Y:drag RB:corner", "", 109],
		["G Hex 52 F Glance Stove", 7, "drop 1", "", "X:in_15 H:deep_post Z:in_5 Y:drag RB:out_8", "10", 109],
		["G 52 Y Fish Snatch", 8, "drop 1", "", "X:in_5 H:seam Z:zig_out Y:in_15 RB:go", "10", 112],
		["G Hex Y Pl 52 Y Fish Tog", 9, "drop 1", "Y short 7.5", "X:seam H:seam Z:zig_out Y:in_15 RB:out_10", "10", 112],
		["G 52 Y Fish Sluggo", 10, "drop 1", "", "X:sluggo H:seam Z:zig_out Y:in_15 RB:flat_left", "10", 112],
		["G Y Pl 52 Y Fish Tog", 11, "drop 1", "", "X:go H:seam Z:zig_out Y:in_15 RB:out_10", "10", 112],
		["G Hex 52 Y Fish Control", 12, "drop 1", "", "X:in_15 H:seam Z:zig_out Y:seam RB:out_8", "10", 112],
		["G Hex 52 F Steelhead Control", 13, "drop 1", "", "X:in_15 H:in_15 Z:drag Y:seam RB:out_8", "10", 116],
		["G Hex Z Pl 52 F Steelhead Control", 14, "drop 1", "Z short 12.3", "X:in_15 H:in_15 Z:drag Y:seam RB:out_8", "10", 116],
		["G Hex 52 Y Steelhead Control", 12, "drop 1", "", "X:in_15 H:seam Z:drag Y:seam RB:out_8", "10", 116],
		["G 52 Y Tier", 15, "drop 1", "", "X:curl H:in_5 Z:in_5 Y:in_15 RB:flat", "", 122],
		["G X Sh 52 Tier Y Corner Chop", 16, "drop 1", "X short -9.2", "X:slant H:in_5 Z:in_5 Y:corner RB:go", "10", 123],
		["G Hex 52 Y Sailor", 17, "drop 1", "", "X:in_15 H:out_8 Z:go Y:out_15 RB:in_5", "", 127],
		["G 52 F Sailor", 18, "drop 1", "", "X:in_15 H:out_15 Z:go Y:out_8 RB:hook_right", "", 127],
		["G Hex 52 Tier Chop", 19, "drop 1", "", "X:seam H:in_5 Z:in_5 Y:in_15 RB:slant", "", 136],
		["G Ho 52 Snatch", 20, "drop 1", "", "X:seam H:in_5 Z:in_5 Y:seam RB:in_5", "10", 136],
		["G Hex 52 Tier Y Corner Chop", 19, "drop 1", "", "X:seam H:in_5 Z:in_5 Y:corner RB:slant", "", 136],
		["G Ho 52 Score", 20, "drop 1", "", "X:seam H:in_5 Z:go Y:seam RB:in_5", "10", 136],
		["G Hex 52 Taco Chop", 21, "drop 1", "", "X:go H:seam Z:in_5 Y:in_15 RB:slant", "10", 205],
		["G Ho Exit Scr Rt/lt", 22, "quick -1", "", "X:margie LT:=screen< LG:=screen<", "12", 211],
		["G Lt Hex 53 Y Fish Chin", 23, "drop -1", "", "X:in_15 H:seam Z:zig_out Y:seam RB:out_5", "10", 217],
	],
	"Fax": [
		["Z Mo 62 Pic Flat X Shave", 0, "drop 1", "Z across 9.5", "X:drag H:flat Z:drag Y:in_15 RB:swing_left", "", 77],
		["Z Mo 62 F Wheel X Shave", 1, "drop 1", "Z across 8.3", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "", 77],
		["74 F Scrape X Bench", 0, "drop 1", "", "X:out_15 H:in_5 Z:drag Y:in_15 RB:angle", "", 85],
		["74 F Scrape X Semi", 0, "drop 1", "", "X:out_10 H:in_5 Z:drag Y:in_15 RB:angle", "", 85],
		["74 F Scrape Z Bang", 2, "drop 1", "", "X:drag H:in_5 Z:skinny_post Y:in_15 RB:angle", "", 85],
		["74 F Scrape Z Semi", 0, "drop 1", "", "X:drag H:in_5 Z:out_10 Y:in_15 RB:angle", "", 85],
		["74 F Scrape X Bang", 0, "drop 1", "", "X:skinny_post H:in_5 Z:drag Y:in_15 RB:angle", "", 85],
		["74 F Scrape Z Poco", 0, "drop 1", "", "X:drag H:in_5 Z:out_10 Y:in_15 RB:angle", "", 85],
		["G 76 F Pub Z Scrape", 3, "drop 1", "", "X:in_15 H:skinny_post Z:in_5 Y:in_5 RB:swing_left", "11", 85],
		["F Pl 62 F Skunk Pin", 4, "drop 1", "H short 3.4", "X:in_15 H:deep_post Z:fat_post Y:drag RB:swing_left", "", 105],
		["G F Pl 76 F Skunk Pin", 5, "drop 1", "H short 3.4", "X:in_15 H:deep_post Z:fat_post Y:drag RB:swing_left", "", 105],
		["F Pl 62 F Skunk Din", 4, "drop 1", "H short 3.4", "X:deep_cross H:deep_post Z:in_15 Y:drag RB:swing_left", "", 105],
		["G F Pl 76 F Skunk Din", 5, "drop 1", "H short 3.4", "X:deep_cross H:deep_post Z:in_15 Y:drag RB:swing_left", "", 105],
		["80 Poco X Turn", 6, "drop 1", "", "X:out_15 H:out_10 Z:hook_18 Y:flat RB:swing_left", "", 118],
		["Lt F Fl 62 X Turn Poco", 7, "drop 1", "H short 4.0", "X:out_15 H:out_5 Z:hook_18 Y:out_10 RB:swing_left", "", 118],
		["F Fl K5 Star Poco", 2, "drop -1 RB", "H short -3.4", "X:corner H:flat Z:out_5 Y:out_10", "", 129],
		["Z Mo 62 X Dragon", 0, "drop 1", "Z across 8.9", "X:in_5 H:wheel Z:skinny_post Y:in_15 RB:angle", "", 135],
		["Lt F Fl Sprint Rt Smurf", 8, "sprint 1", "H short 4.0", "X:corner Z:out_10 Y:crosser", "", 137],
		["G H Mo 52 H Pub X Pin", 9, "drop 1", "RB short 8.7", "X:fat_post H:out_5 Z:in_15 Y:drag RB:out_15", "11", 173],
		["Lt Z Mo Kick 3 Poisin", 10, "drop -1 RB", "Z across -9.5", "X:go H:crosser Z:in_15 RB:hook_right", "", 176],
		["74 F Level Dbl Post", 2, "drop 1", "", "X:skinny_post H:drag Z:skinny_post Y:in_15 RB:angle", "", 200],
		["74 F Level Okie", 2, "drop 1", "", "X:corner H:drag Z:out_5 Y:in_15 RB:angle", "", 200],
		["F Pl F34 Pike Exit Scr Lt Z", 11, "drop 1 RB", "H short 3.5", "Z:margie LT:=screen< LG:=screen<", "11", 210],
		["Z Cut TP 4 Roll Lt", 4, "boot -1 RB", "Z short -3.9", "X:out_15 H:fat_post Z:seam Y:crosser RB:flat_right", "", 214],
		["Z Mo Kick 2 Toxin", 12, "drop 1 RB", "Z across 8.2", "X:deep_post Z:in_15 Y:slant RB:flat_right", "", 217],
	],
	"Trey": [
		["Z Pl 62 Semi F Angle", 1, "drop 1", "Z short 10.6", "X:out_10 H:zig_in Z:out_10 Y:seam_read RB:slide_left", "", 10],
		["Z Pl 62 Curl", 1, "drop 1", "Z short 10.1", "X:curl H:flat Z:curl Y:curl RB:swing_left", "", 12],
		["Z Pl 62 Blinky", 1, "drop 1", "Z short 9.9", "X:in_15 H:wheel Z:skinny_post Y:choice RB:swing_left", "", 14],
		["F Fl TP 5 Seam", 2, "drop -1 RB", "H short -2.2", "X:hook_14 H:seam_read Z:hook_14", "", 34],
		["F Fl TP 5 Roll Rt", 3, "boot 1 RB", "Y short -3.8", "X:fat_post Z:hook_14 Y:slant RB:slide_left", "", 36],
		["Z Pl PTP 5 Z Squirrel X Dp Hook", 4, "drop -1 RB", "Z short 9.2", "X:hook_18 Z:out_20 RB:slide_left", "", 37],
		["Cl 62 F Wheel X Shave", 5, "drop 1", "", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "13", 77],
		["Z Pl 62 F Wheel X Shave", 6, "drop 1", "Z short 9.7", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "", 77],
		["Tite Z Fl 74 F Scrape Z Semi", 7, "drop 1", "Z across -8.2", "X:drag H:drag Z:out_10 Y:in_15 RB:swing_right", "13", 87],
		["Hop G Ho Z Pl 52 Lk Debo Snatch", 8, "drop 1", "Z short 5.5", "X:seam_read Z:skinny_post Y:skinny_post", "", 94],
		["Z Pl 66 Debo Sink", 6, "drop 1", "Z short 9.5", "X:in_15 H:wheel Z:skinny_post Y:skinny_post RB:flat_left", "", 94],
		["F Pl 62 F Skunk", 9, "drop 1", "H short 9.1", "X:middle H:deep_post Z:hook_14 Y:drag RB:swing_left", "", 106],
		["62 Y Sailor", 0, "drop 1", "", "X:in_15 H:out_8 Z:go Y:out_15 RB:hook_right", "", 126],
		["Tite 62 Y Sailor Poco", 10, "drop 1", "", "X:out_10 H:out_8 Z:go Y:out_15 RB:hook_right", "13", 126],
		["Sq H Fl 52 Yoke X Shallow", 11, "drop 1", "RB short -15.8", "X:drag H:seam Z:fade Y:crosser RB:hook_18", "", 134],
		["F Fl Blunt PS 4 Cab", 12, "drop 1 RB", "H short -4.1", "X:go Z:go Y:fat_post RB:flat_right", "", 158],
		["Fit F Fl Bl PS 4 Z Pylon X Cross", 12, "drop 1 RB", "H short -3.9", "X:deep_cross Z:deep_cross Y:angle_flag RB:flat_right", "", 158],
		["F Fly FK 26 Naked Lt", 13, "boot -1 RB", "H short -4.5", "X:hook_14 H:flat Z:fat_post Y:crosser RB:flat_right", "", 176],
		["F Fl TP 4 Scr Lt F", 1, "drop 1 RB", "H short -4.4", "H:margie LT:=screen< LG:=screen<", "", 187],
		["F Fly TP 5 Seam", 14, "drop -1 RB", "H short -2.0", "X:hook_14 H:out_8 Z:hook_14 RB:flat_left", "", 193],
		["Lt Sq H Fl 53 Yoke X Shallow", 15, "drop -1", "RB short 15.3", "X:drag H:seam Z:fade Y:crosser RB:hook_18", "", 205],
		["Lt F Fl TP 4 Scr Lt Y", 16, "drop 1 RB", "H short 4.5", "Y:margie LT:=screen< LG:=screen<", "", 210],
	],
	"Wk": [
		["Cl F Mo 62 F Wheel X Shave", 1, "drop 1", "H short 3.4", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "13", 77],
		["F Mo 62 F Skunk", 0, "drop 1", "H short 9.2", "X:middle H:deep_post Z:hook_14 Y:drag RB:swing_left", "", 105],
		["Cl F Mo 62 Turn X Red Post", 2, "drop 1", "H short 2.1", "X:skinny_post H:flat Z:comeback Y:hook_14 RB:swing_left", "13", 118],
		["Cl F Mo 62 Turn Sink", 2, "drop 1", "H short 2.1", "X:skinny_post H:flat Z:comeback Y:hook_14 RB:flat_left", "13", 118],
		["Tite Lt Y Fl 62 Turn Z Red Post", 3, "drop 1", "Y short 5.9", "X:hook_14 H:flat_right Z:skinny_post Y:comeback RB:swing_left", "13", 118],
		["Nasty Y Fl K5 Star Sink", 4, "drop -1 RB", "Y short -4.6", "X:hitch H:slide_left Z:in_15 Y:corner RB:swing_left", "", 129],
		["Stk K5 Star Poco", 5, "drop -1 RB", "", "X:corner H:slide_left Z:out_5 Y:out_10 RB:swing_left", "", 129],
		["Tite Z Fl K5 Star Poco", 6, "drop -1 RB", "Z across -8.5", "X:corner H:slide_left Z:out_5 Y:out_10 RB:swing_left", "13", 129],
		["Sq Y Fl K5 Star Sink", 7, "drop -1 RB", "Y short -4.6", "X:hitch H:slide_left Z:in_15 Y:corner RB:swing_left", "", 129],
		["Split Z Sh K5 Star Poco", 8, "drop -1 RB", "Z short -9.6", "X:corner H:slide_left Z:out_5 Y:out_10 RB:swing_left", "", 129],
		["Y Move Z Sh Bl PS 5 X Pimp", 9, "drop -1 RB", "Z short 10.3", "X:mills H:wheel Z:in_15 RB:flat_left", "12", 158],
		["Lt Y Pl Blunt PS 4 X Pimp", 10, "drop 1 RB", "Y short -2.0", "X:go H:wheel Z:in_15 RB:flat_right", "", 158],
		["Lt Sq Y Fl 62 Curl Sink (connie)", 11, "drop 1", "Y short 4.1", "X:curl H:flat_right Z:in_15 Y:curl RB:flat_left", "12", 159],
		["Slot F Mo 62 Slant Combo", 12, "drop 1", "H short 11.7", "X:slant H:slant Z:flat Y:hitch RB:hook_left", "11", 172],
		["Slot F Mo 74 Charley X Under", 13, "drop 1", "H short 11.6", "X:in_5 H:curl Z:in_15 Y:flat RB:hook_right", "11", 172],
		["Lt Cl Z Fly K4 Bowout Y Drag", 14, "drop 1 RB", "Z short 4.4", "X:go H:flat_right Z:out_10 Y:drag RB:flat_right", "13", 176],
		["Lt Y Pl TP 4 Seam", 15, "drop 1 RB", "Y short -2.1", "X:hook_14 H:go Z:hook_14 Y:seam RB:flat_right", "", 193],
		["Lt Cl F Mo TP 5 Roll Rt F Hide", 14, "boot 1 RB", "H short -2.2", "X:hook_14 H:drag Z:fat_post Y:crosser RB:flat_left", "13", 193],
		["Lt Sq Y Fly 62 Curl Sink", 11, "drop 1", "Y short 4.1", "X:curl H:flat_right Z:in_15 Y:curl RB:flat_left", "12", 194],
		["Cl Z Fl K5 Rip Scr H", 16, "drop -1 RB", "Z across -5.2", "RB:screen_left LT:=screen< LG:=screen< C:=screen<", "13", 210],
		["Lt Slot K4 Liz Scr Rt H", 17, "drop 1 RB", "", "RB:screen_right C:=screen> RG:=screen> RT:=screen>", "12", 211],
		["Lt Cl Z Fl K4 Bowout Y Drag", 18, "drop 1 RB", "Z across 4.6", "X:go H:flat_right Z:out_10 Y:drag", "13", 214],
	],
	"Str": [
		["Z Pl 62 F Wheel X Shave", 1, "drop 1", "Z short 9.2", "X:drag H:wheel Z:drag Y:in_15 RB:swing_left", "", 77],
		["Stk Act 2 Bowout Indigo", 2, "drop 1 RB", "", "X:seam H:hook_left Z:in_15 Y:out_10 RB:flat_right", "", 89],
		["Stk Act 6 Bowout Indigo", 2, "drop 1 RB", "", "X:seam H:flat_right Z:in_15 Y:out_10 RB:flat_right", "", 89],
		["Lt Stk 62 Free X Turn Poco", 3, "drop 1", "", "X:out_15 H:swing_left Z:hook_18 Y:out_10 RB:swing_right", "", 118],
		["Lt Split F Fl 62 F Tier Poco", 4, "drop 1", "H short 4.7", "X:in_5 H:in_15 Z:in_5 Y:out_10 RB:swing_left", "", 122],
		["Z Sh K4 Star Sink", 0, "drop 1 RB", "Z short 8.3", "X:in_15 H:flat_right Z:out_5 Y:corner", "", 128],
		["Slot Z Mo K4 Star Sink", 5, "drop 1 RB", "Z across 8.0", "X:in_15 H:slide_right Z:hitch Y:corner RB:swing_right", "", 129],
		["Tite Crk H Fl 52 Yoke X Shallow", 6, "drop 1", "RB short -14.1", "X:drag H:go Z:fade Y:crosser RB:hook_18", "13", 134],
		["Slot 82 Red Indy Flag", 7, "drop 1", "", "X:corner H:flat_right Z:skinny_post Y:out_10 RB:swing_left", "", 134],
		["Sq H Fl 52 Yoke X Shallow", 8, "drop 1", "RB short -14.5", "X:drag H:go Z:fade Y:crosser RB:hook_18", "", 134],
		["Slot Z Mo 62 X Red Dragon", 9, "drop 1", "Z across 8.1", "X:drag H:wheel Z:go Y:in_15 RB:angle", "", 135],
		["Slot Z Mo 62 Z Pivot X Hot", 9, "drop 1", "Z across 7.1", "X:slant H:corner Z:in_5 Y:seam RB:swing_left", "", 136],
		["Z Pl 62 Curl", 0, "drop 1", "Z short 9.1", "X:curl H:flat_right Z:curl Y:curl RB:swing_left", "", 159],
		["Lt Z Pl 83 Bench", 10, "drop -1", "Z short -11.2", "X:out_15 H:flat_left Z:out_15 Y:fat_post RB:swing_right", "12", 159],
		["Stk Z Mo 62 Semi F Angle", 11, "drop 1", "Z across 9.2", "X:out_10 H:drag Z:out_10 Y:fat_post RB:flat_left", "", 159],
		["Slot Z Mo 82 Go", 12, "drop 1", "Z across 8.0", "X:go H:flat_right Z:go Y:fat_post RB:flat_left", "", 176],
		["Lt Stk Z Mo FK 27 Naked Rt F Hide", 13, "boot 1 RB", "Z across -8.2", "X:out_15 H:drag Z:fat_post Y:crosser RB:flat_left", "", 176],
		["Lt Slot Z Mo 63 X Red Dragon", 14, "drop -1", "Z across -8.1", "X:drag H:wheel Z:go Y:in_15 RB:angle", "12", 203],
		["Lt Stk 63 Pail Z Level", 13, "drop -1", "", "X:in_15 H:wheel Z:drag Y:skinny_post RB:angle", "11", 205],
	],
	"Dbl": [
		["G 74 Cowboy Dbl Out", 1, "drop 1", "", "X:out_12 H:out_10 Z:in_15 Y:hitch_8 RB:slide_right", "", 56],
		["Tite Lt Z Fl 62 Z Bang Y Shave", 2, "drop 1", "Z across 9.5", "X:in_15 H:drag Z:skinny_post Y:drag RB:swing_left", "13", 77],
		["G 77 F Bang Z Scrape", 3, "drop -1", "", "X:drag H:skinny_post Z:drag Y:in_15 RB:swing_right", "", 82],
		["G 74 Z Scrape F Bench", 4, "drop 1", "", "X:drag H:out_15 Z:drag Y:in_15 RB:swing_right", "", 83],
		["G 74 Z Scrape F Semi", 4, "drop 1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_right", "", 84],
		["G 77 F Semi Z Scrape", 4, "drop -1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_right", "", 84],
		["G H Mo 52 H Skunk F Under", 5, "drop 1", "RB short 8.9", "X:in_15 H:in_5 Z:hook_14 Y:drag RB:deep_post", "01", 107],
		["Tite Lt Y Fl 62 Turn Z Red Post", 6, "drop 1", "", "X:hook_14 H:out_15 Z:skinny_post RB:swing_left", "13", 118],
		["G O.s. 52 Y Tier Chop", 7, "drop 1", "", "X:seam H:slant Z:in_5 Y:in_15 RB:in_5", "10", 123],
		["G O.s. 52 Tier Y Corner Chop", 7, "drop 1", "", "X:seam H:slant Z:in_5 Y:corner RB:in_5", "", 123],
		["G H Mo 52 Tier Y Corner Chop", 8, "drop 1", "RB short 10.9", "X:seam H:slant Z:in_5 Y:corner RB:in_5", "", 123],
		["74 Z Level Smurf", 0, "drop 1", "", "X:corner H:out_10 Z:in_5 Y:in_15 RB:angle", "", 135],
		["Tite F Pl Bl PS 4 Z Pylon F Cross", 9, "drop 1 RB", "H short -3.4", "H:deep_cross Z:deep_cross Y:angle_flag RB:flat_right", "13", 158],
		["G Lt Z Sh 53 H Skunk X Pin", 10, "drop -1", "Z short -9.8", "X:fat_post H:in_15 Z:drag Y:out_15 RB:hook_left", "10", 203],
		["G Lt O.s. 53 Y Tier Chop", 11, "drop -1", "", "X:seam H:slant Z:in_5 Y:in_15 RB:in_5", "10", 204],
		["Tite Z Fl 63 Curl Poco", 12, "drop -1", "Z across -9.7", "X:curl H:flat Z:curl Y:out_10 RB:swing_right", "13", 214],
		["Tite Z Sh PTP 4 Colt", 9, "drop 1 RB", "Z short 11.0", "H:out_10 Z:skinny_post Y:angle_flag RB:flat_right", "13", 217],
	],
	"Trout": [
		["F Pl Kick 2 Poisin", 1, "drop 1 RB", "H short 5.8", "X:skinny_post H:crosser Z:in_15 RB:hook_left", "", 59],
		["F Pl Kick 2 P.o.c", 2, "drop 1 RB", "H short 5.8", "X:comeback_18 H:crosser Z:fat_post RB:hook_left", "", 60],
		["G 66 Indian Sink", 3, "drop 1", "", "X:in_15 H:seam_read Z:in_15 Y:hitch_8 RB:flat_left", "", 75],
		["62 F Hunt X Shave", 0, "drop 1", "", "X:drag H:hitch_8 Z:drag Y:in_15 RB:swing_left", "", 80],
		["G F Pl 66 Z Semi X Shave", 4, "drop 1", "H short 7.5", "X:drag H:drag Z:out_10 Y:in_15 RB:swing_left", "", 80],
		["G F Pl 66 F Raider X Shave", 4, "drop 1", "H short 7.7", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_left", "", 80],
		["G F Pl 76 F Choice (cherry)", 5, "drop 1", "H short 7.7", "X:out_10 H:choice Z:out_15 Y:in_15 RB:flat_left", "", 169],
		["G F Pl 76 Devil (debbie)", 6, "drop 1", "H short 7.9", "X:skinny_post H:in_15 Z:in_15 Y:in_15 RB:flat_left", "", 169],
		["G F Pl 76 Poisin Y Shallow", 7, "drop 1", "H short 8.1", "X:go H:crosser Z:in_15 Y:drag RB:hook_right", "", 169],
		["G Hi Exit Scr Rt/lt", 8, "quick -1", "", "X:margie LT:=screen< LG:=screen<", "", 187],
		["G Lt Rat", 9, "drop 1", "", "H:slant RB:swing_right", "", 187],
		["G Lt F Sh 77 F Choice", 10, "drop -1", "H short -12.4", "X:out_10 H:corner Z:out_15 Y:in_15 RB:flat_right", "", 198],
		["G Lt 77 Dog", 10, "drop -1", "", "X:skinny_post H:in_15 Z:corner Y:in_15 RB:flat_right", "", 198],
		["G Lt F Sh 77 Poisin Y Shallow", 11, "drop -1", "H short -10.7", "X:go H:crosser Z:in_15 Y:drag RB:hook_left", "", 198],
		["G 66 Outlaw", 5, "drop 1", "", "X:go H:drag Z:in_5 Y:corner RB:flat_left", "", 205],
		["G Lizard", 12, "drop 1", "", "H:slant RB:swing_left", "", 210],
		["G Lt H Fl Exit Scr Rt/lt", 13, "quick -1", "RB short 5.5", "H:margie LT:=screen< LG:=screen<", "", 211],
	],
	"Deuce": [
		["F27 Naked Rt", 0, "boot 1 RB", "", "X:fat_post H:crosser Z:hook_14 Y:flat RB:slide_left", "", 62],
		["X Mo 62 X Raider F Shave", 1, "drop 1", "X across 9.9", "X:out_10 H:drag Z:drag Y:in_15 RB:swing_left", "", 77],
		["Z Pl 62 Z Move Go X Scrape", 1, "drop 1", "Z short 9.5", "X:drag H:in_15 Z:go Y:drag RB:swing_left", "", 83],
		["Lt Z Fl 62 Z Skunk", 2, "drop 1", "Z across 9.2", "X:hook_14 H:drag Z:deep_post Y:middle RB:swing_left", "", 105],
		["X Mo 62 X Skunk", 3, "drop 1", "X across 9.2", "X:deep_post H:middle Z:hook_14 Y:drag RB:swing_left", "", 105],
		["Lt Z Fl 62 Z Glance", 2, "drop 1", "Z across 9.2", "X:in_5 H:drag Z:deep_post Y:middle RB:swing_left", "", 109],
		["X Fl 62 X Glance", 3, "drop 1", "X across 9.2", "X:deep_post H:middle Z:in_5 Y:drag RB:swing_left", "", 109],
		["Lt Z Fl 62 F Tier Poco", 4, "drop 1", "Z across 10.7", "X:in_5 H:in_15 Z:in_5 Y:out_10 RB:swing_left", "", 122],
		["Lt Sq Z Fl Dash Rt Smurf", 5, "sprint 1", "Z across 10.4", "X:corner Z:out_10", "", 137],
		["Fit Bl PS 5 X Pylon Z Cross", 6, "drop -1 RB", "", "X:deep_cross H:angle_flag Z:deep_cross RB:flat_left", "", 158],
		["FK 26 Naked Lt", 7, "boot -1 RB", "", "X:hook_14 H:flat Z:fat_post Y:crosser RB:flat_right", "", 176],
		["X Mo Kick 2 Divide Bowout", 8, "drop 1 RB", "X across 9.8", "X:deep_cross H:out_10 Z:mills RB:flat_right", "", 177],
		["Z Fly TP 4 Roll Lt Bowout", 9, "boot -1 RB", "Z across -9.3", "X:go Z:out_10 Y:crosser RB:flat_right", "", 194],
		["G 52 Load", 10, "drop 1", "", "X:middle H:in_5 Z:fat_post Y:out_10 RB:swing_right", "", 212],
	],
	"Duo": [
		["G 74 Z Level Dbl Out", 1, "drop 1", "", "X:out_12 H:out_10 Z:drag Y:in_15 RB:angle", "11", 55],
		["G 74 Z Scrape F Semi", 2, "drop 1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_right", "11", 84],
		["G 77 F Semi Z Scrape", 2, "drop -1", "", "X:drag H:out_10 Z:drag Y:in_15 RB:swing_right", "11", 84],
		["G 74 Z Scrape F Bang", 0, "drop 1", "", "X:drag H:skinny_post Z:drag Y:in_15 RB:swing_right", "", 84],
		["G H Mo 52 Lk Y Debo F Level", 3, "drop 1", "RB short 10.9", "X:in_15 H:in_5 Z:skinny_post Y:corner RB:skinny_post", "11", 94],
		["G 74 Pin F Skunk", 0, "drop 1", "", "X:drag H:deep_post Z:fat_post Y:in_15 RB:swing_right", "", 106],
		["G 77 F Skunk Din", 0, "drop -1", "", "X:drag H:deep_post Z:in_15 Y:deep_cross RB:swing_right", "", 106],
		["G O.s. H Sh 52 Punk", 4, "drop 1", "RB short 10.1", "X:in_5 H:deep_post Z:fat_post Y:in_15 RB:in_5", "", 107],
		["G H Mo 52 Tier Y Corner Chop", 5, "drop 1", "RB short 17.6", "X:seam H:slant Z:in_5 Y:corner RB:in_5", "", 123],
		["G 74 Z Level Okie", 6, "drop 1", "", "X:seam H:out_5 Z:in_5 Y:in_15 RB:angle", "11", 135],
		["G Lt 75 Z Level Okie", 7, "drop -1", "", "X:seam H:out_5 Z:in_5 Y:in_15 RB:angle", "11", 204],
	],
	"Firm": [
		["F Fl Kick 2 Jailbreak Lt X", 1, "drop 1 RB", "Y short -5.0", "X:margie LT:=screen< LG:=screen<", "", 68],
		["Z Mo Speed Screen Rt Z - X Hot", 2, "quick 1", "Z across 12.2", "X:slant Z:margie RG:=screen> RT:=screen>", "", 69],
		["Lt F Fl 62 F Tier Poco", 3, "drop 1", "H across 4.6", "X:in_5 H:in_15 Z:in_5 Y:out_10 RB:swing_left", "", 122],
		["80 Red Indy Post", 0, "drop 1", "", "X:mills H:out_10 Z:skinny_post Y:flat RB:swing_left", "", 134],
		["74 F Drag Pin", 4, "drop 1", "", "X:fat_post H:drag Z:in_15 Y:out_10 RB:angle", "", 172],
		["74 F Level Dbl Out", 5, "drop 1", "", "X:out_10 H:drag Z:curl Y:in_15 RB:angle", "", 172],
		["G 52 F Pub Pin", 6, "drop 1", "", "X:fat_post H:out_15 Z:in_15 Y:drag RB:flat_right", "", 173],
		["F Fl K5 Rip Scr Lt H", 2, "drop -1 RB", "H short -2.2", "RB:screen_left LT:=screen< LG:=screen< C:=screen<", "", 188],
		["Lt 81 Red Indy Post", 7, "drop -1", "", "X:mills H:out_10 Z:skinny_post Y:flat RB:swing_right", "", 204],
		["Lt Z Mo 63 Z Pivot X Hot", 8, "drop -1", "Z across -9.3", "X:slant H:corner Z:in_5 Y:seam RB:swing_right", "", 205],
		["Z Mo Speed Scr Rt Z - X Hot", 2, "quick 1", "Z across 10.2", "X:slant Z:margie RG:=screen> RT:=screen>", "", 210],
	],
	"Box": [
		["G Lt 66 F Wheel Y Shave", 1, "drop 1", "", "X:in_15 H:wheel Z:drag Y:drag RB:swing_left", "", 81],
		["G Lt 66 Z Semi Y Shave", 1, "drop 1", "", "X:drag H:in_15 Z:out_10 Y:drag RB:swing_left", "", 81],
		["G F Mo 52 Poco Pin", 2, "drop 1", "H across 7.7", "X:in_15 H:out_10 Z:fat_post Y:drag RB:flat_right", "12", 103],
		["Lt 62 Turn Poco", 3, "drop 1", "", "X:hook_14 H:flat Z:comeback Y:out_10 RB:swing_left", "", 119],
		["Lt 62 X Turn Poco", 3, "drop 1", "", "X:out_15 H:flat Z:hook_14 Y:out_10 RB:swing_left", "", 119],
		["G Lt 66 Turn Poco", 4, "drop 1", "", "X:hook_14 H:flat Z:comeback Y:out_10 RB:swing_left", "", 120],
		["G Lt 66 X Turn Poco", 4, "drop 1", "", "X:out_15 H:flat Z:hook_14 Y:out_10 RB:swing_left", "", 120],
		["G F Mo 52 F Pub Pin", 5, "drop 1", "H across 6.3", "X:in_15 H:skinny_post Z:fat_post Y:drag RB:flat_right", "", 173],
		["Pist F Mo Blue Tijuana", 6, "drop 1", "H across 8.9", "X:hitch H:corner Z:fade RB:swing_left", "", 187],
		["Lt F Mo Red Tijuana", 7, "drop 1", "H across -11.2", "X:drag H:hitch Z:hitch RB:swing_right", "", 211],
	],
	"Tix": [
		["G Lt 66 X Hunt Y Shave", 1, "drop 1", "", "X:hitch_8 H:in_15 Z:drag Y:drag RB:swing_left", "", 81],
		["G Lt 66 F Fish Poco", 2, "drop 1", "", "X:zig_out H:in_15 Z:seam Y:out_10 RB:swing_left", "", 110],
		["G Lt 66 F Steelhead Poco", 2, "drop 1", "", "X:drag H:in_15 Z:seam Y:out_10 RB:swing_left", "", 114],
		["G Lt 66 Z Steelhead Poco", 3, "drop 1", "", "X:drag H:seam Z:in_15 Y:out_10 RB:swing_left", "", 115],
		["G 67 Z Choice", 4, "drop -1", "", "X:hook_14 H:in_15 Z:choice Y:out_10 RB:flat_right", "", 178],
		["G 67 F Fish Poco", 5, "drop -1", "", "X:zig_out H:in_15 Z:seam Y:out_10 RB:swing_right", "", 178],
		["G 67 F Steelhead Poco", 6, "drop -1", "", "X:drag H:in_15 Z:seam Y:out_10 RB:swing_right", "", 178],
		["G 77 F Fish Poco", 5, "drop -1", "", "X:zig_out H:in_15 Z:seam Y:out_10 RB:swing_right", "", 217],
	],
	"Flip": [
		["Z Mo 62 Z Raider X Shave", 0, "drop 1", "Z across 10.7", "X:drag H:in_5 Z:out_10 Y:in_15 RB:swing_left", "", 81],
		["G H Mo 52 Lk Debo X Level", 1, "drop 1", "RB short 11.7", "X:in_5 H:corner Z:in_15 Y:skinny_post RB:skinny_post", "12", 94],
		["Lt 63 Slant Combo", 2, "drop -1", "", "X:slant H:slant Z:flat Y:deep_post RB:hook_right", "", 171],
		["Lt 75 Z Dbl Seam", 3, "drop -1", "", "X:hook_14 H:hook_14 Z:seam_read Y:seam RB:back_option", "", 171],
		["Lt 75 Lk Sluggo Seam", 4, "drop -1", "", "X:hook_14 H:sluggo Z:seam_read Y:flat RB:hook_left", "", 171],
		["Pist F Pl 34 Pike Exit Scr Lt X", 5, "drop 1 RB", "H short 10.1", "X:margie LT:=screen< LG:=screen<", "", 187],
		["Lt 75 Sluggo Seam", 4, "drop -1", "", "X:hook_14 H:sluggo Z:seam_read Y:flat RB:hook_left", "", 200],
		["G Far F Fl Liz Jailbreak Scr Lt X", 6, "quick -1", "H across -7.4", "X:margie LT:=screen< LG:=screen<", "", 211],
	],
	"Tex": [
		["G Lt 66 Z Fish Poco", 1, "drop 1", "", "X:zig_out H:seam Z:in_15 Y:out_10 RB:swing_left", "", 111],
		["G Lt F Pl 66 F Fish Poco", 2, "drop 1", "H short 5.3", "X:zig_out H:in_15 Z:seam Y:out_10 RB:swing_left", "", 111],
		["G Lt 66 Z Steelhead Poco", 3, "drop 1", "", "X:drag H:seam Z:in_15 Y:out_10 RB:swing_left", "", 115],
		["G Lt F Pl 66 F Steelhead Poco", 2, "drop 1", "H short 5.3", "X:drag H:in_15 Z:seam Y:out_10 RB:swing_left", "", 115],
		["G Lt 66 F Steelhead Poco", 4, "drop 1", "", "X:drag H:in_15 Z:seam Y:out_10 RB:swing_left", "", 115],
		["G Lt X Pl 66 F Steelhead Poco", 5, "drop 1", "X short 11.5", "X:drag H:in_15 Z:seam Y:out_10 RB:swing_left", "", 115],
		["G Lt 66 Z Sailor", 6, "drop 1", "", "X:go H:out_8 Z:out_15 Y:in_15 RB:hook_right", "", 127],
		["G 67 Jet", 7, "drop -1", "", "X:hook_14 H:seam_read Z:fat_post Y:out_10 RB:back_option", "", 205],
	],
	"Pro": [
		["G Sq 77 Hot Turn", 1, "drop -1", "", "X:comeback H:hook_18 Z:comeback Y:slide_right RB:slide_left", "", 117],
		["G 88 Dixie", 2, "drop 1", "", "X:in_15 H:in_5 Z:mills Y:flat_right RB:hook_right", "", 177],
		["G 88 Cab", 2, "drop 1", "", "X:comeback_18 H:seam_read Z:comeback_18 Y:flat_right RB:flat_left", "", 177],
		["G Lt 89 Drive", 3, "drop -1", "", "X:hook_18 H:hook_14 Z:hook_18 Y:flat_left RB:flat_right", "", 177],
		["G 88 Poisin", 4, "drop 1", "", "X:go H:crosser Z:in_15 Y:hook_left RB:flat_left", "", 177],
		["G Lt 89 Cab", 3, "drop -1", "", "X:comeback_18 H:seam_read Z:comeback_18 Y:flat_left RB:flat_right", "", 177],
		["G Lt 89 Z Pylon X Caddy", 3, "drop -1", "", "X:comeback_18 H:corner Z:deep_cross Y:flat_left RB:flat_right", "", 177],
	],
	"Over": [
		["X Pl 62 X Raider F Shave", 1, "drop 1", "X short 5.0", "X:out_10 H:drag Z:drag Y:in_15 RB:swing_left", "", 78],
		["X Pl 62 X Bench F Shave", 1, "drop 1", "X short 5.0", "X:out_15 H:drag Z:drag Y:in_15 RB:swing_left", "", 78],
		["62 Z Sailor", 0, "drop 1", "", "X:go H:in_15 Z:out_15 Y:out_8 RB:hook_right", "", 126],
		["Z Pl 62 Y Sailor Poco", 0, "drop 1", "Z short 4.9", "X:go H:out_10 Z:out_8 Y:out_15 RB:hook_right", "", 126],
		["X Sh Dash Rt Fox", 2, "sprint 1", "X short 11.3", "X:out_5 Z:out_15", "", 137],
		["G Lt I.s. X Fl Reach Rt Race", 3, "sprint 1", "X short -12.2", "X:fat_post Z:crosser", "", 137],
	],
	"Toy": [
		["G Y Sh 66 F Fish", 0, "drop 1", "Y short 9.8", "X:out_10 H:in_15 Z:seam Y:zig_out RB:flat_left", "", 111],
		["G 66 F Steelhead", 0, "drop 1", "", "X:out_10 H:seam Z:seam Y:drag RB:flat_left", "11", 115],
		["G Hex Y Pl 52 F Steelhead Control", 1, "drop 1", "Y short 12.1", "X:in_15 H:in_15 Z:seam Y:drag RB:out_8", "11", 116],
		["G Nasty Y Shin 52 Dip H Skunk", 2, "drop 1", "Y short 5.5", "X:drag H:in_15 Z:fat_post Y:skinny_post RB:wheel", "", 217],
	],
	"I": [
		["Nasty F Fl 74 Z Level Dbl Post", 1, "drop 1", "H short -9.0", "X:skinny_post H:skinny_post Z:drag Y:in_15 RB:angle", "11", 172],
		["Nasty F Fl 74 Z Level Okie", 1, "drop 1", "H short -9.0", "X:corner H:out_5 Z:drag Y:in_15 RB:angle", "11", 172],
		["Act 2 Dixie", 0, "drop 1 RB", "", "X:in_15 H:hook_right Z:mills Y:in_5 RB:flat_right", "", 176],
		["Act 6 Cab", 0, "drop 1 RB", "", "X:comeback_18 H:flat_right Z:comeback_18 Y:fat_post RB:hook_right", "", 177],
	],
	"Duke": [
		["G Lt 75 Dbl Out Chin", 1, "drop -1", "", "X:in_15 H:corner Z:out_10 Y:out_12 RB:hook_right", "", 170],
		["G Lt 75 Z Dbl Out X Under", 2, "drop -1", "", "X:in_5 H:in_15 Z:out_12 Y:out_10 RB:hook_right", "", 170],
		["G Lt 75 Z Drag Pin", 3, "drop -1", "", "X:fat_post H:in_15 Z:drag Y:out_10 RB:angle", "", 170],
	],
	"Troy": [
		["G 66 Dog Flinch", 0, "drop 1", "", "X:fade H:in_15 Z:in_15 Y:out_up RB:slide_left", "", 32],
		["G Y Pl 66 Y Skunk", 1, "drop 1", "Y short 4.2", "X:middle H:drag Z:hook_14 Y:deep_post RB:swing_left", "", 106],
	],
	"Fred": [
		["G Swap Y Pl 77 Hot Debo F Drag", 1, "drop -1", "", "X:skinny_post H:in_5 Z:skinny_post RB:wheel", "", 94],
		["G Lt 53 H Ang Mid Scr Lt H - Z Now", 2, "drop -1", "", "X:go Z:slant RB:screen_middle LG:=screen< C:=screen< RG:=screen>", "", 188],
	],
	"Trump": [
		["G 76 F Turn X Caddy", 0, "drop 1", "", "X:comeback_18 H:out_15 Z:hook_14 Y:flat RB:flat_left", "", 119],
		["G 66 F Turn X Bench", 1, "drop 1", "", "X:out_15 H:out_15 Z:hook_14 Y:flat RB:flat_left", "11", 119],
	],
	"Doc": [
		["G Wide 76 Y Hunt F Scrape", 0, "drop 1", "", "X:in_15 H:drag Z:drag Y:hitch_8 RB:swing_left", "", 84],
	],
	"Wing": [
		["G Tex Z Pl 80 SC Poco Z Fish", 0, "drop 1", "Z short -2.2", "X:zig_out H:seam Z:seam Y:flat RB:graydog_right", "", 113],
	],
}

const RUNS := {
	"Trips": [
		["F Pl 34 Pike", 0, "handoff RB dive 2", "power", "H short 6.5", "", "", 156],
		["Zip 26 Slash", 0, "handoff RB zone 2", "split_zone", "Z short 11", "", "", 167],
		["Lt 24 Blunt", 50, "handoff RB zone 1", "inside_zone", "", "", "", 167],
		["43 Sprint Draw", 0, "draw RB dive -2", "draw", "", "", "", 185],
		["40 Draw", 0, "draw RB dive 1", "draw", "", "", "", 185],
	],
	"Dice": [
		["Lt Z Pl 35 Pike", 32, "handoff RB dive -2", "power", "Z short -13", "", "", 156],
		["25 Blunt Bubble", 0, "handoff RB zone -1", "inside_zone", "", "bubble", "", 167],
		["Lt F Cut 27 Slash", 32, "handoff RB zone -2", "split_zone", "H short 6.5", "", "", 167],
		["T39 Taxi", 0, "toss RB sweep -5", "toss", "", "", "", 167],
		["Lt 41 Draw", 32, "draw RB dive -1", "draw", "", "", "", 185],
		["Lt 42 Sprint Draw", 32, "draw RB dive 2", "draw", "", "", "", 185],
		["43 Sprint Draw", 0, "draw RB dive -2", "draw", "", "", "", 185],
		["Lt Zip 27 Slash", 32, "handoff RB zone -2", "split_zone", "Z short -11", "", "", 196],
	],
	"Bunch": [
		["22 Dbl", 0, "handoff RB dive 2", "duo", "", "", "11", 156],
		["Lt 34 Part", 26, "handoff RB counter 3", "split_zone", "", "", "11", 156],
		["F Pl 35 Part", 0, "handoff RB counter -3", "split_zone", "H short 6.4", "", "", 190],
		["Lt T39 Truck", 26, "toss RB sweep -5", "toss", "", "", "11", 190],
		["Lt 23 Dbl", 26, "handoff RB dive -2", "duo", "", "", "11", 207],
	],
	"Fax": [
		["Lt Z Cut 27 Zone", 13, "handoff RB zone -2", "inside_zone", "Z short 9.5", "", "", 167],
		["Lt Z Mo 37 Power", 13, "handoff RB dive -3", "power", "Z across -7.5", "", "", 190],
	],
	"Trey": [
		["Z Pl 22 Dbl", 0, "handoff RB dive 2", "duo", "Z short 16", "", "", 156],
		["Lt Z Pl 34 Part", 17, "handoff RB counter 3", "split_zone", "Z short -16", "", "", 156],
		["Z Pl 26 Slash", 0, "handoff RB zone 2", "split_zone", "Z short 16", "", "", 167],
		["Z Pl 42 Sam", 0, "draw RB dive 2", "draw", "Z short 16", "lead/backer", "", 185],
		["Z Peel 26 Zone", 0, "handoff RB zone 2", "inside_zone", "Z short 16", "", "", 162],
	],
	"Wk": [
		["Cl Z Pl 35 Part", 1, "handoff RB counter -3", "split_zone", "Z short 8", "", "22", 190],
		["Lt Z Pl 26 Stretch", 19, "handoff RB stretch 4", "outside_zone", "Z short -16", "", "12", 196],
		["Lt Cl 27 Zone", 14, "handoff RB zone -2", "inside_zone", "", "", "13", 196],
	],
	"Str": [
		["Z Pl 35 Part", 0, "handoff RB counter -3", "split_zone", "Z short 11.5", "", "", 156],
		["Slot Z Mo 36 Power", 5, "handoff RB dive 3", "power", "Z across 7.5", "", "12", 156],
		["Lt Slot Z Mo 23 Dbl", 14, "handoff RB dive -2", "duo", "Z across -7.5", "", "", 156],
		["Z Find 42 Mike", 0, "draw RB dive 1", "draw", "Z short 9.5", "lead/backer", "", 185],
		["Stk Z Cut 26 Safety", 2, "handoff RB zone 2", "inside_zone", "Z short -6.5", "lead/db", "", 196],
		["Z Pl 26 Slash", 0, "handoff RB zone 2", "split_zone", "Z short 11.5", "", "", 196],
		["Slot Z Mo 22 Dbl", 5, "handoff RB dive 2", "duo", "Z across 7.5", "", "", 213],
	],
	"Trout": [
		["F Pl 22 Dbl", 0, "handoff RB dive 2", "duo", "H short 16", "", "", 156],
		["Lt F Pl 35 Pike", 14, "handoff RB dive -2", "power", "H short -16", "", "", 190],
	],
	"Deuce": [
		["Lt Z Pl 27 Slash", 11, "handoff RB zone -2", "split_zone", "Z short -16", "", "", 167],
		["10 Dive", 0, "handoff RB dive 1", "iso", "", "", "", 207],
	],
	"Firm": [
		["F Fly 45 Bob", 0, "draw RB dive -2", "draw", "H across -8.1", "lead/backer", "", 185],
	],
	"I": [
		["Z Mo 26 Safety", 0, "handoff RB zone 2", "inside_zone", "Z short 7.5", "lead/db", "", 167],
		["Lt 26 Stretch", 2, "handoff RB stretch 4", "outside_zone", "", "", "", 167],
		["Z Mo 42 Jackie", 0, "draw RB dive 2", "draw", "Z short 7.5", "lead/backer", "", 185],
		["Lt Z Mo 43 Mike", 2, "draw RB dive -1", "draw", "Z short -7.5", "lead/backer", "12", 185],
	],
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for formation: String in PLAYS:
		for row: Array in PLAYS[formation]:
			out.append(_make(formation, row))
		for row: Array in RUNS.get(formation, []):
			out.append(_run(formation, row))
	return out


## A run: the blocking is the scheme's, with the one or two changes the call
## makes to it.
static func _run(formation: String, row: Array) -> PlayData:
	var at := spots(formation, row[1])
	var p := ActionPass.build_any(row[0], FORMATION + formation, at, run_spec(at, row))
	p.id = key(formation, row[0])
	if row[6] != "":
		p.group = row[6]
	p.blurb = RUN_WORDS.get((row[0] as String).get_slice(" ", (row[0] as String).get_slice_count(" ") - 1), "")
	return p


static func run_spec(at: Dictionary, row: Array) -> Dictionary:
	var w: PackedStringArray = (row[2] as String).split(" ")
	var spec := {
		"run": {"type": w[0], "carrier": w[1], "track": w[2], "gap": int(w[3])},
		"blocks": {}, "option": {}, "routes": {}, "motion": _motion(row[4]),
	}
	spec["blocks"] = RunPlays.scheme(row[3], spec, at)
	var way := signi(int(w[3]))
	match row[5]:
		"lead/db", "lead/backer":
			for role: String in spec["blocks"]:
				if spec["blocks"][role]["block"] == "lead":
					spec["blocks"][role] = RunBlocks.job("lead", way, 0, (row[5] as String).get_slice("/", 1))
		"bubble":
			spec["option"] = {"kind": "rpo", "read": "backer_left" if way > 0 else "backer_right", "pitch": ""}
			spec["routes"] = {"H": "bubble"}
			spec["blocks"].erase("H")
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
	var at := Formations.cardinals(FORMATION + formation)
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
