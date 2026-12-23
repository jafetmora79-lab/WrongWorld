extends Node3D
## The town comes back in six stages as he is restored. Each stage is something
## you can see, and something it does for you.

const STAGES := [
	{"at": 1, "name": "The baker's oven", "text": "The cauldrons give 10% more magic.", "perk": "magic", "amount": 0.1},
	{"at": 2, "name": "The old well", "text": "Two new cauldrons stand by his head.", "perk": "wells", "amount": 0.0},
	{"at": 3, "name": "The smithy", "text": "Your tools bite 10% harder.", "perk": "bite", "amount": 0.1},
	{"at": 5, "name": "The market", "text": "Your bag holds 25% more.", "perk": "bag", "amount": 0.25},
	{"at": 7, "name": "The mill", "text": "You walk 10% faster.", "perk": "walk", "amount": 0.1},
	{"at": 10, "name": "The festival square", "text": "Pixies work half as fast again.", "perk": "pixie", "amount": 0.5},
]
const PLOTS := [Vector3(56, 0, -64), Vector3(65, 0, -70), Vector3(74, 0, -62), Vector3(54, 0, -78), Vector3(78, 0, -76), Vector3(66, 0, -84)]
const WELLS := [Vector3(46, 0, 70), Vector3(-46, 0, 70)]
const OFFSET_X := 16.0            # clear of the workshop

var game: Node
var stage := 0

func setup(owner_game: Node) -> void:
	game = owner_game

func bonus(kind: String) -> float:
	var out := 1.0
	for k in stage:
		if STAGES[k].perk == kind:
			out += STAGES[k].amount
	return out

func next() -> Dictionary:
	return {} if stage >= STAGES.size() else STAGES[stage]

## `score` is how many areas of the guardians have been restored.
func grow(score: int, quiet := false) -> void:
	while stage < STAGES.size() and score >= STAGES[stage].at:
		_build(stage)
		stage += 1
		if not quiet:
			game.say("The town: %s. %s" % [STAGES[stage - 1].name, STAGES[stage - 1].text], 8.0)
			game.sfx.play("buy", 0.7)

func _build(k: int) -> void:
	var scenery: Node3D = game.scenery
	var at: Vector3 = PLOTS[k] + Vector3(OFFSET_X, 0, 0)
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var walls := [Color("d8b98a"), Color("c9a27a"), Color("8d8f96"), Color("d6c19a"), Color("cdb58c"), Color("e2cf9f")]
	var roofs := [Color("a04a35"), Color("3f6d8d"), Color("474a52"), Color("b5762f"), Color("5c7a3c"), Color("7a4a8a")]
	var body := BoxMesh.new()
	body.size = Vector3(5.0, 3.0, 4.2)
	var roof := PrismMesh.new()
	roof.size = Vector3(5.8, 2.0, 5.0)
	if k == 1:  # the well
		scenery.part(scenery.cylinder(1.4, 1.5, 1.2, 14), scenery._mat(Color("8d8f96")), Vector3(0, 0.6, 0), root)
		scenery.part(scenery.cylinder(1.15, 1.15, 0.1, 14), scenery._mat(Color("3a6f9a"), 0.2, 0.4), Vector3(0, 1.22, 0), root)
		for x in [-1.3, 1.3]:
			scenery.part(scenery.cylinder(0.1, 0.1, 2.2, 6), scenery._mat(Color("4c301c")), Vector3(x, 2.0, 0), root)
		roof.size = Vector3(3.4, 1.0, 2.2)
		scenery.part(roof, scenery._mat(roofs[k]), Vector3(0, 3.5, 0), root)
		for well: Vector3 in WELLS:
			game.add_cauldron(well)
	else:
		scenery.part(body, scenery._mat(walls[k]), Vector3(0, 1.5, 0), root)
		scenery.part(roof, scenery._mat(roofs[k]), Vector3(0, 4.0, 0), root)
	match k:
		0:  # chimney
			scenery.part(scenery.cylinder(0.35, 0.45, 2.0, 8), scenery._mat(Color("6d4436")), Vector3(1.6, 4.6, 0), root)
		2:  # forge glow and anvil
			scenery.part(scenery.ball(0.45), scenery._mat(Color("ff8a2a"), 0.4, 2.0), Vector3(-1.2, 0.8, 2.2), root)
			scenery.part(scenery.cylinder(0.5, 0.25, 0.7, 8), scenery._mat(Color("2c2e33")), Vector3(1.2, 0.35, 2.9), root)
		3:  # stalls
			for x in [-3.6, 3.6]:
				scenery.part(scenery.cylinder(0.05, 1.5, 0.8, 4), scenery._mat(Color("c9433a")), Vector3(x, 2.4, 2.0), root)
				scenery.part(scenery.cylinder(0.08, 0.08, 2.0, 6), scenery._mat(Color("4c301c")), Vector3(x, 1.0, 2.0), root)
		4:  # sails
			var hub := Node3D.new()
			hub.position = Vector3(0, 4.2, 2.6)
			root.add_child(hub)
			var sail := BoxMesh.new()
			sail.size = Vector3(0.6, 7.0, 0.12)
			for turn in [0.6, 0.6 + PI / 2.0]:
				scenery.part(sail, scenery._mat(Color("e8ddc0")), Vector3.ZERO, hub).rotation.z = turn
			var spin := create_tween().set_loops()
			spin.tween_property(hub, "rotation:z", TAU, 12.0).from(0.0)
		5:  # a statue of him, and bunting
			scenery.part(scenery.cylinder(0.9, 1.1, 1.0, 8), scenery._mat(Color("8d8f96")), Vector3(0, 0.5, 5.0), root)
			scenery.part(scenery.cylinder(0.35, 0.65, 2.0, 8), scenery._mat(Color("c9a878")), Vector3(0, 2.0, 5.0), root)
			scenery.part(scenery.ball(0.45), scenery._mat(Color("c9a878")), Vector3(0, 3.4, 5.0), root)
			for n in 11:
				scenery.part(scenery.ball(0.2), scenery._mat([Color("ffd66b"), Color("ff6b6b"), Color("6bc5ff")][n % 3], 0.4, 1.2),
					Vector3(n - 5.0, 3.4 - (25 - (n - 5) * (n - 5)) * 0.03, 2.6), root)
