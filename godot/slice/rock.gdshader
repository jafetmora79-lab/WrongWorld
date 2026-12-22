shader_type spatial;
// Weathered sandstone: the model's painted shading, recoloured, with grain and relief.

uniform sampler2D stone : source_color, filter_linear_mipmap;

varying vec3 local;
varying vec3 local_normal;
varying float hollow;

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

float relief(vec3 p) {
	return noise(p * 2.6) * 0.6 + noise(p * 8.0) * 0.25 + noise(p * 23.0) * 0.08;
}

void vertex() {
	local = VERTEX;
	local_normal = NORMAL;
	hollow = COLOR.g;
}

void fragment() {
	float grain = noise(local * 17.0);
	float blotch = noise(local * 1.1);
	float shade = dot(texture(stone, UV).rgb, vec3(0.299, 0.587, 0.114));
	// bands of rock laid down over ages
	float strata = noise(vec3(1.0, local.y * 0.55 + noise(local * 0.12) * 3.0, 0.0));
	vec3 sand = mix(vec3(0.42, 0.26, 0.15), vec3(0.66, 0.50, 0.30), smoothstep(0.35, 0.65, strata));
	sand = mix(sand, vec3(0.30, 0.19, 0.14), smoothstep(0.58, 0.75, noise(local * 0.22 + 5.0)) * 0.6);
	vec3 colour = sand * clamp(pow(shade * 2.2, 1.5), 0.12, 1.0) * (0.85 + grain * 0.3) * (0.85 + blotch * 0.3);
	// pale lichen
	colour = mix(colour, vec3(0.36, 0.38, 0.23), smoothstep(0.66, 0.8, noise(local * 0.7 + 3.0) * 0.75 + grain * 0.25) * 0.55);
	// joints and hollows hold shadow; fine cracks wander across the stones
	colour *= 1.0 - smoothstep(0.12, 0.75, hollow) * 0.65;
	float crack = abs(noise(local * 0.75 + noise(local * 2.1) * 0.6) - 0.5);
	colour *= mix(0.55, 1.0, smoothstep(0.004, 0.03, crack));
	ALBEDO = colour;
	float e = 0.04;
	float base = relief(local);
	vec3 slope = vec3(relief(local + vec3(e, 0, 0)), relief(local + vec3(0, e, 0)), relief(local + vec3(0, 0, e))) - base;
	vec3 n = normalize(local_normal - (slope - local_normal * dot(slope, local_normal)) * 4.0);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.82;
}
