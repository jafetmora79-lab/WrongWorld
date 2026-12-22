shader_type spatial;

uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec2 map_from;
uniform vec2 map_size;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float big = noise(world.xz * 0.045) * 0.7 + noise(world.xz * 0.19) * 0.3;
	float fine = noise(world.xz * 2.3) * 0.6 + noise(world.xz * 9.0) * 0.4;
	vec3 colour = mix(vec3(0.10, 0.20, 0.045), vec3(0.24, 0.31, 0.08), big);
	colour = mix(colour, vec3(0.25, 0.18, 0.09), smoothstep(0.72, 0.9, noise(world.xz * 0.11 + 31.0)) * 0.6);
	colour *= 0.75 + fine * 0.5;
	vec2 uv = (world.xz - map_from) / map_size;
	float shade = texture(shade_map, uv).r * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	ALBEDO = colour * mix(1.0, 0.45, clamp(shade * 1.3, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
