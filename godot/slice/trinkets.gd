extends RefCounted
## What Osric Pim left behind. He was the last one who tried to clean the giant,
## and everyone in town thinks he was trodden flat. One thing is wedged in a crevice
## of each part of each guardian. Each is about a third of a metre big.

const Kit := preload("res://slice/kit.gd")
const Craft := preload("res://slice/craft.gd")
const WOOD := Color("8a5a34")
const IRON := Color("5a5f66")
const BRASS := Color("d0a040")
const PAPER := Color("ecdfba")
const RED := Color("b23c34")
const BLUE := Color("4a6fa5")

## By guardian, in the order of its areas: shape, name, what is written on it.
const THINGS := {
	1: [
		["bucket", "A wooden bucket", "\"Property of Osric Pim, Cleaner of Giants. If found, please return it. If flattened, please don't.\""],
		["mop", "A very small mop", "\"Day 2. I have cleaned one fingernail. The mop was a mistake.\""],
		["cup", "A chipped teacup", "\"Day 5. Tea on his elbow. Lovely view. He twitched, and now I am wearing the tea.\""],
		["cheese", "A petrified cheese", "\"Day 9. Lost my lunch somewhere on the left arm. Will find it by the smell.\""],
		["boot", "One flat boot", "\"Day 12. He put his foot down. Luckily I had just taken my boot off. Unluckily, only the one.\""],
		["hat", "A squashed hat", "\"Day 13. They all think I was inside the hat. I have decided to let them.\""],
		["book", "Osric's notebook", "\"Day 20. Slept on his chest. It goes up and down like a boat. He isn't wicked, you know. He is only tired.\""],
		["letter", "A letter, never sent", "\"To whoever comes next: start with the hand, be gentle with the face. I have gone to see a mountain. O. P.\""],
		# and out in the valley, for whoever goes and looks
		["lantern", "A lantern, still warm", "\"Night 1. Slept behind a shop. The shopkeeper sings to his cat. He thinks nobody knows.\"", "I hear things at night, right behind this very shop."],
		["whistle", "A tin whistle", "\"Day 14. Played for the horses by the hay cart. One of them walked out.\"", "Try the hay, at the east end of the square. Somebody used to sit there and play. Badly."],
		["gnome", "A garden gnome", "\"Day 15. I did not take the gnome. The gnome came with me. He has a friend in every back garden.\"", "Look behind the houses on the north side of the street. Somebody is standing there who never moves."],
		["yoyo", "A yo-yo", "\"Day 16. Lost it between the houses. It went down and it never came back up.\"", "The children lost something behind the south row of houses. It rolled."],
		["umbrella", "A very brave umbrella", "\"Day 17. Stood at the end of the lane to say goodbye. Nobody came, but then nobody knew.\"", "Walk down the lane, past the last house, and look behind the tree."],
		["spyglass", "A brass spyglass", "\"Day 18. Watched my own funeral from the west wood. Lovely sandwiches. I nearly went down for one.\"", "Something winks in the west wood when the sun is low. Go straight out from his hip, and look behind the trees."],
		["bear", "A bear named Admiral", "\"Day 19. It is dark in the far wood, behind his feet. Admiral keeps watch. Admiral is not afraid.\"", "The far wood, away behind his feet. I would not go there alone. I would not go there at all."],
		["crown", "A paper crown", "\"Day 21. The mushrooms in the east wood have made me their king. It is mostly paperwork.\"", "They say the mushrooms in the east wood once had a king."],
	],
	2: [
		["flag", "A tattered little flag", "\"Claimed for Osric Pim! Day 1 of my quiet retirement on this nice, still hill.\""],
		["kettle", "A dented kettle", "\"Day 3. The hill moved.\""],
		["compass", "A dizzy compass", "\"Day 4. North keeps changing. It is not the compass. It is the hill.\""],
		["spoon", "A bent spoon", "\"Day 8. Tried to dig a cellar. The hill said 'ow'.\""],
		["egg", "A painted egg", "\"Day 30. The hen has settled in. I have named her Mayor.\""],
		["key", "The key to a front door", "\"Day 41. Built a hut on top. Woke up two valleys over. New hut every spring, then.\""],
		["medal", "A home-made medal", "\"To the next cleaner, from the last one. I watched you do the first fellow from up here. Beautiful work. Kettle's on. Osric\""],
	],
}

## Where each one is wedged: piece, point of it, and the side of the part it is on. The
## side that comes up last wherever he can be turned, so none is found at the very start.
const PLACES := {
	1: [["hand_r", 2906, 1], ["hand_l", 1736, 1], ["forearm_r", 1130, 1], ["forearm_l", 1814, 1], ["leg_r", 5028, 1], ["leg_l", 4316, 1], ["torso", 11910, 1], ["head", 14368, 0]],
	2: [["leg_fr", 1606, 1], ["leg_fl", 784, 1], ["leg_br", 684, 1], ["leg_bl", 334, 1], ["shell_f", 3866, 0], ["shell_b", 8394, 0], ["head", 2934, 1]],
}

## And those that lie about in the valley, after the ones on him: where, in the open air.
const VALLEY := {1: [Vector3(39.7, 0, -36.6), Vector3(69.3, 0, -97.7), Vector3(-26.7, 0, -128.5), Vector3(21.0, 0, -103.6), Vector3(25.8, 0, -167.4), Vector3(-125.8, 0, 42.7), Vector3(-72.6, 0, 182.9), Vector3(115.7, 0, 98.3)]}

## What the rest of it is made of, where the colour alone does not say.
const MADE_OF := {"mop": "cloth", "cup": "glaze", "boot": "leather", "hat": "cloth", "book": "leather", "flag": "cloth", "egg": "glaze", "medal": "cloth", "gnome": "glaze", "yoyo": "glaze", "umbrella": "cloth", "bear": "wool", "duck": "glaze", "spyglass": "glaze"}

static func build(shape: String) -> Node3D:
	var kit := Craft.new(shape.hash())
	kit.by_colour = {WOOD: "wood", IRON: "metal", BRASS: "metal", PAPER: "paper", Color("c9ccd2"): "metal", Color("b5743c"): "metal", Color("6e4322"): "metal", Color("ffe08a"): "glow", Color("ffb030"): "glow", Color("7a4028"): "leather"}
	kit.otherwise = MADE_OF.get(shape, "paint")
	match shape:
		"bucket":
			kit.turned([Vector2(0.0, 0.02), Vector2(0.10, 0.02), Vector2(0.10, 0.0), Vector2(0.15, 0.24), Vector2(0.135, 0.24), Vector2(0.095, 0.05), Vector2(0, 0.05)], 14, Transform3D(), WOOD)
			for y in [0.06, 0.19]:
				var r: float = 0.10 + y * 0.21
				kit.turned([Vector2(r, y - 0.015), Vector2(r + 0.012, y), Vector2(r, y + 0.015)], 14, Transform3D(), IRON)
			kit.tube([Vector3(-0.145, 0.22, 0), Vector3(-0.12, 0.33, 0), Vector3(0, 0.39, 0), Vector3(0.12, 0.33, 0), Vector3(0.145, 0.22, 0)], [0.009, 0.009, 0.012, 0.009, 0.009], 6, IRON)
		"mop":
			kit.beam(Vector3(0, 0.08, 0), Vector3(0, 0.46, 0), 0.026, WOOD)
			kit.ball(Vector3(0.045, 0.03, 0.045), Vector3(0, 0.10, 0), RED, 10)
			for n in 14:
				var a := n * TAU / 14.0
				var out := Vector3(cos(a), 0, sin(a))
				kit.tube([Vector3(0, 0.10, 0) + out * 0.02, out * 0.07 + Vector3(0, 0.06, 0), out * (0.09 + 0.02 * (n % 2))], [0.014, 0.015, 0.006], 5, kit.vary(PAPER))
		"cup":
			kit.turned([Vector2(0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.015), Vector2(0.12, 0.09), Vector2(0.135, 0.18), Vector2(0.125, 0.18), Vector2(0.105, 0.09), Vector2(0.05, 0.03), Vector2(0, 0.03)], 18, Transform3D(), Color("e9e4d6"))
			kit.turned([Vector2(0.129, 0.125), Vector2(0.137, 0.135), Vector2(0.133, 0.145)], 18, Transform3D(), BLUE)
			kit.tube([Vector3(0.12, 0.15, 0), Vector3(0.18, 0.15, 0), Vector3(0.195, 0.10, 0), Vector3(0.16, 0.06, 0), Vector3(0.105, 0.065, 0)], [0.012, 0.013, 0.013, 0.013, 0.012], 7, Color("e9e4d6"))
		"cheese":
			var a := Vector3(-0.17, 0, 0.10); var b := Vector3(-0.17, 0, -0.10); var c := Vector3(0.18, 0, 0)
			var up := Vector3(0, 0.15, 0)
			var gold := Color("e8b83c")
			kit.triangle(a + up, c + up, b + up, gold.lightened(0.15))
			kit.triangle(a, b, c, gold)
			kit.quad(a, c, c + up, a + up, gold)
			kit.quad(c, b, b + up, c + up, gold)
			kit.quad(b, a, a + up, b + up, Color("a8542e"))
			for p: Vector3 in [Vector3(-0.08, 0.05, 0.078), Vector3(0.02, 0.10, 0.048), Vector3(-0.12, 0.11, 0.09), Vector3(-0.06, 0.15, 0.0), Vector3(0.05, 0.15, 0.01), Vector3(0.08, 0.05, -0.03)]:
				kit.ball(Vector3(0.022, 0.003, 0.018) if p.y > 0.14 else Vector3(0.022, 0.022, 0.007), p, gold.darkened(0.42), 8)
			for n in 3:
				kit.ball(Vector3(0.03, 0.012, 0.03), Vector3(-0.12 + n * 0.05, 0.152, 0.03 - n * 0.02), Color("5f8a34"), 7)
		"boot":
			kit.ball(Vector3(0.085, 0.022, 0.20), Vector3(0, 0.03, 0.02), Color("6a4028"), 14)
			kit.ball(Vector3(0.095, 0.012, 0.215), Vector3(0, 0.010, 0.02), Color("2c211b"), 14)
			kit.ball(Vector3(0.075, 0.018, 0.10), Vector3(0.05, 0.045, -0.13), Color("7a4c30"), 12)
			for n in 4:
				kit.beam(Vector3(-0.03, 0.054, 0.08 - n * 0.035), Vector3(0.03, 0.054, 0.095 - n * 0.035), 0.008, PAPER)
		"hat":
			kit.turned([Vector2(0, 0.0), Vector2(0.20, 0.0), Vector2(0.21, 0.012), Vector2(0.12, 0.022), Vector2(0.125, 0.07), Vector2(0.10, 0.09), Vector2(0.03, 0.075), Vector2(0, 0.078)], 18, Kit.put(Vector3.ZERO, Vector3(0.08, 0, 0.10)), Color("5d7a4a"), Vector2(1.0, 0.86))
			kit.turned([Vector2(0.121, 0.022), Vector2(0.131, 0.032), Vector2(0.127, 0.045)], 18, Kit.put(Vector3.ZERO, Vector3(0.08, 0, 0.10)), RED, Vector2(1.0, 0.86))
			kit.leaf(Vector3(0.11, 0.04, 0.02), Vector3(0.3, 0.9, 0.0).normalized(), Vector3.RIGHT, 0.2, 0.03, PAPER)
		"book":
			kit.box(Vector3(0.24, 0.05, 0.32), Kit.put(Vector3(0.005, 0.035, 0)), PAPER, true)
			for y in [0.006, 0.064]:
				kit.box(Vector3(0.27, 0.012, 0.34), Kit.put(Vector3(0, y, 0)), Color("7a2f3a"), true)
			kit.box(Vector3(0.014, 0.07, 0.34), Kit.put(Vector3(-0.13, 0.035, 0)), Color("64242f"), true)
			kit.box(Vector3(0.13, 0.004, 0.10), Kit.put(Vector3(0.0, 0.072, -0.05)), BRASS, true)
			kit.beam(Vector3(0.05, 0.03, 0.16), Vector3(0.06, 0.012, 0.23), 0.014, RED)
		"letter":
			kit.box(Vector3(0.32, 0.012, 0.21), Kit.put(Vector3(0, 0.01, 0)), PAPER, true)
			for x in [-1.0, 1.0]:
				kit.beam(Vector3(x * 0.155, 0.018, -0.10), Vector3(0, 0.020, 0.015), 0.005, PAPER.darkened(0.3))
			kit.turned([Vector2(0.034, 0.014), Vector2(0.036, 0.024), Vector2(0.02, 0.028), Vector2(0, 0.026)], 11, Kit.put(Vector3(0, 0, 0.015)), RED, Vector2.ONE, 0.1)
		"flag":
			kit.beam(Vector3(-0.1, 0, 0), Vector3(-0.1, 0.44, 0), 0.02, WOOD)
			kit.ball(Vector3.ONE * 0.018, Vector3(-0.1, 0.45, 0), BRASS, 8)
			for n in 5:
				var x0 := -0.09 + n * 0.055
				var z0 := sin(n * 1.2) * 0.02
				var z1 := sin((n + 1) * 1.2) * 0.02
				var low := 0.27 + n * 0.012
				kit.quad(Vector3(x0, low, z0), Vector3(x0 + 0.055, low + 0.012, z1), Vector3(x0 + 0.055, 0.42 - n * 0.006, z1), Vector3(x0, 0.42 - n * 0.005, z0), RED if n % 2 == 0 else PAPER)
		"kettle":
			kit.turned([Vector2(0, 0), Vector2(0.11, 0.0), Vector2(0.14, 0.04), Vector2(0.135, 0.12), Vector2(0.08, 0.18), Vector2(0.05, 0.185), Vector2(0.045, 0.20), Vector2(0, 0.205)], 16, Transform3D(), Color("b5743c"))
			kit.ball(Vector3.ONE * 0.018, Vector3(0, 0.22, 0), WOOD, 8)
			kit.tube([Vector3(0.12, 0.07, 0), Vector3(0.18, 0.11, 0), Vector3(0.21, 0.18, 0)], [0.03, 0.02, 0.014], 8, Color("b5743c"))
			kit.tube([Vector3(-0.10, 0.15, 0), Vector3(-0.09, 0.27, 0), Vector3(0, 0.31, 0), Vector3(0.09, 0.27, 0), Vector3(0.10, 0.15, 0)], [0.009, 0.010, 0.014, 0.010, 0.009], 6, IRON)
			kit.ball(Vector3(0.03, 0.03, 0.012), Vector3(0.02, 0.08, 0.135), Color("6e4322"), 8)
		"compass":
			kit.turned([Vector2(0, 0), Vector2(0.14, 0.0), Vector2(0.155, 0.02), Vector2(0.155, 0.05), Vector2(0.135, 0.055), Vector2(0.13, 0.042), Vector2(0, 0.042)], 20, Transform3D(), BRASS)
			kit.turned([Vector2(0.128, 0.044), Vector2(0, 0.045)], 20, Transform3D(), PAPER)
			kit.triangle(Vector3(-0.02, 0.052, 0), Vector3(0.02, 0.052, 0), Vector3(0.03, 0.052, -0.11), RED)
			kit.triangle(Vector3(0.02, 0.052, 0), Vector3(-0.02, 0.052, 0), Vector3(-0.03, 0.052, 0.11), IRON)
			kit.ball(Vector3.ONE * 0.012, Vector3(0, 0.052, 0), BRASS, 8)
			kit.tube([Vector3(-0.03, 0.03, -0.16), Vector3(0, 0.03, -0.20), Vector3(0.03, 0.03, -0.16)], [0.008, 0.008, 0.008], 6, BRASS)
		"spoon":
			kit.tube([Vector3(-0.2, 0.02, 0), Vector3(-0.05, 0.02, 0), Vector3(0.02, 0.09, 0), Vector3(0.07, 0.10, 0)], [0.014, 0.009, 0.009, 0.012], 7, Color("c9ccd2"))
			kit.ball(Vector3(0.075, 0.018, 0.048), Vector3(0.14, 0.09, 0), Color("c9ccd2"), 12)
		"egg":
			kit.turned([Vector2(0, 0.0), Vector2(0.06, 0.012), Vector2(0.10, 0.06), Vector2(0.11, 0.11), Vector2(0.095, 0.17), Vector2(0.055, 0.225), Vector2(0, 0.245)], 18, Transform3D(), Color("f0dfc0"))
			for y in [[0.075, 0.105, RED], [0.125, 0.1115, BLUE], [0.175, 0.0945, Color("d8a030")]]:
				for n in 10:
					var a: float = n * TAU / 10.0 + y[0] * 9.0
					kit.ball(Vector3.ONE * 0.012, Vector3(cos(a) * y[1], y[0], sin(a) * y[1]) * Vector3(0.95, 1, 0.95), y[2], 7)
		"key":
			kit.beam(Vector3(-0.05, 0.02, 0), Vector3(0.2, 0.02, 0), 0.024, BRASS)
			for x in [0.13, 0.18]:
				kit.box(Vector3(0.022, 0.016, 0.07), Kit.put(Vector3(x, 0.02, 0.04)), BRASS, true)
			var ring: Array = []
			for n in 13:
				ring.append(Vector3(-0.12 + cos(n * TAU / 12.0) * 0.07, 0.02, sin(n * TAU / 12.0) * 0.07))
			kit.tube(ring, ring.map(func(_p): return 0.014), 7, BRASS)
		"medal":
			for x in [-1.0, 1.0]:
				kit.quad(Vector3(x * 0.02 - 0.035, 0.16, 0), Vector3(x * 0.02 + 0.035, 0.16, 0), Vector3(x * 0.08 + 0.035, 0.40, 0), Vector3(x * 0.08 - 0.035, 0.40, 0), BLUE if x < 0 else RED)
			kit.turned([Vector2(0, -0.012), Vector2(0.095, -0.012), Vector2(0.105, 0.0), Vector2(0.095, 0.012), Vector2(0, 0.012)], 18, Kit.put(Vector3(0, 0.10, 0), Vector3(PI * 0.5, 0, 0)), BRASS)
			for n in 5:
				var a := n * TAU / 5.0 + PI * 0.5
				kit.triangle(Vector3(cos(a) * 0.075, 0.10 + sin(a) * 0.075, 0.016), Vector3(cos(a + 2.2) * 0.03, 0.10 + sin(a + 2.2) * 0.03, 0.016), Vector3(cos(a - 2.2) * 0.03, 0.10 + sin(a - 2.2) * 0.03, 0.016), Color("fff0b0"))
		"lantern":
			kit.turned([Vector2(0, 0), Vector2(0.10, 0.0), Vector2(0.11, 0.02), Vector2(0.10, 0.05), Vector2(0, 0.05)], 14, Transform3D(), IRON)
			kit.turned([Vector2(0.07, 0.05), Vector2(0.085, 0.13), Vector2(0.065, 0.21)], 14, Transform3D(), Color("ffe08a"))
			kit.ball(Vector3(0.03, 0.06, 0.03), Vector3(0, 0.12, 0), Color("ffb030"), 10)
			for n in 4:
				var a := n * TAU / 4.0 + 0.4
				kit.beam(Vector3(cos(a) * 0.095, 0.04, sin(a) * 0.095), Vector3(cos(a) * 0.075, 0.22, sin(a) * 0.075), 0.012, IRON)
			kit.turned([Vector2(0.105, 0.21), Vector2(0.09, 0.235), Vector2(0.03, 0.28), Vector2(0.03, 0.30), Vector2(0, 0.305)], 14, Transform3D(), IRON)
			kit.tube([Vector3(-0.09, 0.22, 0), Vector3(-0.10, 0.32, 0), Vector3(0, 0.40, 0), Vector3(0.10, 0.32, 0), Vector3(0.09, 0.22, 0)], [0.008, 0.008, 0.012, 0.008, 0.008], 6, BRASS)
		"whistle":
			kit.tube([Vector3(-0.2, 0.03, 0), Vector3(-0.1, 0.03, 0), Vector3(0.2, 0.03, 0)], [0.022, 0.026, 0.021], 12, Color("c9ccd2"))
			kit.tube([Vector3(-0.205, 0.03, 0), Vector3(-0.13, 0.03, 0)], [0.018, 0.031], 12, RED)
			for n in 6:
				kit.ball(Vector3(0.009, 0.004, 0.009), Vector3(-0.05 + n * 0.04, 0.0535, 0), Color("2a2420"), 8)
			kit.box(Vector3(0.022, 0.006, 0.02), Kit.put(Vector3(-0.105, 0.056, 0)), Color("2a2420"), true)
			kit.tube([Vector3(0.18, 0.03, 0.02), Vector3(0.22, 0.02, 0.06), Vector3(0.18, 0.01, 0.10)], [0.005, 0.005, 0.005], 5, BLUE)
		"gnome":
			kit.turned([Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.10, 0.03), Vector2(0.075, 0.16), Vector2(0, 0.18)], 14, Transform3D(), BLUE)
			kit.turned([Vector2(0.099, 0.055), Vector2(0.106, 0.065), Vector2(0.097, 0.08)], 14, Transform3D(), Color("5a3a24"))
			kit.box(Vector3(0.035, 0.03, 0.012), Kit.put(Vector3(0, 0.067, 0.102)), BRASS, true)
			for x in [-1.0, 1.0]:
				kit.ball(Vector3(0.04, 0.025, 0.06), Vector3(x * 0.045, 0.018, 0.075), Color("4a3020"), 10)
				kit.tube([Vector3(x * 0.075, 0.15, 0), Vector3(x * 0.12, 0.11, 0.03), Vector3(x * 0.07, 0.095, 0.085)], [0.028, 0.028, 0.024], 8, BLUE)
				kit.ball(Vector3.ONE * 0.024, Vector3(x * 0.055, 0.095, 0.095), Color("e8b48c"), 9)
				kit.ball(Vector3.ONE * 0.010, Vector3(x * 0.027, 0.225, 0.066), Color("1b1512"), 8)
			kit.ball(Vector3(0.072, 0.07, 0.07), Vector3(0, 0.21, 0), Color("e8b48c"), 14)
			kit.ball(Vector3(0.022, 0.020, 0.024), Vector3(0, 0.205, 0.075), Color("e0906a"), 9)
			kit.ball(Vector3(0.065, 0.075, 0.04), Vector3(0, 0.155, 0.055), Color("f4efe2"), 12)
			kit.turned([Vector2(0.082, 0.24), Vector2(0.084, 0.255), Vector2(0.05, 0.34), Vector2(0.018, 0.43), Vector2(0, 0.45)], 14, Transform3D(), RED)
		"yoyo":
			for z in [-1.0, 1.0]:
				kit.turned([Vector2(0, 0.0), Vector2(0.04, 0.0), Vector2(0.115, 0.02), Vector2(0.12, 0.035), Vector2(0.10, 0.05), Vector2(0, 0.055)], 20, Kit.put(Vector3(0, 0.12, z * 0.008), Vector3(z * PI * 0.5, 0, 0)), RED)
				kit.turned([Vector2(0.05, 0.053), Vector2(0.045, 0.06), Vector2(0, 0.06)], 16, Kit.put(Vector3(0, 0.12, z * 0.008), Vector3(z * PI * 0.5, 0, 0)), Color("ffd23c"))
			kit.tube([Vector3(0.02, 0.23, 0), Vector3(0.05, 0.32, 0.02), Vector3(0.02, 0.40, 0), Vector3(0.05, 0.43, 0), Vector3(0.07, 0.40, 0), Vector3(0.03, 0.39, 0)], [0.006, 0.006, 0.006, 0.006, 0.006, 0.006], 5, PAPER)
		"umbrella":
			kit.beam(Vector3(0, 0.06, 0), Vector3(0, 0.44, 0), 0.014, WOOD)
			kit.tube([Vector3(0, 0.08, 0), Vector3(0, 0.03, 0), Vector3(0.03, 0.0, 0), Vector3(0.06, 0.03, 0)], [0.012, 0.013, 0.013, 0.011], 7, WOOD)
			for n in 8:
				var a := n * TAU / 8.0
				var b := (n + 1) * TAU / 8.0
				var p := Vector3(cos(a) * 0.21, 0.27, sin(a) * 0.21)
				var q := Vector3(cos(b) * 0.21, 0.27, sin(b) * 0.21)
				var r := Vector3(cos(a) * 0.12, 0.38, sin(a) * 0.12)
				var s := Vector3(cos(b) * 0.12, 0.38, sin(b) * 0.12)
				var top := Vector3(0, 0.425, 0)
				var tint: Color = Color("e8743c") if n % 2 == 0 else Color("f4dca0")
				kit.quad(p, q, s, r, tint)
				kit.quad(q, p, r, s, tint.darkened(0.25))
				kit.triangle(r, s, top, tint)
				kit.triangle(s, r, top, tint.darkened(0.25))
				kit.ball(Vector3.ONE * 0.008, p, BRASS, 6)
			kit.box(Vector3(0.05, 0.05, 0.006), Kit.put(Vector3(0.13, 0.355, 0.09), Vector3(-0.6, 0.95, 0.2)), BLUE, true)
		"spyglass":
			for part in [[Vector3(-0.2, 0.05, 0), Vector3(-0.04, 0.05, 0), 0.034, BRASS], [Vector3(-0.05, 0.05, 0), Vector3(0.09, 0.05, 0), 0.042, Color("7a4028")], [Vector3(0.08, 0.05, 0), Vector3(0.21, 0.05, 0), 0.051, BRASS]]:
				kit.tube([part[0], part[1]], [part[2], part[2]], 14, part[3])
				for end in 2:
					var at: Vector3 = part[end]
					kit.tube([at - Vector3(0.008, 0, 0), at + Vector3(0.008, 0, 0)], [part[2] + 0.006, part[2] + 0.006], 14, BRASS.lightened(0.15))
			kit.ball(Vector3(0.008, 0.046, 0.046), Vector3(0.216, 0.05, 0), Color("bfe6ff"), 14)
			kit.ball(Vector3(0.008, 0.028, 0.028), Vector3(-0.206, 0.05, 0), Color("2a3038"), 12)
		"bear":
			var fur := Color("a8713e")
			kit.ball(Vector3(0.10, 0.11, 0.085), Vector3(0, 0.12, 0), fur, 16)
			kit.ball(Vector3(0.062, 0.075, 0.03), Vector3(0, 0.12, 0.066), fur.lightened(0.25), 12)
			kit.ball(Vector3(0.088, 0.082, 0.08), Vector3(0, 0.28, 0), fur, 16)
			kit.ball(Vector3(0.042, 0.034, 0.035), Vector3(0, 0.262, 0.072), fur.lightened(0.3), 12)
			kit.ball(Vector3(0.015, 0.011, 0.010), Vector3(0, 0.277, 0.105), Color("1b1512"), 9)
			for x in [-1.0, 1.0]:
				kit.ball(Vector3(0.032, 0.032, 0.018), Vector3(x * 0.065, 0.35, 0), fur, 10)
				kit.ball(Vector3(0.018, 0.018, 0.010), Vector3(x * 0.065, 0.35, 0.014), fur.lightened(0.3), 9)
				kit.ball(Vector3(0.035, 0.07, 0.035), Vector3(x * 0.115, 0.15, 0.03), fur, 11)
				kit.ball(Vector3(0.042, 0.042, 0.075), Vector3(x * 0.075, 0.042, 0.075), fur, 11)
				kit.ball(Vector3(0.026, 0.028, 0.006), Vector3(x * 0.075, 0.042, 0.148), fur.lightened(0.3), 9)
			kit.ball(Vector3.ONE * 0.012, Vector3(-0.032, 0.30, 0.073), Color("1b1512"), 9)
			kit.box(Vector3(0.05, 0.036, 0.006), Kit.put(Vector3(0.034, 0.302, 0.077), Vector3(0, 0.2, 0.1)), Color("2a2420"), true)
			kit.beam(Vector3(0.05, 0.318, 0.074), Vector3(-0.06, 0.355, 0.045), 0.006, Color("2a2420"))
			kit.turned([Vector2(0.066, 0.36), Vector2(0.075, 0.365), Vector2(0.05, 0.40), Vector2(0, 0.415)], 14, Transform3D(), BLUE, Vector2(1.15, 0.7))
			kit.ball(Vector3(0.014, 0.014, 0.005), Vector3(0, 0.385, 0.052), BRASS, 8)
		"crown":
			for n in 9:
				var a := n * TAU / 9.0
				var b := (n + 1) * TAU / 9.0
				var p := Vector3(cos(a), 0, sin(a))
				var q := Vector3(cos(b), 0, sin(b))
				var m := (p + q).normalized()
				var gold := Color("f6cf4a") if n % 2 == 0 else Color("f0c238")
				for flip in 2:
					var r := 0.155 - flip * 0.004
					var u := p if flip == 0 else q
					var v := q if flip == 0 else p
					var c := gold.darkened(0.25 * flip)
					kit.quad(v * r, u * r, u * (r + 0.01) + Vector3(0, 0.12, 0), v * (r + 0.01) + Vector3(0, 0.12, 0), c)
					kit.triangle(v * (r + 0.01) + Vector3(0, 0.12, 0), u * (r + 0.01) + Vector3(0, 0.12, 0), m * (r + 0.02) + Vector3(0, 0.23, 0), c)
				kit.ball(Vector3.ONE * 0.016, m * 0.176 + Vector3(0, 0.232, 0), [RED, BLUE, Color("5f8a34")][n % 3], 8)
				kit.ball(Vector3.ONE * 0.014, m * 0.158 + Vector3(0, 0.06, 0), [Color("5f8a34"), RED, BLUE][n % 3], 8)
		"duck":
			var yellow := Color("ffd23c")
			kit.ball(Vector3(0.13, 0.095, 0.17), Vector3(0, 0.07, 0), yellow, 16)
			kit.ball(Vector3(0.085, 0.085, 0.085), Vector3(0, 0.22, 0.10), yellow, 14)
			kit.ball(Vector3(0.045, 0.016, 0.05), Vector3(0, 0.205, 0.19), Color("f07a22"), 10)
			kit.ball(Vector3(0.05, 0.05, 0.06), Vector3(0, 0.14, -0.15), yellow, 10)
			for x in [-1.0, 1.0]:
				kit.ball(Vector3(0.03, 0.055, 0.09), Vector3(x * 0.12, 0.09, -0.02), yellow.darkened(0.1), 10)
				kit.ball(Vector3.ONE * 0.014, Vector3(x * 0.042, 0.245, 0.167), Color("15100e"), 8)
	return kit.node()
