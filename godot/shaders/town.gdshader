shader_type spatial;
render_mode diffuse_lambert_wrap;
// Everything the town is made of: colours painted on the corners, grain over
// them, and moss where rain sits and by the ground. Alpha 0 is a lit window.

global uniform float night;
global uniform vec2 season;       // autumn, snow: only the opening film turns the year (slice/film.gd)
uniform float growth = 1.0;
uniform float grain = 1.0;
uniform float lit = 1.0;          // how brightly the windows shine
uniform float own = 0.0;          // 1: the grain runs with the thing, not the world

varying vec3 world;
varying vec3 facing;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 at = abs(facing.y) > 0.6 ? world.xz : vec2(world.x + world.z, world.y);
	at = mix(at, UV * 2.2, own);
	vec3 colour = pow(COLOR.rgb, vec3(1.8));
	colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.82);
	float fine = noise(at * vec2(5.0, 3.0)) * 0.6 + noise(at * 17.0) * 0.4;
	colour *= mix(1.0, 0.78 + fine * 0.44, grain);
	float low = (1.0 - smoothstep(0.0, 1.3, world.y)) * (1.0 - own);
	colour *= 1.0 - low * 0.4 * grain;
	float patches = noise(at * 0.8 + 7.0) * 0.65 + noise(at * 3.3) * 0.35;
	float moss = smoothstep(0.62, 0.78, patches + max(facing.y, 0.0) * 0.16 + low * 0.22 - (1.0 - smoothstep(0.1, 0.4, facing.y)) * 0.10) * growth;
	colour = mix(colour, mix(vec3(0.045, 0.09, 0.012), vec3(0.17, 0.24, 0.04), fine), moss * 0.88 * COLOR.a);
	colour = mix(colour, vec3(0.52, 0.58, 0.70), season.y * smoothstep(0.15, 0.5, facing.y) * (1.0 - own) * COLOR.a);
	ALBEDO = colour;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	// a little light round the edge, so people stand out from what is behind them
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * own;
	EMISSION = colour * rim * 0.5 + pow(COLOR.rgb, vec3(2.2)) * (1.0 - COLOR.a) * mix(1.1, 2.1, night) * lit;
}
