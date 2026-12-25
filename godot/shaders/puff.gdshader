shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// One ball of magic smoke: soft at the rim, lighter on top. Its colour comes with the particle.

varying float up;

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	float rim = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = COLOR.rgb * mix(0.62, 1.18, smoothstep(-0.8, 0.8, up));
	ALPHA = smoothstep(0.08, 0.85, rim) * COLOR.a;
}
