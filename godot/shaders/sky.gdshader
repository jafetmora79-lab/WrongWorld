shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float size = 0.5;
	for (int i = 0; i < 5; i++) {
		total += noise(p) * size;
		p *= 2.1;
		size *= 0.5;
	}
	return total;
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 colour = mix(vec3(0.93, 0.66, 0.45), vec3(0.36, 0.56, 0.80), smoothstep(0.0, 0.22, up));
	colour = mix(colour, vec3(0.09, 0.22, 0.52), smoothstep(0.2, 0.9, up));
	vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float toward = clamp(dot(EYEDIR, sun_dir), 0.0, 1.0);
	colour += vec3(1.0, 0.65, 0.35) * pow(toward, 8.0) * 0.35;
	colour += vec3(1.0, 0.92, 0.7) * smoothstep(0.9993, 0.9996, toward) * 3.0;
	// drifting clouds, lit from the sun side
	vec2 plane = EYEDIR.xz / (up + 0.12) * 1.4 + vec2(TIME * 0.004, 0.0);
	float cover = smoothstep(0.48, 0.75, fbm(plane));
	float lit = clamp(0.55 + (fbm(plane) - fbm(plane + sun_dir.xz * 0.12)) * 3.0, 0.0, 1.0);
	vec3 cloud = mix(vec3(0.55, 0.52, 0.66), vec3(1.0, 0.89, 0.76), lit);
	colour = mix(colour, cloud, cover * smoothstep(0.0, 0.12, up) * 0.95);
	colour = mix(colour, vec3(0.20, 0.22, 0.16), smoothstep(0.0, -0.08, EYEDIR.y));
	COLOR = colour;
}
