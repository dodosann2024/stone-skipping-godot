shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
// Palm trunk. Vertex color separates bark, frond and fruit. Rings stay in the shader.

uniform float night_k = 0.0;
uniform float fade = 1.0;

varying vec3 local_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	bool leaf = COLOR.g > COLOR.r + 0.04;
	bool fruit = COLOR.r > 0.58 && COLOR.b > 0.18 && COLOR.g < COLOR.r;
	vec3 c = COLOR.rgb;
	float rough = 0.84;
	if (!leaf && !fruit) {
		float y = local_pos.y;
		float ang = atan(local_pos.z, local_pos.x);
		float ring_f = y * 7.6;
		float ring_i = floor(ring_f);
		float ring_u = fract(ring_f);
		float groove = smoothstep(0.0, 0.08, ring_u) * (1.0 - smoothstep(0.08, 0.2, ring_u));
		float lip = smoothstep(0.1, 0.22, ring_u) * (1.0 - smoothstep(0.34, 0.62, ring_u));
		float scar_a = fract(ring_i * 0.173) * 6.28318 + ring_i * 0.22;
		float dang = abs(atan(sin(ang - scar_a), cos(ang - scar_a)));
		float scar = smoothstep(1.05, 0.22, dang) * lip;
		float fiber = vnoise(vec2(ang * 2.4, y * 14.0));
		c *= mix(0.86, 1.08, fiber);
		c *= mix(0.74, 1.0, lip);
		c = mix(c, c * vec3(0.58, 0.5, 0.42), groove * 0.9);
		c = mix(c, vec3(0.29, 0.2, 0.13), scar * 0.55);
		vec3 radial = normalize(vec3(local_pos.x, 0.0, local_pos.z) + vec3(0.0001, 0.0, 0.0));
		float slope = ring_u - 0.2;
		vec3 n = normalize(radial + vec3(0.0, 0.2 - slope * 0.55, 0.0));
		n = normalize(n - radial * scar * 0.28 + vec3(0.0, groove * 0.12, 0.0));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		rough = mix(0.9, 0.58, lip * 0.65);
		rough = mix(rough, 0.96, groove);
	}
	c = mix(c, vec3(0.09, 0.14, 0.16), night_k);
	ALBEDO = c;
	ROUGHNESS = rough;
	ALPHA = fade;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
