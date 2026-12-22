shader_type spatial;

varying vec3 world;
varying vec3 world_normal;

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
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float big = noise(world * 0.16);
	float mid = noise(world * 0.9);
	float fine = noise(world * 4.5);
	vec3 colour = mix(vec3(0.27, 0.23, 0.21), vec3(0.52, 0.43, 0.34), big);
	colour *= 0.78 + mid * 0.3 + fine * 0.16;
	// thin cracks
	float crack = abs(noise(world * 0.45 + mid * 0.5) - 0.5);
	colour *= mix(0.45, 1.0, smoothstep(0.0, 0.03, crack));
	// darker where he meets the ground
	colour *= mix(0.55, 1.0, smoothstep(0.0, 2.5, world.y));
	// pale lichen blotches
	float lichen = smoothstep(0.62, 0.75, noise(world * 0.55 + 7.0) * 0.7 + fine * 0.3);
	colour = mix(colour, vec3(0.55, 0.55, 0.42), lichen * 0.55);
	ALBEDO = colour * COLOR.rgb;
	// bumpy rock: tilt the normal by the slope of the noise
	float e = 0.12;
	float base = noise(world * 1.6) + noise(world * 5.0) * 0.35;
	vec3 slope = vec3(
		noise((world + vec3(e, 0, 0)) * 1.6) + noise((world + vec3(e, 0, 0)) * 5.0) * 0.35,
		noise((world + vec3(0, e, 0)) * 1.6) + noise((world + vec3(0, e, 0)) * 5.0) * 0.35,
		noise((world + vec3(0, 0, e)) * 1.6) + noise((world + vec3(0, 0, e)) * 5.0) * 0.35) - base;
	vec3 bumped = normalize(world_normal - (slope - world_normal * dot(slope, world_normal)) * 1.3);
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ROUGHNESS = 0.9;
}
