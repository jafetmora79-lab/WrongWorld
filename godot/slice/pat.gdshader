shader_type spatial;
// Loose moss: hundreds of tiny curled fronds over a dark tangle, the way it
// comes off a stone. UV runs across and along a frond; UV2 = (how far out of the
// tangle, 1 for the tangle itself); COLOR = its own tint, alpha 0 for dead brown.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

global uniform float night;
uniform vec3 dye = vec3(0.40, 0.52, 0.055);
uniform float glow = 0.0;

varying float brown;

void vertex() {
	brown = 1.0 - COLOR.a;
}

void fragment() {
	float tangle = UV2.y;
	float across = abs(UV.x - 0.5) * 2.0;
	if (tangle < 0.5) {
		// a feather: a rib, and leaflets slanting forward off it, shorter to the tip
		float wide = sin(clamp(UV.y * 0.86 + 0.14, 0.0, 1.0) * 3.14159) * 0.95;
		float comb = fract(UV.y * 6.0 - across * 1.1);
		if (across > 0.16 && (across > wide || comb > 0.62)) {
			discard;
		}
	}
	vec3 live = dye * COLOR.rgb;
	vec3 dead = vec3(0.30, 0.165, 0.07) * COLOR.rgb;
	vec3 c = mix(live, dead, brown) * mix(0.42, 1.12, UV2.x);
	ALBEDO = mix(c, mix(dye * 0.34, vec3(0.13, 0.075, 0.034), brown), tangle);
	EMISSION = c * (glow + night * 0.12) * (1.0 - tangle) * (1.0 - brown);
	BACKLIGHT = c * 0.35;
	// both faces of a frond take the light of the tuft it grows on
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}
