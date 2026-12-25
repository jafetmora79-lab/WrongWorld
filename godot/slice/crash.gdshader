shader_type spatial;
// Where the water lands: it sheets out flat over the stone and tears into fine spray.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;
uniform float power = 0.0;
uniform float size = 1.0;
uniform float star = 0.0;
uniform vec2 end_ = vec2(0.15);      // half the width and height of the jet that lands

varying float out_;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p, float around) {      // meets itself after `around` steps
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, around), b = mod(i.x + 1.0, around);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	out_ = UV.y;
	float a = UV.x * TAU;
	vec2 r = end_ * 0.8 * smoothstep(0.0, 0.25, out_) + vec2(out_ * size);
	VERTEX = vec3(cos(a) * r.x, sin(a) * r.y, 0.06 + 0.16 * out_ * out_ * size);
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen * max(1.0 - 1.8 / length(seen), 0.45), 1.0);
}

void fragment() {
	float rush = noise(vec2(UV.x * 46.0, out_ * 3.0 - clock * 13.0), 46.0);
	float fine = noise(vec2(UV.x * 110.0, out_ * 5.0 - clock * 21.0), 110.0);
	float edge = 0.45 + 0.55 * noise(vec2(UV.x * 17.0, clock * 9.0), 17.0);
	float fade = smoothstep(edge, 0.0, out_);
	float spray = smoothstep(0.35, 0.85, rush * 0.6 + fine * 0.5);
	float pool = smoothstep(0.3, 0.0, out_);
	ALBEDO = mix(vec3(0.78, 0.92, 1.0), vec3(1.0), max(spray, pool));
	ALBEDO = mix(ALBEDO, vec3(0.93, 0.76, 1.0), star * 0.6 * (1.0 - pool));
	ALPHA = clamp(pool * 0.55 + spray * fade * 0.75, 0.0, 0.9) * power;
}
