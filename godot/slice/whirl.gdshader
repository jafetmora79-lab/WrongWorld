shader_type spatial;
// The wind a vacuum pulls: strokes of air racing down a twisting funnel. The mesh is
// only a grid; its place is worked out here. whirl.gd holds the same sums for the moss.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform float lip = 0.1;
uniform float wide = 2.0;
uniform float far = 6.0;
uniform float clock = 0.0;
uniform float twist = 13.0;
uniform float strands = 5.0;
uniform float power = 0.0;
uniform float shell = 1.0;
uniform vec3 colour = vec3(0.9, 1.0, 0.95);
uniform float open_end = 0.0;     // no barrel to run on into: it ends at the tip
uniform float busy = 0.0;         // how full of moss it is

varying float along;
varying float round_;

void vertex() {
	round_ = UV.x * TAU;
	along = UV.y;
	float r = mix(lip, wide, pow(max(along, 0.0), 1.7)) * shell;
	float sway = far * 0.045 * along * (1.0 - along) * 4.0;
	VERTEX = vec3(cos(round_) * r + sin(along * 5.0 + clock * 3.1) * sway, sin(round_) * r + cos(along * 4.0 + clock * 2.3) * sway, -along * far);
}

void fragment() {
	if (open_end > 0.5 && along < 0.0) {
		discard;
	}
	float in_ = 1.0 - along;
	float turn = (round_ - twist * in_ * in_ - clock * 2.4) / TAU * strands;
	float n = floor(turn);
	float lane = mod(n, strands);
	float across = abs(fract(turn) - 0.5) * 2.0;
	// each stroke is a comet: a round head and a long thinning tail, running home
	float run = fract(in_ * 1.5 - clock * (1.5 + 0.25 * sin(lane * 2.4)) + lane * 0.618);
	float stroke = smoothstep(0.0, 0.75, run) * smoothstep(1.0, 0.94, run);
	float thick = mix(0.12, 0.42, stroke);
	float edge = fwidth(turn) * 2.0 + 0.04;
	float line = smoothstep(thick + edge, thick - edge, across) * stroke;
	float haze = 0.05 * in_ + 0.12 * smoothstep(0.75, 1.0, in_);
	float ends = smoothstep(1.0, 0.82, along);
	// crumbs and green dust go round in it
	float dust = busy * smoothstep(0.35, 0.8, stroke) * (0.35 + 0.65 * fract(lane * 0.618 + 0.3));
	ALBEDO = mix(colour, vec3(0.42, 0.60, 0.10), clamp(dust, 0.0, 0.8));
	ALPHA = clamp(line * mix(0.38, 0.8, in_) + haze * (1.0 + busy * 2.0), 0.0, 1.0) * ends * power;
}
