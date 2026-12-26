extends Node3D
## The tool in your hands. Each kind of tool has its own way of taking moss off:
## grab, scraper, brush, rotary, vacuum, sprayer and staff.

const Pat := preload("res://slice/pat.gd")
const Finish := preload("res://slice/finish.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Arms := preload("res://slice/arms.gd")
const Sponge := preload("res://slice/sponge.gd")
const Sheets := preload("res://slice/sheets.gd")
const Handling := preload("res://slice/handling.gd")
const Mastery := preload("res://slice/mastery.gd")

var game: Node
var held := Node3D.new()          # what you see in your hands (child of the camera)
var arms := Arms.new()
var handling := Handling.new()   # how the tool moves
var mastery := Mastery.new()     # what its last rune adds
var _bits_in := 0.0               # until the next puff of scraps
var _casting := -1.0             # seconds until a staff lets go, or -1
var cooldown := 0.0
var _spin := 0.0                  # where the rotary head is in its circle
var _stroke := {}                 # a scraper stroke in progress
var _waves: Array = []
var _rip_in := 0.0
var _clicked := false
var _reaching := {}               # a hand on its way: {"left": seconds, "hit": ray hit}
var _crust_told := false
var sponge := Sponge.new()       # for ancient signs; slice/scrub.gd holds it
var sign_here := []              # the sign you are looking at, as features.sign_at gives it
var flow := 0.0                  # 0..1: how long you have kept at it without a pause
var mark_here := false           # you look at a sign and have no idea what it is
var worked_at := Vector3.INF     # where moss or stone was last touched, for whoever asks
var _busy := 0.0
var _clap_in := 0.0              # work done toward the next clap
var _clapping := false
var _extra := Vector3.ZERO       # the way moss goes that a mastery has just taken

const STAFFS := {"wind_staff": "wind", "ancient_staff": "ancient", "sun_staff": "sun"}      # how they sound
const FLOW_FULL := 11.0          # seconds of steady work to the top
const FLOW_GONE := 7.0           # and of rest to the bottom
const CLAPS := {"burst1": [9.0, 3.2], "burst2": [7.0, 4.0], "burst3": [5.0, 4.8], "burst4": [3.5, 5.6]}      # seconds, metres
const CLAP_WORK := 1.5           # seconds of work in one clap

func setup(owner_game: Node) -> void:
	game = owner_game
	game.player.camera.add_child(held)
	held.add_child(handling)
	handling.setup(game)
	game.player.camera.add_child(arms)
	arms.setup(game)
	add_child(mastery)
	mastery.setup(game, self)
	game.player.camera.add_child(sponge)
	sponge.visible = false

func spec() -> Dictionary:
	return Upgrades.EQUIPMENT[game.tool]

## How long between uses, after the player's hand upgrades.
func wait_time() -> float:
	return wait_of(game.tool)

func wait_of(n: int) -> float:
	var t: float = Upgrades.EQUIPMENT[n].cooldown
	if Upgrades.EQUIPMENT[n].kind in ["grab", "scraper"] and not Upgrades.EQUIPMENT[n].has("land"):      # the runes set their own pace
		t *= 0.6 if game.owned.has("quick2") else 0.7 if game.owned.has("quick1") else 1.0
	if game.owned.has("dexterity2"):
		t /= 1.5
	elif game.owned.has("dexterity"):
		t /= 1.3
	return t

## What one use of the tool in hand can lift, in square metres of soft moss.
func bite(share := 1.0) -> Dictionary:
	var size: float = spec().area * might(game.tool) * strength() * (1.0 + flow * flow_most()) * (2.0 if game.surprise.raining() else 1.0)
	return {"left": size * share, "size": size, "tool": spec().kind, "eye": game.player.camera.global_position}

## What the runes of power carved into a tool make of it.
func might(n: int) -> float:
	var id: String = Upgrades.EQUIPMENT[n].id
	return (Upgrades.POWER if game.owned.has(id + "_1") else 1.0) * (Upgrades.POWER if game.owned.has(id + "_2") else 1.0)

## So many seconds of your work with the tool in hand, all at once.
func work(seconds: float) -> Dictionary:
	var size: float = game.hand.UNIT_AREA * rate(game.tool) * seconds * (1.0 + flow * flow_most())
	return {"left": size, "size": size, "tool": spec().kind, "eye": game.player.camera.global_position}

const CHARMS := {"charm1": 0.08, "charm2": 0.08, "charm3": 0.08, "charm4": 0.10, "charm5": 0.12}

func strength() -> float:
	var charm := 1.0
	for id: String in CHARMS:
		charm += CHARMS[id] if game.owned.has(id) else 0.0
	return game.bonus("bite") * charm * (1.30 if game.owned.has("deep_hands2") else 1.15 if game.owned.has("deep_hands") else 1.0)

func busy() -> bool:
	return _busy > 0.0

func flow_most() -> float:
	return 0.8 if game.owned.has("flow3") else 0.6 if game.owned.has("flow2") else 0.4 if game.owned.has("flow1") else 0.2

func _keep_time(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	if busy():
		flow = minf(flow + delta / FLOW_FULL, 1.0)
		_clap_in += delta
	elif not arms.pouring():
		flow = maxf(flow - delta / FLOW_GONE, 0.0)

## All the strength of a good while's work, let go at once.
func _clap(at: Vector3) -> void:
	var best: Array = []
	for id: String in CLAPS:
		if game.owned.has(id):
			best = CLAPS[id]
	if best.is_empty() or _clap_in < best[0]:
		return
	_clap_in = 0.0
	_clapping = true
	var facing: Vector3 = (game.player.camera.global_position - at).normalized()
	var got: Dictionary = game.scrape(at, best[1], facing, Callable(), work(CLAP_WORK))
	_take(got, at, facing)
	_clapping = false
	ring(at, facing, best[1] * 0.75, Color(1.0, 0.86, 0.42, 0.5))
	game.sfx.play("thud", 1.9, -7.0)
	game.sfx.play("plop", 0.7)

## A ring of light that opens over his skin.
func ring(at: Vector3, facing: Vector3, wide: float, colour: Color) -> void:
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.965
	hoop.outer_radius = 1.0
	var node: MeshInstance3D = game.scenery.part(hoop, StandardMaterial3D.new(), at + facing * 0.4, self)
	node.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override.albedo_color = colour
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.basis = Basis(Quaternion(Vector3.UP, facing))
	_waves.append({"node": node, "age": 0.0, "dir": facing, "reach": 0.3, "radius": wide, "fade": node.material_override})

## Moss that a mastery took: yours like any other, but no work of your hands.
func take_extra(got: Dictionary, at: Vector3, way: Vector3) -> void:
	_extra = way
	_take(got, at, way)
	_extra = Vector3.ZERO

## Soft moss a second, at best, with the potions you have now.
func rate(n: int) -> float:
	return Upgrades.EQUIPMENT[n].area * might(n) * strength() / wait_of(n) / game.hand.UNIT_AREA

## The same, of the moss as it holds on to him now.
func lifts(n: int) -> float:
	return rate(n) / game.hand.hardness()

## `pressed` is a fresh click; `down` means the button is being held.
func update(delta: float, pressed: bool, down: bool, can_use: bool) -> void:
	cooldown = maxf(cooldown - delta, -0.05)      # what a slow picture left over counts for the next touch
	_bits_in -= delta
	_rip_in -= delta
	_clicked = _clicked or pressed
	_keep_time(delta)
	_notice(can_use)
	if not can_use:
		_clicked = false
		_stroke = {}
		_casting = -1.0
		handling.stroke = -1.0
	else:
		var kind: String = spec().kind
		# bare hands must click every patch until you have quick hands
		var use: bool = _clicked or (down and (kind != "grab" or game.owned.has("quick1")))
		# (a full bag is no reason to spare a gargoyle)
		if use and game.bag_room() <= 0.0 and not (game.raid.active and kind in game.raid.SCARY and game.raid.aimed(spec().reach, 4.0 if kind == "staff" else 1.7) != null):
			if _clicked or cooldown <= 0.0:
				game.say("Your bag is full. Pour it into a cauldron.", 1.5)
				cooldown = maxf(cooldown, 0.5)
			use = false
		if use and cooldown <= 0.0:
			_clicked = false      # one click, one use
		if use:
			match kind:
				"grab": _grab()
				"scraper": _start_stroke()
				"brush": _brush()
				"rotary": _rotary()
				"vacuum": _vacuum()
				"sprayer": _spray()
				"staff": _wave()
		if cooldown <= 0.0 or cooldown > 0.2:
			_clicked = false      # only a click just before the next use is remembered
	_update_reach(delta, can_use)
	_update_stroke(delta)
	_update_cast(delta)
	_update_waves(delta)
	_update_held(delta)

## Is there an ancient sign in front of you? E steps up to it (slice/scrub.gd).
func _notice(can_use: bool) -> void:
	sign_here = []
	if (can_use or game.near_wizard() and not game.engaged()) and game.features.any_near(game.player.global_position):
		var hit: Dictionary = game.look_at_point(game.features.REACH)
		if not hit.is_empty():
			sign_here = game.features.sign_at(hit.position)
	mark_here = not sign_here.is_empty() and not game.sponge_known
	if mark_here:                                # without the sponge there is nothing to do about it
		sign_here = []

## Tells the hands where the tool meets the stone.
func _touch(hit: Dictionary) -> void:
	handling.touching = true
	handling.landed = not hit.is_empty()
	handling.touch = hit.position if not hit.is_empty() else game.player.camera.global_position + game.aim_direction() * minf(spec().reach, 12.0)
	handling.face = hit.normal if not hit.is_empty() else Vector3.UP

# ---------- the tools ----------

func _grab() -> void:
	if cooldown > 0.0:
		return
	var hit: Dictionary = game.look_at_point(spec().reach)
	if hit.is_empty():
		return
	_finish_reach()
	cooldown = wait_time()
	_reaching = {"left": arms.grab(hit.position, hit.normal, wait_time()), "hit": hit}

func _update_reach(delta: float, can_use: bool) -> void:
	if not _reaching.is_empty():                     # it gives under your fingers
		handling.stir.work(_reaching.hit.position, 1.1, game.player.camera.global_position, 0.16, Vector4(0.02, 0.05, 0, 0))
	if _reaching.is_empty():
		return
	_reaching.left -= delta
	if not can_use:
		_reaching = {}
	elif _reaching.left <= 0.0:
		_finish_reach()

## The fingers have closed: now the moss comes away.
func _finish_reach() -> void:
	if _reaching.is_empty():
		return
	var hit: Dictionary = _reaching.hit
	_reaching = {}
	if spec().kind != "grab" or game.bag_room() <= 0.0:
		return
	var use := bite()
	var huge: bool = mastery.huge()
	if huge:
		use.left *= Mastery.HUGE
		use.size *= Mastery.HUGE
	var got: Dictionary = game.scrape(hit.position, spec().radius * (1.5 if huge else 1.0), hit.normal, Callable(), use)
	mastery.grabbed()
	if huge and got.area > 0.0:
		ring(hit.position, hit.normal, 1.6, Color(1.0, 0.86, 0.42, 0.5))
		game.pieces.crumbs(16, got.points, game.bag_mouth, 0.5)
		game.sfx.play("rip", 0.6)
	_take(got, hit.position, game.player.camera.global_position - hit.position)
	arms.filled(clampf(got.area / use.size, 0.35, 1.0) if got.area > 0.0 else 0.0)
	if got.area > 0.0 and got.kind == 0:
		game.sfx.play("rip" if game.tool == 0 else "gloves", 1.0, 3.0 if game.tool == 0 else 0.0)

## A scraper lays its blade where you aim and draws a strip back toward you.
func _start_stroke() -> void:
	if cooldown > 0.0 or not _stroke.is_empty():
		return
	var hit: Dictionary = game.look_at_point(spec().reach)
	if hit.is_empty():
		return
	var toward: Vector3 = game.player.camera.global_position - hit.position
	# on a wall you pull down, on the flat you pull toward yourself
	toward += Vector3.DOWN * toward.length() * 1.2 * (1.0 - absf(hit.normal.y))
	var along: Vector3 = toward - hit.normal * toward.dot(hit.normal)
	if along.length() < 0.3:  # looking straight down on it: pull toward your feet
		along = game.player.global_basis.z - hit.normal * game.player.global_basis.z.dot(hit.normal)
	along = along.normalized()
	_stroke = {"from": hit.position - along * 0.8, "along": along, "normal": hit.normal, "across": along.cross(hit.normal).normalized(), "age": 0.0, "done": 0.0, "bite": bite(0.0), "long": wait_time()}
	cooldown = wait_time()
	handling.start()
	_touch(hit)
	handling.drag = along
	handling.blade = _stroke.from

func _update_stroke(delta: float) -> void:
	if _stroke.is_empty():
		return
	_stroke.age += delta
	# the blade is planted, dragged home, and flicked clean: it cuts only on the way home
	var f := clampf(_stroke.age / (_stroke.long * 0.97), 0.0, 1.0)
	handling.stroke = f
	if f < Handling.PLANT:
		return
	if not _stroke.has("sounded"):
		_stroke.sounded = true
		# a quicker hand makes a shorter, higher sound
		game.sfx.play({"scraper": "scraper", "wide_scraper": "wide"}.get(spec().id, "runed"), clampf(pow(spec().cooldown / float(_stroke.long), 0.4), 0.95, 1.3))
	var t := smoothstep(Handling.PLANT, Handling.LIFT, f)
	var length: float = spec().length
	var half: float = spec().width * 0.5
	var from: Vector3 = _stroke.from
	var along: Vector3 = _stroke.along
	var across: Vector3 = _stroke.across
	var normal: Vector3 = _stroke.normal
	var done := length * t
	# the blade's strength is spread along the stroke
	_stroke.bite.left += bite(t - _stroke.done).left
	var cut: bool = t > _stroke.done
	_stroke.done = t
	handling.blade = _stroke.from + _stroke.along * length * t
	var bite_: Dictionary = _stroke.bite
	if f >= 1.0:
		mastery.stroke_over(from + along * length, along, normal, length, spec().width)
		_stroke = {}
		handling.stroke = -1.0
	if not cut:
		return
	var strip := func(p: Vector3) -> bool:
		var d := p - from
		var a := d.dot(along)
		return a >= -0.4 and a <= done and absf(d.dot(across)) <= half and absf(d.dot(normal)) < 1.6
	var got: Dictionary = game.scrape(from + along * done * 0.5, maxf(done * 0.5, half) + 1.4, normal, strip, bite_)
	_take(got, from + along * done, along)
	if got.area > 0.0:
		handling.got = minf(handling.got + got.area / bite().size, 1.0)

## A brush has to touch him. Say so to whoever holds one up at moss they cannot reach.
func _too_far() -> void:
	if game._message_time <= 0.0 and not game.look_at_point(12.0).is_empty():
		game.say("Too far away for a brush. Step closer.", 2.0)

## Scrubbing: cleans wherever the bristles touch, for as long as you hold.
func _brush() -> void:
	var hit: Dictionary = game.look_at_point(spec().reach)
	if hit.is_empty():
		_too_far()
		return
	_touch(hit)
	if cooldown > 0.0:
		return
	cooldown += wait_time()
	var got: Dictionary = game.scrape(hit.position, spec().radius, hit.normal, Callable(), bite())
	_take(got, hit.position, hit.normal)
	mastery.worked(hit.position, hit.normal, spec().radius, wait_time(), got)

## The spinning head clears a wide round patch where you aim.
func _rotary() -> void:
	var hit: Dictionary = game.look_at_point(spec().reach)
	if hit.is_empty():
		_too_far()
		return
	_touch(hit)
	if cooldown > 0.0:
		return
	cooldown += wait_time()
	_spin += 1.3
	var side: Vector3 = hit.normal.cross(Vector3.UP if absf(hit.normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var other: Vector3 = hit.normal.cross(side)
	var reach: float = spec().radius
	# all of the disc works where you aim; it only wanders a little as it turns
	var at: Vector3 = hit.position + (side * cos(_spin) + other * sin(_spin)) * reach * 0.15
	var got: Dictionary = game.scrape(at, reach, hit.normal, Callable(), bite())
	_take(got, hit.position, hit.normal)
	mastery.worked(hit.position, hit.normal, reach, wait_time(), got)

## A cone of suction: a wider bite the further away it reaches.
func _vacuum() -> void:
	var hit: Dictionary = game.look_at_point(spec().reach)
	_touch(hit)
	if hit.is_empty():
		return
	if cooldown > 0.0:
		return
	cooldown += wait_time()
	var far: float = game.player.camera.global_position.distance_to(hit.position)
	var radius := clampf(far * tan(deg_to_rad(spec().angle)), spec().radius, 6.0)
	handling.pull = radius * 0.75
	var got: Dictionary = game.scrape(hit.position, radius, hit.normal, Callable(), bite())
	_take(got, hit.position, handling.mouth() - hit.position)
	mastery.worked(hit.position, hit.normal, radius, wait_time(), got)

func _spray() -> void:
	var hit: Dictionary = game.look_at_point(spec().reach)
	var camera: Camera3D = game.player.camera
	var foe: Node3D = game.raid.aimed(spec().reach, 1.7 if spec().id == "sprayer" else 2.6)
	if foe != null:                                # a gargoyle, full in the face
		_touch({"position": foe.global_position, "normal": (camera.global_position - foe.global_position).normalized()})
		if cooldown <= 0.0:
			cooldown += wait_time()
			game.raid.soak(foe, wait_time())
		return
	_touch(hit)
	if hit.is_empty():                             # into the open air, as far as it goes
		handling.touch = camera.global_position + game.aim_direction() * spec().reach
	if cooldown > 0.0 or hit.is_empty():
		return
	cooldown += wait_time()
	var got: Dictionary = game.scrape(hit.position, spec().radius, hit.normal, Callable(), bite())
	_take(got, hit.position, hit.position - camera.global_position)
	mastery.worked(hit.position, hit.normal, spec().radius, wait_time(), got)

## A front of wind that rolls outward, cleaning what it can see as it goes.
func _wave() -> void:
	if cooldown > 0.0:
		return
	cooldown = wait_time()
	handling.start()
	_aim_cast()
	_casting = wait_time() * Handling.LOOSE
	game.sfx.play(STAFFS[spec().id] + "_call", clampf(0.40 / _casting, 0.9, 1.4))

## Where the spell will take hold; it follows your aim until you let go.
func _aim_cast() -> void:
	var hit: Dictionary = game.look_at_point(spec().reach)
	var foe: Node3D = game.raid.aimed(spec().reach, 4.0)
	if foe != null:
		hit = {"position": foe.global_position, "normal": (game.player.camera.global_position - foe.global_position).normalized()}
	handling.cast_at = hit.position if not hit.is_empty() else Vector3.ZERO
	handling.cast_face = hit.normal if not hit.is_empty() else Vector3.UP
	handling.pull = clampf(sqrt(bite().size / PI) * 1.2, 2.5, spec().radius)     # as wide as it will clean

func _update_cast(delta: float) -> void:
	if spec().kind != "staff" or handling.stroke < 0.0:
		return
	handling.stroke += delta / wait_time()
	if handling.stroke >= 1.0:
		handling.stroke = -1.0
	if _casting >= 0.0:
		_casting -= delta
		_aim_cast()
		if _casting < 0.0:
			_let_go()

## The spell leaves the staff.
func _let_go() -> void:
	var radius: float = spec().radius
	var aim: Vector3 = game.aim_direction()
	var side := aim.cross(Vector3.UP).normalized()
	var from: Vector3 = game.player.camera.global_position
	var got := {"area": 0.0, "worth": 0.0, "points": [], "normals": [], "colours": [], "tough": 0, "kind": 0, "head": 0.0}
	var use := bite()
	var last := Vector3.ZERO
	for s in int(spec().reach / radius) + 1:
		var far: float = radius * (0.7 + s)
		var wide: float = radius * 0.8 * minf(s * 0.5, 2.0)
		for offset: float in [-wide, 0.0, wide]:
			var to: Vector3 = from + aim * far + side * offset
			var hit: Dictionary = game.ray(from, to + (to - from).normalized() * radius)
			if hit.is_empty():
				continue
			var part: Dictionary = game.scrape(hit.position, radius, hit.normal, Callable(), use)
			if part.area > 0.0 or part.tough > 0:
				_add(got, part)
				last = hit.position
	_take(got, last, aim)
	game.raid.blast(spec().reach)
	handling.spell.let_go()
	mastery.cast(handling.cast_at if handling.cast_at != Vector3.ZERO else last, handling.cast_face)
	game.sfx.play(STAFFS[spec().id] + "_cast")

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w.age += delta
		var node: MeshInstance3D = w.node
		node.position += w.dir * w.reach * delta * 1.4
		var size: float = 0.5 + w.age * w.radius * 2.0
		node.scale = Vector3(size, 1.0, size)
		if w.has("fade"):
			w.fade.albedo_color.a = 0.5 * (1.0 - w.age / 0.7)
		if w.age > 0.7:
			node.queue_free()
			_waves.erase(w)

func _add(got: Dictionary, part: Dictionary) -> void:
	got.area += part.area
	got.worth += part.worth
	got.tough += part.tough
	got.head += part.head
	got.kind = maxi(got.kind, part.kind)
	got.points.append_array(part.points)
	got.normals.append_array(part.normals)
	got.colours.append_array(part.colours)

func _take(got: Dictionary, at: Vector3, toward: Vector3) -> void:
	worked_at = at
	if _extra == Vector3.ZERO and (got.area > 0.0 or got.tough > 0):
		_busy = maxf(_busy, 1.4 + wait_time())
	# tough growth is felt even when it holds: a dry crack, a few chips
	if got.kind > 0:
		game.sfx.play("crack" if got.kind >= 2 else "root", 1.0 if got.area > 0.0 else 1.35)
		if got.kind >= 2 and got.area <= 0.0 and spec().kind == "grab" and not _crust_told:
			_crust_told = true
			game.say("Hardened crust. Hands manage it slowly; a scraper bites it far better.", 5.0)
	if got.area <= 0.0:
		if got.tough > 0:
			_chip(at, toward)
		return
	var worth: float = got.worth
	# he sleeps sweeter under gentle hands: the head pays more to quiet tools
	if got.head > 0.0 and spec().kind in ["grab", "scraper", "brush", "rotary"]:
		worth *= 1.25
	game.lifted += game.units(got.area)
	game.collect(game.units(worth))
	_show_moss(game.units(worth), got, at)
	if not _clapping and _extra == Vector3.ZERO:
		_clap(at)

## It holds: a few chips, and nothing that looks like moss for your bag.
func _chip(at: Vector3, toward: Vector3) -> void:
	if spec().kind == "grab" or _bits_in <= 0.0:
		_bits_in = 0.3
		game.throw_chips(at, toward.normalized())

## Just as much moss flies as goes into the bag: part of it in torn sheets as big as what
## came off, the rest in tufts. A handful is in your hand already.
func _show_moss(amount: float, got: Dictionary, at: Vector3) -> void:
	handling.fed = 0.25
	var kind: String = spec().kind
	if kind == "grab" and not _clapping:
		return
	if _clapping or kind not in ["vacuum", "sprayer", "staff"]:
		if kind == "scraper" and _extra != Vector3.ZERO:      # the strip runs on by itself
			game.sheets.tear(Sheets.BLAST, 1, got, at, _extra, game.bag_mouth, null, 0.45)
		game.fly_moss(amount, got, at)
		if _rip_in <= 0.0 and not _clapping:         # you hear it come away under a brush or a blade too
			_rip_in = 0.30
			game.sfx.play("rip", randf_range(0.95, 1.2), -4.0)
		return
	var id: String = spec().id
	var how := Sheets.BLAST
	var many := 1
	var wind: Node3D = null
	var to: Callable = game.bag_mouth
	var way: Vector3 = at - game.player.camera.global_position
	var force := 1.0
	var quick := 0.85
	var blast := Vector3.ZERO
	match kind:
		"vacuum":
			how = Sheets.SPIRAL if id == "cyclone" else Sheets.SUCK
			many = (2 if id == "cyclone" else 1) + (4 if _extra != Vector3.ZERO else 0)
			wind = handling.whirl
			to = handling.mouth
			quick = 0.8 if id == "cyclone" else 0.55
		"sprayer":
			many = 1 if id == "sprayer" else 2
			force = {"sprayer": 0.9, "sprayer2": 1.1}.get(id, 1.5)
			blast = handling.face
			if _extra != Vector3.ZERO:               # it only slides down
				way = _extra
				force = 0.35
				blast = Vector3.DOWN
		"staff":
			how = Sheets.GUST if id == "wind_staff" else Sheets.RISE
			many = {"wind_staff": 14, "ancient_staff": 8}.get(id, 11) if _extra == Vector3.ZERO else 4
			wind = handling.stream
			to = handling.mouth
			quick = 1.2
			handling.drawing = 1.5
			if handling.cast_at == Vector3.ZERO:     # you let go at the very edge of it
				handling.cast_at = at
			# until the stream is up, what rides it needs to know where it runs
			wind.blow(0.0, true, true, handling.mouth(), handling.cast_at, handling.pull)
	var torn: int = game.sheets.tear(how, many, got, at, way, to, wind, force)
	var carried := amount * 0.6 if torn > 0 else 0.0
	game.pieces.flown += carried
	game.fly_moss(amount - carried, got, at, to, quick, wind, blast)
	if torn > 0:
		game.pieces.crumbs(18 if kind == "staff" else 3 + many * 2, got.points, to, quick, wind, blast)
		if _rip_in <= 0.0:                           # you hear it come away
			_rip_in = 0.28
			game.sfx.play("rip", randf_range(0.75, 0.95) if kind == "staff" else randf_range(1.05, 1.3), 0.0 if kind == "staff" else -9.0)

# ---------- what you see ----------

func model(n: int) -> Node3D:
	var id: String = Upgrades.EQUIPMENT[n].id
	if id != "hands":
		var row: Dictionary = Upgrades.EQUIPMENT[n]
		var out: Node3D = load("res://assets/items/%s.glb" % row.get("model", id)).instantiate()
		Finish.dress(out)
		if row.get("model", id) == "cyclone":     # its rope to the top, where your hand is
			var body := out
			body.transform = Handling.ROPE_UP
			out = Node3D.new()
			out.add_child(body)
		if row.has("tint"):
			# the crystal and the steel take the new light; the wood only darkens
			for mesh: MeshInstance3D in out.find_children("*", "MeshInstance3D", true, false):
				for k in mesh.mesh.get_surface_count():
					var was := mesh.mesh.surface_get_material(k) as BaseMaterial3D
					var mat: StandardMaterial3D = was.duplicate()
					if was.emission_enabled:
						mat.albedo_color = Color(row.tint).darkened(0.25)
						mat.emission = Color(row.tint)
					elif was.albedo_color.b >= was.albedo_color.r * 0.95:
						mat.albedo_color = was.albedo_color.lerp(Color(row.tint), 0.45)
					else:
						mat.albedo_color = was.albedo_color.darkened(0.3)
					mesh.set_surface_override_material(k, mat)
		return out
	return Node3D.new()           # bare hands are the arms themselves

func show_tool() -> void:
	_stroke = {}
	mastery.forget()
	_clicked = false
	_casting = -1.0
	for node in held.get_children():
		if node == handling:
			continue
		held.remove_child(node)
		node.queue_free()
	_reaching = {}
	arms.reset()
	arms.set_gloves(spec().id == "gloves")
	if spec().kind != "grab":
		held.add_child(model(game.tool))
	handling.show_tool(held.get_child(1) if held.get_child_count() > 1 else null, spec().kind, spec().get("model", spec().id) if spec().kind == "vacuum" else spec().id)
	_update_held(0.0)

func _update_held(delta: float) -> void:
	var kind: String = spec().kind
	if game.scrub.on:                            # the hands are busy with the sponge
		return
	arms.visible = held.visible
	arms.busy_with = game.hook if game.hook.busy() else game.broom if game.broom.held() else null
	held.position.y = -0.7 if arms.pouring() else -0.7 * smoothstep(0.0, 1.0, game.hook._in) if game.hook.busy() else 0.0    # the tool goes down while the hands do something else
	handling.update(delta)
	arms.update(delta, handling.tool, handling.grip if handling.tool != null else kind)
	game.hook.follow(delta)
