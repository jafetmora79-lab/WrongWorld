shader_type spatial;
// Water under pressure, as a washer throws it: narrow and white at the nozzle, opening
// as it goes. `end_` is half its width and height where it lands: round for a pencil
// jet, wide and flat for a fan. UV.x is round it, UV.y along it.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform float near_ = 0.03;
uniform vec2 end_ = vec2(0.15);
uniform float far = 8.0;
uniform float clock = 0.0;
uniform float power = 0.0;
uniform float halo = 0.0;
uniform float star = 0.0;         // starlight in the water

varying float along;
varying float lane;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	along = UV.y;
	float a = UV.x * TAU;
	lane = cos(a);
	vec2 r = mix(vec2(near_), end_, along) * power * (1.0 + halo * 0.55);
	VERTEX = vec3(cos(a) * r.x, sin(a) * r.y, -along * far);
	NORMAL = normalize(vec3(cos(a) / r.x, sin(a) / r.y, 0.0));
	// the same place on the screen but nearer, more so toward the end: thick moss does not hide it
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen * max(1.0 - 1.8 * along / length(seen), 0.45), 1.0);
}

void fragment() {
	// how square its side is to you, also when you look along it
	vec3 axis = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	float square = clamp(abs(dot(normalize(NORMAL), VIEW)) / max(length(cross(axis, VIEW)), 0.02), 0.0, 1.0);
	float meters = along * far;
	// fine threads of water, straight from the nozzle, tearing past
	float fine = noise(vec2(lane * 13.0, meters * 1.1 - clock * 34.0));
	float finer = noise(vec2(lane * 29.0 + 7.0, meters * 2.3 - clock * 52.0));
	float threads = smoothstep(0.32, 0.8, fine * 0.6 + finer * 0.45);
	float body = smoothstep(0.0, 0.75, square);
	float dense = mix(1.0, 0.62, smoothstep(0.0, 0.9, along));      // it thins as it opens
	ALBEDO = mix(vec3(0.70, 0.88, 0.98), vec3(1.0), clamp(threads + (1.0 - along) * 0.35, 0.0, 1.0));
	if (star > 0.5) {
		vec3 night_ = 0.5 + 0.5 * cos(6.283 * (vec3(0.80, 0.55, 0.95) + along * 0.6 - clock * 0.7 + lane * 0.2));
		ALBEDO = mix(ALBEDO, mix(night_, vec3(0.93, 0.78, 1.0), 0.55), 0.6);
		ALBEDO += vec3(1.0, 0.95, 0.8) * step(0.93, hash(floor(vec2(lane * 9.0, meters * 3.0 - clock * 40.0))));
	}
	float core = body * dense * mix(0.55, 1.0, threads);
	float air = square * square * 0.16;
	ALPHA = mix(core, air, halo) * smoothstep(1.0, 0.9, along) * smoothstep(0.0, 0.3, power);
}
