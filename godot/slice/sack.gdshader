shader_type spatial;
render_mode cull_disabled;
// Sackcloth: a coarse weave, a seam down each side and a patch.

uniform vec3 cloth : source_color = vec3(0.76, 0.6, 0.38);
uniform float full = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float slack = 1.0 - full;
	VERTEX = mix(VERTEX, CUSTOM0.xyz, slack);
	NORMAL = normalize(mix(NORMAL, normalize(NORMAL * vec3(0.5, 0.6, 1.6)), slack));
}

void fragment() {
	vec2 at = vec2(UV.x * 1.0, UV.y * 0.62);
	float weave = (noise(at * vec2(150.0, 40.0)) + noise(at * vec2(40.0, 150.0)) - 1.0) * 1.6;
	float worn = noise(at * vec2(9.0, 12.0));
	vec3 colour = cloth * (0.86 + 0.10 * weave) * (0.78 + 0.36 * worn);
	// creases deepen as it empties
	float crease = noise(vec2(at.x * 26.0, at.y * 7.0 + worn));
	colour *= 1.0 - smoothstep(0.5, 0.75, crease) * mix(0.42, 0.16, full);
	float seam = min(abs(UV.x - 0.25), abs(UV.x - 0.75));
	colour *= mix(0.55, 1.0, smoothstep(0.002, 0.006, seam));
	float stitch = step(0.5, fract(UV.y * 34.0)) * (1.0 - smoothstep(0.012, 0.014, abs(seam - 0.014)));
	colour = mix(colour, cloth * 1.35, stitch * 0.6);
	vec2 patch_ = abs(vec2(UV.x - 0.44, UV.y - 0.30)) - vec2(0.055, 0.075);
	float edge = max(patch_.x * 1.6, patch_.y);
	colour = mix(colour, cloth * vec3(0.62, 0.70, 0.58) * (0.85 + 0.15 * weave), 1.0 - step(0.0, edge));
	colour = mix(colour, cloth * 1.4, (1.0 - smoothstep(0.004, 0.007, abs(edge + 0.012))) * step(0.5, fract((UV.x * 1.6 + UV.y) * 40.0)));
	if (UV.y > 0.76) { colour *= mix(0.6, 0.12, smoothstep(0.76, 0.95, UV.y)); }     // down inside
	ALBEDO = colour;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
