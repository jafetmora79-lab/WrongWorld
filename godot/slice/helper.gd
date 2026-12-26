extends Node
## Pip. When six families have thanked you a child with a broom comes running: can I help?
## From then on Pip sweeps the houses, one after another, as high as a broom reaches. The
## rest, and the last of every house, is for you; the moss is yours too.

const Folk := preload("res://slice/folk.gd")
const AFTER := 6                  # families
const NEAR := 60.0
const REACH := 2.6
const TOP := 1.35                 # as high as the broom goes
const STROKE := 1.5               # seconds to a sweep
const WIDE := 0.55
const LEAVE := 0.14               # Pip never finishes a house: this much stays for you
const ROOM := 0.75                # from the wall
const ASKS := ["It was you! You did all those houses! I have a broom too. Look!", "Can I help? I can only reach the low bits. But I am VERY good at low bits.", "Yes? YES! I am Pip. I will start right now. You do the high bits!"]
const TALKS := [
	["I found a beetle. He lives here now. Well, there. I swept around him."],
	["The high bits are for you. I tried with a chair. Mother said no."],
	["When he wakes up, do you think he will let me sit on his nose?"],
	["I am not tired. My broom is tired."],
	["Moss is just grass that is up to something."],
	["When I grow up I will be a cleaner. Or a dragon. Can you be both?"],
	["I counted. I have swept a hundred. I can only count to a hundred."],
]
const CALLS := ["Wait! Wait for me!", "Hey! Cleaner!", "I have a broom!"]

var game: Node
var mossy: Node
var hired := false
var pip: Folk
var swept := 0.0                  # units, ever
var _home := ""                   # the house Pip is at
var _way: Array = []              # corners still to turn
var _aim := Vector3.INF           # what the broom is on
var _stroke := 0.0
var _look_in := 0.0
var _call_in := 0.0
var _dust := CPUParticles3D.new()

func setup(owner_game: Node, owner_mossy: Node) -> void:
	game = owner_game
	mossy = owner_mossy
	var bit := BoxMesh.new()
	bit.size = Vector3(0.05, 0.03, 0.04)
	_dust.mesh = bit
	_dust.material_override = game.scenery._mat(Color("6f9a3d"), 0.9)
	_dust.amount = 14
	_dust.lifetime = 0.7
	_dust.one_shot = true
	_dust.explosiveness = 0.85
	_dust.emitting = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.25
	_dust.direction = Vector3.UP
	_dust.spread = 60.0
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 2.4
	add_child(_dust)

func due() -> bool:
	return mossy._families() >= AFTER and mossy.owners.waiting.is_empty()

func _come(at: Vector3) -> void:
	pip = Folk.new()
	pip.game = game
	pip.be(5, "broom", 3)
	pip.mood = "owner"
	pip.hurry = 2.4
	pip.stand_at = at
	game.scenery.town.add_child(pip)
	pip.global_position = at
	game.scenery.town.folk.append(pip)

func _go() -> void:
	game.scenery.town.folk.erase(pip)
	pip.queue_free()
	pip = null
	_home = ""
	_way.clear()
	_aim = Vector3.INF

func at_hand() -> bool:
	if pip == null or not pip.visible or not pip.mood in ["owner", "sweep"] or not hired and not due():
		return false
	var to: Vector3 = pip.global_position - game.player.global_position
	return Vector2(to.x, to.z).length() < REACH and absf(to.y) < 2.0

func talk() -> void:
	pip.hush()
	_rest()
	if hired:
		game.speech.talk(TALKS[randi() % TALKS.size()], Callable(), pip, "Pip")
	else:
		game.speech.talk(ASKS, _hire, pip, "Pip")

func _hire() -> void:
	hired = true
	pip.farewell("Low bits first!")
	game.sfx.play("buy", 1.4)
	game.say("Pip will sweep the houses, as high as a broom reaches.", 5.0)
	game.save_game()

func _rest() -> void:
	pip.mood = "owner"
	pip.stand_at = pip.global_position
	_way.clear()
	_aim = Vector3.INF
	_stroke = -2.5

func update(delta: float) -> void:
	_look_in -= delta
	_call_in -= delta
	var you: Vector3 = game.player.global_position
	if pip == null:
		if _look_in > 0.0 or game.raid.active or game.day.night > 0.4 or not (hired or due()):
			return
		_look_in = 1.0
		if hired:
			_next_house(true)
		else:
			var door: Vector3 = game.raid._door(you)
			if door != Vector3.INF and door.distance_to(you) < 34.0 and door.distance_to(you) > 5.0 and you.y < 4.0:
				_come(door)
		return
	if game.raid.active or pip.mood not in ["owner", "sweep"]:
		return                                   # hiding, or in bed
	if pip.global_position.distance_to(you) > NEAR + 25.0:
		_go()
		return
	if game.speech.on and game.speech._who == pip:
		return
	if not hired:
		if not due():
			_go()
			return
		var to := (you - pip.global_position) * Vector3(1, 0, 1)
		if to.length() > 1.9 and _look_in <= 0.0:
			_look_in = 0.4
			_walk_to(you - to.normalized() * 1.5)
		if _call_in <= 0.0 and to.length() < 14.0 and to.length() > REACH and not game.engaged():
			_call_in = 9.0
			pip.say_to_you(CALLS[randi() % CALLS.size()])
		_step()
		return
	_work(delta)

# ---------- sweeping ----------

func _work(delta: float) -> void:
	if _home == "" or mossy.clean(_home):
		if _look_in <= 0.0:
			_look_in = 1.5
			_next_house(false)
		return
	if not _step():
		return
	if _aim == Vector3.INF:
		_stroke += delta
		if _stroke >= 0.0:
			_stroke = 0.0
			_choose()
		return
	pip.mood = "sweep"
	var to := _aim - pip.global_position
	pip.rotation.y = lerp_angle(pip.rotation.y, atan2(to.x, to.z), 1.0 - exp(-7.0 * delta))
	if pip._rest > 0.3 and pip._rest < 7.0:      # catching breath
		return
	_stroke += delta
	if _stroke < STROKE:
		return
	_stroke = 0.0
	var one: Dictionary = mossy.homes[_home]
	var plan: Dictionary = mossy._plans[one.home.look]
	var here: Vector3 = one.home.root.global_transform.affine_inverse() * _aim
	var got := 0.0
	for i: int in _low(one):
		if plan.points[i].distance_to(here) < WIDE:
			mossy._clear(one, i, plan.share[i])
			got += plan.share[i]
	if got > 0.0:
		one.dirty = true
		swept += game.units(got)
		game.earn(game.units(got))
		_dust.global_position = _aim
		_dust.restart()
		_dust.emitting = true
		var near: float = _aim.distance_to(game.player.global_position)
		if near < 22.0:
			game.sfx.play("brush_out", 1.2, -4.0 - near * 0.8)
	_aim = Vector3.INF

## Points of a house with moss on them that a small person with a broom can get at.
func _low(one: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not one.has("coat") or one.left <= one.all * LEAVE:
		return out
	var plan: Dictionary = mossy._plans[one.home.look]
	var points: PackedVector3Array = plan.points
	for i in points.size():
		if points[i].y < TOP and one.has[i] == 1 and plan.normals[i].y < 0.5:
			out.append(i)
	return out

## The nearest moss on this house, and a place to stand before it.
func _choose() -> void:
	var one: Dictionary = mossy.homes[_home]
	var plan: Dictionary = mossy._plans[one.home.look]
	var space: Transform3D = one.home.root.global_transform
	var here := space.affine_inverse() * pip.global_position
	var best := -1
	var gap := INF
	for i: int in _low(one):
		var d: float = (plan.points[i] * Vector3(1, 0.4, 1)).distance_squared_to(here)
		if d < gap:
			gap = d
			best = i
	if best < 0:
		_home = ""
		_rest()
		return
	var out: Vector3 = plan.normals[best] * Vector3(1, 0, 1)
	_aim = space * plan.points[best]
	var foot: Vector3 = space * ((plan.points[best] + out.normalized() * ROOM) * Vector3(1, 0, 1))
	if foot.distance_to(pip.global_position) > 0.45:
		pip.mood = "owner"
		_walk_to(foot)

func _next_house(anew: bool) -> void:
	var best := ""
	var gap := NEAR
	var from: Vector3 = game.player.global_position if anew else pip.global_position
	for key: String in mossy.homes:
		if mossy.clean(key) or key == "cottage" or _low(mossy.homes[key]).is_empty():
			continue
		var d: float = mossy.homes[key].home.at.distance_to(from)
		if d < gap and not (anew and d < 15.0):     # nobody comes out of thin air before you
			gap = d
			best = key
	if best == "":
		return
	var h: Dictionary = mossy.homes[best].home
	var before: Vector3 = h.root.global_transform * Vector3(h.step.x, 0, h.step.z + 1.6)
	if anew:
		_come(before)
	else:
		pip.mood = "owner"
		_walk_to(before)
	_home = best
	_aim = Vector3.INF
	_stroke = 0.0

# ---------- getting there ----------

## On to the next corner. True when there.
func _step() -> bool:
	if pip.global_position.distance_to(pip.stand_at) > 0.5:
		return false
	if _way.is_empty():
		return true
	pip.stand_at = _way.pop_front()
	return false

func _walk_to(to: Vector3) -> void:
	to.y = pip.global_position.y
	_way = _path(pip.global_position, to)
	pip.stand_at = _way.pop_front()

## Round the houses, not through them: corner to corner.
func _path(from: Vector3, to: Vector3) -> Array:
	var houses := []
	for one: Dictionary in mossy.homes.values():
		if one.home.at.distance_to(from) < from.distance_to(to) + 16.0:
			houses.append(one.home)
	if _free(from, to, houses):
		return [to]
	var knots := [from, to]
	for h: Dictionary in houses:
		if _hits(from, to, h):
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					var at: Vector3 = h.root.global_transform * Vector3(x * (h.wide * 0.5 + 1.3), 0, z * (h.deep * 0.5 + 1.3))
					at.y = from.y
					knots.append(at)
	var cost := []
	var back := []
	var done := []
	for n in knots.size():
		cost.append(0.0 if n == 0 else INF)
		back.append(-1)
		done.append(false)
	for turn in knots.size():
		var n := -1
		for k in knots.size():
			if not done[k] and cost[k] < INF and (n < 0 or cost[k] < cost[n]):
				n = k
		if n < 0 or n == 1:
			break
		done[n] = true
		for k in knots.size():
			var c: float = cost[n] + knots[n].distance_to(knots[k])
			if not done[k] and c < cost[k] and _free(knots[n], knots[k], houses):
				cost[k] = c
				back[k] = n
	if back[1] < 0:
		return [to]
	var out := []
	var n := 1
	while n > 0:
		out.push_front(knots[n])
		n = back[n]
	return out

func _free(from: Vector3, to: Vector3, houses: Array) -> bool:
	return not houses.any(func(h: Dictionary) -> bool: return _hits(from, to, h))

## Does the straight way between two places cut through this house?
func _hits(from: Vector3, to: Vector3, h: Dictionary) -> bool:
	var back: Transform3D = h.root.global_transform.affine_inverse()
	var box := AABB(Vector3(-h.wide * 0.5 - 0.1, -5, -h.deep * 0.5 - 0.1), Vector3(h.wide + 0.2, 10, h.deep + 0.2))
	return box.intersects_segment(back * from, back * to) != null

func load_state(yes: bool, much: float) -> void:
	if pip != null:
		_go()
	hired = yes
	swept = much
