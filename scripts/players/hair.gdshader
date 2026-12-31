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

const int BUZZ = 0; const int SHAVED = 1; const int CREW = 2; const int FADE = 3; const int CURLS = 4; const int WAVES = 5;
const int AFRO = 6; const int FLAT_TOP = 7; const int MOHAWK = 8; const int SWEPT = 9; const int CORNROWS = 10; const int LOCS = 11;
const int BRAIDS = 12; const int LONG = 13; const int PONYTAIL = 14; const int BUN = 15; const int RECEDING = 16; const int BALD_TOP = 17;

// How far the hair stands off the scalp, in cm.
float grown(float a, vec3 p) {
	float A = abs(a);
	float len = dial[HAIR_LENGTH];
	float crown = smoothstep(3.0, 8.0, p.y);
	switch (hair_style) {
		case BUZZ: return 0.18 + 0.5 * len;
		case CREW: return mix(0.35, 0.9 + 1.7 * len, crown);
		case FADE: return mix(0.05, 0.6 + 1.8 * len, smoothstep(0.5, 7.0, p.y));
		case CURLS: return mix(0.8, 1.5 + 2.4 * len, crown);
		case WAVES: return 0.35 + 0.35 * len;
		case AFRO: return 2.6 + 6.5 * len;
		case FLAT_TOP: return mix(0.3, max(12.9 + 4.5 * len - p.y, 0.3), smoothstep(3.6, 6.4, p.y));
		case MOHAWK: return smoothstep(2.4, 1.6, abs(p.x)) * (1.2 + 5.5 * len) * smoothstep(-4.5, 4.0, p.y);
		case SWEPT: return mix(0.7, 1.2 + 2.0 * len, crown);
		case CORNROWS: case LOCS: case BRAIDS: return 0.75;
		case LONG: return 1.0 + 0.8 * len;
		case PONYTAIL: case BUN: return 0.7;
		case RECEDING: return 0.4 + 1.1 * len;
		case BALD_TOP: return (0.3 + 1.1 * len) * smoothstep(6.6, 5.4, p.y);
	}
	return 0.0;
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
	if (!on_face && hair_style == FLAT_TOP) {
		// Cut level: every hair on top stands straight up to the same height.
		way = normalize(mix(n, vec3(n.x * 0.10, 1.0, n.z * 0.10), smoothstep(1.8, 3.8, bones.y)));
	}
	vec3 p = root + way * (len * layer + 0.015);
	float bend = layer * layer * len;
	if (on_face) {
		p.y -= bend * 0.75;
		p.z += bend * 0.05;
	} else if (hair_style == SWEPT || hair_style == LONG || hair_style == PONYTAIL || hair_style == BUN || hair_style == RECEDING) {
		p.z -= bend * 1.1;
		p.y -= bend * 0.25 * smoothstep(9.0, 2.0, bones.y);
	} else if (hair_style == CREW || hair_style == FADE) {
		p.z += bend * 0.25;
	}
	VERTEX = to_model(p);
	NORMAL = vec3(n.x, n.y, -n.z);
}

void fragment() {
	float a = UV.x;
	float h = layer;
	float cover;
	float size = 11.0;
	vec3 q = root;
	float shade = mix(0.42, 1.0, h);
	if (on_face) {
		cover = beard(a, UV.y, bones) * (0.35 + 0.65 * dial[BEARD_DENSITY]);
		q.y *= 0.55;
		q += (vec3(noise3(root * 1.6), noise3(root * 1.6 + 9.0), noise3(root * 1.6 + 21.0)) - 0.5) * h * 1.2;
	} else {
		float inside = scalp(abs(a), bones.y);
		cover = smoothstep(-0.15, 1.0, inside + (noise3(root * 9.0) - 0.5) * 0.45 + (noise3(root * 2.6) - 0.5) * 0.12);
		if (hair_style == SHAVED) {
			discard;
		}
		float messy = dial[HAIR_MESSY];
		vec3 stray = vec3(noise3(root * 0.9), noise3(root * 0.9 + 9.0), noise3(root * 0.9 + 21.0)) - 0.5;
		q += stray * h * (0.3 + 2.2 * messy);
		if (hair_style == CURLS || hair_style == AFRO) {
			// Curls hold together in tufts.
			float tuft = noise3(root * (hair_style == AFRO ? 1.5 : 1.15) + stray * 1.2 + h * 1.1);
			cover *= smoothstep(h * 0.95 - 0.30, h * 0.95 - 0.05, tuft + (hair_style == AFRO ? 0.32 : 0.16));
			q += 0.25 * vec3(sin(h * 14.0 + root.y * 3.0), cos(h * 14.0 + root.x * 3.0), 0.0);
			shade *= 0.65 + 0.6 * tuft;
			size = 8.0;
		} else if (hair_style == WAVES) {
			float ripple = 0.5 + 0.5 * sin(length(root - vec3(0.0, 11.0, -4.0)) * 5.2);
			shade *= 0.55 + 0.6 * ripple;
			cover *= step(h, 0.35 + 0.65 * ripple);
			size = 14.0;
		} else if (hair_style == CORNROWS || hair_style == LOCS || hair_style == BRAIDS) {
			// Rows from the forehead to the nape, with a parting between them.
			float across = root.x / (1.05 + 0.02 * abs(root.x)) ;
			float row = abs(fract(across) - 0.5) * 2.0;
			float plait = 0.5 + 0.5 * sin((atan(root.y, root.z + 1.0)) * 46.0 + (fract(across) - 0.5) * 5.0 * sign(fract(across) - 0.5));
			float bulge = sqrt(max(1.0 - row * row * 1.25, 0.0)) * (0.80 + 0.20 * plait);
			cover *= step(h, bulge) * step(0.08, bulge);
			shade *= (0.45 + 0.65 * plait) * (0.5 + 0.5 * bulge);
			size = 15.0;
		} else if (hair_style == SWEPT || hair_style == LONG || hair_style == PONYTAIL || hair_style == BUN || hair_style == RECEDING) {
			// Combed back: the hairs lie along the head.
			q = vec3(root.x * 1.1 + stray.x * messy * 2.0, (root.y + root.z) * 0.12, h * 0.35);
			shade *= 0.72 + 0.4 * noise3(vec3(root.x * 3.5, (root.y + root.z) * 0.1, 1.0));
			if (hair_style == RECEDING) {
				cover *= smoothstep(-0.2, 1.2, inside - 2.6 * smoothstep(0.2, 0.75, abs(a)) * step(abs(a), 1.15) - 0.8 * step(abs(a), 1.15));
			}
		} else if (hair_style == FADE) {
			cover *= smoothstep(-1.5, 3.8, bones.y);
		}
	}
	float which = noise3(q * size) * 0.72 + noise3(q * size * 2.1 + 5.0) * 0.28;
	// Fewer hairs reach the outer skins, and none grow where he has no hair.
	float need = mix(0.26, 0.60, h * h) + (1.0 - cover) * 0.75;
	if (cover <= 0.01 || which < need) {
		discard;
	}
	float one = fract(which * 23.7);
	vec3 c = mix(colour, on_face ? colour : tips, smoothstep(0.35, 0.95, h));
	c = hair_tint(c, on_face ? dial[BEARD_GREY] : dial[HAIR_GREY], one);
	ALBEDO = c * shade;
	vec3 lean = vec3(which - 0.5, noise3(q * size + 31.0) - 0.5, 0.0);
	NORMAL = normalize(normalize(NORMAL) * (FRONT_FACING ? 1.0 : 1.0) + lean * 0.9);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	AO = mix(0.35, 1.0, h);
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = c * 0.12;
}
