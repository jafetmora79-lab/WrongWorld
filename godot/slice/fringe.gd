extends Node
## Stands real fronds in the moss close to you, so what you reach for has depth
## and a ragged edge. It is only a picture: the coat and its mask decide what is
## there, and a tuft shrinks with the point it grows on.

const Quality := preload("res://slice/quality.gd")
const Growth := preload("res://slice/infestation.gd")
const STEP := 1.4                # metres you move before it is laid out afresh
const REACH := [0.0, 7.0, 10.0]  # by how much is drawn
const THICK := [0.0, 13.0, 22.0]  # tufts to a square metre
const FLOATS := 20

var game: Node
var _level := -1
var _beds := {}                  # piece -> {node, mat, cells, at}
static var _tuft: ArrayMesh

func setup(owner_game: Node) -> void:
	game = owner_game

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if game != null and camera != null:
		look(camera.global_position)

func look(eye: Vector3, at_once := false) -> void:
	var level: int = Quality.row().fronds
	if level != _level:
		_level = level
		for bed: Dictionary in _beds.values():
			bed.node.queue_free()
		_beds.clear()
	var budget := 100000 if at_once else 10       # new cells a frame: walking never waits for this
	for part: Dictionary in game.hand.parts.values():
		var here: Vector3 = part.node.global_transform.affine_inverse() * eye
		var reach: float = REACH[level]
		var near: bool = level > 0 and here.distance_to(here.clamp(part.box.position, part.box.end)) < reach and part.sprig_node.visible
		if not near:
			if _beds.has(part.name):
				_beds[part.name].node.visible = false
			continue
		if not _beds.has(part.name):
			_beds[part.name] = _bed(part, reach)
		var bed: Dictionary = _beds[part.name]
		bed.node.visible = true
		bed.mat.set_shader_parameter("eye", here)
		if not at_once and not bed.short and here.distance_to(bed.at) < STEP:
			continue
		budget = _lay(part, bed, here, reach, budget)

func _bed(part: Dictionary, reach: float) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _shape()
	mm.custom_aabb = part.box.grow(2.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://slice/fringe.gdshader")
	mat.set_shader_parameter("mask", part.texture)
	mat.set_shader_parameter("reach", reach)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2
	part.node.add_child(node)
	return {"node": node, "mat": mat, "cells": {}, "at": Vector3.INF, "short": true}

## Gathers the tufts of every cell in reach; each cell is worked out only once.
func _lay(part: Dictionary, bed: Dictionary, here: Vector3, reach: float, budget: int) -> int:
	var all := PackedFloat32Array()
	var size: float = game.hand.BUCKET
	var low := Vector3i(((here - Vector3.ONE * reach) / size).floor())
	var high := Vector3i(((here + Vector3.ONE * reach) / size).floor())
	var short := false
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for z in range(low.z, high.z + 1):
				var cell := Vector3i(x, y, z)
				if not part.buckets.has(cell) or ((Vector3(cell) + Vector3.ONE * 0.5) * size).distance_to(here) > reach + size:
					continue
				if not bed.cells.has(cell):
					if budget <= 0:
						short = true
						continue
					budget -= 1
					bed.cells[cell] = _sow(part, part.buckets[cell])
				all.append_array(bed.cells[cell])
	var mm: MultiMesh = bed.node.multimesh
	if mm.instance_count != all.size() / FLOATS:
		mm.instance_count = all.size() / FLOATS
	if not all.is_empty():
		mm.buffer = all
	bed.short = short
	bed.at = here
	return budget

func _sow(part: Dictionary, points: PackedInt32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = points[0] * 7 + 3
	for i in points:
		var kind: int = part.kind[i]
		if not part.has[i] or kind > Growth.ROOTED:
			continue
		var share: float = part.share[i]
		var want: float = clampf(share, 0.0, 1.2) * THICK[_level] * (1.0 if kind == Growth.SOFT else 0.8)
		var many := int(want) + int(rng.randf() < fmod(want, 1.0))
		var n: Vector3 = part.normals[i]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := n.cross(u)
		var wide := sqrt(share) * 0.62
		for k in many:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * wide
			var at: Vector3 = part.vertices[i] + u * cos(a) * r + v * sin(a) * r + n * (part.coat[i].x * 1.02 - 0.01)
			var s := rng.randf_range(0.75, 1.35) * clampf(part.coat[i].x * 2.6, 0.45, 1.1)
			var lean := (n + (u * rng.randf_range(-0.4, 0.4) + v * rng.randf_range(-0.4, 0.4))).normalized()
			var turn := Basis(Quaternion(Vector3.UP, lean)) if lean.y > -0.99 else Basis(Vector3.RIGHT, PI)
			var b := (turn * Basis(Vector3.UP, rng.randf() * TAU)).scaled_local(Vector3.ONE * s)
			out.append_array([b.x.x, b.y.x, b.z.x, at.x, b.x.y, b.y.y, b.z.y, at.y, b.x.z, b.y.z, b.z.z, at.z,
				at.x, at.y, at.z, 1.0, i % 256, i / 256, part.coat[i].y, rng.randf()])
	return out

## A dozen little fronds bending out of one root.
static func _shape() -> ArrayMesh:
	if _tuft != null:
		return _tuft
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var at := 0
	for n in 11:
		var a := n * 2.39996
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var long := rng.randf_range(0.15, 0.27)
		var bend := rng.randf_range(0.35, 1.1)
		var root := out * sqrt(n / 11.0) * 0.12 - Vector3(0, 0.05, 0)
		for r in 3:
			var t := r / 2.0
			var here := root + Vector3.UP * long * (t - 0.42 * bend * t * t) + out * long * bend * t * t * 0.8
			for s in [-1.0, 1.0]:
				st.set_normal((Vector3.UP + out * 0.5).normalized())
				st.set_uv(Vector2(0.5 + s * 0.5, t))
				st.set_uv2(Vector2(n * 0.09, 0))
				st.add_vertex(here + side * s * long * 0.17)
		for r in 2:
			for m: int in [0, 2, 1, 1, 2, 3]:
				st.add_index(at + r * 2 + m)
		at += 6
	_tuft = st.commit()
	return _tuft
