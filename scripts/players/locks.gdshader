shader_type spatial;
render_mode cull_disabled;
// Hair that hangs: locs, braids, a ponytail, a bun, or long loose hair.
// COLOR.r runs from the root to the end, COLOR.g tells one lock from the next,
// UV.y is how far down it is in centimetres.

#include "head.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.1);
uniform vec3 tips : source_color = vec3(0.1);

void fragment() {
	float round_it = UV.x * 6.2831853;
	float strand = noise3(vec3(cos(round_it) * 3.0, sin(round_it) * 3.0, UV.y * 0.35 + COLOR.g * 40.0));
	float light = 0.65 + 0.6 * strand;
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	if (hair_style == 12) {
		// Plaits: two strands crossing over and over.
		float over = sin(UV.y * 5.5 + (UV.x < 0.5 ? 0.0 : PI) + sin(round_it * 2.0) * 0.8);
		light *= 0.72 + 0.38 * over;
		n = normalize(n + vec3(0.0, 0.45 * cos(UV.y * 5.5), 0.0));
	} else if (hair_style == 11) {
		float knots = noise3(vec3(cos(round_it) * 1.5, sin(round_it) * 1.5, UV.y * 2.2 + COLOR.g * 90.0));
		light *= 0.55 + 0.8 * knots;
		n = normalize(n + vec3(knots - 0.5, noise3(vec3(UV.y * 2.0, round_it, 3.0)) - 0.5, 0.0) * 0.9);
	} else {
		light *= 0.7 + 0.6 * noise3(vec3(round_it * 3.0, UV.y * 0.2, COLOR.g * 60.0));
	}
	vec3 c = mix(colour, tips, smoothstep(0.45, 0.95, COLOR.r));
	c = hair_tint(c, dial[HAIR_GREY], fract(COLOR.g * 17.3));
	ALBEDO = c * light;
	NORMAL = n;
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	BACKLIGHT = c * 0.10;
}
