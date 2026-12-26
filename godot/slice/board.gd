extends Node3D
## The village noticeboard, by the lane to the giant. It is always there, with its
## ordinary notices; the one that matters is `wanted`, which the opening film puts up
## and you take down. Faces +z.

const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Paper := preload("res://slice/paper.gd")

const AT := Vector3(50.9, 0, -49.6)
const TURN := 2.34               # toward whoever comes up the lane from the village
const WANTED := Vector3(0.03, 1.56, 0.065)
const WANTED_SIZE := Vector2(0.46, 0.60)

var wanted: MeshInstance3D

func _ready() -> void:
	position = AT
	rotation.y = TURN
	var kit := Kit.new(77)
	for x in [-1.36, 1.36]:
		kit.beam(Vector3(x, -0.3, -0.11), Vector3(x, 2.62, -0.11), 0.15, Houses.WOOD)
		kit.beam(Vector3(x, 0.0, -0.5), Vector3(x, 1.0, -0.11), 0.10, Houses.WOOD.darkened(0.15))
	kit.box(Vector3(2.60, 1.58, 0.02), Kit.put(Vector3(0, 1.535, -0.031)), Houses.WOOD.darkened(0.45))      # no daylight between the boards
	for n in 6:                              # and boards on the back of it, for whoever comes from the giant
		kit.box(Vector3(0.425, 1.56, 0.024), Kit.put(Vector3(-1.075 + n * 0.43, 1.535, -0.054)), kit.vary(Houses.PALE, 0.12))
	for n in 7:
		kit.box(Vector3(2.72, 0.215, 0.05), Kit.put(Vector3(0, 0.86 + n * 0.225, 0.0), Vector3(0, 0, 0.004 * (n % 3 - 1))), kit.vary(Houses.PALE, 0.16))
	kit.box(Vector3(2.9, 0.10, 0.11), Kit.put(Vector3(0, 0.72, 0.01)), Houses.WOOD)
	for side in [-1.0, 1.0]:                 # a little roof keeps the rain off
		kit.box(Vector3(3.3, 0.06, 0.52), Kit.put(Vector3(0, 2.63, side * 0.21 - 0.03), Vector3(side * 0.5, 0, 0)), Color("8a4a34"))
	kit.box(Vector3(3.34, 0.09, 0.10), Kit.put(Vector3(0, 2.76, -0.03)), Houses.WOOD)
	kit.block(Vector3(2.9, 2.6, 0.3), Kit.put(Vector3(0, 1.3, -0.03)))
	var leafy := Kit.new(78)
	for x in [-1.5, 1.45]:
		leafy.fern(Vector3(x, 0, 0.12), 0.45, 7, Color(0.17, 0.31, 0.06))
	for pair: Array in [[kit, Kit.material(0.0)], [leafy, Kit.leaves()]]:
		var node := MeshInstance3D.new()
		node.mesh = pair[0].mesh(pair[1])
		node.visibility_range_end = 130.0
		add_child(node)
	Kit.harden(self, kit.blocks)
	_pin(Vector3(-0.86, 1.72, 0.05), Vector2(0.42, 0.40), 0.05, Vector2i(336, 320), func(page: Control) -> void:
		Paper.write(page, "LOST", 70, 58, true)
		Paper.write(page, "One hen.", 135, 40)
		Paper.write(page, "Answers to Duchess.", 190, 30)
		Paper.write(page, "Bites.", 252, 40))
	_pin(Vector3(-0.66, 1.20, 0.05), Vector2(0.44, 0.34), -0.04, Vector2i(352, 272), func(page: Control) -> void:
		Paper.write(page, "TURNIPS", 72, 54, true)
		Paper.write(page, "Fresh. Mostly round.", 130, 30)
		Paper.write(page, "Ask at the mill", 186, 28)
		Paper.write(page, "(knock loudly)", 226, 26))
	_pin(Vector3(0.80, 1.70, 0.05), Vector2(0.44, 0.44), -0.06, Vector2i(352, 352), func(page: Control) -> void:
		Paper.write(page, "CHOIR", 68, 54, true)
		Paper.write(page, "Practice is moved", 128, 32)
		Paper.write(page, "to Thursday.", 170, 32)
		Paper.write(page, "The snoring is flat", 240, 30)
		Paper.write(page, "on Tuesdays.", 280, 30))
	_pin(Vector3(0.70, 1.17, 0.05), Vector2(0.40, 0.32), 0.07, Vector2i(320, 256), func(page: Control) -> void:
		Paper.write(page, "FOR SALE", 66, 48, true)
		Paper.write(page, "One rake.", 124, 34)
		Paper.write(page, "Used once.", 170, 34)
		Paper.write(page, "Now flat.", 216, 34))
	wanted = _pin(WANTED, WANTED_SIZE, 0.015, Vector2i(552, 720), func(page: Control) -> void:
		Paper.write(page, "CLEANER", 118, 100, true, Color("7a1f14"))
		Paper.write(page, "WANTED", 216, 100, true, Color("7a1f14"))
		page.draw_line(Vector2(90, 252), Vector2(462, 252), Paper.INK, 4.0)
		Paper.write(page, "One unusually large job.", 322, 40)
		Paper.write(page, "No experience required.", 390, 40)
		Paper.write(page, "Equipment not provided.", 458, 40)
		page.draw_line(Vector2(170, 500), Vector2(382, 500), Paper.INK, 3.0)
		Paper.write(page, "Enquire with the", 566, 40)
		Paper.write(page, "Town Wizard.", 636, 58, true))
	wanted.visible = false

func _pin(at: Vector3, size: Vector2, lean: float, pixels: Vector2i, draw: Callable) -> MeshInstance3D:
	var view := Paper.picture(pixels, draw, int(at.x * 100.0) + 500)
	add_child(view)
	var sheet := Paper.sheet(size, view)
	sheet.position = at
	sheet.rotation.z = lean
	sheet.visibility_range_end = 40.0
	add_child(sheet)
	var nail := MeshInstance3D.new()             # stays behind when the notice goes
	var ball := SphereMesh.new()
	ball.radius = 0.011
	ball.height = 0.022
	ball.radial_segments = 8
	ball.rings = 4
	nail.mesh = ball
	nail.material_override = preload("res://slice/craft.gd").made_of("metal")
	nail.position = at + Vector3(0, size.y * 0.5 - 0.025, 0.014)
	nail.visibility_range_end = 25.0
	add_child(nail)
	return sheet
