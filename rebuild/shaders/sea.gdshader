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
// xy = stone on the water, zw = horizontal velocity. Zero when it is in the air.
uniform vec4 skim = vec4(0.0);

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
	if (age < 0.0 || age > 1.4) {
		return col;
	}
	float dist = length(p - r.xy);
	float rad = 0.55 + age * 2.15;
	float band = abs(dist - rad);
	// Crisp leading edge, a softer shoulder, and a second ring inside it.
	float edge = exp(-band * band / 0.034);
	float soft = exp(-band * band / 0.09) * 0.55;
	float rad2 = max(rad * 0.62, 0.12);
	float band2 = abs(dist - rad2);
	float edge2 = exp(-band2 * band2 / 0.006);
	float fade = 1.0 - smoothstep(0.55, 1.35, age);
	col = mix(col, vec3(0.82, 0.92, 0.96), (soft + edge2 * 0.35) * fade);
	col = mix(col, vec3(1.0, 1.0, 1.0), clamp((edge * 1.9 + edge2 * 1.45) * fade, 0.0, 1.0));
	// Foam patch holds about a second, then thins out.
	float foam = exp(-dist * dist / (0.07 + age * 0.16)) * (1.0 - smoothstep(0.12, 1.05, age));
	col = mix(col, vec3(0.98, 0.99, 1.0), foam * 0.95);
	// A short glint where the stone touched, gone before the ring has widened.
	float spark = exp(-dist * dist / 0.012) * (1.0 - smoothstep(0.0, 0.22, age));
	return col + vec3(1.0, 0.97, 0.86) * spark * 0.85;
}

vec3 skim_wake(vec2 p, vec3 col) {
	vec2 vel = skim.zw;
	float spd = length(vel);
	if (spd < 1.4) {
		return col;
	}
	vec2 dir = vel / spd;
	vec2 rel = p - skim.xy;
	float along = dot(rel, dir);
	if (along > 0.2 || along < -4.4) {
		return col;
	}
	float side = length(rel - dir * along);
	float band = exp(-side * side / 0.032);
	float tail = smoothstep(-4.4, -0.45, along) * (1.0 - smoothstep(-0.22, 0.2, along));
	return mix(col, vec3(1.0, 1.0, 1.0), clamp(band * tail * 0.96, 0.0, 0.96));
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
	vec3 sky = vec3(0.82, 0.89, 0.90);
	col = mix(col, sky, fres * 0.16);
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
	col = skim_wake(p, col);

	// Opaque past the shoreline so a terrain tile cannot show through as a hard rectangle.
	float alpha = mix(0.8, 0.98, smoothstep(0.0, 1.4, max(d, 0.0)));
	alpha = clamp(alpha + foam * 0.15, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
	ROUGHNESS = mix(0.12, 0.62, foam);
	SPECULAR = 0.5;
}
