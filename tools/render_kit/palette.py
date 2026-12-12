BODY = "#B0A799"
FLOOR = "#34312D"
NYLON = "#CFC8BA"
OXIDE = "#6B3D24"
LENS = "#5A0E06"


def lin_rgb(rgb):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0,)


def lin(h):
    h = h.lstrip("#")
    return lin_rgb([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
