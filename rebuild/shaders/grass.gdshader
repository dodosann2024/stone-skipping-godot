shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Instanced meadow. UV.y is 0 at the root and 1 at the tip. The root stays put.

uniform float game_time = 0.0;
uniform float night_k = 0.0;
uniform float sway_amp = 0.05;

varying float tip;
varying vec3 world_pos;

void vertex() {
	tip = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos = w;
	float gust = sin(game_time * 1.25 + w.x * 0.48 + w.z * 0.41);
	float rustle = sin(game_time * 2.05 + w.z * 1.15 + w.x * 0.2) * 0.35;
	float sway = (gust + rustle) * sway_amp * tip * tip;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.62;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float speckle = fract(sin(dot(world_pos.xz, vec2(19.1, 73.7))) * 43758.5453);
	c *= mix(0.92, 1.06, speckle);
	c = mix(c, vec3(0.10, 0.16, 0.14), night_k);
	ALBEDO = c;
	ROUGHNESS = 0.9;
}

void light() {
	// Both sides of a blade share one normal. abs() keeps the back face lit
	// on the compatibility renderer, which has no FRONT_FACING in light().
	float ndl = clamp(abs(dot(NORMAL, LIGHT)) * 0.72 + 0.28, 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR;
}
