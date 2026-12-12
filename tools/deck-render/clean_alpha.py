import glob
import os
import sys

import numpy as np
from PIL import Image

ALPHA_FLOOR = 4 / 255
FEATHER_PX = 16
SMOKE = np.array([0x2C, 0x22, 0x18]) / 255
SMOKED_LAYER = "window.png"


def lift_floor(alpha):
    return np.clip((alpha - ALPHA_FLOOR) / (1 - ALPHA_FLOOR), 0, 1)


def feather_edges(alpha):
    h, w = alpha.shape
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy]).astype(np.float64)
    return alpha * np.clip(edge / FEATHER_PX, 0, 1)


def clean_layer(path):
    image = np.asarray(Image.open(path).convert("RGBA")).astype(np.float64) / 255
    image[..., 3] = feather_edges(lift_floor(image[..., 3]))
    if os.path.basename(path) == SMOKED_LAYER:
        image[..., :3] = image[..., :3] + SMOKE * (1 - image[..., :3])
    Image.fromarray((image * 255 + 0.5).astype(np.uint8), "RGBA").save(path)


def main(folder):
    for path in sorted(glob.glob(folder + "/*.png")):
        clean_layer(path)


if __name__ == "__main__":
    main(sys.argv[1])
