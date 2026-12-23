shader_type spatial;
// Green brew: a slow whirl that quickens when it is fed.
uniform float energy = 0.0;
uniform float ripple = 9.0;        // seconds since the last splash
uniform vec2 where = vec2(0.0);

varying vec2 flat_at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	flat_at = VERTEX.xz;
	float d = distance(VERTEX.xz, where);
	VERTEX.y += sin(d * 9.0 - ripple * 14.0) * 0.12 * exp(-ripple * 2.5) - energy * 0.16 * (1.0 - smoothstep(0.0, 1.1, length(VERTEX.xz)));
}

void fragment() {
	float r = length(flat_at);
	float turn = TIME * 0.5 + (1.2 - r) * (2.0 + energy * 3.0);
	mat2 m = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 p = m * flat_at;
	float n = noise(p * 3.5 + TIME * 0.2) * 0.65 + noise(p * 9.0 - TIME * 0.3) * 0.35;
	vec3 c = mix(vec3(0.01, 0.10, 0.02), vec3(0.10, 0.62, 0.08), smoothstep(0.25, 0.65, n));
	c = mix(c, vec3(0.62, 1.0, 0.25), smoothstep(0.66, 0.82, n));
	float ring = exp(-pow((distance(flat_at, where) - ripple * 1.6) * 7.0, 2.0)) * exp(-ripple * 2.0);
	c += vec3(0.6, 1.0, 0.4) * ring;
	ALBEDO = c * 0.6;
	EMISSION = c * (0.9 + energy * 1.6);
	ROUGHNESS = 0.25;
}
