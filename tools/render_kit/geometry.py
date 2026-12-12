import math


def arc(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n)]


def circle(r, cx, cy, n):
    return arc(cx, cy, r, 0, 2 * math.pi, n)


def stadium(hx, r, cx, cy, n):
    return arc(cx + hx, cy, r, -math.pi / 2, math.pi / 2, n) + arc(cx - hx, cy, r, math.pi / 2, 3 * math.pi / 2, n)


def rrect(w, h, r, cx, cy, n):
    x0, x1, y0, y1 = cx - w / 2 + r, cx + w / 2 - r, cy - h / 2 + r, cy + h / 2 - r
    return (arc(x1, y0, r, -math.pi / 2, 0, n) + arc(x1, y1, r, 0, math.pi / 2, n)
            + arc(x0, y1, r, math.pi / 2, math.pi, n) + arc(x0, y0, r, math.pi, 1.5 * math.pi, n))


def offset(pts, d):
    n = len(pts)
    moved = []
    for i in range(n):
        x0, y0 = pts[i - 1]
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        tx, ty = x2 - x0, y2 - y0
        length = math.hypot(tx, ty)
        moved.append((x1 + ty / length * d, y1 - tx / length * d))
    return moved


def arc_points(centre_x, radius, start, sweep, steps):
    return [(centre_x + radius * math.cos(start + sweep * i / steps), radius * math.sin(start + sweep * i / steps))
            for i in range(steps + 1)]


def radial_bar(centre_x, angle, r0, r1, half_width):
    along_x, along_y = math.cos(angle), math.sin(angle)
    return [(centre_x + along_x * r0 - along_y * half_width, along_y * r0 + along_x * half_width),
            (centre_x + along_x * r1 - along_y * half_width, along_y * r1 + along_x * half_width),
            (centre_x + along_x * r1 + along_y * half_width, along_y * r1 - along_x * half_width),
            (centre_x + along_x * r0 + along_y * half_width, along_y * r0 - along_x * half_width)]
