class_name PlayerLook
extends RefCounted
## What one man looks like and how he carries himself: his face, his build, his
## hair, his marks, what he wears and his demeanor. Nothing here changes how he
## plays; that is his ratings' business.
##
## Every item is listed once, in DIALS, CHOICES or COLOURS, and the creator
## screen, the YAML files, the saved games and the drawing all go by these
## lists. A man nobody has touched looks the way default_for() makes him, which
## goes by who he is and so never changes.

## id, group, title, lowest, highest, usual, what it does.
const DIALS := [
	["height", "body", "Height", 64, 83, 74, "How tall he stands, in inches"],
	["weight", "body", "Weight", 140, 400, 215, "What he weighs, in pounds"],
	["muscle", "body", "Muscle", -100, 100, 0, "Whether the weight sits on his arms and shoulders or round his middle"],
	["neck", "body", "Neck", -100, 100, 0, "How thick his neck is"],
	["shoulders", "body", "Shoulders", -100, 100, 0, "How broad he is across the shoulders"],
	["chest", "body", "Chest", -100, 100, 0, "How deep his chest is"],
	["belly", "body", "Belly", -100, 100, 0, "How far his stomach comes out"],
	["waist", "body", "Waist", -100, 100, 0, "How wide he is at the belt"],
	["hips", "body", "Hips", -100, 100, 0, "How wide he is below the belt"],
	["upper_arms", "body", "Upper arms", -100, 100, 0, "How thick his arms are above the elbow"],
	["forearms", "body", "Forearms", -100, 100, 0, "How thick his arms are below the elbow"],
	["hands", "body", "Hands", -100, 100, 0, "How big his hands are"],
	["thighs", "body", "Thighs", -100, 100, 0, "How thick his legs are above the knee"],
	["calves", "body", "Calves", -100, 100, 0, "How thick his legs are below the knee"],
	["feet", "body", "Feet", -100, 100, 0, "What size of boot he takes"],
	["head_size", "body", "Head size", -100, 100, 0, "How big his head is for the rest of him"],

	["head_width", "head", "Head width", -100, 100, 0, "The whole head, narrower or wider"],
	["head_length", "head", "Head length", -100, 100, 0, "The whole head, shorter or longer"],
	["head_depth", "head", "Head depth", -100, 100, 0, "How far back the skull goes"],
	["forehead_height", "head", "Forehead height", -100, 100, 0, "How tall his forehead is"],
	["forehead_slope", "head", "Forehead slope", -100, 100, 0, "Upright, or sloping back"],
	["face_width", "head", "Face width", -100, 100, 0, "How wide he is across the cheeks"],
	["temples", "head", "Temples", -100, 100, 0, "Hollow or full at the temples"],
	["cheekbone_height", "head", "Cheekbone height", -100, 100, 0, "How high his cheekbones sit"],
	["cheekbone_width", "head", "Cheekbones", -100, 100, 0, "How far his cheekbones stand out"],
	["cheek_fullness", "head", "Cheek fullness", -100, 100, 0, "Hollow or full in the cheeks"],
	["jaw_width", "head", "Jaw width", -100, 100, 0, "How wide his jaw is"],
	["jaw_square", "head", "Jaw corners", -100, 100, 0, "A round jaw or a square one"],
	["jaw_height", "head", "Jaw line", -100, 100, 0, "How high the corner of the jaw sits"],
	["chin_width", "head", "Chin width", -100, 100, 0, "A pointed chin or a broad one"],
	["chin_length", "head", "Chin length", -100, 100, 0, "How far down his chin comes"],
	["chin_forward", "head", "Chin forward", -100, 100, 0, "A chin that goes back or juts out"],
	["chin_cleft", "head", "Chin cleft", 0, 100, 0, "A dimple in the chin"],
	["double_chin", "head", "Under the chin", -100, 100, 0, "Tight or full under the jaw"],
	["crook", "head", "Lopsidedness", -100, 100, 0, "No face is the same on both sides"],

	["eye_size", "eyes", "Size", -100, 100, 0, "The whole eye, smaller or bigger"],
	["eye_width", "eyes", "Width", -100, 100, 0, "How long the eye is from corner to corner"],
	["eye_height", "eyes", "Position", -100, 100, 0, "How high in the face his eyes sit"],
	["eye_spacing", "eyes", "Spacing", -100, 100, 0, "Close together or far apart"],
	["eye_depth", "eyes", "Depth", -100, 100, 0, "Deep set, or forward in the face"],
	["eye_tilt", "eyes", "Tilt", -100, 100, 0, "Outer corners down or up"],
	["eye_open", "eyes", "Openness", -100, 100, 0, "How wide open he keeps them"],
	["lid_fold", "eyes", "Lid fold", -100, 100, 0, "How much of the upper lid shows"],
	["eye_bags", "eyes", "Bags", -100, 100, -20, "Puffiness and shadow under the eyes"],
	["iris_size", "eyes", "Iris size", -100, 100, 0, "How big the coloured part is"],

	["brow_ridge", "brows", "Brow bone", -100, 100, 0, "How heavy the bone is over his eyes"],
	["brow_height", "brows", "Height", -100, 100, 0, "How far above the eyes his brows are"],
	["brow_tilt", "brows", "Tilt", -100, 100, 0, "Inner ends up or down"],
	["brow_thickness", "brows", "Thickness", -100, 100, 0, "How thick his brows are"],
	["brow_spacing", "brows", "Spacing", -100, 100, 0, "Nearly meeting, or well apart"],
	["brow_length", "brows", "Length", -100, 100, 0, "How far out they run"],

	["nose_length", "nose", "Length", -100, 100, 0, "How far down the nose comes"],
	["nose_width", "nose", "Width", -100, 100, 0, "How wide it is at the nostrils"],
	["nose_bridge_width", "nose", "Bridge width", -100, 100, 0, "How wide it is between the eyes"],
	["nose_bridge_height", "nose", "Bridge height", -100, 100, 0, "How high the bridge stands"],
	["nose_forward", "nose", "Projection", -100, 100, 0, "How far the nose stands out"],
	["nose_hump", "nose", "Hump", -100, 100, 0, "A dip in the bridge, or a hump"],
	["nose_tip_size", "nose", "Tip size", -100, 100, 0, "A fine tip or a round one"],
	["nose_tip_lift", "nose", "Tip angle", -100, 100, 0, "Turned down or turned up"],
	["nose_crooked", "nose", "Break", -100, 100, 0, "Which way it was knocked, and how far"],
	["nostril_size", "nose", "Nostrils", -100, 100, 0, "How big the nostrils are"],

	["mouth_width", "mouth", "Width", -100, 100, 0, "How wide his mouth is"],
	["mouth_height", "mouth", "Position", -100, 100, 0, "How high in the face it sits"],
	["upper_lip", "mouth", "Upper lip", -100, 100, 0, "How full the upper lip is"],
	["lower_lip", "mouth", "Lower lip", -100, 100, 0, "How full the lower lip is"],
	["lip_forward", "mouth", "Lips forward", -100, 100, 0, "How far the lips stand out"],
	["cupids_bow", "mouth", "Lip shape", -100, 100, 0, "A straight upper lip or a peaked one"],
	["mouth_corners", "mouth", "Corners", -100, 100, 0, "Corners down or up when his face is at rest"],
	["philtrum", "mouth", "Lip groove", -100, 100, 0, "How deep the groove is under the nose"],

	["ear_size", "ears", "Size", -100, 100, 0, "How big his ears are"],
	["ear_out", "ears", "Sticking out", -100, 100, 0, "Flat to the head, or standing out from it"],
	["ear_height", "ears", "Position", -100, 100, 0, "How high they sit"],
	["ear_lobes", "ears", "Lobes", -100, 100, 0, "How long the lobes are"],

	["age_lines", "skin", "Lines", 0, 100, 15, "Lines on the forehead, by the eyes and by the mouth"],
	["pores", "skin", "Roughness", 0, 100, 35, "Smooth skin or rough"],
	["freckles", "skin", "Freckles", 0, 100, 0, "How freckled he is"],
	["blush", "skin", "Colour in the cheeks", 0, 100, 30, "How red his cheeks, nose and ears are"],
	["blemishes", "skin", "Blemishes", 0, 100, 5, "Spots and uneven patches"],
	["vitiligo", "skin", "Vitiligo", 0, 100, 0, "Patches of skin without colour"],
	["shine", "skin", "Sweat", 0, 100, 30, "How much his skin shines"],

	["hair_length", "hair", "Length", 0, 100, 50, "How long it is, for the style"],
	["hairline", "hair", "Hairline", -100, 100, 0, "Low on the forehead, or going back"],
	["hair_grey", "hair", "Grey", 0, 100, 0, "How much of it has gone grey"],
	["hair_messy", "hair", "Loose ends", 0, 100, 25, "Neat, or not"],
	["beard_length", "beard", "Length", 0, 100, 35, "How long it is, for the style"],
	["beard_density", "beard", "Thickness", 0, 100, 75, "Patchy or full"],
	["beard_grey", "beard", "Grey", 0, 100, 0, "How much of it has gone grey"],

	["cheer", "demeanor", "Cheer", -100, 100, 0, "Grim, or about to laugh"],
	["intensity", "demeanor", "Intensity", 0, 100, 35, "How hard he stares at the man across from him"],
	["swagger", "demeanor", "Swagger", -100, 100, 0, "Head down, or chest out and chin up"],
	["composure", "demeanor", "Composure", 0, 100, 60, "Eyes that dart about, or never move"],
	["energy", "demeanor", "Energy", 0, 100, 40, "Whether he can stand still between plays"],
]

## The dials the shader is handed, in the order it knows them (see
## head.gdshaderinc). Each is sent as -1 to 1, or 0 to 1 if it starts at 0.
const FACE := [
	"head_width", "head_length", "head_depth", "forehead_height", "forehead_slope", "face_width", "temples",
	"cheekbone_height", "cheekbone_width", "cheek_fullness",
	"jaw_width", "jaw_square", "jaw_height", "chin_width", "chin_length", "chin_forward", "chin_cleft", "double_chin", "crook",
	"eye_size", "eye_width", "eye_height", "eye_spacing", "eye_depth", "eye_tilt", "eye_open", "lid_fold", "eye_bags", "iris_size",
	"brow_ridge", "brow_height", "brow_tilt", "brow_thickness", "brow_spacing", "brow_length",
	"nose_length", "nose_width", "nose_bridge_width", "nose_bridge_height", "nose_forward", "nose_hump",
	"nose_tip_size", "nose_tip_lift", "nose_crooked", "nostril_size",
	"mouth_width", "mouth_height", "upper_lip", "lower_lip", "lip_forward", "cupids_bow", "mouth_corners", "philtrum",
	"ear_size", "ear_out", "ear_height", "ear_lobes",
	"age_lines", "pores", "freckles", "blush", "blemishes", "vitiligo", "shine",
	"hair_length", "hairline", "hair_grey", "hair_messy", "beard_length", "beard_density", "beard_grey", "neck",
]

## id, group, title, what there is to choose from (the first is the usual), says.
const CHOICES := [
	["brow_style", "brows", "Style", ["natural", "straight", "arched", "bushy", "slit"], "The shape of his eyebrows"],
	["scar", "skin", "Scar", ["none", "left brow", "right brow", "left cheek", "right cheek", "lip", "chin", "nose"], "Where he has been cut"],
	["mole", "skin", "Mole", ["none", "left cheek", "right cheek", "lip", "chin", "brow"], "Where he has a mole"],
	["hair_style", "hair", "Style", ["buzz cut", "shaved", "crew cut", "fade", "short curls", "waves", "afro", "flat top",
		"mohawk", "swept back", "cornrows", "locs", "braids", "long", "ponytail", "bun", "receding", "bald on top",
		"low taper fade", "high fade", "skin fade", "burst fade", "curly fade", "tapered afro", "textured crop", "french crop", "caesar", "ivy league",
		"side part", "comb over", "slick back", "pompadour", "quiff", "undercut", "faux hawk", "spiky", "messy", "curtains", "bowl cut",
		"mullet", "curly mullet", "shag", "shoulder length", "man bun"], "How he wears his hair"],
	["beard_style", "beard", "Style", ["none", "stubble", "moustache", "handlebar", "soul patch", "goatee", "circle beard",
		"chin strap", "sideburns", "short beard", "full beard", "long beard"], "What he grows on his face"],
	["left_arm_ink", "ink", "Left arm", ["none", "band", "stripes", "waves", "flames", "scales", "stars", "vines", "full sleeve"], "The tattoo on his left arm"],
	["right_arm_ink", "ink", "Right arm", ["none", "band", "stripes", "waves", "flames", "scales", "stars", "vines", "full sleeve"], "The tattoo on his right arm"],
	["neck_ink", "ink", "Neck", ["none", "stripes", "waves", "flames", "stars", "vines"], "The tattoo on his neck"],
	["face_ink", "ink", "Face", ["none", "cheek star", "brow line", "chin lines", "temple waves"], "The tattoo on his face"],
	["mask_style", "gear", "Face mask", ["standard", "open", "two bars", "cage", "bull cage"], "The bars on his helmet"],
	["visor", "gear", "Visor", ["none", "clear", "smoke", "gold", "blue"], "A shield over his eyes"],
	["eye_black", "gear", "Eye black", ["none", "strips", "smears", "war paint"], "What he puts under his eyes for the glare"],
	["nose_strip", "gear", "Nose strip", ["none", "white", "dark"], "A strip across the bridge of his nose"],
	["headband", "gear", "Headband", ["none", "white", "dark", "team"], "Seen when his helmet is off"],
	["mouthguard", "gear", "Mouthguard", ["none", "white", "dark", "team"], "Seen when his mouth is open"],
	["gloves", "gear", "Gloves", ["white", "dark", "team", "none"], "What he wears on his hands"],
	["left_sleeve", "gear", "Left sleeve", ["bare", "white", "dark", "team"], "What he wears on his left arm"],
	["right_sleeve", "gear", "Right sleeve", ["bare", "white", "dark", "team"], "What he wears on his right arm"],
	["wristbands", "gear", "Wristbands", ["none", "white", "dark", "team"], "Bands above his gloves"],
	["shoes", "gear", "Boots", ["dark", "white", "team"], "The colour of his boots"],
	["towel", "gear", "Towel", ["none", "white", "team"], "A towel hanging from his belt"],
	["temperament", "demeanor", "Temperament", ["even", "calm", "fierce", "cocky", "cheerful", "grim", "nervous", "weary", "stone-faced"],
		"Sets the dials below; move them afterwards as you like"],
	["stance", "demeanor", "Standing about", ["easy", "hands on hips", "arms folded", "bouncing"], "What he does between plays"],
	["celebration", "demeanor", "Celebration", ["jump", "flex", "arms wide", "point up", "dance", "nod"], "What he does when it comes off"],
]

## id, group, title, usual, says. An empty colour means it goes by the team.
const COLOURS := [
	["skin_colour", "skin", "Skin", "a8714c", "The colour of his skin"],
	["eye_colour", "eyes", "Iris", "4a2f1b", "The colour of his eyes"],
	["brow_colour", "brows", "Colour", "1c1411", "The colour of his eyebrows"],
	["lip_colour", "mouth", "Colour", "8f5146", "The colour of his lips"],
	["hair_colour", "hair", "Colour", "1c1411", "The colour of his hair"],
	["hair_tips", "hair", "Tips", "1c1411", "The colour of the ends"],
	["beard_colour", "beard", "Colour", "1c1411", "The colour of his beard"],
	["ink_colour", "ink", "Ink", "18222b", "The colour of his tattoos"],
	["mask_colour", "gear", "Mask colour", "292a2e", "The colour of the bars on his helmet"],
]

const GROUPS := {
	"body": "Body", "head": "Head and jaw", "eyes": "Eyes", "brows": "Eyebrows", "nose": "Nose", "mouth": "Mouth",
	"ears": "Ears", "skin": "Skin", "hair": "Hair", "beard": "Facial hair", "ink": "Tattoos", "gear": "Gear", "demeanor": "Demeanor",
}

## Colours to pick from in the creator; any other can be typed.
const SKINS := ["fbe0cc", "f3cfb3", "e8b893", "d9a27a", "c68a62", "b07650", "98623f", "835233", "6d4229", "593420", "452718", "331c12"]
const HAIRS := ["0f0c0b", "1c1411", "33211a", "4d3022", "6b452c", "8a6038", "b08a50", "d3b377", "e8d6a8", "8c3b1c", "b4532a", "8e8e90", "d8d8d8", "2456a8", "a32020", "2d7a3e"]
const IRISES := ["2b1a10", "4a2f1b", "6b4524", "8a6a34", "7a7a3c", "4f6b3c", "5c7f86", "4a78a8", "7ea3c4", "7d858c"]
const LIPS := ["d98a7e", "c4766a", "b0655a", "9c574c", "8f5146", "7a4238", "65352e", "522a26"]
const INKS := ["18222b", "101010", "1f3f5c", "5c1f22", "1f4f34", "e8e4da"]
const MASKS := ["292a2e", "101012", "8f9296", "eceef0", "9c1c24", "1c3f8c", "1c6b3a", "e0a820"]

const TEMPERS := {
	"even": {"cheer": 0, "intensity": 35, "swagger": 0, "composure": 60, "energy": 40},
	"calm": {"cheer": 15, "intensity": 10, "swagger": 5, "composure": 95, "energy": 10},
	"fierce": {"cheer": -45, "intensity": 100, "swagger": 45, "composure": 70, "energy": 85},
	"cocky": {"cheer": 45, "intensity": 30, "swagger": 100, "composure": 80, "energy": 60},
	"cheerful": {"cheer": 90, "intensity": 0, "swagger": 25, "composure": 60, "energy": 75},
	"grim": {"cheer": -80, "intensity": 60, "swagger": -5, "composure": 85, "energy": 20},
	"nervous": {"cheer": -15, "intensity": 0, "swagger": -60, "composure": 5, "energy": 90},
	"weary": {"cheer": -30, "intensity": 0, "swagger": -80, "composure": 65, "energy": 0},
	"stone-faced": {"cheer": 0, "intensity": 55, "swagger": 15, "composure": 100, "energy": 0},
}

## Inches, spread, BMI, spread: what men who play there tend to be.
const BUILDS := {
	"QB": [75.0, 1.3, 27.6, 0.9], "RB": [70.5, 1.2, 30.2, 1.1], "FB": [72.0, 0.9, 32.5, 1.0], "WR": [72.8, 1.8, 26.4, 0.9],
	"SLOT": [70.6, 1.0, 26.4, 0.9], "TE": [76.6, 1.0, 30.4, 0.9], "OL": [77.0, 1.2, 37.4, 1.3], "DE": [76.0, 1.1, 33.6, 1.4],
	"DT": [75.0, 1.1, 38.3, 1.6], "LB": [73.6, 1.1, 30.6, 1.0], "CB": [71.0, 1.1, 26.4, 0.8], "S": [72.2, 1.1, 27.6, 0.8],
	"K": [72.0, 1.4, 26.0, 1.2],
}
const PLACES := {"OT": "OL", "OG": "OL", "C": "OL", "WR": "WR", "TE": "TE", "DE": "DE", "DT": "DT", "LB": "LB", "CB": "CB", "S": "S"}

const LIGHTEST_BMI := 18.0
const HEAVIEST_BMI := 48.0

var values := {}


static var _by_id := {}


## The DIALS, CHOICES or COLOURS entry of that name, with what kind it is in
## front, or [].
static func entry(id: String) -> Array:
	if _by_id.is_empty():
		var found := {}
		for d: Array in DIALS:
			found[d[0]] = ["dial", d]
		for c: Array in CHOICES:
			found[c[0]] = ["choice", c]
		for c: Array in COLOURS:
			found[c[0]] = ["colour", c]
		_by_id = found
	return _by_id.get(id, [])


## Every id in a group, in the order they are listed: choices, colours, dials.
static func ids(group: String) -> Array[String]:
	var out: Array[String] = []
	for list: Array in [CHOICES, COLOURS, DIALS]:
		for e: Array in list:
			if e[1] == group:
				out.append(e[0])
	return out


static func usual(id: String) -> Variant:
	var e := entry(id)
	match e[0]:
		"dial":
			return e[1][5]
		"choice":
			return e[1][3][0]
	return Color(e[1][3])


func _init() -> void:
	for d: Array in DIALS:
		values[d[0]] = d[5]
	for c: Array in CHOICES:
		values[c[0]] = c[3][0]
	for c: Array in COLOURS:
		values[c[0]] = Color(c[3])


func copy() -> PlayerLook:
	var l := PlayerLook.new()
	l.values = values.duplicate()
	return l


func same_as(other: PlayerLook) -> bool:
	return other != null and to_dict() == other.to_dict()


## Sets one item, held to what it can be. Returns false if there is no such
## item or the value makes no sense for it.
func put(id: String, value: Variant) -> bool:
	var e := entry(id)
	if e.is_empty():
		return false
	match e[0]:
		"dial":
			if not (value is int or value is float) or not is_finite(float(value)):
				return false
			values[id] = clampi(roundi(clampf(float(value), -1000.0, 1000.0)), e[1][3], e[1][4])
			if id == "height" or id == "weight":
				_hold_weight()
		"choice":
			if not value is String or not value in e[1][3]:
				return false
			values[id] = value
			if id == "temperament":
				values.merge(TEMPERS[value], true)
		"colour":
			if value is String:
				if not Color.html_is_valid(value):
					return false
				value = Color.html(value)
			if not value is Color:
				return false
			var c: Color = value
			values[id] = Color.html(c.to_html(false))
	return true


func dial(id: String) -> int:
	return values[id]


## A dial as the drawing wants it: -1 to 1, or 0 to 1.
func part(id: String) -> float:
	return float(values[id]) / 100.0


func choice(id: String) -> String:
	return values[id]


## Where in its list the choice is.
func pick(id: String) -> int:
	return (entry(id)[1][3] as Array).find(values[id])


func colour(id: String) -> Color:
	return values[id]


# ----------------------------------------------------------------- build ---

func bmi() -> float:
	return bmi_of(values["height"], values["weight"])


static func bmi_of(inches: float, pounds: float) -> float:
	return pounds * 703.07 / (inches * inches)


static func weight_for(inches: float, p_bmi: float) -> float:
	return p_bmi * inches * inches / 703.07


## Height, weight and BMI are one thing seen three ways. Setting the BMI moves
## the weight.
func set_bmi(to: float) -> void:
	put("weight", weight_for(values["height"], clampf(to, LIGHTEST_BMI, HEAVIEST_BMI)))


## The weights a man of his height can be.
func weights() -> Array[int]:
	var h: int = values["height"]
	return [maxi(140, ceili(weight_for(h, LIGHTEST_BMI))), mini(400, floori(weight_for(h, HEAVIEST_BMI)))]


func _hold_weight() -> void:
	var w := weights()
	values["weight"] = clampi(values["weight"], w[0], w[1])


static func height_text(inches: int) -> String:
	@warning_ignore("integer_division")
	return "%d'%d\"" % [inches / 12, inches % 12]


## How thick each part of him is, 1 being a man of ordinary build. "w" is how
## far out his shoulders are and "hip_w" his hips.
func build() -> Dictionary:
	# Weight goes with the square of thickness once height is taken out.
	var b := sqrt(bmi() / 27.0)
	var m := part("muscle") * 0.09
	return {
		"w": lerpf(1.0, b, 0.85) * (1.0 + part("shoulders") * 0.12 + m * 0.5),
		"chest": b * (1.0 + part("chest") * 0.14 + m * 0.6),
		"belly": b * (1.0 + part("belly") * 0.22 - m + maxf(b - 1.08, 0.0) * 0.7),
		"waist": b * (1.0 + part("waist") * 0.14 - m * 0.7),
		"hip_w": lerpf(1.0, b, 0.85) * (1.0 + part("hips") * 0.12),
		"upper_arm": b * (1.0 + part("upper_arms") * 0.20 + m),
		"forearm": lerpf(1.0, b, 0.7) * (1.0 + part("forearms") * 0.20 + m * 0.6),
		"hand": lerpf(1.0, b, 0.25) * (1.0 + part("hands") * 0.13),
		"thigh": b * (1.0 + part("thighs") * 0.18 + m * 0.3),
		"shin": lerpf(1.0, b, 0.75) * (1.0 + part("calves") * 0.20 + m * 0.3),
		"foot": lerpf(1.0, b, 0.2) * (1.0 + part("feet") * 0.12),
		"neck": lerpf(1.0, b, 0.6) * (1.0 + part("neck") * 0.16 + m * 0.5),
		"head": 1.0 + part("head_size") * 0.05,
	}


# -------------------------------------------------------- who he is by default ---

static func default_for(p: PlayerData) -> PlayerLook:
	var rng := RandomNumberGenerator.new()
	rng.seed = Ratings.stream_seed([p.id, p.full_name, "look"])
	return random(rng, p.pos, p.number, p.skin, p.age)


## A man off the street. `skin` is one of the four tones a player is given, or
## -1 for any.
static func random(rng: RandomNumberGenerator, pos: String = "QB", number: int = 0, skin: int = -1, age: int = 25) -> PlayerLook:
	var l := PlayerLook.new()
	# What the years do comes from dice of its own, so that a man who has a
	# birthday goes grey without turning into someone else.
	var years := RandomNumberGenerator.new()
	years.seed = rng.randi()
	var b: Array = BUILDS[PLACES.get(pos, Teams.ROLE_ARCH.get(pos, "QB"))]
	l.put("height", rng.randfn(b[0], b[1]))
	l.set_bmi(rng.randfn(b[2], b[3]))
	for d: Array in DIALS:
		var id: String = d[0]
		if d[1] in ["head", "eyes", "brows", "nose", "mouth", "ears"]:
			var mid: float = d[5]
			l.put(id, mid + clampf(rng.randfn(0.0, 32.0), -75.0, 75.0) if d[3] < 0 else maxf(rng.randfn(-25.0, 40.0), 0.0))
		elif d[1] == "body" and d[3] == -100:
			l.put(id, clampf(rng.randfn(0.0, 22.0), -55.0, 55.0))
	l.put("crook", rng.randfn(0.0, 28.0))
	l.put("nose_crooked", rng.randfn(0.0, 22.0))

	if skin < 0:
		skin = rng.randi() % 4
	var tone: float = [2.0, 5.0, 7.5, 9.5][skin % 4] + rng.randf_range(-1.4, 1.4)
	var at := clampi(floori(tone), 0, SKINS.size() - 2)
	l.put("skin_colour", Color(SKINS[at]).lerp(Color(SKINS[at + 1]), tone - floorf(tone)))
	l.put("lip_colour", Color(LIPS[clampi(roundi(tone * 0.7 + rng.randf_range(-0.7, 0.7)), 0, LIPS.size() - 1)]))
	var dark := tone > 6.0
	var hair := clampi(absi(roundi(rng.randfn(0.0, 0.9 if dark else 2.6))), 0, 3 if dark else 7)
	if not dark and rng.randf() < 0.06:
		hair = 9
	l.put("hair_colour", HAIRS[hair])
	l.put("hair_tips", HAIRS[rng.randi_range(5, 8)] if rng.randf() < 0.08 else HAIRS[hair])
	l.put("brow_colour", Color(HAIRS[hair]).darkened(0.25))
	l.put("beard_colour", Color(HAIRS[hair]).darkened(0.1))
	l.put("eye_colour", IRISES[clampi(absi(roundi(rng.randfn(0.0, 0.8 if dark else 3.5))), 0, 9)])
	# Mostly short cuts, now and then something longer; locs and rows are two of
	# many here, not the usual thing.
	var heads := ["buzz cut", "crew cut", "crew cut", "fade", "low taper fade", "low taper fade", "low taper fade", "high fade", "skin fade", "side part",
			"comb over", "textured crop", "textured crop", "french crop", "caesar", "ivy league", "quiff", "slick back", "undercut", "faux hawk", "spiky", "messy",
			"curtains", "short curls", "curly fade", "swept back", "mullet", "mullet", "curly mullet", "shag", "shoulder length", "long", "man bun", "shaved"]
	if dark:
		heads = ["buzz cut", "buzz cut", "fade", "fade", "low taper fade", "low taper fade", "low taper fade", "high fade", "high fade", "skin fade", "burst fade",
				"burst fade", "waves", "waves", "waves", "curly fade", "curly fade", "short curls", "short curls", "tapered afro", "tapered afro", "afro", "flat top",
				"crew cut", "caesar", "curly mullet", "mohawk", "shaved", "shaved", "locs", "cornrows", "braids"]
	l.put("hair_style", heads[rng.randi() % heads.size()])
	if years.randf() < 0.3 and age >= 31:
		l.put("hair_style", ["receding", "shaved", "bald on top"][years.randi() % 3])
	l.put("hair_length", rng.randf_range(20, 80))
	l.put("hairline", rng.randfn((age - 26) * 3.0, 20.0))
	l.put("hair_messy", rng.randf_range(5, 60))
	var beards := ["none", "none", "stubble", "stubble", "moustache", "goatee", "circle beard", "chin strap", "short beard", "short beard", "full beard", "long beard"]
	l.put("beard_style", beards[rng.randi() % beards.size()])
	l.put("beard_length", rng.randf_range(15, 65))
	l.put("beard_density", rng.randf_range(50, 100))
	if age >= 32:
		l.put("beard_grey", years.randf_range(0, 40))
		l.put("hair_grey", years.randf_range(0, 25))
	l.put("age_lines", clampf(8.0 + (age - 21) * 3.0 + rng.randfn(0.0, 8.0), 0.0, 90.0))
	l.put("pores", rng.randf_range(15, 60))
	l.put("freckles", rng.randf_range(25, 80) if not dark and rng.randf() < 0.14 else 0.0)
	l.put("blush", rng.randf_range(15, 45))
	l.put("blemishes", maxf(rng.randfn(4.0, 14.0), 0.0))
	if rng.randf() < 0.14:
		var scars: Array = entry("scar")[1][3]
		l.put("scar", scars[rng.randi_range(1, scars.size() - 1)])
	if rng.randf() < 0.2:
		var moles: Array = entry("mole")[1][3]
		l.put("mole", moles[rng.randi_range(1, moles.size() - 1)])
	l.put("brow_style", ["natural", "natural", "straight", "arched", "bushy", "natural", "natural", "slit"][rng.randi() % 8])

	for id: String in ["left_arm_ink", "right_arm_ink"]:
		if rng.randf() < 0.42:
			var inks: Array = entry(id)[1][3]
			l.put(id, inks[rng.randi_range(1, inks.size() - 1)])
	if rng.randf() < 0.1:
		var necks: Array = entry("neck_ink")[1][3]
		l.put("neck_ink", necks[rng.randi_range(1, necks.size() - 1)])

	# What he wears went by his number before he had a look of his own.
	l.put("gloves", "dark" if number % 5 == 3 else "white")
	l.put("shoes", "white" if number % 3 == 0 else "dark")
	var arms: String = ["bare", "bare", "bare", "white", "dark", "bare", "bare"][number % 7]
	l.put("left_sleeve", arms)
	l.put("right_sleeve", arms)
	if rng.randf() < 0.35:
		l.put("eye_black", ["strips", "smears"][rng.randi() % 2])
	if rng.randf() < 0.3:
		l.put("wristbands", ["white", "dark", "team"][rng.randi() % 3])
	if rng.randf() < 0.18:
		l.put("visor", ["clear", "smoke"][rng.randi() % 2])
	if rng.randf() < 0.2:
		l.put("towel", ["white", "team"][rng.randi() % 2])
	l.put("mouthguard", ["none", "white", "team", "dark"][rng.randi() % 4])
	var place: String = PLACES.get(pos, Teams.ROLE_ARCH.get(pos, "QB"))
	l.put("mask_style", {"QB": "open", "K": "two bars", "OL": "cage", "DT": "bull cage", "DE": "cage", "LB": "cage"}.get(place, "standard"))

	var tempers: Array = TEMPERS.keys()
	l.put("temperament", tempers[rng.randi() % tempers.size()])
	l.put("stance", ["easy", "hands on hips", "easy", "arms folded", "bouncing"][rng.randi() % 5])
	var glad: Array = entry("celebration")[1][3]
	l.put("celebration", glad[rng.randi() % glad.size()])
	return l


# ---------------------------------------------------------------- saving ---

func to_dict() -> Dictionary:
	var out := {}
	for id: String in values:
		out[id] = (values[id] as Color).to_html(false) if values[id] is Color else values[id]
	return out


## Reads what to_dict() wrote. Anything missing or senseless is left as usual.
static func from_dict(d: Dictionary) -> PlayerLook:
	var l := PlayerLook.new()
	# The temperament moves the dials after it, and the height the weight.
	for id: String in ["temperament", "height"]:
		if d.has(id):
			l.put(id, d[id])
	for id: Variant in d:
		if id is String and id != "temperament" and id != "height":
			l.put(id, d[id])
	return l
