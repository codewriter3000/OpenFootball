shader_type spatial;
// The people in the stands. Which part of him a point is on is in UV.x
// (0 = shirt, 1 = skin, 2 = hair or cap, 3 = legs); his shirt is the colour of
// the instance, and his own numbers are the custom data.

uniform float cheer : hint_range(0.0, 1.0) = 0.0;     // 1 = the whole house is on its feet and jumping

varying vec3 dress;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;            // x = when he moves, y = skin, z = hair, w = how lively
	vec3 skin = mix(vec3(0.62, 0.40, 0.28), vec3(0.10, 0.055, 0.035), own.y);
	vec3 hair = mix(vec3(0.025, 0.02, 0.018), vec3(0.22, 0.13, 0.06), own.z);
	vec3 shirt = pow(COLOR.rgb, vec3(2.2));
	dress = UV.x < 0.5 ? shirt : (UV.x < 1.5 ? skin : (UV.x < 2.5 ? (own.z > 0.7 ? shirt * 0.8 : hair) : vec3(0.03, 0.035, 0.05)));
	float t = TIME * mix(1.5, 4.0, own.w) + own.x * 40.0;
	VERTEX.y += max(0.0, sin(t)) * 0.07 * own.w * step(0.1, VERTEX.y);
	VERTEX.x += sin(t * 0.37) * 0.03 * VERTEX.y;
	// A jump of its own on top, so that nobody skips when it starts or stops.
	float hop = abs(sin(TIME * mix(4.5, 7.0, own.w) + own.x * 60.0));
	VERTEX.y += hop * cheer * mix(0.12, 0.42, own.x);
	VERTEX.x += sin(TIME * mix(4.0, 6.0, own.w) + own.y * 40.0) * 0.10 * cheer * VERTEX.y;
}

void fragment() {
	ALBEDO = dress;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
