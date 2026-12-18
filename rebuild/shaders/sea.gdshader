shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
// v40 water colours, depth steps, breaker and lace. No discard.

uniform float game_time = 0.0;
uniform float night_k = 0.0;
varying vec3 wpos;

float island_r(float th) {
	return 19.0 + 2.2 * sin(2.0 * th + 0.6) + 1.6 * sin(3.0 * th + 1.9) + 0.9 * sin(5.0 * th + 0.3);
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
float lace(vec2 q, float thin) {
	float a = abs(vnoise(q) - 0.5);
	float b = abs(vnoise(q * 2.17 + vec2(5.2, 1.3)) - 0.5);
	float w = mix(0.11, 0.028, thin);
	float l = (1.0 - smoothstep(w * 0.3, w, a)) * 0.8 + (1.0 - smoothstep(w * 0.25, w * 0.8, b)) * 0.55;
	float holes = smoothstep(0.25 + thin * 0.45, 0.6 + thin * 0.3, vnoise(q * 0.43 + vec2(2.7, 8.1)));
	return clamp(l, 0.0, 1.0) * holes;
}

const vec2 WK0 = vec2(0.82, 0.57);
const vec2 WK1 = vec2(-0.45, 0.89);
const vec2 WK2 = vec2(0.97, -0.24);
const vec2 WK3 = vec2(-0.71, -0.70);
const vec3 C_SHALLOW = vec3(0.16, 0.42, 0.44);
const vec3 C_MID = vec3(0.09, 0.30, 0.36);
const vec3 C_DEEP = vec3(0.05, 0.18, 0.28);
const vec3 C_ABYSS = vec3(0.03, 0.10, 0.18);
uniform float cheap = 1.0;
uniform vec4 ripple0 = vec4(0.0);
uniform vec4 ripple1 = vec4(0.0);
uniform vec4 ripple2 = vec4(0.0);
uniform vec4 ripple3 = vec4(0.0);
uniform vec4 ripple4 = vec4(0.0);
uniform vec4 ripple5 = vec4(0.0);
// xy = stone on the water, zw = horizontal velocity. Zero when it is in the air.
uniform vec4 skim = vec4(0.0);
// Bounce points, oldest first. xy = world xz, z = birth time, w > 0.5 when live.
uniform vec4 trail[8];
// Matched to the daytime sky horizon. Night swaps it from script.
uniform vec3 horizon_color = vec3(0.98, 0.88, 0.76);

void vertex() {
	vec3 v = VERTEX;
	float t = game_time;
	v.y += sin(dot(WK0, VERTEX.xz) * 0.55 + t * 0.9) * 0.07;
	v.y += sin(dot(WK1, VERTEX.xz) * 0.8 + t * 1.15) * 0.045;
	v.y += sin(dot(WK2, VERTEX.xz) * 0.32 - t * 0.7) * 0.035;
	wpos = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	VERTEX = v;
}

vec3 ripple_at(vec4 r, vec2 p, float t, vec3 col) {
	if (r.w < 0.5) {
		return col;
	}
	float age = t - r.z;
	if (age < 0.0 || age > 1.55) {
		return col;
	}
	float dist = length(p - r.xy);
	// Opens to about 1.6 m, then fades. A crest, not a filled disc.
	float rad = 0.16 + age * 0.92;
	float rad2 = max(rad * 0.58, 0.08);
	float band = abs(dist - rad);
	float band2 = abs(dist - rad2);
	float fade = pow(1.0 - smoothstep(0.28, 1.45, age), 1.15);
	float crest = exp(-band * band / 0.0036) * fade;
	float crest2 = exp(-band2 * band2 / 0.0055) * fade * 0.55;
	float shoulder = exp(-band * band / 0.018) * fade * 0.22;
	vec3 tint = vec3(0.72, 0.94, 0.93);
	col = mix(col, tint, clamp(shoulder + crest2 * 0.5, 0.0, 0.38));
	col = mix(col, vec3(0.93, 0.99, 0.98), clamp(crest * 0.62, 0.0, 0.48));
	return col;
}

vec3 _streak(vec2 p, vec2 a, vec2 b, float age, vec3 col) {
	vec2 ab = b - a;
	float len2 = dot(ab, ab);
	if (len2 < 0.04) {
		return col;
	}
	float along = clamp(dot(p - a, ab) / len2, 0.0, 1.0);
	vec2 closest = a + ab * along;
	float side = length(p - closest);
	float width = mix(0.16, 0.07, along);
	float band = exp(-side * side / (width * width));
	float soft = exp(-side * side / (width * width * 4.0)) * 0.45;
	float fade = 1.0 - smoothstep(1.4, 3.8, age);
	float ends = smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(0.9, 1.0, along));
	ends = max(ends, 0.4);
	vec3 foam = vec3(0.94, 0.98, 0.97);
	return mix(col, foam, clamp((band * 0.55 + soft) * fade * ends, 0.0, 0.58));
}

vec3 _join(vec2 p, float t, vec3 col, vec4 a, vec4 b) {
	if (a.w < 0.5 || b.w < 0.5) {
		return col;
	}
	return _streak(p, a.xy, b.xy, t - a.z, col);
}


vec3 skim_wake(vec2 p, float t, vec3 col) {
	// Constant indices. The compatibility renderer rejects a loop index on a uniform array.
	col = _join(p, t, col, trail[0], trail[1]);
	col = _join(p, t, col, trail[1], trail[2]);
	col = _join(p, t, col, trail[2], trail[3]);
	col = _join(p, t, col, trail[3], trail[4]);
	col = _join(p, t, col, trail[4], trail[5]);
	col = _join(p, t, col, trail[5], trail[6]);
	col = _join(p, t, col, trail[6], trail[7]);
	// A short head on the stone itself. The segments above join the bounces.
	vec2 vel = skim.zw;
	float spd = length(vel);
	if (spd > 1.2) {
		vec2 dir = vel / spd;
		col = _streak(p, skim.xy - dir * 1.35, skim.xy, 0.15, col);
	}
	return col;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = game_time;
	float d = length(p) - island_r(atan(p.y, p.x));
	float r0 = island_r(-1.5707963);
	float sea_end = -(r0 + 13.5);
	float shore = -(r0 - 3.2);
	// Past the pier the play camera looks out to sea. Push that water to abyss
	// so the 35 degree view has a gradient, not one cyan field.
	float past = clamp((sea_end - p.y) / 16.0, 0.0, 1.0);
	float depth = clamp(max(d, 0.0) * 0.22, 0.0, 6.0);
	depth = max(depth, past * 5.2);
	vec3 col = mix(C_SHALLOW, C_MID, smoothstep(0.05, 1.3, depth));
	col = mix(col, C_DEEP, smoothstep(1.6, 3.6, depth));
	col = mix(col, C_ABYSS, smoothstep(3.8, 5.6, depth));
	float lip = smoothstep(1.4, 0.05, d) * smoothstep(-0.35, 0.2, d);
	col = mix(col, vec3(0.55, 0.72, 0.58), lip * 0.62);
	float crest = 0.5 + 0.5 * sin(dot(WK0, p) * 0.85 + t * 0.75);
	crest += 0.35 * sin(dot(WK1, p) * 1.4 - t * 0.6);
	col = mix(col * vec3(0.78, 0.86, 0.9), col, clamp(crest, 0.0, 1.0) * 0.45);
	if (cheap < 0.5) {
		col *= 1.0 + (vnoise(p * 0.35 + vec2(t * 0.02, 0.0)) - 0.5) * 0.08;
		float shall = smoothstep(1.7, 0.08, max(d, 0.0)) * smoothstep(-0.2, 0.4, d);
		vec2 cuv = p * 1.4 + vec2(t * 0.11, -t * 0.08);
		float cau = vnoise(cuv) * vnoise(cuv * 1.8 + vec2(2.0, t * 0.05));
		cau = smoothstep(0.26, 0.58, cau);
		col += vec3(0.58, 0.82, 0.7) * cau * shall * 0.2 * (1.0 - night_k);
	}

	vec2 g = WK0 * 1.6 * 0.055 * cos(dot(WK0, p) * 1.6 + t * 1.3);
	g += WK1 * 2.3 * 0.04 * cos(dot(WK1, p) * 2.3 + t * 1.7);
	if (cheap < 0.5) {
		g += WK2 * 3.7 * 0.022 * cos(dot(WK2, p) * 3.7 + t * 2.3);
		// Finest ripple is sub-pixel on the far sea. The water around the boy keeps it.
		if (length((wpos - CAMERA_POSITION_WORLD).xz) < 26.0) {
			g += WK3 * 5.9 * 0.012 * cos(dot(WK3, p) * 5.9 + t * 2.9);
		}
	}
	g *= mix(0.55, 1.0, smoothstep(0.0, 4.0, d));
	vec3 nw = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float ndl = clamp(dot(nw, normalize(vec3(0.45, 0.82, 0.28))) * 0.5 + 0.5, 0.0, 1.0);
	col *= mix(0.68, 1.12, ndl);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// A low throw eye is nearly grazing. A pale sky reflection turns the
	// whole lane to milk. Reflect a blue, and only a little of it.
	vec3 sky = vec3(0.45, 0.70, 0.78);
	col = mix(col, sky, fres * 0.05);
	col = mix(col, vec3(0.06, 0.12, 0.22), night_k * 0.72);

	float foam = 0.0;
	if (cheap > 0.5) {
		float shore_band = exp(-pow((d - 0.12) / 0.32, 2.0));
		shore_band *= 0.6 + 0.4 * sin(p.x * 1.5 + t * 0.7);
		foam = clamp(shore_band * smoothstep(0.9, 0.05, abs(d)), 0.0, 1.0);
	} else {
		float cyc = fract(t * 0.105 + vnoise(p * 0.18) * 0.6 + atan(p.y, p.x));
		float roll = smoothstep(0.45, 1.0, cyc);
		float dl = mix(2.6, 0.05, roll);
		float form = smoothstep(0.5, 0.68, cyc) * (1.0 - smoothstep(0.9, 1.0, cyc));
		float band = exp(-pow((d - dl) / 0.22, 2.0)) * form;
		vec2 rn = p * 3.6 + normalize(p + vec2(0.01)) * (roll * 6.0);
		band *= 0.55 + 0.45 * lace(rn * 0.7, 0.0);
		float spent = smoothstep(0.0, 0.06, cyc) * (1.0 - smoothstep(0.06, 0.55, cyc));
		float drift = lace(p * 3.1 + vec2(t * 0.05, t * 0.03), mix(0.3, 0.9, 1.0 - spent));
		drift *= (1.0 - smoothstep(0.1, 1.4, d)) * smoothstep(-0.3, 0.15, d) * (0.15 + 0.35 * spent);
		float open_lace = 0.0;
		if (length((wpos - CAMERA_POSITION_WORLD).xz) < 22.0) {
			open_lace = lace(p * 0.55 + vec2(t * 0.02, -t * 0.015), 0.7) * past * 0.2;
		}
		float breathe = 0.62 + 0.38 * sin(t * 0.65 + p.x * 0.4);
		float lip_d = 0.02 + 0.045 * sin(t * 0.5 + p.x * 0.25);
		float lip_foam = exp(-pow((d - lip_d) / 0.09, 2.0));
		lip_foam *= breathe * (0.42 + 0.58 * lace(p * 4.4 + vec2(t * 0.07, 0.0), 0.22));
		foam = clamp(max(max(max(band, drift), open_lace), lip_foam * 0.8), 0.0, 1.0);
	}
	vec3 foam_col = mix(vec3(0.97, 0.99, 1.0), vec3(0.28, 0.34, 0.44), night_k);
	col = mix(col, foam_col, foam * mix(0.92, 0.4, night_k));

	float glint = pow(max(dot(nw, normalize(vec3(0.35, 0.58, -0.73))), 0.0), 36.0);
	col += vec3(1.0, 0.97, 0.88) * glint * 0.07 * (1.0 - night_k) * (1.0 - foam * 0.65);
	float spark = pow(max(dot(nw, normalize(vec3(-0.52, 0.74, 0.22))), 0.0), 64.0);
	col += vec3(1.0, 0.99, 0.94) * spark * 0.045 * (1.0 - night_k);
	// After the lighting, so the ring stays a bright edge instead of a tint.
	col = ripple_at(ripple0, p, t, col);
	col = ripple_at(ripple1, p, t, col);
	col = ripple_at(ripple2, p, t, col);
	col = ripple_at(ripple3, p, t, col);
	col = ripple_at(ripple4, p, t, col);
	col = ripple_at(ripple5, p, t, col);
	col = skim_wake(p, t, col);

	// Near and mid water stay deep turquoise through the skip lane.
	// Haze is 0 until 90 m, then meets the sky only between 90 m and 220 m.
	float cam_d = length((wpos - CAMERA_POSITION_WORLD).xz);
	float haze_k = smoothstep(90.0, 220.0, cam_d);
	col = mix(col, horizon_color, haze_k);

	// Opaque past the shoreline so a terrain tile cannot show through as a hard rectangle.
	// The skip water stays opaque. Only the mesh edge, past the colour blend, dissolves.
	float alpha = mix(0.8, 0.98, smoothstep(0.0, 1.4, max(d, 0.0)));
	alpha = clamp(alpha + foam * 0.15, 0.0, 1.0);
	float edge = smoothstep(210.0, 255.0, cam_d);
	alpha *= (1.0 - edge);
	ALBEDO = col;
	ALPHA = alpha;
	// 0.12 roughness mirrored the sun into a white sheet from the 8° throw eye.
	ROUGHNESS = mix(0.48, 0.72, foam);
	SPECULAR = 0.16;
}
