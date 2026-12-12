import json
import math
import os
import sys
from dataclasses import dataclass

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))

import bpy
from mathutils import Vector

from render_kit.geometry import arc_points, circle, radial_bar
from render_kit.materials import lens_glow_ramp, principled, radial
from render_kit.meshes import apply_mods, bevel_mod, cut, cyl, link, prism, slab
from render_kit.palette import BODY, FLOOR, LENS, NYLON, OXIDE, lin, lin_rgb
from render_kit.scene import render, setup_scene

FEATURES = os.path.join(HERE, "..", "..", "Packages", "VocalKit", "Tests", "TestFixtures", "Resources", "features.json")

CANVAS = 1024
BODY_A = 412.0
BODY_N = 5.0
SLAB_A = BODY_A * 1.6

Z_TOP = 44.0
Z_FLOOR = 10.0
Z_PACK = 32.0
Z_HUB = 36.0

SLAB_BEVEL_RESOLUTION = 6
CYL_VERTS = 128
SPOKE_ARC_STEPS = 24

PRINT_LOW = (0.96, 0.89, 0.78)
PRINT_HIGH = (0.80, 0.89, 0.96)
QUIET_SPEECH, LOUD_SPEECH = 0.35, 0.8
PRINT_TRACKS = 4
UNLEANED_TONE = 0.5
PRINT_OUTER_R = 316.0
PRINT_PITCH = 40.0
PRINT_TURNS = 1.75
PRINT_CELL = 16.0
PRINT_TICK_W = PRINT_CELL / 2
PRINT_TICK_H = (4.0, 34.0)

ROLLER_XY = (-306.0, -306.0)
ROLLER_R = 22.0
TAPE_T = 15.0


@dataclass(frozen=True)
class Reel:
    small: bool
    reel_xy: tuple[float, float]
    well_r: float
    pack_r: float
    hub_r: float
    lamp_xy: tuple[float, float]
    bezel_r: float
    lens_r: float
    lens_glow: float
    lens_hot_core: float
    pack_grain: float
    pack_bands: float


VARIANTS = {
    "full": Reel(small=False, reel_xy=(0.0, 0.0), well_r=372.0, pack_r=342.0, hub_r=128.0, lamp_xy=(322.0, 322.0),
                 bezel_r=26.0, lens_r=18.5, lens_glow=1.6, lens_hot_core=1.0, pack_grain=0.4, pack_bands=0.6),
    "small": Reel(small=True, reel_xy=(-26.0, -26.0), well_r=316.0, pack_r=290.0, hub_r=132.0, lamp_xy=(292.0, 292.0),
                  bezel_r=66.0, lens_r=52.0, lens_glow=2.4, lens_hot_core=0.55, pack_grain=1.0, pack_bands=0.05),
}


def print_mat():
    material = principled("print", "#F5E3C7", 0.55, spec=0.3, sheen=0.1)
    tree = material.node_tree
    info = tree.nodes.new("ShaderNodeObjectInfo")
    tree.links.new(info.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])
    return material


def pack_mat(reel):
    material = principled("pack", OXIDE, 0.72, spec=0.18)
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    radius = radial(tree)
    radius_vector = tree.nodes.new("ShaderNodeCombineXYZ")
    tree.links.new(radius, radius_vector.inputs[0])
    bands = tree.nodes.new("ShaderNodeTexWave")
    bands.wave_type = "BANDS"
    bands.bands_direction = "X"
    bands.inputs["Scale"].default_value = reel.pack_bands
    bands.inputs["Distortion"].default_value = 0.0
    tree.links.new(radius_vector.outputs[0], bands.inputs["Vector"])
    soften = tree.nodes.new("ShaderNodeMath")
    soften.operation = "MULTIPLY"
    soften.inputs[1].default_value = 0.08
    tree.links.new(bands.outputs["Fac"], soften.inputs[0])
    grain = tree.nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 0.04
    grain.inputs["Detail"].default_value = 1.0
    tree.links.new(radius_vector.outputs[0], grain.inputs["Vector"])
    damp = tree.nodes.new("ShaderNodeMath")
    damp.operation = "MULTIPLY_ADD"
    damp.inputs[1].default_value = reel.pack_grain
    damp.inputs[2].default_value = 0.5 * (1 - reel.pack_grain)
    tree.links.new(grain.outputs["Fac"], damp.inputs[0])
    mix = tree.nodes.new("ShaderNodeMath")
    mix.operation = "MULTIPLY_ADD"
    mix.inputs[1].default_value = 0.6
    tree.links.new(soften.outputs[0], mix.inputs[0])
    tree.links.new(damp.outputs[0], mix.inputs[2])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[0].color = lin("#4E2814")
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = lin("#76421F")
    tree.links.new(mix.outputs[0], ramp.inputs["Fac"])
    tree.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def lens_mat(reel):
    material = principled("lens", LENS, 0.25, coat=1.0, coat_rough=0.05)
    tree = material.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    radius = radial(tree)
    across = tree.nodes.new("ShaderNodeMath")
    across.operation = "DIVIDE"
    across.inputs[1].default_value = reel.lens_r * reel.lens_hot_core
    tree.links.new(radius, across.inputs[0])
    ramp = lens_glow_ramp(tree)
    tree.links.new(across.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = reel.lens_glow
    return material


def squircle(half_side, exponent, steps=512):
    points = []
    for i in range(steps):
        angle = 2 * math.pi * i / steps
        along_x, along_y = math.cos(angle), math.sin(angle)
        points.append((half_side * math.copysign(abs(along_x) ** (2 / exponent), along_x),
                       half_side * math.copysign(abs(along_y) ** (2 / exponent), along_y)))
    return points


def tick_height(level):
    loudness = min(1.0, max(0.0, (level - QUIET_SPEECH) / (LOUD_SPEECH - QUIET_SPEECH)))
    return PRINT_TICK_H[0] + (PRINT_TICK_H[1] - PRINT_TICK_H[0]) * loudness


def tone(tracks):
    total = sum(tracks)
    if total == 0:
        return UNLEANED_TONE
    return sum(index * track for index, track in enumerate(tracks)) / total / (len(tracks) - 1)


def print_cells(count):
    with open(FEATURES) as features_file:
        features = json.load(features_file)
    level, bands = features["level"], features["bands"]
    bands_per_track = len(bands[0]) // PRINT_TRACKS
    frames_per_cell = len(level) / count
    cells = []
    for i in range(count):
        first = int(i * frames_per_cell)
        frames = range(first, max(first + 1, int((i + 1) * frames_per_cell)))
        tracks = [sum(sum(bands[frame][k * bands_per_track:(k + 1) * bands_per_track]) / bands_per_track
                      for frame in frames) / len(frames)
                  for k in range(PRINT_TRACKS)]
        cells.append((sum(level[frame] for frame in frames) / len(frames), tone(tracks)))
    return cells


def tape_tangent(reel):
    roller_x, roller_y = ROLLER_XY
    pack_tape_r, roller_tape_r = reel.pack_r - TAPE_T / 2, ROLLER_R + TAPE_T / 2
    roller_distance = math.hypot(roller_x, roller_y)
    return (math.atan2(roller_y, roller_x) - math.acos((pack_tape_r - roller_tape_r) / roller_distance)) % (2 * math.pi)


def spiral_print(reel):
    start = tape_tangent(reel)
    sweep = 2 * math.pi * PRINT_TURNS
    marks = []
    unwound = 0.0
    while unwound < sweep:
        radius = PRINT_OUTER_R - PRINT_PITCH * unwound / (2 * math.pi)
        marks.append((start - unwound, radius))
        unwound += PRINT_CELL / radius
    return marks


def hull(points):
    points = sorted(set(points))

    def half(sequence):
        chain = []
        for point in sequence:
            while len(chain) >= 2 and turns_clockwise_or_straight(chain[-2], chain[-1], point):
                chain.pop()
            chain.append(point)
        return chain
    lower, upper = half(points), half(reversed(points))
    return lower[:-1] + upper[:-1]


def turns_clockwise_or_straight(before, corner, after):
    return (corner[0] - before[0]) * (after[1] - before[1]) - (corner[1] - before[1]) * (after[0] - before[0]) <= 0


def well_outline(reel):
    if reel.small:
        return circle(reel.well_r, reel.reel_xy[0], reel.reel_xy[1], 512)
    roller_x, roller_y = ROLLER_XY
    points = circle(reel.well_r, 0.0, 0.0, 512) + circle(ROLLER_R + 22, roller_x, roller_y, 96)
    return hull([(round(x, 4), round(y, 4)) for x, y in points])


def tape_path(reel):
    roller_x, roller_y = ROLLER_XY
    pack_tape_r, roller_tape_r = reel.pack_r - TAPE_T / 2, ROLLER_R + TAPE_T / 2
    tangent = tape_tangent(reel)
    leaves_pack = (pack_tape_r * math.cos(tangent), pack_tape_r * math.sin(tangent))
    exit_angle = math.radians(240)
    wrap = [(roller_x + roller_tape_r * math.cos(tangent + (exit_angle - tangent) * i / 24),
             roller_y + roller_tape_r * math.sin(tangent + (exit_angle - tangent) * i / 24)) for i in range(25)]
    leaves_roller = wrap[-1]
    heading = (-math.sin(exit_angle), math.cos(exit_angle))
    return [leaves_pack] + wrap + [(leaves_roller[0] + heading[0] * 60, leaves_roller[1] + heading[1] * 60)]


def ribbon(path, width):
    left, right = [], []
    for i, (x, y) in enumerate(path):
        previous_x, previous_y = path[max(i - 1, 0)]
        next_x, next_y = path[min(i + 1, len(path) - 1)]
        along_x, along_y = next_x - previous_x, next_y - previous_y
        length = math.hypot(along_x, along_y)
        side_x, side_y = -along_y / length * width / 2, along_x / length * width / 2
        left.append((x + side_x, y + side_y))
        right.append((x - side_x, y - side_y))
    return left + list(reversed(right))


def add_camera(blender_scene):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2 * BODY_A
    cam_data.clip_start, cam_data.clip_end = 1, 2000
    cam = link(bpy.data.objects.new("cam", cam_data))
    cam.location = (0, 0, 1000)
    blender_scene.camera = cam


def add_lights():
    key = bpy.data.lights.new("key", "SUN")
    key.energy = 1.55
    key.angle = math.radians(22)
    key_ob = link(bpy.data.objects.new("key", key))
    key_ob.rotation_euler = Vector((-0.7, 1.0, 2.6)).normalized().to_track_quat("Z", "Y").to_euler()

    overhead = bpy.data.lights.new("top", "SUN")
    overhead.energy = 0.9
    overhead.angle = math.radians(30)
    link(bpy.data.objects.new("top", overhead))

    edge = bpy.data.lights.new("edge", "AREA")
    edge.shape = "RECTANGLE"
    edge.size, edge.size_y = 2400, 800
    edge.energy = 6.0e7
    edge_ob = link(bpy.data.objects.new("edge", edge))
    edge_ob.location = (-500, 900, 420)
    edge_ob.rotation_euler = (Vector((0, 0, 0)) - edge_ob.location).to_track_quat("-Z", "Y").to_euler()
    edge_ob.visible_diffuse = False
    edge_ob.visible_transmission = False


def build_guide(reel, tape_material, nylon_material, steel_material):
    tape = prism("tape", ribbon(tape_path(reel), TAPE_T), Z_FLOOR + 1, Z_PACK - 1.5, tape_material)
    roller_x, roller_y = ROLLER_XY
    roller = cyl("roller", ROLLER_R, Z_FLOOR, Z_PACK - Z_FLOOR - 1, nylon_material, CYL_VERTS, x=roller_x, y=roller_y)
    flange = cyl("flange", ROLLER_R + 7, Z_PACK - 1, 4, nylon_material, CYL_VERTS, x=roller_x, y=roller_y)
    bevel_mod(flange, 1.5, segs=4)
    pin = cyl("roller_pin", ROLLER_R * 0.35, Z_PACK + 3, 2, steel_material, CYL_VERTS, x=roller_x, y=roller_y)
    bevel_mod(pin, 0.6, segs=4)
    return [tape, roller, flange, pin]


def build_print(reel):
    print_material = print_mat()
    marks = spiral_print(reel)
    ticks = []
    for k, ((angle, radius), (level, lean)) in enumerate(zip(marks, print_cells(len(marks)))):
        half_height = tick_height(level) / 2
        bar = radial_bar(0, angle, radius - half_height, radius + half_height, PRINT_TICK_W / 2)
        tick = prism(f"print{k}", bar, Z_PACK - 1.0, Z_PACK + 0.4, print_material)
        tick.color = lin_rgb(tuple(low + (high - low) * lean for low, high in zip(PRINT_LOW, PRINT_HIGH)))
        tick["reel"] = True
        ticks.append(tick)
    return ticks


def build_deck(reel):
    body_material = principled("body", BODY, 0.62, spec=0.32, sheen=0.35, bump=0.12, bump_scale=0.3)
    floor_material = principled("floor", FLOOR, 0.7, spec=0.3, sheen=0.25, bump=0.08, bump_scale=0.3)
    nylon_material = principled("nylon", NYLON, 0.5, spec=0.4, sheen=0.1)
    steel_material = principled("steel", (0.6, 0.6, 0.59, 1), 0.35, metal=0.6)

    body = slab("body", [(squircle(SLAB_A, BODY_N), -1.0), (list(reversed(well_outline(reel))), 1.0)],
                0, Z_TOP, 12.0, SLAB_BEVEL_RESOLUTION, body_material)
    bpy.context.view_layer.objects.active = body
    floor = slab("floor", [(squircle(SLAB_A - 20, BODY_N), -1.0)], 0, Z_FLOOR, 2.0, SLAB_BEVEL_RESOLUTION,
                 floor_material)

    pack = cyl("pack", reel.pack_r, Z_FLOOR, Z_PACK - Z_FLOOR, pack_mat(reel), 384)
    bevel_mod(pack, 3.0, segs=4)
    cut(pack, prism("pack_core", circle(reel.hub_r - 1.0, 0.0, 0.0, 256), -1, 200))
    apply_mods(pack, keep=())
    pack["reel"] = True
    stone = [body, floor]
    wound = [pack]

    if not reel.small:
        tape_material = principled("tape", "#8A5130", 0.38, spec=0.55, sheen=0.4)
        stone += build_guide(reel, tape_material, nylon_material, steel_material)
        wound += build_print(reel)

    hub = build_hub(reel, nylon_material)
    spindle = cyl("spindle", 30.0, Z_FLOOR, Z_HUB + 2.0 - Z_FLOOR, steel_material, CYL_VERTS)
    bevel_mod(spindle, 6.0, segs=4)
    spindle["reel"] = True
    hub.append(spindle)

    for ob in bpy.context.scene.objects:
        if ob.get("reel"):
            ob.location.x += reel.reel_xy[0]
            ob.location.y += reel.reel_xy[1]
    return {"stone": stone, "pack": wound, "hub": hub}


def build_lamp(reel, bezel_material, lens_material):
    lamp_x, lamp_y = reel.lamp_xy
    bezel = prism("bezel", circle(reel.bezel_r, lamp_x, lamp_y, 128), Z_TOP - 8, Z_TOP + 3, bezel_material)
    cut(bezel, prism("bezel_in", circle(reel.lens_r, lamp_x, lamp_y, 128), 0, 200))
    apply_mods(bezel, keep=())
    bevel_mod(bezel, 2.5, segs=3)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=48, radius=reel.lens_r,
                                         location=(lamp_x, lamp_y, Z_TOP - 2))
    lens = bpy.context.object
    lens.name = "lens"
    lens.scale = (1, 1, 0.5)
    bpy.ops.object.shade_smooth()
    lens.data.materials.append(lens_material)
    return bezel, lens


def build_hub(reel, nylon_material):
    unit = reel.hub_r / 4.0
    hub_bottom, hub_top = Z_FLOOR, Z_HUB
    hub = prism("hub", circle(reel.hub_r + 1.5, 0.0, 0.0, 256), hub_bottom, hub_top, nylon_material)
    cutters = [prism("bore", circle(1.75 * unit, 0.0, 0.0, 128), -1, 200)]
    rim_r, inner_r, half_angle = (3.2, 2.35, 16) if reel.small else (3.25, 2.3, 22)
    for k in range(3):
        window = spoke_window(math.radians(90 + 120 * k), rim_r * unit, inner_r * unit, half_angle)
        cutters.append(prism(f"spoke{k}", window, -1, 200))
    cutters.append(prism("step", circle(3.6 * unit, 0.0, 0.0, 256), hub_top - 0.2 * unit, 200))
    for hub_cutter in cutters:
        cut(hub, hub_cutter)
    apply_mods(hub, keep=())
    if not reel.small:
        for k in range(36):
            knurl = radial_bar(0, 2 * math.pi * k / 36, 3.62 * unit, 4.2 * unit, 0.09 * unit)
            cut(hub, prism(f"kn{k}", knurl, hub_top - 0.3 * unit, 200))
        apply_mods(hub, keep=())
    bevel_mod(hub, 0.12 * unit, segs=3)
    hub["reel"] = True
    parts = [hub]
    for k in range(6):
        bar = radial_bar(0, 2 * math.pi * k / 6 + math.pi / 6, 1.25 * unit, 1.8 * unit, 0.28 * unit)
        tooth = prism(f"tooth{k}", bar, hub_bottom + 0.1 * unit, hub_top - 0.25 * unit, nylon_material)
        tooth["reel"] = True
        parts.append(tooth)
    return parts


def spoke_window(middle, rim_r, inner_r, half_angle):
    rim = arc_points(0.0, rim_r, middle - math.radians(half_angle), math.radians(2 * half_angle), SPOKE_ARC_STEPS)
    inner = arc_points(0.0, inner_r, middle + math.radians(half_angle), -math.radians(2 * half_angle), SPOKE_ARC_STEPS)
    return list(reversed(rim + inner))


def main(args):
    out, samples, variant = os.path.abspath(args[0]), int(args[1]), args[2]
    os.makedirs(out, exist_ok=True)
    reel = VARIANTS[variant]
    blender_scene = setup_scene(samples, CANVAS, CANVAS, transparent=False)
    add_camera(blender_scene)
    add_lights()
    build_deck(reel)
    build_lamp(reel, principled("bezel", (0.05, 0.05, 0.05, 1), 0.35, metal=1.0), lens_mat(reel))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, f"reel_icon_{variant}.blend"))
    render(os.path.join(out, f"{variant}_icon.png"))
    print("RENDERED", variant)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:])
