extends SceneTree
## Draws the pictures for the deeds (assets/deeds), and the icons Steam wants for its
## achievements (../store/steam: 256 pixels, one done and one still locked).
##   godot --path godot -s res://assets/make_deeds.gd      (needs a screen)

const Presents := preload("res://slice/presents.gd")
const Trinkets := preload("res://slice/trinkets.gd")
const Keepsakes := preload("res://slice/keepsakes.gd")
const Broom := preload("res://slice/broom.gd")
const Folk := preload("res://slice/folk.gd")
const Wares := preload("res://slice/wares.gd")
const Reading := preload("res://slice/reading.gd")
const Deeds := preload("res://slice/deeds.gd")

func _initialize() -> void:
	run()

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/deeds")
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Reading.air()
	view.add_child(world)
	for one: Array in [[Vector3(-0.8, 0.7, 0), Color("ffe6bd"), 1.35], [Vector3(-0.3, -2.4, 0), Color("a8c8ff"), 0.7]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation = one[0]
		lamp.light_color = one[1]
		lamp.light_energy = one[2]
		view.add_child(lamp)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 0.55, 2.35)
	camera.rotation.x = -0.23
	view.add_child(camera)
	var quilt := 0
	var turtle := 0
	for n in Presents.THINGS.size():
		quilt = n if Presents.THINGS[n].id == "quilt" else quilt
		turtle = n if Presents.THINGS[n].id == "turtle" else turtle
	for one: Array in [["bear", Trinkets.build("bear"), Vector3(0, 0.3, 0)], ["spyglass", Trinkets.build("spyglass"), Vector3(0, 0.5, 0)], ["horse", Keepsakes.build("horse"), Vector3(0, 0.4, 0)], ["parcel", Presents.parcel(1), Vector3(0, 0.6, 0)],
			["key", Presents.key(), Vector3(0.9, 0.2, 0)], ["bed", Presents.build(quilt), Vector3(0.8, 0.5, 0)], ["turtle", Presents.build(turtle), Vector3(0, 0.6, 0)], ["broom", Broom.model(), Vector3(0.75, 0.6, 0)], ["jar", Trinkets.build("comb") if "comb" in str(Trinkets.THINGS) else Keepsakes.build("chain_of_office"), Vector3(0.2, 0.3, 0)]]:
		var node: Node3D = one[1]
		var pivot := Node3D.new()
		var box: AABB = Wares.bounds(node)
		node.position -= box.get_center()
		pivot.add_child(node)
		pivot.rotation = one[2]
		var wide := maxf(box.size.x, box.size.z)
		pivot.scale = Vector3.ONE * 1.15 / maxf(lerpf(box.size.length(), maxf(wide, box.size.y), 0.3), 0.01)
		view.add_child(pivot)
		await shot(view, one[0])
		pivot.free()
	var pip := Folk.new()
	pip.be(5, "broom", 3)
	pip.mood = "owner"
	view.add_child(pip)
	pip.set_process(false)
	camera.position = Vector3(0.12, 1.12, 1.25)
	camera.rotation = Vector3(-0.05, 0.1, 0)
	await shot(view, "pip")
	pip.free()
	var him: Image = (load("res://assets/finish/portrait.jpg") as Texture2D).get_image()
	him.decompress()
	him.convert(Image.FORMAT_RGBA8)
	var s := mini(him.get_width(), him.get_height())
	him = him.get_region(Rect2i((him.get_width() - s) / 2, 0, s, s))
	him.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var half: Image = him.duplicate()
	for y in 256:
		for x in 256:
			var c := him.get_pixel(x, y)
			c.a = clampf(126.0 - Vector2(x - 127.5, y - 127.5).length(), 0.0, 1.0)
			him.set_pixel(x, y, c)
			if x < 128.0 + 9.0 * sin(y * 0.11) + 4.0 * sin(y * 0.31):              # the side still under moss
				var g := c.get_luminance()
				c = Color(0.10 + g * 0.52, 0.17 + g * 0.70, 0.06 + g * 0.24, c.a)
			half.set_pixel(x, y, c)
	him.save_png("res://assets/deeds/giant.png")
	half.save_png("res://assets/deeds/half.png")
	print("DEEDS drawn")
	if OS.get_environment("STEAM") != "":        # after an import, so that the pictures can be loaded
		var out := ProjectSettings.globalize_path("res://").path_join("../store/steam")
		DirAccess.make_dir_recursive_absolute(out)
		view.size = Vector2i(256, 256)
		for row: Array in Deeds.ALL:
			for yes: bool in [true, false]:
				var medal := Deeds.Medal.new(row[3], yes, 256.0)
				view.add_child(medal)
				medal.size = Vector2(256, 256)
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				view.get_texture().get_image().save_png("%s/%s%s.png" % [out, row[0], "" if yes else "_locked"])
				medal.free()
	quit()

func shot(view: SubViewport, name_: String) -> void:
	for n in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image = image.get_region(image.get_used_rect().grow(4))
	var most := maxi(image.get_width(), image.get_height())
	if most > 256:
		image.resize(image.get_width() * 256 / most, image.get_height() * 256 / most, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/deeds/%s.png" % name_)
