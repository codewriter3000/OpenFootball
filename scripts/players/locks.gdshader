shader_type spatial;
render_mode cull_disabled;
// Hair that hangs: locs, braids, a ponytail, a bun, or long loose hair.
// COLOR.r runs from the root to the end, COLOR.g tells one lock from the next,
// UV.y is how far down it is in centimetres. Where COLOR.b is 1 it is a ribbon
// of loose hair: UV.x is then centimetres across it and COLOR.a runs over it.

#include "head.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.1);
uniform vec3 tips : source_color = vec3(0.1);

void fragment() {
	if (COLOR.b > 0.5) {
		float t = COLOR.r;
		float down = UV.y;
		float x = UV.x + (noise3(vec3(COLOR.g * 50.0, down * 0.25, 2.0)) - 0.5) * 0.7;
		float hairs = noise3(vec3(x * 9.0, down * 0.16, COLOR.g * 70.0)) * 0.65 + noise3(vec3(x * 21.0, down * 0.3, COLOR.g * 30.0)) * 0.35;
		float lock = noise3(vec3(x * 2.2, down * 0.10, COLOR.g * 90.0));
		// Thin at both sides, and the ends come out uneven.
		float rim = 1.0 - abs(COLOR.a * 2.0 - 1.0);
		float ends = 1.0 - smoothstep(0.62, 1.0, t + (lock - 0.5) * 0.35);
		if (hairs < 0.70 - 0.62 * smoothstep(0.0, 0.55, rim) * mix(0.15, 1.0, ends * smoothstep(-0.05, 0.30, t + (lock - 0.5) * 0.3)) || t + (lock - 0.5) * 0.3 > 0.99) {
			discard;
		}
		vec3 out_to = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
		vec3 across = normalize(cross(out_to, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) + 0.0001);
		vec3 dye = mix(colour, tips, smoothstep(0.45, 0.95, t));
		dye = hair_tint(dye, dial[HAIR_GREY], fract(hairs * 23.7));
		ALBEDO = dye * (0.50 + 0.55 * hairs + 0.35 * lock) ;
		NORMAL = normalize(out_to + across * ((hairs - 0.5) * 0.9 + (lock - 0.5) * 1.1));
		ROUGHNESS = mix(0.72, 0.38, cut[C_SHINE]);
		SPECULAR = mix(0.25, 0.55, cut[C_SHINE]);
		BACKLIGHT = dye * 0.14;
	} else {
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
}
