shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// The ranges round the valley: woods on the feet, then meadow and bare layered
// rock, and snow wherever it can lie. COLOR.r is how sheltered a place is.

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
	world = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec2 wall = vec2(atan(world.z - 55.0, world.x) * 330.0, world.y);
	float broad = noise(wall * vec2(0.035, 0.05));
	float mid = noise(wall * vec2(0.13, 0.10) + 9.0);
	float fine = noise(wall * vec2(0.42, 0.30) + 3.0);
	float crack = noise(wall * vec2(0.55, 0.09) + broad * 6.0);
	float flatness = n.y + (mid - 0.5) * 0.30 + (fine - 0.5) * 0.20;
	// rock, in bands that dip a little
	float band = noise(vec2(world.y * 0.30 + wall.x * 0.035 + broad * 5.0, 1.0));
	vec3 rock = mix(vec3(0.17, 0.165, 0.19), vec3(0.36, 0.33, 0.32), band * 0.55 + mid * 0.45);
	rock *= 0.66 + 0.50 * crack;
	// grass creeps up what is not too steep
	vec3 grass = mix(vec3(0.10, 0.17, 0.055), vec3(0.21, 0.26, 0.085), mid);
	float green = smoothstep(0.50, 0.70, flatness) * (1.0 - smoothstep(34.0, 66.0, world.y + broad * 22.0));
	vec3 colour = mix(rock, grass, green);
	// woods: a dark nap of tree tops, ragged along its upper edge
	vec2 tree = vec2(wall.x * 0.42, world.y * 0.40 + length(world.xz) * 0.10);
	tree.x += step(1.0, mod(tree.y, 2.0)) * 0.5;
	vec2 cell = fract(tree) - vec2(0.5, 0.0);
	float tip = step(abs(cell.x), (1.0 - cell.y) * 0.62);
	vec3 woods = mix(vec3(0.020, 0.050, 0.024), vec3(0.055, 0.115, 0.045), tip * (0.35 + 0.65 * cell.y)) * (0.75 + 0.5 * hash(floor(tree)));
	float near = 1.0 - smoothstep(60.0, 130.0, length(VERTEX));      // painted tops are for far off
	woods = mix(woods, vec3(0.030, 0.062, 0.028) * (0.6 + fine + 0.4 * mid), near);
	float line = 27.0 + broad * 24.0 + mix(hash(vec2(floor(tree.x), 2.0)) - 0.5, fine - 0.5, near) * 7.0;
	colour = mix(colour, woods, (1.0 - smoothstep(line, line + 3.0, world.y)) * smoothstep(0.30, 0.45, flatness));
	// snow
	float lies = smoothstep(0.46, 0.60, flatness + (world.y - 88.0) * 0.0042) * smoothstep(58.0, 80.0, world.y + broad * 20.0 - 6.0);
	colour = mix(colour, vec3(0.78, 0.83, 0.92) * (0.90 + 0.10 * fine), lies);
	ALBEDO = colour * mix(0.62, 1.08, COLOR.r);
	ROUGHNESS = 1.0;
}
