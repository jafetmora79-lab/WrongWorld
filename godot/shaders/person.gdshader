shader_type spatial;
render_mode cull_disabled;
// The sculpted people: everything is in the one painted picture, shadows included.

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 colour = texture(paint, UV).rgb;
	colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.86) * 0.70;
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	// a little light round the edge, so people stand out from what is behind them
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = colour * (rim * 0.45 + 0.03);
}

// Matte and soft: light creeps a little past the edge, nothing shines, and a
// round cheek never throws a ragged shadow on itself.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float soft = clamp((facing + 0.35) / 1.35, 0.0, 1.0);
	float shade = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, smoothstep(0.05, 0.45, facing)) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * shade * soft / PI;
}
