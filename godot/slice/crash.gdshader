shader_type spatial;
// Where the jet hits: a crown of white water thrown out flat over the stone.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;
uniform float power = 0.0;
uniform float size = 1.0;

varying float out_;

float hash(float n) { return fract(sin(n * 91.7) * 43758.5453); }

void vertex() {
	out_ = UV.y;
	float a = UV.x * TAU;
	float r = mix(0.08, 1.0, out_) * size * (0.7 + 0.3 * power);
	float lift = (0.02 + 0.30 * out_ * out_) * size * (0.8 + 0.35 * sin(a * 5.0 + clock * 31.0));
	VERTEX = vec3(cos(a) * r, sin(a) * r, lift);
	// the same place on the screen, but nearer: thick moss does not swallow it, your tool still covers it
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float away = length(seen);
	POSITION = PROJECTION_MATRIX * vec4(seen * max(1.0 - 1.8 / away, 0.45), 1.0);
}

void fragment() {
	float lanes = 26.0;
	float lane = floor(UV.x * lanes);
	float across = abs(fract(UV.x * lanes) - 0.5) * 2.0;
	float run = fract(out_ * 0.8 - clock * (5.0 + 3.0 * hash(lane)) + hash(lane + 9.0));
	float reach = 0.55 + 0.45 * hash(lane + floor(clock * 14.0));
	float sheet = smoothstep(0.42, 0.05, out_ * (0.75 + 0.5 * hash(lane + floor(clock * 20.0))));
	float jet = smoothstep(1.0 - out_ * 0.35, 0.25, across) * smoothstep(0.15, 0.6, run) * smoothstep(reach, reach - 0.35, out_);
	ALBEDO = mix(vec3(0.62, 0.87, 1.0), vec3(1.0), max(sheet, jet * 0.8));
	ALPHA = clamp(sheet * 0.75 + jet * 0.9, 0.0, 1.0) * power;
}
