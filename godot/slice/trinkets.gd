extends RefCounted
## What Osric Pim left behind. He was the last one who tried to clean the giant,
## and everyone in town thinks he was trodden flat. One thing is wedged in a crevice
## of each part of each guardian. Each is about a third of a metre big.

const Kit := preload("res://slice/kit.gd")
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

static func build(shape: String) -> Node3D:
	var kit := Kit.new(shape.hash())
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
				kit.ball(Vector3.ONE * 0.022, p, gold.darkened(0.3), 8)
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
					kit.ball(Vector3.ONE * 0.013, Vector3(cos(a) * y[1], y[0], sin(a) * y[1]), y[2], 7)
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
		"duck":
			var yellow := Color("ffd23c")
			kit.ball(Vector3(0.13, 0.095, 0.17), Vector3(0, 0.07, 0), yellow, 16)
			kit.ball(Vector3(0.085, 0.085, 0.085), Vector3(0, 0.22, 0.10), yellow, 14)
			kit.ball(Vector3(0.045, 0.016, 0.05), Vector3(0, 0.205, 0.19), Color("f07a22"), 10)
			kit.ball(Vector3(0.05, 0.05, 0.06), Vector3(0, 0.14, -0.15), yellow, 10)
			for x in [-1.0, 1.0]:
				kit.ball(Vector3(0.03, 0.055, 0.09), Vector3(x * 0.12, 0.09, -0.02), yellow.darkened(0.1), 10)
				kit.ball(Vector3.ONE * 0.014, Vector3(x * 0.042, 0.245, 0.167), Color("15100e"), 8)
	var out := Node3D.new()
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.cloth())
	out.add_child(node)
	return out
