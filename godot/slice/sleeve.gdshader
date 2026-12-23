shader_type spatial;
// The player's arms: a russet tweed shirt, a canvas cuff, a knitted band, and skin that
// gardening gloves can cover. The model says which is which (red skin, green cuff,
// blue sleeve); only the skin still uses the wizard's paint.
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float gloved = 0.0;
uniform vec3 glove : source_color = vec3(0.45, 0.27, 0.13);

varying vec3 at;      // where on the forearm: y runs from elbow to hand

void vertex() {
	at = CUSTOM0.xyz;
}

// 1 on a line of stitches at height s, broken into dashes
float stitches(float s, float turn, float where, float count) {
	return (1.0 - smoothstep(0.0011, 0.0020, abs(s - where))) * smoothstep(0.30, 0.42, abs(fract(turn * count) - 0.5) * -1.0 + 0.75);
}

void fragment() {
	vec3 skin = texture(paint, UV).rgb;
	float light = dot(skin, vec3(0.299, 0.587, 0.114));
	skin = mix(skin, glove * (0.35 + light * 1.1), gloved) * 0.8;
	float s = at.y;
	float turn = atan(at.x, at.z) / 6.28318;
	// tweed: a herringbone that turns back on itself, with flecks in the yarn
	float col = turn * 30.0;
	float zig = abs(fract(col * 0.5) - 0.5) * 2.0;
	float line = fract((s * 95.0) + zig * 1.6);
	float near = 1.0 - clamp(fwidth(s) * 95.0 * 1.4, 0.0, 1.0);
	float twill = mix(0.5, smoothstep(0.15, 0.4, line) * (1.0 - smoothstep(0.65, 0.95, line)), near);
	float fleck = fract(sin(dot(floor(vec2(turn * 190.0, s * 420.0)), vec2(12.99, 78.23))) * 43758.5);
	vec3 shirt = mix(vec3(0.105, 0.040, 0.028), vec3(0.235, 0.085, 0.050), twill) * mix(1.0, 0.86 + fleck * 0.28, near);
	// the cuff: oiled canvas, bound in leather at both edges, stitched, with two buttons
	float cuff_low = 0.073;
	float cuff_high = 0.197;
	float ribs = 0.5 + 0.5 * cos(turn * 6.28318 * 64.0);
	float cross_ = 0.5 + 0.5 * cos(s * 1500.0);
	vec3 canvas = vec3(0.285, 0.190, 0.095) * mix(1.0, 0.84 + 0.18 * ribs + 0.12 * cross_, near) * (0.96 + 0.08 * fleck * near);
	float bind = max(1.0 - smoothstep(0.012, 0.0135, s - cuff_low), smoothstep(cuff_high - 0.0135, cuff_high - 0.012, s));
	vec3 leather = vec3(0.120, 0.055, 0.024) * (0.85 + 0.3 * fract(sin(dot(floor(vec2(turn * 90.0, s * 240.0)), vec2(41.3, 11.7))) * 1731.7) * near + 0.1);
	canvas = mix(canvas, leather, bind);
	float thread = max(stitches(s, turn, cuff_low + 0.019, 40.0), stitches(s, turn, cuff_high - 0.019, 40.0));
	canvas = mix(canvas, vec3(0.62, 0.52, 0.34), thread);
	canvas *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.006, abs(s - cuff_low - 0.0132))) - 0.45 * (1.0 - smoothstep(0.0, 0.006, abs(s - cuff_high + 0.0132)));
	float brass = 0.0;
	for (int n = 0; n < 2; n++) {
		vec2 off = vec2(at.x + 0.03, s - (0.115 + float(n) * 0.038));
		float d = at.z < 0.0 ? length(off) : 1.0;
		brass = max(brass, 1.0 - smoothstep(0.0085, 0.0095, d));
		canvas *= 1.0 - 0.5 * (1.0 - smoothstep(0.009, 0.014, d)) * (1.0 - step(d, 0.009));
		canvas = mix(canvas, mix(vec3(0.75, 0.50, 0.17), vec3(0.32, 0.19, 0.06), smoothstep(0.003, 0.009, d)), 1.0 - smoothstep(0.0085, 0.0095, d));
	}
	// a knitted band shows below it, with a clean edge on the wrist; gloves have a hem there instead
	float edge = 0.243 + 0.0012 * cos(turn * 6.28318 * 26.0);
	float band = 1.0 - smoothstep(edge - 0.0008, edge + 0.0008, s);
	float rib = 0.5 + 0.5 * cos(turn * 6.28318 * 26.0);
	float vee = 0.5 + 0.5 * cos((s * 230.0 + abs(fract(turn * 26.0) - 0.5) * 1.4) * 6.28318);
	vec3 wool = mix(vec3(0.30, 0.25, 0.185), vec3(0.62, 0.55, 0.43), rib * 0.75 + 0.25 * mix(0.5, vee, near));
	vec3 hem = glove * 0.62 * (0.9 + 0.2 * fleck * near);
	hem = mix(hem, vec3(0.62, 0.52, 0.34), max(stitches(s, turn, 0.236, 34.0), stitches(s, turn, 0.226, 34.0)));
	vec3 inner = mix(wool, hem, gloved);
	inner *= smoothstep(0.190, 0.214, s) * 0.55 + 0.45;                       // in the shade of the cuff
	skin *= 1.0 - 0.35 * (1.0 - smoothstep(edge, edge + 0.010, s));            // and the skin in the shade of the band
	skin = mix(skin, inner, band);

	vec3 cloth = mix(shirt * (1.0 - 0.45 * smoothstep(0.045, 0.072, s)), canvas, step(0.5, COLOR.g / max(COLOR.g + COLOR.b, 0.001)));
	ALBEDO = COLOR.r > 0.5 ? skin : cloth;
	ROUGHNESS = mix(0.88, 0.35, brass * step(COLOR.r, 0.5));
	METALLIC = 0.0;
	SPECULAR = 0.3;
}
