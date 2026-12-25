shader_type spatial;
// A torn piece of the moss coat: the same thin layers and colours as shell.gdshader, on
// a ragged flap that can roll up. UV2.x = layer (-1 for the brown underside).
// INSTANCE_CUSTOM = how far it is rolled, a number of its own, how purple, how thick.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

global uniform float night;

varying vec3 local;
varying float layer;
varying float purple_;
varying vec2 flat_;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	flat_ = VERTEX.xz;
	layer = UV2.x;
	purple_ = INSTANCE_CUSTOM.z;
	float own = INSTANCE_CUSTOM.y;
	float size = length(MODEL_MATRIX[0].xyz);
	local = vec3(VERTEX.x, 0.0, VERTEX.z) * max(size, 0.35) + own * 37.0;
	float thick = max(layer, -0.12) * INSTANCE_CUSTOM.w * (0.75 + noise(local * 1.5) * 0.5) / max(size, 0.2);
	// rolled about its far edge: the near one comes up first and goes over
	float k = max(INSTANCE_CUSTOM.x, 0.001) * 0.5;
	float s = 1.0 - VERTEX.z;                       // from the hinge
	float turn = k * s;
	float ripple = sin(VERTEX.x * 4.0 + own * 20.0 + TIME * 11.0) * 0.05 * min(INSTANCE_CUSTOM.x, 1.0);
	vec3 up = vec3(0.0, cos(turn), sin(turn));
	VERTEX = vec3(VERTEX.x, (1.0 - cos(turn)) / k + ripple, 1.0 - sin(turn) / k) + up * thick;
	NORMAL = up;
}

void fragment() {
	// ragged all round, never a square
	float from_edge = 1.0 - length(flat_ * vec2(1.0, 0.92));
	float edge = from_edge + (noise(local * 2.6) - 0.5) * 0.62 + (noise(local * 8.0) - 0.5) * 0.34;
	// the green hangs over the torn earth under it
	if (from_edge < 0.03 || edge < (layer < 0.0 ? 0.36 : 0.16 + layer * 0.06)) {
		discard;
	}
	float fine = noise(local * 9.0);
	if (layer < 0.0) {                                // torn roots and earth
		float net = abs(noise(local * 6.0) - 0.5);
		ALBEDO = mix(mix(vec3(0.27, 0.17, 0.085), vec3(0.17, 0.20, 0.06), noise(local * 1.7)), vec3(0.42, 0.30, 0.16), 1.0 - smoothstep(0.01, 0.09, net)) * (0.6 + fine * 0.7);
	} else {
		float strand = noise(local * 12.0) * 0.65 + noise(local * 29.0) * 0.35;
		if (layer > 0.01 && strand < 0.16 + layer * 0.58) {
			discard;
		}
		float patch_ = noise(local * 0.8);
		vec3 green = mix(vec3(0.030, 0.075, 0.012), vec3(0.20, 0.29, 0.035), clamp(patch_ * 1.2 - 0.1 + layer * 0.5, 0.0, 1.0));
		vec3 purple = mix(vec3(0.045, 0.012, 0.075), vec3(0.23, 0.085, 0.30), clamp(patch_ * 0.9 + layer * 0.35, 0.0, 1.0));
		ALBEDO = mix(green, purple, purple_) * (0.85 + layer * 1.0) * (0.8 + fine * 0.45);
		EMISSION = ALBEDO * 0.12 + ALBEDO * night * 0.3 * layer;
	}
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = ALBEDO * 0.4;
	ROUGHNESS = 1.0;
}
