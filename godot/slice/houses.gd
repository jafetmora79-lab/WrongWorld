extends RefCounted
## The town's carpentry: every building and every bit of street furniture,
## drawn into a Kit. Fronts look along +z, and the ground is y = 0.

const Kit := preload("res://slice/kit.gd")

const PLASTER := [Color("e6d6b4"), Color("d9bf95"), Color("e2cdbb"), Color("cfc9a8"), Color("d8b59a"), Color("c9d0c4")]
const ROOFS := [Color("a5492f"), Color("8a3f38"), Color("4f6076"), Color("96602f"), Color("6b4a55"), Color("59683f")]
const PAINT := [Color("3f6d7d"), Color("8c3b32"), Color("4f7043"), Color("c08a35"), Color("5b4a7a"), Color("d9cfb8")]
const WOOD := Color("573a26")
const PALE := Color("8f6b47")
const STONE := Color("8b8378")
const IRON := Color("33353b")
const GLOW := Color(1.0, 0.80, 0.46, 0.0)
const BLOOMS := [Color("d8433a"), Color("f0c040"), Color("e88fb0"), Color("f2ead8"), Color("8a6bd0")]

# ---------- pieces ----------

## Planks side by side, standing up, in the plane z = 0 of `where`.
static func boards(kit: Kit, wide: float, tall: float, where: Transform3D, colour: Color, each := 0.2) -> void:
	if kit.plain:
		kit.box(Vector3(wide, tall, 0.05), where * Kit.put(Vector3(0, tall * 0.5, 0)), colour)
		return
	var count := maxi(int(wide / each), 1)
	var w := wide / count
	for n in count:
		kit.box(Vector3(w * 0.94, tall, 0.05), where * Kit.put(Vector3(-wide * 0.5 + (n + 0.5) * w, tall * 0.5, kit.rng.randf() * 0.012)), kit.vary(colour, 0.16))

## A low wall of fitted stones, filling a box.
static func stones(kit: Kit, size: Vector3, where: Transform3D, colour := STONE, each := 0.5) -> void:
	if kit.plain:
		kit.box(size, where * Kit.put(Vector3(0, size.y * 0.5, 0)), colour)
		return
	kit.block(size + Vector3(0.04, 0, 0.1), where * Kit.put(Vector3(0, size.y * 0.5, 0)))
	kit.box(size * Vector3(0.96, 0.98, 0.9), where * Kit.put(Vector3(0, size.y * 0.49, 0)), colour.darkened(0.45))
	var rows := maxi(roundi(size.y / 0.3), 1)
	var h := size.y / rows
	for r in rows:
		var x := -size.x * 0.5
		while x < size.x * 0.5 - 0.05:
			var w := minf(each * kit.rng.randf_range(0.6, 1.4), size.x * 0.5 - x)
			kit.box(Vector3(w * 0.94, h * 0.93, size.z * kit.rng.randf_range(0.98, 1.12)), where * Kit.put(Vector3(x + w * 0.5, (r + 0.5) * h, 0), Vector3(0, kit.rng.randf_range(-0.03, 0.03), 0)), kit.vary(colour, 0.2))
			x += w

static func window(kit: Kit, where: Transform3D, wide: float, tall: float, paint: Color, shutters := true, box := false, lit := true) -> void:
	var z := 0.05
	kit.box(Vector3(wide, tall, 0.06), where, GLOW if lit else Color("2c3440"))
	if kit.plain:
		return
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.09, tall + 0.16, 0.14), where * Kit.put(Vector3(s * (wide * 0.5 + 0.03), 0, z)), kit.vary(WOOD))
		kit.box(Vector3(wide + 0.24, 0.09, 0.16), where * Kit.put(Vector3(0, s * (tall * 0.5 + 0.03), z)), kit.vary(WOOD))
	kit.box(Vector3(0.045, tall, 0.09), where * Kit.put(Vector3(0, 0, z * 0.6)), WOOD)
	kit.box(Vector3(wide, 0.045, 0.09), where * Kit.put(Vector3(0, tall * 0.12, z * 0.6)), WOOD)
	if shutters:
		for s in [-1.0, 1.0]:
			var hung: float = kit.rng.randf_range(0.05, 0.45)
			var at := where * Kit.put(Vector3(s * (wide * 0.5 + 0.09), -tall * 0.5, 0.09), Vector3(0, -s * hung, 0))
			boards(kit, wide * 0.52, tall, at * Kit.put(Vector3(s * wide * 0.27, 0, 0)), paint, 0.16)
			for y in [0.2, 0.8]:
				kit.box(Vector3(wide * 0.5, 0.07, 0.04), at * Kit.put(Vector3(s * wide * 0.27, tall * y, 0.04)), paint.darkened(0.3))
	if box:
		var at := where * Kit.put(Vector3(0, -tall * 0.5 - 0.16, 0.22))
		kit.box(Vector3(wide + 0.2, 0.2, 0.26), at, kit.vary(PALE), true)
		for n in 9:
			var bloom: Color = BLOOMS[kit.rng.randi() % BLOOMS.size()]
			var spot := Vector3(lerpf(-wide, wide, (n + 0.5) / 9.0) * 0.55, 0.16, kit.rng.randf_range(-0.07, 0.1))
			kit.ball(Vector3(0.1, 0.09, 0.1), (at * Kit.put(spot)).origin, kit.vary(Color("4c6b2c"), 0.25), 5)
			kit.ball(Vector3.ONE * 0.05, (at * Kit.put(spot + Vector3(0.02, 0.1, 0.03))).origin, bloom, 5)

static func door(kit: Kit, where: Transform3D, paint: Color, hood := true) -> void:
	kit.box(Vector3(1.22, 2.12, 0.1), where * Kit.put(Vector3(0, 1.06, 0)), WOOD.darkened(0.2))
	boards(kit, 0.94, 1.95, where * Kit.put(Vector3(0, 0, 0.07)), paint, 0.19)
	for y in [0.4, 1.55]:
		kit.box(Vector3(0.85, 0.07, 0.03), where * Kit.put(Vector3(0, y, 0.12)), IRON)
	kit.ball(Vector3.ONE * 0.045, (where * Kit.put(Vector3(0.36, 1.0, 0.14))).origin, Color("d0a040"), 6)
	kit.box(Vector3(1.5, 0.2, 0.7), where * Kit.put(Vector3(0, -0.06, 0.4)), kit.vary(STONE))
	kit.box(Vector3(1.7, 0.16, 0.5), where * Kit.put(Vector3(0.04, -0.2, 0.8)), kit.vary(STONE))
	if hood:
		kit.block(Vector3(1.9, 0.75, 1.1), where * Kit.put(Vector3(0, 2.3, 0.42)))
		for s in [-1.0, 1.0]:
			kit.beam(where * Vector3(s * 0.72, 1.7, 0.04), where * Vector3(s * 0.72, 2.25, 0.7), 0.09, WOOD)
		for n in 6:
			kit.box(Vector3(0.3, 0.06, 0.95), where * Kit.put(Vector3((n - 2.5) * 0.29, 2.38, 0.4), Vector3(0.38, 0, 0)), kit.vary(PALE.darkened(0.25), 0.2), true)

## A pitched roof of overlapping shingles, its ridge along x, sitting on walls
## `wide` by `deep`. It sags with age and some shingles have slipped.
static func roof(kit: Kit, wide: float, deep: float, base_y: float, rise: float, colour: Color, wall: Color, over := 0.45, sag := 0.16) -> void:
	var half := deep * 0.5
	var slope := rise / half
	var long := wide + over * 2.0
	var solid := PackedVector3Array()
	for x: float in [-long * 0.5 - 0.1, long * 0.5 + 0.1]:
		for z in [-1.0, 1.0]:
			solid.append(Vector3(x, base_y - over * slope - 0.38, (half + over + 0.12) * z))
		solid.append(Vector3(x, base_y + rise + 0.12, 0))
	kit.hull(solid)
	var drop := func(x: float) -> float:
		var u := x / (long * 0.5)
		return -sag * (1.0 - u * u)
	for s in [-1.0, 1.0]:                    # the gable ends, boarded and beamed
		var x: float = s * wide * 0.5
		var a := Vector3(x, base_y, half * s)
		var b := Vector3(x, base_y, -half * s)
		var top := Vector3(x, base_y + rise, 0)
		kit.triangle(a, b, top, wall)
		var out: float = s * 0.06
		kit.beam(Vector3(x + out, base_y + 0.05, -half), Vector3(x + out, base_y + 0.05, half), 0.16, kit.vary(WOOD))
		kit.beam(Vector3(x + out, base_y, 0), Vector3(x + out, base_y + rise, 0), 0.15, kit.vary(WOOD))
		for t in [-1.0, 1.0]:
			kit.beam(Vector3(x + out, base_y + 0.1, half * 0.45 * t), Vector3(x + out, base_y + rise * 0.55, half * 0.05 * t), 0.12, kit.vary(WOOD))
			var ox: float = s * long * 0.5       # the barge boards
			kit.beam(Vector3(ox, base_y - over * slope * 0.8, (half + over * 0.8) * t), Vector3(ox, base_y + rise + 0.02, 0), 0.09, kit.vary(WOOD), 0.24)
	var courses := 3 if kit.plain else maxi(int((half + over) * sqrt(1.0 + slope * slope) / 0.42), 4)
	var each := 4 if kit.plain else maxi(int(long / 0.42), 6)
	for side in [-1.0, 1.0]:
		for c in courses:
			var t0 := float(c) / courses             # 0 at the eaves, 1 at the ridge
			var t1 := minf((c + 1.25) / courses, 1.0)
			var z0 := (half + over) * (1.0 - t0)
			var z1 := (half + over) * (1.0 - t1)
			var y0 := base_y + (half - z0) * slope
			var y1 := base_y + (half - z1) * slope
			y0 += maxf(z0 - half * 0.8, 0.0) * slope * 0.35      # the eaves kick out
			y1 += maxf(z1 - half * 0.8, 0.0) * slope * 0.35
			for n in each:
				var x0 := -long * 0.5 + long * (n + 0.02 + (0.5 if c % 2 == 1 else 0.0) * 0.5) / each
				var x1 := minf(x0 + long / each * 0.95, long * 0.5)
				var slip := kit.rng.randf_range(0.0, 0.05) + (0.12 if kit.rng.randf() < 0.03 else 0.0)
				var lift := 0.05 + kit.rng.randf_range(0.0, 0.035)
				var tone := kit.vary(colour, 0.17)
				var a := Vector3(x0, y0 + lift + drop.call(x0) - slip * slope, (z0 + slip) * side)
				var b := Vector3(x1, y0 + lift + drop.call(x1) - slip * slope, (z0 + slip) * side)
				var e := Vector3(x1, y1 + drop.call(x1), z1 * side)
				var d := Vector3(x0, y1 + drop.call(x0), z1 * side)
				var down := Vector3(0, -0.075, -0.02 * side)
				if c < 3 and not kit.plain:          # the eaves are seen from below as well
					var wide_ := Vector3(long / each - (x1 - x0), 0, 0) if n < each - 1 else Vector3.ZERO
					if side > 0.0:
						kit.quad(d + down, e + down + wide_, b + down + wide_, a + down, WOOD.darkened(0.3))
					else:
						kit.quad(e + down + wide_, d + down, a + down, b + down + wide_, WOOD.darkened(0.3))
				if side > 0.0:
					kit.quad(a, b, e, d, tone)
					kit.quad(a + down, b + down, b, a, tone.darkened(0.45))
				else:
					kit.quad(b, a, d, e, tone)
					kit.quad(b + down, a + down, a, b, tone.darkened(0.45))
		# the boards beneath, so no sky shows between shingles or under the eaves
		var parts := 2 if kit.plain else 6
		for n in parts:
			var x0 := lerpf(-long * 0.5, long * 0.5, float(n) / parts)
			var x1 := lerpf(-long * 0.5, long * 0.5, (n + 1.0) / parts)
			var edge: float = (half + over) * side
			var low: float = base_y - over * slope - 0.06
			var a := Vector3(x0, low + drop.call(x0), edge)
			var b := Vector3(x1, low + drop.call(x1), edge)
			var e := Vector3(x1, base_y + rise + drop.call(x1) - 0.06, 0)
			var d := Vector3(x0, base_y + rise + drop.call(x0) - 0.06, 0)
			var k := Vector3(0, -0.05, 0)
			if side > 0.0:
				kit.quad(a, b, e, d, colour.darkened(0.6))
				kit.quad(d + k, e + k, b + k, a + k, WOOD.darkened(0.25))
			else:
				kit.quad(b, a, d, e, colour.darkened(0.6))
				kit.quad(e + k, d + k, a + k, b + k, WOOD.darkened(0.25))
	for n in each:                           # ridge caps
		var x := -long * 0.5 + long * (n + 0.5) / each
		kit.box(Vector3(long / each * 1.05, 0.1, 0.3), Kit.put(Vector3(x, base_y + rise + drop.call(x) + 0.06, 0), Vector3(0, 0, kit.rng.randf_range(-0.04, 0.04))), kit.vary(colour.darkened(0.2), 0.15))

static func chimney(kit: Kit, at: Vector3, tall: float, wide := 0.7) -> void:
	stones(kit, Vector3(wide, tall, wide), Kit.put(at), Color("7d6a5e"), 0.36)
	kit.box(Vector3(wide + 0.2, 0.14, wide + 0.2), Kit.put(at + Vector3(0, tall + 0.05, 0)), STONE.darkened(0.2), true)
	kit.turned([Vector2(0.15, 0), Vector2(0.12, 0.4), Vector2(0.15, 0.42)], 8, Kit.put(at + Vector3(0, tall + 0.1, 0)), Color("9a5238"))

## Timbered walls round a storey `wide` by `deep`, from `y` up `tall`.
static func storey(kit: Kit, wide: float, deep: float, y: float, tall: float, wall: Color) -> void:
	kit.box(Vector3(wide, tall, deep), Kit.put(Vector3(0, y + tall * 0.5, 0)), wall, true)
	kit.block(Vector3(wide + 0.3, tall + y if y < 1.0 else tall + 0.35, deep + 0.3), Kit.put(Vector3(0, (y + tall) * 0.5 if y < 1.0 else y + tall * 0.5 - 0.175, 0)))
	for turn in 4:
		var long := wide if turn % 2 == 0 else deep
		var off := (deep if turn % 2 == 0 else wide) * 0.5
		var t := Kit.put(Vector3.ZERO, Vector3(0, PI * 0.5 * turn, 0))
		for h in [y + 0.09, y + tall - 0.09]:
			kit.box(Vector3(long + 0.1, 0.18, 0.12), t * Kit.put(Vector3(0, h, off + 0.02)), kit.vary(WOOD))
		var studs := maxi(roundi(long / 1.35), 2)
		for n in studs + 1:
			var x := lerpf(-long * 0.5 + 0.03, long * 0.5 - 0.03, float(n) / studs)
			kit.box(Vector3(0.17 if n == 0 or n == studs else 0.12, tall, 0.1), t * Kit.put(Vector3(x, y + tall * 0.5, off + 0.02)), kit.vary(WOOD))
		for s in [-1.0, 1.0]:                # braces at the corners
			var x: float = s * (long * 0.5 - 0.05)
			kit.beam(t * Vector3(x, y + tall * 0.25, off + 0.015), t * Vector3(x - s * long / studs * 0.92, y + tall * 0.94, off + 0.015), 0.11, kit.vary(WOOD), 0.08)

# ---------- whole buildings ----------

## A home. `leafy` gets the ivy. Returns where the smoke comes out.
static func home(kit: Kit, leafy: Kit, wide: float, deep: float, floors: int, look: int, worn := 1.0) -> Vector3:
	var rng := kit.rng
	var wall: Color = PLASTER[look % PLASTER.size()]
	var tiles: Color = ROOFS[(look * 2 + look / 3) % ROOFS.size()]
	var paint: Color = PAINT[(look * 5 + 1) % PAINT.size()]
	for t in [[wide, deep, 0.0], [deep, wide, PI * 0.5]]:
		for s in [0.0, PI]:
			stones(kit, Vector3(t[0] + 0.24, 0.5, 0.3), Kit.put(Vector3.ZERO, Vector3(0, t[2] + s, 0)) * Kit.put(Vector3(0, 0, t[1] * 0.5 - 0.05)))
	var y := 0.45
	storey(kit, wide, deep, y, 2.45, wall)
	var slots := maxi(roundi(wide / 1.7), 2)
	var way := look % slots
	for n in slots:
		var x := lerpf(-wide * 0.5, wide * 0.5, (n + 0.5) / slots)
		if n == way:
			door(kit, Kit.put(Vector3(x, y, deep * 0.5 + 0.03)), paint, floors == 1)
		else:
			window(kit, Kit.put(Vector3(x, y + 1.35, deep * 0.5 + 0.03)), 0.74, 0.92, paint, true, rng.randf() < 0.75, rng.randf() < 0.8)
	for s in [-1.0, 1.0]:
		if rng.randf() < 0.8:
			window(kit, Kit.put(Vector3(s * (wide * 0.5 + 0.03), y + 1.35, rng.randf_range(-0.2, 0.2) * deep), Vector3(0, s * PI * 0.5, 0)), 0.7, 0.85, paint, true, false, rng.randf() < 0.6)
	window(kit, Kit.put(Vector3(0, y + 1.35, -deep * 0.5 - 0.03), Vector3(0, PI, 0)), 0.7, 0.85, paint)
	var w := wide
	var d := deep
	y += 2.45
	if floors > 1:                           # the upper floor leans out over the street
		w += 0.5
		d += 0.6
		for n in int(w / 0.6):
			kit.box(Vector3(0.13, 0.16, d + 0.16), Kit.put(Vector3(-w * 0.5 + 0.3 + n * 0.6, y + 0.06, 0)), kit.vary(WOOD), true)
		y += 0.12
		storey(kit, w, d, y, 2.15, PLASTER[(look + 1) % PLASTER.size()])
		for n in slots:
			var x := lerpf(-w * 0.5, w * 0.5, (n + 0.5) / slots)
			window(kit, Kit.put(Vector3(x, y + 1.12, d * 0.5 + 0.03)), 0.7, 0.86, paint, true, rng.randf() < 0.6, rng.randf() < 0.7)
		for s in [-1.0, 1.0]:
			window(kit, Kit.put(Vector3(s * (w * 0.5 + 0.03), y + 1.12, 0), Vector3(0, s * PI * 0.5, 0)), 0.66, 0.8, paint, true, false, rng.randf() < 0.5)
		y += 2.15
	var rise := d * rng.randf_range(0.52, 0.66)
	roof(kit, w, d, y, rise, tiles, wall, 0.45, 0.2 * worn)
	kit.set_meta("roof", [y, d, rise])
	kit.set_meta("door", lerpf(-wide * 0.5, wide * 0.5, (way + 0.5) / slots))
	var side := 1.0 if look % 2 == 0 else -1.0
	var stack := Vector3(side * w * 0.27, y + rise * 0.3, -d * 0.14)
	chimney(kit, stack, rise * 0.7 + 1.1)
	if leafy != null and worn > 0.5:
		var from := -side
		leafy.ivy(Vector3(from * wide * 0.5, 0, 0.3), Vector3.BACK, Vector3(from, 0, 0), deep * 0.9, y * 0.95, 230)
		if look % 3 != 1:
			leafy.ivy(Vector3(from * (wide * 0.5 - 0.7), 0, deep * 0.5), Vector3.RIGHT, Vector3.BACK, 1.6, y * 0.8, 110)
		for n in 9:                          # weeds along the footing
			var a := rng.randf_range(-0.5, 0.5)
			var at := Vector3(a * wide, 0, (deep * 0.5 + 0.3) * (1 if n % 2 == 0 else -1))
			if absf(at.x - lerpf(-wide * 0.5, wide * 0.5, (way + 0.5) / slots)) > 1.0 or n % 2 == 1:
				leafy.fern(at, rng.randf_range(0.35, 0.6), 6, Color(0.17, 0.30, 0.07))
	return stack + Vector3(0, rise * 0.7 + 1.7, 0)

# ---------- street furniture ----------

static func fence(kit: Kit, from: Vector3, to: Vector3, broken := 0.08) -> void:
	var way := (to - from).normalized()
	var long := from.distance_to(to)
	var face := Vector3(0, atan2(-way.z, way.x), 0)
	var posts := maxi(int(long / 2.0), 1)
	kit.block(Vector3(long + 0.1, 1.0, 0.2), Kit.put(from.lerp(to, 0.5) + Vector3(0, 0.5, 0), face))
	for n in posts + 1:
		var at := from.lerp(to, float(n) / posts)
		kit.box(Vector3(0.13, 1.15, 0.13), Kit.put(at + Vector3(0, 0.56, 0), face + Vector3(kit.rng.randf_range(-0.07, 0.07), 0, kit.rng.randf_range(-0.07, 0.07))), kit.vary(PALE.darkened(0.25)))
	for n in posts:
		var a := from.lerp(to, float(n) / posts)
		var b := from.lerp(to, (n + 1.0) / posts)
		for h in [0.42, 0.86]:
			var lost := kit.rng.randf() < broken
			kit.beam(a + Vector3(0, h, 0), b + Vector3(0, 0.05 if lost else h + kit.rng.randf_range(-0.05, 0.05), 0), 0.08, kit.vary(PALE.darkened(0.15), 0.2), 0.05)
		for k in 6:
			if kit.rng.randf() > broken * 1.5:
				var tall := kit.rng.randf_range(0.85, 1.05)
				kit.box(Vector3(0.12, tall, 0.035), Kit.put(a.lerp(b, (k + 0.6) / 6.5) + Vector3(0, tall * 0.5 + 0.08, 0), face + Vector3(0, 0, kit.rng.randf_range(-0.07, 0.07))) * Kit.put(Vector3(0, 0, 0.06)), kit.vary(PALE, 0.2))

static func barrel(kit: Kit, at: Vector3, size := 1.0) -> void:
	var t := Transform3D(Basis.from_euler(Vector3(0, kit.rng.randf() * 6.0, 0)).scaled(Vector3.ONE * size), at)
	kit.round_block(0.37 * size, 0.92 * size, at)
	kit.turned([Vector2(0.28, 0), Vector2(0.35, 0.25), Vector2(0.37, 0.45), Vector2(0.35, 0.65), Vector2(0.28, 0.9), Vector2(0.25, 0.9), Vector2(0.25, 0.84), Vector2(0, 0.84)], 12, t, kit.vary(PALE.darkened(0.1)))
	for y in [0.17, 0.7]:
		kit.turned([Vector2(0.345, y - 0.035), Vector2(0.36, y), Vector2(0.355, y + 0.04)], 12, t, IRON)

static func crate(kit: Kit, at: Vector3, size := 0.6, full := Color(0, 0, 0, 0)) -> void:
	var t := Kit.put(at, Vector3(0, kit.rng.randf_range(-0.5, 0.5), 0))
	kit.box(Vector3.ONE * size * 0.92, t * Kit.put(Vector3(0, size * 0.46, 0)), PALE.darkened(0.45))
	kit.block(Vector3.ONE * size, t * Kit.put(Vector3(0, size * 0.5, 0)))
	for turn in 4:
		var side := t * Kit.put(Vector3.ZERO, Vector3(0, PI * 0.5 * turn, 0))
		for y in 3:
			kit.box(Vector3(size, size * 0.28, 0.04), side * Kit.put(Vector3(0, size * (0.17 + y * 0.33), size * 0.48)), kit.vary(PALE, 0.18))
	if full.a > 0.0:
		for n in 9:
			kit.ball(Vector3.ONE * size * 0.16, t * Vector3((n % 3 - 1) * size * 0.28, size * 0.98, (n / 3 - 1) * size * 0.28), kit.vary(full, 0.2), 7)

## Split logs, stacked against something behind them.
static func logs(kit: Kit, where: Transform3D, wide: float) -> void:
	kit.block(Vector3(wide, 0.95, 0.72), where * Kit.put(Vector3(0, 0.47, 0)))
	for row in 4:
		for n in int(wide / 0.24) - row % 2:
			var at := where * Kit.put(Vector3(-wide * 0.5 + 0.14 + n * 0.24 + (row % 2) * 0.12, 0.13 + row * 0.21, 0), Vector3(PI * 0.5, 0, 0))
			var r := kit.rng.randf_range(0.1, 0.13)
			kit.turned([Vector2(r, -0.35), Vector2(r, 0.35)], 7, at, kit.vary(Color("5e4632")))
			kit.turned([Vector2(r, 0.35), Vector2(0, 0.36)], 7, at, kit.vary(Color("c49a68"), 0.1))

static func lantern(kit: Kit, at: Vector3, turn: float) -> void:
	var t := Kit.put(at, Vector3(0.02, turn, 0.03))
	stones(kit, Vector3(0.5, 0.3, 0.5), t, STONE, 0.3)
	kit.box(Vector3(0.14, 2.9, 0.14), t * Kit.put(Vector3(0, 1.6, 0)), kit.vary(WOOD))
	kit.block(Vector3(0.2, 3.0, 0.2), t * Kit.put(Vector3(0, 1.5, 0)))
	kit.block(Vector3(0.35, 0.9, 0.95), t * Kit.put(Vector3(0, 2.6, 0.4)))
	kit.beam(t * Vector3(0, 2.85, 0), t * Vector3(0, 2.95, 0.75), 0.1, WOOD)
	kit.beam(t * Vector3(0, 2.4, 0), t * Vector3(0, 2.86, 0.42), 0.07, WOOD)
	kit.box(Vector3(0.2, 0.28, 0.2), t * Kit.put(Vector3(0, 2.6, 0.66)), GLOW, true)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.box(Vector3(0.035, 0.32, 0.035), t * Kit.put(Vector3(s.x * 0.11, 2.6, 0.66 + s.y * 0.11)), IRON)
	kit.turned([Vector2(0.2, 2.75), Vector2(0.03, 2.9)], 4, t * Kit.put(Vector3(0, 0, 0.66), Vector3(0, PI * 0.25, 0)), IRON)
	kit.box(Vector3(0.28, 0.04, 0.28), t * Kit.put(Vector3(0, 2.44, 0.66)), IRON, true)

static func wheel(kit: Kit, where: Transform3D, r: float) -> void:
	var before := Vector3(0, r, 0)
	for n in range(1, 13):
		var a := TAU * n / 12.0
		var here := Vector3(0, cos(a) * r, sin(a) * r)
		kit.beam(where * before, where * here, 0.1, kit.vary(WOOD), 0.08)
		if n % 2 == 0:
			kit.beam(where.origin, where * (here * 0.95), 0.055, kit.vary(PALE))
		before = here
	kit.turned([Vector2(0.1, -0.12), Vector2(0.1, 0.12), Vector2(0, 0.12)], 8, where * Kit.put(Vector3.ZERO, Vector3(0, 0, PI * 0.5)), IRON)

## A hand cart. A `wrecked` one has lost a wheel and lies on its axle.
static func cart(kit: Kit, where: Transform3D, wrecked := false) -> void:
	var t := where * (Kit.put(Vector3(0, -0.12, 0), Vector3(0.1, 0, 0.36)) if wrecked else Kit.put(Vector3.ZERO, Vector3(0.14, 0, 0)))
	kit.block(Vector3(1.7, 1.15, 2.1), t * Kit.put(Vector3(0, 0.6, 0)))
	for n in 5:
		if not wrecked or n != 3:
			kit.box(Vector3(0.23, 0.06, 2.1), t * Kit.put(Vector3((n - 2) * 0.25, 0.7, 0)), kit.vary(PALE, 0.2), true)
	for s in [-1.0, 1.0]:
		for h in 2:
			if not wrecked or s < 0.0 or h == 0:
				kit.box(Vector3(0.05, 0.19, 2.1), t * Kit.put(Vector3(s * 0.65, 0.84 + h * 0.22, 0)), kit.vary(PALE, 0.2), true)
		kit.beam(t * Vector3(s * 0.45, 0.66, 0.9), t * Vector3(s * 0.4, 0.62, 2.6), 0.08, kit.vary(WOOD))
		if not wrecked or s < 0.0:
			wheel(kit, t * Kit.put(Vector3(s * 0.8, 0.55, -0.1)), 0.55)
	if wrecked:
		wheel(kit, where * Kit.put(Vector3(1.9, 0.1, 0.6), Vector3(0.1, 0.4, 1.45)), 0.55)

static func seat(kit: Kit, where: Transform3D) -> void:
	kit.block(Vector3(1.6, 0.5, 0.44), where * Kit.put(Vector3(0, 0.25, 0)))
	for x in [-0.6, 0.6]:
		kit.box(Vector3(0.12, 0.42, 0.4), where * Kit.put(Vector3(x, 0.21, 0)), kit.vary(STONE))
	for z in [-0.11, 0.11]:
		kit.box(Vector3(1.6, 0.07, 0.2), where * Kit.put(Vector3(0, 0.46, z)), kit.vary(PALE), true)

static func hay(kit: Kit, at: Vector3, size := 1.0) -> void:
	kit.round_block(1.12 * size, 1.1 * size, at)
	kit.round_block(0.72 * size, 1.75 * size, at)
	kit.turned([Vector2(1.0, 0), Vector2(1.12, 0.5), Vector2(0.95, 1.1), Vector2(0.5, 1.65), Vector2(0, 1.9)], 14, Transform3D(Basis.from_scale(Vector3.ONE * size), at), Color("b8984e"), Vector2.ONE, 0.05)

## Rows of vegetables in dug earth.
static func plot(kit: Kit, leafy: Kit, where: Transform3D, wide: float, deep: float) -> void:
	var rows := int(deep / 0.75)
	for r in rows:
		var z := -deep * 0.5 + (r + 0.5) * 0.75
		kit.box(Vector3(wide, 0.16, 0.42), where * Kit.put(Vector3(0, 0.06, z)), kit.vary(Color("4a3322"), 0.1))
		for n in int(wide / 0.5):
			var at := where * Vector3(-wide * 0.5 + 0.25 + n * 0.5, 0.13, z)
			if r % 3 == 0:                       # cabbages
				kit.ball(Vector3(0.15, 0.13, 0.15), at + Vector3(0, 0.06, 0), kit.vary(Color("86a35a")), 7)
				leafy.fern(at, 0.2, 5, Color(0.28, 0.42, 0.16))
			elif r % 3 == 1:
				leafy.fern(at, 0.36, 5, Color(0.2, 0.38, 0.07))
			elif n % 3 == 0:                     # pumpkins
				kit.ball(Vector3(0.22, 0.16, 0.22), at + Vector3(0, 0.1, 0), kit.vary(Color("d87a24")), 10)
				leafy.fern(at + Vector3(0.2, 0, 0), 0.3, 5, Color(0.18, 0.32, 0.06))

static func washing(kit: Kit, from: Vector3, to: Vector3) -> void:
	for p: Vector3 in [from, to]:
		kit.beam(p, p + Vector3(0, 2.1, 0), 0.1, kit.vary(WOOD))
		kit.round_block(0.1, 2.1, p)
	kit.beam(from + Vector3(0, 2.0, 0), to + Vector3(0, 2.0, 0), 0.02, Color("cfc4a8"))
	var way := (to - from).normalized()
	var turn := Vector3(0, atan2(-way.z, way.x), 0)
	kit.block(Vector3(from.distance_to(to), 1.2, 0.12), Kit.put(from.lerp(to, 0.5) + Vector3(0, 1.45, 0), turn))
	var count := int(from.distance_to(to) / 0.85)
	for n in count:
		var tall := kit.rng.randf_range(0.6, 1.1)
		var cloth: Color = [Color("e9e2cf"), Color("7f9bb0"), Color("b5533c"), Color("e9e2cf"), Color("c9a55a")][n % 5]
		kit.box(Vector3(0.62, tall, 0.03), Kit.put(from.lerp(to, (n + 0.6) / count) + Vector3(0, 1.98 - tall * 0.5, 0), turn + Vector3(kit.rng.randf_range(-0.1, 0.1), 0, 0)), cloth, true)

static func signpost(kit: Kit, at: Vector3, ways: Array) -> void:
	kit.beam(at, at + Vector3(0.05, 2.5, 0), 0.14, WOOD)
	kit.round_block(0.12, 2.5, at)
	for n in ways.size():
		var way: Vector3 = ways[n].normalized()
		var from := at + Vector3(0.04, 2.25 - n * 0.36, 0)
		kit.beam(from - way * 0.25, from + way * 0.95, 0.24, kit.vary(PALE), 0.05)
