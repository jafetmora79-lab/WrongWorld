extends SceneTree
## How the game opens up: what Bodkin holds back until enough of him is clean, the runes
## for your tools and what they do, how hard the moss holds, and what an old save keeps.
##   godot --headless --path . --fixed-fps 60 -s res://tests/progress_test.gd

const Upgrades := preload("res://slice/upgrades.gd")

var HALF := 0                    # progress2_test.gd does the other half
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

func clean(a: int) -> void:
	game.finished[a] = [true, true]
	game.refresh()

func hold(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = "user://progress_none.json"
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
	if HALF == 0:
		gates()
		runes()
	await masteries()
	if HALF == 1:
		await hips_and_map()
	print("RESULT %d failures" % failed)
	quit(mini(failed, 1))

func gates() -> void:
	game.magic = 9999999
	var want := {"scraper": 0, "sprint": 0, "climb1": 0, "pixie1": 0, "backpack": 0, "backpack2": 0, "wide_scraper": 1, "brush": 1, "rotary": 2, "vacuum": 3, "cyclone": 4, "cloak": 4, "courier": 4, "swarm": 4,
		"sprayer": 5, "sprayer2": 6, "wind_staff": 6, "levitation": 6, "connection": 6, "greater": 6, "ancient_staff": 7}
	var had: Dictionary = game.owned.duplicate()
	for c in 4:
		for row: Dictionary in Upgrades.list(c):
			if row.get("land", 1) == 1 and not want.has(row.id):
				game.owned[row.id] = true
	for id: String in want:
		game.owned[id] = true                   # so that only the giant holds it back
	var right := true
	var grip := 0.0
	var harder := true
	for n in 8:
		if n > 0:
			clean([3, 0, 5, 1, 6, 2, 4][n - 1])     # in no particular order
		check(game.parts_clean() == n and game.hand.freed == n, "%d parts clean" % n)
		harder = harder and game.hand.hardness() >= grip
		grip = game.hand.hardness()
		for id: String in want:
			var open_: bool = game.unlocked(Upgrades.find(id))
			if open_ != (n >= want[id]):
				right = false
				print("     %s with %d parts" % [id, n])
	check(right, "each thing opens after as many parts as it should, in any order")
	check(harder and grip > 20.0, "and the moss holds harder each time (%.1f)" % grip)
	for a in game.hand.AREAS.size():
		game.finished[a] = [false, false]
	game.refresh()
	check(game.held_back(Upgrades.find("rotary")) == "Clean 2 more parts of him", "he says why: %s" % game.held_back(Upgrades.find("rotary")))
	clean(1)
	check(game.held_back(Upgrades.find("rotary")) == "Clean 1 more part of him", "%s" % game.held_back(Upgrades.find("rotary")))
	# an old save keeps it all, held back or not
	check(game.owned.has("ancient_staff"), "what you own you keep, whatever is clean")
	var from_before := {"needs": [], "opens": 7, "land": 1}
	game.guardian = 2
	check(game.unlocked(from_before), "beside the next guardian everything from the first is open")
	game.guardian = 1
	# nothing may ever be stuck: each stage has something, and all of it is open before the last part
	for c in Upgrades.CATEGORIES.size():
		for row: Dictionary in Upgrades.list(c):
			var most := 7 if row.get("land", 1) == 1 else 6
			if row.get("opens", 0) > most:
				check(false, "%s never opens" % row.id)
			for before: String in Upgrades.find(row.id).needs:
				if Upgrades.find(before).get("land", 1) == row.get("land", 1) and Upgrades.find(before).get("opens", 0) > row.get("opens", 0):
					check(false, "%s opens before what it needs" % row.id)
	game.owned = had
	game.finished = game.hand.AREAS.map(func(_a): return [false, false])
	game.refresh()

func runes() -> void:
	check(Upgrades.runes().size() == Upgrades.EQUIPMENT.size() * 3, "three runes for every tool")
	var show_: Array = game.shop._for_sale(4)
	check(show_.size() == 1 and show_[0].id == "hands_1", "at first only the rune for your hands is on show")
	var one: float = game.cleaning.rate(0)
	var share: float = game.bought_share()
	check(game.buy("hands_1") and is_equal_approx(game.cleaning.rate(0), one * Upgrades.POWER), "a rune of power makes the tool stronger")
	check(is_equal_approx(share, game.bought_share()), "Bodkin's jar does not wait for runes")
	check(not game.can_buy("hands_3") and not game.can_buy("hands_2"), "the next one waits for one clean side: %s" % game.held_back(Upgrades.find("hands_2")))
	game.finished[0][0] = true
	check(game.can_buy("hands_2") and not game.can_buy("scraper_1"), "and then it can be carved; for a tool you do not have, never")
	check(game.buy("hands_2") and game.buy("hands_3") and game.shop._for_sale(4).is_empty(), "two of power, then mastery")
	game.finished[0][0] = false

func masteries() -> void:
	var h: Node3D = game.cleaning.handling
	game.player.set_physics_process(false)
	game.player.set_process(false)
	for row: Dictionary in Upgrades.COLLECTION:
		if row.has("capacity"):
			game.owned[row.id] = true
	game.owned["quick1"] = true
	var at := Vector3(20.763, 9.81, -34.08)
	var out := Vector3(0.934, 0.34, -0.1).normalized()
	var turn := 0
	for id: String in ["hands", "scraper", "brush", "rotary"] if HALF == 0 else ["vacuum", "sprayer", "wind_staff"]:
		var up := Upgrades.find(id)
		game.tool = up.index
		for n in ["", "_1", "_2"]:
			game.owned[id + n] = true
		game.owned.erase(id + "_3")
		game.cleaning.show_tool()
		game.hand.freed = up.get("opens", 0)
		var goal := at + Vector3(0, (turn % 3 - 1) * 2.2, (turn / 3.0 - 1.2) * 3.2)
		turn += 1
		var away: float = minf(up.reach * 0.6, 9.0)
		game.player.global_position = goal + out * away - Vector3(0, 1.6, 0)
		game.player.camera.look_at_from_position(goal + out * away, goal)
		var lifted: Array = []
		var moss: Dictionary = {}
		for part: String in game.hand.parts:
			moss[part] = [game.hand.parts[part].has.duplicate(), game.hand.parts[part].health.duplicate()]
		var seen := 0
		var extra := 0.0
		for mastered: bool in [false, true]:
			if mastered:
				game.owned[id + "_3"] = true
				for part: String in game.hand.parts:     # the same moss again
					game.hand.parts[part].has = moss[part][0].duplicate()
					game.hand.parts[part].health = moss[part][1].duplicate()
			game.cleaning.flow = 0.0
			game.cleaning.show_tool()
			await wait(2)
			game.sack = 0.0
			var before: float = game.lifted
			var done: int = game.cleaning.mastery.done
			var took: float = game.cleaning.mastery.took
			hold(true)
			for n in 240:
				var side := goal + Vector3(0, sin(n * 0.038) * 1.6, cos(n * 0.038) * 1.6)      # moving over him, as anyone would
				game.player.camera.look_at_from_position(goal + out * away, side)
				await process_frame
				seen = maxi(seen, game.cleaning.mastery.bubbles())
			hold(false)
			await wait(115)
			lifted.append(game.lifted - before)
			if mastered:
				extra = (game.cleaning.mastery.took - took) / maxf(lifted[1], 0.1)
				check(game.cleaning.mastery.done > done or id == "hands", "%s: its mastery does its work (%d times)" % [up.name, game.cleaning.mastery.done - done])
				check(game.cleaning.mastery.waiting() == 0 and game.cleaning.mastery.bubbles() == 0, "%s: and nothing of it stays behind" % up.name)
		check(lifted[1] >= lifted[0] * 0.97 and extra < (0.3 if up.kind in ["brush", "rotary", "scraper"] else 0.65),      # those that reach far land on fresh moss here
			 "%s: %.1f moss without mastery, %.1f with, %d%% of it by itself" % [up.name, lifted[0], lifted[1], roundi(extra * 100.0)])
		if up.kind in ["brush", "rotary"]:
			check(seen > 20, "%s: it leaves foam (%d bubbles)" % [up.name, seen])
			for part: String in game.hand.parts:
				game.hand.parts[part].has = moss[part][0].duplicate()
				game.hand.parts[part].health = moss[part][1].duplicate()
			var was: float = game.lifted
			game.player.camera.look_at_from_position(goal + out * 6.5, goal)
			hold(true)
			await wait(60)
			hold(false)
			check(game.lifted == was and "closer" in game._message.text, "%s: from a few steps away it does nothing, and says why" % up.name)
	h.stroke = -1.0

## The hollow between his legs is stone, and the map knows two colours only.
func hips_and_map() -> void:
	var hand: Node3D = game.hand
	var torso: Dictionary = hand.parts["torso"]
	var painted := true
	for label: String in hand.parts:
		var part: Dictionary = hand.parts[label]
		if part.has("knuckle") and part.get("ball_shells", []).size() < 9:
			painted = false
			print("     ", label)
	check(painted, "every joint boulder is painted on the map")
	check(torso.has("shut_in") and not torso.shut_in.is_empty(), "the hollow is filled, and what moss is shut in is known (%d points)" % torso.get("shut_in", []).size())
	for pair: Vector2i in torso.get("shut_in", []):
		if torso.has[pair.y]:
			hand._clear(torso, pair.y)
	await wait(3)
	check(torso.get("shut_in", []).all(func(pair): return not torso.has[pair.x]), "it goes with the moss that covers it")
