shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Sand, grass, wet shore and wood planks. No discard. Vertex color marks wood.

uniform float game_time = 0.0;
uniform float night_k = 0.0;
uniform float cheap = 1.0;
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lantern_pos = vec3(1.32, 1.88, -28.0);
varying vec3 wpos;
varying float lit_gain;

float island_r(float th) {
	return 19.0 + 2.2 * sin(2.0 * th + 0.6) + 1.6 * sin(3.0 * th + 1.9) + 0.9 * sin(5.0 * th + 0.3);
}
float shore_d(vec2 p) {
	return length(p) - island_r(atan(p.y, p.x));
}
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
float sea_y(vec2 p, float t) {
	return 0.03 * sin(dot(vec2(0.82, 0.57), p) * 0.5 + t * 0.9) + 0.02 * sin(dot(vec2(-0.45, 0.89), p) * 0.8 + t * 1.2);
}
float lace(vec2 q, float thin) {
	float a = abs(vnoise(q) - 0.5);
	float b = abs(vnoise(q * 2.17 + vec2(5.2, 1.3)) - 0.5);
	float w = mix(0.11, 0.025, thin);
	float l = (1.0 - smoothstep(w * 0.3, w, a)) * 0.8 + (1.0 - smoothstep(w * 0.25, w * 0.8, b)) * 0.55;
	return clamp(l, 0.0, 1.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	lit_gain = 1.0;
	vec2 p = wpos.xz;
	float t = game_time;
	bool wood = COLOR.r > 0.48 && COLOR.b < 0.32 && COLOR.r > COLOR.g;
	vec3 c;
	float rough = 0.92;
	if (wood) {
		// The photo already has boards, gaps and nails. Extra floor()/hash
		// grain flipped plank to plank on iPhone mediump: a world z around
		// -30 has no stable fraction, so the deck strobed every frame.
		// Coordinates are shifted into a small range before the slow sine.
		vec2 uv = vec2(wpos.x * 0.42, (wpos.z + 40.0) * 1.15);
		c = texture(wood_tex, uv).rgb;
		float z = wpos.z + 40.0;
		float band = sin(z * 0.22) * 0.5 + 0.5;
		c *= mix(0.96, 1.035, band);
		float xshade = sin((wpos.x + 8.0) * 0.5) * 0.5 + 0.5;
		c *= mix(0.985, 1.02, xshade);
		rough = 0.74;
	} else {
		float d = shore_d(p);
		float sand = smoothstep(0.28, 1.05, wpos.y) * smoothstep(-0.8, -6.5, d);
		// Warm gold, under the sun. The old 0.78 cream clipped to white.
		vec3 sand_c = vec3(0.52, 0.38, 0.20);
		sand_c = mix(sand_c, vec3(0.38, 0.27, 0.14), vnoise(p * 1.6));
		sand_c = mix(sand_c, vec3(0.58, 0.43, 0.24), vnoise(p * 0.22));
		vec3 grass_c = vec3(0.16, 0.30, 0.12);
		grass_c = mix(grass_c, vec3(0.26, 0.40, 0.16), vnoise(p * 0.35));
		grass_c = mix(grass_c, vec3(0.11, 0.22, 0.09), vnoise(p * 2.4));
		c = mix(sand_c, grass_c, sand);
		float shore_line = -(island_r(-1.5707963) - 3.2);
		// Painterly meadow so the sheet between clumps matches the grass bases.
		float sunlit = smoothstep(0.42, 0.8, vnoise(p * 0.46));
		c = mix(c, c * vec3(1.14, 1.08, 0.8), sunlit * sand * 0.4);
		float cool = smoothstep(0.52, 0.84, vnoise(p * 0.31 + vec2(8.2, 1.7)));
		c = mix(c, c * vec3(0.8, 0.94, 0.86), cool * sand * 0.26);
		float clover = smoothstep(0.66, 0.86, vnoise(p * 1.48 + vec2(3.1, 7.4)));
		clover *= smoothstep(0.38, 0.74, vnoise(p * 2.9 + vec2(1.4, 5.2)));
		c = mix(c, vec3(0.13, 0.34, 0.14), clover * sand * 0.72);
		float fleck = smoothstep(0.76, 0.93, vnoise(p * 7.4)) * clover;
		c = mix(c, vec3(0.5, 0.66, 0.3), fleck * sand * 0.5);
		float moss = exp(-dot(p - vec2(3.2, 2.2), p - vec2(3.2, 2.2)) * 0.2);
		vec2 ta = vec2(-2.3, shore_line + 6.6);
		vec2 tb = vec2(2.3, shore_line + 7.4);
		vec2 tc = vec2(3.6, shore_line + 4.2);
		vec2 td = vec2(-3.4, shore_line + 5.4);
		moss += exp(-dot(p - ta, p - ta) * 0.5);
		moss += exp(-dot(p - tb, p - tb) * 0.5);
		moss += exp(-dot(p - tc, p - tc) * 0.55);
		moss += exp(-dot(p - td, p - td) * 0.55);
		c = mix(c, c * vec3(0.64, 0.8, 0.7), clamp(moss, 0.0, 1.0) * sand * 0.5);
		float path = (1.0 - smoothstep(0.4, 2.1, abs(p.x))) * smoothstep(shore_line - 0.4, shore_line + 0.6, p.y) * (1.0 - smoothstep(shore_line + 8.0, shore_line + 14.0, p.y));
		vec3 dirt = vec3(0.40, 0.30, 0.16);
		dirt = mix(dirt, vec3(0.32, 0.24, 0.13), vnoise(p * 1.3));
		c = mix(c, dirt, path);
		float clump = smoothstep(0.45, 0.8, vnoise(p * 0.7));
		c = mix(c, c * vec3(0.82, 0.9, 0.78), clump * sand * 0.35);
		float sea = sea_y(p, t);
		float hab = wpos.y - sea;
		// Darkest on the wet lip where the sand meets the sea, fading up the beach.
		float wet_h = 1.0 - smoothstep(0.0, 0.9, hab);
		float wet_d = smoothstep(-3.8, -0.12, d) * (1.0 - smoothstep(0.15, 1.6, d));
		float wet = clamp(wet_h * wet_d, 0.0, 1.0);
		vec3 wet_col = mix(vec3(0.15, 0.12, 0.08), vec3(0.28, 0.22, 0.14), smoothstep(0.0, 0.85, hab));
		c = mix(c, wet_col, wet * 0.92);
		float dry = clamp((1.0 - sand) * (1.0 - wet), 0.0, 1.0);
		lit_gain = mix(1.0, 0.44, dry);
		lit_gain = mix(lit_gain, 0.34, wet * clamp(1.0 - sand, 0.0, 1.0));
		if (cheap < 0.5) {
			// Smooth scales only. floor() made a square cell the close camera read as pixels.
			float fq = fwidth(p.x);
			float fine = (vnoise(p * 14.0) - 0.5) * (1.0 - smoothstep(0.015, 0.07, fq));
			float mid = vnoise(p * 4.5) - 0.5;
			float lift = fine * 0.18 + mid * 0.14;
			// Bright grain on dry sand was climbing into the white clip.
			if (sand < 0.45) {
				lift = min(lift, 0.03);
			}
			c *= 1.0 + lift;
			float cau = vnoise(p * 2.1 + vec2(t * 0.12, -t * 0.07));
			cau = smoothstep(0.5, 0.78, cau) * clamp(wet, 0.0, 1.0);
			c += vec3(0.42, 0.55, 0.4) * cau * 0.16;
			float wash = 0.55 + 0.45 * sin(t * 0.85 + p.x * 0.35);
			float reach = mix(0.0, 0.16, wash);
			float rim = exp(-pow((hab - reach) / 0.055, 2.0));
			rim *= 0.35 + 0.65 * lace(p * 3.2 + vec2(t * 0.06, t * 0.02), 0.28);
			rim *= smoothstep(-0.35, 0.05, d) * (1.0 - smoothstep(0.08, 0.7, d));
			c = mix(c, vec3(0.95, 0.97, 0.96), clamp(rim, 0.0, 0.72));
		} else {
			c = mix(c, vec3(0.93, 0.95, 0.94), clamp(1.0 - smoothstep(0.0, 0.12, abs(hab)), 0.0, 1.0) * smoothstep(-0.4, 0.15, d) * 0.55);
		}
		rough = mix(0.94, 0.32, clamp(wet, 0.0, 1.0));
	}
	vec3 day_c = c;
	if (wood) {
		// Keep the boards brown at night. A full blue crush turned the lamp into mud.
		c = mix(day_c, day_c * vec3(0.16, 0.20, 0.30), night_k);
	} else {
		c = mix(day_c, vec3(0.09, 0.14, 0.16), night_k);
	}
	if (!wood) {
		// A soft slope change so the grass reads as a surface, not a painted sheet.
		float bu = vnoise(p * 3.4) - 0.5;
		float bv = vnoise(p * 3.4 + vec2(6.1, 2.7)) - 0.5;
		NORMAL = normalize(NORMAL + vec3(bu, 0.0, bv) * 0.38);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	vec3 emis = vec3(0.08, 0.12, 0.14) * night_k;
	if (wood) {
		float ld = length(wpos - lantern_pos);
		// Warm pool on the planks, strongest at the post and still readable at the tee.
		float pool = exp(-ld * ld / 9.0) * night_k;
		emis = vec3(0.018, 0.032, 0.055) * night_k + vec3(0.82, 0.40, 0.09) * pool * 0.70;
	}
	EMISSION = emis;
}

void light() {
	// The compatibility renderer skips the default shadow term on a custom
	// spatial shader. ATTENUATION is the directional shadow.
	// Dry sand pulls the sun back so the grain stays gold. Grass and wood stay at 1.
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR * lit_gain;
}
