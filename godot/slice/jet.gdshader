shader_type spatial;
// A hard jet of water: a solid white heart, blue at the rim, racing outward.
// UV.x is round it, UV.y along it from the nozzle to the stone.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform float near_ = 0.05;
uniform float end_ = 0.12;
uniform float far = 8.0;
uniform float clock = 0.0;
uniform float power = 0.0;
uniform float halo = 0.0;
uniform vec3 rim = vec3(0.25, 0.66, 1.0);

varying float along;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	along = UV.y;
	float a = UV.x * TAU;
	float meters = along * far;
	// lumps of water shoot down it; it never sits still
	float beat = sin(meters * 5.0 - clock * 120.0) * 0.07 + sin(meters * 11.0 - clock * 190.0 + a * 2.0) * 0.06;
	float r = mix(near_, end_, along) * mix(0.036 / near_, 1.0, smoothstep(0.0, 1.1, meters)) * (1.0 + beat) * power * (1.0 + halo * 1.3);
	VERTEX = vec3(cos(a) * r, sin(a) * r, -meters);
	NORMAL = vec3(cos(a), sin(a), 0.0);
}

void fragment() {
	float facing = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	// looked at along its length nothing faces you: judge by how square the side is to you instead
	float square = facing / max(length(cross(normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz), VIEW)), 0.02);
	square = clamp(square, 0.0, 1.0);
	float meters = along * far;
	vec2 cell = vec2(floor(UV.x * 14.0), floor(meters * 0.9 - clock * 26.0 + hash(vec2(floor(UV.x * 14.0), 3.0)) * 7.0));
	float streak = step(0.62, hash(cell)) * smoothstep(0.5, 0.2, abs(fract(UV.x * 14.0) - 0.5));
	vec3 c = mix(rim, vec3(0.80, 0.95, 1.0), smoothstep(0.25, 0.75, square));
	c = mix(c, vec3(1.0), max(smoothstep(0.72, 0.95, square), streak * 0.75));
	ALBEDO = c;
	ALPHA = mix(0.94, square * square * 0.30 * smoothstep(1.0, 0.6, along), halo) * smoothstep(0.0, 0.25, power);
}
