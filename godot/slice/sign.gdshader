shader_type spatial;
// An ancient sign cut into the stone and filled with glowing ink. The sponge
// takes the ink out of it; what is left is an old, quiet carving.
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;

uniform sampler2D carving : filter_linear, repeat_disable;   // red the lines, green their glow
uniform sampler2D wash : filter_linear, repeat_disable;      // 1 where the ink still is
uniform vec4 ink : source_color = vec4(1.0);
uniform float veil = 0.0;    // 1: only its light, seeping out through the moss
uniform float after = 0.0;   // how much a washed sign still shines
uniform float flash = 0.0;   // the moment it breaks

uniform float sunk = 0.0;    // how far below its full height it lies, in metres
uniform float strength = 1.0; // of the veil

void vertex() {
	VERTEX -= NORMAL * sunk;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 inside = step(vec2(0.0), UV) * step(UV, vec2(1.0));
	float on = inside.x * inside.y;
	vec4 sign_ = texture(carving, UV);
	float line = sign_.r * on;
	float glow = sign_.g * on;
	float far = length(UV - 0.5) * 2.0;
	float beat = 0.8 + 0.2 * sin(TIME * 2.2 + UV.x * 3.0);
	if (veil > 0.5) {
		float haze = pow(max(1.0 - far, 0.0), 1.6) * (0.55 + 0.45 * noise(UV * 7.0 + TIME * 0.25));
		ALBEDO = vec3(0.0);
		EMISSION = ink.rgb * 1.3;
		ALPHA = haze * 0.5 * beat * strength;
	} else {
		float ragged = (noise(UV * 26.0) - 0.5) * 0.5;
		float inked = smoothstep(0.3, 0.6, texture(wash, UV).r + ragged * 0.6);
		// the stain around it, eaten into the stone
		float stain = smoothstep(1.02, 0.7, far + (noise(UV * 9.0) - 0.5) * 0.35) * inked;
		// the cut: dark on one lip, bright on the other
		float lip = texture(carving, UV - vec2(0.008, 0.012)).r * on;
		vec3 cut = mix(vec3(0.95, 0.86, 0.68), vec3(0.10, 0.075, 0.05), line);
		float groove = max(line * 0.8, clamp(lip - line, 0.0, 1.0) * 0.4);
		vec3 dark = ink.rgb * 0.10 * (0.6 + noise(UV * 18.0) * 0.8);
		ALBEDO = mix(cut, dark, clamp(stain * 1.3, 0.0, 1.0));
		float burning = line * 2.4 + glow * 0.75;
		EMISSION = ink.rgb * burning * inked * beat + ink.rgb * (line * 1.5 + glow * 0.5) * after * (1.0 - inked) + ink.rgb * (glow * 5.0 + 0.6 * step(far, 1.0)) * flash;
		ALPHA = clamp(max(max(stain * 0.82, groove), max(glow * inked * 0.8, glow * 0.4 * after)) + flash * glow, 0.0, 1.0);
	}
	ROUGHNESS = 0.9;
}
