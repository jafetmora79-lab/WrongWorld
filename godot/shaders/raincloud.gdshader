shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// Many round puffs, each fading out at its rim, so together they make one soft cloud.
uniform float night = 0.0;

varying float up;

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	float rim = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 under = vec3(0.20, 0.25, 0.36);
	vec3 above = vec3(0.72, 0.78, 0.88);
	ALBEDO = mix(under, above, smoothstep(-0.7, 0.8, up)) * COLOR.rgb * mix(1.0, 0.25, night);
	ALPHA = smoothstep(0.12, 0.95, rim) * 0.62;
}
