extends Node
## Whose house it is. When it is clean they come out of their own front door with a parcel
## in their arms and wait for you there, for as long as it takes; talk to them, and it is
## yours. Osric's cottage has nobody left: there his old neighbour keeps the key.

const Folk := preload("res://slice/folk.gd")
const Presents := preload("res://slice/presents.gd")
const Broom := preload("res://slice/broom.gd")
const GROWN := [0, 2, 4, 6, 7, 8, 9, 10, 11, 13]      # of folk.gd's people: nobody with their hands full, no children
const NEIGHBOUR := 7
const NEAR := 75.0                # they stand there when you are this near
const REACH := 2.7
const THANKS := [
	"You did that? The whole house? I can see the street from my kitchen again!",
	"I had forgotten my roof was that colour. I cried a little. Don't tell anyone.",
	"Forty winters we have scraped at that moss, and you just went and did it.",
	"I came down this morning and there was daylight on the stairs. Daylight!",
	"My knees thank you, my chimney thanks you, and I thank you.",
	"The door opens all the way now! We have been climbing out of the window.",
	"I said to the cat: somebody is on our roof. The cat said nothing. But it was you!",
	"Nobody asked you to, did they? That is the best sort of kindness.",
	"It even smells like home again. You cannot imagine what it smelled like before.",
	"I had a speech ready. It has gone right out of my head. Thank you!",
	"My grandmother painted those shutters. I have never seen them until today.",
	"Look at it! Just look at it! It is like the day we moved in.",
]
const CALLS := ["Over here!", "There you are!", "This is for you!", "Come here, come here!"]
const AFTER := ["Come by any time!", "Mind how you go!", "Bless you, cleaner.", "The kettle is always on."]

var game: Node
var mossy: Node
var waiting: Array = []           # keys of the houses with something for you
var people := {}                  # key -> who stands before it
var _leaning: Node3D              # the Golden Broom, by the door of the last house
var _look_in := 0.0
var _call_in := 0.0

func setup(owner_game: Node, owner_mossy: Node) -> void:
	game = owner_game
	mossy = owner_mossy

func title(key: String) -> String:
	if key == "cottage":
		return "Osric's neighbour"
	var model: String = Folk.LOOKS[_who(key)].model
	return ("Mrs. " if model.contains("lady") else "Mr. ") + mossy.family(key)

func _who(key: String) -> int:
	return NEIGHBOUR if key == "cottage" else GROWN[(int(key) * 7 + 3) % GROWN.size()]

## That house has just become clean: out they come.
func expect(key: String) -> void:
	waiting.append(key)
	_come(key, true)

func _come(key: String, from_door: bool) -> void:
	if people.has(key):
		return
	var h: Dictionary = mossy.homes[key].home
	var town: Node3D = game.scenery.town
	var one := Folk.new()
	one.game = game
	one.be(_who(key), "", 0 if key == "cottage" or Folk.INSTEAD.has(_who(key)) else int(key) / 2 % 5)
	var spot := _spot(h)
	one.mood = "owner"
	one.stand_at = spot
	var step: Vector3 = h.root.global_transform * (Vector3(h.step.x, 0, h.step.z + 0.7) if h.has("step") else Vector3(0, 0, h.deep * 0.5 + 0.7))
	one.facing_spot = spot + (spot - step) * Vector3(1, 0, 1) * 5.0 + Vector3(0, 1.5, 0)
	town.add_child(one)
	one.global_position = step if from_door else spot
	one.global_rotation.y = h.turn
	town.folk.append(one)
	people[key] = one
	if key in waiting:
		if key == "cottage":
			var bunch := Presents.key()
			bunch.scale = Vector3.ONE * 0.62
			bunch.rotation = Vector3(-0.5, 0.2, 1.35)
			bunch.position = Vector3(0, 0.05, 0.02)
			one.bring(bunch, 0.055)
		else:
			one.bring(Presents.parcel(int(key)), 0.155)

## Before the door, where there is room for them, and not where you are standing.
func _spot(h: Dictionary) -> Vector3:
	var step: Vector3 = h.step if h.has("step") else Vector3(0, 0, h.deep * 0.5)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.38
	body.height = 1.2
	ask.shape = body
	ask.collision_mask = 1
	for out: float in [2.0, 2.5, 3.1, 1.6]:
		for aside: float in [0.0, -0.7, 0.7, -1.4, 1.4]:
			var at: Vector3 = h.root.global_transform * Vector3(step.x + aside, 0, step.z + out)
			ask.transform = Transform3D(Basis(), at + Vector3(0, 0.95, 0))
			if at.distance_to(game.player.global_position) < 1.3 or not space.intersect_shape(ask, 1).is_empty():
				continue
			if not game.scenery.town.folk.any(func(f: Node3D) -> bool: return f.global_position.distance_to(at) < 0.9):
				return at
	return h.root.global_transform * Vector3(step.x, 0, step.z + 2.0)

func _send_in(key: String) -> void:
	var one: Node3D = people[key]
	people.erase(key)
	game.scenery.town.folk.erase(one)
	one.queue_free()

## Whoever has something for you and is near enough to talk to, or "".
func at_hand() -> String:
	for key: String in waiting:
		if people.has(key) and people[key].mood == "owner" and people[key].visible:
			var to: Vector3 = people[key].global_position - game.player.global_position
			if Vector2(to.x, to.z).length() < REACH and absf(to.y) < 2.0:
				return key
	return ""

func talk() -> void:
	var key := at_hand()
	var one: Node3D = people[key]
	var lines: Array = []
	if key == "cottage":
		lines = ["So you are the new cleaner! Osric left me his key, the day he went up on the giant.", "\"Give it to somebody who cleans,\" he said. His racks are still on the walls, waiting for your own things."]
	else:
		var gift := Presents.of(mossy._families())
		lines = [THANKS[mossy.done.find(key) % THANKS.size()], "%s, for you! %s" % [gift.name, gift.says]]
		if mossy._families() + 1 == mossy.PIES:
			lines.append("And from now on there will be a plum pie on somebody's doorstep every morning. It is yours!")
	one.hush()
	game.speech.talk(lines, _give.bind(key), one, title(key))

func _give(key: String) -> void:
	waiting.erase(key)
	var one: Node3D = people[key]
	one.bring(null)
	if key == "cottage":
		game.sfx.play("buy", 0.8)
		game.reading.open(Presents.key(), "The key to Osric's cottage", "The last cleaner lived here. Now it is yours.", "", "Take it", "His neighbour gives you", [["tick", "The door is open"]], _after.bind(key))
	else:
		var n: int = mossy._families() - 1
		var gift := Presents.of(n)
		var purse: int = game.surprise.worth(25.0)
		game.magic += purse
		game.sfx.play("buy", 1.1)
		game.reading.open(Presents.sample(n), gift.name, "It is waiting for you in your cottage." if mossy.home() else "Keep it for a home of your own.", "", "Thank them", "A gift from the %ss" % mossy.family(key), [["magic", "+%s" % game.Look.number(purse)]], _after.bind(key))
		if mossy._families() == mossy.PIES:
			mossy.pie_day = 0.0
	game.save_game()

func _after(key: String) -> void:
	var one: Node3D = people.get(key)
	if not mossy.broom and mossy.done.size() >= mossy.homes.size() and waiting.is_empty() and one != null:
		_lean("")
		var broom := Broom.model()               # she had it ready by the door
		broom.rotation = Vector3(0.0, PI / 2.0, 0.16)
		broom.position = Vector3(0.12, 0.13, 0.0)
		broom.scale = Vector3.ONE * 0.85
		one.bring(broom, 0.155)
		game.speech.talk(["Wait, there is one more thing! Every house in the street is clean now.", "So the whole town has put its savings together. Hold on tight. It flies."], _give_broom.bind(one), one, title(key))
	elif one != null:
		one.farewell(AFTER[randi() % AFTER.size()])

## Leaning by that door until its time has come; "" puts it away.
func _lean(key: String) -> void:
	if key == "":
		if _leaning != null:
			_leaning.queue_free()
			_leaning = null
		return
	var h: Dictionary = mossy.homes[key].home
	var step: Vector3 = h.step if h.has("step") else Vector3(0, 0, h.deep * 0.5)
	_leaning = Broom.model()
	_leaning.rotation = Vector3(PI / 2.0 - 0.17, 0, 0)
	_leaning.position = Vector3(step.x + 0.95, 1.14, step.z + 0.34)
	h.root.add_child(_leaning)

func _give_broom(one: Node3D) -> void:
	one.bring(null)
	for f: Node3D in game.scenery.town.folk:     # the whole town has been waiting for this
		if f.global_position.distance_to(one.global_position) < 40.0:
			f.rejoice(randf_range(0.3, 1.8))
	mossy.broom = true
	game.sfx.play("buy", 0.8)
	game.reading.open(Broom.model(), "The Golden Broom", "Look where you want to go. {Space} is up.", "", "Take it", "The whole town gives you", [["", "{B}   Get on and off"]])
	game.save_game()

func update(delta: float) -> void:
	_call_in -= delta
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.3
	var you: Vector3 = game.player.global_position
	for key: String in waiting:
		if not people.has(key) and mossy.homes[key].home.at.distance_to(you) < NEAR:
			_come(key, false)
	var last: bool = not mossy.broom and waiting.size() == 1 and mossy.done.size() >= mossy.homes.size()
	if last and _leaning == null:
		_lean(waiting[0])
	for key: String in people.keys():
		var far: float = people[key].global_position.distance_to(you)
		if game.raid.active:                     # they are running about, and are being swooped at
			break
		if far > (NEAR + 15.0 if key in waiting else 42.0):
			_send_in(key)
		elif key in waiting and _call_in <= 0.0 and far < 10.0 and far > REACH and people[key].mood == "owner" and not game.engaged():
			_call_in = 11.0
			people[key].say_to_you(CALLS[randi() % CALLS.size()])

func load_state(keys: Array) -> void:
	for key: String in people.keys():
		_send_in(key)
	_lean("")
	waiting = keys.duplicate()
	if waiting.is_empty() and not mossy.broom and mossy.done.size() >= mossy.homes.size():
		waiting = [mossy.done.filter(func(k: String) -> bool: return k != "cottage")[-1]]      # the broom is still to come
