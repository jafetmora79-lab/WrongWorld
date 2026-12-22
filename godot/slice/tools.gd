extends RefCounted
## The ladder. Each step is clearly better than the one before.
## kind: hand, rake, vacuum, washer or staff. Pixies are helpers on top of the tool.

const LIST := [
	{"name": "Bare hands", "price": 0, "kind": "hand", "radius": 0.75, "carry": 40, "about": "Click to pull a patch of moss."},
	{"name": "Quick hands", "price": 30, "kind": "hand", "radius": 0.8, "carry": 60, "about": "Hold the button to keep pulling."},
	{"name": "Reinforced gloves", "price": 130, "kind": "hand", "radius": 1.3, "carry": 150, "about": "Bigger handfuls, and room for more."},
	{"name": "Wooden rake", "price": 350, "kind": "rake", "width": 2.6, "reach": 5.0, "about": "Sweeps a strip back into a pile. Walk the pile to a cauldron."},
	{"name": "Iron rake", "price": 700, "kind": "rake", "width": 4.0, "reach": 7.0, "about": "Wider and longer strokes."},
	{"name": "Enchanted rake", "price": 1200, "kind": "rake", "width": 5.0, "reach": 8.0, "auto": true, "about": "Huge strokes. The moss flies to the cauldrons by itself."},
	{"name": "Moss vacuum", "price": 2000, "kind": "vacuum", "radius": 2.8, "reach": 14.0, "carry": 600, "about": "Hold to suck moss off. Empty the tank at a cauldron."},
	{"name": "Enchanted collector", "price": 3000, "kind": "vacuum", "radius": 3.3, "reach": 18.0, "auto": true, "about": "A wider mouth, and it never fills up."},
	{"name": "Pixie companions", "price": 4000, "kind": "vacuum", "radius": 3.3, "reach": 18.0, "auto": true, "pixies": 3, "about": "Three pixies clean beside you."},
	{"name": "Pixie swarm", "price": 5000, "kind": "vacuum", "radius": 3.3, "reach": 18.0, "auto": true, "pixies": 9, "about": "Nine pixies, and they aim better."},
	{"name": "Rune washer", "price": 6000, "kind": "washer", "radius": 3.6, "reach": 40.0, "auto": true, "pixies": 9, "about": "A long jet of rune water."},
	{"name": "Wide rune washer", "price": 7000, "kind": "washer", "radius": 5.0, "reach": 45.0, "auto": true, "pixies": 9, "about": "Washes whole stones at once."},
	{"name": "Storm staff", "price": 8500, "kind": "staff", "radius": 4.5, "reach": 36.0, "auto": true, "pixies": 9, "about": "Sends a wave of wind rolling ahead."},
	{"name": "Ancient cleansing staff", "price": 10000, "kind": "staff", "radius": 7.5, "reach": 56.0, "auto": true, "pixies": 12, "about": "The old magic of the valley. Clears hillsides."},
]
