#!/usr/bin/env python3
"""Pack a big painted image from ChatGPT into a game-ready sprite sheet.

Use: python3 tools/pack_painted.py art_raw/maple_summer.png maple_summer
     python3 tools/pack_painted.py art_raw/crops_carrot.png art_raw/crops_tomato.png \
             crops --frames 3 --size 48x48     (one row per file)

Each source is one row of frames side by side with empty space between them
(2 frames unless --frames says otherwise), either on a plain light background
or already see-through. The frames are cut at the empty columns, so they
don't need to be evenly spaced. The script:
  - removes the plain background, including gaps inside the shape (between
    branches), and takes the background tint out of soft edges;
  - scales every frame of a row by the same amount, so the trunk doesn't jump
    between frames, to fit the frame size (96x144 unless --size says
    otherwise) with a clear 2 px margin;
  - centres the base (the middle of the bottom row) 2 px above the bottom edge,
    or with --centre body the middle of the whole figure (walking characters);
  - gives the clear pixels the colour of the nearest painted edge, so no dark
    rim appears when the game smooths the picture (docs/ART_GUIDE.md 10.3).

After Codex has judged a batch (tools/review_batch.py):
     python3 tools/pack_painted.py --verdicts <batch-id>
packs only the pictures marked keep, one frame each, into build/packed/<batch-id>/,
and lists the ones to paint again. Add --to-game to put them in
assets/sprites/painted/; a sprite already there is left alone unless you add
--replace, because the game may expect more frames in it.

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
FAINT = 8         # alpha at or below which a pixel counts as clear (generator specks)
EDGE_BAND = 3     # how many pixels in from a cleared area count as soft edge
KIND_SIZES = {"crop": (48, 48), "plant": (48, 48), "prop": (96, 96), "animal": (96, 96),
              "tree": (96, 144), "character": (48, 96), "building": (192, 192)}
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


def fill_pockets(work, bg, step=8, near=6, window=9):
    """Clear plain background shut inside the shape (between legs, spokes, branches).

    Only smooth patches that match the background almost exactly count, so grey
    fur or stone, which always has some texture, stays. A smaller window finds
    smaller gaps (it's how many pixels across the smooth patch must be)."""
    difference = ImageChops.difference(work.convert("RGB"), Image.new("RGB", work.size, bg))
    r, g, b = difference.split()
    worst = ImageChops.lighter(ImageChops.lighter(r, g), b).filter(ImageFilter.MaxFilter(window)).load()
    px = work.load()
    for y in range(step, work.height - step, step):
        for x in range(step, work.width - step, step):
            if px[x, y][3] and worst[x, y] <= near:
                ImageDraw.floodfill(work, (x, y), (*bg, 0), thresh=CLEAR_UPTO)


def remove_background(image, bg, corners_only, pockets=False):
    """Make the background clear and un-mix it from soft edges.
    pockets = True clears gaps shut inside the shape; (step, near, window) tunes how small."""
    if corners_only:
        work = image.copy()
        w, h = work.size
        for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
            ImageDraw.floodfill(work, p, (*bg, 0), thresh=CLEAR_UPTO)
        if pockets:
            fill_pockets(work, bg, *(() if pockets is True else pockets))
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
            if d >= SOLID_FROM or d <= CLEAR_UPTO:   # (background colour the corners didn't reach)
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


def body_x(art):
    """Horizontal middle of all the paint, weighted by how solid it is.

    For a walking character: the bottom row is only one boot (the front foot
    or the back one), so centring on it made her jump sideways between steps
    (Hans, 2026-12-09). The middle of her whole body stays put."""
    alpha = art.getchannel("A")
    total = weighted = 0
    for x in range(art.width):
        column = sum(alpha.crop((x, 0, x + 1, art.height)).getdata())
        total += column
        weighted += (x + 0.5) * column
    return weighted / total if total else art.width / 2


def split_frames(image, count):
    """Cut a row into `count` frames at the empty columns between them.

    The frames don't have to be evenly spaced. If the gaps can't be found
    (fewer shapes than frames), the row is cut into equal parts instead."""
    alpha = image.getchannel("A")
    w, h = image.size
    filled = [alpha.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(w)]
    runs = []  # [start, end) of each run of painted columns
    x = 0
    while x < w:
        if filled[x]:
            start = x
            while x < w and filled[x]:
                x += 1
            runs.append([start, x])
        else:
            x += 1
    # Drop stray specks (narrower than 2% of the row).
    runs = [r for r in runs if r[1] - r[0] >= max(2, w // 50)] or runs
    # A shape split in two: join across the narrowest gap until it fits.
    while len(runs) > count:
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = gaps.index(min(gaps))
        runs[i:i + 2] = [[runs[i][0], runs[i + 1][1]]]
    if len(runs) < count:
        fw = w // count
        runs = [[i * fw, (i + 1) * fw] for i in range(count)]
    arts = []
    for i, (a, b) in enumerate(runs):
        frame = image.crop((a, 0, b, h))
        box = frame.getchannel("A").getbbox()
        if box is None:
            raise ValueError(f"frame {i + 1} is empty after removing the background")
        arts.append(frame.crop(box))
    return arts


def row_scale(arts, fw, fh, centre=base_x):
    """The biggest scale that fits every frame of a row into its frame."""
    half = fw / 2 - MARGIN
    scale = 1.0
    for art in arts:
        bx = centre(art)
        scale = min(scale, (fh - 2 * MARGIN) / art.height,
                    half / max(bx, 1), half / max(art.width - bx, 1))
    return scale


def pack_row(arts, fw, fh, solid=1.0, scale=None, centre=base_x):
    """Scale a row of frames by one amount and stand each on the ground line."""
    if scale is None:
        scale = row_scale(arts, fw, fh, centre)
    row = Image.new("RGBA", (fw * len(arts), fh), (0, 0, 0, 0))
    for i, art in enumerate(arts):
        bx = centre(art)
        small = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))),
                           Image.Resampling.LANCZOS)
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        x = max(MARGIN, min(fw - MARGIN - small.width, round(fw / 2 - bx * scale)))
        frame.alpha_composite(small, (x, fh - MARGIN - small.height))
        if solid != 1.0:
            # Shrinking turns hair-thin lines into faint, half-clear pixels.
            # Multiply the see-through amount back up (the colours stay).
            frame.putalpha(frame.getchannel("A").point(lambda a: min(255, round(a * solid))))
        row.alpha_composite(bleed_edges(frame), (i * fw, 0))
    return row


def cut_source(source, count, corners_only, trim=0):
    """Open one painting, clear its background and cut it into frames."""
    with Image.open(source) as opened:
        image = opened.convert("RGBA")
    if trim:
        image = image.crop((trim, trim, image.width - trim, image.height - trim))
    bg = background_colour(image)
    if bg is not None:
        remove_background(image, bg, corners_only, pockets=bool(trim))
    # Image generators leave nearly invisible specks in "see-through"
    # areas; clear them so they don't count as part of a frame.
    image.putalpha(image.getchannel("A").point(lambda a: 0 if a <= FAINT else a))
    return split_frames(image, count)


def pack_verdicts(source, size, solid, to_game, replace):
    """Pack a judged batch: keepers only, and say what needs painting again."""
    import review_batch   # only needed here
    batch_id, keep, redo, missing = review_batch.load_verdicts(source)
    folder = OUTPUT_DIR if to_game else os.path.join(ROOT, "build", "packed", batch_id)
    os.makedirs(folder, exist_ok=True)
    packed, unusable = 0, []
    for entry in keep:
        output = os.path.join(folder, entry["name"] + ".png")
        if to_game and os.path.exists(output) and not replace:
            print(f"  skipped {entry['name']}: already in the game (--replace to overwrite it)")
            continue
        fw, fh = size or KIND_SIZES.get(entry["kind"], (FRAME_WIDTH, FRAME_HEIGHT))
        try:
            # Clear only from the edges in, so pale paint inside (birch bark, wool) stays.
            # ComfyUI leaves a few odd-coloured pixels in the very corner, so trim those off.
            arts = cut_source(os.path.join(ROOT, entry["file"]), 1, True, trim=8)
        except (OSError, ValueError) as error:
            print(f"  couldn't cut out {entry['name']}: {error}")
            unusable.append({**entry, "reason": "background won't cut out"})
            continue
        pack_row(arts, fw, fh, solid).save(output, format="PNG")
        packed += 1
    print(f"Packed {packed} of {len(keep)} keepers into {os.path.relpath(folder, ROOT)}/")
    # A keeper that can't be cut out is no use to the game, so it's painted again too.
    bad = {entry["id"] for entry in unusable}
    review_batch.report(batch_id, [e for e in keep if e["id"] not in bad], redo + unusable, missing)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", nargs="*",
                        help="big PNG(s), one row of side-by-side frames each; "
                             "several make a sheet with one row per file, in order; "
                             "then the sprite name, e.g. maple_summer")
    parser.add_argument("--verdicts", metavar="BATCH",
                        help="pack a judged batch: its id, or a path to its verdicts.csv")
    parser.add_argument("--to-game", action="store_true",
                        help="with --verdicts: save into assets/sprites/painted/")
    parser.add_argument("--replace", action="store_true",
                        help="with --to-game: overwrite sprites that are already there")
    parser.add_argument("--frames", type=int, default=FRAME_COUNT,
                        help=f"frames in each row (default {FRAME_COUNT})")
    parser.add_argument("--size", default=None,
                        help=f"one frame in the game, WIDTHxHEIGHT (default "
                             f"{FRAME_WIDTH}x{FRAME_HEIGHT}; crops and small things 48x48)")
    parser.add_argument("--solid", type=float, default=1.0,
                        help="make thin, see-through bits more solid after shrinking "
                             "(e.g. 1.8; fine stems turn ghostly at game size)")
    parser.add_argument("--same-scale", action="store_true",
                        help="scale every row by the same amount (a character "
                             "stays the same size whichever way she faces)")
    parser.add_argument("--scale", type=float, default=None,
                        help="shrink every row by exactly this much (e.g. 0.48), so a "
                             "character matches her other sheets; the frame size must "
                             "be big enough to hold her")
    parser.add_argument("--centre", choices=["base", "body"], default="base",
                        help="what goes in the middle of each frame: the base (a tree's "
                             "trunk; the default) or the whole body (walking characters, "
                             "so they don't jump sideways between steps)")
    parser.add_argument("--corners-only", action="store_true",
                        help="only clear background that touches the picture's edge")
    args = parser.parse_args()

    if args.verdicts:
        size = re.fullmatch(r"(\d+)x(\d+)", args.size or "")
        if args.source or (args.size and not size):
            parser.error("--verdicts takes no file names, and --size is like 48x48")
        try:
            pack_verdicts(args.verdicts, tuple(map(int, size.groups())) if size else None,
                          args.solid, args.to_game, args.replace)
        except (OSError, ValueError, RuntimeError) as error:
            parser.exit(1, f"{error}\n")
        return
    if len(args.source) < 2:
        parser.error("give at least one picture and a sprite name (or --verdicts)")
    args.name = args.source.pop()
    if args.size is None:
        args.size = f"{FRAME_WIDTH}x{FRAME_HEIGHT}"

    if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", args.name):
        parser.error("name must be lower case letters, numbers and _ (e.g. maple_summer)")
    size = re.fullmatch(r"(\d+)x(\d+)", args.size)
    if not size or args.frames < 1:
        parser.error("--size is like 48x48, and --frames at least 1")
    fw, fh = int(size.group(1)), int(size.group(2))

    rows, cut = [], []
    try:
        for source in args.source:
            cut.append(cut_source(source, args.frames, args.corners_only))
    except (OSError, ValueError) as error:
        parser.error(str(error))
    centre = body_x if args.centre == "body" else base_x
    shared = min(row_scale(arts, fw, fh, centre) for arts in cut) if args.same_scale else None
    if args.scale:
        shared = args.scale
    rows = [pack_row(arts, fw, fh, args.solid, shared, centre) for arts in cut]

    sheet = Image.new("RGBA", (fw * args.frames, fh * len(rows)), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        sheet.alpha_composite(row, (0, r * fh))

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    output = os.path.join(OUTPUT_DIR, args.name + ".png")
    sheet.save(output, format="PNG")

    os.makedirs(PREVIEW_DIR, exist_ok=True)
    preview = Image.new("RGBA", sheet.size, GRASS)
    preview.alpha_composite(sheet)
    preview = preview.resize((sheet.width * 3, sheet.height * 3), Image.Resampling.BILINEAR)
    preview_path = os.path.join(PREVIEW_DIR, args.name + ".png")
    preview.save(preview_path)

    print(f"Saved {os.path.relpath(output, ROOT)} ({sheet.width}x{sheet.height}: "
          f"{len(rows)} row(s) of {args.frames} frames, {fw}x{fh} each)")
    print(f"Preview on grass: {os.path.relpath(preview_path, ROOT)}")


if __name__ == "__main__":
    main()
