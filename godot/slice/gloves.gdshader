shader_type spatial;
// The gardening gloves: soft tan leather with tougher pads on the palm and fingertips,
// waxed thread along the raised seams, a canvas cuff and a strap with a brass buckle.
// What each number in the UVs means is in assets/wizard/make_gloves.py.
render_mode cull_disabled;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float thread(float off, float run, float wide) {
	float w = max(fwidth(off), 0.0001);
	return (1.0 - smoothstep(wide, wide + w, abs(off))) * smoothstep(0.12, 0.22, abs(fract(run) - 0.5));
}

void fragment() {
	float turn = UV.x;
	float tip = 1.0 - UV.y;
	float s = UV2.x;
	float kind = 1.0 - UV2.y;
	const vec3 linen = vec3(0.70, 0.55, 0.32);
	vec3 colour;
	float rough = 0.82;
	float shine = 0.0;
	if (kind < 0.5) {
		vec2 at = vec2(turn * 0.05, s);
		float worn = cloud(at * 42.0) * 0.6 + cloud(at * 120.0) * 0.4;
		float grain = cloud(at * 620.0);
		colour = mix(vec3(0.30, 0.155, 0.062), vec3(0.44, 0.255, 0.115), worn) * (0.90 + 0.2 * grain);
		// tougher hide where the work is done, with its own row of stitches
		float edge = max(turn - 0.42, (tip - 0.46) * 0.9);
		float pad = smoothstep(-0.012, 0.012, edge);
		vec3 hide = mix(vec3(0.145, 0.062, 0.026), vec3(0.235, 0.110, 0.046), worn) * (0.86 + 0.28 * grain);
		colour = mix(colour, hide, pad);
		colour *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.05, abs(edge)));
		colour = mix(colour, linen * 0.8, thread(edge - 0.075, s * 150.0 + turn * 6.0, 0.012) * step(0.29, s));
		// the seam round the edge of the hand and up every finger
		float seam = smoothstep(0.27, 0.29, s);
		colour *= 1.0 - 0.4 * seam * (1.0 - smoothstep(0.0, 0.05, abs(abs(turn) - 0.13)));
		colour = mix(colour, linen, seam * thread(turn + 0.21, s * 150.0, 0.014));
	} else if (kind < 1.5) {
		// canvas: UV2.x runs round it, tip is the distance from the elbow
		float far = tip;
		float near = 1.0 - clamp(fwidth(far) * 900.0, 0.0, 1.0);
		float weave = 0.5 + 0.25 * (cos(s * 6.28318 * 150.0) + cos(far * 2200.0)) * near;
		colour = vec3(0.40, 0.285, 0.145) * (0.80 + 0.30 * weave) * (0.88 + 0.24 * cloud(vec2(s * 40.0, far * 160.0)));
		float hem = 1.0 - smoothstep(0.1515, 0.1520, far);
		float neck = smoothstep(0.2345, 0.2350, far);
		colour = mix(colour, vec3(0.200, 0.092, 0.038) * (0.85 + 0.3 * cloud(vec2(s * 200.0, far * 500.0))), max(hem, neck));
		colour *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.003, abs(far - 0.1525)));
		colour = mix(colour, linen, max(thread(far - 0.1590, s * 70.0, 0.0007), thread(far - 0.1625, s * 70.0, 0.0007)));
	} else if (kind < 2.5) {
		float far = tip;
		colour = vec3(0.115, 0.050, 0.022) * (0.8 + 0.4 * cloud(vec2(s * 160.0, far * 500.0)));
		colour = mix(colour, linen * 0.75, max(thread(far - 0.2440, s * 62.0, 0.0006), thread(far - 0.2335, s * 62.0, 0.0006)));
		rough = 0.6;
	} else {
		colour = vec3(0.80, 0.53, 0.18);
		rough = 0.32;
		shine = 0.55;
	}
	float shade = COLOR.r;
	ALBEDO = colour * mix(0.42, 1.0, shade);
	ROUGHNESS = rough;
	METALLIC = shine;
	SPECULAR = 0.3;
}
