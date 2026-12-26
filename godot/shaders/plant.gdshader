shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;

global uniform vec3 walker;
global uniform vec2 season;       // autumn, snow: only the opening film turns the year (slice/film.gd)

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.6 + world.x * 0.35 + world.z * 0.27) + 0.4 * sin(TIME * 3.1 + world.z);
	VERTEX.x += sway * 0.07 * UV.y;
	// it leans out of your way as you push through
	vec2 off = world.xz - walker.xz;
	float push = (1.0 - smoothstep(0.2, 1.3, length(off))) * step(abs(world.y - walker.y - 0.5), 2.0) * min(UV.y, 1.2);
	if (push > 0.0) {
		vec2 out_ = normalize(off + vec2(0.001));
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(out_.x, -0.55, out_.y) * push * 0.38;
	}
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 colour = COLOR.rgb;
	if (UV2.x > 2.5) {
		// a bough of needles: side twigs swept forward, shorter toward the tip
		float along = UV2.x - 3.0;
		float across = abs(UV2.y);
		float reach = (1.0 - along * 0.86) * smoothstep(-0.12, 0.16, along);
		float at = along * 9.0 - across * 3.4 + step(0.0, UV2.y) * 0.5;
		float gap = abs(fract(at) - 0.5) * 2.0;
		float ragged = 0.80 + 0.20 * fract(sin(floor(at) * 12.7 + COLOR.g * 91.0) * 437.5);
		if (across > reach * ragged || gap > 0.86 - across * 0.25 && across > 0.07) {
			discard;
		}
		colour *= mix(0.55, 1.45, clamp(across * 0.6 + along * 0.6, 0.0, 1.0)) * mix(1.12, 0.8, gap);
	} else if (UV2.x > 0.5) {
		// a spray: a twig, and pairs of pointed leaves leaning up it
		float along = UV2.x - 1.0;
		float across = UV2.y;
		float reach = sin(3.1416 * (0.10 + along * 0.82)) * 0.98;
		float out_ = abs(across) / max(reach, 0.01);
		float at = along * 5.5 - abs(across) * 1.25 + step(0.0, across) * 0.5;
		float gap = abs(fract(at) - 0.5) * 2.0;
		float leaf = pow(max(4.0 * out_ * (1.0 - out_), 0.0), 0.55) * 0.95;
		float twig = step(abs(across), 0.05) * step(along, 0.9);
		if (gap > leaf && twig < 0.5) {
			discard;
		}
		float own = fract(sin(floor(at) * 12.7 + sign(across) * 4.1 + COLOR.r * 91.0) * 437.5);
		colour *= mix(0.62, 1.22, out_) * (0.82 + own * 0.36);
		colour *= mix(0.80, 1.0, smoothstep(0.0, 0.16, gap));          // the rib down the middle of each
		colour = mix(colour, colour * vec3(1.25, 1.05, 0.6), step(0.86, own) * 0.7);
		colour = mix(colour, vec3(0.10, 0.06, 0.03), twig * step(gap, 2.0) * step(leaf, gap));
	}
	if (season.x + season.y > 0.0) {
		float light = dot(colour, vec3(0.3, 0.6, 0.1));
		float leafy = smoothstep(0.0, 0.05, colour.g - max(colour.r, colour.b)) * (UV2.x > 2.5 ? 0.25 : 1.0);
		vec3 gold = light * mix(vec3(2.6, 0.75, 0.10), vec3(2.3, 1.35, 0.16), fract(COLOR.r * 37.0 + COLOR.g * 91.0));
		colour = mix(colour, gold, season.x * leafy);
		colour = mix(colour, vec3(0.52, 0.58, 0.70), season.y * smoothstep(-0.25, 0.55, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * 0.9);
	}
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
