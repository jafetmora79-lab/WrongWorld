shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.6 + world.x * 0.35 + world.z * 0.27) + 0.4 * sin(TIME * 3.1 + world.z);
	VERTEX.x += sway * 0.07 * UV.y;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
