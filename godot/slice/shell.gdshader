shader_type spatial;
// Moss as a continuous coat: the stone's own surface drawn again in thin layers
// ("shells"), each keeping fewer strands, and removed wherever the mask says clean.
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

global uniform float night;
global uniform vec2 season;       // autumn, snow: only the opening film turns the year (slice/film.gd)
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform float layer = 0.0;
uniform float piled = 1.0;    // how thick it lies: thinner on a house than on him
uniform float grown = 1.0;   // below 1 only while the curse is spreading, in the opening film

// a hand dreaming: how far its fingertips lift, and which way they lie
uniform float curl = 0.0;
uniform float when = 0.0;
uniform vec3 fingers = vec3(0.0);
uniform vec3 across_hand = vec3(0.0);
uniform vec3 lift = vec3(0.0);
uniform float finger_from = 0.0;
uniform float finger_to = 1.0;

#include "res://slice/stir.gdshaderinc"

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

// The nearest round blister: which way its side leans, and how high it stands here (0 to 1).
vec4 blisters(vec3 p, float share) {
	vec3 cell = floor(p - 0.5);
	vec4 best = vec4(0.0);
	for (int n = 0; n < 8; n++) {
		vec3 c = cell + vec3(float(n & 1), float((n >> 1) & 1), float(n >> 2));
		float h = hash(c);
		if (h > share) {
			continue;
		}
		vec3 middle = c + 0.5 + (vec3(hash(c + 7.0), hash(c + 13.0), hash(c + 29.0)) - 0.5) * 0.5;
		vec3 away = (p - middle) / mix(0.28, 0.52, h / share);
		float high = 1.0 - dot(away, away);
		if (high > best.w) {
			best = vec4(away, high);
		}
	}
	return best;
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
	VERTEX += NORMAL * (0.025 + layer * thick * piled) * smoothstep(0.35, 1.0, amount);
	if (stir_at.w > 0.0 && amount > 0.02) {
		mat3 turned = mat3(MODEL_MATRIX);
		vec3 moved = stir((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(turned * NORMAL), layer * mix(1.0, 0.25, crust));
		VERTEX += inverse(turned) * moved * smoothstep(0.35, 1.0, amount);
	}
	if (curl > 0.0) {
		float out_ = dot(VERTEX, fingers);
		float tip = smoothstep(finger_from, finger_to, out_);
		VERTEX += lift * curl * tip * tip * (0.55 + 0.45 * sin(dot(VERTEX, across_hand) * 0.75 + when * 2.2));
	}
}

void fragment() {
	ROUGHNESS = 1.0;
	if (amount < 0.024) {
		discard;
	}
	// where one growth meets another the edge is broken, never a blur
	float broken = (noise(local * 4.3) - 0.5) * 0.7 + (noise(local * 13.0) - 0.5) * 0.35;
	float plate = smoothstep(0.42, 0.58, crust + broken * step(0.02, crust) * step(crust, 0.98));
	float skin = smoothstep(0.42, 0.58, corrupt + broken * step(0.02, corrupt) * step(corrupt, 0.98));
	// ragged edges
	float edge = amount + (noise(local * 3.2) - 0.5) * 0.75 + (noise(local * 9.0) - 0.5) * 0.3;
	if (edge < 0.55) {
		discard;
	}
	float strand = noise(local * 12.0) * 0.65 + noise(local * 29.0) * 0.35;
	// close to, the layers fray into each other and do not show as steps
	float close = 1.0 - smoothstep(5.0, 16.0, length(VERTEX));
	if (close > 0.0) {
		strand += (noise(local * 83.0) - 0.5) * 0.34 * close;
	}
	if (plate + skin < 0.5 && layer > 0.01 && strand < 0.16 + layer * 0.58) {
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
	if (rooted > 0.001) {
		float net = abs(noise(local * 1.3 + noise(local * 2.0) * 0.8) - 0.5);
		float root = rooted * (1.0 - smoothstep(0.04, 0.11, net));
		ALBEDO = mix(ALBEDO, ALBEDO * 0.6, rooted);
		ALBEDO = mix(ALBEDO, vec3(0.40, 0.23, 0.09) * (0.8 + layer * 0.7), root);
	}
	// crust: broken plates of dull violet, glowing faintly in the seams
	if (plate > 0.001) {
		float seam = 1.0 - smoothstep(0.015, 0.05, abs(noise(local * 1.9) - 0.5));
		vec3 slab = mix(vec3(0.085, 0.05, 0.10), vec3(0.16, 0.14, 0.11), noise(local * 3.0)) * (0.7 + fine * 0.6);
		if (close > 0.0) {                       // flaking, close to: grit, scabs and fine splits
			float grit = noise(local * 47.0);
			float flake = smoothstep(0.52, 0.58, noise(local * 7.5 + noise(local * 15.0) * 0.6));
			float split = 1.0 - smoothstep(0.006, 0.035, abs(noise(local * 5.3 + noise(local * 11.0) * 0.5) - 0.5));
			vec3 worn = slab * (0.62 + grit * 0.75) * mix(0.8, 1.35, flake) * (1.0 - split * 0.6);
			slab = mix(slab, worn, close);
		}
		ALBEDO = mix(ALBEDO, mix(slab, vec3(0.02, 0.01, 0.03), seam), plate);
		EMISSION = mix(EMISSION, vec3(0.22, 0.03, 0.30) * seam * layer * 0.6, plate);
		ROUGHNESS = mix(1.0, 0.55, plate);
	}
	// corruption: an oily black skin covered in sickly blisters
	if (skin > 0.001) {
		vec4 big = blisters(local * 1.15, 0.62);
		vec4 small = blisters(local * 3.1 + 40.0, 0.5);
		vec4 one = big.w > 0.0 ? big : small;
		float dome = sqrt(one.w);
		float blister = smoothstep(0.10, 0.45, dome);
		vec3 oil = mix(vec3(0.014, 0.022, 0.020), vec3(0.045, 0.085, 0.070), noise(local * 1.1 + layer)) * (0.6 + fine * 0.8);
		oil *= 1.0 - 0.6 * smoothstep(0.0, 0.12, dome) * (1.0 - blister);     // a dark ring where it swells out
		vec3 pus = mix(vec3(0.055, 0.085, 0.012), vec3(0.24, 0.27, 0.045), dome * dome) * (0.75 + fine * 0.5);
		pus = mix(pus, vec3(0.42, 0.38, 0.14), smoothstep(0.93, 0.99, dome));  // the pale head of it
		ALBEDO = mix(ALBEDO, mix(oil, pus, blister), skin);
		EMISSION = mix(EMISSION, vec3(0.05, 0.09, 0.008) * dome * blister * layer * (0.5 + night), skin);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(one.xyz, 0.0)).xyz * 0.85 * skin * step(0.001, one.w));
		ROUGHNESS = mix(ROUGHNESS, 0.3, skin);
	}
	// the deep curse: black roots with a red light under them
	if (curse_root > 0.001) {
		float vein = 1.0 - smoothstep(0.02, 0.07, abs(noise(local * 1.6 + noise(local * 2.5)) - 0.5));
		ALBEDO = mix(ALBEDO, vec3(0.05, 0.008, 0.012) * (0.6 + fine), curse_root);
		EMISSION = mix(EMISSION, vec3(0.75, 0.03, 0.05) * vein * (0.2 + layer), curse_root);
	}
	if (season.y > 0.0) {
		float snow = season.y * smoothstep(0.15, 0.6, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * (0.45 + 0.55 * layer);
		ALBEDO = mix(ALBEDO, vec3(0.52, 0.58, 0.70), snow * 0.85);
		EMISSION *= 1.0 - snow * 0.7;
	}
}
