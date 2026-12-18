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
// Individual uniforms: the compatibility renderer drops updates to a vec4 array.
uniform vec4 trail0 = vec4(0.0);
uniform vec4 trail1 = vec4(0.0);
uniform vec4 trail2 = vec4(0.0);
uniform vec4 trail3 = vec4(0.0);
uniform vec4 trail4 = vec4(0.0);
uniform vec4 trail5 = vec4(0.0);
uniform vec4 trail6 = vec4(0.0);
uniform vec4 trail7 = vec4(0.0);
uniform vec4 td0 = vec4(0.0);
uniform vec4 td1 = vec4(0.0);
uniform vec4 td2 = vec4(0.0);
uniform vec4 td3 = vec4(0.0);
uniform vec4 td4 = vec4(0.0);
uniform vec4 td5 = vec4(0.0);
uniform vec4 td6 = vec4(0.0);
uniform vec4 td7 = vec4(0.0);
// Aim preview. xy = world xz, z > 0.8 is a landing ring, w > 0.5 live.
uniform vec4 guide0 = vec4(0.0);
uniform vec4 guide1 = vec4(0.0);
uniform vec4 guide2 = vec4(0.0);
uniform vec4 guide3 = vec4(0.0);
uniform vec4 guide4 = vec4(0.0);
uniform vec4 guide5 = vec4(0.0);
// Matched to the daytime sky horizon. Night swaps it from script.
uniform vec3 horizon_color = vec3(0.62, 0.80, 0.92);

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
	if (age < 0.0 || age > 3.6) {
		return col;
	}
	float dist = length(p - r.xy);
	// One bright crest and a soft inner ring. The hole stays deep blue so each bounce counts.
	float rad = 0.28 + age * 1.45;
	float fade = pow(1.0 - smoothstep(0.18, 3.3, age), 1.05);
	float c0 = exp(-pow((dist - rad) / 0.20, 2.0)) * fade;
	float c1 = exp(-pow((dist - rad * 0.55) / 0.14, 2.0)) * fade * 0.55;
	float crest = max(c0, c1);
	return mix(col, vec3(0.93, 0.98, 1.0), clamp(crest * 0.92, 0.0, 0.78));
}

vec3 _foam_seg(vec2 p, vec2 a, vec2 b, float age, vec3 col) {
	vec2 ab = b - a;
	float len2 = dot(ab, ab);
	if (len2 < 0.09) {
		return col;
	}
	float along = clamp(dot(p - a, ab) / len2, 0.0, 1.0);
	float side = length(p - (a + ab * along));
	float width = mix(0.52, 0.28, along);
	float core = exp(-pow(side / (width * 0.42), 2.0));
	float soft = exp(-pow(side / width, 2.0)) * 0.7;
	// Lingering skim. Still readable past the later bounces, gone by about 4 s.
	float fade = pow(1.0 - smoothstep(0.20, 4.2, age), 1.05);
	float ends = smoothstep(0.0, 0.04, along) * (1.0 - smoothstep(0.90, 1.0, along));
	ends = max(ends, 0.7);
	float k = clamp((core * 0.95 + soft) * fade * ends, 0.0, 0.92);
	return mix(col, vec3(0.97, 0.99, 0.98), k);
}

vec3 _point_wake(vec2 p, vec4 a, vec4 d, float t, vec3 col) {
	if (a.w < 0.5) {
		return col;
	}
	vec2 dir = d.xy;
	if (dot(dir, dir) < 0.04) {
		dir = vec2(0.0, -1.0);
	}
	dir = normalize(dir);
	// A short tail, not a sheet that joins the next bounce. The ring is what you count.
	col = _foam_seg(p, a.xy - dir * 2.2, a.xy + dir * 0.35, t - a.z, col);
	float age = t - a.z;
	float fade = pow(1.0 - smoothstep(0.15, 4.2, age), 1.05);
	float rad = 0.42 + age * 1.15;
	float knot = exp(-pow(length(p - a.xy) / 0.26, 2.0)) * fade;
	float ring = exp(-pow((length(p - a.xy) - rad) / 0.14, 2.0)) * fade;
	float mark = clamp(max(knot * 0.95, ring * 0.92), 0.0, 0.94);
	return mix(col, vec3(0.96, 0.99, 1.0), mark);
}

vec3 _join(vec2 p, float t, vec3 col, vec4 a, vec4 b) {
	if (a.w < 0.5 || b.w < 0.5) {
		return col;
	}
	return _foam_seg(p, a.xy, b.xy, t - a.z, col);
}


vec3 skim_wake(vec2 p, float t, vec3 col) {
	// Constant indices. The compatibility renderer rejects a loop index on a uniform array.
	col = _point_wake(p, trail0, td0, t, col);
	col = _point_wake(p, trail1, td1, t, col);
	col = _point_wake(p, trail2, td2, t, col);
	col = _point_wake(p, trail3, td3, t, col);
	col = _point_wake(p, trail4, td4, t, col);
	col = _point_wake(p, trail5, td5, t, col);
	col = _point_wake(p, trail6, td6, t, col);
	col = _point_wake(p, trail7, td7, t, col);
	col = _join(p, t, col, trail0, trail1);
	col = _join(p, t, col, trail1, trail2);
	col = _join(p, t, col, trail2, trail3);
	col = _join(p, t, col, trail3, trail4);
	col = _join(p, t, col, trail4, trail5);
	col = _join(p, t, col, trail5, trail6);
	col = _join(p, t, col, trail6, trail7);
	// A short head on the stone itself, between the bounces.
	vec2 vel = skim.zw;
	float spd = length(vel);
	if (spd > 1.2) {
		vec2 dir = vel / spd;
		col = _foam_seg(p, skim.xy - dir * 2.4, skim.xy + dir * 0.15, 0.12, col);
	}
	return col;
}

vec3 guide_dot(vec4 g, vec2 p, vec3 col) {
	if (g.w < 0.5) {
		return col;
	}
	float dist = length(p - g.xy);
	float contact = step(0.8, g.z);
	float rad = mix(0.16, 0.34, contact);
	float ring = exp(-pow((dist - rad) / 0.05, 2.0));
	float bead = exp(-pow(dist / (rad * 0.62), 2.0));
	// Landings are open rings. The path is a row of small beads, not a disc.
	float a = mix(bead * 0.85, ring * 0.95, contact);
	vec3 tint = mix(vec3(0.78, 0.94, 0.97), vec3(0.96, 0.99, 1.0), contact);
	return mix(col, tint, clamp(a, 0.0, 0.72));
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

	// The 8° eye used to catch a white sheet just past the first splash.
	// Keep the glint under the old caps, and quiet it in that near lane.
	float lane = length(wpos.xz - vec2(0.0, -38.0));
	float near_skip = 1.0 - smoothstep(5.0, 16.0, lane);
	float glint = pow(max(dot(nw, normalize(vec3(0.35, 0.58, -0.73))), 0.0), 96.0);
	float glint_k = 0.020 * (1.0 - near_skip * 0.92);
	col += vec3(1.0, 0.97, 0.88) * glint * glint_k * (1.0 - night_k) * (1.0 - foam * 0.85);
	float spark = pow(max(dot(nw, normalize(vec3(-0.52, 0.74, 0.22))), 0.0), 140.0);
	col += vec3(1.0, 0.99, 0.94) * spark * 0.012 * (1.0 - night_k) * (1.0 - near_skip * 0.9);
	// After the lighting, so the ring stays a bright edge instead of a tint.
	col = ripple_at(ripple0, p, t, col);
	col = ripple_at(ripple1, p, t, col);
	col = ripple_at(ripple2, p, t, col);
	col = ripple_at(ripple3, p, t, col);
	col = ripple_at(ripple4, p, t, col);
	col = ripple_at(ripple5, p, t, col);
	col = skim_wake(p, t, col);
	col = guide_dot(guide0, p, col);
	col = guide_dot(guide1, p, col);
	col = guide_dot(guide2, p, col);
	col = guide_dot(guide3, p, col);
	col = guide_dot(guide4, p, col);
	col = guide_dot(guide5, p, col);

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
