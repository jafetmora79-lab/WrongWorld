shader_type sky;
// The whole day, from where the sun and the moon stand.

uniform vec3 sun_way = vec3(-0.68, 0.5, -0.53);
uniform vec3 moon_way = vec3(0.0, -1.0, 0.0);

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

vec3 blend(vec3 night, vec3 dusk, vec3 day, float h) {
	return mix(night, mix(dusk, day, smoothstep(0.05, 0.42, h)), smoothstep(-0.26, 0.02, h));
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 sun = normalize(sun_way);
	float h = sun.y;
	float dark = smoothstep(0.0, -0.24, h);
	float glow = smoothstep(-0.22, 0.02, h) * smoothstep(0.42, 0.06, h);   // sunrise and sunset
	float toward = clamp(dot(EYEDIR, sun), 0.0, 1.0);
	float side = 0.5 + 0.5 * dot(normalize(EYEDIR.xz + 0.0001), normalize(sun.xz + 0.0001));
	vec3 low = blend(vec3(0.085, 0.14, 0.30), vec3(0.98, 0.42, 0.20), vec3(0.93, 0.66, 0.45), h);
	vec3 mid = blend(vec3(0.040, 0.075, 0.20), vec3(0.60, 0.32, 0.46), vec3(0.36, 0.56, 0.80), h);
	vec3 top = blend(vec3(0.012, 0.024, 0.085), vec3(0.14, 0.15, 0.36), vec3(0.09, 0.22, 0.52), h);
	low = mix(low, mix(vec3(0.52, 0.36, 0.46), low, side), glow);          // pink across from the sun
	vec3 colour = mix(low, mid, smoothstep(0.0, mix(0.22, 0.34, glow), up));
	colour = mix(colour, top, smoothstep(0.2, 0.9, up));
	colour += vec3(1.0, 0.40, 0.12) * pow(side, 5.0) * glow * exp(-up * 6.0) * 0.55;
	// stars, thicker along one band across the sky
	vec2 plane = EYEDIR.xz / (up + 0.12) * 1.4 + vec2(TIME * 0.004, 0.0);
	if (dark > 0.01) {
		vec3 cell = EYEDIR * 95.0;
		vec3 at = floor(cell);
		float pick = hash(at.xy + at.z * 17.3);
		vec3 off = fract(cell) - 0.5 - (vec3(hash(at.yz), hash(at.zx + 3.1), hash(at.xy + 7.7)) - 0.5) * 0.5;
		float band = smoothstep(0.42, 0.0, abs(dot(EYEDIR, normalize(vec3(0.55, 0.45, -0.70)))));
		float star = step(0.93 - band * 0.05, pick) * smoothstep(0.22, 0.02, length(off));
		star *= 0.65 + 0.35 * sin(TIME * (1.0 + pick * 3.0) + pick * 90.0);
		vec3 tint = mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.9, 0.74), hash(at.zy + 1.7));
		colour += (tint * star * (0.5 + fract(pick * 57.0) * 1.3) + vec3(0.10, 0.12, 0.23) * band * fbm(EYEDIR.xz * 5.0 + EYEDIR.y * 3.0) * 0.8) * dark * smoothstep(0.02, 0.2, up);
	}
	// drifting clouds, lit from the sun side, then from the moon's
	vec3 lamp = h > -0.12 ? sun : normalize(moon_way);
	float here = fbm(plane);
	float cover = smoothstep(0.48, 0.75, here) * (1.0 - dark * 0.45);
	float lit = clamp(0.55 + (here - fbm(plane + lamp.xz * 0.12)) * 3.0, 0.0, 1.0);
	vec3 shade = blend(vec3(0.055, 0.080, 0.17), vec3(0.42, 0.25, 0.40), vec3(0.55, 0.52, 0.66), h);
	vec3 bright = blend(vec3(0.21, 0.27, 0.43), mix(vec3(0.95, 0.52, 0.50), vec3(1.0, 0.62, 0.30), side), vec3(1.0, 0.89, 0.76), h);
	// the sun, and the moon with its halo
	vec3 lights = vec3(1.0, 0.65, 0.35) * pow(toward, 8.0) * 0.35 * smoothstep(-0.2, 0.1, h);
	lights += vec3(1.0, 0.55, 0.22) * pow(toward, 60.0) * glow * 0.6;
	float disc = smoothstep(0.9993, 0.9996, toward) * smoothstep(-0.05, 0.0, h);
	lights += mix(vec3(1.0, 0.92, 0.7), vec3(1.0, 0.66, 0.34), glow) * disc * 3.0;
	vec3 moon = normalize(moon_way);
	float near = dot(EYEDIR, moon);
	float full = smoothstep(0.99905, 0.99925, near);
	vec3 across = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(EYEDIR, across), dot(EYEDIR, cross(across, moon))) * 26.0;
	if (full * dark > 0.0) {
		float seas = smoothstep(0.42, 0.66, fbm(face * 2.6 + 4.0));
		colour = mix(colour, vec3(1.0, 1.02, 1.08) * (1.12 - seas * 0.34), full * dark);
	}
	lights += vec3(0.42, 0.55, 0.95) * (pow(max(near, 0.0), 220.0) * 0.45 + pow(max(near, 0.0), 14.0) * 0.12) * dark;
	colour += lights;
	colour = mix(colour, mix(shade, bright, lit), cover * smoothstep(0.0, 0.12, up) * 0.95 * (1.0 - full * dark * 0.6));
	colour = mix(colour, blend(vec3(0.05, 0.07, 0.11), vec3(0.20, 0.17, 0.17), vec3(0.20, 0.22, 0.16), h), smoothstep(0.0, -0.08, EYEDIR.y));
	COLOR = colour;
}
