extends RefCounted
## Every purchase in the game, in four tracks, and the runes for your tools. One row per
## upgrade. Within a track the order is the order on screen; `needs` lists what must be
## owned first, `opens` how many whole parts of the guardian must be clean first.

const CATEGORIES := ["Items", "Abilities", "Bags", "Pixies", "Runes"]

## The tool ladder. kind decides how it cleans (see cleaning.gd).
const EQUIPMENT := [
	{"id": "hands", "area": 0.61, "name": "Bare hands", "price": 0, "kind": "grab", "radius": 0.7, "reach": 4.5, "cooldown": 0.34, "text": "Pick one patch at a time."},
	{"id": "gloves", "area": 1.0, "name": "Gardening gloves", "price": 230, "kind": "grab", "radius": 1.15, "reach": 4.5, "cooldown": 0.36, "text": "Bigger handfuls with every grab."},
	{"id": "scraper", "area": 2.3, "name": "Hand scraper", "price": 450, "kind": "scraper", "width": 1.1, "length": 4.0, "reach": 5.0, "cooldown": 0.55, "text": "Peels a whole strip at a stroke, and tears up roots and crust."},
	{"id": "wide_scraper", "area": 3.83, "opens": 1, "name": "Wide scraper", "price": 610, "kind": "scraper", "width": 2.8, "length": 4.8, "reach": 5.5, "cooldown": 0.65, "text": "Lifts broad sheets of moss."},
	{"id": "brush", "area": 1.25, "opens": 1, "name": "Stone brush", "price": 810, "kind": "brush", "radius": 1.2, "reach": 4.8, "cooldown": 0.09, "text": "Hold and scrub, close up."},
	{"id": "rotary", "area": 1.57, "opens": 2, "name": "Rotary brush", "price": 1050, "kind": "rotary", "radius": 1.6, "reach": 4.9, "cooldown": 0.08, "text": "A spinning head sweeps in circles."},
	{"id": "rotary2", "area": 1.94, "opens": 2, "name": "Enchanted rotary brush", "price": 1050, "kind": "rotary", "radius": 2.1, "reach": 5.0, "cooldown": 0.07, "text": "Crystal powered, much wider."},
	{"id": "vacuum", "area": 4.2, "opens": 3, "name": "Moss vacuum", "price": 1800, "kind": "vacuum", "angle": 14.0, "radius": 2.8, "reach": 14.0, "cooldown": 0.1, "model": "cyclone", "text": "Sucks moss off in a cone."},
	{"id": "cyclone", "area": 5.25, "opens": 4, "name": "Cyclone vacuum", "price": 4300, "kind": "vacuum", "angle": 18.0, "radius": 3.7, "reach": 19.0, "cooldown": 0.09, "model": "vacuum", "text": "Crystal powered: stronger suction, longer reach."},
	{"id": "sprayer", "area": 6.45, "opens": 5, "name": "Pressure sprayer", "price": 6200, "kind": "sprayer", "radius": 4.2, "reach": 38.0, "cooldown": 0.08, "text": "A tight jet of water, from far and high."},
	{"id": "sprayer2", "area": 7.8, "opens": 6, "name": "Enchanted pressure sprayer", "price": 6950, "kind": "sprayer", "radius": 5.2, "reach": 46.0, "cooldown": 0.07, "text": "The same pressure in a wide, flat fan."},
	{"id": "wind_staff", "area": 170.0, "opens": 6, "name": "Wind staff", "price": 8450, "kind": "staff", "radius": 4.5, "reach": 36.0, "cooldown": 1.1, "text": "A gust tears moss away ahead of you."},
	{"id": "ancient_staff", "area": 218.0, "opens": 7, "name": "Ancient cleansing staff", "price": 18000, "kind": "staff", "radius": 7.5, "reach": 56.0, "cooldown": 1.0, "text": "The old magic. Clears hillsides."},
	{"id": "runed_scraper", "area": 246.0, "opens": 1, "name": "Runed stone scraper", "price": 2700, "kind": "scraper", "width": 4.5, "length": 7.0, "reach": 8.0, "cooldown": 0.8, "land": 2, "text": "Mountain work: lifts a doorway of moss at a stroke."},
	{"id": "sun_staff", "area": 433.0, "opens": 3, "name": "Sun staff", "price": 2700, "kind": "staff", "radius": 8.5, "reach": 60.0, "cooldown": 1.0, "model": "ancient_staff", "tint": "ffd24a", "land": 2, "text": "Noon in your hands. Even the deep curse shrinks from it."},
	{"id": "star_sprayer", "area": 43.0, "opens": 5, "name": "Star sprayer", "price": 21000, "kind": "sprayer", "radius": 6.0, "reach": 60.0, "cooldown": 0.07, "model": "sprayer2", "tint": "e8b8ff", "land": 2, "text": "Hoses him down with starlight."},
]

const ABILITIES := [
	{"id": "sprint", "name": "Sprint Potion", "price": 70, "needs": [], "icon": "potion_sprint", "text": "Hold {Shift} to run."},
	{"id": "quick1", "name": "Quick Hands Potion", "price": 40, "needs": [], "icon": "potion_quick1", "text": "Hold to keep working. Hands and scrapers go 40% faster."},
	{"id": "boots", "name": "Light Feet Potion", "price": 330, "needs": [], "icon": "potion_boots", "text": "Walk 30% faster."},
	{"id": "climb1", "name": "Sticky Boots", "price": 180, "needs": [], "icon": "sticky1", "text": "Walk into his stone and you stick to it, hands free to clean."},
	{"id": "quick2", "name": "Quick Hands Potion II", "price": 1200, "needs": ["quick1"], "icon": "potion_quick2", "text": "Hands and scrapers are faster still."},
	{"id": "sprint2", "name": "Sprint Potion II", "price": 990, "needs": ["sprint"], "icon": "potion_sprint2", "text": "Run much faster."},
	{"id": "climb2", "name": "Sticky Boots II", "price": 740, "needs": ["climb1"], "icon": "sticky2", "text": "Fresh slime: climb 50% faster."},
	{"id": "legs", "name": "High Jump Potion", "price": 740, "needs": ["boots"], "icon": "potion_legs", "text": "Jump much higher."},
	{"id": "climb3", "name": "Sticky Boots III", "price": 1200, "needs": ["climb2"], "icon": "sticky3", "text": "The stickiest there is: climb faster again."},
	{"id": "dexterity", "opens": 3, "name": "Nimble Fingers Potion", "price": 1500, "needs": ["quick2"], "icon": "potion_dexterity", "text": "Every tool works 30% faster."},
	{"id": "spider", "name": "Spider Laces", "price": 3750, "needs": ["climb2"], "icon": "sticky4", "text": "Your boots hold on anywhere, even hanging straight down."},
	{"id": "grapple", "group": 0, "name": "Grappling Hook", "price": 3050, "needs": ["climb1"], "icon": "grapple", "text": "{Q} throws it where you aim and hauls you there. Hold {Q} to keep it whirling."},
	{"id": "cloak", "opens": 4, "name": "Gliding Potion", "price": 4750, "needs": ["grapple"], "icon": "potion_cloak", "text": "Hold {Space} while falling to glide."},
	{"id": "wind_boots", "opens": 5, "name": "Wind Runner Potion", "price": 6150, "needs": ["cloak", "sprint2", "legs"], "icon": "potion_wind_boots", "text": "Run and leap like the wind."},
	{"id": "levitation", "opens": 6, "name": "Floating Potion", "price": 8550, "needs": ["wind_boots"], "icon": "potion_levitation", "text": "Hold {Space} in the air to rise, for a few seconds."},
	{"id": "flow1", "name": "Rhythm Potion", "price": 390, "needs": ["quick1"], "icon": "potion_flow1", "text": "Work without a pause and you speed up: now by up to 40%."},
	{"id": "burst1", "name": "Thunderclap Potion", "price": 1000, "needs": [], "icon": "potion_burst1", "text": "Every 9 seconds of work ends in a clap that clears all around."},
	{"id": "clover1", "name": "Clover Potion", "price": 680, "needs": [], "icon": "potion_clover1", "text": "Golden moss and other surprises come far more often."},
	{"id": "rain", "opens": 2, "name": "Rain Potion", "price": 950, "needs": [], "icon": "potion_rain", "text": "Press {F} to make it rain: 40 seconds of soft moss, every tool bites twice as hard. The bottle fills up again in 4 minutes."},
	{"id": "flow2", "opens": 2, "name": "Rhythm Potion II", "price": 1050, "needs": ["flow1"], "icon": "potion_flow2", "text": "Unbroken work speeds you up by as much as 60%."},
	{"id": "burst2", "opens": 2, "name": "Thunderclap Potion II", "price": 1500, "needs": ["burst1"], "icon": "potion_burst2", "text": "The clap comes every 7 seconds, and reaches wider."},
	{"id": "stone_grip", "name": "Lizard Soles", "price": 2800, "needs": ["climb3"], "icon": "sticky5", "land": 2, "text": "Climb like a lizard."},
	{"id": "keen_eye", "name": "Keen Eye Potion", "price": 2450, "needs": [], "icon": "potion_keen_eye", "land": 2, "text": "Press {H} and buried signs light up too."},
	{"id": "stride", "name": "Long Stride Potion", "price": 5300, "needs": ["wind_boots"], "icon": "potion_stride", "land": 2, "text": "Walk and run 20% faster."},
	{"id": "deep_hands", "name": "Strong Arms Potion", "price": 5300, "needs": ["dexterity"], "icon": "potion_deep_hands", "land": 2, "text": "Every tool bites 15% harder."},
	{"id": "charm1", "opens": 1, "name": "Root Potion", "price": 2700, "needs": [], "icon": "potion_charm1", "land": 2, "text": "Brewed under the hill: every tool bites 8% harder."},
	{"id": "charm2", "opens": 3, "name": "Stone Potion", "price": 5300, "needs": ["charm1"], "icon": "potion_charm2", "land": 2, "text": "Another 8% bite."},
	{"id": "charm3", "opens": 4, "name": "Mountain Potion", "price": 7900, "needs": ["charm2"], "icon": "potion_charm3", "land": 2, "text": "8% more again."},
	{"id": "burst3", "name": "Thunderclap Potion III", "price": 5300, "needs": ["burst2"], "icon": "potion_burst3", "land": 2, "text": "Every 5 seconds, and wider again."},
	{"id": "flow3", "name": "Rhythm Potion III", "price": 3050, "needs": ["flow2"], "icon": "potion_flow3", "land": 2, "text": "Unbroken work speeds you up by as much as 80%."},
	{"id": "clover2", "name": "Four-leaf Potion", "price": 5300, "needs": ["clover1"], "icon": "potion_clover2", "land": 2, "text": "Luck follows you about: surprises come more often again."},
	{"id": "dexterity2", "opens": 2, "name": "Nimble Fingers Potion II", "price": 3500, "needs": ["dexterity"], "icon": "potion_dexterity2", "land": 2, "text": "Every tool works 15% faster again."},
	{"id": "deep_hands2", "opens": 6, "name": "Strong Arms Potion II", "price": 12000, "needs": ["deep_hands"], "icon": "potion_deep_hands2", "land": 2, "text": "Another 15% bite."},
	{"id": "charm4", "opens": 4, "name": "Moon Potion", "price": 11250, "needs": ["charm3"], "icon": "potion_charm4", "land": 2, "text": "Another 10% bite, brewed by moonlight."},
	{"id": "charm5", "opens": 6, "name": "Star Potion", "price": 13000, "needs": ["charm4"], "icon": "potion_charm5", "land": 2, "text": "The last bottle under the hill: 12% more bite."},
	{"id": "burst4", "opens": 4, "name": "Thunderclap Potion IV", "price": 10500, "needs": ["burst3"], "icon": "potion_burst4", "land": 2, "text": "Every 3.5 seconds. Mind your ears."},
]

const COLLECTION := [
	{"id": "pouch", "name": "Starting pouch", "price": 0, "needs": [], "icon": "pouch", "capacity": 50, "text": "Carries 50 moss."},
	{"id": "cloth_bag", "name": "Cloth bag", "price": 100, "needs": ["pouch"], "icon": "cloth_bag", "capacity": 200, "text": "Carries 200 moss."},
	{"id": "backpack", "name": "Leather backpack", "price": 750, "needs": ["cloth_bag"], "icon": "backpack", "capacity": 500, "text": "Carries 500 moss."},
	{"id": "backpack2", "name": "Reinforced backpack", "price": 750, "needs": ["backpack"], "icon": "backpack2", "capacity": 1200, "text": "Carries 1,200 moss."},
	{"id": "backpack3", "name": "Enchanted backpack", "price": 1200, "needs": ["backpack2"], "icon": "backpack3", "capacity": 2500, "text": "Carries 2,500 moss."},
	{"id": "bottomless", "opens": 4, "name": "Bottomless sack", "price": 4200, "needs": ["backpack3"], "icon": "bottomless", "capacity": 6000, "text": "Carries 6,000 moss."},
	{"id": "compression", "opens": 5, "name": "Magical compression", "price": 6450, "needs": ["bottomless"], "icon": "compression", "capacity": 15000, "text": "Carries 15,000 moss."},
	{"id": "portable", "name": "Portable cauldron", "price": 850, "needs": ["backpack2"], "icon": "portable", "text": "Press {C} to turn your bag into magic anywhere."},
	{"id": "connection", "opens": 6, "name": "Magical connection", "price": 8300, "needs": ["portable"], "icon": "connection", "text": "Moss becomes magic the moment you collect it."},
	{"id": "spice1", "name": "Cauldron spice", "price": 740, "needs": [], "icon": "spice1", "text": "A pinch in every pot: 10% more magic from all moss."},
	{"id": "spice2", "opens": 3, "name": "Cauldron spice II", "price": 1450, "needs": ["spice1"], "icon": "spice2", "text": "Another 10% magic from all moss."},
	{"id": "spice3", "name": "Cauldron spice III", "price": 2400, "needs": ["spice2"], "icon": "spice3", "land": 2, "text": "Mountain pepper: another 10% magic."},
	{"id": "spice4", "name": "Cauldron spice IV", "price": 5300, "needs": ["spice3"], "icon": "spice4", "land": 2, "text": "Another 10% magic. It glows a little."},
	{"id": "spice5", "opens": 4, "name": "Cauldron spice V", "price": 9600, "needs": ["spice4"], "icon": "spice5", "land": 2, "text": "The last pinch: another 10% magic."},
]

const COMPANIONS := [
	{"id": "pixie1", "name": "First pixie", "price": 670, "needs": [], "icon": "pixie", "text": "A tireless helper: scrubs a patch clean, then finds the next."},
	{"id": "mitts1", "name": "Pixie mittens", "price": 670, "needs": ["pixie1"], "icon": "mitts1", "text": "Every pixie lifts 40% more moss at a time."},
	{"id": "wings1", "name": "Quick wings", "price": 670, "needs": ["pixie1"], "icon": "wings1", "text": "Every pixie works 30% faster and flies faster."},
	{"id": "pixies", "name": "Pixie companions", "price": 740, "needs": ["pixie1"], "icon": "pixies", "text": "Two more helpers: three in all."},
	{"id": "mitts2", "name": "Pixie mittens II", "price": 920, "needs": ["mitts1"], "icon": "mitts2", "text": "Another 30% in every armful."},
	{"id": "bright", "name": "Quick wings II", "price": 1200, "needs": ["wings1"], "icon": "wings2", "text": "Another 30% faster, on the wing and at work."},
	{"id": "courier", "opens": 4, "name": "Pixie courier", "price": 3750, "needs": ["pixie1"], "icon": "courier", "text": "Carries your bag to the cauldron every 20 seconds."},
	{"id": "swarm", "opens": 4, "name": "Pixie swarm", "price": 4900, "needs": ["pixies"], "icon": "swarm", "text": "Four more helpers: seven in all."},
	{"id": "mitts3", "opens": 5, "name": "Pixie mittens III", "price": 6600, "needs": ["mitts2"], "icon": "mitts3", "text": "Another 25% in every armful."},
	{"id": "greater", "opens": 6, "name": "Greater pixies", "price": 8400, "needs": ["swarm"], "icon": "greater", "text": "They range far and hunt down the last patches and crevices."},
	{"id": "elders", "opens": 3, "name": "Elder pixies", "price": 2050, "needs": ["greater"], "icon": "greater", "land": 2, "text": "Old pixies from the mountain: your swarm works twice as hard."},
	{"id": "mitts4", "name": "Pixie mittens IV", "price": 2800, "needs": ["mitts3"], "icon": "mitts4", "land": 2, "text": "Another 25% in every armful."},
	{"id": "wings3", "name": "Quick wings III", "price": 2650, "needs": ["bright"], "icon": "wings3", "land": 2, "text": "Another 30% faster."},
	{"id": "swarm2", "opens": 3, "name": "Pixie cloud", "price": 8450, "needs": ["swarm"], "icon": "swarm", "land": 2, "text": "Three more helpers: ten in all."},
	{"id": "mitts5", "opens": 5, "name": "Pixie mittens V", "price": 21000, "needs": ["mitts4"], "icon": "mitts5", "land": 2, "text": "The biggest mittens there are: another 25%."},
]

## Three runes for every tool, carved in one after the other: two of power and one of
## mastery. What each costs, tool by tool.
const RUNES := {
	"hands": [60, 120, 200], "gloves": [80, 140, 240], "scraper": [120, 200, 320], "wide_scraper": [150, 210, 300], "brush": [200, 280, 400],
	"rotary": [260, 370, 530], "rotary2": [260, 370, 530], "vacuum": [450, 630, 900], "cyclone": [1050, 1500, 2150], "sprayer": [1550, 2150, 3100],
	"sprayer2": [1750, 2450, 3500], "wind_staff": [2100, 2950, 4250], "ancient_staff": [4500, 6300, 9000],
	"runed_scraper": [680, 950, 1350], "sun_staff": [570, 800, 1150], "star_sprayer": [5250, 7350, 10500],
}
const POWER := 1.12                # what each rune of power adds to every use
const MASTERY := {
	"grab": "Every fifth grab tears out a handful twice as big.", "scraper": "The strip goes on peeling past the end of your stroke.",
	"brush": "It leaves a foam that goes on cleaning by itself.", "rotary": "It leaves a foam that goes on cleaning by itself.",
	"vacuum": "Keep it running and it builds up to one enormous gulp.", "sprayer": "Moss it has soaked slides off by itself a moment later.",
	"staff": "The spell leaps on to a second patch.",
}

static var _runes: Array = []

static func runes() -> Array:
	if _runes.is_empty():
		for tool_: Dictionary in EQUIPMENT:
			var before: String = tool_.id
			for n in 3:
				var id := "%s_%d" % [tool_.id, n + 1]
				var row := {"id": id, "name": "%s: %s" % [tool_.name, ["Power", "Power II", "Mastery"][n]], "price": RUNES[tool_.id][n], "needs": [before], "tool": tool_.id, "level": n + 1,
					"opens": tool_.get("opens", 0), "land": tool_.get("land", 1), "icon": tool_.get("model", tool_.id),
					"text": MASTERY[tool_.kind] if n == 2 else "A rune carved in: it lifts %d%% more with every use." % roundi((POWER - 1.0) * 100.0)}
				if n > 0:
					row.sides = 2 * int(row.opens) + 1      # and one side more than the tool itself
				_runes.append(row)
				before = id
	return _runes

static func list(category: int) -> Array:
	return [EQUIPMENT, ABILITIES, COLLECTION, COMPANIONS, runes()][category]

## What stands under one heading in the shop. The hook is a thing you hold, so it
## hangs with the tools.
static func goods(group: int) -> Array:
	var out: Array = []
	for c in CATEGORIES.size():
		for row in list(c):
			if row.get("group", c) == group:
				out.append(row)
	return out

static func group_of(id: String) -> int:
	var up := find(id)
	return up.get("group", up.category)

static var _found := {}          # looked up many times a second: worked out once

static func find(id: String) -> Dictionary:
	if not _found.has(id):
		_found[id] = _find(id)
		_found[id].make_read_only()
	return _found[id]

static func _find(id: String) -> Dictionary:
	for c in CATEGORIES.size():
		var rows := list(c)
		for i in rows.size():
			if rows[i].id == id:
				var row: Dictionary = rows[i].duplicate()
				row.category = c
				row.index = i
				# equipment is one ladder: each step needs the one before
				if c == 0:
					row.needs = [] if i == 0 else [rows[i - 1].id]
					row.icon = row.get("model", id)
				return row
	return {}

## What everything sold up to that guardian costs, without the runes: nobody carves them all.
static func total_price(land := 1) -> int:
	var sum := 0
	for c in 4:
		for row in list(c):
			if row.get("land", 1) <= land:
				sum += row.price
	return sum
