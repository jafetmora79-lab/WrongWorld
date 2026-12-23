extends Node3D
## What happens in one region beyond cleaning it: an old mark buried under the
## crust, and the moment he first stirs. The right forearm is the trial run.

const Growth := preload("res://slice/infestation.gd")
const AREA := 2                  # right arm
const PIECE := "forearm_r"
const FOUND_AT := 0.7            # share cleared around the mark before it shows
const REWARD := 250
const STIR_AT := 0.35            # of the arm's upper side
const STIR_SECONDS := 3.5

var game: Node
var mark := -1                   # vertex the mark lies on
var found := false
var stirred := false
var _stir := -1.0
var _check := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	var part: Dictionary = game.hand.parts[PIECE]
	# the spot of crust nearest the middle of the forearm that faces up and out
	var middle: Vector3 = part.box.get_center()
	var best := INF
	for i in part.vertices.size():
		if part.kind[i] == Growth.HARD and part.share[i] > 0.0 and part.normals[i].y > 0.45 and part.normals[i].y < 0.92:
			var gap: float = part.vertices[i].distance_to(middle) - part.vertices[i].y
			if gap < best:
				best = gap
				mark = i

## Where the mark is now, wherever his arm has got to.
func spot() -> Vector3:
	var part: Dictionary = game.hand.parts[PIECE]
	return part.node.global_transform * part.vertices[mark]

func reveal(quiet := false) -> void:
	if found or mark < 0:
		return
	found = true
	var part: Dictionary = game.hand.parts[PIECE]
	var n: Vector3 = part.normals[mark].normalized()
	var carving := Node3D.new()
	carving.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), part.vertices[mark] + n * 0.12)
	part.node.add_child(carving)
	var glow: Material = game.scenery._mat(Color("7fe8ff"), 0.3, 2.5)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.15
	ring.outer_radius = 1.35
	game.scenery.part(ring, glow, Vector3.ZERO, carving)
	for stroke: Array in [[Vector3(0, 0, 0), Vector2(0.22, 1.7), 0.0], [Vector3(0.3, 0, -0.35), Vector2(0.2, 0.85), 0.8],
			[Vector3(-0.3, 0, -0.35), Vector2(0.2, 0.85), -0.8], [Vector3(0, 0, 0.45), Vector2(1.0, 0.18), 0.0]]:
		var bar := BoxMesh.new()
		bar.size = Vector3(stroke[1].x, 0.14, stroke[1].y)
		game.scenery.part(bar, glow, stroke[0], carving).rotation.y = stroke[2]
	if quiet:
		return
	game.magic += REWARD
	game.power += REWARD
	game.sfx.play("chime", 0.8)
	game.say("A mason's mark, carved when he was young. +%d magic, and your tools bite 20%% harder into tough growth." % REWARD, 8.0)
	game.save_game()

## How much harder tools bite for what has been found.
func bite_bonus() -> float:
	return 1.2 if found else 1.0

func update(delta: float) -> void:
	_update_stir(delta)
	_check -= delta
	if _check > 0.0 or game.turning >= 0:
		return
	_check = 0.4
	if not found and mark >= 0 and game.hand.cleared_around(PIECE, mark, 2.4) >= FOUND_AT:
		reveal()
	var side: int = game.hand.settled_side(AREA)
	if not stirred and game.hand.clean_share(AREA, side) >= STIR_AT:
		stirred = true
		_stir = 0.0
		game.sfx.play("breath", 0.35)
		game.say("The ground shivers. His fingers lift: he can feel you working.", 6.0)

## His hand rises off the grass and settles again.
func _update_stir(delta: float) -> void:
	if _stir < 0.0:
		return
	if game.turning >= 0:
		_stir = -1.0
		return
	_stir += delta
	var t := clampf(_stir / STIR_SECONDS, 0.0, 1.0)
	var f := float(game.hand.turns[0] % 2)
	game.hand.pose(0, f, sin(t * PI) * 0.11, sin(t * PI))
	var shake := sin(t * PI) * 0.05
	game.player.camera.h_offset = randf_range(-shake, shake)
	game.player.camera.v_offset = randf_range(-shake, shake)
	if t >= 1.0:
		game.hand.pose(0, f)
		game.player.camera.h_offset = 0.0
		game.player.camera.v_offset = 0.0
		game.sfx.play("thud", 1.4)
		_stir = -1.0
