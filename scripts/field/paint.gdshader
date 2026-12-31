shader_type spatial;
render_mode cull_disabled;
// Letters painted on the turf.

#include "grass.gdshaderinc"

uniform vec4 colour : source_color;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float g = blades(at);
	ALBEDO = mix(vec3(0.045, 0.13, 0.03), colour.rgb * (0.76 + 0.40 * g), paint(1.0, g));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
