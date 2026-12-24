"""What every tool gets before it goes into the game: round things shaded round,
and a map in metres that runs along each piece, for the grain (slice/finish.gd)."""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector


def finish(obj, angle=38):
    work = bmesh.new()
    work.from_mesh(obj.data)
    # the pack cuts its meshes along every edge: sew each colour together again
    for colour in range(len(obj.data.materials)):
        corners = {v for f in work.faces if f.material_index == colour for v in f.verts}
        bmesh.ops.remove_doubles(work, verts=list(corners), dist=1e-5)
    work.faces.ensure_lookup_table()
    layer = work.loops.layers.uv.get("UVMap") or work.loops.layers.uv.new("UVMap")
    seen = set()
    for first in work.faces:
        if first.index in seen:
            continue
        piece, queue = [], [first]
        seen.add(first.index)
        while queue:
            face = queue.pop()
            piece.append(face)
            for edge in face.edges:
                for other in edge.link_faces:
                    if other.index not in seen:
                        seen.add(other.index)
                        queue.append(other)
        points = np.array([v.co[:] for f in piece for v in f.verts])
        _, axes = np.linalg.eigh(np.cov((points - points.mean(0)).T) + np.diag([1e-9, 2e-9, 3e-9]))
        along, wide, thin = (Vector(axes[:, k]) for k in (2, 1, 0))
        shift = (first.index % 17) * 0.037          # no two pieces with the same grain
        for face in piece:
            across = wide if abs(face.normal.dot(thin)) > abs(face.normal.dot(wide)) else thin
            if abs(face.normal.dot(along)) > 0.8:
                across, up = wide, thin
            else:
                up = along
            for loop in face.loops:
                loop[layer].uv = (loop.vert.co.dot(across) + shift, loop.vert.co.dot(up) + shift)
    work.to_mesh(obj.data)
    work.free()
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
