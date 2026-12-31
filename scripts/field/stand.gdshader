shader_type spatial;
// The decks. What a face is comes in the vertex colour's alpha: a row of seats
// (1), a step you walk on (0.5), or plain wall in the colour given (0). UV.x
// is yards along the row, measured at the front, so the aisles run straight up.

uniform vec4 seat : source_color;
uniform float aisle_every = 15.0;
uniform float aisle_wide = 1.3;
uniform float seat_wide = 0.62;

varying vec4 kind;

void vertex() {
	kind = COLOR;
}

void fragment() {
	float foot = max(fwidth(UV.x), 0.0001);
	float from_aisle = abs(mod(UV.x + aisle_every * 0.5, aisle_every) - aisle_every * 0.5);
	float aisle = clamp((aisle_wide * 0.5 - from_aisle) / foot + 0.5, 0.0, 1.0);
	vec3 concrete = vec3(0.23, 0.235, 0.245);
	vec3 c = pow(kind.rgb, vec3(2.2));
	if (kind.a > 0.75) {
		// Backs of seats, with a gap between each and the next.
		float gap = abs(fract(UV.x / seat_wide) - 0.5) * 2.0;
		float soft = foot / seat_wide * 2.0;
		float back = 1.0 - smoothstep(0.84 - soft, 0.84 + soft, gap);
		back = mix(back, 0.84, clamp(soft * 0.8, 0.0, 1.0)) * smoothstep(0.10, 0.18, UV.y);
		c = mix(mix(concrete * 0.55, seat.rgb, back), concrete * 1.35, aisle);
	} else if (kind.a > 0.25) {
		c = mix(concrete * 0.75, concrete * 1.35, aisle);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
