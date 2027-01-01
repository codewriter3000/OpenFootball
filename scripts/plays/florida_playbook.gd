class_name FloridaPlaybook
extends RefCounted
## The 2000 Florida Gators passing game: Steve Spurrier's Fun 'n' Gun, as the
## coaches' book of that year has it. The book has passes only, so there are no
## runs in here.
##
## A call is the protection and then the pattern. 90s are thrown off one step.
## 50s keep both backs in to block, 60s a back and the tight end, and Blue
## Slide (BS) and Blue Draw (BD) a back alone. F12, F13 and 14 to 18 are fakes
## to a back, 70s and 80s roll the quarterback out, and a Naked is a bootleg.
## An even number goes right, an odd one left. The pattern is a name (Kresser,
## Fork, Mills) or a second number: 5-Semi is a pair of curls.
##
## The book draws every play one way or the other. They are written down here
## once, and the Flip button turns them round.
##
## X and Z are the widest men, H the slot or the fullback, Y the tight end or
## the other slot, and RB the halfback. Where there are five receivers, RB is
## the slot on the right.
##
## A row is the name, what the quarterback does, the motion, the jobs, and the
## pattern the words on the card come from. In the jobs a bare word is a route,
## "=" in front of one makes it a block, and "<" or ">" says which way. "hook"
## is the back's: he blocks, then slips out on his usual side. Whoever is left
## out blocks.

const NAME := "2000 Florida"
const PREFIX := "florida."

## The same formation with its men moved: what the book calls the backs' sets,
## and the tight slot in Tiger.
const SHIFTS := {
	"I": [Vector2(0.0, -4.4), Vector2(0.0, -7.2)],
	"Split": [Vector2(-2.0, -5.6), Vector2(2.0, -5.6)],
	"Duke": [Vector2(-2.2, -4.6), Vector2(0.0, -7.0)],
	"Devil": [Vector2(2.2, -4.6), Vector2(0.0, -7.0)],
}
const TIGHT_X := 4.3

const HOOK := {"Bandit": 1, "B Over": 1, "Quads": 1, "Quads Trips": 1, "Tech": 1, "Tech Twins": 1, "Over": 1, "Slot": 1, "B Trips": -1, "Regular": -1, "Flex": -1}

const PLAYS := {
	"Tiger": [
		["Slide 90 Steamers/Tight", "quick", "", "X:hitch Z:hitch H:seam RB:seam", "Quick Steamers"],
		["Slide 92/Tight", "quick", "", "X:slant H:slant RB:slant Z:slant", "92"],
		["Slide 97", "quick", "", "X:slant H:hitch Y:slant RB:hitch Z:slant", "97"],
		["Slide 99", "quick", "", "X:go Z:go H:seam RB:seam Y:slant", "99"],
		["BD 5-Semi", "drop", "", "X:curl Z:curl H:flat RB:out_5 Y:mid_spot", "5-Semi"],
		["BD Read", "drop", "", "X:curl Z:curl H:flat Y:flat RB:cov2_post", "Read"],
		["BD Dbl Read", "drop", "", "X:curl Z:curl RB:curl H:flat Y:flat", "Dbl Read"],
		["BD 7-Semi", "drop", "", "X:middle Z:middle H:hitch RB:hitch Y:mid_spot", "7-Semi"],
		["BD Y-7", "drop", "", "X:stay H:seam Y:cov2_post RB:under Z:go", "Y-7"],
		["BD Y-7 T-8", "drop", "", "X:stay H:seam Y:cov2_post RB:out_5 Z:ins_corner", "Y-7"],
		["BD Corkers Y-7", "drop", "", "X:hitch Z:hitch H:corner RB:corner Y:cov2_post", "Corkers"],
		["BD Pattern 7", "drop", "", "X:middle H:near_spot Y:near_spot RB:wheel Z:ins_post", "Pattern 7"],
		["BD Y-6 T-Mills", "drop", "", "X:hitch H:corner Y:in_15 RB:under Z:mills", "Mills"],
		["BD Steamers", "drop", "", "X:go Z:go H:seam RB:seam Y:cov2_post", "Steamers"],
		["BD Steamers 3-Semi", "drop", "", "X:out_12 Z:out_12 H:seam RB:seam Y:cov2_post", "3-Semi"],
		["BD Steamers Stay", "drop", "", "X:stay Z:stay H:seam RB:seam Y:cov2_post", "Stay"],
		["BD Y-Drag", "drop", "", "X:go RB:seam Z:go Y:drag H:crosser", "Drag"],
		["BD X-Margie", "quick", "", "X:margie LT:=screen< LG:=screen< C:=screen<", "Margie"],
	],
	"Quads": [
		["Slide 90 Steamers", "quick", "", "X:hitch Z:hitch H:seam Y:seam", "Quick Steamers"],
		["Slide 92", "quick", "", "X:slant H:slant Y:slant Z:slant", "92"],
		["Slide 97", "quick", "", "X:slant Z:slant H:hitch Y:hitch", "97"],
		["Slide 99", "quick", "", "X:go Z:go H:slant Y:slant", "99"],
		["BS Steamers 3-Semi", "drop", "", "X:out_12 Z:out_12 H:seam Y:seam RB:hook", "3-Semi"],
		["BS 5-Semi", "drop", "", "X:curl Z:curl H:flat Y:flat RB:hook", "5-Semi"],
		["BS Reads", "drop", "", "X:curl Z:curl H:cov2_post Y:cov2_post RB:hook", "Read"],
		["BS Ralph", "drop", "", "X:middle_post H:hitch Y:flat Z:curl_corner RB:hook", "Lonnie"],
		["BS Righty", "drop", "", "X:go H:cov2_post Y:corner Z:hitch RB:hook", "Righty"],
		["BS Shakes", "drop", "", "X:shake Z:shake H:hitch Y:hitch RB:hook", "Shakes"],
		["BS 7-Semi", "drop", "", "X:middle Z:middle H:hitch Y:hitch RB:hook", "7-Semi"],
		["BS Orange", "drop", "", "X:hitch Z:hitch H:curl Y:curl RB:hook", "Orange"],
		["BS Orange 3-Semi", "drop", "", "X:out_12 Z:out_12 H:curl Y:curl RB:hook", "Orange"],
		["BS Dbl Orange X-Mills", "drop", "", "X:mills H:curl Y:curl Z:hitch RB:hook", "Orange"],
		["BS Steamers", "drop", "", "X:go Z:go H:seam Y:seam RB:hook", "Steamers"],
		["BS Steamers Y-6", "drop", "", "X:go H:seam Y:in_15 Z:under RB:hook", "Steamers"],
		["BS Wheelies", "drop", "", "X:slant Z:slant H:wheel Y:wheel RB:hook", "Wheelies"],
		["BS 9 Outhouse", "drop", "", "X:go Z:go H:out_8 Y:out_8 RB:hook", "Outhouse"],
		["BD Corkers Frostie", "drop", "", "X:hitch Z:hitch H:corner Y:corner RB:back_post", "Corkers"],
		["BD Bopper", "drop", "", "X:go Z:go H:seam Y:seam RB:back_option", "Bopper"],
		["BS Margie", "quick", "", "X:margie Z:margie", "Margie"],
		["Fake Margie Wheelies", "drop", "", "X:margie Z:margie H:wheel Y:wheel", "Fake Margie"],
		["BD Texas Lt", "drop", "", "X:go Z:go Y:seam RB:screen_left LT:=screen< LG:=screen< C:=screen<", "Back Screen"],
		["BS HB Margie", "drop", "", "X:go Z:go H:seam Y:seam RB:screen_middle LG:=screen< C:=screen> RG:=screen>", "Middle Screen"],
	],
	"Quads Trips": [
		["Slide 97", "quick", "", "X:slant H:hitch Y:slant Z:slant", "97"],
		["Slide 99", "quick", "", "X:go Z:go H:slant Y:slant", "99"],
		["BS Double Semi", "drop", "", "X:curl H:flat Y:cov2_post Z:out_12 RB:hook", "5-Semi"],
		["BS 5-Semi", "drop", "", "X:curl Y:curl Z:curl H:flat RB:hook", "5-Semi"],
		["BS Dbl Read", "drop", "", "X:curl H:curl Z:curl Y:flat RB:hook", "Dbl Read"],
		["BS Kresser", "drop", "", "X:in_15 H:flat Y:kresser Z:out_5 RB:hook", "Kresser"],
		["Rip BD Steamers", "drop", "RB short 20.5", "X:go H:seam Y:cov2_post Z:go RB:go", "Steamers"],
		["BD X-Shake HB-Angle", "drop", "", "X:go H:seam Y:seam Z:shake RB:angle", "Shakes"],
	],
	"Bandit": [
		["90 Stay", "quick", "", "X:stay Z:hitch", "Stay"],
		["90 Steamers", "quick", "", "X:hitch H:seam Z:hitch", "Quick Steamers"],
		["Dbl 92", "quick", "", "X:slant H:slant Z:slant", "92"],
		["97 Z", "quick", "", "X:hitch H:slant Z:slant", "97"],
		["99", "quick", "", "X:go Z:go H:slant", "99"],
		["63", "drop", "", "X:out_12 Z:out_12 H:cov2_post RB:hook", "3-Semi"],
		["65", "drop", "", "X:curl Z:curl H:flat RB:hook", "5-Semi"],
		["BS 5-Semi Y-Wheel", "drop", "", "X:curl Z:curl H:flat Y:wheel RB:hook", "5-Semi"],
		["60 Lonnie", "drop", "", "X:curl_corner H:flat Z:middle_post RB:hook", "Lonnie"],
		["66", "drop", "", "X:in_12 Z:in_12 H:cov2_post RB:hook", "6-Semi"],
		["67", "drop", "", "X:middle Z:middle H:hitch RB:hook", "7-Semi"],
		["69", "drop", "", "X:go Z:go H:cov2_post RB:hook", "9-Semi"],
		["60 Z", "drop", "", "X:hitch Z:hitch H:corner RB:hook", "Corner"],
		["60 Fork", "drop", "", "X:mills H:corner Z:ins_corner RB:hook", "Fork"],
		["Zip BS B-Drag", "drop", "H short -6.5", "H:far_spot X:deep_spot Y:seam Z:drag RB:hook", "Drag"],
		["60 Orange", "drop", "", "X:hitch Z:hitch H:curl RB:hook", "Orange"],
		["60 Orange B-Shake Y-Dly", "drop", "", "X:hitch H:curl Z:shake Y:delay RB:hook", "Orange"],
		["60 Kresser", "drop", "", "X:in_15 H:kresser Z:go RB:hook", "Kresser"],
		["60 Kresser McGriff", "drop", "", "X:out_up H:kresser Z:go RB:hook", "McGriff"],
		["60 Wuerffel", "drop", "", "X:ins_post H:kresser Z:go RB:hook", "Wuerffel"],
		["60 Kresser Mills", "drop", "", "X:mills H:kresser Z:go RB:hook", "Kresser Mills"],
		["60 Mills", "drop", "", "X:mills H:in_15 Z:ins_corner RB:hook", "Mills"],
		["Fake B Quick 60 Mills", "drop", "Z jet", "X:mills H:in_15 Z:flat_left RB:hook", "Mills"],
		["60 Indy", "drop", "", "X:in_15 H:cov2_post Z:go RB:hook", "Indy"],
		["60 Biddle", "drop", "", "X:ins_post H:wheel Z:middle RB:hook", "Biddle"],
		["BS Biddle", "drop", "", "X:ins_post H:wheel Y:wheel Z:middle RB:hook", "Biddle"],
		["BS Righty", "drop", "", "X:go H:cov2_post Y:corner Z:hitch RB:hook", "Righty"],
		["BS Steamers", "drop", "", "X:go H:seam Y:cov2_post Z:go RB:hook", "Steamers"],
		["BD Bopper", "drop", "", "X:go H:seam Y:cov2_post Z:go RB:back_option", "Bopper"],
		["60 Stay", "drop", "", "X:stay H:curl Z:curl RB:hook", "Stay"],
		["60 Shakes", "drop", "", "X:shake Z:shake H:hitch RB:hook", "Shakes"],
		["60 Wheelies", "drop", "", "X:slant H:wheel Z:out_12 RB:hook", "Wheelies"],
		["BS 9 Outhouse", "drop", "", "X:go Z:go H:out_8 Y:out_8 RB:hook", "Outhouse"],
		["60 HB Screen Lt", "drop", "", "X:go H:seam Z:go RB:screen_left LT:=screen< LG:=screen< C:=screen<", "Back Screen"],
		["60 Texas Lt", "drop", "", "X:hitch Z:hitch RB:screen_left LT:=screen< LG:=screen< C:=screen<", "Back Screen"],
		["BD Margie", "quick", "", "X:margie Z:margie", "Margie"],
		["Orbit 80 Tom Throwback", "sprint 1", "H orbit", "H:corner X:ins_post Y:drag Z:hitch", "Throwback"],
		["70 Z", "sprint -1", "", "X:out_5 H:corner Z:under", "Roll Corner"],
		["79 Z-Out", "sprint -1", "", "X:go H:out_5 Z:under", "Roll Out"],
	],
	"B Over": [
		["90 Steamers", "quick", "", "X:hitch H:seam Z:seam", "Quick Steamers"],
		["97", "quick", "", "X:slant H:hitch Z:slant", "97"],
		["99", "quick", "", "X:go H:slant Z:slant", "99"],
		["65", "drop", "", "X:curl H:flat Z:kresser RB:hook", "5-Semi"],
		["60 Kresser Orange", "drop", "", "X:hitch H:curl Z:kresser RB:hook", "Orange"],
		["60 B-8", "drop", "", "X:hitch H:hitch Z:corner RB:hook", "Corner"],
		["60 Lonnie Read", "drop", "", "X:curl_corner H:cov2_post Z:flat RB:hook", "Lonnie"],
		["67", "drop", "", "X:middle H:hitch Z:kresser RB:hook", "7-Semi"],
		["60 Dbl Read", "drop", "", "X:curl H:curl Z:flat RB:hook", "Dbl Read"],
		["60 Kresser", "drop", "", "X:in_15 H:flat Z:kresser RB:hook", "Kresser"],
		["60 Kresser Indy", "drop", "", "X:in_15 H:cov2_post Z:kresser RB:hook", "Indy"],
		["60 Kresser Fork", "drop", "", "X:mills H:corner Z:kresser RB:hook", "Fork"],
		["60 Kresser Mills", "drop", "", "X:mills H:in_15 Z:kresser RB:hook", "Kresser Mills"],
		["60 Dbl Kresser X-McGriff", "drop", "", "X:out_up H:kresser Z:crosser RB:hook", "McGriff"],
		["60 Kresser Z-Corner", "drop", "", "X:hitch H:corner Z:kresser RB:hook", "Kresser"],
		["60 Wuerffel", "drop", "", "X:ins_post H:kresser Z:drag RB:hook", "Wuerffel"],
		["60 Steamers Unders", "drop", "", "X:under H:seam Z:cov2_post RB:hook", "Steamers"],
		["Rip BD Steamers", "drop", "RB short 17", "X:go H:seam Z:cov2_post Y:seam RB:go", "Steamers"],
		["60 Stay", "quick", "", "X:stay RB:hook", "Stay"],
	],
	"B Trips": [
		["90 Steamers", "quick", "", "X:hitch H:seam Z:hitch", "Quick Steamers"],
		["97", "quick", "", "X:slant H:hitch Z:slant", "97"],
		["99", "quick", "", "X:go H:slant Z:go", "99"],
		["65", "drop", "", "X:curl H:flat Z:curl RB:hook", "5-Semi"],
		["60 Read", "drop", "", "X:curl Y:flat H:cov2_post Z:curl RB:hook", "Read"],
		["60 Orange X-3Semi", "drop", "", "X:out_12 Y:cov2_post H:curl Z:hitch", "Orange"],
		["60 Z", "drop", "", "X:out_12 H:corner Z:hitch RB:hook", "Corner"],
		["60 Fork", "drop", "", "X:ins_corner H:corner Z:mills RB:hook", "Fork"],
		["60 Mills", "drop", "", "X:ins_corner H:in_15 Z:mills RB:hook", "Mills"],
		["60 Kresser", "drop", "", "X:go H:kresser Z:in_15 RB:hook", "Kresser"],
		["BD Steamers Y-Delay", "drop", "", "X:go H:seam Y:delay Z:go RB:back_post", "Steamers"],
		["Orbit 34 Naked Lt", "boot -1 RB", "H orbit", "H:flat_left Y:deep_cross X:skinny_post Z:in_15", "Naked"],
	],
	"Tech": [
		["Slide 90", "quick", "", "X:hitch Z:hitch Y:seam", "Quick Steamers"],
		["Dbl 92", "quick", "", "X:slant Y:slant Z:slant", "92"],
		["99", "quick", "", "X:go Y:slant Z:go", "99"],
		["14 Pass 3-Semi", "drop 1 RB", "", "X:out_12 Z:out_12 Y:cov2_post RB:hook", "3-Semi"],
		["Blue Fan 3-Semi", "fan", "", "X:out_12 Z:out_12 RB:hook", "3-Semi"],
		["Blue Fan 3-Semi & Up", "fan", "", "X:out_up Z:out_up RB:hook", "McGriff"],
		["Blue Fan 9-Semi", "fan", "", "X:go Z:go Y:cov2_post RB:hook", "9-Semi"],
		["14 Pass 5-Semi", "drop 1 RB", "", "X:curl Z:curl Y:flat RB:hook", "5-Semi"],
		["BS 5-Semi", "drop", "", "X:curl Z:curl H:flat Y:flat RB:hook", "5-Semi"],
		["14 Pass Mills", "drop 1 RB", "", "X:ins_corner Y:in_15 Z:mills RB:hook", "Mills"],
		["Blue Z X-Cross", "drop", "", "X:kresser Z:ins_post RB:hook", "Two-Man Cross"],
		["Blue Z Z-Cross", "drop", "", "X:ins_post Z:kresser RB:hook", "Two-Man Cross"],
		["18 Cutback Pass Zebra", "drop 1 RB", "", "X:ins_post Z:middle", "Extra"],
		["18 Cutback Pass Xtra", "drop 1 RB", "", "X:middle Z:ins_post", "Extra"],
		["35 Naked Rt", "boot 1 RB", "", "X:in_15 H:deep_cross Y:flat Z:go", "Naked"],
	],
	"Tech Twins": [
		["Slide 97", "quick", "", "X:slant Z:hitch H:slant", "97"],
		["35 Pass 5-Semi", "drop -1 RB", "", "X:curl Z:flat H:curl RB:hook", "5-Semi"],
		["15 Pass Dbl Read", "drop -1 RB", "", "X:curl Z:curl H:flat RB:hook", "Dbl Read"],
		["35 Pass Lonnie Read", "drop -1 RB", "", "X:curl_corner Z:cov2_post H:flat RB:hook", "Lonnie"],
		["70 Z", "sprint -1", "", "X:hitch Z:corner", "Roll Corner"],
		["Blue Fan Wheelie", "fan", "", "X:ins_post Z:wheel RB:hook", "Wheelies"],
		["Blue Fan Kresser", "fan", "", "X:in_15 Z:kresser RB:hook", "Kresser"],
		["Blue Fan Mills", "fan", "", "X:mills Z:in_15 RB:hook", "Mills"],
		["Blue Z Fork", "drop", "", "X:mills Z:corner RB:hook", "Fork"],
	],
	"Slot": [
		["90", "quick", "", "X:hitch H:hitch Z:hitch", "90"],
		["90 Steamers", "quick", "", "X:hitch H:seam Z:hitch", "Quick Steamers"],
		["92", "quick", "", "X:slant H:slant Z:slant", "92"],
		["97", "quick", "", "X:slant H:hitch Z:slant", "97"],
		["50 99", "quick", "", "X:go H:slant Z:go", "99"],
		["53", "drop", "", "X:out_12 H:cov2_post Z:out_12 Y:hook RB:hook", "3-Semi"],
		["55", "drop", "", "X:curl H:flat Z:curl Y:hook RB:hook", "5-Semi"],
		["F13 Pass 5-Semi/Devil", "drop -1 Y", "", "X:curl H:flat Z:curl Y:hook", "5-Semi"],
		["BS Read Special/Duke", "drop", "", "X:curl H:cov2_post Z:curl Y:flat_left RB:hook", "Read"],
		["BS Dbl Read Special/Duke", "drop", "", "X:curl H:curl Z:curl Y:flat_left RB:hook", "Dbl Read"],
		["50 Lonnie", "drop", "", "X:curl_corner H:flat Z:middle_post Y:hook RB:hook", "Lonnie"],
		["Draw 2 Pass Lonnie/I", "drop 1 RB", "", "X:curl_corner H:flat Z:middle_post Y:hook RB:hook", "Lonnie"],
		["15 Pass Lonnie Graydog/I", "drop -1 RB", "", "X:curl_corner H:flat Z:middle_post RB:graydog_right", "Graydog"],
		["50 Z", "drop", "", "X:hitch H:corner Z:hitch Y:hook RB:hook", "Corner"],
		["15 Pass Z/I", "drop -1 RB", "", "X:hitch H:corner Z:hitch RB:hook", "Corner"],
		["56-Semi Flares", "drop", "", "X:in_12 H:cov2_post Z:in_12 Y:swing_left RB:swing_right", "6-Semi"],
		["Draw Pass Pattern 6/I", "drop 1 RB", "", "X:in_15 H:in_15 Z:mills RB:hook", "Pattern 6"],
		["Draw 2 Pass Pattern 7/I", "drop 1 RB", "", "X:ins_post H:wheel Z:middle RB:hook", "Pattern 7"],
		["57", "drop", "", "X:middle H:hitch Z:middle Y:hook RB:hook", "7-Semi"],
		["F13 Pass 7-Semi/Devil", "drop -1 Y", "", "X:middle H:hitch Z:middle Y:hook", "7-Semi"],
		["Draw 2 Pass War Eagle/Duke", "drop 1 RB", "", "X:hitch H:corner Z:ins_corner Y:back_post RB:hook", "War Eagle"],
		["50 Kresser", "drop", "", "X:in_15 H:kresser Z:go Y:hook RB:hook", "Kresser"],
		["50 Kresser X-Shake", "drop", "", "X:shake H:kresser Z:go Y:hook RB:hook", "Kresser"],
		["50 Wuerffel", "drop", "", "X:ins_post H:kresser Z:go Y:hook RB:hook", "Wuerffel"],
		["50 Fork", "drop", "", "X:mills H:corner Z:ins_corner Y:hook RB:hook", "Fork"],
		["50 Orange", "drop", "", "X:hitch H:curl Z:hitch Y:hook RB:hook", "Orange"],
		["50 Shakes", "drop", "", "X:shake H:hitch Z:shake Y:hook RB:hook", "Shakes"],
		["50 Indy", "drop", "", "X:in_15 H:cov2_post Z:ins_corner Y:hook RB:hook", "Indy"],
		["50 S-Drag", "drop", "", "X:deep_spot H:far_spot Z:drag Y:hook RB:hook", "Drag"],
		["50 Wheelies", "drop", "", "X:slant H:wheel Z:ins_corner Y:hook RB:hook", "Wheelies"],
		["50 Mills", "drop", "", "X:mills H:in_15 Z:ins_corner Y:hook RB:hook", "Mills"],
		["15 Pass Mills/I", "drop -1 RB", "", "X:mills H:in_15 Z:ins_corner RB:hook", "Mills"],
		["59", "drop", "", "X:go H:cov2_post Z:go Y:hook RB:hook", "9-Semi"],
		["59 Outhouse", "drop", "", "X:go H:out_8 Z:go Y:hook RB:hook", "Outhouse"],
		["Rip BS Steamers", "drop", "RB short 21", "X:go H:seam Z:seam RB:go Y:hook", "Steamers"],
		["Rip BS Righty", "drop", "RB short 21", "X:go H:cov2_post Z:corner RB:hitch Y:hook", "Righty"],
		["BD HB Bopper", "drop", "", "X:go H:seam Z:go Y:back_post RB:back_option", "Bopper"],
		["BS Z FB Wheelie/Devil", "drop", "", "X:hitch H:corner Z:slant Y:wheel RB:hook", "Wheelies"],
		["50 Margie", "quick", "", "X:margie LT:=screen< LG:=screen<", "Margie"],
		["50 HB Screen Lt", "drop", "", "X:go H:seam Z:go Y:=edge> RB:screen_left LT:=screen< LG:=screen< C:=screen<", "Back Screen"],
		["70 Z", "sprint -1", "", "X:out_5 H:corner Z:under", "Roll Corner"],
		["79 Z-Out", "sprint -1", "", "X:go H:out_5 Z:under", "Roll Out"],
	],
	"Regular": [
		["F13 Pass 3-Semi/Devil", "drop -1 H", "", "X:out_12 Y:cov2_post Z:out_12 H:hook", "3-Semi"],
		["14 Pass Read Special", "drop 1 RB", "", "X:curl Y:cov2_post Z:curl H:flat_right RB:hook", "Read"],
		["14 Pass Lonnie", "drop 1 RB", "", "X:curl_corner Y:drag Z:middle_post RB:hook", "Lonnie"],
		["14 Pass Lonnie Z-8", "drop 1 RB", "", "X:curl_corner Y:drag Z:ins_corner RB:hook", "Lonnie"],
		["15 Pass Graydog/Duke", "drop -1 RB", "", "X:middle_post Y:flat Z:curl_corner RB:graydog_right", "Graydog"],
		["14 Pass Mills", "drop 1 RB", "", "X:ins_corner Y:in_15 Z:ins_post RB:hook", "Mills"],
		["F12 Pass Mills Z-8/Duke", "drop 1 H", "", "X:ins_corner Y:in_15 Z:ins_corner H:hook", "Mills"],
		["F12 Pass Indy/Devil", "drop 1 H", "", "X:go Y:cov2_post Z:in_15 H:hook", "Indy"],
		["14 Pass Extra", "drop 1 RB", "", "X:middle Y:far_spot Z:ins_post RB:hook", "Extra"],
		["17 Lead Pass Shakes", "drop -1 RB", "", "X:shake Z:shake H:hook", "Shakes"],
		["Zip 14 Pass X-Drag", "drop 1 RB", "Z short 8", "X:drag Y:far_spot Z:deep_spot RB:hook", "Drag"],
		["Draw 2 Pass Y-Cross", "drop 1 RB", "", "X:go Y:kresser Z:in_15 RB:hook", "Kresser"],
		["F12 Pass Y-Wheel/Duke", "drop 1 H", "", "X:in_15 Y:wheel Z:mills H:hook", "Pattern 6"],
		["Draw 2 Pass Pattern 7", "drop 1 RB", "", "X:middle Y:wheel Z:ins_post RB:hook", "Pattern 7"],
		["F12 Pass Steamers TB Rt", "drop 1 H", "", "X:go Y:cov2_post Z:go H:hook RB:graydog_right", "Steamers"],
		["F16 Naked Pass Lt/Devil", "boot -1 RB", "", "X:go H:flat_left Y:deep_cross Z:in_15", "Naked"],
		["Zip BD HB Special/Split", "drop", "Z short 8", "X:curl_corner Y:far_spot Z:deep_spot H:cross_right RB:cross_left", "HB Special"],
	],
	"Over": [
		["15 Pass 5-Semi", "drop -1 RB", "", "X:curl Z:flat RB:hook", "5-Semi"],
		["Rip 65-Semi", "drop", "RB short 17", "X:curl Z:flat RB:curl H:hook", "5-Semi"],
		["15 Pass Read Special", "drop -1 RB", "", "X:curl Z:cov2_post H:flat_left RB:hook", "Read"],
		["15 Pass Dbl Read Special", "drop -1 RB", "", "X:curl Z:curl H:flat_left RB:hook", "Dbl Read"],
		["15 Pass Lonnie", "drop -1 RB", "", "X:curl_corner Z:flat RB:hook", "Lonnie"],
		["Draw 2 Pass Lonnie", "drop 1 RB", "", "X:curl_corner Z:flat Y:in_12 RB:hook", "Lonnie"],
		["14 Pass Graydog Y-8/Devil", "drop 1 RB", "", "X:curl_corner Z:flat Y:corner RB:graydog_left", "Graydog"],
		["Draw 2 Pass Corkers", "drop 1 RB", "", "X:hitch Z:corner Y:corner RB:hook", "Corkers"],
		["Draw 2 Pass War Eagle", "drop 1 RB", "", "X:hitch Z:corner Y:corner H:back_post RB:hook", "War Eagle"],
		["Draw 2 Pass Righty", "drop 1 RB", "", "X:go Z:cov2_post Y:corner H:hook RB:hook", "Righty"],
		["Rip BS Righty", "drop", "RB short 17", "X:go Z:cov2_post Y:corner RB:hitch H:hook", "Righty"],
		["15 Pass Z", "drop -1 RB", "", "X:hitch Z:corner RB:hook", "Corner"],
		["Rip 60 Z", "drop", "RB short 17", "X:hitch Z:corner RB:out_up H:hook", "Corner"],
		["Rip 67-Semi", "drop", "RB short 17", "X:middle Z:hitch RB:middle H:hook", "7-Semi"],
		["15 Pass Wheelies", "drop -1 RB", "", "X:slant Z:wheel RB:hook", "Wheelies"],
		["Rip BS Steamers", "drop", "RB short 17", "X:go Z:seam Y:cov2_post RB:go H:hook", "Steamers"],
		["Draw 2 Pass Wuerffel", "drop 1 RB", "", "X:ins_post Z:kresser Y:drag RB:hook", "Wuerffel"],
		["13 Blast Wuerffel/Devil", "drop -1 RB", "", "X:ins_post Z:kresser RB:hook", "Wuerffel"],
		["Draw 2 Pass Kresser", "drop 1 RB", "", "X:in_15 Z:kresser Y:flat RB:hook", "Kresser"],
		["Rip 60 Kresser", "drop", "RB short 17", "X:in_15 Z:kresser RB:go H:hook", "Kresser"],
		["15 Pass Kresser Mills", "drop -1 RB", "", "X:mills Z:kresser RB:hook", "Kresser Mills"],
		["15 Pass Kresser McGriff", "drop -1 RB", "", "X:out_up Z:kresser RB:hook", "McGriff"],
		["Draw 2 Pass Mills", "drop 1 RB", "", "X:mills Z:in_15 Y:corner RB:hook", "Mills"],
		["Rip 60 Mills", "drop", "RB short 17", "X:mills Z:in_15 RB:go H:hook", "Mills"],
		["15 Pass Fork", "drop -1 RB", "", "X:mills Z:corner RB:hook", "Fork"],
		["15 Pass Fork Special", "drop -1 RB", "", "X:mills Z:corner H:flat_left RB:hook", "Fork"],
		["14 Pass Indy/Devil", "drop 1 RB", "", "X:in_15 Z:cov2_post Y:go RB:hook", "Indy"],
		["Zip F17 Naked Rt/Devil", "boot 1 RB", "Z short -6.5", "X:deep_spot Z:near_spot Y:deep_cross H:flat_right", "Naked"],
	],
	"Flex": [
		["90", "quick", "", "X:hitch Y:hitch Z:hitch", "90"],
		["55/Split", "drop", "", "X:curl Y:flat Z:curl H:hook RB:hook", "5-Semi"],
		["14 Pass 5-Semi", "drop 1 RB", "", "X:curl Y:flat Z:curl RB:hook", "5-Semi"],
		["14 Pass Read Special", "drop 1 RB", "", "X:curl Y:cov2_post Z:curl H:flat_right RB:hook", "Read"],
		["14 Pass Dbl Read Special", "drop 1 RB", "", "X:curl Y:curl Z:curl H:flat_right RB:hook", "Dbl Read"],
		["Draw 2 Pass Pattern 7", "drop 1 RB", "", "X:middle Y:wheel Z:ins_post RB:hook", "Pattern 7"],
		["F12 Pass Y-Wheelie/Devil", "drop 1 H", "", "X:curl Y:wheel Z:slant H:hook", "Wheelies"],
		["50 Fake Texas FB Screen", "drop", "", "H:screen_left RB:swing_right LT:=screen< LG:=screen< C:=screen<", "Back Screen"],
	],
}

## What each pattern is trying to do.
const CONCEPTS := {
	"90": "Everybody hitches at five yards. Take one step and throw to whoever is given the most room.",
	"92": "Everybody slants. Throw it off one step, behind the first linebacker to move.",
	"97": "Slants with a hitch beside them. If the man in the flat sits on the hitch, throw the slant behind him.",
	"99": "The widest men run deep and the inside men slant under them.",
	"Quick Steamers": "Hitches outside, with the inside men running straight up the field to clear the way.",
	"3-Semi": "Deep outs at twelve yards. Let it go before he turns.",
	"5-Semi": "A curl with a man in the flat beside it. Read the defender between them and throw behind him.",
	"6-Semi": "Two square ins at twelve, with a deep man in the middle to hold the safeties.",
	"7-Semi": "The widest men break in behind the linebackers, over a hitch that keeps them close.",
	"9-Semi": "Go routes outside. The slot bends to the middle if two safeties split wide.",
	"Read": "Curls outside and a flat route, with a man bending to the deep middle when the safeties leave it open.",
	"Dbl Read": "Two curls on one side with a man in the flat. It takes three defenders to cover them.",
	"Lonnie": "The route changes with the coverage: a curl or in against three deep, a corner or post against two.",
	"Righty": "A corner route over a hitch on one side, and a deep man bending into the middle.",
	"Shakes": "He shows the out, then breaks back in behind the man who jumps it.",
	"Orange": "The inside man curls at twelve, with a shorter route outside him.",
	"Steamers": "Everybody goes deep. Find the safety who has two men to cover and throw to the other one.",
	"Wheelies": "The slant takes the corner inside, and the wheel goes up the sideline behind it.",
	"Outhouse": "Go routes clear out the corners for the outs underneath.",
	"Corkers": "A corner route over a hitch on both sides. Read the corner: if he sits, throw over him.",
	"Corner": "A corner route over a hitch. Read the corner: if he sits, throw over him.",
	"Bopper": "Everybody clears out deep, and the back goes either way at five yards, whichever is open.",
	"Margie": "The wide man steps back behind the line for a quick screen while the others block for him.",
	"Fake Margie": "It looks like the wide screen, and the inside men turn up the sideline past the defenders who come for it.",
	"Back Screen": "The rush is let through and the ball goes to the back, with linemen out in front of him.",
	"Middle Screen": "Four men run deep and the back slips out over the middle behind his linemen.",
	"Kresser": "The slot crosses the whole field deep, with a square in behind him. Hit him as he clears the linebackers.",
	"Kresser Mills": "The slot crosses deep. If a safety comes up for him, the post is behind that safety.",
	"McGriff": "An out and up, for the corner who has started to jump the out.",
	"Wuerffel": "The slot crosses deep under a post. The free safety cannot take them both.",
	"Two-Man Cross": "Two men, crossing deep: one runs a post and the other comes across underneath it. Everybody else blocks.",
	"Fork": "A post inside a corner route. The deep defender has to choose one of them.",
	"Mills": "A post over a square in at fifteen. If the safety takes the in, throw the post over his head.",
	"Indy": "A square in at fifteen, with a man running deep inside it to take the safety away.",
	"Biddle": "A post and a man breaking in from the other side, with a wheel up the sideline underneath them.",
	"Pattern 6": "A post on one side with a square in from the other, and a wide open middle between them.",
	"Pattern 7": "One man breaks in and another runs the post behind him, with a wheel up the sideline.",
	"Extra": "One man breaks in and the other runs the post over him. Throw off the free safety.",
	"Y-7": "The inside man bends into the deep middle while the others pull the safeties away from it.",
	"Drag": "Men cross underneath from both sides, at different depths. Hit the one who comes free.",
	"Stay": "The wide man stops where he is and the ball goes to him at once, or deep if they come up.",
	"Graydog": "The back slips out into the flat away from the fake, where nobody has stayed at home.",
	"War Eagle": "The corner routes pull the safeties wide, and the fullback goes up the middle between them.",
	"HB Special": "The backs cross into the flats while the receivers settle at three depths behind them.",
	"Roll Corner": "Roll out with a corner route and a shorter one on that side. Throw short if the corner drops back.",
	"Roll Out": "Roll out. The wide man clears the corner off and the slot breaks out under him.",
	"Throwback": "Roll one way, and look back for the post on the other side if the defense chases you.",
	"Naked": "A bootleg with nobody blocking on that side. Receivers come across with you at three depths.",
}


static func plays() -> Array[PlayData]:
	var out: Array[PlayData] = []
	for formation: String in PLAYS:
		for row: Array in PLAYS[formation]:
			out.append(_make(formation, row))
	return out


static func _make(formation: String, row: Array) -> PlayData:
	var name: String = (row[0] as String).get_slice("/", 0)
	var shift: String = (row[0] as String).trim_prefix(name).trim_prefix("/")
	var at := _positions(formation, shift)
	var p := ActionPass.build_any(name, formation, at, _spec(formation, at, row))
	p.id = PREFIX + (formation + "." + name).to_lower().replace(" ", "_")
	p.blurb = CONCEPTS[row[4]] + _fake_words(p.spec["pass"])
	return p


static func _positions(formation: String, shift: String) -> Dictionary:
	var at := Formations.florida(formation)
	if shift == "Tight":
		at["Y"] = Vector2(TIGHT_X, Formations.OFF_Y)
	elif shift != "":
		at[_fullback(formation)] = SHIFTS[shift][0]
		at["RB"] = SHIFTS[shift][1]
	return at


## Slot has its receivers where the others have H, so Y is the second back.
static func _fullback(formation: String) -> String:
	return "Y" if formation == "Slot" else "H"


static func _spec(formation: String, at: Dictionary, row: Array) -> Dictionary:
	var w: PackedStringArray = (row[1] as String).split(" ")
	var line := "fan" if w[0] == "fan" else "cup"
	var spec := {
		"pass": {
			"action": "drop" if w[0] == "fan" else w[0],
			"way": int(w[1]) if w.size() > 1 else 1,
			"fake": w[2] if w.size() > 2 else "",
		},
		"routes": {}, "fakes": {}, "blocks": {}, "motion": _motion(row[2]),
	}
	for role: String in FC.OL_ROLES:
		spec["blocks"][role] = {"block": line, "way": 0}
	for one: String in (row[3] as String).split(" ", false):
		var role := one.get_slice(":", 0)
		var job := one.get_slice(":", 1)
		if job.begins_with("="):
			var way := -1 if job.ends_with("<") else (1 if job.ends_with(">") else 0)
			spec["blocks"][role] = {"block": job.trim_prefix("=").trim_suffix("<").trim_suffix(">"), "way": way}
		elif job == "hook":
			spec["routes"][role] = "hook_right" if _hook_side(formation, role, spec["routes"]) > 0 else "hook_left"
		else:
			spec["routes"][role] = job
	for role: String in Formations.ELIGIBLE:
		if not spec["routes"].has(role) and not spec["blocks"].has(role):
			spec["blocks"][role] = _usual_block(role, at, spec)
	return spec


## With both backs slipping out, the fullback goes left and the halfback right.
static func _hook_side(formation: String, role: String, routes: Dictionary) -> int:
	if role != "RB":
		return -1
	return 1 if String(routes.get(_fullback(formation), "")) == "hook_left" else HOOK[formation]


## What a man does who is not sent anywhere: a back takes the edge the tight
## end does not, and a wide man blocks whoever is over him.
static func _usual_block(role: String, at: Dictionary, spec: Dictionary) -> Dictionary:
	if ActionPass.in_backfield(role, at):
		var x: float = (at[role] as Vector2).x
		var way := signf(x)
		if way == 0.0:
			var end_blocks: bool = RouteLibrary.is_attached("Y", at) and not spec["routes"].has("Y")
			way = -1.0 if end_blocks else 1.0
			if role == "RB" and spec["blocks"].has("H") and ActionPass.in_backfield("H", at):
				way = -signf(float(spec["blocks"]["H"]["way"]))
		return {"block": "edge", "way": int(way)}
	if RouteLibrary.is_attached(role, at):
		return {"block": "edge", "way": 0}
	return {"block": "stalk", "way": 0}


static func _motion(text: String) -> Dictionary:
	if text == "":
		return {}
	var w := text.split(" ")
	var out := {"role": w[0], "kind": w[1]}
	if w.size() > 2:
		out["x"] = float(w[2])
	return out


static func _fake_words(how: Dictionary) -> String:
	if how["fake"] == "":
		return ""
	var who := "halfback" if how["fake"] == "RB" else "fullback"
	return " It starts with a fake to the %s." % who
