shader_type spatial;
render_mode cull_back;
// A rope between two places in the world. The mesh is only a straight unit of it: x and
// y go round it and z runs along (slice/hook.gd says where, how slack, how it whips).

uniform vec3 from;
uniform vec3 to;
uniform float sag = 0.0;          // metres it hangs through in the middle
uniform float whip = 0.0;         // metres it snakes from side to side
uniform float waves = 2.0;
uniform float phase = 0.0;
uniform float thick = 0.014;

varying float along;

vec3 spot(float t) {
	vec3 way = normalize(to - from + vec3(0.0001, 0.0, 0.0));
	vec3 side = normalize(cross(way, abs(way.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	float loose = sin(t * PI) * whip;
	float a = t * waves * TAU - phase;
	return mix(from, to, t) - vec3(0.0, sag * 4.0 * t * (1.0 - t), 0.0) + (side * sin(a) + up * cos(a) * 0.7) * loose;
}

void vertex() {
	float t = VERTEX.z;
	vec3 here = spot(t);
	vec3 way = normalize(spot(t + 0.01) - spot(t - 0.01) + vec3(0.00001, 0.0, 0.0));
	vec3 side = normalize(cross(way, abs(way.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	vec3 out_ = side * VERTEX.x + up * VERTEX.y;
	float wide = max(thick, distance(here, CAMERA_POSITION_WORLD) * 0.0011);     // never thinner than you can see
	VERTEX = here + out_ * wide;
	NORMAL = out_;
	along = t * distance(from, to);
}

void fragment() {
	float turn = UV.x * 3.0 + along * 16.0;                  // three strands, twisted
	float fine = clamp(1.0 - fwidth(turn) * 1.6, 0.0, 1.0);
	float strand = abs(fract(turn) * 2.0 - 1.0);
	float hair = sin(turn * 40.0 + along * 90.0) * 0.05 * clamp(1.0 - fwidth(turn) * 20.0, 0.0, 1.0);
	float deep = mix(0.75, 1.0 - pow(strand, 4.0) * 0.65, fine);
	ALBEDO = vec3(0.62, 0.42, 0.17) * (deep + hair);
	ROUGHNESS = 0.9;
}
