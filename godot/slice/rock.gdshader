shader_type spatial;
// Weathered sandstone: the model's painted shading, recoloured, with grain and relief.

uniform sampler2D stone : source_color, filter_linear_mipmap;

// a hand dreaming: how far its fingertips lift, and which way they lie
uniform float curl = 0.0;
uniform float when = 0.0;
uniform vec3 fingers = vec3(0.0);
uniform vec3 across_hand = vec3(0.0);
uniform vec3 lift = vec3(0.0);
uniform float finger_from = 0.0;
uniform float finger_to = 1.0;
// where he was cleaned a moment ago: a place in the world, and how wet it still is
uniform vec4 wet[10];
uniform int wet_count = 0;
uniform vec4 curse = vec4(0.0);   // the opening film: where it struck, and how far it has crept through the cracks

varying float damp;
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
	if (curl > 0.0) {
		float out_ = dot(VERTEX, fingers);
		float tip = smoothstep(finger_from, finger_to, out_);
		VERTEX += lift * curl * tip * tip * (0.55 + 0.45 * sin(dot(VERTEX, across_hand) * 0.75 + when * 2.2));
	}
	damp = 0.0;
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	for (int i = 0; i < wet_count; i++) {
		damp = max(damp, wet[i].w * (1.0 - smoothstep(1.1, 2.6, distance(place, wet[i].xyz))));
	}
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
	colour *= mix(0.55, 1.0, max(smoothstep(0.004, 0.03, crack), 1.0 - smoothstep(0.42, 0.6, noise(local * 0.4 + 11.0))));
	float e = 0.04;
	float base = relief(local);
	vec3 slope = vec3(relief(local + vec3(e, 0, 0)), relief(local + vec3(0, e, 0)), relief(local + vec3(0, 0, e))) - base;
	// what you only see close to: sand grains, mica, chips knocked out, hairline cracks
	float close = 1.0 - smoothstep(5.0, 18.0, length(VERTEX));
	if (close > 0.0) {
		float sandy = noise(local * 61.0);
		float speck = noise(local * 118.0 + 7.0);
		float chip = smoothstep(0.60, 0.66, noise(local * 4.6 + noise(local * 9.0) * 0.7));
		float hair = abs(noise(local * 3.1 + noise(local * 7.0) * 0.5) - 0.5);
		float some = smoothstep(0.60, 0.74, noise(local * 0.9 + 21.0));             // cracks run here and there, and end
		float line = (1.0 - smoothstep(0.003, 0.016, hair)) * some;
		vec3 near = colour * (0.80 + sandy * 0.40) * (0.86 + noise(local * 14.0) * 0.28);
		near = mix(near, near * vec3(1.35, 1.28, 1.18), chip * 0.55);         // fresh stone under the skin
		near = mix(near, colour * 1.9 + 0.04, smoothstep(0.82, 0.92, speck) * 0.16);
		near = mix(near, near * 0.45, smoothstep(0.80, 0.90, 1.0 - speck) * 0.28);
		near *= 1.0 - line * 0.55;
		colour = mix(colour, near, close);
		float d = 0.012;
		vec3 q = local;
		float here = noise(q * 24.0) * 0.5 + noise(q * 61.0) * 0.22 - chip * 0.55 - line * 0.5;
		vec3 fine = vec3(0.0);
		for (int k = 0; k < 3; k++) {
			vec3 r = q + vec3(k == 0 ? d : 0.0, k == 1 ? d : 0.0, k == 2 ? d : 0.0);
			float c2 = smoothstep(0.60, 0.66, noise(r * 4.6 + noise(r * 9.0) * 0.7));
			float l2 = some * (1.0 - smoothstep(0.003, 0.016, abs(noise(r * 3.1 + noise(r * 7.0) * 0.5) - 0.5)));
			fine[k] = noise(r * 24.0) * 0.5 + noise(r * 61.0) * 0.22 - c2 * 0.55 - l2 * 0.5 - here;
		}
		slope += fine * 0.13 * close;
	}
	// just washed: dark and shining, drying from the high places first
	float shine = smoothstep(0.0, 0.55, damp - noise(local * 1.9) * 0.45);
	colour *= mix(vec3(1.0), vec3(0.50, 0.46, 0.45), shine);
	ALBEDO = colour;
	vec3 n = normalize(local_normal - (slope - local_normal * dot(slope, local_normal)) * 4.0);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.82, 0.40, shine);
	SPECULAR = mix(0.5, 0.16, shine);
	if (curse.w > 0.0) {
		float off = length((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - curse.xyz) + (noise(local * 0.5) - 0.5) * 9.0;
		float vein = 1.0 - smoothstep(0.0, 0.045, abs(noise(local * 0.42 + noise(local * 1.1) * 0.7) - 0.5));
		float thin = 1.0 - smoothstep(0.0, 0.05, abs(noise(local * 1.3 + 5.0) - 0.5));
		float here = 1.0 - smoothstep(curse.w - 7.0, curse.w, off);
		float front = here * smoothstep(curse.w - 16.0, curse.w - 3.0, off);
		EMISSION = vec3(0.50, 0.10, 0.95) * (vein + thin * 0.45) * here * (0.8 + 2.4 * front);
	}
}
