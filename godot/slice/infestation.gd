extends RefCounted
## The kinds of growth, and where they lie. Every kind pays the same magic; the
## tougher ones pay more of it. Layout is worked out from the stone itself, so it
## is the same every time and nothing about it needs saving.

enum {SOFT, ROOTED, HARD, CORRUPT, CURSE}

const TYPES := [
	{"name": "soft moss", "toughness": 1.0, "value": 1.0, "likes": []},
	{"name": "rooted moss", "toughness": 2.2, "value": 1.6, "likes": ["scraper", "brush", "rotary", "vacuum"]},
	{"name": "hardened crust", "toughness": 4.0, "value": 3.0, "likes": ["scraper", "rotary", "staff"]},
	{"name": "ancient corruption", "toughness": 5.5, "value": 4.0, "likes": ["sprayer", "staff", "rotary"]},
	{"name": "deep-rooted curse", "toughness": 8.0, "value": 6.0, "likes": ["staff", "scraper", "vacuum"]},
]
const LIKED := 1.5               # how much harder a suited tool bites

## Where the tough growth lies. `joint` is how near a joint the roots gather;
## `crust` how much of the rest hardens. It gets thicker the further into the job.
const LAYOUT := {
	"hand_r": {"joints": ["wrist_r"], "joint": 6.0, "crust": 0.05},
	"hand_l": {"joints": ["wrist_l"], "joint": 6.0, "crust": 0.05},
	"forearm_r": {"joints": ["elbow_r", "wrist_r"], "joint": 7.5, "crust": 0.22},
	"forearm_l": {"joints": ["elbow_l", "wrist_l"], "joint": 7.5, "crust": 0.22},
	"upperarm_r": {"joints": ["elbow_r"], "joint": 7.5, "crust": 0.14},
	"upperarm_l": {"joints": ["elbow_l"], "joint": 7.5, "crust": 0.14},
	"leg_r": {"joints": ["hip_r", "ankle_r"], "joint": 9.0, "crust": 0.24},
	"leg_l": {"joints": ["hip_l", "ankle_l"], "joint": 9.0, "crust": 0.24},
	"foot_r": {"joints": ["ankle_r"], "joint": 7.0, "crust": 0.16},
	"foot_l": {"joints": ["ankle_l"], "joint": 7.0, "crust": 0.16},
	"torso": {"joints": ["hip_r", "hip_l"], "joint": 12.0, "crust": 0.3, "corrupt": 0.22},
	"head": {"joints": [], "joint": 0.0, "crust": 0.34, "corrupt": 0.3},
}

## `at` in the giant's resting space, `crevice` 0..1.
static func kind_at(at: Vector3, crevice: float, plan: Dictionary, rings: Dictionary, noise: FastNoiseLite) -> int:
	var near := INF
	for joint: String in plan.joints:
		near = minf(near, at.distance_to(rings[joint].centre))
	# ancient corruption: its own blotches, on the oldest parts of the curse
	if plan.has("corrupt") and noise.get_noise_3dv(at * 1.3 + Vector3.ONE * 90.0) > 0.62 - plan.corrupt * 1.6:
		return CORRUPT
	# broad irregular blotches of crust
	if noise.get_noise_3dv(at) > 0.62 - plan.crust * 1.6:
		return HARD
	if near + noise.get_noise_3dv(at * 3.0 + Vector3.ONE * 40.0) * 5.0 < plan.joint or crevice > 0.55:
		return ROOTED
	return SOFT
