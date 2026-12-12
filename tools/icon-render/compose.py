import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ICONSET = os.path.join(ROOT, "App", "Assets.xcassets", "AppIcon.appiconset")
IMAGES = os.path.join(ROOT, "docs", "images")
SMALL_SIZES = (16, 32)
SIZES = (16, 32, 64, 128, 256, 512, 1024)
MASK_EXPONENT = 5.0
HEADER_SIZE = (1280, 400)
HEADER_ICON = 300
HEADER_GROUND = (242, 240, 236)
WORDMARK_INK = (38, 36, 33)
WORDMARK_FONT = "/System/Library/Fonts/SFNS.ttf"
WORDMARK_AXES = [100, 96, 400, 600]


def shrink(planes, size):
    channels = [Image.fromarray(plane.astype(np.float32), "F") for plane in planes]
    side = channels[0].width
    while side // 2 >= size * 2:
        side //= 2
        channels = [channel.resize((side, side), Image.LANCZOS) for channel in channels]
    return [np.asarray(channel.resize((size, size), Image.LANCZOS)) for channel in channels]


def downscale(img, size):
    rgb = np.stack(shrink([np.asarray(c) for c in img.convert("RGB").split()], size), -1)
    return Image.fromarray((rgb + 0.5).clip(0, 255).astype(np.uint8), "RGB")


def squircle_mask(size):
    supersample = 4
    side = size * supersample
    y, x = np.mgrid[0:side, 0:side].astype(np.float64)
    centre = (side - 1) / 2
    inside = np.abs((x - centre) / (side / 2)) ** MASK_EXPONENT + np.abs((y - centre) / (side / 2)) ** MASK_EXPONENT <= 1
    return Image.fromarray((inside * 255).astype(np.uint8), "L").resize((size, size), Image.LANCZOS)


def header(icon):
    height = HEADER_SIZE[1]
    canvas = Image.new("RGBA", HEADER_SIZE, HEADER_GROUND + (255,))
    mask = squircle_mask(HEADER_ICON)
    left, top = 170, (height - HEADER_ICON) // 2
    shadow = Image.new("RGBA", HEADER_SIZE, (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 90), (left, top + 8), mask)
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(10)))
    tile = downscale(icon, HEADER_ICON).convert("RGBA")
    tile.putalpha(mask)
    canvas.alpha_composite(tile, (left, top))
    font = ImageFont.truetype(WORDMARK_FONT, 168)
    font.set_variation_by_axes(WORDMARK_AXES)
    draw = ImageDraw.Draw(canvas)
    x0, y0, _, y1 = draw.textbbox((0, 0), "Vocal", font=font)
    draw.text((left + HEADER_ICON + 64 - x0, (height - (y1 - y0)) // 2 - y0), "Vocal", font=font, fill=WORDMARK_INK + (255,))
    return canvas.convert("RGB")


def main(renders):
    os.makedirs(ICONSET, exist_ok=True)
    os.makedirs(IMAGES, exist_ok=True)
    full = Image.open(os.path.join(renders, "full_icon.png")).convert("RGB")
    small = Image.open(os.path.join(renders, "small_icon.png")).convert("RGB")
    for size in SIZES:
        source = small if size in SMALL_SIZES else full
        image = source if size == source.width else downscale(source, size)
        image.save(os.path.join(ICONSET, f"icon_{size}.png"))
    header(full).save(os.path.join(IMAGES, "header.png"))
    print("icon set and header written")


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]))
