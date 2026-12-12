import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
sys.path.insert(0, HERE)

import bpy
from mathutils import Vector

from deck_layers import CAM_Y, LAYERS
from deck_materials import deck_materials
from deck_parts import (build_catchers, build_head, build_interior, build_labels, build_lamp, build_reels,
                        build_shell, build_window, window_outline)
from deck_shapes import CUTTER
from layer_tags import LayerTags
from render_kit import scene
from render_kit.meshes import link

PX_PER_PT = 4
CANVAS = (176.0, 96.0)


def add_camera(deck_scene):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = CANVAS[0]
    cam_data.sensor_fit = "HORIZONTAL"
    cam_data.clip_start, cam_data.clip_end = 1, 400
    cam = link(bpy.data.objects.new("cam", cam_data))
    cam.location = (0, CAM_Y, 200)
    deck_scene.camera = cam


def add_lights():
    key = bpy.data.lights.new("key", "SUN")
    key.energy = 1.55
    key.angle = math.radians(22)
    key_ob = link(bpy.data.objects.new("key", key))
    key_ob.rotation_euler = Vector((-1.0, 1.0, 2.6)).normalized().to_track_quat("Z", "Y").to_euler()

    overhead = bpy.data.lights.new("top", "SUN")
    overhead.energy = 1.55
    overhead.angle = math.radians(30)
    link(bpy.data.objects.new("top", overhead))

    edge = bpy.data.lights.new("edge", "AREA")
    edge.shape = "RECTANGLE"
    edge.size, edge.size_y = 420, 140
    edge.energy = 3.0e6
    edge_ob = link(bpy.data.objects.new("edge", edge))
    edge_ob.location = (-60, CAM_Y + 150, 70)
    edge_ob.rotation_euler = (Vector((0, CAM_Y, 0)) - edge_ob.location).to_track_quat("-Z", "Y").to_euler()
    edge_ob.visible_diffuse = False
    edge_ob.visible_transmission = False


def add_sheen_card():
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, CAM_Y, 40))
    card = bpy.context.object
    card.name = "sheen_card"
    card.scale = (CANVAS[0] * 1.6, CANVAS[1] * 2.4, 1)
    card.visible_camera = False
    card.visible_diffuse = False
    card.visible_shadow = False
    card.data.materials.append(sheen_mat())
    card["layer"] = "light"


def sheen_mat():
    material = bpy.data.materials.new("sheen")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    glow = tree.nodes.new("ShaderNodeEmission")
    coords = tree.nodes.new("ShaderNodeTexCoord")
    split = tree.nodes.new("ShaderNodeSeparateXYZ")
    tree.links.new(coords.outputs["Generated"], split.inputs[0])
    diagonal = tree.nodes.new("ShaderNodeMath")
    diagonal.operation = "SUBTRACT"
    tree.links.new(split.outputs["Y"], diagonal.inputs[0])
    tree.links.new(split.outputs["X"], diagonal.inputs[1])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (0.03, 0.03, 0.03, 1)
    ramp.color_ramp.elements[1].position = 0.7
    ramp.color_ramp.elements[1].color = (4.5, 4.5, 4.4, 1)
    tree.links.new(diagonal.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], glow.inputs[0])
    tree.links.new(glow.outputs[0], output.inputs[0])
    return material


def build(tags):
    materials = deck_materials()
    window = window_outline()
    build_shell(tags, window, materials)
    build_interior(tags, materials)
    build_reels(tags, materials)
    build_head(tags, materials)
    build_window(tags, window)
    build_lamp(tags)
    build_labels(tags)
    build_catchers(tags, window)


def render_layer(spec, tags, folder):
    deck_scene = bpy.context.scene
    deck_scene.camera.location.y = spec.cam_y
    visible = tags.objects(spec.visible)
    holdouts = tags.objects(spec.holdouts)
    staged = visible | tags.objects(spec.casters) | holdouts
    for ob in deck_scene.objects:
        stage(ob, spec.lights, visible, holdouts, staged)
    deck_scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = spec.world
    scene.render(os.path.join(folder, spec.name + ".png"))
    print("RENDERED", spec.name)


def stage(ob, lights, visible, holdouts, staged):
    if ob.type == "LIGHT":
        ob.hide_render = ob.name not in lights
        return
    if ob.type == "CAMERA":
        return
    if ob.name == "sheen_card":
        ob.hide_render = "card" not in lights
        return
    if ob["layer"] == CUTTER or ob.name not in staged:
        ob.hide_render = True
        return
    ob.hide_render = False
    ob.visible_camera = ob.name in visible or ob.name in holdouts
    ob.is_holdout = ob.name in holdouts
    ob.visible_shadow = ob.name not in holdouts


def setup_deck_scene(samples):
    deck_scene = scene.setup_scene(samples, int(CANVAS[0] * PX_PER_PT), int(CANVAS[1] * PX_PER_PT), transparent=True)
    deck_scene.cycles.transparent_max_bounces = 16
    add_camera(deck_scene)
    add_lights()
    add_sheen_card()


def main(args):
    folder = os.path.abspath(args[0])
    samples = int(args[1])
    only = set(args[2:])
    os.makedirs(folder, exist_ok=True)
    setup_deck_scene(samples)
    tags = LayerTags()
    build(tags)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, "deck.blend"))
    for spec in LAYERS:
        if not only or spec.name in only:
            render_layer(spec, tags, folder)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:])
