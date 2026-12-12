import math

import bmesh
import bpy

from render_kit.geometry import offset


def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def slab(name, loops, z0, h, bevel, bevel_resolution, material):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = max(0.0, h / 2 - bevel)
    curve.bevel_depth = bevel
    curve.bevel_resolution = bevel_resolution
    curve.resolution_u = 1
    for pts, grow in loops:
        spline = curve.splines.new("POLY")
        spline.points.add(len(pts) - 1)
        for point, (x, y) in zip(spline.points, offset(pts, grow * bevel)):
            point.co = (x, y, 0, 1)
        spline.use_cyclic_u = True
        spline.use_smooth = True
    ob = link(bpy.data.objects.new(name, curve))
    ob.location.z = z0 + h / 2
    ob.data.materials.append(material)
    return ob


def prism(name, pts, z0, z1, mat=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    base = [bm.verts.new((x, y, z0)) for x, y in pts]
    face = bm.faces.new(base)
    bmesh.ops.recalc_face_normals(bm, faces=[face])
    if face.normal.z > 0:
        face.normal_flip()
    extruded = bmesh.ops.extrude_face_region(bm, geom=[face])
    top = [v for v in extruded["geom"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=top, vec=(0, 0, z1 - z0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    ob = link(bpy.data.objects.new(name, mesh))
    if mat:
        ob.data.materials.append(mat)
    return ob


def cyl(name, r, z0, h, material, verts, x=0.0, y=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=(x, y, z0 + h / 2))
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(material)
    return ob


def select_only(ob):
    bpy.context.view_layer.objects.active = ob
    for selected in bpy.context.selected_objects:
        selected.select_set(False)
    ob.select_set(True)


def cut(ob, cutter):
    boolean = ob.modifiers.new("cut_" + cutter.name, "BOOLEAN")
    boolean.operation = "DIFFERENCE"
    boolean.solver = "EXACT"
    boolean.object = cutter
    cutter.hide_render = True
    cutter.hide_viewport = True


def apply_mods(ob, keep):
    select_only(ob)
    for modifier in list(ob.modifiers):
        if modifier.type not in keep:
            bpy.ops.object.modifier_apply(modifier=modifier.name)


def bevel_mod(ob, width, segs=3, angle=40):
    bevel = ob.modifiers.new("bevel", "BEVEL")
    bevel.width = width
    bevel.segments = segs
    bevel.limit_method = "ANGLE"
    bevel.angle_limit = math.radians(angle)
    for polygon in ob.data.polygons:
        polygon.use_smooth = True
    bevel.harden_normals = True
