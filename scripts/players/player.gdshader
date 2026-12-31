shader_type spatial;
#include "res://scripts/players/ink.gdshaderinc"
// What a player is dressed in. Each point says which material it is made of
// (FigureMesh.S, in the vertex colour); the colours are the man's own.

const int JERSEY = 0;
const int NUMBERED = 1;
const int PANTS = 2;
const int HELMET = 3;
const int SKIN = 6;
const int MASK = 9;
const int ARM = 13;

const int KINDS = 17;
//                           jersey numb. pants helm  trim  socks skin  glove shoe  mask  belt  sole  white arm   eye   band  towel
const float ROUGH[KINDS] = { 0.72, 0.72, 0.55, 0.22, 0.72, 0.85, 0.50, 0.60, 0.42, 0.35, 0.45, 0.70, 0.85, 0.52, 0.20, 0.85, 0.90 };
const float SHINE[KINDS] = { 0.30, 0.30, 0.40, 0.60, 0.30, 0.20, 0.40, 0.35, 0.50, 0.55, 0.50, 0.30, 0.20, 0.40, 0.60, 0.20, 0.15 };
const float FOLDS[KINDS] = { 1.00, 0.80, 0.55, 0.00, 0.60, 0.30, 0.00, 0.15, 0.00, 0.00, 0.00, 0.00, 0.20, 0.00, 0.00, 0.20, 0.40 };

uniform vec4 colours[KINDS] : source_color;
uniform vec4 helmet_stripe : source_color;
uniform vec4 pants_stripe : source_color;
uniform vec4 number_colour : source_color;
uniform vec4 number_edge : source_color;
uniform sampler2D digits : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int number = 0;
uniform float number_scale = 1.0;
// His arms, left then right: the pattern inked on (PlayerLook's list), and the
// sleeve over it, if there is one (alpha 1).
uniform int arm_ink[2];
uniform vec4 arm_cloth[2] : source_color;
uniform vec4 ink_colour : source_color = vec4(0.1, 0.12, 0.15, 1.0);

varying vec3 at;
varying flat int kind;
// For men drawn many at a time (PlayerFigure.statue): the number, then the skin.
varying flat vec4 own;

void vertex() {
	kind = int(COLOR.r * 255.0 + 0.5);
	at = VERTEX;
	own = INSTANCE_CUSTOM;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

float creases(vec3 q) {
	return noise(q) + 0.5 * noise(q * 2.3 + 7.0);
}

// Distance inside the strokes of the number, in the strip's own measure.
float numeral(vec2 p) {
	// p: yards from the middle of the number, reading left to right and down.
	vec2 cell = vec2(0.165, 0.231) * number_scale;
	int shown = own.x > 0.5 ? int(own.x + 0.5) : number;
	int figures = shown >= 10 ? 2 : 1;
	float x = p.x / cell.x + float(figures) * 0.5;
	float y = p.y / cell.y + 0.5;
	if (x < 0.0 || x >= float(figures) || y < 0.0 || y > 1.0) {
		return 0.0;
	}
	int which = figures == 2 && int(x) == 0 ? shown / 10 : shown % 10;
	vec2 uv = vec2((float(which) + clamp(fract(x), 0.02, 0.98)) / 10.0, y);
	return textureGrad(digits, uv, dFdx(p) / cell / vec2(10.0, 1.0), dFdy(p) / cell / vec2(10.0, 1.0)).r;
}

// How much ink there is at a point of a bare arm.
float arm_tattoo(int which, bool upper, float side) {
	// Round the arm from the outside, with the join against his ribs.
	float turn = atan(at.x * side, at.z) - 1.5708;
	turn -= 6.28318 * floor(turn / 6.28318 + 0.5);
	vec2 p = vec2(turn * 1.1, (at.y + (upper ? 0.28 : 0.11)) / 0.05);
	float d = 0.0;
	switch (which) {
		case 1: return upper ? tattoo(1, p, 0.6) : 0.0;
		case 2: return tattoo(1, vec2(p.x, fract(p.y * 0.45 + 0.5) * 2.2 - 1.1), 9.0);
		case 3: return tattoo(2, p, 9.0);
		case 4: return tattoo(3, vec2(p.x, fract(p.y * 0.36 + 0.5) * 2.8 - 1.4), 9.0);
		case 5: return tattoo(6, p, 9.0);
		case 6: return tattoo(4, p, 9.0);
		case 7: return tattoo(5, p, 9.0);
		case 8:
			d = max(tattoo(5, p, 9.0), tattoo(4, p + 0.4, 9.0));
			return max(d, 0.55 * tattoo(2, p * 1.4, 9.0));
	}
	return 0.0;
}

void fragment() {
	vec3 c = colours[kind].rgb;
	if (own.x > 0.5 && (kind == SKIN || kind == ARM)) {
		c = own.yzw;
	}
	float rough = ROUGH[kind];
	float shine = SHINE[kind];
	float folded = FOLDS[kind];
	if (kind == ARM && own.x < 0.5) {
		int right = COLOR.b > 0.5 ? 1 : 0;
		if (arm_cloth[right].a > 0.5) {
			c = arm_cloth[right].rgb;
			rough = 0.75;
			folded = 0.12;
		} else {
			c *= 0.94 + 0.10 * noise(at * 30.0);
			if (arm_ink[right] > 0) {
				float inked = arm_tattoo(arm_ink[right], COLOR.a > 0.5, right == 1 ? 1.0 : -1.0);
				c = mix(c, ink_colour.rgb * (0.35 + 0.65 * c), inked * 0.82);
			}
		}
	}
	float light = COLOR.g;

	if (kind == HELMET || kind == PANTS) {
		float edge = fwidth(UV.x) * 0.75;
		float in_stripe = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, abs(UV.x));
		c = mix(c, kind == HELMET ? helmet_stripe.rgb : pants_stripe.rgb, in_stripe);
	}
	if (kind == NUMBERED) {
		bool front = COLOR.b > 0.5;
		vec2 p = vec2(front ? -UV.x : UV.x, 0.29 - UV.y);
		p *= front ? 1.12 : 1.0;
		float d = numeral(p);
		float soft = max(fwidth(d) * 0.7, 0.01);
		c = mix(c, number_edge.rgb, smoothstep(0.36 - soft, 0.36 + soft, d));
		c = mix(c, number_colour.rgb, smoothstep(0.50 - soft, 0.50 + soft, d));
	}

	// Creases in the cloth, and the weave of it close to.
	float folds = folded;
	if (folds > 0.0) {
		vec3 q = at * vec3(11.0, 6.0, 11.0);
		float h = creases(q);
		float near = 1.0 - smoothstep(8.0, 40.0, -VERTEX.z);
		if (near > 0.0) {
			vec3 slope = vec3(creases(q + vec3(0.1, 0, 0)), creases(q + vec3(0, 0.1, 0)), creases(q + vec3(0, 0, 0.1))) - h;
			NORMAL = normalize(NORMAL - mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * slope * 2.2 * folds * near);
		}
		c *= mix(1.0, 0.90 + 0.13 * h, folds);
		float weave = sin(at.x * 900.0) * sin(at.y * 900.0);
		c *= 1.0 + 0.05 * folds * weave * (1.0 - smoothstep(0.2, 0.8, max(fwidth(at.x), fwidth(at.y)) * 900.0));
	}
	if (kind == HELMET) {
		CLEARCOAT = 0.7;
		CLEARCOAT_ROUGHNESS = 0.08;
	}
	if (kind == SKIN) {
		c *= 0.94 + 0.10 * noise(at * 30.0);
	}
	ALBEDO = c * mix(0.45, 1.0, light);
	AO = light;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = rough;
	SPECULAR = shine;
	RIM = folds > 0.0 ? 0.12 : 0.05;
	RIM_TINT = 0.6;
}
