shader_type spatial;
// The player's arms are cut from the wizard: his blue coat becomes a russet work shirt,
// and gardening gloves are painted over the skin.
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float gloved = 0.0;
uniform vec3 glove : source_color = vec3(0.45, 0.27, 0.13);

void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float light = dot(c, vec3(0.299, 0.587, 0.114));
	float coat = max(smoothstep(0.0, 0.03, c.b - c.r), 1.0 - smoothstep(0.12, 0.22, light));
	c = mix(c, vec3(1.7, 0.72, 0.42) * (max(light, 0.06) + 0.015), coat);
	float skin = (1.0 - coat) * smoothstep(0.10, 0.2, c.r - c.g) * smoothstep(0.35, 0.5, c.r);
	c = mix(c, glove * (0.35 + light * 1.1), skin * gloved);
	ALBEDO = c * 0.8;
	ROUGHNESS = 0.85;
}
