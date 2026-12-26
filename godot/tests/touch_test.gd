extends SceneTree
## What every tool does to the moss, seen: sheets torn off where it was cleaned, no more
## and no less in the air than goes into the bag, and the coat at rest when you are.
##   godot --headless --path . --fixed-fps 60 -s res://tests/touch_test.gd

const Sheets := preload("res://slice/sheets.gd")

var game: Node
var failed := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failed += int(not ok)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = "user://touch_none.json"
	game.autosave = false
	root.add_child(game)
	await wait(5)
	game.tutorial.skip()
	game.raid.on = false
	game.surprise.on = false
	if game.intro != null:
		game.intro.film.clear()
		game.intro.queue_free()
		game.intro = null
	var h: Node3D = game.cleaning.handling
	game.player.set_physics_process(false)
	game.player.set_process(false)
	for row: Dictionary in game.Upgrades.COLLECTION:          # a bag that never fills up meanwhile
		if row.has("capacity"):
			game.owned[row.id] = true
	# a broad stretch of his leg, a fresh piece of it for each tool
	var at := Vector3(20.763, 9.81, -34.08)
	var out := Vector3(0.934, 0.34, -0.1).normalized()
	var turn := 0
	for id: String in ["hands", "scraper", "brush", "vacuum", "cyclone", "sprayer", "sprayer2", "star_sprayer", "wind_staff", "ancient_staff", "sun_staff"]:
		var found := false
		for n in game.TOOLS.size():
			if game.TOOLS[n].id == id:
				game.tool = n
				found = true
		if not found:
			check(false, "no tool called " + id)
			continue
		game.owned[id] = true
		game.owned["quick1"] = true                # hands go on while you hold
		game.cleaning.show_tool()
		var spec: Dictionary = game.cleaning.spec()
		var staff: bool = spec.kind == "staff"
		var goal := at + Vector3(0, (turn % 3 - 1) * 2.2, (turn / 3.0 - 1.5) * 3.2)
		turn += 1
		var away: float = minf(spec.reach * 0.6, 9.0)
		game.player.global_position = goal + out * away - Vector3(0, 1.6, 0)
		game.player.camera.look_at_from_position(goal + out * away, goal)
		await wait(3)
		game.sack = 0.0
		var flown: float = game.pieces.flown
		var most := 0
		var stirred := 0.0
		var had := 0.0
		var spread := 0.0
		key(true)
		for n in (240 if spec.kind in ["grab", "scraper"] else 100):      # tough moss thins before it comes off
			await process_frame
			most = maxi(most, game.sheets.flying())
			stirred = maxf(stirred, h.stir.strength())
			had = maxf(had, game.sack)
			for a: Dictionary in game.sheets._list:
				spread = maxf(spread, a.from.distance_to(game.sheets._list[0].from))
		key(false)
		var fancy: bool = spec.kind in ["vacuum", "sprayer", "staff"]
		check(had > 0.0 and stirred > 0.01, "%s: cleans %.1f, and the moss round it moves (%.2f)" % [id, had, stirred])
		check((most > 0) == fancy and most <= Sheets.LIMIT[2], "%s: %d sheets in the air at most" % [id, most])
		if spec.kind != "grab":
			check(absf(game.pieces.flown - flown - game.sack) <= maxf(2.0, game.sack * 0.03), "%s: %.1f of moss seen for %.1f in the bag" % [id, game.pieces.flown - flown, game.sack])
		if staff:
			check(spread > 1.5, "%s: it lifts from all over the place, not one spot (%.1f m)" % [id, spread])
			check(not h.spell.visible or h.spell._loose, "%s: its field is let go" % id)
		await wait(150)
		check(game.sheets.flying() == 0 and h.stir.strength() < 0.004 and not h.spell.visible and not h.stream.visible, "%s: and all is still again after" % id)
	# ---- a sheet lies exactly where the moss was, and ends where it should ----
	var got := {"area": 1.0, "points": [Vector3(3, 2, 1)], "normals": [Vector3.UP], "colours": [false]}
	for how: int in [Sheets.BLAST, Sheets.SUCK, Sheets.SPIRAL, Sheets.GUST, Sheets.RISE]:
		h.whirl.blow(0.05, true, true, Vector3.ZERO, Vector3(3, 2, 1), 1.0)
		game.sheets.tear(how, 1, got, Vector3(3, 2, 1), Vector3.RIGHT, func() -> Vector3: return Vector3.ZERO, h.whirl)
		var one: Dictionary = game.sheets._list[-1]
		var start: Transform3D = game.sheets._place(0, one, 0.0)
		var end: Transform3D = game.sheets._place(0, one, 0.999)
		check(start.origin.distance_to(Vector3(3, 2, 1)) < 0.1 and end.origin.length() < 0.6 and end.basis.get_scale().x < start.basis.get_scale().x * 0.25, "way %d: from where it grew to where it goes" % how)
	# ---- never more than the machine can carry ----
	for n in 80:
		game.sheets.tear(Sheets.RISE, 14, {"area": 9.0, "points": [Vector3.ZERO, Vector3.ONE, Vector3.UP], "normals": [Vector3.UP, Vector3.UP, Vector3.UP], "colours": []}, Vector3.ZERO, Vector3.RIGHT, func() -> Vector3: return Vector3.ZERO, h.whirl)
	check(game.sheets.flying() <= Sheets.LIMIT[game.quality.level], "and never more than %d at once" % Sheets.LIMIT[game.quality.level])
	print("RESULT %d failures" % failed)
	game.free()
	quit(1 if failed else 0)
