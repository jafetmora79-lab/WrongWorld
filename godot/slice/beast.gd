extends Skeleton3D
## A sculpted creature (assets/people/beasts.py) on joints that already move:
## each bone copies one of the nodes its script turns, frame by frame.

const Figure := preload("res://slice/figure.gd")

var _rig := []                    # [node, bone]

## `rig` is a list of [bone, the bone above or "", the node to follow].
func dress(name_: String, rig: Array) -> void:
	var made: Dictionary = Figure._sculpt(name_)
	for row: Array in rig:
		var n := add_bone(row[0])
		if row[1] != "":
			set_bone_parent(n, find_bone(row[1]))
		set_bone_rest(n, Transform3D(Basis(), made.rests[row[0]]))
		_rig.append([row[2], n])
	var body := MeshInstance3D.new()
	body.mesh = made.mesh
	body.skin = made.skin
	body.extra_cull_margin = 1.5
	add_child(body)
	body.skeleton = NodePath("..")
	follow()

func follow() -> void:
	for pair: Array in _rig:
		set_bone_pose(pair[1], (pair[0] as Node3D).transform)
