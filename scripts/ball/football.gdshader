shader_type spatial;
// Leather with four panels, a white band round each end and laces on top.
// Measured before the mesh is stretched: a ball of radius 0.125, points along z.

varying vec3 at;

void vertex() {
	at = VERTEX / 0.125;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float within(float d, float edge) {
	float w = fwidth(d) + 0.0001;
	return 1.0 - smoothstep(edge - w, edge + w, d);
}

void fragment() {
	float round_it = atan(at.x, at.y);               // 0 along the top
	vec2 skin = vec2(round_it * 9.0, at.z * 15.0);
	float pebble = hash(floor(skin * 4.0));
	float near = 1.0 - smoothstep(0.1, 0.5, fwidth(skin.x * 4.0));
	vec3 c = vec3(0.36, 0.135, 0.055) * mix(1.0, 0.82 + 0.36 * pebble, near);
	float seam = abs(fract(round_it / 1.5707963 + 0.5) - 0.5);
	c *= 1.0 - 0.45 * within(seam, 0.012);
	float band = within(abs(abs(at.z) - 0.60), 0.045) * step(0.0, at.y);
	float lace = within(abs(at.x), 0.022) * within(abs(at.z), 0.36);
	float bar = within(abs(fract(at.z / 0.09) - 0.5) * 0.09, 0.020) * within(abs(at.x), 0.12) * within(abs(at.z), 0.33);
	float white = max(band, max(lace, bar) * step(0.0, at.y));
	ALBEDO = mix(c, vec3(0.86, 0.85, 0.81), white);
	ROUGHNESS = mix(0.52, 0.75, white);
	SPECULAR = 0.4;
}
