import math

import bpy

from render_kit import meshes
from render_kit.meshes import select_only

SLAB_BEVEL_RESOLUTION = 5
CYL_VERTS = 96
CUTTER = "cutter"


def outer(pts):
    return (pts, -1.0)


def hole(pts):
    return (pts, +1.0)


def slab(tags, name, loops, z0, h, bevel, material, layer):
    return tags.tag(meshes.slab(name, loops, z0, h, bevel, SLAB_BEVEL_RESOLUTION, material), layer)


def cyl(tags, name, r, z0, h, material, layer, x=0.0, y=0.0, bevel=0.0, verts=CYL_VERTS):
    ob = meshes.cyl(name, r, z0, h, material, verts, x=x, y=y)
    if bevel > 0:
        rounding = ob.modifiers.new("bev", "BEVEL")
        rounding.width = bevel
        rounding.segments = 4
        rounding.limit_method = "ANGLE"
    smooth(ob)
    return tags.tag(ob, layer)


def prism(tags, name, pts, z0, z1, material, layer):
    return tags.tag(meshes.prism(name, pts, z0, z1, material), layer)


def cutter(tags, name, pts, z0, z1):
    return prism(tags, name, pts, z0, z1, None, CUTTER)


def catcher(tags, name, layer, pts, z):
    ob = prism(tags, name, pts, z - 0.01, z, None, layer)
    ob.is_shadow_catcher = True
    return ob


def smooth(ob):
    select_only(ob)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    if ob.type == "MESH" and any(modifier.type == "BOOLEAN" for modifier in ob.modifiers):
        weighted = ob.modifiers.new("wn", "WEIGHTED_NORMAL")
        weighted.mode = "FACE_AREA"
        weighted.weight = 100
        weighted.keep_sharp = True


def to_mesh(ob):
    select_only(ob)
    bpy.ops.object.convert(target="MESH")
    return bpy.context.active_object


def cut(tags, ob, tool):
    if tool.type == "CURVE":
        tool = to_mesh(tool)
    meshes.cut(ob, tool)
    tags.forget(tool.name)
