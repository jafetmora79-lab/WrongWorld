extends RefCounted
## The shapes his movements are made of. All of them are 0 before they begin, and
## start and stop without a jerk, except `fall`, which ends in a blow.

## 0 to 1 between two moments.
static func ease_to(from: float, to: float, t: float) -> float:
	var x := clampf((t - from) / (to - from), 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

## Up and back down again between two moments.
static func swell(from: float, to: float, t: float) -> float:
	return 0.0 if t <= from or t >= to else pow(sin(PI * (t - from) / (to - from)), 2.0)

## 0 to 1, faster and faster, the way a great weight comes down.
static func fall(from: float, to: float, t: float) -> float:
	var x := clampf((t - from) / (to - from), 0.0, 1.0)
	return x * x * (1.6 - 0.6 * x)

## The f for which smoothstep(0, 1, f) is k.
static func unsmooth(k: float) -> float:
	return 0.5 - sin(asin(clampf(1.0 - 2.0 * k, -1.0, 1.0)) / 3.0)
