shader_type spatial;
// The whole playing surface, worked out from where on the field a point is:
// grass, mowing, wear, end zones, and every line and number. The lines are
// measured and not drawn, so they stay clean from any distance.

#include "grass.gdshaderinc"

uniform vec4 end_far : source_color;      // the end zone at -Z
uniform vec4 end_near : source_color;     // and at +Z
uniform vec4 line_colour : source_color = vec4(0.93, 0.94, 0.92, 1.0);
uniform sampler2D digits : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float half_width = 26.67;
uniform float goal_z = 50.0;
uniform float end_depth = 10.0;
uniform float hash_x = 3.08;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float numbers(vec2 p, vec2 dx, vec2 dy) {
	float line = round(p.y / 10.0) * 10.0;
	if (abs(line) > goal_z - 5.0) {
		return 0.0;
	}
	// Read from the nearer sideline: `along` runs left to right, `down` to the reader.
	float side = p.x < 0.0 ? -1.0 : 1.0;
	float along = -side * (p.y - line);
	float down = abs(p.x) - (half_width - 10.0);
	float yards = goal_z - abs(line);
	vec2 cell = vec2(1.60, 2.24);
	float apart = 0.98;
	float which = along < 0.0 ? floor(yards / 10.0 + 0.01) : 0.0;
	vec2 q = vec2(abs(along) - apart, down) / cell;
	q.x = along < 0.0 ? -q.x : q.x;
	float ink = 0.0;
	if (abs(q.x) < 0.5 && abs(q.y) < 0.5) {
		vec2 uv = vec2((which + clamp(q.x + 0.5, 0.02, 0.98)) * 0.1, q.y + 0.5);
		vec2 k = 1.0 / (cell * vec2(10.0, 1.0));
		float d = textureGrad(digits, uv, dx.yx * k, dy.yx * k).r;
		float soft = clamp(max(length(dx), length(dy)) * 1.1, 0.02, 0.5);
		ink = smoothstep(0.5 - soft, 0.5 + soft, d);
	}
	// The arrow, on the side of the nearer goal line.
	if (abs(line) > 1.0) {
		float out_to = (p.y - line) * sign(line) - 2.05;
		float foot = max(length(dx), length(dy));
		float half_h = 0.34 * (1.0 - out_to / 0.75);
		if (out_to > 0.0 && out_to < 0.75) {
			ink = max(ink, band(down + 0.45, half_h, foot));
		}
	}
	return ink;
}

void fragment() {
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	vec2 foot = max(sqrt(dx * dx + dy * dy), vec2(0.0005));
	float ax = abs(at.x);
	float az = abs(at.y);
	float end_z = goal_z + end_depth;

	float g = blades(at);
	float p = patches(at);
	float close = 1.0 - smoothstep(0.02, 0.12, max(foot.x, foot.y));

	// Grass. Which way the blades were laid makes the stripes; they shine more
	// looking one way than the other, as mown grass does.
	float stripe = mod(floor(at.y / 5.0), 2.0) * 2.0 - 1.0;
	float edge = fract(at.y / 5.0) - 0.5;
	stripe *= 1.0 - smoothstep(0.47, 0.5, abs(edge));
	vec3 grass = mix(vec3(0.030, 0.105, 0.022), vec3(0.062, 0.175, 0.036), g);
	grass *= 1.0 + 0.13 * stripe * step(az, goal_z);
	grass = mix(grass, grass * vec3(1.35, 1.10, 0.85), smoothstep(0.45, 0.75, p) * 0.55);
	// Worn down the middle, between the numbers, where the game is played.
	float wear = (1.0 - smoothstep(3.0, 15.0, ax)) * (1.0 - smoothstep(20.0, 52.0, az));
	grass = mix(grass, vec3(0.125, 0.145, 0.050) * (0.7 + 0.6 * g), wear * smoothstep(0.45, 0.72, p * 0.7 + g * 0.3) * 0.42);
	vec3 c = grass;

	// End zones: painted, so flatter, but still grass underneath.
	bool inside = ax < half_width && az < end_z;
	if (inside && az > goal_z) {
		vec3 colour = (at.y < 0.0 ? end_far : end_near).rgb;
		c = mix(grass, colour * (0.72 + 0.50 * g) * (0.93 + 0.14 * p), 0.93);
	}
	if (ax > half_width + 1.83 || az > end_z + 1.83) {
		c *= 0.86;
	}

	// Lines.
	float ink = 0.0;
	if (ax < half_width && az < goal_z + 1.0) {
		float five = at.y - round(at.y / 5.0) * 5.0;
		float goal = band(az - goal_z, 0.111, foot.y);
		ink = max(goal, az < goal_z - 1.0 ? band(five, 0.055, foot.y) : 0.0);
		// A yard apart, four rows of them.
		float one = at.y - round(at.y);
		float hashes = band(ax - hash_x, 0.333, foot.x) + band(ax - half_width + 0.50, 0.333, foot.x);
		if (az < goal_z - 0.5) {
			ink = max(ink, band(one, 0.055, foot.y) * hashes);
		}
		// Where a try is snapped from.
		ink = max(ink, band(az - (goal_z - 2.0), 0.055, foot.y) * band(ax, 0.5, foot.x));
		ink = max(ink, numbers(at, dx, dy));
	}
	// The border, six feet wide all the way round.
	vec2 outside = vec2(ax - half_width, az - end_z);
	float border = max(band(outside.x - 0.915, 0.915, foot.x) * step(az, end_z + 1.83),
		band(outside.y - 0.915, 0.915, foot.y) * step(ax, half_width + 1.83));
	ink = max(ink, border);
	// The dashes the substitutes stand behind.
	float dash = step(fract(at.y), 0.5) * step(az, 25.0);
	ink = max(ink, band(outside.x - 3.8, 0.10, foot.x) * dash);
	c = mix(c, line_colour.rgb * (0.80 + 0.28 * g), paint(ink, g));

	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
	// Tufts: lean the surface about by the grain, near to.
	if (close > 0.0) {
		float e = 0.012;
		vec2 lean = vec2(blades(at + vec2(e, 0.0)) - g, blades(at + vec2(0.0, e)) - g) / e;
		vec3 n = normalize(vec3(-lean.x * 0.035, 1.0, -lean.y * 0.035));
		NORMAL = normalize(mix(NORMAL, mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * n, close));
	}
}
