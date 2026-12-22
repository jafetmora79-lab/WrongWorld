shader_type spatial;
// Moss as a continuous coat: the stone's own surface drawn again in thin layers
// ("shells"), each keeping fewer strands, and removed wherever the mask says clean.
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform float layer = 0.0;

varying vec3 local;
varying vec3 local_normal;
varying float amount;
varying float cursed;
varying float depth;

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
	amount = texelFetch(mask, ivec2(round(UV)), 0).r;
	local = VERTEX;
	local_normal = NORMAL;
	cursed = UV2.y;
	depth = UV2.x;
	// uneven cushions; flattened toward the cleaned edge
	float lump = 0.75 + noise(VERTEX * 1.5) * 0.5;
	VERTEX += NORMAL * (0.025 + layer * UV2.x * lump) * smoothstep(0.35, 1.0, amount);
}

void fragment() {
	// ragged edges
	float edge = amount + (noise(local * 3.2) - 0.5) * 0.75 + (noise(local * 9.0) - 0.5) * 0.3;
	if (edge < 0.55) {
		discard;
	}
	float strand = noise(local * 12.0) * 0.65 + noise(local * 29.0) * 0.35;
	if (layer > 0.01 && strand < 0.16 + layer * 0.58) {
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
	ROUGHNESS = 1.0;
}
