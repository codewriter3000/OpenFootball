// What the turf and everything painted on it have in common: the look of the
// grass at a spot, so that paint sits on the blades and not on a sheet of card.

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;

// Blades and clumps, about 0 to 1 with a middle of a half. `p` in yards.
float blades(vec2 p) {
	float fine = texture(grain, p * vec2(0.9, 0.55)).r;
	float finer = texture(grain, p.yx * vec2(1.7, 2.6) + 0.37).r;
	return fine * 0.55 + finer * 0.45;
}

// Slow changes over yards.
float patches(vec2 p) {
	return texture(grain, p * 0.021).r * 0.6 + texture(grain, p.yx * 0.057 + 0.2).r * 0.4;
}

// How much of a pixel `foot` wide is covered by a line of this half width.
float band(float from_middle, float half_width, float foot) {
	return clamp((from_middle + half_width) / foot + 0.5, 0.0, 1.0)
		- clamp((from_middle - half_width) / foot + 0.5, 0.0, 1.0);
}

// Paint over grass: worn thin where the blades stand up through it.
float paint(float cover, float grass) {
	return cover * mix(0.80, 1.0, smoothstep(0.25, 0.60, grass));
}
