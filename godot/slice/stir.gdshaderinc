// What the tool in your hands does to the moss still growing round it. One set of
// numbers for every tool, filled in by stir.gd; the coat and the fronds both use it.
global uniform vec4 stir_at;      // the middle, and how far it reaches
global uniform vec4 stir_to;      // where it is drawn to, and how many metres it stretches
global uniform vec4 stir_how;     // shake, lift, press, swirl
global uniform vec4 stir_side;    // a direction it reaches further in, and how many times

float stir_hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// How far a bit of moss moves, in the world. `tip` is 0 at its root and 1 at its end.
vec3 stir(vec3 world, vec3 normal, float tip) {
	vec3 off = world - stir_at.xyz;
	off -= stir_side.xyz * dot(off, stir_side.xyz) * (1.0 - 1.0 / stir_side.w);
	float d = length(off) / stir_at.w;
	if (d >= 1.0) {
		return vec3(0.0);
	}
	float w = 1.0 - d * d;
	w *= w;
	float own = stir_hash(floor(world * 1.3));
	vec3 move = vec3(sin(TIME * 47.0 + own * 40.0), sin(TIME * 53.0 + own * 70.0), sin(TIME * 41.0 + own * 90.0)) * stir_how.x * (1.0 - d) * tip;
	// pressed flat in the middle, it stands up in a lip round the edge
	float lip = smoothstep(0.22, 0.5, d) * smoothstep(1.0, 0.5, d);
	float up = mix(w, lip, step(0.01, stir_how.z)) * stir_how.y * (0.7 + 0.3 * sin(TIME * 17.0 + own * 6.3));
	move += normal * (up * tip - stir_how.z * smoothstep(0.45, 0.0, d) * tip);
	move += off / max(length(off), 0.01) * lip * stir_how.z * 1.6 * tip;      // and leans away from it
	vec3 way = stir_to.xyz - world;
	move += way / max(length(way), 0.01) * stir_to.w * w * (0.45 + 0.55 * own) * tip * tip;
	move += cross(normal, off / max(length(off), 0.01)) * stir_how.w * w * tip;
	return move;
}
