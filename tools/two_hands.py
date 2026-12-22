"""A picture of Thea holding two upright handles, made from one with empty hands.

Used by pack_thea_jobs.py and pack_outfit.py for the broadfork. Her painted hands are
swapped for closed fists, one at each handle. Two frames come out: her body, and what
goes in front of the fork (the fists and the boot on the crossbar). The game draws the
fork between them (src/player.lua drawHeld).
"""
from PIL import Image, ImageDraw

import pack_painted as pp

INK = (58, 38, 30, 255)
SMOOTH = 4            # drawn this much bigger, then shrunk

# All points are pixels in the cut-out figure, facing right.
#   clear   the painted hands: rubbed out
#   behind  what shows there instead: its corners, colour, and its inked edge
#   fists   the middle of each fist; fist = how wide; boot = the box around the front boot
SPECS = {
    "usual": {
        "clear": [[(262, 522), (300, 540), (372, 560), (372, 604), (300, 604), (262, 574)],
                  [(384, 490), (480, 490), (480, 584), (384, 584)]],
        "behind": ([(255, 500), (308, 500), (330, 610), (255, 610)], (222, 192, 146, 255), [(308, 505), (331, 612)]),
        "fists": [(284, 556), (397, 532)], "fist": 62, "boot": (232, 802, 352, 900),
    },
    "thea_raincoat": {
        "clear": [[(170, 398), (206, 402), (250, 402), (250, 460), (170, 460)]],
        "behind": ([(160, 398), (201, 398), (203, 462), (160, 462)], (226, 171, 62, 255), [(202, 398), (204, 464)]),
        "wrist": [(222, 396), (246, 410)],
        "fists": [(180, 426), (252, 411)], "fist": 44, "boot": (146, 552, 234, 642),
    },
}


def fist(canvas, x, y, wide):
    """A closed hand round an upright handle: fingers wrapped across it."""
    k = SMOOTH
    r = wide * k // 2
    art = Image.new("RGBA", (wide * k * 2, wide * k * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(art)
    c = wide * k
    line = max(2, round(wide * 0.09)) * k
    box = (c - r, c - round(r * 0.95), c + r, c + round(r * 0.95))
    d.rounded_rectangle(box, radius=round(r * 0.62), fill=INK)
    inner = tuple(v + (line if i < 2 else -line) for i, v in enumerate(box))
    d.rounded_rectangle(inner, radius=round(r * 0.5), fill=(233, 184, 148, 255))
    d.rounded_rectangle((inner[0], inner[1], inner[2] - line // 2, inner[3] - line), radius=round(r * 0.5),
                        fill=(251, 214, 180, 255))
    for i in (-1, 0, 1):                       # between the fingers
        yy = c + round(i * r * 0.42)
        d.line((c - round(r * 0.1), yy, c + r - line, yy), fill=(150, 98, 74, 255), width=max(1, line * 2 // 3))
    art = art.resize((wide * 2, wide * 2), Image.Resampling.LANCZOS)
    canvas.alpha_composite(art, (x - wide, y - wide))


def frames(figure, name, scale, size):
    """(body, front) frames of this size, both standing where the figure would."""
    spec = SPECS[name]
    pad = Image.new("RGBA", (figure.width + 80, figure.height), (0, 0, 0, 0))
    pad.paste(figure, (0, 0))
    hole = Image.new("L", pad.size, 0)
    for shape in spec["clear"]:
        ImageDraw.Draw(hole).polygon(shape, fill=255)
    cloth = Image.new("RGBA", pad.size, (0, 0, 0, 0))
    shape, colour, edge = spec["behind"]
    ImageDraw.Draw(cloth).polygon(shape, fill=colour)
    ImageDraw.Draw(cloth).line(edge, fill=INK, width=max(3, spec["fist"] // 11))
    body = pad.copy()
    body.paste(cloth, (0, 0), hole)
    if "wrist" in spec:                        # the far arm reaches a little further than painted
        for colour, wide in ((INK, 34), ((251, 214, 180, 255), 24)):
            ImageDraw.Draw(body).line(spec["wrist"], fill=colour, width=wide)
    front = Image.new("RGBA", pad.size, (0, 0, 0, 0))
    front.paste(pad.crop(spec["boot"]), spec["boot"][:2])
    for x, y in spec["fists"]:
        fist(front, x, y, spec["fist"])
    left = round(size[0] / 2 - pp.body_x(figure) * scale)
    out = []
    for im in (body, front):
        small = im.resize((round(im.width * scale), round(im.height * scale)), Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", size, (0, 0, 0, 0))
        frame.paste(small, (left, size[1] - pp.MARGIN - small.height))
        out.append(pp.bleed_edges(frame))
    print(name, "fists at", [(round(left + x * scale, 1), round(size[1] - pp.MARGIN - (figure.height - y) * scale, 1))
                             for x, y in spec["fists"]])
    return out
