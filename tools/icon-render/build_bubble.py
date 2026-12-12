import os
import sys
from dataclasses import replace

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))

import build_icon as icon
from render_kit.materials import principled
from render_kit.scene import render, setup_scene

SAMPLES = 256
TILE_DP = 64
UNITS_PER_DP = 2 * icon.BODY_A / TILE_DP
BEZEL_RING = 2 * UNITS_PER_DP
LENS_R = 48.0
LAMP_XY = (296.0, 296.0)
SHELL = "#2A2C2F"
LENS_OFF = "#46423F"
LAYERS = ("stone", "pack", "hub", "lamp")

BUBBLE = replace(icon.VARIANTS["full"], lamp_xy=LAMP_XY, lens_r=LENS_R, bezel_r=LENS_R + BEZEL_RING)
SILHOUETTE = replace(icon.VARIANTS["small"], reel_xy=(0.0, 0.0))


def glow_mat(reel):
    material = icon.lens_mat(reel)
    material.name = "glow"
    tree = material.node_tree
    ramp = tree.nodes["Principled BSDF"].inputs["Emission Color"].links[0].from_socket
    hsv = tree.nodes.new("ShaderNodeSeparateColor")
    hsv.mode = "HSV"
    tree.links.new(ramp, hsv.inputs["Color"])
    emission = tree.nodes.new("ShaderNodeEmission")
    emission.inputs["Strength"].default_value = 1.0
    tree.links.new(hsv.outputs[2], emission.inputs["Color"])
    tree.links.new(emission.outputs["Emission"], tree.nodes["Material Output"].inputs["Surface"])
    return material


def lit_transparent_scene():
    blender_scene = setup_scene(SAMPLES, icon.CANVAS, icon.CANVAS, transparent=True)
    icon.add_camera(blender_scene)
    icon.add_lights()


def show(parts, layer):
    rank = LAYERS.index(layer)
    for name, objects in parts.items():
        in_front = rank > 0 and LAYERS.index(name) > rank
        for part in objects:
            part.visible_camera = name == layer or in_front
            part.is_holdout = in_front


def render_bubble(out):
    lit_transparent_scene()
    parts = icon.build_deck(BUBBLE)
    shell_material = principled("shell", SHELL, 0.6, spec=0.0)
    lens_off_material = principled("lens_off", LENS_OFF, 0.25, coat=1.0, coat_rough=0.05)
    bezel, lens = icon.build_lamp(BUBBLE, shell_material, lens_off_material)
    parts["lamp"] = [bezel, lens]
    for layer in ("stone", "pack", "hub"):
        show(parts, layer)
        render(os.path.join(out, f"bubble_{layer}.png"))
    show(parts, "lamp")
    render(os.path.join(out, "bubble_lamp_off.png"))
    bezel.is_holdout = True
    lens.data.materials[0] = glow_mat(BUBBLE)
    render(os.path.join(out, "bubble_lamp_glow.png"))


def render_silhouette(out):
    lit_transparent_scene()
    parts = icon.build_deck(SILHOUETTE)
    for part in parts["stone"]:
        part.visible_camera = False
    render(os.path.join(out, "reel_silhouette_small.png"))


def main(args):
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    render_bubble(out)
    render_silhouette(out)
    print("RENDERED bubble layers and silhouette")


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:])
