shader_type spatial;
// Seen only by the map's camera: red where growth remains, green where clean.
render_mode cull_back, specular_disabled;

uniform sampler2D mask : filter_nearest, repeat_disable;

varying float amount;

void vertex() {
	float row = floor(UV.y + 0.5);
	float growth = floor((row + 0.5) / 1000.0);
	amount = texelFetch(mask, ivec2(int(UV.x + 0.5), int(row - growth * 1000.0)), 0).r;
	VERTEX += NORMAL * 0.4;
}

void fragment() {
	vec3 colour = amount > 0.25 ? vec3(0.72, 0.09, 0.06) : vec3(0.16, 0.78, 0.24);
	ALBEDO = colour;
	EMISSION = colour * 0.04;
}
