import bpy

from render_kit.palette import lin


def principled(name, hexc, rough, metal=0.0, spec=0.5, sheen=0.0, bump=0.0, bump_scale=6.0, coat=0.0, coat_rough=0.1):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = lin(hexc) if isinstance(hexc, str) else hexc
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Specular IOR Level"].default_value = spec
    bsdf.inputs["Sheen Weight"].default_value = sheen
    bsdf.inputs["Sheen Roughness"].default_value = 0.6
    bsdf.inputs["Coat Weight"].default_value = coat
    bsdf.inputs["Coat Roughness"].default_value = coat_rough
    if bump > 0:
        coords = tree.nodes.new("ShaderNodeTexCoord")
        noise = tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = bump_scale
        noise.inputs["Detail"].default_value = 6.0
        bumps = tree.nodes.new("ShaderNodeBump")
        bumps.inputs["Strength"].default_value = bump
        bumps.inputs["Distance"].default_value = 0.05
        tree.links.new(coords.outputs["Object"], noise.inputs["Vector"])
        tree.links.new(noise.outputs["Fac"], bumps.inputs["Height"])
        tree.links.new(bumps.outputs["Normal"], bsdf.inputs["Normal"])
    return material


def emissive(name, hexc, strength, base):
    material = principled(name, base, 0.35)
    bsdf = material.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Emission Color"].default_value = lin(hexc)
    bsdf.inputs["Emission Strength"].default_value = strength
    return material


def brushed_metal(name, grey, rough, metal):
    material = principled(name, (grey, grey, grey * 0.98, 1), rough, metal=metal)
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    coords = tree.nodes.new("ShaderNodeTexCoord")
    brush = tree.nodes.new("ShaderNodeMapping")
    brush.inputs["Scale"].default_value = (0.05, 6.0, 1.0)
    noise = tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 8.0
    noise.inputs["Detail"].default_value = 8.0
    tree.links.new(coords.outputs["Object"], brush.inputs[0])
    tree.links.new(brush.outputs[0], noise.inputs[0])
    roughness = tree.nodes.new("ShaderNodeMapRange")
    roughness.inputs[3].default_value = rough * 0.75
    roughness.inputs[4].default_value = rough * 1.3
    tree.links.new(noise.outputs[0], roughness.inputs[0])
    tree.links.new(roughness.outputs[0], bsdf.inputs["Roughness"])
    return material


def object_xy(tree):
    coords = tree.nodes.new("ShaderNodeTexCoord")
    split = tree.nodes.new("ShaderNodeSeparateXYZ")
    tree.links.new(coords.outputs["Object"], split.inputs[0])
    flat = tree.nodes.new("ShaderNodeCombineXYZ")
    tree.links.new(split.outputs["X"], flat.inputs[0])
    tree.links.new(split.outputs["Y"], flat.inputs[1])
    return flat.outputs[0]


def vector_length(tree, vector):
    length = tree.nodes.new("ShaderNodeVectorMath")
    length.operation = "LENGTH"
    tree.links.new(vector, length.inputs[0])
    return length.outputs["Value"]


def radial(tree):
    return vector_length(tree, object_xy(tree))


def lens_glow_ramp(tree):
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = lin("#FFB070")
    ramp.color_ramp.elements[1].color = lin("#C81E08")
    ramp.color_ramp.elements.new(0.45).color = lin("#F2502A")
    return ramp
