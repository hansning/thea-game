#!/usr/bin/env python3
"""Pack a big painted image from ChatGPT into a game-ready sprite sheet.

Use: python3 tools/pack_painted.py raw/sugar_maple_summer.png sugar_maple_summer

The source has two frames side by side (left half, right half), either on a
plain light background or already see-through. The script:
  - removes the plain background, including gaps inside the shape (between
    branches), and takes the background tint out of soft edges;
  - scales both frames by the same amount, so the trunk doesn't jump between
    frames, to fit 96x144 with a clear 2 px margin;
  - centres the base (the middle of the bottom row) 2 px above the bottom edge;
  - gives the clear pixels the colour of the nearest painted edge, so no dark
    rim appears when the game smooths the picture (docs/ART_GUIDE.md 10.3).
Output: assets/sprites/painted/<name>.png, and a bigger preview on grass at
build/preview/<name>.png to look at (not committed). Needs Python 3 and Pillow.

If a white or very pale part of the art goes missing (birch bark, snow), ask
ChatGPT for a see-through background, or add --corners-only to clear only the
background that touches the picture's edge.
"""
import argparse
import os
import re
import statistics

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTPUT_DIR = os.path.join(ROOT, "assets", "sprites", "painted")
PREVIEW_DIR = os.path.join(ROOT, "build", "preview")
FRAME_WIDTH, FRAME_HEIGHT = 96, 144
FRAME_COUNT = 2
MARGIN = 2
CLEAR_UPTO = 16   # colour distance from the background at or below which a pixel is clear
SOLID_FROM = 120  # near a cleared area, the distance at which an edge pixel is fully solid
EDGE_BAND = 3     # how many pixels in from a cleared area count as soft edge
GRASS = (111, 154, 72, 255)  # palette "grass", for the preview


def background_colour(image):
    """The plain background colour, from the four corners; None if already see-through."""
    w, h = image.size
    corners = [image.getpixel(p) for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1))]
    if any(c[3] < 255 for c in corners):
        return None
    if any(max(abs(a - b) for a, b in zip(corners[0][:3], c[:3])) > 30
           for c in corners[1:]):
        raise ValueError(
            "the four corners are different colours; ask ChatGPT for a plain, "
            "single-colour background or a see-through one"
        )
    return tuple(int(statistics.median(c[i] for c in corners)) for i in range(3))


def remove_background(image, bg, corners_only):
    """Make the background clear and un-mix it from soft edges."""
    if corners_only:
        work = image.copy()
        w, h = work.size
        for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
            ImageDraw.floodfill(work, p, (*bg, 0), thresh=CLEAR_UPTO)
        reachable = work.getchannel("A").point(lambda a: 255 if a == 0 else 0)
        # Pixels next to the cleared area still get soft edges below.
        reachable = reachable.filter(ImageFilter.MaxFilter(5))
    else:
        reachable = None

    px = image.load()
    mask = reachable.load() if reachable else None
    w, h = image.size

    def dist(p):
        return max(abs(p[0] - bg[0]), abs(p[1] - bg[1]), abs(p[2] - bg[2]))

    # Pass 1: clear everything that is the background colour.
    clear = Image.new("L", (w, h), 0)
    cpx = clear.load()
    for y in range(h):
        for x in range(w):
            if (mask is None or mask[x, y]) and dist(px[x, y]) <= CLEAR_UPTO:
                px[x, y] = (*bg, 0)
                cpx[x, y] = 255

    # Pass 2: pixels just inside a cleared area are soft edges, part paint and part
    # background. Work out how much is paint, and take the background out of the colour.
    # Pale paint further inside the shape is left alone.
    band = clear.filter(ImageFilter.MaxFilter(EDGE_BAND * 2 + 1)).load()
    span = SOLID_FROM - CLEAR_UPTO
    for y in range(h):
        for x in range(w):
            if not band[x, y] or cpx[x, y]:
                continue
            r, g, b, a = px[x, y]
            d = dist((r, g, b))
            if d >= SOLID_FROM:
                continue
            k = (d - CLEAR_UPTO) / span  # 0 = background, 1 = paint
            # observed = paint * k + background * (1 - k): solve for paint
            paint = [min(255, max(0, round((c - bc * (1 - k)) / k)))
                     for c, bc in zip((r, g, b), bg)]
            px[x, y] = (*paint, round(a * k))


def bleed_edges(frame, steps=4):
    """Give clear pixels the colour of the nearest painted pixel (alpha untouched)."""
    alpha = frame.getchannel("A")
    solid = alpha.point(lambda a: 255 if a > 0 else 0)
    colour = Image.new("RGB", frame.size, (0, 0, 0))
    colour.paste(frame.convert("RGB"), mask=solid)
    filled = solid
    for _ in range(steps):
        grown = colour.filter(ImageFilter.MaxFilter(3))
        grown_mask = filled.filter(ImageFilter.MaxFilter(3))
        new = ImageChops.subtract(grown_mask, filled)
        colour.paste(grown, mask=new)
        filled = grown_mask
    out = colour.convert("RGBA")
    out.putalpha(alpha)
    return out


def base_x(art):
    """Horizontal middle of the bottom row of paint (the trunk base or feet)."""
    alpha = art.getchannel("A")
    bottom = art.height - 1
    row = [alpha.getpixel((x, bottom)) for x in range(art.width)]
    return sum((x + 0.5) * v for x, v in enumerate(row)) / sum(row)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", help="big PNG with two side-by-side frames")
    parser.add_argument("name", help="sprite name, e.g. sugar_maple_summer")
    parser.add_argument("--corners-only", action="store_true",
                        help="only clear background that touches the picture's edge")
    args = parser.parse_args()

    if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", args.name):
        parser.error("name must be lower case letters, numbers and _ (e.g. sugar_maple_summer)")

    try:
        with Image.open(args.source) as opened:
            image = opened.convert("RGBA")
        if image.width % FRAME_COUNT:
            image = image.crop((0, 0, image.width - image.width % FRAME_COUNT, image.height))
        fw = image.width // FRAME_COUNT
        arts = []
        for i in range(FRAME_COUNT):
            frame = image.crop((i * fw, 0, (i + 1) * fw, image.height))
            bg = background_colour(frame)
            if bg is not None:
                remove_background(frame, bg, args.corners_only)
            box = frame.getchannel("A").getbbox()
            if box is None:
                raise ValueError(f"frame {i + 1} is empty after removing the background")
            arts.append(frame.crop(box))
    except (OSError, ValueError) as error:
        parser.error(str(error))

    # One scale for every frame, so the frames line up.
    half = FRAME_WIDTH / 2 - MARGIN
    scale = 1.0
    for art in arts:
        bx = base_x(art)
        scale = min(scale, (FRAME_HEIGHT - 2 * MARGIN) / art.height,
                    half / bx, half / (art.width - bx))

    sheet = Image.new("RGBA", (FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT), (0, 0, 0, 0))
    for i, art in enumerate(arts):
        bx = base_x(art)
        small = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))),
                           Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", (FRAME_WIDTH, FRAME_HEIGHT), (0, 0, 0, 0))
        x = max(MARGIN, min(FRAME_WIDTH - MARGIN - small.width, round(FRAME_WIDTH / 2 - bx * scale)))
        frame.alpha_composite(small, (x, FRAME_HEIGHT - MARGIN - small.height))
        sheet.alpha_composite(bleed_edges(frame), (i * FRAME_WIDTH, 0))

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    output = os.path.join(OUTPUT_DIR, args.name + ".png")
    sheet.save(output, format="PNG")

    os.makedirs(PREVIEW_DIR, exist_ok=True)
    preview = Image.new("RGBA", sheet.size, GRASS)
    preview.alpha_composite(sheet)
    preview = preview.resize((sheet.width * 3, sheet.height * 3), Image.Resampling.BILINEAR)
    preview_path = os.path.join(PREVIEW_DIR, args.name + ".png")
    preview.save(preview_path)

    print(f"Saved {os.path.relpath(output, ROOT)} ({sheet.width}x{sheet.height}, "
          f"{FRAME_COUNT} frames of {FRAME_WIDTH}x{FRAME_HEIGHT})")
    print(f"Preview on grass: {os.path.relpath(preview_path, ROOT)}")


if __name__ == "__main__":
    main()
