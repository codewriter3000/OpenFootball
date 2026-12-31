// Tattoos, drawn rather than painted: each is a pattern worked out from a place
// on the skin. The numbers follow PlayerLook's lists.

float ink_edge(float d) {
	float w = clamp(fwidth(d), 0.01, 0.25);
	return smoothstep(w, -w, d);
}

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float seg = 6.2831853 / 5.0;
	a = abs(mod(a + seg * 0.5, seg) - seg * 0.5);
	vec2 q = length(p) * vec2(sin(a), cos(a));
	// The edge from a point of the star to the notch beside it.
	vec2 tip = vec2(0.0, r);
	vec2 notch = 0.42 * r * vec2(sin(seg * 0.5), cos(seg * 0.5));
	vec2 e = notch - tip;
	return ((q.x - tip.x) * -e.y + (q.y - tip.y) * e.x) / length(e);
}

// `p` runs round the limb and up it, in steps about the size of a palm's
// breadth; `tall` is how far the design reaches each way.
float tattoo(int which, vec2 p, float tall) {
	float d = 1.0;
	float in_reach = abs(p.y) - tall;
	switch (which) {
		case 1:   // stripes, or a band
			d = abs(abs(p.y) - 0.35) - 0.10;
			d = min(d, abs(p.y) - 0.05);
			break;
		case 2:   // waves
			d = abs(fract(p.y * 1.6 + 0.22 * sin(p.x * 4.0)) - 0.5) - 0.16;
			break;
		case 3: { // flames
			float lick = 0.55 * abs(sin(p.x * 2.6 + 0.5 * sin(p.y * 3.0))) + 0.35 * abs(sin(p.x * 4.7 + 1.0));
			d = max(p.y + 0.55 - 1.3 * lick, -(p.y + 0.95 - 0.9 * lick));
			break;
		}
		case 4: { // stars
			vec2 cell = floor(p * 1.25);
			vec2 q = fract(p * 1.25) - 0.5;
			float r = 0.24 + 0.2 * fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
			d = star(q, r);
			break;
		}
		case 5: { // vines
			float stem = abs(p.x * 0.8 - 0.35 * sin(p.y * 3.2) - floor(p.x * 0.8 - 0.35 * sin(p.y * 3.2) + 0.5)) - 0.045;
			vec2 q = vec2(p.x * 0.8 - 0.35 * sin(p.y * 3.2), p.y * 2.0);
			q.x -= floor(q.x + 0.5);
			q.y = fract(q.y) - 0.5;
			vec2 leaf = vec2(abs(q.x) - 0.17, q.y - 0.4 * abs(q.x));
			d = min(stem, length(leaf * vec2(1.0, 2.1)) - 0.13);
			break;
		}
		case 6: { // scales
			vec2 q = p * vec2(1.5, 1.9);
			float row = floor(q.y);
			q.x = fract(q.x + 0.5 * mod(row, 2.0)) - 0.5;
			q.y = fract(q.y);
			d = abs(length(vec2(q.x, q.y - 0.95)) - 0.62) - 0.075;
			break;
		}
	}
	return ink_edge(max(d, in_reach));
}

float face_tattoo(int which, vec2 at, vec2 eye) {
	float d = 1.0;
	switch (which) {
		case 1: d = star(at - vec2(4.7, -1.9), 0.62); break;
		case 2: d = max(abs(at.y - eye.y - 3.0 - 0.1 * at.x) - 0.07, abs(at.x - 3.4) - 1.5); break;
		case 3: d = max(abs(abs(at.x) - 0.45) - 0.09, abs(at.y + 9.9) - 0.9); break;
		case 4: d = max(abs(fract(at.y * 0.8 + 0.2 * sin(at.x * 3.0)) - 0.5) - 0.14, max(5.2 - at.x, abs(at.y - 2.6) - 1.7)); break;
	}
	return ink_edge(d);
}
