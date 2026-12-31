shader_type sky;
// A fine afternoon: blue overhead, haze low down, broken cloud drifting off.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

float cloud(vec2 p) {
	return texture(grain, p * 0.055).r * 0.55 + texture(grain, p * 0.13 + 0.31).r * 0.28 + texture(grain, p * 0.37).r * 0.17;
}

void sky() {
	float up = EYEDIR.y;
	vec3 c = mix(vec3(0.50, 0.66, 0.84), vec3(0.075, 0.21, 0.56), pow(clamp(up, 0.0, 1.0), 0.55));
	if (up < 0.0) {
		c = mix(vec3(0.42, 0.52, 0.60), vec3(0.055, 0.085, 0.05), smoothstep(0.0, 0.25, -up));
	}
	float to_sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	if (up > 0.01) {
		vec2 p = EYEDIR.xz / (up + 0.12);
		float d = cloud(p);
		float cover = smoothstep(0.50, 0.68, d) * smoothstep(0.01, 0.16, up);
		// Thicker toward the middle, and so greyer underneath.
		vec3 lit = mix(vec3(1.0, 0.99, 0.96), vec3(0.62, 0.67, 0.75), smoothstep(0.58, 0.82, d));
		c = mix(c, lit, cover * 0.88);
	}
	c += vec3(1.0, 0.82, 0.55) * pow(to_sun, 24.0) * 0.16;
	c += vec3(1.0, 0.93, 0.80) * smoothstep(0.9994, 0.9998, to_sun) * 8.0;
	COLOR = c;
}
