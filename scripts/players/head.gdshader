shader_type spatial;
render_mode cull_back;
// A man's face, ears and neck. The shape comes from head.gdshaderinc; this
// file is his skin, his eyes and lips, and whatever he has been marked with.

#include "head.gdshaderinc"

uniform vec3 skin_colour : source_color = vec3(0.6, 0.4, 0.3);
uniform vec3 eye_colour : source_color = vec3(0.3, 0.2, 0.1);
uniform vec3 brow_colour : source_color = vec3(0.1);
uniform vec3 lip_colour : source_color = vec3(0.5, 0.3, 0.3);
uniform vec3 beard_colour : source_color = vec3(0.1);
uniform vec3 hair_colour : source_color = vec3(0.1);
uniform vec3 ink_colour : source_color = vec3(0.1);
uniform vec3 guard_colour : source_color = vec3(1.0);
uniform vec3 band_colour : source_color = vec3(1.0);
uniform bool guard = false;
uniform bool band = false;
uniform bool bare_headed = false;
uniform int brow_style = 0;
uniform int scar = 0;
uniform int mole = 0;
uniform int neck_ink = 0;
uniform int face_ink = 0;
uniform int eye_black = 0;
uniform int nose_strip = 0;     // 0 none, 1 white, 2 dark

varying vec3 spot;              // an ear's own coordinates
varying flat float is_ear;

#include "ink.gdshaderinc"

void vertex() {
	is_ear = COLOR.r;
	spot = VERTEX;
	if (COLOR.r > 0.5) {
		// The ear is a shape of its own, hung on the side of the head: x out from
		// it, y up, z back.
		float side = COLOR.g > 0.5 ? 1.0 : -1.0;
		float size = 1.0 + 0.17 * dial[EAR_SIZE];
		vec3 e = VERTEX;
		e.y -= max(-e.y - 1.1, 0.0) * (0.28 * dial[EAR_LOBES]);
		float swing = 0.30 + 0.34 * dial[EAR_OUT];
		vec2 sw = vec2(e.x * cos(swing) + e.z * sin(swing), e.z * cos(swing) - e.x * sin(swing));
		vec3 n = NORMAL;
		vec2 nw = vec2(n.x * cos(swing) + n.z * sin(swing), n.z * cos(swing) - n.x * sin(swing));
		vec3 at = vec3(sw.x, e.y, -sw.y) * size;
		vec3 root = sculpt(1.60 * side, 0.385);
		at += vec3(abs(root.x) - 0.42, -0.7 + 0.8 * dial[EAR_HEIGHT], root.z + 0.7);
		at.x *= side;
		VERTEX = to_model(at);
		NORMAL = normalize(vec3(nw.x * side, n.y, nw.y));
	} else {
		vec3 p = sculpt(UV.x, UV.y);
		VERTEX = to_model(p);
		NORMAL = facing(UV.x, UV.y, p, vec2(0.02, 0.006));
	}
}

vec3 rosy(vec3 c, float how) {
	return mix(c, c * vec3(1.12, 0.72, 0.68), how);
}

void fragment() {
	float a = UV.x;
	float v = UV.y;
	float close = 1.0 - smoothstep(2.0, 9.0, -VERTEX.z);
	vec3 c = skin_colour;
	float rough = mix(0.62, 0.36, dial[SHINE]);
	float shade = 1.0;
	float spec = 0.42;
	vec3 n = normalize(NORMAL);
	mat3 to_view = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);

	if (is_ear > 0.5) {
		c = rosy(c, 0.10 + 0.22 * dial[BLUSH]);
		shade = COLOR.b;
		c *= mix(vec3(0.62, 0.50, 0.46), vec3(1.0), COLOR.b);
		BACKLIGHT = skin_colour * vec3(0.05, 0.012, 0.008);
	} else {
		vec3 bones = skull(a, v);
		vec3 p = sculpt(a, v);
		vec2 fine = max(fwidth(UV) * 0.6, vec2(0.009, 0.0026));
		n = normalize(to_view * facing(a, v, p, fine));
		vec2 at = bones.xy;
		at.y += 0.14 * dial[CROOK] * sign(at.x) * smoothstep(0.3, 2.0, abs(at.x));
		float ax = abs(at.x);
		float y = at.y;
		vec2 q = vec2(ax, y);
		bool front = bones.z > 1.0;
		float tone = dot(skin_colour, vec3(0.3, 0.55, 0.15));
		vec2 eye = eye_middle();
		float tip = nose_tip();
		float half_px = max(fwidth(at.x), fwidth(at.y)) * 0.7;

		// Blood under the skin, and where the bone is close to it.
		float warm = 0.0;
		if (front) {
			warm = bump(q - vec2(4.4, -2.2), vec2(2.0, 1.7)) + 0.9 * bump(q - vec2(0.0, tip), vec2(1.5, 0.9)) + 0.25 * bump(q - vec2(0.0, -10.0), vec2(1.8, 1.2));
			c = rosy(c, warm * dial[BLUSH] * 0.85);
			c *= 1.0 + 0.05 * bump(q - vec2(0.0, 5.0), vec2(4.0, 2.0));
			float tired = bump(q - eye - vec2(-0.4, -1.05), vec2(1.3, 0.42));
			c *= mix(vec3(1.0), vec3(0.76, 0.66, 0.68), tired * clamp(0.42 + 0.55 * dial[EYE_BAGS], 0.0, 1.0));
			c *= mix(vec3(1.0), vec3(0.80, 0.68, 0.64), 0.55 * bump(q - eye - vec2(0.0, 0.75), vec2(1.6, 0.45)));
		}
		float mottle = noise3(p * 1.3) * 0.6 + noise3(p * 4.1) * 0.4 - 0.5;
		c *= 1.0 + 0.13 * mottle;
		c = rosy(c, max(mottle, 0.0) * 0.35);

		// Pores and the grain of the skin.
		if (close > 0.0) {
			float grain = 0.35 + 1.2 * dial[PORES];
			vec3 g = p * 13.0;
			float h = noise3(g) + 0.5 * noise3(g * 2.3);
			vec3 slope = vec3(noise3(g + vec3(0.4, 0, 0)) + 0.5 * noise3((g + vec3(0.4, 0, 0)) * 2.3), noise3(g + vec3(0, 0.4, 0)) + 0.5 * noise3((g + vec3(0, 0.4, 0)) * 2.3),
					noise3(g + vec3(0, 0, 0.4)) + 0.5 * noise3((g + vec3(0, 0, 0.4)) * 2.3)) - h;
			slope.z = -slope.z;
			float fade = close * (1.0 - smoothstep(0.03, 0.12, half_px));
			n = normalize(n - to_view * slope * 0.16 * grain * fade);
			rough += (h - 0.75) * 0.14 * fade;
			c *= 1.0 - 0.10 * grain * fade * smoothstep(0.75, 0.25, h);
		}

		// Spots, freckles, patches.
		if (dial[FRECKLES] > 0.0) {
			float f1 = noise3(p * 5.5 + 11.0);
			float f2 = noise3(p * 9.0 + 47.0);
			float where_ = front ? 0.35 + 0.8 * bump(q - vec2(2.2, -1.2), vec2(3.6, 2.4)) : 0.35;
			float f3 = smoothstep(0.70, 0.80, f1) + 0.7 * smoothstep(0.72, 0.82, f2);
			c = mix(c, c * vec3(0.66, 0.46, 0.36), clamp(f3, 0.0, 1.0) * dial[FRECKLES] * where_);
		}
		if (dial[BLEMISHES] > 0.0) {
			float b1 = smoothstep(0.80 - 0.10 * dial[BLEMISHES], 0.88, noise3(p * 2.7 + 91.0));
			c = mix(c, c * vec3(1.05, 0.62, 0.58), b1 * dial[BLEMISHES] * 0.8);
		}
		if (dial[VITILIGO] > 0.0) {
			vec3 even = vec3(abs(p.x), p.yz);
			float patchy = noise3(even * 0.34 + 5.0) * 0.7 + noise3(even * 1.1) * 0.22 + noise3(even * 3.7) * 0.08;
			float edge = 0.78 - 0.46 * dial[VITILIGO];
			c = mix(c, vec3(0.86, 0.68, 0.58), smoothstep(edge, edge + 0.03, patchy));
		}

		// Ink on the neck and the face.
		float ink = 0.0;
		if (neck_ink > 0 && v > JAW + 0.05) {
			ink = tattoo(neck_ink, vec2(a * 6.0, p.y + 13.5) / 1.6, 1.6) * smoothstep(JAW + 0.05, JAW + 0.09, v) * smoothstep(0.35, 0.5, abs(a)) * smoothstep(2.4, 2.2, abs(a));
		}
		if (front && face_ink > 0) {
			ink = max(ink, face_tattoo(face_ink, at, eye));
		}
		c = mix(c, ink_colour * (0.55 + 0.45 * tone), ink * 0.86);

		// Shadow of a beard, which is all there is to see of one from far off.
		float whiskers = beard(a, v, bones) * (0.55 + 0.45 * dial[BEARD_DENSITY]);
		if (whiskers > 0.0) {
			float each = noise3(p * vec3(17.0, 17.0, 17.0));
			float dots = mix(0.55, smoothstep(0.62 - 0.25 * dial[BEARD_DENSITY], 0.75, each), close * (1.0 - smoothstep(0.03, 0.09, half_px)));
			float how = beard_style == STUBBLE ? (0.30 + 0.55 * dots) * (0.55 + 0.6 * dial[BEARD_LENGTH]) : mix(0.96, 0.72, close);
			vec3 hairs = mix(beard_colour, vec3(0.55), dial[BEARD_GREY] * 0.7);
			c = mix(c, hairs, clamp(whiskers * how, 0.0, 1.0));
			rough = mix(rough, 0.75, whiskers * 0.7);
		}
		// The scalp under the hair.
		if (bare_headed) {
			float grows = smoothstep(-0.25, 1.0, scalp(abs(a), bones.y) + (noise3(p * 3.0) - 0.5) * 0.5 + (noise3(p * 14.0) - 0.5) * 0.7);
			if (hair_style == 1) {
				grows *= 0.16;
			} else if (hair_style == 17) {
				grows *= smoothstep(7.0, 5.0, bones.y);
			} else if (hair_style == 8) {
				grows *= 0.3 + 0.7 * smoothstep(2.6, 2.0, abs(p.x));
			} else {
				grows *= shadowed(abs(a), bones.y) * mix(0.75, 1.0, on_top(abs(a), bones.y));
			}
			// Stubble darkens what it stands on, so by shares and not by adding.
			c *= pow(mix(hair_colour, vec3(0.5), dial[HAIR_GREY] * 0.6) / max(c, vec3(0.01)), vec3(grows * 0.85));
		}

		if (front) {
			// Eyebrows, hair by hair.
			float bx = clamp((ax - 1.05 - 0.5 * dial[BROW_SPACING] + 0.18 * mood.y) / (3.95 + 0.5 * dial[BROW_LENGTH]), -0.2, 1.2);
			float arch = brow_style == 2 ? 0.75 : (brow_style == 1 ? 0.08 : 0.38);
			float by = eye.y + 1.72 + 0.42 * dial[BROW_HEIGHT] + 0.35 * mood.w + arch * sin(PI * clamp(bx * 0.9 + 0.02, 0.0, 1.0)) - 0.42 * bx * bx
					- (0.42 * dial[BROW_TILT] * -1.0 + 0.42 * mood.y) * (1.0 - bx) + 0.25 * dial[BROW_TILT] * -bx;
			float thick = (0.34 + 0.13 * dial[BROW_THICKNESS] + (brow_style == 3 ? 0.13 : 0.0)) * (1.0 - 0.55 * bx * bx) * smoothstep(-0.12, 0.12, bx) * smoothstep(1.12, 0.85, bx);
			float off = (y - by) / max(thick, 0.02);
			vec2 lie = vec2(ax * 2.4 - (y - by) * 3.4 * (1.0 - bx * 0.7), (y - by) * 9.0 + ax * 1.6);
			float strand = noise3(vec3(lie.x * 4.2, lie.y * 1.0, 7.0 + sign(at.x) * 3.0));
			float brow = (1.0 - smoothstep(0.55, 1.15, abs(off) + (strand - 0.5) * 0.7)) * step(bx, 1.15) * step(-0.18, bx);
			brow *= mix(0.92, smoothstep(0.20, 0.55, strand) * 0.95, close);
			if (brow_style == 4 && at.x > 0.0) {
				brow *= smoothstep(0.05, 0.12, abs(ax - 4.0 - (y - by) * 0.5));
			}
			if ((scar == 1 && at.x < 0.0) || (scar == 2 && at.x > 0.0)) {
				brow *= smoothstep(0.05, 0.14, abs(ax - 3.3 - (y - by) * 0.35));
			}
			c = mix(c, brow_colour * (0.75 + 0.6 * strand), brow);
			rough = mix(rough, 0.6, brow);

			// Lips.
			vec4 m = mouth(ax);
			if (m.x < 1.0) {
				float soft = 0.05 + half_px;
				float lip = smoothstep(-soft, soft, m.z - y) * smoothstep(-soft, soft, y - m.w) * smoothstep(1.0, 0.93, m.x);
				float wrinkle = noise3(vec3(ax * 9.0, y * 1.2, 3.0));
				c = mix(c, lip_colour * (0.86 + 0.26 * wrinkle) * (y > m.y ? 0.86 : 1.04), lip * 0.82);
				rough = mix(rough, 0.34 + 0.2 * wrinkle, lip);
				float gap = life.x * 0.42 * pow(max(1.0 - m.x * m.x, 0.0), 0.62);
				float shut = abs(y - m.y) - gap;
				c *= mix(vec3(1.0), vec3(0.34, 0.20, 0.18), (1.0 - smoothstep(0.0, 0.10 + half_px, shut)) * smoothstep(1.02, 0.9, m.x));
				if (gap > 0.02 && shut < 0.0) {
					// Teeth, or what he keeps between them.
					float each = abs(fract(at.x / 0.62 + 0.5) - 0.5);
					float bite = abs(y - m.y + 0.02);
					vec3 teeth = vec3(0.86, 0.82, 0.74) * (0.5 + 0.5 * smoothstep(0.02, 0.09, 0.5 - each)) * smoothstep(0.0, 0.05, bite + 0.01);
					if (guard) {
						teeth = guard_colour * 0.8;
					}
					float in_shade = smoothstep(0.0, 0.16, -shut) * smoothstep(1.0, 0.45, m.x);
					c = mix(vec3(0.05, 0.015, 0.012), teeth, in_shade);
					rough = 0.2;
				}
			}
			// The nostrils are dark, and so is the crease each side.
			vec2 hole = vec2(0.62 + 0.20 * dial[NOSE_WIDTH], tip - 0.90);
			float dark = bump(q - hole, vec2(0.33, 0.19) * (1.0 + 0.28 * dial[NOSTRIL_SIZE]));
			c = mix(c, c * vec3(0.10, 0.05, 0.05), smoothstep(0.30, 0.85, dark));
			shade *= 1.0 - 0.35 * bump(q - vec2(0.0, tip - 1.15), vec2(1.5, 0.35));
			shade *= 1.0 - 0.30 * bump(q - vec2(eye.x - 1.5, eye.y + 0.3), vec2(0.7, 0.9));
			shade *= 1.0 - 0.30 * bump(q - vec2(0.0, m.w - 0.3), vec2(1.6, 0.28));

			// Scars and moles.
			vec2 cut_a = vec2(0.0);
			vec2 cut_b = vec2(0.0);
			switch (scar) {
				case 1: cut_a = vec2(-3.6, eye.y + 2.7); cut_b = vec2(-3.0, eye.y + 1.0); break;
				case 2: cut_a = vec2(3.6, eye.y + 2.7); cut_b = vec2(3.0, eye.y + 1.0); break;
				case 3: cut_a = vec2(-5.4, -1.4); cut_b = vec2(-3.3, -4.6); break;
				case 4: cut_a = vec2(5.4, -1.4); cut_b = vec2(3.3, -4.6); break;
				case 5: cut_a = vec2(1.3, tip - 1.4); cut_b = vec2(1.0, m.y - 0.1); break;
				case 6: cut_a = vec2(-1.3, -9.4); cut_b = vec2(0.3, -10.3); break;
				case 7: cut_a = vec2(-1.0, -0.6); cut_b = vec2(0.9, -1.2); break;
			}
			if (scar > 0) {
				float d = off_line(at + 0.10 * (noise3(p * 3.0) - 0.5), cut_a, cut_b);
				float line = 1.0 - smoothstep(0.035, 0.11, d);
				c = mix(c, mix(skin_colour * 1.25 + 0.05, vec3(0.80, 0.52, 0.47), 0.4), line * 0.85);
				rough = mix(rough, 0.3, line);
			}
			vec2 dot_at = vec2(99.0);
			switch (mole) {
				case 1: dot_at = vec2(-3.9, -2.9); break;
				case 2: dot_at = vec2(3.9, -2.9); break;
				case 3: dot_at = vec2(1.9, tip - 1.9); break;
				case 4: dot_at = vec2(-1.4, -9.2); break;
				case 5: dot_at = vec2(2.2, 4.3); break;
			}
			c = mix(c, skin_colour * vec3(0.30, 0.20, 0.17), 1.0 - smoothstep(0.10, 0.16, length(at - dot_at)));

			// What he puts on.
			if (eye_black > 0) {
				vec2 s = q - vec2(3.35, eye.y - 1.85 - 0.0);
				s.y -= 0.10 * s.x;
				float grease = 0.0;
				if (eye_black == 1) {
					grease = (1.0 - smoothstep(1.15, 1.20, abs(s.x))) * (1.0 - smoothstep(0.36, 0.41, abs(s.y)));
				} else if (eye_black == 2) {
					float rub = noise3(vec3(s.x * 2.0, s.y * 7.0, 2.0));
					grease = (1.0 - smoothstep(0.8, 1.7, abs(s.x) + 0.6 * rub)) * (1.0 - smoothstep(0.25, 0.65, abs(s.y) + 0.35 * rub)) * 0.95;
				} else {
					float drip = noise3(vec3(ax * 3.1, 1.0, 4.0));
					grease = smoothstep(0.35, 0.0, abs(ax - 3.4) - 1.3) * smoothstep(eye.y - 1.2, eye.y - 1.45, y) * smoothstep(-6.4 + 3.4 * drip, -6.0 + 3.4 * drip, y);
				}
				c = mix(c, vec3(0.018), grease);
				rough = mix(rough, eye_black == 1 ? 0.85 : 0.55, grease);
			}
			if (nose_strip > 0) {
				float strip = (1.0 - smoothstep(1.55, 1.60, ax)) * (1.0 - smoothstep(0.42, 0.46, abs(y - tip - 1.35 + 0.22 * ax * 0.5)));
				c = mix(c, nose_strip == 1 ? vec3(0.88) : vec3(0.05), strip);
				rough = mix(rough, 0.8, strip);
			}

			// The eye itself.
			vec2 e = in_eye(q);
			vec2 lid = lids(e.x);
			float open = min(lid.x - e.y, e.y - lid.y);
			float edge = half_px * 0.8 + 0.012;
			float seen = smoothstep(-edge, edge, open);
			// Lashes, and the wet rim of the lower lid.
			float lash = exp(-pow((e.y - lid.x) / 0.075, 2.0)) * smoothstep(1.75, 1.35, abs(e.x) / eye_scale());
			c = mix(c, vec3(0.035, 0.022, 0.018), lash * 0.88);
			c = mix(c, c * vec3(1.05, 0.72, 0.68), exp(-pow((e.y - lid.y + 0.05) / 0.07, 2.0)) * 0.6 * smoothstep(1.6, 1.2, abs(e.x) / eye_scale()));
			if (seen > 0.0) {
				float ball = EYEBALL * eye_scale();
				vec2 d = (at - vec2(sign(at.x) * eye.x, eye.y)) / ball;
				vec3 out_ = vec3(d, sqrt(max(1.0 - dot(d, d), 0.0)));
				float beat = floor(TIME * 0.7 + life.z * 3.7);
				vec2 wander = (vec2(hash31(vec3(beat, life.z, 1.0)), hash31(vec3(beat, life.z, 2.0))) - 0.5) * vec2(0.55, 0.16) * life.y;
				vec3 gaze = normalize(vec3(wander.x - 0.03 * sign(at.x), wander.y, 1.0));
				float r = length(out_ - gaze);
				float iris = 0.475 * (1.0 + 0.14 * dial[IRIS_SIZE]);
				float px = half_px / ball + 0.012;
				vec3 white = mix(vec3(0.80, 0.77, 0.74), vec3(0.72, 0.42, 0.38), smoothstep(0.75, 1.15, length(d)) * 0.55);
				float veins = smoothstep(0.62, 0.70, noise3(vec3(d.x * 5.0, d.y * 16.0, life.z)));
				white = mix(white, vec3(0.70, 0.36, 0.33), veins * 0.22 * smoothstep(0.5, 0.9, length(d)));
				vec2 ring = out_.xy - gaze.xy;
				float turn = atan(ring.y, ring.x);
				float fibres = noise3(vec3(cos(turn) * 9.0, sin(turn) * 9.0, r * 5.0));
				float in_r = r / iris;
				vec3 coloured = eye_colour * (0.75 + 1.0 * fibres) * mix(1.7, 0.8, smoothstep(0.35, 0.95, in_r));
				coloured = mix(coloured, eye_colour * 0.18, smoothstep(0.80, 1.0, in_r));
				coloured *= smoothstep(0.38 - px, 0.42 + px, in_r);
				vec3 whole = mix(coloured, white, smoothstep(iris - px, iris + px, r));
				// Under the upper lid it is darker.
				whole *= mix(0.42, 1.0, smoothstep(0.0, 0.34, lid.x - e.y)) * mix(0.8, 1.0, smoothstep(0.0, 0.1, e.y - lid.y));
				float corner = smoothstep(0.80, 1.0, -e.x / (1.48 * eye_scale() * (1.0 + 0.13 * dial[EYE_WIDTH])));
				whole = mix(whole, vec3(0.62, 0.33, 0.30), corner);
				c = mix(c, whole, seen);
				// The light in it.
				vec2 glint = out_.xy - gaze.xy - vec2(0.13, 0.17);
				EMISSION = vec3(0.55) * smoothstep(0.075 + px, 0.05, length(glint)) * seen * smoothstep(0.0, 0.05, lid.x - e.y);
				vec3 wet = normalize(vec3(out_.xy + (out_.xy - gaze.xy) * 0.5 * smoothstep(iris, 0.0, r), out_.z));
				n = normalize(mix(n, normalize(to_view * vec3(wet.x, wet.y, -wet.z)), seen));
				rough = mix(rough, 0.08, seen);
				spec = mix(spec, 0.6, seen);
			}
		}
		if (band) {
			float over = 5.3 + 0.8 * dial[FOREHEAD_HEIGHT] - 0.55 * (1.0 - cos(a));
			float cloth = 1.0 - smoothstep(1.35, 1.42, abs(bones.y - over));
			c = mix(c, band_colour * (0.88 + 0.12 * sin(bones.y * 26.0)), cloth);
			rough = mix(rough, 0.95, cloth);
		}
		// Light does not get far under the chin.
		shade *= mix(1.0, 0.72, smoothstep(JAW, JAW + 0.07, v) * smoothstep(1.6, 0.4, abs(a)));
	}

	ALBEDO = c;
	NORMAL = n;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	AO = shade;
	AO_LIGHT_AFFECT = 0.55;
	RIM = 0.10;
	RIM_TINT = 0.7;
}
