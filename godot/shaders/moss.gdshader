shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

varying vec3 world;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// a light breeze, stronger at the tips
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.7 + world.x * 0.6 + world.z * 0.4) * 0.025 * UV.y;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float speck = noise(world * 14.0);
	float clump = noise(world * 1.3);
	vec3 colour = COLOR.rgb * (0.7 + speck * 0.55) * (0.8 + clump * 0.45);
	// velvet: moss catches light at glancing angles
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = colour + COLOR.rgb * rim * 0.7;
	ROUGHNESS = 1.0;
}
