shader_type spatial;
render_mode cull_disabled;
// The sculpted people: everything is in the one painted picture, shadows included.
// Two things are done to it on the way: the painted brows and smile are slid about on
// the skin (assets/people/alive.py says where they are), and cloth can be dyed.

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float brow = 0.0;      // -1 low, 1 raised
uniform float worry = 0.0;     // -1 cross: the inner ends down. 1 worried: up
uniform float smile = 0.0;     // -1 the corners down, 1 up
uniform float mouth = -0.08;   // how far below the lids' hinge
uniform float dye = 0.0;       // turns of the colour wheel
uniform vec2 cloth = vec2(0.0, 0.1);      // the hue it has now, and how far that may be off
uniform float shade = 1.0;     // of the dyed cloth

varying vec2 at;
varying vec2 is;

void vertex() {
	at = UV2 - 0.5;
	is = COLOR.rg;
}

vec3 turned(vec3 c, float turn) {
	const vec3 grey = vec3(0.57735);
	float a = turn * TAU;
	return max(c * cos(a) + cross(grey, c) * sin(a) + grey * dot(grey, c) * (1.0 - cos(a)), vec3(0.0));
}

void fragment() {
	// where on the face this bit of paint has to come from
	float x = abs(at.x);
	float over = smoothstep(0.020, 0.036, at.y) * (1.0 - smoothstep(0.070, 0.115, at.y)) * (1.0 - smoothstep(0.085, 0.115, x));
	float up = over * (brow * 0.010 + worry * 0.0085 * (1.0 - smoothstep(0.018, 0.075, x) * 1.5));
	up += smile * 0.0085 * (smoothstep(0.004, 0.030, x) - 0.25) * exp(-pow((at.y - mouth) / 0.017, 2.0)) * (1.0 - smoothstep(0.036, 0.055, x));
	up *= step(0.99, is.r);
	vec2 px = dFdx(at);
	vec2 py = dFdy(at);
	float whole = px.x * py.y - py.x * px.y;
	vec2 slide = vec2(0.0);
	if (abs(up) > 0.0002 && abs(whole) > 1e-12) {      // up the face, in steps of the picture
		vec2 back = vec2(py.x, -px.x) * up / whole;
		slide = clamp(dFdx(UV) * back.x + dFdy(UV) * back.y, vec2(-0.03), vec2(0.03));
	}
	vec3 colour = textureGrad(paint, UV + slide, dFdx(UV), dFdy(UV)).rgb;
	if (dye != 0.0) {
		// only the garment that has this hue: skin, linen, leather and wood stay what they are
		float most = max(colour.r, max(colour.g, colour.b));
		float gap = most - min(colour.r, min(colour.g, colour.b));
		float hue = most == colour.r ? (colour.g - colour.b) / max(gap, 0.0001) : most == colour.g ? 2.0 + (colour.b - colour.r) / max(gap, 0.0001) : 4.0 + (colour.r - colour.g) / max(gap, 0.0001);
		float away = abs(fract(hue / 6.0 - cloth.x + 0.5) - 0.5);
		float much = (1.0 - smoothstep(cloth.y * 0.8, cloth.y * 1.15, away)) * smoothstep(0.08, 0.18, gap / max(most, 0.001));
		colour = mix(colour, turned(colour, dye) * shade, smoothstep(0.6, 1.0, is.g) * much);
	}
	colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.86) * 0.70;
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	// a little light round the edge, so people stand out from what is behind them
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = colour * (rim * 0.45 + 0.03);
}

// Matte and soft: light creeps a little past the edge, nothing shines, and a
// round cheek never throws a ragged shadow on itself.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float soft = clamp((facing + 0.35) / 1.35, 0.0, 1.0);
	float shaded = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, smoothstep(0.05, 0.45, facing)) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * shaded * soft / PI;
}
