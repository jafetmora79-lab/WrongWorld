shader_type spatial;
// Moss as a continuous coat: the stone's own surface drawn again in thin layers
// ("shells"), each keeping fewer strands, and removed wherever the mask says clean.
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

global uniform float night;
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform float layer = 0.0;
uniform float grown = 1.0;   // below 1 only while the curse is spreading, in the opening film

varying vec3 local;
varying vec3 local_normal;
varying float amount;
varying float cursed;
varying float depth;
varying float rooted;
varying float crust;
varying float corrupt;
varying float curse_root;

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
	float row = floor(UV.y + 0.5);
	float growth = floor((row + 0.5) / 1000.0);
	rooted = 1.0 - min(abs(growth - 1.0), 1.0);
	crust = 1.0 - min(abs(growth - 2.0), 1.0);
	corrupt = 1.0 - min(abs(growth - 3.0), 1.0);
	curse_root = 1.0 - min(abs(growth - 4.0), 1.0);
	amount = texelFetch(mask, ivec2(int(UV.x + 0.5), int(row - growth * 1000.0)), 0).r;
	if (grown < 1.0) {
		amount *= smoothstep(0.0, 0.14, grown * 1.14 - noise(VERTEX * 0.13) * 0.75 - noise(VERTEX * 0.7) * 0.25);
	}
	local = VERTEX;
	local_normal = NORMAL;
	cursed = UV2.y;
	depth = UV2.x;
	// uneven cushions; flattened toward the cleaned edge
	float lump = 0.75 + noise(VERTEX * 1.5) * 0.5;
	// roots stand thicker; crust is a hard flat slab with broken edges
	float thick = mix(UV2.x * lump, UV2.x * 1.5 * lump, rooted);
	thick = mix(thick, 0.34 + step(0.5, noise(VERTEX * 0.9)) * 0.14, crust);
	thick = mix(thick, 0.55 * noise(VERTEX * 2.2) + 0.15, corrupt);
	thick = mix(thick, 0.75 * lump, curse_root);
	VERTEX += NORMAL * (0.025 + layer * thick) * smoothstep(0.35, 1.0, amount);
}

void fragment() {
	// ragged edges
	float edge = amount + (noise(local * 3.2) - 0.5) * 0.75 + (noise(local * 9.0) - 0.5) * 0.3;
	if (edge < 0.55) {
		discard;
	}
	float strand = noise(local * 12.0) * 0.65 + noise(local * 29.0) * 0.35;
	if (crust + corrupt < 0.5 && layer > 0.01 && strand < 0.16 + layer * 0.58) {
		discard;
	}
	float patch_ = noise(local * 0.8);
	float fine = noise(local * 6.0);
	vec3 green = mix(vec3(0.030, 0.075, 0.012), vec3(0.20, 0.29, 0.035), clamp(patch_ * 1.2 - 0.2 + layer * 0.45, 0.0, 1.0));
	green = mix(green, vec3(0.27, 0.25, 0.03), smoothstep(0.62, 0.85, noise(local * 0.35 + 9.0)) * 0.6);
	vec3 purple = mix(vec3(0.045, 0.012, 0.075), vec3(0.23, 0.085, 0.30), clamp(patch_ * 0.9 + layer * 0.35, 0.0, 1.0));
	float curse = smoothstep(0.35, 0.65, cursed + (noise(local * 2.6) - 0.5) * 0.8);
	ALBEDO = mix(green, purple, curse) * (0.55 + layer * 0.8) * (0.8 + fine * 0.45) * mix(0.35, 1.0, smoothstep(0.08, 0.26, depth));
	EMISSION = vec3(0.09, 0.02, 0.13) * curse * smoothstep(0.82, 0.95, noise(local * 7.0)) * layer;
	// at night the moss gives off a light of its own
	EMISSION += mix(vec3(0.030, 0.085, 0.018), vec3(0.075, 0.022, 0.120), curse) * night * layer * (0.35 + 0.65 * patch_);
	// rooted growth: darker leaf, netted with pale brown roots
	float net = abs(noise(local * 1.3 + noise(local * 2.0) * 0.8) - 0.5);
	float root = rooted * (1.0 - smoothstep(0.04, 0.11, net));
	ALBEDO = mix(ALBEDO, ALBEDO * 0.6, rooted);
	ALBEDO = mix(ALBEDO, vec3(0.40, 0.23, 0.09) * (0.8 + layer * 0.7), root);
	// crust: broken plates of dull violet, glowing faintly in the seams
	float seam = 1.0 - smoothstep(0.015, 0.05, abs(noise(local * 1.9) - 0.5));
	vec3 slab = mix(vec3(0.085, 0.05, 0.10), vec3(0.16, 0.14, 0.11), noise(local * 3.0)) * (0.7 + fine * 0.6);
	ALBEDO = mix(ALBEDO, mix(slab, vec3(0.02, 0.01, 0.03), seam), crust);
	EMISSION = mix(EMISSION, vec3(0.22, 0.03, 0.30) * seam * layer * 0.6, crust);
	ROUGHNESS = mix(1.0, 0.55, crust);
	// corruption: an oily black skin covered in sickly blisters
	float blister = smoothstep(0.58, 0.72, noise(local * 2.4));
	vec3 oil = mix(vec3(0.012, 0.02, 0.018), vec3(0.05, 0.13, 0.11), noise(local * 1.1 + layer)) + blister * vec3(0.22, 0.30, 0.02);
	ALBEDO = mix(ALBEDO, oil, corrupt);
	EMISSION = mix(EMISSION, vec3(0.10, 0.20, 0.01) * blister * layer, corrupt);
	ROUGHNESS = mix(ROUGHNESS, 0.3, corrupt);
	// the deep curse: black roots with a red light under them
	float vein = 1.0 - smoothstep(0.02, 0.07, abs(noise(local * 1.6 + noise(local * 2.5)) - 0.5));
	ALBEDO = mix(ALBEDO, vec3(0.05, 0.008, 0.012) * (0.6 + fine), curse_root);
	EMISSION = mix(EMISSION, vec3(0.75, 0.03, 0.05) * vein * (0.2 + layer), curse_root);
}
