from dataclasses import dataclass

CAM_Y = -18.0
LABEL_CAM_Y = CAM_Y + 36.0
ROOM_LIGHT = 0.38
KEY = ("key",)
TOP = ("top",)
GLOSS_LIGHTS = ("key", "edge", "card")


@dataclass(frozen=True)
class LayerSpec:
    name: str
    visible: tuple[str, ...]
    lights: tuple[str, ...]
    casters: tuple[str, ...]
    holdouts: tuple[str, ...]
    world: float
    cam_y: float


LAYERS = (
    LayerSpec(
        name="shell",
        visible=("shell", "ground"),
        lights=KEY,
        casters=(),
        holdouts=("interior",),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="interior",
        visible=("interior",),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="tape_pack",
        visible=("tape_pack", "reel_catch"),
        lights=TOP,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="reel_hub",
        visible=("reel_hub",),
        lights=TOP,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="spindle",
        visible=("spindle",),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="tape_span",
        visible=("tape_span",),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="tape_path",
        visible=("tape_path", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="tape_slack",
        visible=("tape_slack", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="head",
        visible=("head", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="head_rec",
        visible=("head_rec", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="head_read",
        visible=("head_read", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="head_error",
        visible=("head_error", "interior_catch"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="window_shade",
        visible=("shade_catch",),
        lights=KEY,
        casters=("shell",),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="window",
        visible=("window",),
        lights=GLOSS_LIGHTS,
        casters=(),
        holdouts=(),
        world=0.1,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="lamp_off",
        visible=("lamp_off",),
        lights=GLOSS_LIGHTS,
        casters=(),
        holdouts=(),
        world=0.12,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="lamp_glow",
        visible=("lamp_glow",),
        lights=(),
        casters=(),
        holdouts=(),
        world=0.0,
        cam_y=CAM_Y,
    ),
    LayerSpec(
        name="label_tape",
        visible=("label_tape", "ground"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=LABEL_CAM_Y,
    ),
    LayerSpec(
        name="label_tape_2line",
        visible=("label_tape_2line", "ground"),
        lights=KEY,
        casters=(),
        holdouts=(),
        world=ROOM_LIGHT,
        cam_y=LABEL_CAM_Y,
    ),
)
