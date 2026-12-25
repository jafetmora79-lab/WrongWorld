shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// The blur behind something that is whirled round.

uniform float at = 0.0;           // where it is now, in radians
uniform float strength = 0.0;
uniform float tail = 2.6;         // radians

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float behind = mod(at - atan(-p.y, p.x), TAU);
	float fade = pow(clamp(1.0 - behind / tail, 0.0, 1.0), 1.6);
	float band = smoothstep(0.52, 0.72, r) * (1.0 - smoothstep(0.90, 1.0, r));
	float lines = 0.65 + 0.35 * sin(r * 90.0);
	ALBEDO = vec3(0.90, 0.95, 1.0);
	ALPHA = fade * band * lines * strength;
}
