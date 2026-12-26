shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Grass and flowers. No holes to cut, so it stays cheap however much there is.

global uniform vec3 walker;
global uniform vec2 season;       // autumn, snow: only the opening film turns the year (slice/film.gd)

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// gusts run across the meadow
	float gust = sin(TIME * 0.7 + world.x * 0.06 + world.z * 0.09) * 0.5 + 0.5;
	float sway = sin(TIME * 1.6 + world.x * 0.35 + world.z * 0.27) + 0.4 * sin(TIME * 3.1 + world.z);
	VERTEX.x += (sway * 0.05 + gust * 0.09) * UV.y;
	vec2 off = world.xz - walker.xz;
	float push = (1.0 - smoothstep(0.15, 0.95, length(off))) * step(abs(world.y - walker.y - 0.2), 1.0) * UV.y;
	if (push > 0.0) {
		vec2 out_ = normalize(off + vec2(0.001));
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(out_.x * 0.34, -0.26, out_.y * 0.34) * push;
	}
	float patch_ = sin(world.x * 0.21 + 1.3) * sin(world.z * 0.17) + 0.5 * sin(world.x * 0.53 + world.z * 0.41);
	COLOR.rgb *= mix(vec3(0.86, 0.95, 0.85), vec3(1.22, 1.06, 0.92), patch_ * 0.4 + 0.5);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 colour = mix(COLOR.rgb, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)) * vec3(1.9, 1.25, 0.35), season.x * 0.75);
	ALBEDO = mix(colour, vec3(0.52, 0.58, 0.70), season.y * 0.88);
	ROUGHNESS = 1.0;
}
