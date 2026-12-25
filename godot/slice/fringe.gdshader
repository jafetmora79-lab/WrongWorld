shader_type spatial;
// The moss within arm's reach: real fronds standing in the painted coat. Each
// tuft knows which point of him it grows on, thins out as that point is cleaned,
// and takes the coat's own colour there. They sink away with distance.
// UV across and along a frond. COLOR = where it grows on the piece.
// INSTANCE_CUSTOM = the point's place in the mask, how cursed, a number of its own.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

global uniform float night;
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec3 eye;
uniform float reach = 9.0;

#include "res://slice/stir.gdshaderinc"

varying vec3 tint;
varying float brown;
varying float curse;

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
	vec3 local = COLOR.rgb;
	float amount = texelFetch(mask, ivec2(int(INSTANCE_CUSTOM.x + 0.5), int(INSTANCE_CUSTOM.y + 0.5)), 0).r;
	float own = INSTANCE_CUSTOM.w;
	float near = 1.0 - smoothstep(reach * 0.55, reach, distance(local, eye) + own * 1.5);
	float stand = smoothstep(0.35 + own * 0.3, 0.95, amount) * near;
	VERTEX *= stand;
	VERTEX.x += sin(TIME * 1.3 + local.x + local.z * 0.7) * 0.012 * UV.y;
	if (stir_at.w > 0.0 && stand > 0.01) {
		mat3 turned = mat3(MODEL_MATRIX);
		vec3 moved = stir((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(turned[1]), 0.6 + 0.4 * UV.y);
		VERTEX += inverse(turned) * moved;
	}
	// the coat's colours, as shell.gdshader mixes them near its outer edge
	float patch_ = noise(local * 0.8);
	vec3 green = mix(vec3(0.030, 0.075, 0.012), vec3(0.20, 0.29, 0.035), clamp(patch_ * 1.2 + 0.12, 0.0, 1.0));
	green = mix(green, vec3(0.27, 0.25, 0.03), smoothstep(0.62, 0.85, noise(local * 0.35 + 9.0)) * 0.6);
	vec3 purple = mix(vec3(0.045, 0.012, 0.075), vec3(0.23, 0.085, 0.30), clamp(patch_ * 0.9 + 0.25, 0.0, 1.0));
	curse = smoothstep(0.35, 0.65, INSTANCE_CUSTOM.z + (noise(local * 2.6) - 0.5) * 0.8);
	tint = mix(green, purple, curse) * mix(0.42, 1.75, UV.y) * (0.75 + own * 0.5);
	brown = step(0.93, fract(own * 17.0 + UV2.x)) * (1.0 - curse);
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float wide = sin(clamp(UV.y * 0.86 + 0.14, 0.0, 1.0) * 3.14159) * 0.95;
	float comb = fract(UV.y * 6.0 - across * 1.1);
	if (across > 0.18 && (across > wide || comb > 0.64)) {
		discard;
	}
	ALBEDO = mix(tint, vec3(0.24, 0.13, 0.05), brown);
	EMISSION = mix(vec3(0.030, 0.085, 0.018), vec3(0.075, 0.022, 0.120), curse) * night * UV.y;
	BACKLIGHT = tint * 0.3;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}
