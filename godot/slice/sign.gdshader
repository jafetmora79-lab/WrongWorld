shader_type spatial;
// An ancient sign cut into the stone and filled with glowing ink. The sponge
// takes the ink out of it; what is left is an old, quiet carving.
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;

uniform sampler2D carving : filter_linear, repeat_disable;   // red the lines, green their glow
uniform sampler2D wash : filter_linear, repeat_disable;      // red the ink that is left, green the lather
uniform vec4 ink : source_color = vec4(1.0);
uniform float veil = 0.0;    // 1: only its light, seeping out through the moss
uniform float rinse = 0.0;   // how far down the clear water has run
uniform float flash = 0.0;   // the moment it breaks

uniform float gilt = 0.0;    // the empty carving, filled with old gold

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

// One layer of bubbles: how high it stands here, and its little highlight.
vec2 bubble(vec2 p) {
	vec2 cell = floor(p);
	vec2 best = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 mid = c + vec2(hash(c), hash(c + 31.7)) * 0.8 + 0.1;
			float r = 0.55 + 0.4 * hash(c + 11.3);
			float h = 1.0 - length(p - mid) / r;
			if (h > best.x) {
				best = vec2(h, smoothstep(0.16, 0.08, length(p - mid + vec2(0.18, 0.2) * r)));
			}
		}
	}
	return best;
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
		float shine = 0.75 + 0.35 * noise(UV * 34.0) + 0.5 * pow(max(dot(normalize(NORMAL + vec3(0.25, 0.5, 0.0)), normalize(VIEW)), 0.0), 24.0);
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.58, 0.20) * shine, line * gilt * (1.0 - inked) * step(far, 1.0));
		float burning = line * 2.4 + glow * 0.75;
		EMISSION = ink.rgb * burning * inked * beat + ink.rgb * (glow * 5.0 + 0.6 * step(far, 1.0)) * flash;
		ALPHA = clamp(max(max(stain * 0.82, max(groove, line * gilt * (1.0 - inked))), glow * inked * 0.8) + flash * glow, 0.0, 1.0);
		// lather: heaped bubbles, thick where it was rubbed and ragged at the edge
		float suds = texture(wash, UV).g;
		if (suds > 0.01) {
			vec2 big = bubble(UV * 17.0);
			vec2 small = bubble(UV * 40.0 + 7.0);
			float heap = max(big.x, small.x * 0.8);
			float water = rinse * 1.15 - 0.08 + (noise(vec2(UV.x * 14.0, 1.0)) - 0.5) * 0.14;
			float thick = suds * step(0.0001, suds) * smoothstep(water - 0.03, water + 0.03, UV.y);
			float foam = smoothstep(0.30, 0.52, thick + (heap - 0.5) * 0.5) * smoothstep(1.08, 0.98, far);
			vec3 froth = mix(vec3(0.36, 0.50, 0.60), vec3(0.74, 0.78, 0.80), smoothstep(0.05, 0.8, heap));
			froth += 0.35 * max(big.y, small.y);
			ALBEDO = mix(ALBEDO, froth, foam);
			EMISSION = mix(EMISSION, froth * 0.2, foam * 0.93);
			ALPHA = max(ALPHA, foam * 0.96);
			// the bright lip of the running water
			float lip_ = rinse > 0.0 ? exp(-pow((UV.y - water) * 26.0, 2.0)) * step(far, 1.0) : 0.0;
			ALBEDO = mix(ALBEDO, vec3(0.8, 0.95, 1.0), lip_ * 0.7);
			ALPHA = max(ALPHA, lip_ * 0.7);
		}
	}
	ROUGHNESS = 0.9;
}
