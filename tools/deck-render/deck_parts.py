import math

import bpy

from deck_materials import label_mat, lens_mat, pack_mat, smoke_mat
from deck_shapes import CUTTER, catcher, cut, cutter, cyl, hole, outer, prism, slab, smooth, to_mesh
from render_kit.geometry import arc, arc_points, circle, offset, radial_bar, rrect, stadium
from render_kit.materials import emissive, principled
from render_kit.meshes import apply_mods, bevel_mod

REEL_CENTRE_X = 54.0
TAPE_Y = -11.75
TAPE_W = 3.0
GUIDE_X = 30.0
TAB_W, TAB_Y0 = 58.0, -5.0
WIN_HX, WIN_R = 54.0, 15.0
CONTROL_ROW_Y = 5.0
SCREW_X = 72.4
LAMP_X = -19
LENS_R = 2.05
HEAD_Y = -7.6

Z_FLOOR, Z_PLATE = 2.0, 2.4
Z_REEL0, Z_PACK1, Z_HUB1 = 2.6, 4.8, 5.1
Z_WIN0, Z_WIN1 = 5.5, 6.5
Z_TOP = 7.0

CORNER_STEPS = 10
STADIUM_STEPS = 48
SPOKE_ARC_STEPS = 12
KEPT_MODIFIERS = ("BEVEL", "WEIGHTED_NORMAL")
SIDES = (-1, 1)

TINTS = {"head_rec": "#E5382C", "head_read": "#2F7CF6", "head_error": "#D81B7A"}


def window_outline():
    half_tab, flare_top, tab_corner, flare = TAB_W / 2, WIN_R, 4.5, 2.0
    outline = arc(WIN_HX, 0, WIN_R, -math.pi / 2, math.pi / 2, 48)
    outline += arc(half_tab + flare, flare_top - flare, flare, math.pi / 2, math.pi, 8)
    outline += arc(half_tab - tab_corner, TAB_Y0 + tab_corner, tab_corner, 0, -math.pi / 2, 10)
    outline += arc(-half_tab + tab_corner, TAB_Y0 + tab_corner, tab_corner, -math.pi / 2, -math.pi, 10)
    outline += arc(-half_tab - flare, flare_top - flare, flare, 0, math.pi / 2, 8)
    outline += arc(-WIN_HX, 0, WIN_R, math.pi / 2, 3 * math.pi / 2, 48)
    return outline


def control_slot_x(index):
    return -5.2 + index * 2.6


def build_shell(tags, window, materials):
    shell_loops = [outer(stadium(55, 20, 0.0, 0.0, STADIUM_STEPS)), hole(window)]
    body = to_mesh(slab(tags, "body", shell_loops, 0, Z_TOP, 1.6, materials.body, "shell"))
    for side in SIDES:
        cut(tags, body, cyl(tags, f"screw_bore{side}", 1.45, 5.6, 4, materials.body, CUTTER, x=side * SCREW_X))
    for index in range(5):
        slot = rrect(1.3, 8.0, 0.65, control_slot_x(index), CONTROL_ROW_Y, CORNER_STEPS)
        cut(tags, body, slab(tags, f"slot_cut{index}", [outer(slot)], 5.6, 4, 0.0, materials.body, CUTTER))
    key_bore = rrect(14.4, 7.0, 3.5, 17, CONTROL_ROW_Y, CORNER_STEPS)
    cut(tags, body, slab(tags, "key_bore", [outer(key_bore)], 6.0, 4, 0.0, materials.body, CUTTER))
    cut(tags, body, cyl(tags, "lamp_bore", 2.95, 5.6, 4, materials.body, CUTTER, x=LAMP_X, y=CONTROL_ROW_Y))
    smooth(body)
    for index in range(5):
        slot_floor = rrect(1.4, 8.1, 0.7, control_slot_x(index), CONTROL_ROW_Y, CORNER_STEPS)
        slab(tags, f"slotfloor{index}", [outer(slot_floor)], 5.55, 0.1, 0.0, materials.floor, "shell")
    key = rrect(12.6, 5.2, 2.6, 17, CONTROL_ROW_Y, CORNER_STEPS)
    slab(tags, "key", [outer(key)], 5.6, 1.9, 0.8, materials.accent, "shell")
    for side in SIDES:
        cyl(tags, f"screw{side}", 1.05, 5.4, 1.2, materials.screw, "shell", x=side * SCREW_X, bevel=0.3)
        screw_slot = rrect(1.6, 0.36, 0.1, side * SCREW_X, 0, CORNER_STEPS)
        slab(tags, f"screwslot{side}", [outer(screw_slot)], 6.55, 0.1, 0.0, materials.ink, "shell")


def build_interior(tags, materials):
    floor = stadium(55, 19, 0.0, 0.0, STADIUM_STEPS)
    slab(tags, "floor", [outer(floor)], 0, Z_FLOOR, 0.3, materials.floor, "interior")
    plate = prism(tags, "plate", rrect(92, 27, 2.0, 0, -0.5, CORNER_STEPS), Z_FLOOR, Z_PLATE, materials.alu, "interior")
    for side in SIDES:
        cut(tags, plate, cutter(tags, f"well{side}", circle(13.8, side * REEL_CENTRE_X, 0, 128), 0, 5))
    apply_mods(plate, KEPT_MODIFIERS)
    bevel_mod(plate, 0.15, segs=2)
    for side in SIDES:
        reel_x = side * REEL_CENTRE_X
        cyl(tags, f"collar{side}", 3.0, Z_FLOOR, 0.5, materials.alu, "interior", x=reel_x)
        cyl(tags, f"spindle{side}", 1.25, Z_FLOOR, 2.9, materials.steel, "spindle", x=reel_x, bevel=0.25)
        build_plate_screw(tags, side, materials)


def build_plate_screw(tags, side, materials):
    screw_x, screw_y = side * 36.5, 9.0
    head = circle(1.3, screw_x, screw_y, 64)
    screw = prism(tags, f"pscrew{side}", head, Z_PLATE, Z_PLATE + 0.8, materials.steel, "interior")
    slot_across = rrect(2.0, 0.36, 0.05, screw_x, screw_y, CORNER_STEPS)
    slot_along = rrect(0.36, 2.0, 0.05, screw_x, screw_y, CORNER_STEPS)
    cut(tags, screw, cutter(tags, f"psx{side}", slot_across, Z_PLATE + 0.5, 9))
    cut(tags, screw, cutter(tags, f"psy{side}", slot_along, Z_PLATE + 0.5, 9))
    apply_mods(screw, KEPT_MODIFIERS)
    bevel_mod(screw, 0.3, segs=3)


def build_reels(tags, materials):
    tape_run = rrect(2 * GUIDE_X, TAPE_W, 0.05, 0, TAPE_Y, CORNER_STEPS)
    slab(tags, "tape_run", [outer(tape_run)], Z_REEL0, 2.0, 0.0, materials.oxide, "tape_path")
    for side in SIDES:
        for layer in ("tape_path", "tape_slack"):
            build_roller(tags, side, layer, materials)
    prism(tags, "tape_slack_run", slack_tape_outline(), Z_REEL0, Z_REEL0 + 2.0, materials.oxide, "tape_slack")
    span = rrect(40, TAPE_W, 0.01, 0, TAPE_Y, CORNER_STEPS)
    prism(tags, "span", span, Z_REEL0, Z_REEL0 + 2.0, materials.oxide, "tape_span")
    cyl(tags, "pack", 11.5, Z_REEL0, Z_PACK1 - Z_REEL0, pack_mat(), "tape_pack", x=-REEL_CENTRE_X, bevel=0.25, verts=192)
    build_hub(tags, materials)


def build_roller(tags, side, layer, materials):
    guide_x = side * GUIDE_X
    cyl(tags, f"roller{side}_{layer}", 1.55, Z_PLATE, 2.6, materials.nylon, layer, x=guide_x, y=TAPE_Y)
    cyl(tags, f"flange{side}_{layer}", 2.1, Z_PLATE + 2.6, 0.35, materials.nylon, layer, x=guide_x, y=TAPE_Y, bevel=0.15)
    cyl(tags, f"rpin{side}_{layer}", 0.55, Z_PLATE + 2.95, 0.15, materials.steel, layer, x=guide_x, y=TAPE_Y)


def slack_tape_outline():
    steps = 40
    centre_line = []
    for i in range(steps + 1):
        t = i / steps
        x = -GUIDE_X + 2 * GUIDE_X * t
        sag = 3.4 * math.sin(math.pi * t) ** 1.6 + 0.35 * math.sin(3 * math.pi * t) * math.sin(math.pi * t)
        centre_line.append((x, TAPE_Y - sag))
    upper = [(x, y + TAPE_W / 2) for x, y in centre_line]
    lower = [(x, y - TAPE_W / 2) for x, y in reversed(centre_line)]
    return list(reversed(upper + lower))


def build_hub(tags, materials):
    hub_x = -REEL_CENTRE_X
    hub_bottom, hub_top = Z_REEL0, Z_HUB1
    hub = prism(tags, "hub", circle(4.0, hub_x, 0, 192), hub_bottom, hub_top, materials.nylon, "reel_hub")
    cut(tags, hub, cutter(tags, "bore", circle(1.75, hub_x, 0, 96), 0, 9))
    for k in range(3):
        cut(tags, hub, cutter(tags, f"spoke{k}", spoke_window(hub_x, math.radians(90 + 120 * k)), 0, 9))
    cut(tags, hub, cutter(tags, "step", circle(3.6, hub_x, 0, 192), hub_top - 0.2, 9))
    apply_mods(hub, KEPT_MODIFIERS)
    for k in range(36):
        knurl = radial_bar(hub_x, 2 * math.pi * k / 36, 3.62, 4.2, 0.09)
        cut(tags, hub, cutter(tags, f"kn{k}", knurl, hub_top - 0.3, 9))
    apply_mods(hub, KEPT_MODIFIERS)
    bevel_mod(hub, 0.12, segs=2)
    for k in range(6):
        tooth = radial_bar(hub_x, 2 * math.pi * k / 6 + math.pi / 6, 1.25, 1.8, 0.28)
        prism(tags, f"tooth{k}", tooth, hub_bottom + 0.1, hub_top - 0.25, materials.nylon, "reel_hub")


def spoke_window(hub_x, middle):
    rim = arc_points(hub_x, 3.4, middle - math.radians(44), math.radians(88), SPOKE_ARC_STEPS)
    inner = arc_points(hub_x, 2.05, middle + math.radians(44), -math.radians(88), SPOKE_ARC_STEPS)
    return list(reversed(rim + inner))


def build_head(tags, materials):
    slab(tags, "head", [outer(rrect(9.4, 4.4, 1.2, 0, HEAD_Y, CORNER_STEPS))], Z_PLATE, 2.6, 0.5, materials.graphite, "head")
    face = rrect(6.4, 1.3, 0.55, 0, TAPE_Y + TAPE_W / 2 + 0.55, CORNER_STEPS)
    slab(tags, "headface", [outer(face)], Z_PLATE + 0.2, 2.4, 0.2, materials.headface, "head")
    pipe = rrect(7.4, 2.0, 0.9, 0, HEAD_Y + 0.5, CORNER_STEPS)
    for name in ["head"] + list(TINTS):
        slab(tags, "pipe_" + name, [outer(pipe)], Z_PLATE + 2.55, 0.2, 0.08, pipe_mat(name), name)
    for tint in TINTS:
        tags.share(tint, ["head", "headface"])


def pipe_mat(name):
    if name == "head":
        return principled("pipe_off", "#2A2224", 0.25, spec=0.6)
    return emissive("pipe_" + name, TINTS[name], 3.0, base=TINTS[name])


def build_window(tags, window):
    slab(tags, "window", [outer(offset(window, -0.35))], Z_WIN0, Z_WIN1 - Z_WIN0, 0.45, smoke_mat(), "window")


def build_lamp(tags):
    bezel_mat = principled("bezel", (0.05, 0.05, 0.05, 1), 0.35, metal=1.0)
    bezel = prism(tags, "bezel", circle(2.8, LAMP_X, CONTROL_ROW_Y, 64), 5.7, 7.25, bezel_mat, "lamp_off")
    cut(tags, bezel, cutter(tags, "bezel_in", circle(LENS_R, LAMP_X, CONTROL_ROW_Y, 64), 0, 9))
    apply_mods(bezel, KEPT_MODIFIERS)
    bevel_mod(bezel, 0.25, segs=3)
    for name, lit in (("lamp_off", False), ("lamp_glow", True)):
        build_lens(tags, name, lit)


def build_lens(tags, layer, lit):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=48, radius=LENS_R, location=(LAMP_X, CONTROL_ROW_Y, 6.3))
    lens = bpy.context.object
    lens.name = "lens_" + layer
    lens.scale = (1, 1, 0.55)
    bpy.ops.object.shade_smooth()
    lens.data.materials.append(lens_mat(lit, LENS_R))
    tags.tag(lens, layer)


def build_labels(tags):
    for layer, width, drop in (("label_tape", 116.0, 17.0), ("label_tape_2line", 140.0, 27.0)):
        tuck, edge, lean = 20 - 6.0, 20 + drop, 2.2
        strip = [(-width / 2 + 2 * lean, tuck), (width / 2 + lean, tuck), (width / 2 - lean, edge), (-width / 2, edge)]
        label = prism(tags, layer + "_strip", strip, 0.05, 0.45, label_mat(), layer)
        bevel_mod(label, 0.12, segs=2)


def build_catchers(tags, window):
    catcher(tags, "catch_ground", "ground", rrect(400, 300, 1, 0, 0, CORNER_STEPS), 0.0)
    catcher(tags, "catch_interior", "interior_catch", stadium(55, 19, 0.0, 0.0, STADIUM_STEPS), Z_PLATE + 0.01)
    catcher(tags, "catch_reel", "reel_catch", circle(15.5, -REEL_CENTRE_X, 0, 64), Z_FLOOR + 0.01)
    catcher(tags, "catch_shade", "shade_catch", window, Z_PACK1 + 0.1)
