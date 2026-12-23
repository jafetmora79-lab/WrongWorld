shader_type spatial;
// The player's arms: a russet work shirt with a canvas cuff, and skin that
// gardening gloves can cover. The model says which is which (red skin, green cuff,
// blue sleeve); only the skin still uses the wizard's paint.
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float gloved = 0.0;
uniform vec3 glove : source_color = vec3(0.45, 0.27, 0.13);

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 skin = texture(paint, UV).rgb;
	float light = dot(skin, vec3(0.299, 0.587, 0.114));
	skin = mix(skin, glove * (0.35 + light * 1.1), gloved) * 0.8;
	// a loose weave, fading out before it can shimmer
	vec2 grid = UV * 900.0;
	float weave = mix(0.5 + 0.25 * (sin(grid.x) + sin(grid.y)), 0.5, clamp(length(fwidth(grid)) * 0.5, 0.0, 1.0));
	vec3 canvas = vec3(0.40, 0.28, 0.15) * (0.88 + weave * 0.24);
	vec3 shirt = vec3(0.27, 0.075, 0.045) * (0.8 + weave * 0.4);
	vec3 cloth = mix(shirt, canvas, step(0.5, COLOR.g / max(COLOR.g + COLOR.b, 0.001)));
	ALBEDO = COLOR.r > 0.5 ? skin : cloth;
	ROUGHNESS = 0.85;
}
