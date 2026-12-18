shader_type sky;
// Static tropical sky. No TIME, so the radiance cubemap bakes once.
// Clouds are computed in the existing sky pass. No extra geometry.

uniform float night_k = 0.0;
uniform vec3 sun_dir = vec3(0.25, 0.72, 0.45);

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

float fbm(vec2 p) {
	float n = vnoise(p);
	n += 0.5 * vnoise(p * 2.05 + vec2(3.1, 1.7));
	n += 0.25 * vnoise(p * 4.1 + vec2(8.2, 2.4));
	return n / 1.75;
}

void sky() {
	vec3 dir = EYEDIR;
	float up = dir.y;
	vec3 top = mix(vec3(0.28, 0.52, 0.86), vec3(0.02, 0.045, 0.11), night_k);
	vec3 mid = mix(vec3(0.42, 0.66, 0.90), vec3(0.06, 0.10, 0.20), night_k);
	vec3 hor = mix(vec3(0.62, 0.78, 0.92), vec3(0.10, 0.15, 0.26), night_k);
	float h = clamp(up, 0.0, 1.0);
	vec3 col = mix(hor, mid, smoothstep(0.0, 0.16, h));
	col = mix(col, top, smoothstep(0.08, 0.55, h));
	// A thin warm lip. The throw camera only sees the low sky, so it must stay blue.
	float lip = 1.0 - smoothstep(0.0, 0.05, h);
	col = mix(col, vec3(0.90, 0.84, 0.74), lip * 0.14 * (1.0 - night_k));

	if (up > 0.0) {
		// The 8° camera frames only the first ~20° of sky. Keep the puffs round there.
		vec2 uv = dir.xz / (up + 0.48);
		float n = fbm(uv * 0.085 + vec2(1.4, 0.3));
		float n2 = fbm(uv * 0.085 + vec2(5.2, 1.6));
		float puff = smoothstep(0.40, 0.58, n);
		float billow = smoothstep(0.46, 0.72, n2);
		vec3 sun = normalize(sun_dir);
		vec3 nrm = normalize(vec3(dir.x * 0.35, 0.85, dir.z * 0.35));
		float lit = clamp(dot(nrm, sun) * 0.65 + 0.45, 0.0, 1.0);
		vec3 cloud = mix(vec3(0.55, 0.68, 0.82), vec3(1.0, 0.97, 0.90), lit);
		float mask = puff * (0.72 + 0.28 * billow);
		mask *= smoothstep(0.0, 0.06, up);
		mask *= (1.0 - night_k);
		col = mix(col, cloud, clamp(mask, 0.0, 0.88));
	}

	vec3 sdir = normalize(sun_dir);
	float sun_d = max(dot(dir, sdir), 0.0);
	float disc = smoothstep(0.9986, 0.9997, sun_d);
	float glow = pow(sun_d, 36.0);
	col += vec3(1.0, 0.96, 0.84) * (disc * 0.7 + glow * 0.10) * (1.0 - night_k);

	if (up < 0.0) {
		vec3 gnd = mix(vec3(0.55, 0.70, 0.72), vec3(0.04, 0.06, 0.10), night_k);
		col = mix(hor, gnd, clamp(-up * 1.8, 0.0, 1.0));
	}
	COLOR = col;
}
