extends Node3D
## Bodkin's cat, a silver tabby called Button. She sits on the end of the bench,
## watches you, blinks slowly, washes a paw, and does nothing useful.

const Kit := preload("res://slice/kit.gd")
const Figure := preload("res://slice/figure.gd")
const Beast := preload("res://slice/beast.gd")
const FUR := Color("9c9a98")
const DARK := Color("4d4b4e")
const WHITE := Color("f1ece2")
const PINK := Color("d99a92")

var watch := Vector3.INF
var _head := Node3D.new()
var _lids: Array = []
var _ears: Array = []
var _tail: Array = []
var _paw := Node3D.new()
var _body := MeshInstance3D.new()
var _time := randf() * 10.0
var _blink := 3.4
var _wash := 0.0                  # seconds of washing left
var _wash_in := 7.0
var _twitch := 0.0
var _look := Vector2.ZERO
var _skin: Beast                  # the sculpted one, when there is one

func _ready() -> void:
	_body.mesh = null if Figure.sculpted else _sit()
	add_child(_body)
	_paw.position = Vector3(-0.031, 0.205, 0.050)
	_paw.add_child(_node(func(kit: Kit): _leg(kit, Vector3.ZERO)))
	add_child(_paw)
	_head.position = Vector3(0, 0.315, 0.052)
	_head.add_child(_node(_face))
	add_child(_head)
	for x: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(x * 0.034, 0.034, -0.004)
		ear.add_child(_node(func(kit: Kit):
			kit.tube([Vector3(0, -0.012, 0), Vector3(x * 0.004, 0.018, 0), Vector3(x * 0.010, 0.046, 0), Vector3(x * 0.013, 0.060, 0)], [0.027, 0.021, 0.010, 0.001], 12, FUR.darkened(0.12), 0.42)
			kit.tube([Vector3(-x * 0.001, 0.0, 0.0075), Vector3(x * 0.004, 0.018, 0.0062), Vector3(x * 0.010, 0.042, 0.002)], [0.017, 0.013, 0.002], 8, PINK, 0.3)))
		_head.add_child(ear)
		_ears.append(ear)
		var lid := Node3D.new()
		lid.position = Vector3(x * 0.0255, 0.008, 0.040)
		lid.add_child(_node(func(kit: Kit): kit.ball(Vector3(0.0172, 0.0172, 0.0185), Vector3.ZERO, FUR, 12)))
		_head.add_child(lid)
		_lids.append(lid)
	var hold: Node3D = self
	for n in 7:                                  # the tail, a joint at a time
		var bone := Node3D.new()
		bone.position = Vector3(0.062, 0.028, -0.115) if n == 0 else Vector3(0, 0, 0.055)
		bone.add_child(_node(func(kit: Kit):
			kit.tube([Vector3(0, 0, -0.006), Vector3(0, 0, 0.028), Vector3(0, 0, 0.061)], [0.021 - n * 0.0008, 0.021 - n * 0.0008, 0.020 - n * 0.0008], 10, DARK if n % 2 == 1 or n == 6 else FUR)
			if n == 6:
				kit.ball(Vector3(0.0155, 0.0155, 0.022), Vector3(0, 0, 0.060), DARK, 10)))
		hold.add_child(bone)
		hold = bone
		_tail.append(bone)
	_tail[0].rotation.y = 0.95
	if Figure.sculpted:
		var rig := [["Body", "", _body], ["Paw", "", _paw], ["Head", "", _head], ["EarL", "Head", _ears[1]], ["EarR", "Head", _ears[0]], ["LidL", "Head", _lids[1]], ["LidR", "Head", _lids[0]]]
		for n in 7:
			rig.append(["T%d" % n, "Body" if n == 0 else "T%d" % (n - 1), _tail[n]])
		_skin = Beast.new()
		add_child(_skin)
		_skin.dress("cat", rig)

func _node(draw: Callable) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if Figure.sculpted:
		return node
	var kit := Kit.new(3)
	draw.call(kit)
	node.mesh = kit.mesh(Kit.cloth())
	return node

## Dark bars over the back that fade out into the white underneath.
static func _coat(round_: float, along: float) -> Color:
	var under := smoothstep(0.35, 0.85, cos(round_))
	var bar := smoothstep(0.25, 0.75, sin(along + 0.5 * cos(round_ * 2.0)))
	return FUR.lerp(DARK, bar * 0.85 * (1.0 - under)).lerp(WHITE, under)

func _leg(kit: Kit, at: Vector3) -> void:
	kit.tube([at + Vector3(0, 0.02, -0.012), at + Vector3(0, -0.03, 0.014), at + Vector3(0, -0.105, 0.030), at + Vector3(0, -0.190, 0.034)], [0.020, 0.024, 0.0185, 0.0175], 12, func(r: int, _c: int) -> Color: return WHITE if r > 1 else FUR)
	kit.ball(Vector3(0.0215, 0.0155, 0.029), at + Vector3(0, -0.190, 0.046), WHITE, 12)
	for x in [-0.008, 0.0, 0.008]:               # toes
		kit.ball(Vector3(0.0065, 0.009, 0.007), at + Vector3(x, -0.191, 0.070), WHITE.darkened(0.06), 6)

func _sit() -> ArrayMesh:
	var kit := Kit.new(4)
	var spine := Curve3D.new()
	for p: Vector3 in [Vector3(0, 0.012, -0.055), Vector3(0, 0.055, -0.062), Vector3(0, 0.13, -0.045), Vector3(0, 0.20, -0.006), Vector3(0, 0.26, 0.026), Vector3(0, 0.325, 0.036)]:
		spine.add_point(p)
	var path := []
	var fat := []
	for n in 25:
		var f := n / 24.0
		path.append(spine.sample_baked(f * spine.get_baked_length()))
		fat.append(0.030 + 0.070 * sin(PI * pow(f, 0.62)) + 0.008 * f)
	kit.tube(path, fat, 24, func(r: int, c: int) -> Color: return _coat(TAU * c / 24.0, r * 1.45), 1.06)
	for x: float in [-1.0, 1.0]:
		var hip := []                             # thighs, folded under
		for r in 11:
			var ring := PackedVector3Array()
			var up := -PI * 0.5 + PI * r / 10.0
			for s in 17:
				var a := TAU * (s % 16) / 16.0
				ring.append(Vector3(x * 0.063, 0.066, -0.010) + Vector3(cos(up) * sin(a) * 0.040, sin(up) * 0.066, cos(up) * cos(a) * 0.082))
			hip.append(ring)
		kit.surface(hip, func(r: int, _c: int) -> Color: return FUR.lerp(DARK, smoothstep(0.3, 0.8, sin(r * 1.7)) * 0.75))
		kit.ball(Vector3(0.023, 0.016, 0.046), Vector3(x * 0.071, 0.015, 0.055), WHITE, 12)
	_leg(kit, Vector3(0.031, 0.205, 0.050))
	# a red collar and the bell that gives her away
	var ring := []
	for n in 17:
		var a := TAU * n / 16.0
		ring.append(Vector3(sin(a) * 0.053, 0.282 - cos(a) * 0.012, 0.030 + cos(a) * 0.055))
	kit.tube(ring, Array(range(17)).map(func(_n: int) -> float: return 0.0068), 8, Color("b5332c"))
	kit.ball(Vector3.ONE * 0.0125, Vector3(0, 0.258, 0.091), Color("e0b04a"), 10)
	kit.box(Vector3(0.017, 0.0025, 0.004), Kit.put(Vector3(0, 0.254, 0.102)), Color("5a3a18"), true)
	return kit.mesh(Kit.cloth())

func _face(kit: Kit) -> void:
	var grid := []
	var ways := []
	for r in 17:
		var ring := PackedVector3Array()
		var row := []
		var up := -PI * 0.5 + PI * r / 16.0
		for s in 25:
			var a := TAU * (s % 24) / 24.0
			var way := Vector3(cos(up) * sin(a), sin(up), cos(up) * cos(a))
			var cheek := exp(-pow((absf(way.x) - 0.75) / 0.3, 2.0)) * smoothstep(0.35, -0.3, way.y) * 0.10
			ring.append(way * Vector3(0.061, 0.052, 0.053) * (1.0 + cheek))
			row.append(way)
		grid.append(ring)
		ways.append(row)
	kit.surface(grid, func(r: int, c: int) -> Color:
		var way: Vector3 = ways[r][c]
		var out := FUR
		if way.y > 0.25:                         # the bars on her brow
			out = out.lerp(DARK, smoothstep(0.2, 0.8, cos(way.x * 15.0)) * smoothstep(0.25, 0.45, way.y) * 0.9)
		elif absf(way.x) > 0.5:
			out = out.lerp(DARK, smoothstep(0.35, 0.85, sin(way.y * 14.0 + 1.0)) * 0.75)
		return out.lerp(WHITE, smoothstep(-0.05, -0.35, way.y) * smoothstep(0.1, 0.55, way.z)))
	for x: float in [-1.0, 1.0]:
		var eye := Vector3(x * 0.0255, 0.008, 0.040)
		kit.ball(Vector3(0.0155, 0.0145, 0.0145), eye, Color("2a2622"), 12)
		kit.ball(Vector3(0.0132, 0.0125, 0.0140), eye + Vector3(x * 0.0006, 0, 0.0018), Color("a9c64a"), 12)
		kit.ball(Vector3(0.0036, 0.0098, 0.0040), eye + Vector3(x * 0.0006, 0, 0.0132), Color("100d0c"), 8)
		kit.ball(Vector3.ONE * 0.0022, eye + Vector3(0.0045, 0.005, 0.0142), Color(1, 1, 1, 0), 5)
		kit.ball(Vector3(0.0155, 0.0125, 0.0145), Vector3(x * 0.0105, -0.0155, 0.0465), WHITE, 12)
		for n in 3:
			kit.tube([Vector3(x * 0.016, -0.013 - n * 0.004, 0.055), Vector3(x * 0.045, -0.009 - n * 0.008, 0.060), Vector3(x * 0.072, -0.010 - n * 0.014, 0.052)], [0.0008, 0.0008, 0.0003], 4, WHITE)
		kit.tube([Vector3(0, -0.0135, 0.0605), Vector3(x * 0.005, -0.0205, 0.0605), Vector3(x * 0.012, -0.0195, 0.0585)], [0.0011, 0.0011, 0.0005], 5, Color("3a2522"))
	kit.ball(Vector3(0.0085, 0.007, 0.009), Vector3(0, -0.028, 0.046), WHITE, 8)
	kit.tube([Vector3(0, 0.018, 0.047), Vector3(0, 0.002, 0.056), Vector3(0, -0.006, 0.0600)], [0.010, 0.0095, 0.006], 8, FUR.lightened(0.12))
	kit.ball(Vector3(0.0062, 0.0045, 0.004), Vector3(0, -0.0075, 0.0625), PINK, 8)

func update(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -0.7:
		_blink = randf_range(2.5, 6.0)
	var shut := clampf(minf(-_blink, _blink + 0.7) / 0.2, 0.0, 1.0)     # slowly, the way cats say they like you
	_wash_in -= delta
	if _wash_in <= 0.0:
		_wash = 4.5
		_wash_in = randf_range(13.0, 24.0)
	_wash = maxf(_wash - delta, 0.0)
	var washing := smoothstep(0.0, 0.5, minf(_wash, 4.5 - _wash)) if _wash > 0.0 else 0.0
	var want := Vector2(sin(_time * 0.23) * 0.7, sin(_time * 0.31) * 0.12)
	if watch != Vector3.INF:
		var to := to_local(watch) - _head.position
		if to.length() < 6.0:
			want = Vector2(clampf(atan2(to.x, to.z), -1.1, 1.1), clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.5))
	_look = _look.lerp(want, 1.0 - exp(-4.0 * delta))
	var lick := sin(_time * 9.0) * 0.10 * washing
	_head.rotation = Vector3(lerpf(_look.y, 0.45, washing) + lick, lerpf(_look.x, -0.35, washing), sin(_time * 0.4) * 0.06 - 0.12 * washing)
	_paw.rotation = Vector3(-1.95 * washing, 0.25 * washing, 0.1 * washing)
	for lid: Node3D in _lids:
		var closed := maxf(shut, washing)
		lid.position.z = lerpf(0.012, 0.0415, closed)
		lid.position.y = lerpf(0.020, 0.008, closed)
		if _skin != null:                        # hers lie on the face itself
			lid.position = _skin.get_bone_rest(_skin.find_bone("LidL")).origin * Vector3(signf(lid.position.x), 1, 1) + Vector3(0, 0.012, -0.034) * (1.0 - closed)
	if randf() < delta * 0.35:
		_twitch = 0.25
	_twitch = maxf(_twitch - delta, 0.0)
	_ears[0].rotation = Vector3(0, 0, 0.10 + sin(_twitch * 50.0) * 0.18)
	_ears[1].rotation = Vector3(0, 0, -0.10)
	_body.scale = Vector3(1.0 + sin(_time * 2.0) * 0.008, 1.0, 1.0 + sin(_time * 2.0) * 0.012)
	for n in _tail.size():                       # round her feet, with the tip never still
		_tail[n].rotation.y = 0.95 if n == 0 else -0.24 + sin(_time * 1.5 - n * 0.55) * 0.030 * n
		_tail[n].rotation.x = 0.0 if n < 5 else -0.12 - maxf(sin(_time * 1.5 - n * 0.4), 0.0) * 0.3
		if _skin != null and n > 2:              # the sculpted one curls up at the end
			_tail[n].rotation.x = -0.34 - 0.10 * sin(_time * 1.5 - n * 0.4)
	if _skin != null:
		_skin.follow()
