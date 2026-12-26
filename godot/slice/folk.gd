extends "res://slice/figure.gd"
## One of the townsfolk. They walk the road, stand and talk, work, sit, play,
## have something to say when you come near, go home at night, and stop whatever they
## are doing when he moves.

const Quality := preload("res://slice/quality.gd")
const LOOKS := [
	{"model": "farmer", "skin": Color("e6b592"), "hair": Color("6b3f22"), "style": "short", "beard": "full", "dress": "tunic", "top": Color("7f8f5a"), "low": Color("5a4634"), "trim": Color("d8c9a4"), "vest": Color("6b4a30"), "girth": 1.18, "nose": 1.5, "hat": "straw", "rolled": true, "sleeve": Color("e0d4b8"), "extra": ["pouch"]},
	{"model": "basket_lady", "carries": "basket", "skin": Color("f0c6a6"), "hair": Color("a5562a"), "style": "braid", "dress": "dress", "top": Color("4f7480"), "low": Color("3f5f6e"), "trim": Color("d9b870"), "apron": Color("e8dfc8"), "eyes": Color("4b7a4a"), "hat": "none", "rolled": true, "holds": "basket"},
	{"model": "traveller", "skin": Color("a87048"), "hair": Color("241a18"), "style": "curly", "beard": "short", "dress": "tunic", "top": Color("b57a35"), "low": Color("4b4a44"), "trim": Color("7a3b2c"), "nose": 1.2, "extra": ["satchel", "scarf"]},
	{"model": "old_man", "carries": "stick", "skin": Color("e0b093"), "hair": Color("d6d0c4"), "style": "swept", "beard": "long", "dress": "robe", "top": Color("5d6b7c"), "trim": Color("b9ab8a"), "old": true, "nose": 1.7, "holds": "stick", "eyes": Color("51708c"), "smile": 0.7},
	{"model": "shawl_lady", "skin": Color("8a5a3e"), "hair": Color("1d1716"), "style": "bun", "dress": "dress", "top": Color("a84f3a"), "low": Color("8a3f33"), "trim": Color("e0b45c"), "extra": ["shawl"], "eyes": Color("3a2416")},
	{"model": "boy", "skin": Color("f2caae"), "hair": Color("d0a052"), "style": "short", "dress": "tunic", "top": Color("5f8a7c"), "low": Color("6e5a42"), "trim": Color("e0d4b8"), "child": true, "eyes": Color("4a7391"), "extra": ["patches"], "smile": 1.6, "nose": 0.7},
	{"model": "cap_man", "skin": Color("dba27c"), "hair": Color("33241c"), "style": "short", "beard": "moustache", "dress": "coat", "top": Color("6d3f45"), "low": Color("4a4038"), "trim": Color("caa85c"), "hat": "cap", "hat_colour": Color("4f3a3c"), "girth": 1.08, "nose": 1.35},
	{"model": "old_lady", "skin": Color("e9bd9c"), "hair": Color("8d8478"), "style": "bun", "dress": "dress", "top": Color("7a6a86"), "low": Color("655673"), "trim": Color("e3d9c2"), "apron": Color("cdbf9f"), "hat": "bonnet", "old": true, "girth": 1.16, "nose": 1.2, "eyes": Color("5b7484")},
	{"model": "vest_man", "skin": Color("c98d63"), "hair": Color("4a2c1a"), "style": "short", "beard": "stubble", "dress": "tunic", "top": Color("d8cba8"), "low": Color("56603f"), "trim": Color("a98a55"), "vest": Color("4f5d43"), "rolled": true, "extra": ["pouch"], "nose": 1.1},
	{"model": "blonde_lady", "skin": Color("f3cdb2"), "hair": Color("e0b45e"), "style": "long", "dress": "dress", "top": Color("9c6b7a"), "low": Color("85566a"), "trim": Color("ead9b8"), "eyes": Color("4a7ba0"), "sash": true},
	{"model": "blacksmith", "skin": Color("b98058"), "hair": Color("2a1d18"), "style": "short", "beard": "full", "dress": "tunic", "top": Color("8f5a34"), "low": Color("3f3a36"), "apron": Color("5e4230"), "rolled": true, "sleeve": Color("cdbd9b"), "trim": Color("cdbd9b"), "girth": 1.12, "nose": 1.4},
	{"model": "scarf_lady", "skin": Color("dca680"), "hair": Color("5d2f1c"), "style": "curly", "dress": "dress", "top": Color("6f7f45"), "low": Color("77633c"), "trim": Color("dcc890"), "extra": ["scarf"], "hat": "none", "rolled": true, "nose": 1.05},
	{"model": "girl", "skin": Color("9a6748"), "hair": Color("261a16"), "style": "braid", "dress": "dress", "top": Color("c08a3e"), "low": Color("a26f34"), "trim": Color("7c3f35"), "child": true, "smile": 1.6, "nose": 0.7, "eyes": Color("3a2416")},
	{"model": "headscarf_lady", "skin": Color("e4b494"), "hair": Color("7a5836"), "style": "long", "dress": "dress", "top": Color("5a7a68"), "low": Color("4d6758"), "trim": Color("d8c08a"), "hat": "scarf", "hat_colour": Color("a5503c"), "apron": Color("ddd2b8"), "girth": 1.06},
]
const Gossip := preload("res://slice/gossip.gd")
## How each goes about: height, and what figure.gd calls a gait.
const WAYS := {
	"farmer": {"tall": 1.01, "sway": 1.6, "bounce": 0.9, "lean": 1.0, "swing": 0.8, "toes": 13.0, "wide": 0.022, "cycle": 1.22},
	"basket_lady": {"tall": 0.97, "sway": 1.2, "bounce": 1.2, "lean": 3.0, "swing": 1.0, "toes": 4.0, "wide": 0.0, "cycle": 1.12},
	"traveller": {"tall": 1.06, "sway": 0.8, "bounce": 1.1, "lean": 4.0, "swing": 1.2, "toes": 5.0, "wide": 0.0, "cycle": 1.40},
	"old_man": {"tall": 0.95, "sway": 1.4, "bounce": 0.35, "lean": 13.0, "swing": 0.5, "toes": 10.0, "wide": 0.012, "cycle": 0.82},
	"shawl_lady": {"tall": 1.02, "sway": 1.7, "bounce": 0.9, "lean": -1.0, "swing": 1.1, "toes": 5.0, "wide": 0.0, "cycle": 1.24},
	"boy": {"tall": 0.66, "sway": 0.8, "bounce": 1.8, "lean": 3.0, "swing": 1.4, "toes": 4.0, "wide": 0.0, "cycle": 0.95},
	"cap_man": {"tall": 1.04, "sway": 0.6, "bounce": 0.8, "lean": -3.0, "swing": 0.7, "toes": 14.0, "wide": 0.0, "cycle": 1.26},
	"old_lady": {"tall": 0.90, "sway": 1.8, "bounce": 0.4, "lean": 9.0, "swing": 0.5, "toes": 8.0, "wide": 0.008, "cycle": 0.80},
	"vest_man": {"tall": 1.03, "sway": 1.2, "bounce": 1.4, "lean": -1.0, "swing": 1.3, "toes": 9.0, "wide": 0.0, "cycle": 1.34},
	"blonde_lady": {"tall": 0.99, "sway": 1.0, "bounce": 1.0, "lean": 0.0, "swing": 0.8, "toes": 3.0, "wide": 0.0, "cycle": 1.14},
	"blacksmith": {"tall": 1.09, "sway": 1.9, "bounce": 0.7, "lean": 2.0, "swing": 0.9, "toes": 15.0, "wide": 0.035, "cycle": 1.30},
	"scarf_lady": {"tall": 1.03, "sway": 1.1, "bounce": 1.0, "lean": 1.0, "swing": 1.0, "toes": 5.0, "wide": 0.0, "cycle": 1.26},
	"girl": {"tall": 0.64, "sway": 1.0, "bounce": 2.0, "lean": 2.0, "swing": 1.5, "toes": 3.0, "wide": 0.0, "cycle": 0.92},
	"headscarf_lady": {"tall": 0.98, "sway": 1.3, "bounce": 0.9, "lean": 2.0, "swing": 0.8, "toes": 5.0, "wide": 0.0, "cycle": 1.15},
}
## The hue of what they wear, for those whose clothes take a dye: the crowd repeats, but never in the same dress.
const CLOTH := {"farmer": Vector2(0.21, 0.09), "basket_lady": Vector2(0.58, 0.10), "old_man": Vector2(0.62, 0.10), "boy": Vector2(0.42, 0.11), "cap_man": Vector2(0.975, 0.040), "old_lady": Vector2(0.80, 0.12),
	"vest_man": Vector2(0.38, 0.14), "blonde_lady": Vector2(0.93, 0.055), "scarf_lady": Vector2(0.17, 0.07), "headscarf_lady": Vector2(0.45, 0.13)}
const DYES := [0.0, 0.40, -0.27, 0.58, 0.17]
const SHADES := [1.0, 0.95, 1.0, 0.9, 1.0]
const INSTEAD := {2: 6, 4: 13, 10: 0, 12: 5}      # who comes a second time in place of those it does not suit
const KINDS := 14                    # different people; the crowd repeats after that
const CHILDREN := [5, 12]

var mood := "watch"                  # watch, walk, chat, cheer, sweep, hoe, sit, play; in a raid: flee, hide, cower, return; at night: home, abed
var facing_spot := Vector3(0, 30, 0) # what they look at while they watch
var way: Curve3D                     # the road they walk
var along := 0.0
var aside := 0.0                     # to the left or right of the middle
var pace := 1.25
var game: Node

var _child := false
var _step := 0.0
var _owed := 0.0                    # time not yet shown
var _speed := 0.0
var _pause := 0.0
var _wave := 0.0
var _greeted := 0.0
var _idle := 0
var _idle_in := 0.0
var _holds := ""
var _refuge := Vector3.ZERO
var _scared_in := 0.0
var _before := {}                    # what they were doing when the bell rang, or night fell
var _model := ""
var _n := 0
var _late := 0.0                     # some go home early, some see the stars out
var _with: Node3D = null             # who they have stopped to talk to on the road
var _turn_in := 0.0                  # until the other one speaks
var _mine := false                   # their turn
var _answer := ""
var _alone_in := 5.0                 # until they feel like company again
var _glad := 0.0                     # they have seen something good
var _glad_in := 0.0
var _awe := 0.0                      # 0..1: he is moving
var _aside_now := 0.0                # out of somebody's way
var _rest := 0.0                     # leaning on the broom
var _rest_in := 8.0
var _chase := 0.0                    # a child after you: seconds left
var _chased := 20.0                  # until the next time
var _yawed := 0.0                    # how fast they are turning on the spot
var _was_turned := 0.0
var acting := {}                     # for "act": {pose, smile, brow, worry, speaking, up}
var stand_at := Vector3.ZERO         # before their own door (slice/owners.gd)
var hurry := 1.25                    # how fast they get there
var _carry: BoneAttachment3D
var _full := 0.0                     # how wide what they carry is, to either side; 0: nothing

func be(n: int, holds := "", again := n / KINDS) -> void:
	_n = n
	var k := n % KINDS
	if again > 0 and INSTEAD.has(k):
		k = INSTEAD[k]
		again += 2
	var look_: Dictionary = LOOKS[k].duplicate()
	if holds != "":
		look_.holds = holds
	look_.cloth = CLOTH.get(look_.model, Vector2.ZERO)
	look_.dye = DYES[again % DYES.size()]
	look_.shade = SHADES[again % SHADES.size()]
	build(look_, "folk%d%s" % [k, holds])
	_model = look_.get("model", "")
	_child = look_.get("child", false)
	_holds = look_.get("holds", "")
	_step = n * 1.37
	_late = fmod(n * 0.618, 1.0)
	_alone_in = 4.0 + fmod(n * 3.7, 12.0)
	_rest_in = 3.0 + fmod(n * 2.3, 7.0)
	gait = WAYS.get(_model, gait)
	pace = (2.6 if _child else 0.75 if look_.get("old", false) else gait.cycle) * (0.94 + 0.012 * (n % 11))
	scale = Vector3.ONE * gait.get("tall", 1.0) * (1.0 - 0.025 * (again % 3))
	Quality.plant(body, 0.0, 105.0)

## In both arms, held out before them. Nothing: it is given away.
func bring(thing: Node3D, half := 0.0) -> void:
	if _carry == null:
		_carry = grip("Chest")
	for old in _carry.get_children():
		old.queue_free()
	_full = half if thing != null else 0.0
	if thing != null:
		var hold := Node3D.new()
		hold.position = Vector3(0, -0.245, 0.315 + 0.12 * maxf(_look.get("girth", 1.0) - 1.0, 0.0))
		hold.add_child(thing)
		_carry.add_child(hold)

func say_to_you(line: String) -> void:
	_saying = maxf(_saying, game.bubble.tell(self, line))

func talk(seconds: float) -> void:
	_saying = seconds

## When you speak to them, in a voice of their own.
func grunt() -> void:
	var own := 0.93 + fposmod(_n * 0.37, 1.0) * 0.14
	if _child:
		game.sfx.grunt("child", own * 1.12)
	elif "lady" in _model:
		game.sfx.grunt("woman", own * (0.9 if _model == "old_lady" else 1.0))
	else:
		game.sfx.grunt("man", own * (0.92 if _model == "old_man" else 1.0))

func hush() -> void:
	game.bubble.hush(self)
	_saying = 0.0

func farewell(line: String) -> void:
	say_to_you(line)
	_wave = 2.0

## The bell: run for a door, or duck where they stand if it is too far.
func flee(door: Vector3, after: float) -> void:
	if mood == "abed":                   # let them sleep
		return
	_with = null
	_chase = 0.0
	if mood == "home":
		mood = _before.mood
	if _before.is_empty():
		_before = {"mood": mood, "at": global_position, "turn": global_rotation.y}
	_refuge = door
	_scared_in = after
	mood = "flee" if global_position.distance_to(door) < 32.0 else "cower"

func calm() -> void:
	if _before.is_empty() or mood in ["home", "abed"]:
		return
	visible = true
	mood = "return"
	if game != null and game.player.global_position.distance_to(global_position) > 110.0:
		_resume()                            # nobody is looking, and far away nobody walks

func _resume() -> void:
	mood = _before.mood
	if mood == "walk":
		global_position = way.sample_baked(along)
	elif mood != "play":
		global_position = _before.at
		global_rotation.y = _before.turn
	_before = {}

## Straight to a place. True when there.
func _run_to(spot: Vector3, speed: float, delta: float) -> bool:
	var to := (spot - global_position) * Vector3(1, 0, 1)
	_speed = move_toward(_speed, speed, delta * 6.0)
	if to.length() < 0.25 + _speed * delta:
		_speed = 0.0
		return true
	global_position += to.normalized() * _speed * delta
	_turn_to(spot, delta)
	return false

func _bolt(delta: float) -> void:
	if mood == "home":
		if _run_to(_refuge, absf(pace) if not _child else 1.6, delta):
			mood = "abed"
			visible = false
	elif mood == "abed":
		_speed = 0.0
	elif mood == "flee":
		_scared_in -= delta
		if _scared_in <= 0.0 and _run_to(_refuge, 3.9, delta):
			mood = "hide"
			visible = false                      # and the door shuts
	elif mood == "cower":
		_speed = 0.0
	elif mood == "return":
		var back: Vector3 = _before.at
		if _before.mood == "walk":
			back = way.sample_baked(along)
		if _run_to(back, 1.4, delta):
			_resume()

## One of his parts is clean: whoever can see it lets you know.
func rejoice(after: float) -> void:
	_glad_in = after

## To bed when it is dark, and out again in the morning.
func _keep_hours() -> void:
	if game == null or game.get("day") == null or mood in ["act", "cheer", "watch", "flee", "hide", "cower", "return", "owner"]:
		return
	var dark: float = game.day.night
	if mood == "abed":
		if dark < 0.55 - _late * 0.4:
			visible = true
			mood = "return"
	elif mood != "home" and dark > 0.45 + _late * 0.4 and not (mood == "walk" and _n % 4 == 0):      # a few like the stars
		if _before.is_empty():
			_before = {"mood": mood, "at": global_position, "turn": global_rotation.y}
		_with = null
		_chase = 0.0
		_refuge = game.raid._door(global_position)
		mood = "home"
		if global_position.distance_to(game.player.global_position) > 60.0:
			global_position = _refuge            # nobody saw them go
			mood = "abed"
			visible = false

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if not visible and mood in ["cheer", "watch", "cower"]:      # called out of bed for something
		visible = true
		if not _before.is_empty():
			global_position = _before.at
			_before = {}
	var off := camera.global_position.distance_squared_to(global_position)
	if off > 135.0 * 135.0:
		if mood in ["home", "abed", "walk", "chat", "sit", "sweep", "hoe", "play"] and randf() < 0.02:
			_keep_hours()
			if mood == "return":
				_resume()
		return
	# those far off or behind you need not move at every picture
	_owed += delta
	if not mood in ["flee", "hide", "cower", "return"]:
		var gap := 0.08 if not camera.is_position_in_frustum(global_position + Vector3.UP) else 0.05 if off > 40.0 * 40.0 else 0.03 if off > 18.0 * 18.0 else 0.0
		if _owed < gap:
			return
	delta = minf(_owed, 0.12)
	_owed = 0.0
	_keep_hours()
	_greeted -= delta
	_wave = maxf(_wave - delta, 0.0)
	_alone_in -= delta
	var busy := mood in ["cheer", "flee", "hide", "cower", "return", "home", "abed", "owner", "act"]
	var you: Vector3 = game.player.global_position - global_position if game != null and game.player != null else Vector3(0, 0, 99)
	var gone := Vector2(you.x, you.z).length()
	var near := gone < 5.0 and absf(you.y) < 3.0
	if near and _greeted <= 0.0 and not busy and _with == null and not (mood == "play" and _chase <= 0.0) and (mood != "chat" or gone < 3.0):
		_greet()
	_see(delta, busy)
	if mood == "walk":
		_walk(delta)
	elif mood in ["flee", "hide", "cower", "return", "home", "abed"]:
		_bolt(delta)
		if not visible:
			return
	elif mood == "play":
		_play(delta, gone, absf(you.y))
	elif mood in ["owner", "act"] and _speed + global_position.distance_to(stand_at) > 0.3:
		_run_to(stand_at, hurry, delta)
	if mood == "chat" or _with != null:
		_converse(delta, off)
	var spot := facing_spot
	var greeting := near and not mood in ["play", "flee", "cower", "home", "return"] and (_wave > 0.0 or speaks() and mood != "chat" or mood == "walk" and _speed < 0.1 and _with == null)
	greeting = greeting or _chase > 0.0 and _speed < 0.1 or mood == "owner" and gone < 26.0
	if _with != null:
		spot = _with.at("Head")
	elif greeting:
		spot = game.player.camera.global_position
	elif _awe > 0.3 or _glad > 0.0:
		spot = _his_side()
	var still := _speed < 0.1 and not mood in ["sit", "cower"]
	if mood == "watch" or mood == "chat" or mood in ["owner", "act"] and still or still and (greeting or _with != null or (_awe > 0.3 or _glad > 0.0) and not mood in ["sweep", "hoe"]):
		_turn_to(spot, delta)
	_yawed = lerpf(_yawed, absf(angle_difference(_was_turned, rotation.y)) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_was_turned = rotation.y
	if off < 70.0 * 70.0 or _speed > 0.0:
		_pose(spot, greeting or _with != null or _awe > 0.3 or _glad > 0.0, delta)

func _his_side() -> Vector3:
	if game != null and game.turning >= 0:
		return game.hand.centre(game.turning)
	return Vector3(0, 9, 0)

## A word for whoever comes by.
func _greet() -> void:
	_wave = 2.0
	_greeted = randf_range(28.0, 45.0)
	var long: float = game.bubble.tell(self, Gossip.hello(_model, _child, game)) if game.get("bubble") != null else 0.0
	_pause = maxf(_pause, 2.8 + long)
	_rest = maxf(_rest, 2.5 + long)                # work can wait
	_saying = long

var _saying := 0.0                   # seconds of talk left

func speaks() -> bool:
	return _saying > 0.0

## What goes on with him over there.
func _see(delta: float, busy: bool) -> void:
	_saying = maxf(_saying - delta, 0.0)
	_glad = maxf(_glad - delta, 0.0)
	var moving: bool = game != null and game.get("turning") != null and game.turning >= 0 and not busy
	if moving and _awe <= 0.0 and randf() < 0.3:
		_say(Gossip.AWED)
	_awe = move_toward(_awe, 1.0 if moving else 0.0, delta * (0.6 + _late))
	if _awe > 0.3 and mood == "walk":
		_pause = maxf(_pause, 0.6)
	if _glad_in > 0.0:
		_glad_in -= delta
		if _glad_in <= 0.0 and not busy:
			_glad = 3.0 + _late * 1.5
			_pause = maxf(_pause, _glad)
			if randf() < 0.4:
				_say(Gossip.GLAD)

func _say(lines: Array) -> void:
	if game != null and game.get("bubble") != null:
		_saying = maxf(_saying, game.bubble.tell(self, Gossip.pick(lines)))

## Two who stand together take turns.
func _converse(delta: float, off: float) -> void:
	if _with == null and _friend == null:
		_partner()
	_turn_in -= delta
	if _turn_in > 0.0 or not _mine:
		return
	var other := _with if _with != null else _partner()
	if other == null:
		return
	var long := randf_range(1.8, 3.6)
	if off < 12.0 * 12.0 and _saying <= 0.0 and other._saying <= 0.0 and _greeted < 40.0:
		var line := _answer
		if line == "" and randf() < 0.6:
			var pair: Array = Gossip.TALKS[randi() % Gossip.TALKS.size()]
			line = pair[0]
			other._answer = pair[1]
		if line != "":
			_answer = ""
			var up: float = game.bubble.tell(self, line)
			long = maxf(long, up)
			if up <= 0.0:
				other._answer = ""
	_saying = long
	_mine = false
	other._mine = true
	other._turn_in = long + randf_range(0.1, 0.5)

var _friend: Node3D = null

## For those who only ever stand and chat: the one across from them.
func _partner() -> Node3D:
	if _friend == null and game != null:
		for one: Node3D in game.scenery.town.folk:
			if one != self and one.mood == "chat" and one.global_position.distance_to(global_position) < 2.0:
				_friend = one
				one._friend = self
				one._mine = false
				_mine = true
	return _friend if _friend != null and _friend.mood == "chat" else null

func _part() -> void:
	if _with != null:
		var other := _with
		_with = null
		_wave = 1.4
		_alone_in = randf_range(35.0, 70.0)
		_pause = 0.5 + _late * 0.6
		if other._with == self:
			other._part()

## Somebody comes the other way: a word, now and then.
func _meet() -> void:
	if _alone_in > 0.0 or _with != null or _wave > 0.0 or _awe > 0.0:
		return
	_alone_in = 0.7
	for one: Node3D in game.scenery.town.folk if game != null else []:
		if one == self or one.mood != "walk" or one._with != null or one._alone_in > 1.0 or one._awe > 0.0 or one.global_position.distance_squared_to(global_position) > 2.3 * 2.3:
			continue
		var long := randf_range(9.0, 17.0)
		for pair: Array in [[self, one], [one, self]]:
			pair[0]._with = pair[1]
			pair[0]._pause = long
			pair[0]._answer = ""
			pair[0]._wave = 0.0
		_mine = true
		_turn_in = 0.8
		one._mine = false
		return

func _walk(delta: float) -> void:
	_pause -= delta
	if _with != null and (_pause <= 0.0 or _with.mood != "walk"):
		_part()
	_speed = move_toward(_speed, 0.0 if _pause > 0.0 else absf(pace), delta * 2.4)
	if _speed <= 0.0:
		return
	_meet()
	var long := way.get_baked_length()
	along += signf(pace) * _speed * delta
	if along < 1.0 or along > long - 1.0:
		along = clampf(along, 1.0, long - 1.0)
		pace = -pace
		_pause = randf_range(2.0, 6.0)
	elif randf() < delta * 0.03:             # stops to look at him
		_pause = randf_range(2.0, 7.0)
	var ahead := way.sample_baked(clampf(along + signf(pace) * 0.6, 0.0, long)) - way.sample_baked(along)
	ahead.y = 0.0
	if ahead.length() < 0.01:
		return
	ahead = ahead.normalized()
	var right := ahead.cross(Vector3.UP)
	# round you, on whichever side is nearer, not through you
	var dodge := 0.0
	if game != null and game.player != null:
		var you: Vector3 = game.player.global_position - global_position
		var before := you.dot(ahead)
		var side := you.dot(right)
		if absf(you.y) < 2.0 and before > -0.4 and before < 2.6 and absf(side) < 1.0:
			dodge = -1.1 if side + _aside_now >= 0.0 else 1.1
			if before > 0.0 and before < 0.75 and absf(side) < 0.6:
				_speed = minf(_speed, 0.3)
	_aside_now = move_toward(_aside_now, dodge, delta * 1.3)
	var want_ := way.sample_baked(along) + right * (absf(aside) + _aside_now)
	position = position.lerp(want_, 1.0 - exp(-6.0 * delta)) if position.distance_to(want_) < 4.0 else want_
	if _wave <= 0.0:
		_turn_to(global_position + ahead * 5.0, delta)

## Children: round and round for no reason, till you come by. Then they want to know everything.
func _play(delta: float, gone: float, high: float) -> void:
	_chased -= delta
	if _chase <= 0.0:
		if _chased <= 0.0 and gone < 9.0 and high < 2.0 and game != null and _awe <= 0.0:
			_chase = 9.0
			_greeted = minf(_greeted, 0.0)
		else:
			_speed = move_toward(_speed, (0.0 if _awe > 0.3 or _glad > 0.0 else 2.7) * (0.85 + 0.25 * sin(_time * 0.9 + _late * 6.0)), delta * 5.0)
			along += _speed / 2.3 * delta * signf(pace)
			var spot := facing_spot + Vector3(cos(along), 0, sin(along)) * (2.3 + sin(along * 3.0) * 0.4)
			if Vector2(position.x - spot.x, position.z - spot.z).length() > 0.5:
				_run_to(get_parent().to_global(spot), 3.4, delta)      # back to the game
			elif _speed > 0.05:
				position = spot
				rotation.y = lerp_angle(rotation.y, -along + (0.0 if pace > 0.0 else PI), 1.0 - exp(-9.0 * delta))
			return
	_chase -= delta
	if _chase <= 0.0 or gone > 14.0:
		_chase = 0.0
		_chased = randf_range(50.0, 90.0)
		return
	if gone > 2.1 + _late * 0.7:
		var to: Vector3 = game.player.global_position
		to.y = global_position.y
		_run_to(to, 3.0, delta)
	else:
		_speed = move_toward(_speed, 0.0, delta * 12.0)

func _turn_to(spot: Vector3, delta: float) -> void:
	var to := spot - global_position
	if Vector2(to.x, to.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))

func _pose(spot: Vector3, greeting: bool, delta: float) -> void:
	var cycle := lerpf(0.95 if _child else gait.cycle, 2.5, smoothstep(1.7, 3.2, _speed / scale.y))
	_step += _speed * delta * TAU / (cycle * scale.y)
	rest(delta)
	speaking = 0.0
	var up := Vector3.ZERO
	var stride := clampf(_speed / 0.55, 0.0, 1.0)
	var shuffle := smoothstep(0.7, 2.2, _yawed)
	if stride > 0.0:
		walk(_step, stride, cycle)
		want.Chest.x += clampf((absf(pace) - _speed) * 2.0, 0.0, 3.0) * stride
	elif shuffle > 0.05 and mood != "sit":           # turning on the spot takes little steps too
		_step += delta * 8.0
		walk(_step, shuffle * 0.55, 0.45)
		_going[1] = shuffle * 0.55
	var t := _time
	match mood:
		"chat":
			_talking(t)
		"act":
			add(acting.get("pose", {}))
			smile = acting.get("smile", 0.0)
			brow = acting.get("brow", 0.0)
			worry = acting.get("worry", 0.0)
			speaking = acting.get("speaking", 0.0)
			up += acting.get("up", Vector3.ZERO)
		"cheer":
			var hop := absf(sin(t * 5.0))
			up.y += hop * 0.13
			add({"ArmR": Vector3(-18, 0, -138 - sin(t * 9.0) * 14), "ForeR": Vector3(0, 0, -20 - sin(t * 9.0) * 20), "ArmL": Vector3(-18, 0, 138 + sin(t * 8.0) * 14), "ForeL": Vector3(0, 0, 20 + sin(t * 8.0) * 20),
				"ThighR": Vector3(-20 + hop * 18, 0, 0), "ShinR": Vector3(34 - hop * 30, 0, 0), "ThighL": Vector3(-20 + hop * 18, 0, 0), "ShinL": Vector3(34 - hop * 30, 0, 0), "Head": Vector3(-10, 0, 0)})
			speaking = 0.8
			smile = 1.0
			brow = 0.7
		"sweep", "hoe":
			_rest_in -= delta
			if _rest_in <= 0.0:
				_rest_in = randf_range(14.0, 24.0)
				_rest = randf_range(4.0, 6.5)
			_rest = maxf(_rest - delta, 0.0)
			var easy := smoothstep(0.0, 0.7, _rest) if _awe < 0.3 and _glad <= 0.0 else 1.0
			_beat += delta * (2.6 if mood == "sweep" else 2.1) * (1.0 - easy)
			var s := sin(_beat + 0.35 * sin(_beat))          # quick out, slow back
			var work := {"Chest": Vector3(14 + (s * 9.0 if mood == "hoe" else 0.0), s * (15.0 if mood == "sweep" else 3.0), 0), "Spine": Vector3(9 + (s * 4.0 if mood == "hoe" else 0.0), s * 4.0, 0), "Hips": Vector3(0, -s * 6.0 if mood == "sweep" else 0.0, s * 1.5), "Head": Vector3(12, -s * 8.0, 0)}
			add(work, 1.0 - easy)
			_raised += Vector3(s * 0.03 if mood == "sweep" else 0.0, -0.05 - s * 0.012, 0.0) * (1.0 - easy)
			gait = _braced
			want.ArmR = Vector3(-40 - s * 9.0, 0, -4)
			want.ForeR = Vector3(-38 + s * 9.0, 0, 0)
			want.HandR = Vector3(55, 0, s * 16.0 if mood == "sweep" else 0.0)
			want.ArmL = Vector3(-52 - s * 7.0, 0, -14)
			want.ForeL = Vector3(-46, -38, 0)
			if easy > 0.0:                           # leans on it, and wipes the brow
				var wipe := smoothstep(0.5, 1.0, _rest) * smoothstep(3.4, 2.6, _rest)
				want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-34, 0, -6), easy)
				want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-52, 0, 0), easy)
				want.HandR = (want.HandR as Vector3).lerp(Vector3(62, 0, 0), easy)
				want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-16, 0, 8), easy).lerp(Vector3(-92, 0, -22), wipe)
				want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-22, 0, 0), easy).lerp(Vector3(-104 + sin(t * 5.0) * 7.0, -30, 0), wipe)
				want.Head += Vector3(6.0 * wipe, 0, 0)
				tired = 0.35 * wipe
				smile = 0.4 * easy
		"flee":                                  # arms over the head, going as fast as they can
			if stride > 0.0:
				add({"Spine": Vector3(10, 0, 0), "Chest": Vector3(8, 0, 0)})
				want.ArmR = Vector3(-24, 0, -138 + sin(_step) * 9.0)
				want.ForeR = Vector3(-8, 0, -72)
				want.ArmL = Vector3(-24, 0, 138 + sin(_step) * 9.0)
				want.ForeL = Vector3(-8, 0, 72)
				speaking = 1.0
				brow = 0.8
				worry = 1.0
				smile = -0.8
			else:                                    # a moment to see what the bell is about
				want.Head.x -= 22.0
				speaking = 0.6
				brow = 1.0
				worry = 0.8
		"cower":
			up += Vector3(0, -0.425, 0)
			worry = 1.0
			smile = -1.0
			tired = 0.7
			var shiver := sin(t * 31.0) * 1.2
			add({"ThighR": Vector3(-78, 0, 0), "ShinR": Vector3(118, 0, 0), "FootR": Vector3(-34, 0, 0), "ThighL": Vector3(-70, 0, 0), "ShinL": Vector3(112, 0, 0), "FootL": Vector3(-36, 0, 0), "Spine": Vector3(24, 0, 0), "Chest": Vector3(22 + shiver, 0, 0), "Head": Vector3(16, 0, shiver)})
			want.ArmR = Vector3(-118, 0, -14)
			want.ForeR = Vector3(-86, 34, 0)
			want.ArmL = Vector3(-118, 0, 14)
			want.ForeL = Vector3(-86, -34, 0)
		"sit":
			up += Vector3(0, -0.40, -0.02)
			add({"ThighR": Vector3(-88, 8, 0), "ShinR": Vector3(84, 0, 0), "ThighL": Vector3(-86, -8, 0), "ShinL": Vector3(80 + sin(t * 1.1) * 4, 0, 0), "Spine": Vector3(5, 0, 0)})
			want.ArmR = Vector3(-26, 0, 4)
			want.ForeR = Vector3(-46, 26, 0)
			want.ArmL = Vector3(-26, 0, -4)
			want.ForeL = Vector3(-46, -26, 0)
			smile = 0.35
			var nod := smoothstep(0.35, 0.75, sin(t * 0.13 + _late * 6.0)) if not greeting and _awe <= 0.0 else 0.0
			tired = nod                              # drops off in the sun, and starts awake
			var sink := nod * (0.75 + 0.25 * sin(t * 1.1))
			want.Head += Vector3(24.0 * sink, 0, 6.0 * sink)
			want.Chest.x += 6.0 * sink
			var lean := smoothstep(0.3, 0.7, sin(t * 0.21 + 2.0)) * (1.0 - nod)      # elbows on the knees
			add({"Spine": Vector3(12, 0, 0), "Chest": Vector3(12, 0, 0), "Head": Vector3(-18, 0, 0), "ArmR": Vector3(-14, 0, 0), "ArmL": Vector3(-14, 0, 0), "ForeR": Vector3(-14, 8, 0), "ForeL": Vector3(-14, -8, 0)}, lean)
		_:
			if _with != null and stride < 0.2:
				_talking(t)
			elif stride <= 0.0 and _awe < 0.3 and _glad <= 0.0:
				_fidget(t, delta)
	if mood == "walk" and stride > 0.5:
		smile = maxf(smile, 0.25)
	if _awe > 0.0 and not mood in ["cheer", "flee", "cower"]:      # he moves
		brow = lerpf(brow, 1.0, _awe)
		speaking = maxf(speaking, 0.45 * smoothstep(0.5, 1.0, _awe))
		if stride < 0.1 and not mood in ["sit", "sweep", "hoe"]:
			var f := smoothstep(0.3, 0.8, _awe)
			add({"Spine": Vector3(-5, 0, 0), "Chest": Vector3(-7, 0, 0), "Head": Vector3(-8, 0, 0)}, f)
			match _n % 3:
				0:                                       # shades the eyes
					want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-96, 0, 10), f)
					want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-102, 34, 0), f)
				1:                                       # hands to the cheeks
					want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-54, 0, -6), f)
					want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-128, 22, 0), f)
					want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-54, 0, 6), f)
					want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-128, -22, 0), f)
				2:                                       # points
					want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-84 + sin(t * 5.0) * 4.0, 0, -8), f)
					want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-8, 0, 0), f)
	if _glad > 0.0 and mood != "cheer":
		var f := smoothstep(0.0, 0.4, _glad)
		smile = 1.0
		brow = 0.6
		speaking = 0.6
		if mood != "sit" and _n % 2 == 0:                # up go the arms
			up.y += absf(sin(t * 7.0)) * 0.07 * f
			want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-18, 0, -138 - sin(t * 9.0) * 12.0), f)
			want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-18, 0, 138 + sin(t * 8.0) * 12.0), f)
		else:                                            # or claps
			var clap := absf(sin(t * 9.0))
			want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-56, 0, -2), f)
			want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-62, 12 + clap * 26, 0), f)
			want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-56, 0, 2), f)
			want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-62, -12 - clap * 26, 0), f)
	if speaks() and _awe < 0.3 and _glad <= 0.0:     # to you
		speaking = 1.0
		smile = maxf(smile, 0.55)
		brow = maxf(brow, 0.25 + 0.3 * sin(t * 1.9))
		if _wave <= 0.0 and mood != "sit" and mood != "chat" and _with == null:
			_hands(t, 0.8)
	elif greeting:
		smile = maxf(smile, 0.6)
		brow = maxf(brow, 0.3)
	if _chase > 0.0 and stride < 0.1:                # a child cannot stand still
		up.y += absf(sin(t * 6.0)) * 0.10
		smile = 1.0
		brow = 0.8
	match _holds:                                # full hands stay down
		"basket":
			want.ArmL = Vector3(want.Chest.x * -1.0 + sin(_step) * 5.0 * stride, 0, 17)
			want.ForeL = Vector3(-10, 0, -4)
		"stick":
			want.ArmR = Vector3(-16 + sin(_step) * 14.0 * stride, 0, -11)
			want.ForeR = Vector3(-24, 0, 0)
			want.HandR = Vector3(34 - sin(_step) * 6.0 * stride, 0, 0)
	if _wave > 0.0 and not _holds in ["stick", "broom", "hoe"]:
		var f := smoothstep(0.0, 0.35, minf(_wave, 2.0 - _wave))
		want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-12, 0, -128), f)
		want.ForeR = (want.ForeR as Vector3).lerp(Vector3(0, 0, -30 - sin(t * 11.0) * 24), f)
		want.HandR = (want.HandR as Vector3).lerp(Vector3(0, -80, 0), f)
		want.Head.z += 5.0 * f
	if _full > 0.0:                              # both arms round it, and hardly able to wait
		_wave = 0.0
		var bob := maxf(sin(t * 7.0), 0.0) * smoothstep(0.1, 0.6, sin(t * 0.9)) if not speaks() else 0.0
		up.y += bob * 0.045 * (1.0 - stride)
		add({"Chest": Vector3(-4, 0, 0)})
		var inward := lerpf(26.0, 4.0, smoothstep(0.05, 0.16, _full))
		want.ArmR = Vector3(-26, 0, -6)
		want.ForeR = Vector3(-66 - bob * 5.0, inward, 0)
		want.HandR = Vector3(0, -60, 0)
		want.ArmL = Vector3(-26, 0, 6)
		want.ForeL = Vector3(-66 - bob * 5.0, -inward, 0)
		want.HandL = Vector3(0, 60, 0)
		smile = 1.0
		brow = 0.5
	if mood == "play":
		add({"Spine": Vector3(8, 0, 0), "ForeR": Vector3(-50, 0, 0), "ForeL": Vector3(-50, 0, 0)})
		speaking = 0.5
	if mood == "act":
		if acting.has("look"):
			look(acting.look, 0.9)
	elif greeting or mood in ["watch", "cheer"] or mood == "chat" and _awe < 0.3:
		look(spot, 1.0 if greeting else 0.8)
	lift(up)
	settle(delta)

const _braced := {"sway": 1.0, "bounce": 1.0, "lean": 0.0, "swing": 1.0, "toes": 14.0, "wide": 0.05, "cycle": 1.2}
var _beat := 0.0

## Talks with the hands: a different thing each sentence.
func _hands(t: float, much: float) -> void:
	var which := int(t * 0.55 + _late * 9.0) % 4
	var u := smoothstep(0.0, 0.18, fposmod(t * 0.55 + _late * 9.0, 1.0)) * smoothstep(1.0, 0.85, fposmod(t * 0.55 + _late * 9.0, 1.0)) * much
	var beat := sin(t * 8.0) * 0.6 + sin(t * 13.1) * 0.4
	var free := _holds == ""
	match which:
		0:                                           # open hands: that is how it is
			add({"ArmR": Vector3(-24, 0, -14), "ForeR": Vector3(-56 + beat * 8.0, -14, 0), "HandR": Vector3(0, -70, 0)}, u)
			if free:
				add({"ArmL": Vector3(-24, 0, 14), "ForeL": Vector3(-56 + beat * 6.0, 14, 0), "HandL": Vector3(0, 70, 0), "Neck": Vector3(0, 0, 4)}, u)
		1:                                           # this big
			add({"ArmR": Vector3(-46, 0, -26 - beat * 5.0), "ForeR": Vector3(-36, 20, 0)}, u)
			if free:
				add({"ArmL": Vector3(-46, 0, 26 + beat * 5.0), "ForeL": Vector3(-36, -20, 0)}, u)
			brow += 0.5 * u
		2:                                           # one finger's worth of advice
			add({"ArmR": Vector3(-38, 0, 0), "ForeR": Vector3(-82 + beat * 12.0, 8, 0), "Chest": Vector3(4, 0, 0)}, u)
		3:                                           # over there, him
			add({"ArmR": Vector3(-30, 0, -44), "ForeR": Vector3(-24 + beat * 5.0, 0, 0), "Chest": Vector3(0, -8, 0)}, u)
	add({"Head": Vector3(beat * 3.0, sin(t * 1.7) * 4.0, sin(t * 1.3) * 4.0), "Chest": Vector3(beat, sin(t * 1.1) * 4.0, 0)}, much)

## One of two: says something, or listens and nods.
func _talking(t: float) -> void:
	if speaks():
		speaking = 1.0
		smile = 0.3
		brow = 0.2 + 0.4 * sin(t * 1.3)
		_hands(t, 1.0)
		return
	smile = 0.35 + 0.4 * smoothstep(0.2, 0.8, sin(t * 0.7))
	brow = 0.5 * smoothstep(0.3, 0.9, sin(t * 0.9 + 1.0))
	var nods := maxf(sin(t * 5.5), 0.0) * smoothstep(0.2, 0.7, sin(t * 0.8))
	add({"Head": Vector3(nods * 9.0, 0, 5), "Chest": Vector3(2, 0, 0)})
	match (_n + int(t / 11.0)) % 3:
		0: add({"ArmR": Vector3(-14, 0, 14), "ForeR": Vector3(-68, 52, 0), "ArmL": Vector3(-14, 0, -14), "ForeL": Vector3(-62, -50, 0)})
		1: add({"ArmR": Vector3(8, 0, -30), "ForeR": Vector3(-20, 0, 78)})
		2: add({"ArmR": Vector3(24, 0, 12), "ForeR": Vector3(-10, 0, 30), "ArmL": Vector3(24, 0, -12), "ForeL": Vector3(-10, 0, -30)})

## Small things people do while they stand.
func _fidget(t: float, delta: float) -> void:
	_idle_in -= delta
	if _idle_in <= 0.0:
		_idle = randi() % 9
		_idle_long = randf_range(4.0, 8.0)
		_idle_in = _idle_long
	var u := smoothstep(0.0, 0.6, _idle_in) * smoothstep(_idle_long, _idle_long - 0.6, _idle_in)
	match _idle:
		0: add({"ArmR": Vector3(8, 0, -30), "ForeR": Vector3(-20, 0, 78), "ArmL": Vector3(8, 0, 30), "ForeL": Vector3(-20, 0, -78), "Chest": Vector3(-3, 0, 0)}, u)         # hands on hips
		1: add({"ArmR": Vector3(-30, 0, 6), "ForeR": Vector3(-118, 24, 0), "HandR": Vector3(-20, 0, 0), "ArmL": Vector3(-12, 0, -14), "ForeL": Vector3(-68, -58, 0), "Head": Vector3(4, 0, -5)}, u)   # a hand to the chin
		2: add({"ArmR": Vector3(24, 0, 12), "ForeR": Vector3(-10, 0, 30), "ArmL": Vector3(24, 0, -12), "ForeL": Vector3(-10, 0, -30)}, u)                                             # behind the back
		3, 4:                                        # has a good look round
			add({"Head": Vector3(-4, sin(t * 0.9) * 38.0, 0), "Neck": Vector3(0, sin(t * 0.9) * 12.0, 0), "Chest": Vector3(0, sin(t * 0.9 - 0.4) * 10.0, 0)}, u)
			brow = 0.3 * u
		5:                                           # stretches, and yawns
			var f := u * smoothstep(0.2, 0.9, sin(clampf((_idle_long - _idle_in) / 3.2, 0.0, 1.0) * PI))
			add({"ArmR": Vector3(-14, 0, -128), "ForeR": Vector3(-20, 0, -30), "Spine": Vector3(-6, 0, 0), "Chest": Vector3(-10, 0, 0), "Head": Vector3(-12, 0, 0)}, f)
			if _holds == "":
				add({"ArmL": Vector3(-14, 0, 128), "ForeL": Vector3(-20, 0, 30)}, f)
			_open = maxf(_open, 0.9 * f)
			tired = 0.9 * f
			brow = 0.6 * f
		6:                                           # scratches the head
			add({"ArmR": Vector3(-70, 0, -52), "ForeR": Vector3(-118 + sin(t * 13.0) * 7.0, 20, -20), "Head": Vector3(6, 6, -9)}, u)
			worry = 0.5 * u
		7:                                           # rocks on the heels
			_raised.y += maxf(sin(t * 2.6), 0.0) * 0.020 * u
			add({"Spine": Vector3(sin(t * 2.6) * 2.5, 0, 0), "ArmR": Vector3(22, 0, 10), "ArmL": Vector3(22, 0, -10)}, u)
			smile = 0.5 * u
		8:                                           # looks up at him, and sighs
			add({"Head": Vector3(-14, 0, 6), "Chest": Vector3(-4 + sin(t * 1.4) * 4.0, 0, 0), "ArmR": Vector3(-30, 0, 10), "ForeR": Vector3(-96, 44, 0)}, u)
			worry = 0.6 * u
			smile = 0.2 * u

var _idle_long := 6.0
