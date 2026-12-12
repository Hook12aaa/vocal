import os
import sys

import numpy as np
from PIL import Image

from compose import shrink

BUBBLE_PX = 192
BUBBLE_LAYERS = ("stone", "pack", "hub", "lamp_off")
LAUNCHER_DP = 108
SAFE_ZONE_DP = 66
LAUNCHER_PX = 432
REEL_RADIUS_PX = LAUNCHER_PX * SAFE_ZONE_DP / LAUNCHER_DP / 2
STONE = (0xBC, 0xB4, 0xA8)


def premultiplied(path):
    rgba = np.asarray(Image.open(path).convert("RGBA")).astype(np.float64) / 255
    return np.concatenate([rgba[..., :3] * rgba[..., 3:], rgba[..., 3:]], -1)


def resized(planes, size):
    return np.stack(shrink([planes[..., k] for k in range(planes.shape[-1])], size), -1).clip(0, 1)


def straight(planes):
    alpha = planes[..., 3:]
    rgb = np.divide(planes[..., :3], alpha, out=np.zeros_like(planes[..., :3]), where=alpha > 0)
    return Image.fromarray((np.concatenate([rgb, alpha], -1) * 255 + 0.5).clip(0, 255).astype(np.uint8), "RGBA")


def over(top, bottom):
    return top + bottom * (1 - top[..., 3:])


def white(alpha):
    return np.concatenate([alpha] * 4, -1)


def emission(path):
    rgba = np.asarray(Image.open(path).convert("RGBA")).astype(np.float64) / 255
    return white(rgba[..., :3].mean(-1, keepdims=True) * rgba[..., 3:])


def reel_radius(planes):
    side = planes.shape[0]
    y, x = np.mgrid[0:side, 0:side] + 0.5
    covered = planes[..., 3] > 0.5
    return np.hypot(x - side / 2, y - side / 2)[covered].max()


def centred_reel(planes):
    side = 2 * round(planes.shape[0] / 2 * REEL_RADIUS_PX / reel_radius(planes))
    canvas = np.zeros((LAUNCHER_PX, LAUNCHER_PX, 4))
    inset = (LAUNCHER_PX - side) // 2
    canvas[inset:inset + side, inset:inset + side] = resized(planes, side)
    return canvas


def main(renders, android):
    bubble_dir = os.path.join(android, "ui", "src", "main", "res", "drawable-nodpi")
    launcher_res = os.path.join(android, "app", "src", "main", "res")
    launcher_dir = os.path.join(launcher_res, "drawable-nodpi")
    os.makedirs(bubble_dir, exist_ok=True)
    os.makedirs(launcher_dir, exist_ok=True)

    layers = {name: premultiplied(os.path.join(renders, f"bubble_{name}.png")) for name in BUBBLE_LAYERS}
    layers["lamp_glow"] = emission(os.path.join(renders, "bubble_lamp_glow.png"))
    for name, planes in layers.items():
        straight(resized(planes, BUBBLE_PX)).save(os.path.join(bubble_dir, f"bubble_{name}.png"))

    reel = over(layers["hub"], layers["pack"])
    straight(centred_reel(reel)).save(os.path.join(launcher_dir, "ic_launcher_foreground.png"))
    small = premultiplied(os.path.join(renders, "reel_silhouette_small.png"))
    straight(centred_reel(white(small[..., 3:]))).save(os.path.join(launcher_dir, "ic_launcher_monochrome.png"))
    Image.new("RGB", (LAUNCHER_PX, LAUNCHER_PX), STONE).save(os.path.join(launcher_dir, "ic_launcher_background.png"))
    print("bubble layers and launcher icon written")


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]))
