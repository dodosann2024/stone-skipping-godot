shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Instanced meadow. UV.y is 0 at the root and 1 at the tip. The root stays put.
// Vertex color carries the clump: dark meadow at the base, sunlit tip at the end.
// Flowers share this shader, so the gradient is in the mesh, not a forced green.

uniform float game_time = 0.0;
uniform float night_k = 0.0;
uniform float sway_amp = 0.05;

varying float tip;
varying vec3 world_pos;

void vertex() {
	tip = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos = w;
	float gust = sin(game_time * 1.15 + w.x * 0.42 + w.z * 0.37);
	float rustle = sin(game_time * 1.85 + w.z * 0.95 + w.x * 0.18) * 0.32;
	float bend = tip * tip;
	float sway = (gust + rustle) * sway_amp * bend;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.55;
	// A soft bow, strongest through the middle of the blade.
	VERTEX.y += sin(tip * 3.14159) * sway * 0.45;
}

void fragment() {
	vec3 c = COLOR.rgb;
	// The base sits in the sheet instead of reading as a lit card.
	c *= mix(0.84, 1.0, smoothstep(0.0, 0.28, tip));
	float speckle = fract(sin(dot(world_pos.xz, vec2(19.1, 73.7))) * 43758.5453);
	c *= mix(0.94, 1.05, speckle);
	// Warm the tips that the mesh already painted pale. Petals stay cream.
	c = mix(c, c * vec3(1.04, 1.03, 0.92), smoothstep(0.7, 1.0, tip) * 0.22);
	c = mix(c, vec3(0.10, 0.16, 0.14), night_k);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}

void light() {
	// Both sides of a blade share one normal. abs() keeps the back face lit
	// on the compatibility renderer, which has no FRONT_FACING in light().
	float ndl = clamp(abs(dot(NORMAL, LIGHT)) * 0.62 + 0.38, 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR;
}
