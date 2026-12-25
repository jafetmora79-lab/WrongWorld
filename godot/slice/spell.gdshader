shader_type spatial;
// The field a staff throws over the moss it takes hold of. UV.y runs from its top (0)
// to its rim (1). With `gust` it is wind rolling over the stone instead.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform vec3 colour = vec3(0.4, 1.0, 0.8);
uniform float power = 0.0;
uniform float front = 0.0;        // a bright ring running from the top to the rim
uniform float clock = 0.0;
uniform float gust = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p, float around) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, around), b = mod(i.x + 1.0, around);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float light;
	if (gust > 0.5) {                                // UV.x round the roller, UV.y along it
		float lanes = fract(UV.x * 3.0 + clock * 2.6 + UV.y * 1.4);
		float comet = smoothstep(0.0, 0.8, lanes) * smoothstep(1.0, 0.93, lanes);
		float thread = smoothstep(0.45, 0.8, noise(vec2(UV.x * 6.0 + clock * 6.0, UV.y * 22.0), 6.0));
		light = comet * (0.15 + thread * 0.75) * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y);
	} else {
		float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.5);
		float rising = smoothstep(0.62, 0.95, noise(vec2(UV.x * 34.0, UV.y * 3.0 + clock * 1.9), 34.0));
		float ring = smoothstep(0.12, 0.0, abs(UV.y - front)) * step(0.001, front) * smoothstep(1.05, 0.85, front);
		float foot = smoothstep(0.90, 1.0, UV.y);
		light = rim * 0.35 + rising * UV.y * 0.45 + ring * 1.1 + foot * 0.45;
	}
	ALBEDO = mix(colour, vec3(1.0), clamp(light - 0.75, 0.0, 0.6));
	ALPHA = clamp(light, 0.0, 1.0) * power;
}
