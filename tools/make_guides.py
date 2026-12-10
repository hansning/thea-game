"""tools/make_guides.py: shape guides for painting farm structures.

Hans (2026-12-09): Draw Things (or Gemini) should paint our structures, but
from a shape we give it, so every picture sits at the game's exact angle and
the broken and mended versions are the same object. This script draws simple
grey models of each structure at the game's view (src/iso.lua: a 24-pixel
tile is a diamond 32 wide and 16 tall) on white, ready to use as a ControlNet
guide in Draw Things or as the "object image" for Gemini.

Shading: tops light, sides facing the viewer's left darker, right sides
darkest, with dark outlines, so a depth or lineart guide reads clearly.

Run: python3 tools/make_guides.py   ->  art_raw/guides/<name>.png (1024 x 1024)
Needs: Pillow.
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art_raw", "guides")
SIZE = 1024

KX, KY = 16 / 24, 8 / 24          # src/iso.lua: half a diamond per world pixel
SHADE = {"top": 222, "south": 160, "east": 110}
INK = (40, 36, 32)


def project(p):
    """World point (x, y, z) -> screen (z = height in screen pixels, as in the game)."""
    x, y, z = p
    return ((x - y) * KX, (x + y) * KY - z)


class Scene:
    """A list of flat faces, drawn back to front."""

    def __init__(self):
        self.faces = []

    def face(self, pts, kind, bias=0):
        self.faces.append((pts, kind, bias))

    def box(self, x0, y0, x1, y1, h, lift=0, bias=0):
        """A box over world rectangle x0..x1, y0..y1, from lift up to lift + h
        (like box() in src/world_draw.lua). Only the three faces we can see."""
        z0, z1 = lift, lift + h
        self.face([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], "south", bias)
        self.face([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], "east", bias)
        self.face([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], "top", bias)

    def slab(self, corners, thick):
        """A thin tilted board: corners = 4 world points (x, y, z) of its top."""
        self.face([(x, y, z - thick) for x, y, z in corners[1:3]] +
                  [corners[2], corners[1]], "east")
        self.face(corners, "top")

    def render(self, path):
        pts = [project(p) for f, _, _ in self.faces for p in f]
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        w, h = max(xs) - min(xs), max(ys) - min(ys)
        scale = (SIZE * 0.8) / max(w, h)
        ox = SIZE / 2 - (min(xs) + w / 2) * scale
        oy = SIZE / 2 - (min(ys) + h / 2) * scale
        img = Image.new("RGB", (SIZE, SIZE), "white")
        d = ImageDraw.Draw(img)

        def depth(face):
            pts3, kind, bias = face
            cx = sum(p[0] for p in pts3) / len(pts3)
            cy = sum(p[1] for p in pts3) / len(pts3)
            cz = sum(p[2] for p in pts3) / len(pts3)
            return cx + cy + cz * 0.01 + bias
        for pts3, kind, _ in sorted(self.faces, key=depth):
            poly = [(px * scale + ox, py * scale + oy) for px, py in map(project, pts3)]
            g = SHADE[kind]
            d.polygon(poly, fill=(g, g, g))
            d.line(poly + [poly[0]], fill=INK, width=max(2, int(scale * 0.35)))
        os.makedirs(OUT, exist_ok=True)
        img.save(path)
        print("saved", os.path.relpath(path, ROOT))


T = 24


def shed(broken):
    """The garden shed: 2 x 2 tiles, plank walls, a gable roof (farm building 3)."""
    s = Scene()
    x0, y0, x1, y1, wall = 3, 3, 2 * T - 3, 2 * T - 3, 30
    s.box(x0, y0, x1, y1, wall)
    mid = (x0 + x1) / 2
    peak, eave = wall + 18, wall
    # the roof: two slopes, the ridge running front to back (along y)
    left = [(x0 - 3, y0 - 3, eave), (mid, y0 - 3, peak), (mid, y1 + 3, peak), (x0 - 3, y1 + 3, eave)]
    right = [(mid, y0 - 3, peak), (x1 + 3, y0 - 3, eave), (x1 + 3, y1 + 3, eave), (mid, y1 + 3, peak)]
    if broken:
        right = [(mid, y0 - 3, peak - 4), (x1 + 3, y0 - 3, eave - 2),
                 (x1 + 3, y1 + 3, eave - 10), (mid, y1 + 3, peak - 9)]   # sagging
    s.face(left, "south")
    s.face(right, "top")
    # the gable end facing the front
    s.face([(x0, y1, eave), (x1, y1, eave), (mid, y1, peak)], "south")
    # the door on the front wall
    # (bias: things on the wall are drawn after the wall they sit on)
    s.box(x0 + 8, y1, x0 + 22, y1 + 1, 24, 0, 60)
    s.box(x1 - 16, y1, x1 - 6, y1 + 1, 9, 13, 60)    # a window
    if broken:
        # boards fallen across the door and one in the grass
        s.slab([(x0 + 2, y1 + 3, 2), (x0 + 26, y1 + 3, 16), (x0 + 26, y1 + 6, 16), (x0 + 2, y1 + 6, 2)], 2)
        s.box(x0 + 6, y1 + 8, x0 + 30, y1 + 11, 2)
        s.box(x1 - 10, y1 + 6, x1 + 8, y1 + 9, 2)
    s.render(os.path.join(OUT, "shed_%s.png" % ("broken" if broken else "mended")))


def fence(broken):
    """One rail-fence span: posts at both ends, two rails (along x)."""
    s = Scene()
    if broken:
        s.box(0, 10, 4, 14, 20)                                      # the post still standing
        s.slab([(26, 10, 2), (30, 10, 16), (30, 14, 16), (26, 14, 2)], 3)   # a post leaning over
        s.box(4, 16, 26, 19, 2)                                      # rails in the grass
        s.box(6, 4, 24, 7, 2)
    else:
        s.box(0, 10, 4, 14, 20)
        s.box(24, 10, 28, 14, 20)
        s.box(4, 11, 24, 13, 3, 7)
        s.box(4, 11, 24, 13, 3, 14)
    s.render(os.path.join(OUT, "fence_span_%s.png" % ("broken" if broken else "mended")))


def dock(broken):
    """The old dock: 1 tile wide, 3 tiles long (along y), planks on posts."""
    s = Scene()
    for i in range(3):
        for p in ((2, i * T + 2), (T - 4, i * T + 2)):
            s.box(p[0], p[1], p[0] + 3, p[1] + 3, 6, -2)            # posts down into the water
    missing = {(0, 2), (1, 1), (1, 3), (1, 4), (2, 0), (2, 2), (2, 3), (2, 5)} if broken else set()
    for i in range(3):
        for k in range(6):
            if (i, k) in missing:
                continue
            y = i * T + k * 4
            s.box(1, y + 1, T - 1, y + 4, 2, 4)
    s.render(os.path.join(OUT, "dock_%s.png" % ("broken" if broken else "mended")))


if __name__ == "__main__":
    for b in (True, False):
        shed(b)
        fence(b)
        dock(b)
