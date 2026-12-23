extends RefCounted
## The kinds of growth, and where they lie. Every kind pays the same magic; the
## tougher ones pay more of it. Layout is worked out from the stone itself, so it
## is the same every time and nothing about it needs saving.

enum {SOFT, ROOTED, HARD}

const TYPES := [
	{"name": "soft moss", "toughness": 1.0, "value": 1.0, "likes": []},
	{"name": "rooted moss", "toughness": 2.6, "value": 1.6, "likes": ["scraper", "brush", "rotary"]},
	{"name": "hardened crust", "toughness": 6.0, "value": 3.0, "likes": ["scraper", "rotary", "staff"]},
]
const LIKED := 1.5               # how much harder a suited tool bites

## Which growth kinds appear where. Pieces not listed carry soft moss only.
## `joint` is how near a joint the roots gather; `crust` how much of the rest hardens.
const LAYOUT := {
	"forearm_r": {"joints": ["elbow_r", "wrist_r"], "joint": 7.5, "crust": 0.22},
	"upperarm_r": {"joints": ["elbow_r"], "joint": 7.5, "crust": 0.12},
}

## `at` in the giant's resting space, `crevice` 0..1.
static func kind_at(at: Vector3, crevice: float, plan: Dictionary, rings: Dictionary, noise: FastNoiseLite) -> int:
	var near := INF
	for joint: String in plan.joints:
		near = minf(near, at.distance_to(rings[joint].centre))
	# broad irregular blotches of crust
	if noise.get_noise_3dv(at) > 0.62 - plan.crust * 1.6:
		return HARD
	if near + noise.get_noise_3dv(at * 3.0 + Vector3.ONE * 40.0) * 5.0 < plan.joint or crevice > 0.55:
		return ROOTED
	return SOFT
