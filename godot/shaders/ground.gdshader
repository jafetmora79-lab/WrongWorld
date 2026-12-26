shader_type spatial;

global uniform vec2 season;       // autumn, snow: only the opening film turns the year (slice/film.gd)
uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec2 map_from;
uniform vec2 map_size;
// roads: red rises to 1 in the middle of the way, green is cobbled, blue is trodden bare
uniform sampler2D road_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 road_from;
uniform vec2 road_size = vec2(1.0);

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// x: how near the edge of a stone, y: a number for that stone
vec2 cobble(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near = 9.0;
	float next = 9.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 c = o + 0.5 + (vec2(hash(cell + o), hash(cell + o + 19.7)) - 0.5) * 0.7 - f;
			float d = dot(c, c);
			if (d < near) {
				next = near;
				near = d;
				id = hash(cell + o + 3.1);
			} else if (d < next) {
				next = d;
			}
		}
	}
	return vec2(sqrt(next) - sqrt(near), id);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float big = noise(world.xz * 0.045) * 0.7 + noise(world.xz * 0.19) * 0.3;
	float fine = noise(world.xz * 2.3) * 0.6 + noise(world.xz * 9.0) * 0.4;
	vec3 colour = mix(vec3(0.10, 0.20, 0.045), vec3(0.24, 0.31, 0.08), big);
	colour = mix(colour, vec3(0.25, 0.18, 0.09), smoothstep(0.72, 0.9, noise(world.xz * 0.11 + 31.0)) * 0.6);
	colour *= 0.75 + fine * 0.5;
	// underfoot: short turf in tufts, bare spots, clover and small stones
	float close = 1.0 - smoothstep(7.0, 30.0, length(VERTEX));
	if (close > 0.0) {
		vec2 p = world.xz;
		float blade = noise(p * 31.0) * 0.5 + noise(p.yx * 67.0 + 9.0) * 0.5;
		float tuft = noise(p * 5.5) * 0.6 + noise(p * 13.0) * 0.4;
		vec3 turf = colour * mix(0.45, 1.6, blade) * mix(0.72, 1.18, tuft);
		turf = mix(turf, vec3(0.30, 0.27, 0.10), smoothstep(0.72, 0.86, blade) * 0.35);       // dry blades
		float soil = smoothstep(0.66, 0.78, noise(p * 0.8 + 50.0) * 0.7 + noise(p * 3.7) * 0.3);
		turf = mix(turf, vec3(0.17, 0.115, 0.06) * (0.6 + fine * 0.8), soil * 0.8);
		vec2 stone = cobble(p * 2.6);
		float lies = step(0.94, stone.y) * smoothstep(0.30, 0.36, stone.x);
		turf = mix(turf, vec3(0.30, 0.285, 0.25) * (0.7 + stone.x * 0.5 + fine * 0.2), lies);
		colour = mix(colour, turf, close * 0.9);
	}
	vec3 way = texture(road_map, (world.xz - road_from) / road_size).rgb;
	float ragged = noise(world.xz * 0.9) * 0.6 + noise(world.xz * 3.1) * 0.4;
	float bare = smoothstep(0.30, 0.52, max(way.r, way.b) + (ragged - 0.5) * 0.5);
	if (bare > 0.0) {
		vec3 earth = mix(vec3(0.20, 0.135, 0.075), vec3(0.34, 0.25, 0.15), noise(world.xz * 0.6)) * (0.72 + fine * 0.5);
		// two wheel ruts, and grass left standing between them
		float rut = 1.0 - smoothstep(0.0, 0.16, abs(way.r - 0.62));
		earth *= 1.0 - rut * 0.35 * step(way.b, 0.4);
		float mane = smoothstep(0.86, 0.96, way.r) * smoothstep(0.45, 0.7, ragged) * (1.0 - smoothstep(0.2, 0.5, way.g));
		earth = mix(earth, colour, mane * 0.8);
		float pebble = step(0.93, noise(world.xz * 7.0));
		earth = mix(earth, vec3(0.36, 0.33, 0.28), pebble * 0.6);
		if (way.g > 0.02) {
			vec2 stone = cobble(world.xz * 2.1);
			vec3 laid = mix(vec3(0.20, 0.19, 0.18), vec3(0.40, 0.36, 0.31), stone.y) * (0.75 + fine * 0.4);
			float joint = 1.0 - smoothstep(0.03, 0.16, stone.x);
			vec3 between = mix(vec3(0.10, 0.075, 0.045), vec3(0.09, 0.15, 0.03), smoothstep(0.4, 0.6, ragged));
			laid = mix(laid, between, joint);
			// some stones are gone, some have grown over
			float kept = smoothstep(0.25, 0.5, way.g + (ragged - 0.5) * 0.8);
			earth = mix(earth, laid, kept);
		}
		colour = mix(colour, earth, bare);
	}
	vec2 uv = (world.xz - map_from) / map_size;
	float shade = texture(shade_map, uv).r * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	colour = mix(colour, dot(colour, vec3(0.3, 0.6, 0.1)) * vec3(1.75, 1.15, 0.38), season.x * 0.6 * (1.0 - bare));
	colour = mix(colour, vec3(0.52, 0.58, 0.70) * (0.88 + fine * 0.14), season.y * mix(0.96, 0.62, bare));
	ALBEDO = colour * mix(1.0, 0.45, clamp(shade * 1.3, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
