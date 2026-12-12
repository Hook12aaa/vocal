import bpy


def setup_scene(samples, width, height, transparent):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    blender_scene = bpy.context.scene
    blender_scene.render.engine = "CYCLES"
    use_metal_gpu(blender_scene)
    blender_scene.cycles.samples = samples
    blender_scene.cycles.use_denoising = True
    blender_scene.cycles.denoiser = "OPENIMAGEDENOISE"
    blender_scene.cycles.max_bounces = 8
    blender_scene.render.film_transparent = transparent
    set_png_output(blender_scene, width, height, transparent)
    add_world(blender_scene)
    return blender_scene


def use_metal_gpu(blender_scene):
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == "METAL"
    blender_scene.cycles.device = "GPU"


def set_png_output(blender_scene, width, height, transparent):
    blender_scene.render.resolution_x = width
    blender_scene.render.resolution_y = height
    blender_scene.render.resolution_percentage = 100
    blender_scene.render.image_settings.file_format = "PNG"
    blender_scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    blender_scene.render.image_settings.color_depth = "16"
    blender_scene.view_settings.view_transform = "Standard"
    blender_scene.view_settings.look = "None"
    blender_scene.render.filter_size = 1.2


def add_world(blender_scene):
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs["Color"].default_value = (0.92, 0.91, 0.90, 1)
    background.inputs["Strength"].default_value = 0.38
    blender_scene.world = world


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
