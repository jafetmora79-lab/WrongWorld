extends RefCounted
## Every purchase in the game, in four tracks. One row per upgrade.
## Within a track the order is the order on screen; `needs` lists what must be owned first.

const CATEGORIES := ["Equipment", "Abilities", "Collection", "Companions"]

## The tool ladder. kind decides how it cleans (see cleaning.gd).
const EQUIPMENT := [
	{"id": "hands", "area": 0.61, "name": "Bare hands", "price": 0, "kind": "grab", "radius": 0.7, "reach": 4.5, "cooldown": 0.34, "text": "Pick one patch at a time."},
	{"id": "gloves", "area": 0.94, "name": "Gardening gloves", "price": 750, "kind": "grab", "radius": 1.15, "reach": 4.5, "cooldown": 0.36, "text": "Bigger handfuls with every grab."},
	{"id": "scraper", "area": 1.76, "name": "Hand scraper", "price": 1880, "kind": "scraper", "width": 1.1, "length": 4.0, "reach": 5.0, "cooldown": 0.55, "text": "Peels a long strip toward you."},
	{"id": "wide_scraper", "area": 2.47, "name": "Wide scraper", "price": 2680, "kind": "scraper", "width": 2.8, "length": 4.8, "reach": 5.5, "cooldown": 0.65, "text": "Lifts broad sheets of moss."},
	{"id": "brush", "area": 0.4, "name": "Stone brush", "price": 2780, "kind": "brush", "radius": 1.7, "reach": 5.5, "cooldown": 0.09, "text": "Hold and scrub: cleans wherever it touches."},
	{"id": "rotary", "area": 0.41, "name": "Rotary brush", "price": 4130, "kind": "rotary", "radius": 2.4, "reach": 6.0, "cooldown": 0.08, "text": "A spinning head sweeps in circles."},
	{"id": "rotary2", "area": 0.41, "name": "Enchanted rotary brush", "price": 4140, "kind": "rotary", "radius": 3.4, "reach": 8.0, "cooldown": 0.07, "text": "Crystal powered, much wider."},
	{"id": "vacuum", "area": 0.68, "name": "Moss vacuum", "price": 3330, "kind": "vacuum", "angle": 14.0, "radius": 2.8, "reach": 14.0, "cooldown": 0.1, "text": "Sucks moss off in a cone."},
	{"id": "cyclone", "area": 0.7, "name": "Cyclone vacuum", "price": 3740, "kind": "vacuum", "angle": 18.0, "radius": 3.7, "reach": 19.0, "cooldown": 0.09, "text": "Stronger suction, longer reach."},
	{"id": "sprayer", "area": 0.72, "name": "Pressure sprayer", "price": 3410, "kind": "sprayer", "radius": 4.2, "reach": 38.0, "cooldown": 0.08, "text": "Blasts moss from far and high."},
	{"id": "sprayer2", "area": 0.73, "name": "Enchanted pressure sprayer", "price": 4260, "kind": "sprayer", "radius": 5.2, "reach": 46.0, "cooldown": 0.07, "text": "A wide crystal stream."},
	{"id": "wind_staff", "area": 13.75, "name": "Wind staff", "price": 4260, "kind": "staff", "radius": 4.5, "reach": 36.0, "cooldown": 1.1, "text": "A gust tears moss away ahead of you."},
	{"id": "ancient_staff", "area": 16.0, "name": "Ancient cleansing staff", "price": 3230, "kind": "staff", "radius": 7.5, "reach": 56.0, "cooldown": 1.0, "text": "The old magic. Clears hillsides."},
	{"id": "runed_scraper", "area": 14.4, "name": "Runed stone scraper", "price": 7650, "kind": "scraper", "width": 4.5, "length": 7.0, "reach": 8.0, "cooldown": 0.8, "model": "wide_scraper", "tint": "5fd8ff", "land": 2, "text": "Mountain work: lifts a doorway of moss at a stroke."},
	{"id": "sun_staff", "area": 21.0, "name": "Sun staff", "price": 12860, "kind": "staff", "radius": 8.5, "reach": 60.0, "cooldown": 1.0, "model": "ancient_staff", "tint": "ffd24a", "land": 2, "text": "Noon in your hands. Even the deep curse shrinks from it."},
]

const ABILITIES := [
	{"id": "sprint", "name": "Sprint", "price": 190, "needs": [], "icon": "sprint", "text": "Hold Shift to run."},
	{"id": "quick1", "name": "Quick Hands I", "price": 280, "needs": [], "icon": "quick1", "text": "Hold to keep picking, and faster."},
	{"id": "boots", "name": "Lightweight Boots", "price": 2350, "needs": [], "icon": "boots", "text": "Walk 30% faster."},
	{"id": "climb1", "name": "Climbing Gloves I", "price": 370, "needs": [], "icon": "climb1", "text": "Climb him: just walk into his stone."},
	{"id": "quick2", "name": "Quick Hands II", "price": 1880, "needs": ["quick1"], "icon": "quick2", "text": "Picking is faster still."},
	{"id": "sprint2", "name": "Sprint II", "price": 3270, "needs": ["sprint"], "icon": "sprint2", "text": "Run much faster."},
	{"id": "climb2", "name": "Climbing Gloves II", "price": 2880, "needs": ["climb1"], "icon": "climb2", "text": "Climb 50% faster."},
	{"id": "legs", "name": "Strong Legs", "price": 2870, "needs": ["boots"], "icon": "legs", "text": "Jump much higher."},
	{"id": "climb3", "name": "Climbing Gloves III", "price": 4140, "needs": ["climb2"], "icon": "climb3", "text": "Climb faster again."},
	{"id": "dexterity", "name": "Improved Dexterity", "price": 3320, "needs": ["quick2"], "icon": "dexterity", "text": "Every tool works 30% faster."},
	{"id": "spider", "name": "Spider Gloves", "price": 3340, "needs": ["climb2"], "icon": "spider", "text": "Climb overhangs and undersides."},
	{"id": "grapple", "name": "Grappling Hook", "price": 3340, "needs": ["climb1"], "icon": "grapple", "text": "Press Q to fly to the stone you aim at."},
	{"id": "cloak", "name": "Wind Cloak", "price": 4250, "needs": ["grapple"], "icon": "cloak", "text": "Hold Space while falling to glide."},
	{"id": "wind_boots", "name": "Wind Boots", "price": 4260, "needs": ["cloak", "sprint2", "legs"], "icon": "wind_boots", "text": "Run and leap like the wind."},
	{"id": "levitation", "name": "Levitation", "price": 3240, "needs": ["wind_boots"], "icon": "levitation", "text": "Hold Space in the air to rise, for a few seconds."},
	{"id": "stone_grip", "name": "Stone Grip", "price": 5090, "needs": ["climb3"], "icon": "climb3", "land": 2, "text": "Climb like a lizard."},
	{"id": "keen_eye", "name": "Keen Eye", "price": 2550, "needs": [], "icon": "quick2", "land": 2, "text": "A light stands over the nearest buried secret."},
	{"id": "stride", "name": "Mountain Stride", "price": 13200, "needs": ["wind_boots"], "icon": "wind_boots", "land": 2, "text": "Walk and run 20% faster."},
	{"id": "deep_hands", "name": "Deep Hands", "price": 13180, "needs": ["dexterity"], "icon": "dexterity", "land": 2, "text": "Every tool bites 15% harder."},
	{"id": "charm1", "name": "Root Charm", "price": 13460, "needs": [], "icon": "quick1", "land": 2, "text": "Carved under the hill: every tool bites 8% harder."},
	{"id": "charm2", "name": "Stone Charm", "price": 13190, "needs": ["charm1"], "icon": "quick2", "land": 2, "text": "Another 8% bite."},
	{"id": "charm3", "name": "Mountain Charm", "price": 15710, "needs": ["charm2"], "icon": "dexterity", "land": 2, "text": "The last charm: 8% more again."},
]

const COLLECTION := [
	{"id": "pouch", "name": "Starting pouch", "price": 0, "needs": [], "icon": "pouch", "capacity": 30, "text": "Carries 30 moss."},
	{"id": "cloth_bag", "name": "Cloth bag", "price": 280, "needs": ["pouch"], "icon": "cloth_bag", "capacity": 75, "text": "Carries 75 moss."},
	{"id": "backpack", "name": "Leather backpack", "price": 1410, "needs": ["cloth_bag"], "icon": "backpack", "capacity": 150, "text": "Carries 150 moss."},
	{"id": "backpack2", "name": "Reinforced backpack", "price": 2770, "needs": ["backpack"], "icon": "backpack2", "capacity": 350, "text": "Carries 350 moss."},
	{"id": "backpack3", "name": "Enchanted backpack", "price": 3330, "needs": ["backpack2"], "icon": "backpack3", "capacity": 750, "text": "Carries 750 moss."},
	{"id": "bottomless", "name": "Bottomless sack", "price": 4250, "needs": ["backpack3"], "icon": "bottomless", "capacity": 1500, "text": "Carries 1,500 moss."},
	{"id": "compression", "name": "Magical compression", "price": 4240, "needs": ["bottomless"], "icon": "compression", "capacity": 3000, "text": "Carries 3,000 moss."},
	{"id": "portable", "name": "Portable cauldron", "price": 3450, "needs": ["backpack2"], "icon": "portable", "text": "Press C to turn your bag into magic anywhere."},
	{"id": "connection", "name": "Magical connection", "price": 4240, "needs": ["portable"], "icon": "connection", "text": "Moss becomes magic the moment you collect it."},
]

const COMPANIONS := [
	{"id": "pixie1", "name": "First pixie", "price": 1880, "needs": [], "icon": "pixie1", "text": "A helper that cleans small patches near you."},
	{"id": "pixies", "name": "Pixie companions", "price": 4130, "needs": ["pixie1"], "icon": "pixies", "text": "Two more helpers."},
	{"id": "courier", "name": "Pixie courier", "price": 3340, "needs": ["pixie1"], "icon": "courier", "text": "Carries your bag to the cauldron every 20 seconds."},
	{"id": "bright", "name": "Improved pixies", "price": 4250, "needs": ["pixies"], "icon": "bright", "text": "Pixies work twice as fast."},
	{"id": "swarm", "name": "Pixie swarm", "price": 4240, "needs": ["bright"], "icon": "swarm", "text": "Four more helpers, and they pick better targets."},
	{"id": "greater", "name": "Greater pixies", "price": 5300, "needs": ["swarm"], "icon": "greater", "text": "They hunt down the last patches and crevices."},
	{"id": "elders", "name": "Elder pixies", "price": 14650, "needs": ["greater"], "icon": "greater", "land": 2, "text": "Old pixies from the mountain: your swarm works twice as hard."},
]

static func list(category: int) -> Array:
	return [EQUIPMENT, ABILITIES, COLLECTION, COMPANIONS][category]

static func find(id: String) -> Dictionary:
	for c in 4:
		var rows := list(c)
		for i in rows.size():
			if rows[i].id == id:
				var row: Dictionary = rows[i].duplicate()
				row.category = c
				row.index = i
				# equipment is one ladder: each step needs the one before
				if c == 0:
					row.needs = [] if i == 0 else [rows[i - 1].id]
					row.icon = "gloves" if id == "hands" else row.get("model", id)
				return row
	return {}

## What everything sold up to that guardian costs.
static func total_price(land := 1) -> int:
	var sum := 0
	for c in 4:
		for row in list(c):
			if row.get("land", 1) <= land:
				sum += row.price
	return sum
