extends "res://slice/figure.gd"
## One of the townsfolk. They walk the road, stand and talk, work, sit, play,
## and stop to look when you come near.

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
const KINDS := 14                    # different people; the crowd repeats after that
const CHILDREN := [5, 12]

var mood := "watch"                  # watch, walk, chat, cheer, sweep, hoe, sit, play; in a raid: flee, hide, cower, return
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
var _before := {}                    # what they were doing when the bell rang

func be(n: int, holds := "") -> void:
	var look_: Dictionary = LOOKS[n % KINDS].duplicate()
	if holds != "":
		look_.holds = holds
	build(look_, "folk%d%s" % [n % KINDS, holds])
	_child = look_.get("child", false)
	_holds = look_.get("holds", "")
	_step = n * 1.37
	pace = (2.6 if _child else 0.8 if look_.get("old", false) else 1.25) * (0.9 + 0.02 * (n % 11))
	scale = Vector3.ONE * (0.66 if _child else 0.95 if look_.get("old", false) else 1.02) * (0.97 + 0.012 * (n % 6))
	Quality.plant(body, 0.0, 105.0)

## The bell: run for a door, or duck where they stand if it is too far.
func flee(door: Vector3, after: float) -> void:
	if _before.is_empty():
		_before = {"mood": mood, "at": global_position, "turn": global_rotation.y}
	_refuge = door
	_scared_in = after
	mood = "flee" if global_position.distance_to(door) < 32.0 else "cower"

func calm() -> void:
	if _before.is_empty():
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
	if mood == "flee":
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

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var off := camera.global_position.distance_squared_to(global_position)
	if off > 135.0 * 135.0:
		return
	# those far off or behind you need not move at every picture
	_owed += delta
	if not mood in ["flee", "hide", "cower", "return"]:
		var gap := 0.08 if not camera.is_position_in_frustum(global_position + Vector3.UP) else 0.03 if off > 30.0 * 30.0 else 0.0
		if _owed < gap:
			return
	delta = minf(_owed, 0.12)
	_owed = 0.0
	_greeted -= delta
	_wave = maxf(_wave - delta, 0.0)
	var you: Vector3 = game.player.global_position - global_position if game != null and game.player != null else Vector3(0, 0, 99)
	var near := Vector2(you.x, you.z).length() < 5.5 and absf(you.y) < 3.0
	if near and _greeted <= 0.0 and not mood in ["cheer", "play", "flee", "cower"]:
		_wave = 2.0
		_pause = maxf(_pause, 2.8)
		_greeted = 25.0
	if mood == "walk":
		_walk(delta)
	elif mood in ["flee", "hide", "cower", "return"]:
		_bolt(delta)
		if not visible:
			return
	elif mood == "play":                         # round and round, for no reason
		_speed = 2.7
		along += _speed / 2.3 * delta * signf(pace)
		position = facing_spot + Vector3(cos(along), 0, sin(along)) * (2.3 + sin(along * 3.0) * 0.4)
		rotation.y = -along + (0.0 if pace > 0.0 else PI)
	var spot := facing_spot
	var greeting := near and not mood in ["play", "flee", "cower"] and (_wave > 0.0 or mood == "walk" and _speed < 0.1)
	if greeting:
		spot = game.player.camera.global_position
	if mood == "watch" or mood == "chat" or greeting and mood != "sit":
		_turn_to(spot, delta)
	if off < 70.0 * 70.0 or _speed > 0.0:
		_pose(spot, greeting, delta)

func _walk(delta: float) -> void:
	_pause -= delta
	_speed = move_toward(_speed, 0.0 if _pause > 0.0 else absf(pace), delta * 3.0)
	if _speed <= 0.0:
		return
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
	var want_ := way.sample_baked(along) + ahead.cross(Vector3.UP) * absf(aside)
	position = position.lerp(want_, 1.0 - exp(-6.0 * delta)) if position.distance_to(want_) < 4.0 else want_
	if _wave <= 0.0:
		_turn_to(global_position + ahead * 5.0, delta)

func _turn_to(spot: Vector3, delta: float) -> void:
	var to := spot - global_position
	if Vector2(to.x, to.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))

func _pose(spot: Vector3, greeting: bool, delta: float) -> void:
	_step += _speed * delta * (4.6 if not _child else 5.4) / maxf(scale.y, 0.4)
	rest(delta)
	speaking = 0.0
	var up := Vector3.ZERO
	var stride := clampf(_speed / 1.25, 0.0, 1.3)
	if stride > 0.0:
		walk(_step, stride)
		up.y = absf(cos(_step)) * 0.028 * stride - 0.012 * stride
	var t := _time
	match mood:
		"chat":                                  # talking with their hands, in turns
			var turn := smoothstep(-0.1, 0.35, sin(t * 0.55))
			speaking = turn
			add({"ArmR": Vector3(-38 - sin(t * 3.7) * 10, 0, -8), "ForeR": Vector3(-52 + sin(t * 4.3) * 16, 22, 0), "HandR": Vector3(0, -45 + sin(t * 3.1) * 20, 0),
				"ArmL": Vector3(-22 - sin(t * 2.9) * 9, 0, 9), "ForeL": Vector3(-58 + sin(t * 3.3 + 1.0) * 14, -18, 0), "HandL": Vector3(0, 45, 0), "Chest": Vector3(3, sin(t * 1.9) * 5, 0), "Head": Vector3(sin(t * 2.6) * 5, 0, sin(t * 1.3) * 4)}, turn)
			add({"Head": Vector3(maxf(sin(t * 2.2), 0.0) * 9, 0, 5), "ArmR": Vector3(-14, 0, 14), "ForeR": Vector3(-68, 52, 0), "ArmL": Vector3(-14, 0, -14), "ForeL": Vector3(-62, -50, 0)}, 1.0 - turn)
		"cheer":
			var hop := absf(sin(t * 5.0))
			up.y += hop * 0.13
			add({"ArmR": Vector3(-18, 0, -138 - sin(t * 9.0) * 14), "ForeR": Vector3(0, 0, -20 - sin(t * 9.0) * 20), "ArmL": Vector3(-18, 0, 138 + sin(t * 8.0) * 14), "ForeL": Vector3(0, 0, 20 + sin(t * 8.0) * 20),
				"ThighR": Vector3(-20 + hop * 18, 0, 0), "ShinR": Vector3(34 - hop * 30, 0, 0), "ThighL": Vector3(-20 + hop * 18, 0, 0), "ShinL": Vector3(34 - hop * 30, 0, 0), "Head": Vector3(-10, 0, 0)})
			speaking = 0.8
		"sweep", "hoe":
			var s := sin(t * (2.6 if mood == "sweep" else 2.1))
			add({"Chest": Vector3(14 + (s * 7.0 if mood == "hoe" else 0.0), s * (13.0 if mood == "sweep" else 3.0), 0), "Spine": Vector3(9, 0, 0), "Head": Vector3(12, 0, 0)})
			want.ArmR = Vector3(-40 - s * 9.0, 0, -4)
			want.ForeR = Vector3(-38 + s * 9.0, 0, 0)
			want.HandR = Vector3(55, 0, s * 16.0 if mood == "sweep" else 0.0)
			want.ArmL = Vector3(-52 - s * 7.0, 0, -14)
			want.ForeL = Vector3(-46, -38, 0)
			add({"ThighL": Vector3(-14, 0, 0), "ShinL": Vector3(12, 0, 0), "ThighR": Vector3(8, 0, 0)})
		"flee":                                  # arms over the head, going as fast as they can
			if stride > 0.0:
				add({"Spine": Vector3(10, 0, 0), "Chest": Vector3(8, 0, 0)})
				want.ArmR = Vector3(-24, 0, -138 + sin(_step) * 9.0)
				want.ForeR = Vector3(-8, 0, -72)
				want.ArmL = Vector3(-24, 0, 138 + sin(_step) * 9.0)
				want.ForeL = Vector3(-8, 0, 72)
				speaking = 1.0
			else:                                    # a moment to see what the bell is about
				want.Head.x -= 22.0
				speaking = 0.6
		"cower":
			up += Vector3(0, -0.425, 0)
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
		_:
			if stride <= 0.0:                    # small things people do while they stand
				_idle_in -= delta
				if _idle_in <= 0.0:
					_idle = randi() % 4
					_idle_in = randf_range(4.0, 9.0)
				var u := smoothstep(0.0, 0.6, _idle_in) * smoothstep(9.5, 8.0, _idle_in)
				match _idle:
					0: add({"ArmR": Vector3(8, 0, -30), "ForeR": Vector3(-20, 0, 78), "ArmL": Vector3(8, 0, 30), "ForeL": Vector3(-20, 0, -78), "Chest": Vector3(-3, 0, 0)}, u)         # hands on hips
					1: add({"ArmR": Vector3(-30, 0, 6), "ForeR": Vector3(-118, 24, 0), "HandR": Vector3(-20, 0, 0), "ArmL": Vector3(-12, 0, -14), "ForeL": Vector3(-68, -58, 0), "Head": Vector3(4, 0, -5)}, u)   # a hand to the chin
					2: add({"ArmR": Vector3(24, 0, 12), "ForeR": Vector3(-10, 0, 30), "ArmL": Vector3(24, 0, -12), "ForeL": Vector3(-10, 0, -30)}, u)                                             # behind the back
					3: add({"Hips": Vector3(0, 0, 3), "ThighL": Vector3(-9, 0, 5), "ShinL": Vector3(14, 0, 0)}, u)                                                                          # weight on one leg
	match _holds:                                # full hands stay down
		"basket":
			want.ArmL = Vector3(want.Chest.x * -1.0 + sin(_step) * 5.0 * stride, 0, 17)
			want.ForeL = Vector3(-10, 0, -4)
		"stick":
			want.ArmR = Vector3(-16 + sin(_step) * 14.0 * stride, 0, -11)
			want.ForeR = Vector3(-24, 0, 0)
			want.HandR = Vector3(34 - sin(_step) * 6.0 * stride, 0, 0)
	if _wave > 0.0 and _holds != "stick":
		var f := smoothstep(0.0, 0.35, minf(_wave, 2.0 - _wave))
		want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-12, 0, -128), f)
		want.ForeR = (want.ForeR as Vector3).lerp(Vector3(0, 0, -30 - sin(t * 11.0) * 24), f)
		want.HandR = (want.HandR as Vector3).lerp(Vector3(0, -80, 0), f)
		want.Head.z += 5.0 * f
	if mood == "play":
		add({"Spine": Vector3(8, 0, 0), "ForeR": Vector3(-50, 0, 0), "ForeL": Vector3(-50, 0, 0)})
		speaking = 0.5
	if greeting or mood in ["watch", "chat", "cheer"]:
		look(spot, 1.0 if greeting else 0.8)
	lift(up)
	settle(delta)
