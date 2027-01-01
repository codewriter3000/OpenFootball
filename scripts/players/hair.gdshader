shader_type spatial;
render_mode cull_disabled;
// Hair and beard. The mesh is the head's own grid many times over, one skin
// outside the next, and each skin keeps only the spots where a hair passes
// through it. COLOR.r says how far out a skin is.

#include "head.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.1);
uniform vec3 tips : source_color = vec3(0.1);
uniform bool on_face = false;       // the beard, rather than the hair

varying float layer;
varying vec3 root;                  // where the hair comes out, in cm
varying vec3 bones;
varying vec3 combed;                // which way it lies, as the eye sees it

const int SHAVED = 1; const int WAVES = 5; const int AFRO = 6; const int FLAT_TOP = 7;
const int CORNROWS = 10; const int LOCS = 11; const int BRAIDS = 12; const int RECEDING = 16; const int BALD_TOP = 17;

const int PONYTAIL = 14; const int BUN = 15; const int MAN_BUN = 43;

const vec3 MIDST = vec3(0.0, 3.5, -1.0);    // of the head, for combing round it
const float PART_AT = -3.3;

bool in_rows() {
	return hair_style == CORNROWS || hair_style == LOCS || hair_style == BRAIDS;
}

// How far the hair stands off the scalp, in cm.
float grown(float a, vec3 p) {
	float A = abs(a);
	float len = dial[HAIR_LENGTH];
	if (in_rows()) {
		return 0.75;
	}
	float up = on_top(A, p.y);
	float side = cut[C_SIDE] + cut[C_SIDE_GROW] * len;
	float top = cut[C_TOP] + cut[C_TOP_GROW] * len;
	if (hair_style == FLAT_TOP) {
		return mix(side * faded(A, p.y), max(12.9 + 4.5 * len - p.y, 0.3), smoothstep(3.6, 6.4, p.y));
	}
	top += cut[C_FRONT] * (0.6 + 0.8 * len) * smoothstep(-1.5, 6.0, p.z);
	if (cut[C_CREST] > 0.0) {
		top *= smoothstep(cut[C_CREST] + 0.5, cut[C_CREST] - 0.4, abs(p.x));
		up = smoothstep(-4.5, 4.0, p.y) * step(abs(p.x), cut[C_CREST] + 0.5);
	} else if (cut[C_CREST] < 0.0) {
		top += (1.4 + 1.6 * len) * smoothstep(-cut[C_CREST], 0.0, abs(p.x));
	}
	float behind = smoothstep(1.8, 2.5, A);
	side += cut[C_BACK] * behind * smoothstep(-7.0, -2.0, p.y);
	float l = mix(side, top, up) * mix(0.05, 1.0, pow(faded(A, p.y), 2.6));
	// A parting is a valley, and the hair rises away from it.
	if (cut[C_COMB] > 1.5) {
		float from = cut[C_COMB] > 2.5 ? abs(p.x) : abs(p.x - PART_AT);
		l *= mix(1.0, mix(0.30, 1.0, smoothstep(0.0, 1.6, from)), smoothstep(-5.0, -2.0, p.z) * smoothstep(5.0, 7.0, p.y));
	}
	// Short at every edge, unless it hangs over it.
	float edge = smoothstep(0.0, 2.2, rim(A, p.y));
	return l * mix(mix(0.30, 0.65, clamp(cut[C_SIDE_SLIDE] * 0.5, 0.0, 1.0)), 1.0, edge);
}

const vec3 BROW = vec3(0.0, 0.42, 0.91);
const vec3 FRINGE = vec3(0.0, 0.62, 0.785);    // its far side is down at the nape, out of sight
const vec3 CROWN = vec3(0.10, 0.86, -0.50);

// Pulled back all the way, into something.
bool gathered() {
	return hair_style == PONYTAIL || hair_style == BUN || hair_style == MAN_BUN;
}

// Where the hair behind is combed away from.
vec3 comb_pole() {
	if (gathered()) {
		return BROW;
	}
	return cut[C_COMB] > 0.5 && cut[C_COMB] < 1.5 ? FRINGE : CROWN;
}

// A parting stops at the crown; behind it the hair just falls.
float behind(vec3 p) {
	return cut[C_COMB] < 1.5 ? 1.0 : smoothstep(-2.0, -6.5, p.z);
}

// Which way the hair lies, along the skin.
vec3 lies(vec3 n, vec3 p) {
	vec3 to;
	float down = behind(p);
	if (down > 0.99) {
		to = -comb_pole();
	} else {
		float from = cut[C_COMB] > 2.5 ? p.x : p.x - PART_AT;
		to = cross(n, vec3(0.0, 0.0, 1.0)) * clamp(from * 2.0, -1.0, 1.0) + vec3(0.0, -0.15, -0.25);
		to = mix(to, -comb_pole(), down);
	}
	to -= n * dot(to, n);
	return to / max(length(to), 0.05);
}

float strands_from(vec3 pole, vec3 p, float fine, float along) {
	vec3 e = normalize(cross(pole, vec3(1.0, 0.0, 0.0)));
	vec3 f = cross(pole, e);
	vec3 d = normalize(p - MIDST);
	vec2 off = vec2(dot(d, e), dot(d, f));
	float wide = max(length(off), 0.03);
	off /= wide;
	// They part from one another going away from the pole, and new ones fill in.
	float level = -log2(wide);
	float whole = floor(level);
	float run = acos(clamp(dot(d, pole), -1.0, 1.0)) * 9.0 * along;
	float size = 9.0 * fine * exp2(-whole);
	return mix(noise3(vec3(off * size, run + whole * 7.0)), noise3(vec3(off * size * 0.5, run + (whole + 1.0) * 7.0)), level - whole);
}

// Noise drawn out along the hairs, `fine` of them to the centimetre.
float strands(vec3 p, float fine, float along) {
	float ahead = 0.0;
	float down = behind(p);
	if (down < 0.99) {
		// Side by side from front to back.
		float round_it = atan(p.x, p.y - 2.0);
		ahead = noise3(vec3((p.z + 0.25 * abs(round_it) * 8.0) * fine, round_it * 8.0 * along, 3.0 * fine));
	}
	if (down < 0.01) {
		return ahead;
	}
	float after = strands_from(comb_pole(), p, fine, along);
	return down > 0.99 ? after : mix(ahead, after, down);
}

float whisker_length(float a, vec3 p) {
	float len = dial[BEARD_LENGTH];
	float chin = smoothstep(-6.0, -10.5, p.y) * smoothstep(1.3, 0.3, abs(a));
	switch (beard_style) {
		case STUBBLE: return 0.10 + 0.12 * len;
		case SHORT_BEARD: return 0.35 + 0.7 * len;
		case FULL_BEARD: return 0.6 + 1.0 * len + chin * (0.6 + 1.6 * len);
		case LONG_BEARD: return 0.8 + 1.0 * len + chin * (3.0 + 5.0 * len);
		case SIDEBURNS: return 0.4 + 0.9 * len;
		case CHIN_STRAP: return 0.25 + 0.5 * len;
		case GOATEE: return 0.45 + 0.8 * len + chin * (0.4 + 2.6 * len);
	}
	return 0.35 + 0.75 * len + chin * 0.8 * len;
}

void vertex() {
	layer = COLOR.r;
	bones = skull(UV.x, UV.y);
	root = sculpt(UV.x, UV.y);
	vec3 n = facing(UV.x, UV.y, root, vec2(0.05, 0.015));
	n.z = -n.z;
	float len = on_face ? whisker_length(UV.x, bones) : grown(UV.x, bones);
	vec3 way = n;
	vec3 lie = vec3(0.0, -1.0, 0.0);
	vec3 p;
	if (on_face) {
		p = root + way * (len * layer + 0.015);
		float bend = layer * layer * len;
		p.y -= bend * 0.75;
		p.z += bend * 0.05;
	} else if (hair_style == AFRO) {
		// Picked out into a ball, whatever the head is like under it.
		vec3 heart = vec3(0.0, 5.0, -1.2);
		vec3 out_to = normalize(root - heart);
		float ball = 11.0 + 6.0 * dial[HAIR_LENGTH];
		p = mix(root + n * 0.015, heart + out_to * vec3(ball * 0.97, ball, ball), layer);
		way = normalize(mix(n, out_to, layer));
		n = way;
	} else {
		lie = lies(n, bones);
		if (hair_style == FLAT_TOP) {
			// Cut level: every hair on top stands straight up to the same height.
			way = normalize(mix(n, vec3(n.x * 0.10, 1.0, n.z * 0.10), smoothstep(1.8, 3.8, bones.y)));
		} else if (cut[C_FRONT] > 0.9) {
			// Brushed up off the forehead.
			way = normalize(n + vec3(0.0, 0.7, 0.15) * smoothstep(1.0, 6.0, bones.z) * smoothstep(5.0, 7.0, bones.y));
		}
		p = root + way * (len * layer + 0.015);
		float slide = in_rows() ? 0.0 : mix(cut[C_SIDE_SLIDE], cut[C_SLIDE], on_top(abs(UV.x), bones.y)) * (0.6 + 0.8 * dial[HAIR_LENGTH]);
		slide *= pow(faded(abs(UV.x), bones.y), 3.5);
		p += lie * slide * layer;
		// Lying along a round head, it follows it round.
		p -= n * slide * slide * layer * layer * 0.045;
	}
	VERTEX = to_model(p);
	NORMAL = vec3(n.x, n.y, -n.z);
	combed = MODELVIEW_NORMAL_MATRIX * vec3(lie.x, lie.y, -lie.z);
}

void fragment() {
	float a = UV.x;
	float h = layer;
	float cover;
	float shade = mix(0.42, 1.0, h);
	float which;
	float shine = 0.3;
	vec3 n = normalize(NORMAL);
	vec3 lean;
	if (on_face) {
		cover = beard(a, UV.y, bones) * (0.35 + 0.65 * dial[BEARD_DENSITY]);
		if (cover <= 0.01) {
			discard;
		}
		vec3 q = root;
		q.y *= 0.55;
		q += (vec3(noise3(root * 1.6), noise3(root * 1.6 + 9.0), noise3(root * 1.6 + 21.0)) - 0.5) * h * 1.2;
		which = noise3(q * 11.0) * 0.72 + noise3(q * 23.1 + 5.0) * 0.28;
		lean = vec3(which - 0.5, noise3(q * 11.0 + 31.0) - 0.5, 0.0) * 0.9;
	} else {
		if (hair_style == SHAVED) {
			discard;
		}
		float A = abs(a);
		float inside = scalp(A, bones.y);
		cover = smoothstep(-0.25, 1.3, inside + (noise3(root * 7.0) - 0.5) * 0.7 + (noise3(root * 2.6) - 0.5) * 0.25);
		if (hair_style == RECEDING) {
			cover *= smoothstep(-0.2, 1.4, inside - 2.6 * smoothstep(0.2, 0.75, A) * step(A, 1.15) - 0.8 * step(A, 1.15));
		} else if (hair_style == BALD_TOP) {
			cover *= smoothstep(6.8, 5.2, bones.y + (noise3(root * 3.0) - 0.5));
		}
		if (cover <= 0.01) {
			discard;
		}
		float messy = dial[HAIR_MESSY];
		float wander = cut[C_CURL] > 0.5 || in_rows() ? 0.9 : 0.36;
		vec3 stray = vec3(noise3(root * wander), noise3(root * wander + 9.0), noise3(root * wander + 21.0)) - 0.5;
		shine = cut[C_SHINE];
		if (in_rows()) {
			// Rows from the forehead to the nape, with a parting between them.
			float across = root.x / (1.05 + 0.02 * abs(root.x)) ;
			float row = abs(fract(across) - 0.5) * 2.0;
			float plait = 0.5 + 0.5 * sin((atan(root.y, root.z + 1.0)) * 46.0 + (fract(across) - 0.5) * 5.0 * sign(fract(across) - 0.5));
			float bulge = sqrt(max(1.0 - row * row * 1.25, 0.0)) * (0.80 + 0.20 * plait);
			cover *= step(h, bulge) * step(0.08, bulge);
			shade *= (0.45 + 0.65 * plait) * (0.5 + 0.5 * bulge);
			vec3 q = root + stray * h * 0.4;
			which = noise3(q * 15.0) * 0.72 + noise3(q * 31.0 + 5.0) * 0.28;
			lean = vec3(which - 0.5, noise3(q * 15.0 + 31.0) - 0.5, 0.0) * 0.9;
		} else if (cut[C_CURL] > 0.5) {
			// Curls: rings that hold together in tufts.
			float big = hair_style == AFRO ? 0.85 : 1.0;
			vec3 q = root + stray * (0.8 + 1.2 * messy) + n * 0.0;
			float tuft = noise3(q * 1.25 * big);
			vec3 turn = q * 2.3 + 0.55 * vec3(sin(h * 9.0 + tuft * 9.0), cos(h * 9.0 + tuft * 9.0), sin(h * 7.0));
			float ring = 1.0 - abs(noise3(turn) * 2.0 - 1.0);
			float high = mix(1.0, smoothstep(0.10, 0.75, tuft) * 0.55 + 0.45 * ring, 0.35 + 0.65 * cut[C_CLUMP]);
			cover *= smoothstep(-0.02, 0.12, high + 0.22 - h);
			shade *= (0.45 + 0.75 * smoothstep(0.35, 0.95, ring)) * (0.75 + 0.45 * tuft);
			which = noise3(turn * 4.0) * 0.6 + noise3(root * 17.0) * 0.4;
			lean = vec3(noise3(turn + 11.0) - 0.5, noise3(turn + 23.0) - 0.5, 0.0) * 1.8;
		} else if (cut[C_SLIDE] + cut[C_SIDE_SLIDE] < 0.05 && cut[C_CLUMP] < 0.2) {
			// Clipped short: every hair is a dot.
			which = noise3(root * 13.0) * 0.6 + noise3(root * 27.0 + 5.0) * 0.4;
			if (hair_style == WAVES) {
				float ripple = 0.5 + 0.5 * sin(length(root - vec3(0.0, 11.0, -4.0)) * 5.2 + stray.x * 2.0);
				shade *= 0.55 + 0.6 * ripple;
				cover *= step(h, 0.35 + 0.65 * ripple);
			}
			lean = vec3(which - 0.5, noise3(root * 13.0 + 31.0) - 0.5, 0.0) * 0.7;
		} else {
			// Straight or wavy: hairs lie together along the way it is combed.
			vec3 q = root + stray * (0.5 + 3.5 * messy) * (0.4 + 0.6 * h);
			float lock = strands(q, 1.15, 0.10) * 0.7 + strands(q + 3.0, 2.6, 0.12) * 0.3;
			float hair = strands(q, 9.0, 0.35);
			float point = smoothstep(0.22, 0.72, lock);
			float top = mix(1.0, 0.30 + 0.85 * point, cut[C_CLUMP]);
			cover *= smoothstep(0.0, 0.10, top + 0.04 - h);
			shade *= mix(1.0, 0.55 + 0.6 * point, 0.35 + 0.6 * cut[C_CLUMP]) * (0.72 + 0.5 * hair);
			which = hair * 0.80 + noise3(root * 16.0) * 0.20;
			vec3 across = cross(n, normalize(combed + 0.0001));
			lean = across * ((hair - 0.5) * 0.9 + (lock - 0.5) * 1.5) + combed * (noise3(root * 1.7) - 0.5) * 0.35;
		}
		float left = faded(A, bones.y);
		cover *= smoothstep(-0.05, 0.70, left + (noise3(root * 5.0) - 0.5) * 0.25);
	}
	// Fewer hairs reach the outer skins, and none grow where he has no hair.
	float need = mix(0.26, 0.60, h * h) + (1.0 - cover) * 0.75;
	if (cover <= 0.01 || which < need) {
		discard;
	}
	float one = fract(which * 23.7);
	vec3 c = mix(colour, on_face ? colour : tips, smoothstep(0.35, 0.95, h));
	c = hair_tint(c, on_face ? dial[BEARD_GREY] : dial[HAIR_GREY], one);
	ALBEDO = c * shade;
	if (!on_face) {
		// The hairs all meet where they are combed from, and would shine there as one.
		shine *= mix(1.0, smoothstep(0.06, 0.55, length(cross(normalize(root - MIDST), comb_pole()))), behind(root));
	}
	NORMAL = normalize(n + lean);
	ROUGHNESS = mix(0.72, 0.36, shine);
	SPECULAR = mix(0.25, 0.60, shine);
	AO = mix(0.35, 1.0, h);
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = c * 0.12;
}
