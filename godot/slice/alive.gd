extends Node3D
## Signs that he is only asleep. His chest rises and falls while nobody stands on
## it, the fingers of a cleaned hand curl in a dream, and birds come to sit on
## the stone you have bared. None of it is saved and none of it can cost you anything.

const Bird := preload("res://slice/bird.gd")
const BREATH := 7.5              # seconds, in and out
const CHEST := 6
const MOST := 9                  # birds

var game: Node
var birds: Array = []
var _depth := 0.0                # how deep he breathes just now, 0 to 1
var _time := 0.0
var _moved := false
var _look := 2.0
var _dream_in := 14.0
var _dream := {}                 # the hand that is dreaming: {part, time}

func setup(owner_game: Node) -> void:
	game = owner_game

func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	delta = minf(delta, 0.1)
	_breathe(delta)
	_curl(delta)
	_look -= delta
	if _look <= 0.0:
		_look = 3.0
		_call_birds()

## Something else is moving him, or a film is running.
func _busy() -> bool:
	return game.turning >= 0 or game.awake or game._ending != null or game.intro != null or game.spell != null or not game.features._stir.is_empty()

func _off(label: String) -> float:
	var part: Dictionary = game.hand.parts[label]
	var here: Vector3 = part.node.global_transform.affine_inverse() * game.player.global_position
	return here.distance_to(here.clamp(part.box.position, part.box.end))

func _breathe(delta: float) -> void:
	if game.guardian != 1:
		return
	var still: bool = _busy() or _off("torso") < 9.0 or _off("head") < 6.0 or _off("upperarm_r") < 5.0 or _off("upperarm_l") < 5.0
	_depth = move_toward(_depth, 0.0 if still else 1.0, delta * (1.5 if still else 0.2))
	if _depth <= 0.0 and not _moved:
		return
	_time += delta
	_moved = _depth > 0.0
	if _busy() and _depth <= 0.0:                # whoever took over sets him down
		return
	var swell := pow(0.5 - 0.5 * cos(TAU * _time / BREATH), 1.4) * _depth
	game.hand.breathe(swell)

func _curl(delta: float) -> void:
	if game.guardian != 1:
		return
	if _dream.is_empty():
		_dream_in -= delta
		if _dream_in > 0.0 or _busy():
			return
		_dream_in = randf_range(16.0, 34.0)
		for label: String in ["hand_r", "hand_l"]:
			var a: int = game.hand.parts[label].area_index
			var off := _off(label)
			if off > 7.0 and off < 60.0 and game.hand.clean_share(a, game.hand.settled_side(a)) > 0.3:
				_dream = {"part": label, "time": 0.0, "much": 0.0, "broken": false}
		return
	_dream.time += delta
	var t: float = _dream.time / 4.5
	if _busy() or _off(_dream.part) < 4.0:        # the dream breaks off and his fingers sink back
		_dream.broken = true
	_dream.much = move_toward(_dream.much, 0.0 if t >= 1.0 or _dream.broken else pow(sin(PI * t), 2.0) * 0.75, delta * 0.9)
	game.hand.curl(_dream.part, _dream.much, _dream.time)
	if _dream.much <= 0.0 and (t > 0.5 or _dream.broken):
		_dream = {}

# ---------- birds ----------

## The more of him is bare, the more of them come.
func _call_birds() -> void:
	birds = birds.filter(func(b): return is_instance_valid(b))
	var bare: float = game.hand.overall()
	var want := 0 if bare < 0.012 or _busy() or game.raid.active or game.day.night > 0.5 else mini(2 + int(bare * 14.0), MOST)
	if birds.size() > want:
		birds[0].leave()
	elif birds.size() < want:
		var perch := find_perch()
		if not perch.is_empty():
			var bird := Bird.new()
			bird.alive = self
			bird.hatch(randi() % 3)
			add_child(bird)
			bird.come(perch)
			birds.append(bird)

## A level bit of bare stone, not too near you: [piece, point], or nothing.
func find_perch() -> Array:
	var labels: Array = game.hand.parts.keys()
	for n in 260:
		var part: Dictionary = game.hand.parts[labels[randi() % labels.size()]]
		var i: int = randi() % part.vertices.size()
		if part.has[i] or part.coat[i].x <= 0.0 or part.share[i] <= 0.0:
			continue
		var space: Transform3D = part.node.global_transform
		if (space.basis * part.normals[i]).y < 0.75:
			continue
		var at: Vector3 = space * part.vertices[i]
		var off: float = at.distance_to(game.player.global_position)
		if at.y > 1.0 and off > 11.0 and off < 75.0:
			return [part, i]
	return []

func spot(perch: Array) -> Vector3:
	return perch[0].node.global_transform * perch[0].vertices[perch[1]]
