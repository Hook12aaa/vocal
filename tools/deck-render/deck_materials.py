from dataclasses import dataclass

import bpy

from render_kit.materials import brushed_metal, lens_glow_ramp, object_xy, principled, radial, vector_length
from render_kit.palette import BODY, FLOOR, LENS, NYLON, OXIDE, lin

ACCENT = "#2D4E9E"
GRAPHITE = "#3A3B3E"
LABEL = "#F3C623"
WINDOW_BASE_OPACITY = 0.2


@dataclass(frozen=True)
class DeckMaterials:
    body: bpy.types.Material
    floor: bpy.types.Material
    accent: bpy.types.Material
    nylon: bpy.types.Material
    oxide: bpy.types.Material
    screw: bpy.types.Material
    alu: bpy.types.Material
    steel: bpy.types.Material
    graphite: bpy.types.Material
    headface: bpy.types.Material
    ink: bpy.types.Material


def deck_materials():
    return DeckMaterials(
        body=principled("body", BODY, 0.62, spec=0.32, sheen=0.35, bump=0.12, bump_scale=9),
        floor=principled("floor", FLOOR, 0.7, spec=0.3, sheen=0.25, bump=0.08, bump_scale=9),
        accent=principled("accent", ACCENT, 0.55, spec=0.35, sheen=0.3, bump=0.08, bump_scale=9),
        nylon=principled("nylon", NYLON, 0.5, spec=0.4, sheen=0.1),
        oxide=principled("oxide", OXIDE, 0.45, spec=0.45),
        screw=principled("screw", "#55524D", 0.4, metal=0.85),
        alu=brushed_metal("alu", 0.36, 0.4, 0.5),
        steel=principled("steel", (0.6, 0.6, 0.59, 1), 0.35, metal=0.6),
        graphite=principled("graphite", GRAPHITE, 0.38, metal=0.6, spec=0.4),
        headface=principled("headface", "#9C9A96", 0.22, metal=1.0),
        ink=principled("ink", "#2E2C29", 0.8),
    )


def pack_mat():
    material = principled("pack", OXIDE, 0.72, spec=0.18)
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    xy = object_xy(tree)
    radius = vector_length(tree, xy)
    rings = tree.nodes.new("ShaderNodeTexWave")
    rings.wave_type = "RINGS"
    rings.inputs["Scale"].default_value = 3.2
    rings.inputs["Distortion"].default_value = 0.0
    radius_vector = tree.nodes.new("ShaderNodeCombineXYZ")
    tree.links.new(radius, radius_vector.inputs[0])
    tree.links.new(xy, rings.inputs["Vector"])
    grain = tree.nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 1.6
    grain.inputs["Detail"].default_value = 2.0
    tree.links.new(radius_vector.outputs[0], grain.inputs["Vector"])
    shade = tree.nodes.new("ShaderNodeMath")
    shade.operation = "MULTIPLY_ADD"
    shade.inputs[1].default_value = 0.35
    tree.links.new(rings.outputs["Fac"], shade.inputs[0])
    tree.links.new(grain.outputs["Fac"], shade.inputs[2])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[0].color = lin("#4E2814")
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = lin("#76421F")
    tree.links.new(shade.outputs[0], ramp.inputs["Fac"])
    tree.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def smoke_mat():
    material = bpy.data.materials.new("smoke")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    mix = tree.nodes.new("ShaderNodeMixShader")
    clear = tree.nodes.new("ShaderNodeBsdfTransparent")
    glass = tree.nodes.new("ShaderNodeBsdfPrincipled")
    glass.inputs["Base Color"].default_value = (0.004, 0.0034, 0.0028, 1)
    glass.inputs["IOR"].default_value = 1.585
    glass.inputs["Roughness"].default_value = 0.07
    glass.inputs["Specular IOR Level"].default_value = 0.4
    facing = tree.nodes.new("ShaderNodeLayerWeight")
    facing.inputs[0].default_value = 0.25
    opacity = tree.nodes.new("ShaderNodeMath")
    opacity.operation = "MAXIMUM"
    opacity.inputs[0].default_value = WINDOW_BASE_OPACITY
    tree.links.new(facing.outputs["Fresnel"], opacity.inputs[1])
    tree.links.new(opacity.outputs[0], mix.inputs[0])
    tree.links.new(clear.outputs[0], mix.inputs[1])
    tree.links.new(glass.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], output.inputs[0])
    return material


def lens_mat(lit, lens_radius):
    material = principled("lens_" + ("on" if lit else "off"), LENS, 0.25, coat=1.0, coat_rough=0.05)
    if not lit:
        return material
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    radius = radial(tree)
    across = tree.nodes.new("ShaderNodeMath")
    across.operation = "DIVIDE"
    across.inputs[1].default_value = lens_radius
    tree.links.new(radius, across.inputs[0])
    ramp = lens_glow_ramp(tree)
    tree.links.new(across.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.6
    return material


def label_mat():
    return principled("label", LABEL, 0.42, coat=0.35, coat_rough=0.3, bump=0.05, bump_scale=3)
