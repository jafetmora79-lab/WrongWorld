shader_type spatial;
// A torn cushion of moss: its surface drawn in thin layers, each keeping fewer
// and finer strands, so it has a soft pile. Underneath it is matted brown root.
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;

global uniform float night;
uniform vec3 dye = vec3(0.34, 0.56, 0.05);   // the tips, before the light
uniform float fine = 260.0;                   // strands to a metre
uniform float glow = 0.0;

varying vec3 base;
varying float layer;
varying float under;
varying vec3 tint;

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
	base = VERTEX;
	layer = UV2.x;
	tint = COLOR.rgb;
	under = COLOR.a < 0.5 ? 1.0 : 0.0;
	float around = fine * 0.22;
	vec3 lean = vec3(noise(base * around), noise(base * around + 7.0), noise(base * around + 13.0)) - 0.5;
	VERTEX += (NORMAL + lean * layer * 1.3) * layer * UV2.y * (0.65 + noise(base * fine * 0.12) * 0.7);
}

void fragment() {
	vec3 p = (base + (vec3(noise(base * 40.0), noise(base * 40.0 + 9.0), noise(base * 40.0 + 17.0)) - 0.5) * 0.02) * fine;
	float tall = 0.55 + 0.45 * hash(floor(p));
	if (layer > 0.01 && length(fract(p) - 0.5) > 0.8 * (1.0 - layer / tall * 0.85)) {
		discard;
	}
	float patch_ = noise(base * fine * 0.10 + 3.0);
	vec3 tip = mix(dye, dye * vec3(1.45, 1.08, 0.9), smoothstep(0.45, 0.8, patch_)) * tint;
	vec3 green = mix(tip * 0.26, tip * (0.85 + 0.35 * hash(floor(p) + 5.0)), smoothstep(0.0, 0.75, layer));
	vec3 earth = mix(vec3(0.09, 0.048, 0.022), vec3(0.42, 0.25, 0.12), layer) * (0.7 + 0.6 * patch_);
	ALBEDO = mix(green, earth, under);
	EMISSION = green * (glow + night * 0.12) * (1.0 - under);
	ROUGHNESS = 1.0;
}
