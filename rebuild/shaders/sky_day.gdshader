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
	// Soft coastal mist on the horizon lip, same sky pass. The throw eye
	// still reads a blue band, not a white sheet.
	float mist = 1.0 - smoothstep(0.0, 0.07, abs(up));
	vec3 mist_col = mix(vec3(0.70, 0.82, 0.90), vec3(0.12, 0.17, 0.28), night_k);
	col = mix(col, mist_col, mist * 0.28);
	// A thin warm lip. The throw camera only sees the low sky, so it must stay blue.
	float lip = 1.0 - smoothstep(0.0, 0.05, h);
	col = mix(col, vec3(0.90, 0.84, 0.74), lip * 0.14 * (1.0 - night_k));

	if (up > 0.0) {
		// The 8° throw eye frames roughly the first 25° above the horizon.
		// dir.xz barely changes across that patch, so a low-frequency field
		// was one flat value and the sky stayed a gradient. Azimuth and
		// elevation put two or three cumulus masses in the framed band.
		// Still the same sky() pass. No extra mesh.
		float az = atan(dir.x, dir.z);
		float elev = asin(clamp(up, -1.0, 1.0));
		// Several masses across the ~40° the throw camera actually frames.
		vec2 uv = vec2(az * 6.0, elev * 18.0);
		float low_band = smoothstep(0.01, 0.045, up) * (1.0 - smoothstep(0.10, 0.24, up));
		float high_band = smoothstep(0.07, 0.14, up) * (1.0 - smoothstep(0.24, 0.42, up));
		float ridge = 0.5 + 0.5 * sin(az * 14.0 + elev * 22.0 + 0.6);
		float mass_n = fbm(uv + vec2(1.6, 0.35));
		float puff_n = fbm(uv * 1.8 + vec2(7.4, 2.8));
		float high_n = fbm(uv * 0.7 + vec2(4.2, 11.0));
		mass_n = mix(mass_n, ridge, 0.55);
		float mass = smoothstep(0.48, 0.62, mass_n);
		float puff = smoothstep(0.52, 0.66, puff_n);
		float high = smoothstep(0.50, 0.64, high_n);
		vec3 sun = normalize(sun_dir);
		vec3 nrm = normalize(vec3(dir.x * 0.35, 0.62 + up, dir.z * 0.35));
		float lit = clamp(dot(nrm, sun) * 0.7 + 0.38, 0.0, 1.0);
		vec3 shade = vec3(0.40, 0.55, 0.74);
		vec3 light = vec3(1.0, 0.99, 0.97);
		vec3 warm = vec3(1.0, 0.93, 0.82);
		float day = 1.0 - night_k;
		// Darker base, then a lit top, so the mass separates from the pale horizon.
		col = mix(col, shade, clamp(mass * low_band, 0.0, 0.78) * day);
		col = mix(col, light, clamp(puff * mass * low_band, 0.0, 0.88) * day);
		col = mix(col, warm, clamp(puff * mass * low_band * smoothstep(0.62, 0.9, lit), 0.0, 0.35) * day);
		col = mix(col, vec3(0.97, 0.98, 1.0), clamp(high * high_band, 0.0, 0.5) * day);
	}

	vec3 sdir = normalize(sun_dir);
	float sun_d = max(dot(dir, sdir), 0.0);
	float disc = smoothstep(0.9986, 0.9997, sun_d);
	float glow = pow(sun_d, 36.0);
	col += vec3(1.0, 0.96, 0.84) * (disc * 0.7 + glow * 0.10) * (1.0 - night_k);

	// Night only. Same sky() pass: no mesh, no extra draw.
	// No TIME, so the radiance cubemap still bakes once.
	// The sea path is the -Z lane (x = 0). The moon sits on that azimuth,
	// about 15° up, so the night-pier eye finds it above the shimmer.
	if (night_k > 0.5 && up > 0.0) {
		vec3 mdir = normalize(vec3(0.0, 0.268, -1.0));
		float md = max(dot(dir, mdir), 0.0);
		// About 60% of the v65 soft radius (acos 0.9984 is ~3.2°). The limb
		// is a narrow smoothstep, not the old soft edge. No TIME.
		float moon_disc = smoothstep(0.99948, 0.99962, md);
		vec3 moon_rgt = normalize(cross(mdir, vec3(0.0, 1.0, 0.0)));
		vec3 moon_upv = cross(moon_rgt, mdir);
		vec2 muv = vec2(dot(dir, moon_rgt), dot(dir, moon_upv)) / 0.024;
		float mare = fbm(muv * 2.3 + vec2(1.6, 3.4));
		float pit = smoothstep(0.46, 0.68, fbm(muv * 5.2 + vec2(7.2, 1.8)));
		float limb_dark = mix(1.0, 0.74, smoothstep(0.42, 1.05, length(muv)));
		vec3 silver = vec3(0.84, 0.86, 0.90);
		vec3 warm = vec3(0.72, 0.68, 0.62);
		vec3 moon_col = mix(warm, silver, smoothstep(0.32, 0.70, mare));
		moon_col *= limb_dark * (1.0 - pit * 0.16);
		float halo = pow(md, 48.0);
		float wide = pow(md, 14.0);
		col += moon_col * moon_disc * 0.62 * night_k;
		col += vec3(0.48, 0.58, 0.74) * halo * 0.14 * night_k;
		col += vec3(0.16, 0.22, 0.34) * wide * 0.07 * night_k;

		// Cells are a few degrees wide so a pinprick survives the radiance bake.
		float az = atan(dir.x, dir.z);
		float elev = asin(clamp(up, -1.0, 1.0));
		vec2 cell = vec2(az * 16.0, elev * 22.0);
		vec2 id = floor(cell);
		vec2 f = fract(cell) - 0.5;
		float h = hash12(id);
		float on = step(0.90, h);
		vec2 jit = vec2(hash12(id + 17.0), hash12(id + 41.0)) - 0.5;
		vec2 dlt = f - jit * 0.55;
		float rd = length(dlt);
		float mag = hash12(id + 5.0);
		float core = smoothstep(0.20, 0.02, rd) * on;
		float pin = smoothstep(0.07, 0.0, rd) * on;
		float bright = step(0.45, mag);
		float spike = (smoothstep(0.03, 0.0, abs(dlt.x)) + smoothstep(0.03, 0.0, abs(dlt.y)));
		spike *= smoothstep(0.22, 0.04, rd) * on * bright;
		float elev_fade = smoothstep(0.05, 0.14, up);
		float moon_mask = 1.0 - smoothstep(0.9984, 0.99962, md);
		vec3 star_col = mix(vec3(0.82, 0.90, 1.0), vec3(1.0, 0.95, 0.86), step(0.58, hash12(id + 9.0)));
		float tw = 0.55 + 0.45 * mag;
		col += star_col * (pin * 0.85 + core * 0.28 + spike * 0.20) * tw * night_k * elev_fade * moon_mask;
	}

	if (up < 0.0) {
		vec3 gnd = mix(vec3(0.55, 0.70, 0.72), vec3(0.04, 0.06, 0.10), night_k);
		col = mix(hor, gnd, clamp(-up * 1.8, 0.0, 1.0));
	}
	COLOR = col;
}
