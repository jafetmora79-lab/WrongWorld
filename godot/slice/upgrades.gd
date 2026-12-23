extends RefCounted
## Every purchase in the game, in four tracks. One row per upgrade.
## Within a track the order is the order on screen; `needs` lists what must be owned first.

const CATEGORIES := ["Equipment", "Abilities", "Collection", "Companions"]

## The tool ladder. kind decides how it cleans (see cleaning.gd).
const EQUIPMENT := [
	{"id": "hands", "power": 1.0, "name": "Bare hands", "price": 0, "kind": "grab", "radius": 0.7, "reach": 4.5, "cooldown": 0.34, "text": "Pick one patch at a time."},
	{"id": "gloves", "power": 1.4, "name": "Gardening gloves", "price": 350, "kind": "grab", "radius": 1.15, "reach": 4.5, "cooldown": 0.36, "text": "Bigger handfuls with every grab."},
	{"id": "scraper", "power": 2.2, "name": "Hand scraper", "price": 1200, "kind": "scraper", "width": 1.1, "length": 4.0, "reach": 5.0, "cooldown": 0.55, "text": "Peels a long strip toward you."},
	{"id": "wide_scraper", "power": 2.6, "name": "Wide scraper", "price": 1500, "kind": "scraper", "width": 2.8, "length": 4.8, "reach": 5.5, "cooldown": 0.65, "text": "Lifts broad sheets of moss."},
	{"id": "brush", "power": 0.55, "name": "Stone brush", "price": 1300, "kind": "brush", "radius": 1.7, "reach": 5.5, "cooldown": 0.09, "text": "Hold and scrub: cleans wherever it touches."},
	{"id": "rotary", "power": 0.8, "name": "Rotary brush", "price": 1600, "kind": "rotary", "radius": 2.4, "reach": 6.0, "cooldown": 0.08, "text": "A spinning head sweeps in circles."},
	{"id": "rotary2", "power": 1.2, "name": "Enchanted rotary brush", "price": 1900, "kind": "rotary", "radius": 3.4, "reach": 8.0, "cooldown": 0.07, "text": "Crystal powered, much wider."},
	{"id": "vacuum", "power": 0.8, "name": "Moss vacuum", "price": 2200, "kind": "vacuum", "angle": 14.0, "radius": 2.8, "reach": 14.0, "cooldown": 0.1, "text": "Sucks moss off in a cone."},
	{"id": "cyclone", "power": 1.2, "name": "Cyclone vacuum", "price": 2500, "kind": "vacuum", "angle": 18.0, "radius": 3.7, "reach": 19.0, "cooldown": 0.09, "text": "Stronger suction, longer reach."},
	{"id": "sprayer", "power": 1.5, "name": "Pressure sprayer", "price": 2800, "kind": "sprayer", "radius": 4.2, "reach": 38.0, "cooldown": 0.08, "text": "Blasts moss from far and high."},
	{"id": "sprayer2", "power": 2.2, "name": "Enchanted pressure sprayer", "price": 3100, "kind": "sprayer", "radius": 5.2, "reach": 46.0, "cooldown": 0.07, "text": "A wide crystal stream."},
	{"id": "wind_staff", "power": 5.0, "name": "Wind staff", "price": 3600, "kind": "staff", "radius": 4.5, "reach": 36.0, "cooldown": 1.1, "text": "A gust tears moss away ahead of you."},
	{"id": "ancient_staff", "power": 9.0, "name": "Ancient cleansing staff", "price": 4200, "kind": "staff", "radius": 7.5, "reach": 56.0, "cooldown": 1.0, "text": "The old magic. Clears hillsides."},
]

const ABILITIES := [
	{"id": "sprint", "name": "Sprint", "price": 150, "needs": [], "icon": "sprint", "text": "Hold Shift to run."},
	{"id": "quick1", "name": "Quick Hands I", "price": 220, "needs": [], "icon": "quick1", "text": "Hold to keep picking, and faster."},
	{"id": "boots", "name": "Lightweight Boots", "price": 250, "needs": [], "icon": "boots", "text": "Walk 30% faster."},
	{"id": "climb1", "name": "Climbing Gloves I", "price": 1300, "needs": [], "icon": "climb1", "text": "Climb him: just walk into his stone."},
	{"id": "quick2", "name": "Quick Hands II", "price": 500, "needs": ["quick1"], "icon": "quick2", "text": "Picking is faster still."},
	{"id": "sprint2", "name": "Sprint II", "price": 450, "needs": ["sprint"], "icon": "sprint2", "text": "Run much faster."},
	{"id": "climb2", "name": "Climbing Gloves II", "price": 450, "needs": ["climb1"], "icon": "climb2", "text": "Climb 50% faster."},
	{"id": "legs", "name": "Strong Legs", "price": 500, "needs": ["boots"], "icon": "legs", "text": "Jump much higher."},
	{"id": "climb3", "name": "Climbing Gloves III", "price": 650, "needs": ["climb2"], "icon": "climb3", "text": "Climb faster again."},
	{"id": "dexterity", "name": "Improved Dexterity", "price": 700, "needs": ["quick2"], "icon": "dexterity", "text": "Every tool works 30% faster."},
	{"id": "spider", "name": "Spider Gloves", "price": 800, "needs": ["climb2"], "icon": "spider", "text": "Climb overhangs and undersides."},
	{"id": "grapple", "name": "Grappling Hook", "price": 900, "needs": ["climb1"], "icon": "grapple", "text": "Press Q to fly to the stone you aim at."},
	{"id": "cloak", "name": "Wind Cloak", "price": 900, "needs": ["grapple"], "icon": "cloak", "text": "Hold Space while falling to glide."},
	{"id": "wind_boots", "name": "Wind Boots", "price": 1400, "needs": ["cloak", "sprint2", "legs"], "icon": "wind_boots", "text": "Run and leap like the wind."},
	{"id": "levitation", "name": "Levitation", "price": 1700, "needs": ["wind_boots"], "icon": "levitation", "text": "Hold Space in the air to rise, for a few seconds."},
]

const COLLECTION := [
	{"id": "pouch", "name": "Starting pouch", "price": 0, "needs": [], "icon": "pouch", "capacity": 30, "text": "Carries 30 moss."},
	{"id": "cloth_bag", "name": "Cloth bag", "price": 180, "needs": ["pouch"], "icon": "cloth_bag", "capacity": 75, "text": "Carries 75 moss."},
	{"id": "backpack", "name": "Leather backpack", "price": 400, "needs": ["cloth_bag"], "icon": "backpack", "capacity": 150, "text": "Carries 150 moss."},
	{"id": "backpack2", "name": "Reinforced backpack", "price": 550, "needs": ["backpack"], "icon": "backpack2", "capacity": 350, "text": "Carries 350 moss."},
	{"id": "backpack3", "name": "Enchanted backpack", "price": 900, "needs": ["backpack2"], "icon": "backpack3", "capacity": 750, "text": "Carries 750 moss."},
	{"id": "bottomless", "name": "Bottomless sack", "price": 1200, "needs": ["backpack3"], "icon": "bottomless", "capacity": 1500, "text": "Carries 1,500 moss."},
	{"id": "compression", "name": "Magical compression", "price": 1500, "needs": ["bottomless"], "icon": "compression", "capacity": 3000, "text": "Carries 3,000 moss."},
	{"id": "portable", "name": "Portable cauldron", "price": 1500, "needs": ["backpack2"], "icon": "portable", "text": "Press C to turn your bag into magic anywhere."},
	{"id": "connection", "name": "Magical connection", "price": 2200, "needs": ["portable"], "icon": "connection", "text": "Moss becomes magic the moment you collect it."},
]

const COMPANIONS := [
	{"id": "pixie1", "name": "First pixie", "price": 300, "needs": [], "icon": "pixie1", "text": "A helper that cleans small patches near you."},
	{"id": "pixies", "name": "Pixie companions", "price": 600, "needs": ["pixie1"], "icon": "pixies", "text": "Two more helpers."},
	{"id": "courier", "name": "Pixie courier", "price": 900, "needs": ["pixie1"], "icon": "courier", "text": "Carries your bag to the cauldron every 20 seconds."},
	{"id": "bright", "name": "Improved pixies", "price": 1100, "needs": ["pixies"], "icon": "bright", "text": "Pixies work twice as fast."},
	{"id": "swarm", "name": "Pixie swarm", "price": 1600, "needs": ["bright"], "icon": "swarm", "text": "Four more helpers, and they pick better targets."},
	{"id": "greater", "name": "Greater pixies", "price": 2000, "needs": ["swarm"], "icon": "greater", "text": "They hunt down the last patches and crevices."},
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
					row.icon = "gloves" if id == "hands" else id
				return row
	return {}

static func total_price() -> int:
	var sum := 0
	for c in 4:
		for row in list(c):
			sum += row.price
	return sum
