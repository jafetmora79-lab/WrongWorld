extends CanvasLayer
## Bodkin's great spell. When you have bought everything his jar is full: he
## carries it out in front of the workshop, takes the light out of the day, and
## is beautiful again. It plays once, and he stays that way. Space skips it.

const Look := preload("res://slice/look.gd")
const Folk := preload("res://slice/folk.gd")
const LENGTH := 32.0
const FLASH := 18.0              # when he changes (the music lands on it too)
const CUTS := [0.0, 4.6, 9.0, 13.0, 19.0, 23.2, 25.4, 27.6]
const STAGE := Vector3(0.1, 0.0, 3.1)    # in the workshop's space: out in front
const JAR_OUT := Vector3(-0.85, 0.02, 3.55)
const LINES := [
	[0.5, 4.3, "\"Full. To the very last drop! Oh, my friend. Come outside.\""],
	[5.0, 8.8, "\"Moss and moon and borrowed grace...\""],
	[9.2, 12.9, "\"...straighten my back and give me my FACE!\""],
	[20.7, 23.0, "\"Oh. There I am.\""],
	[23.4, 25.3, "\"Button? It's me!\""],
	[27.9, 31.4, "\"The workshop stays open. Somebody has to look at me.\""],
]
const SPARKS := 170

const RUNES := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float grown = 0.0;
uniform float time = 0.0;
uniform vec3 tint : source_color = vec3(0.5, 1.0, 0.3);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ring(float r, float at, float w) { return smoothstep(w, w * 0.25, abs(r - at)); }
float line(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d = b - a;
	return smoothstep(w, w * 0.25, length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float v = ring(r, 0.93, 0.018) + ring(r, 0.72, 0.014) + ring(r, 0.36, 0.012);
	// letters nobody can read, walking round between the two outer rings
	float turned = (a + time * 0.35) / 6.2831853 * 22.0;
	vec2 cell = vec2(fract(turned) - 0.5, (r - 0.825) / 0.16);
	float id = mod(floor(turned), 22.0);
	vec2 q = vec2(cell.x * 1.5, cell.y);
	float glyph = line(q, vec2(-0.15, -0.38), vec2(-0.15 + 0.3 * step(0.5, hash(vec2(id, 1.0))), 0.38), 0.10);
	glyph += line(q, vec2(-0.18, 0.38 - 0.5 * hash(vec2(id, 2.0))), vec2(0.20, 0.30 - 0.6 * hash(vec2(id, 3.0))), 0.10);
	glyph += line(q, vec2(0.18, -0.38), vec2(-0.12, 0.2 - 0.5 * hash(vec2(id, 4.0))), 0.10) * step(0.4, hash(vec2(id, 5.0)));
	v += glyph;
	// two triangles, turning the other way
	for (int n = 0; n < 6; n++) {
		float b = float(n) * 1.0471976 - time * 0.2;
		v += line(p, vec2(cos(b), sin(b)) * 0.72, vec2(cos(b + 2.0943951), sin(b + 2.0943951)) * 0.72, 0.014);
	}
	float drawn = smoothstep(0.0, 0.06, grown * 1.06 - fract(a / 6.2831853 + 0.5 + r * 0.5));
	float haze = (1.0 - smoothstep(0.0, 1.0, r)) * 0.22 * grown;
	ALBEDO = tint * (min(v, 1.3) * drawn + haze);
	ALPHA = 1.0;
}"

const PILLAR := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 0.0;
uniform float time = 0.0;
uniform vec3 tint : source_color = vec3(0.6, 1.0, 0.4);
void fragment() {
	float up = 1.0 - UV.y;
	float streak = 0.5 + 0.25 * sin(UV.x * 69.115 + sin(up * 3.0 - time * 2.5) * 2.0) + 0.25 * sin(UV.x * 31.416 - time * 1.7);
	float soft = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = tint * power * streak * soft * pow(1.0 - up, 1.6) * smoothstep(0.0, 0.05, up);
	ALPHA = 1.0;
}"

const TWINKLE := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float star = max(0.0, 1.0 - p.x * 11.0 / max(1.0 - p.y, 0.001)) * (1.0 - p.y) + max(0.0, 1.0 - p.y * 11.0 / max(1.0 - p.x, 0.001)) * (1.0 - p.x);
	ALBEDO = vec3(1.0, 0.97, 0.85) * (star * 1.6 + exp(-dot(p, p) * 22.0));
	ALPHA = 1.0;
}"

var game: Node
var keeper: Node3D
var time := 0.0
var _camera := Camera3D.new()
var _set := Node3D.new()                 # everything here that stands in the valley
var _runes := ShaderMaterial.new()
var _pillar := ShaderMaterial.new()
var _sparks := MultiMesh.new()
var _star := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _face_light := OmniLight3D.new()
var _shine := StandardMaterial3D.new()
var _crowd: Array = []
var _hour := 0.0
var _told := {}
var _white := ColorRect.new()
var _black := ColorRect.new()
var _bars: Array = []
var _line := Look.words("", 27, Look.bold())
var _skip := Look.row(8)

func setup(owner_game: Node) -> void:
	game = owner_game
	keeper = game.keeper
	layer = 5
	_build_screen()
	keeper.get_parent().add_child(_set)
	var flat := PlaneMesh.new()
	flat.size = Vector2(4.6, 4.6)
	_shader(_runes, RUNES)
	_part(flat, _runes, STAGE + Vector3(0, 0.09, 0))
	var tall := CylinderMesh.new()
	tall.top_radius = 1.0
	tall.bottom_radius = 0.95
	tall.height = 7.0
	tall.cap_top = false
	tall.cap_bottom = false
	tall.radial_segments = 40
	_shader(_pillar, PILLAR)
	_part(tall, _pillar, STAGE + Vector3(0, 3.5, 0))
	var speck := SphereMesh.new()
	speck.radius = 0.5
	speck.height = 1.0
	speck.radial_segments = 8
	speck.rings = 4
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.use_colors = true
	_sparks.mesh = speck
	_sparks.instance_count = SPARKS
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.disable_fog = true
	var many := MultiMeshInstance3D.new()
	many.multimesh = _sparks
	many.material_override = glow
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	many.custom_aabb = AABB(Vector3(-8, -2, -5), Vector3(16, 12, 16))
	_set.add_child(many)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	var twinkle := ShaderMaterial.new()
	_shader(twinkle, TWINKLE)
	_star.mesh = quad
	_star.material_override = twinkle
	_star.visible = false
	add_child(_star)
	_light.light_color = Color("9dff6e")
	_light.omni_range = 9.0
	_light.position = STAGE + Vector3(0, 2.4, 0.9)
	_set.add_child(_light)
	_face_light.light_color = Color("ffe2b8")
	_face_light.omni_range = 4.5
	_face_light.position = STAGE + Vector3(0.7, 2.0, 2.4)
	_set.add_child(_face_light)
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shine.albedo_color = Color(0.9, 1.0, 0.75, 0.0)
	_shine.grow = true
	_shine.grow_amount = 0.004
	_shine.disable_fog = true
	for row in [[4, Vector3(3.3, 0, 0.4)], [8, Vector3(2.75, 0, 1.4)], [1, Vector3(3.9, 0, 1.5)], [5, Vector3(3.2, 0, 2.3)]]:
		var one := Folk.new()                # they were only passing
		one.be(row[0])
		_set.add_child(one)
		one.position = STAGE + row[1]
		one.facing_spot = _set.to_global(STAGE + Vector3(0, 1.2, 0))
		one.rotation.y = atan2(-row[1].x, -row[1].z)
		_crowd.append(one)
	keeper.begin_spell(_shine)
	_hour = game.day.hour
	_camera.far = 900.0
	_camera.cull_mask &= ~game.MapView.PAINT
	add_child(_camera)
	_camera.make_current()
	game.player.frozen = true
	update(0.0)

func _shader(mat: ShaderMaterial, code: String) -> void:
	mat.shader = Shader.new()
	mat.shader.code = code

func _part(mesh: Mesh, mat: Material, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(node)

func _build_screen() -> void:
	var root := Control.new()
	root.theme = Look.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row in [[_white, Color("fdfbe6")], [_black, Color.BLACK]]:
		row[0].color = row[1]
		row[0].color.a = 0.0
		row[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(row[0])
		row[0].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for low in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		_bars.append(bar)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -92
	_line.offset_bottom = 0
	_skip.add_child(Look.key("Space", 14))
	_skip.add_child(Look.words("Skip", 16, null, Look.QUIET))
	root.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		finish()

func _once(sound: String, at: float, pitch := 1.0, softer := 0.0) -> void:
	var key := "%s%s" % [sound, at]
	if time >= at and not _told.has(key):
		_told[key] = true
		game.sfx.play(sound, pitch, softer)

func update(delta: float) -> void:
	delta = minf(delta, 0.1)
	time += delta
	var t := time
	# he takes the light out of the day, and gives it back as a new morning
	if t >= FLASH:
		game.day.held = 0.085
	elif _hour < 0.76:
		game.day.held = lerpf(_hour, 0.76, smoothstep(5.0, 9.5, t))
	else:
		game.day.held = _hour
	var power := smoothstep(9.0, FLASH, t) if t < FLASH else maxf(1.0 - (t - FLASH) / 1.6, 0.0)
	_runes.set_shader_parameter("grown", smoothstep(5.2, 9.4, t) if t < FLASH else maxf(1.0 - (t - FLASH) / 2.4, 0.0))
	_runes.set_shader_parameter("time", t * 0.6 + power * power * 6.0)
	_runes.set_shader_parameter("tint", Color("7dff4a").lerp(Color("ffd877"), smoothstep(15.5, FLASH, t)))
	_pillar.set_shader_parameter("power", power * 0.9)
	_pillar.set_shader_parameter("time", t)
	_pillar.set_shader_parameter("tint", Color("8dff5a").lerp(Color("ffe39a"), smoothstep(15.5, FLASH, t)))
	_light.light_energy = (smoothstep(5.2, 9.0, t) * 1.2 + power * 3.2) * (1.0 + sin(t * 7.0) * 0.06) if t < FLASH else power * 4.4
	_light.light_color = Color("9dff6e").lerp(Color("ffe39a"), smoothstep(15.5, FLASH, t))
	_face_light.light_energy = 0.45 * smoothstep(FLASH, 20.0, t)
	_shine.albedo_color.a = pow(smoothstep(12.5, FLASH - 0.4, t), 1.6) if t < FLASH else maxf(1.0 - (t - FLASH) / 1.5, 0.0)
	if t >= FLASH and not _told.has("changed"):
		_told.changed = true
		game.now_beautiful()
	keeper.spell(t, delta, power)
	_place_sparks(t)
	for n in _crowd.size():
		_crowd[n].mood = "cheer" if t > 24.6 + n * 0.17 else "watch"
	_once("wave", 5.2, 0.6)
	_once("chime", 9.0, 0.6, 4.0)
	_once("wave", 12.8, 0.8)
	_once("wave", 16.6, 1.1)
	_once("chime", FLASH, 1.0)
	_once("bell", FLASH, 1.5, 5.0)
	_once("bell", 22.3, 3.0, 6.0)
	_film(t)
	_twinkle(t)
	_write(t)
	if t >= LENGTH:
		finish()

## Where each speck of magic is: out of the jar, up and round him, and away.
func _place_sparks(t: float) -> void:
	var from := t - FLASH
	var eye := _set.to_local(_camera.global_position)
	for k in SPARKS:
		var one := float(k) / SPARKS
		var odd := fmod(k * 0.618034, 1.0)
		var at := Vector3.ZERO
		var big := 0.0
		var colour := Color("a6ff70").lerp(Color("f4ffd0"), odd)
		if t < FLASH and t > 8.6 + one * 5.0:
			var s := fposmod((t - 8.6) * (0.20 + smoothstep(12.0, FLASH, t) * 0.12) + one, 1.0)
			var a := s * 13.0 + odd * 0.9 + 2.4
			var round_ := STAGE + Vector3(cos(a) * lerpf(1.15, 0.45, s), 0.25 + s * 2.7, sin(a) * lerpf(1.15, 0.45, s))
			var out := smoothstep(0.0, 0.22, s)
			at = (JAR_OUT + Vector3(0, 0.62 + sin(out * PI) * 0.5, 0)).lerp(round_, out)
			big = 0.022 + 0.038 * odd * sin(s * PI)
			colour = colour.lerp(Color("ffe39a"), smoothstep(15.0, FLASH, t))
		elif from >= 0.0 and from < 7.0:         # it bursts, and comes down like petals
			var way := Vector3(cos(k * 2.399963), lerpf(-0.25, 1.0, one), sin(k * 2.399963)).normalized()
			var gone := (1.0 - exp(-2.4 * from)) * lerpf(1.6, 4.4, odd)
			at = STAGE + Vector3(0, 1.7, 0) + way * gone + Vector3(sin(from * 1.7 + k) * 0.16, -from * lerpf(0.12, 0.34, one), cos(from * 1.3 + k) * 0.16)
			at.y = maxf(at.y, 0.06)
			big = (0.024 + 0.034 * odd) * (1.0 - smoothstep(4.0 + odd * 2.0, 5.0 + odd * 2.0, from)) * (0.75 + 0.25 * sin(t * 9.0 + k))
			colour = Color("ffe9ad").lerp(Color("ffb7c9"), odd * odd)
		big *= smoothstep(0.3, 2.4, at.distance_to(eye))        # none of them fills the picture
		_sparks.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * maxf(big, 0.0001)), at))
		_sparks.set_instance_color(k, colour)

## The smile catches the light.
func _twinkle(t: float) -> void:
	var f := (t - 22.2) / 0.9
	_star.visible = f > 0.0 and f < 1.0
	if _star.visible:
		var mouth: Vector3 = keeper._body.at("Mouth")
		_star.global_position = mouth + (_camera.global_position - mouth).normalized() * 0.10
		_star.look_at(_camera.global_position + Vector3(0.0001, 0, 0), Vector3.UP, true)
		_star.rotate_object_local(Vector3.BACK, f * 0.9)
		_star.scale = Vector3.ONE * maxf(sin(f * PI), 0.001)

func _film(t: float) -> void:
	var shot := 0
	for n in CUTS.size():
		if t >= CUTS[n]:
			shot = n
	var end: float = CUTS[shot + 1] if shot + 1 < CUTS.size() else LENGTH
	var f: float = (t - CUTS[shot]) / (end - CUTS[shot])
	var s := smoothstep(0.0, 1.0, f)
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var fov := 50.0
	match shot:
		0:   # behind the bench, hugging the jar
			from = Vector3(-0.35, 1.72, 1.75).lerp(Vector3(-0.55, 1.62, 1.35), s)
			to = Vector3(-0.8, 1.38, -0.3)
			fov = 46.0
		1:   # out in front; the rings draw themselves
			from = STAGE + Vector3(1.0, 1.9, 4.3).lerp(Vector3(0.5, 1.6, 3.4), s)
			to = STAGE + Vector3(-0.1, 0.95, 0)
		2:   # from low down, his face over the light
			from = STAGE + Vector3(0.95, 0.75, 1.75).lerp(Vector3(0.45, 0.85, 1.5), s)
			to = STAGE + Vector3(-0.05, 1.32, 0.1)
		3:   # all of it: up he goes
			from = STAGE + Vector3(-1.0, 1.9, 4.7).lerp(Vector3(-0.3, 1.7, 5.3), s)
			to = STAGE + Vector3(0.45, 1.65, 0)
			fov = 56.0
		4:   # new boots, and slowly up to the face
			var climb := smoothstep(0.0, 0.46, f)
			from = STAGE + Vector3(0.55, 0.55, 1.75).lerp(Vector3(0.28, 1.72, 1.15), climb)
			to = STAGE + Vector3(0, 0.35, 0).lerp(Vector3(0, 1.66, 0.05), climb)
			fov = 44.0
		5:   # Button is not so sure
			from = Vector3(0.75, 1.42, 1.25).lerp(Vector3(0.82, 1.38, 1.05), s)
			to = Vector3(1.02, 1.24, 0.02)
			fov = 40.0
		6:   # the neighbours are
			from = STAGE + Vector3(0.5, 1.6, 3.4).lerp(Vector3(0.7, 1.6, 3.1), s)
			to = STAGE + Vector3(3.0, 1.05, 1.2)
			fov = 58.0
		7:   # a bow, to you
			from = STAGE + Vector3(0.15, 1.6, 2.9).lerp(Vector3(0.1, 1.62, 2.5), s)
			to = STAGE + Vector3(0, 1.3, 0)
	_camera.fov = fov
	_camera.look_at_from_position(_set.to_global(from), _set.to_global(to))

func _write(t: float) -> void:
	_line.text = ""
	for row: Array in LINES:
		if t >= row[0] and t < row[1]:
			_line.text = row[2]
			_line.modulate.a = minf(minf((t - row[0]) / 0.4, (row[1] - t) / 0.4), 1.0)
	# one slow swell of light, never a flicker
	_white.color.a = 0.80 * smoothstep(FLASH - 0.9, FLASH, t) * (1.0 - smoothstep(FLASH + 0.1, FLASH + 1.7, t))
	var black := 1.0 - smoothstep(0.0, 0.5, t)
	black = maxf(black, 1.0 - clampf(absf(t - CUTS[1]) / 0.35, 0.0, 1.0))
	black = maxf(black, smoothstep(LENGTH - 0.6, LENGTH, t))
	_black.color.a = black
	_bars[0].offset_bottom = 64.0
	_bars[1].offset_top = -92.0

## True while a line of his is on screen.
static func speaking(t: float) -> bool:
	for row: Array in LINES:
		if t >= row[0] + 0.1 and t < row[1] - 0.9:
			return true
	return false

func finish() -> void:
	if game.spell != self:
		return
	game.spell = null
	game.now_beautiful()
	game.day.held = -1.0
	game.day.show_hour()
	keeper.end_spell()
	_set.queue_free()
	game.player.frozen = false
	game.player.camera.make_current()
	game.spell_over()
	queue_free()
