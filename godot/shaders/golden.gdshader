shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// A skin of golden light over something that has just come clean: it runs over it
// from below, brims, and flies off in shards.

uniform float fill = 0.0;         // 0 to 1: how far it has run over it
uniform float burst = 0.0;        // 0 to 1: how far it has flown apart
uniform float low = 0.0;
uniform float high = 1.0;
uniform float shard = 1.0;        // metres across
uniform float far = 1.0;          // metres they fly

varying vec3 local;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * (shard * 0.05 + far * burst * (0.6 + 0.8 * noise(VERTEX / shard * 0.8)));
}

void fragment() {
	// the nearest two middles of a loose net: the shard this is, and how near its edge
	vec3 p = local / shard;
	vec3 cell = floor(p);
	float one = 9.0;
	float two = 9.0;
	float id = 0.0;
	for (int n = 0; n < 27; n++) {
		vec3 c = cell + vec3(float(n % 3), float((n / 3) % 3), float(n / 9)) - 1.0;
		float h = hash(c);
		float d = distance(p, c + vec3(h, hash(c + 5.0), hash(c + 11.0)));
		if (d < one) { two = one; one = d; id = h; } else if (d < two) { two = d; }
	}
	float seam = two - one;
	if (burst > 0.0 && (seam < burst * 0.75 || id < burst * 1.15 - 0.35)) {
		discard;                                 // they shrink as they fly, and go out one by one
	}
	float up = (local.y - low) / max(high - low, 0.01) * 0.8 + noise(p * 0.9) * 0.2;
	float there = smoothstep(up - 0.02, up + 0.10, fill * 1.15);
	float front = there * (1.0 - smoothstep(0.0, 0.28, fill * 1.15 - up));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float crack = (1.0 - smoothstep(0.0, 0.10, seam)) * smoothstep(0.55, 1.0, fill);
	float glow = there * (0.16 + 0.30 * rim + 0.22 * smoothstep(0.6, 1.0, fill)) + front * 0.7 + crack * 0.9;
	glow *= 1.0 - burst * burst * burst;
	glow *= smoothstep(0.3, 2.5, length(VERTEX));      // never blinding when you stand in it
	ALBEDO = mix(vec3(1.0, 0.62, 0.14), vec3(1.0, 0.93, 0.62), clamp(front + crack + burst * 0.5, 0.0, 1.0));
	ALPHA = clamp(glow, 0.0, 1.0);
}
