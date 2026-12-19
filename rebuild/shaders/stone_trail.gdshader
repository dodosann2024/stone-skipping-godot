shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, unshaded, shadows_disabled;
// Soft mist ribbon behind the skipping stone. Peak stays under the rings.
// Peak is a constant: a material uniform left unset reads as 0 and the ribbon vanishes.

const float PEAK = 0.38;

void fragment() {
	// COLOR.r is 0 at the tail and 1 at the stone. COLOR.g is 0 on the core
	// and 1 on the rim, so the ribbon fades across its width.
	float along = clamp(COLOR.r, 0.0, 1.0);
	float rim = clamp(COLOR.g, 0.0, 1.0);
	float tail = exp(-1.55 * (1.0 - along));
	float edge = exp(-rim * rim * 2.2);
	float head = smoothstep(0.0, 0.04, along);
	float a = PEAK * tail * edge * head;
	ALBEDO = vec3(0.90, 0.96, 1.0);
	ALPHA = clamp(a, 0.0, PEAK);
}
