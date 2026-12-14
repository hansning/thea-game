#!/usr/bin/env python3
"""Make the painted ground sheet from Gemini's flat ground textures.

Use: python3 tools/make_painted_ground.py

Gemini painted the ground as flat rectangles (art_raw/ground/), several
panels side by side. The game's ground tiles are diamonds (src/world_draw.lua
draws them from a sheet laid out like scrabling's isometric_tiles.png: 11
cells to a row, the diamond's top point at (16, 8) of each 32x32 cell, with a
strip of earth below it).

This script:
  - finds each panel in a texture (the panels are cut into equal parts, and a
    little is trimmed off every side to lose borders and gutters);
  - takes a square from the middle of the panel and lays it into a diamond
    (turned 45 degrees and squashed to half height, like the game's ground);
  - starts from scrabling's sheet blown up 2x and pastes the painted diamonds
    over the cells listed in TILES, so the earth strips and any cell Gemini
    hasn't painted stay as they were.
Output: assets/sprites/painted/ground.png (704x704, 64x64 cells, 2x size).

It also makes assets/sprites/painted/ground_soft.png: the same painted cells
(same cell numbers, 11 to a row) but each 92x64, with the diamond in the
middle and its painting carried on past the diamond's edges, fading out.
The game draws these bigger, soft-edged diamonds for the open ground, so
grass, paths and soil melt into each other instead of meeting at hard lines.
The textures are made tileable first (seamless when repeated), so two tiles
of the same grass join without a seam.
"""
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "art_raw", "ground")
BASE_SHEET = os.path.join(ROOT, "assets", "thirdparty", "scrabling", "tiles", "isometric_tiles.png")
OUTPUT = os.path.join(ROOT, "assets", "sprites", "painted", "ground.png")
SOFT_OUTPUT = os.path.join(ROOT, "assets", "sprites", "painted", "ground_soft.png")
WORLD_DIR = os.path.join(ROOT, "assets", "sprites", "painted", "ground_world")
WASH_OUTPUT = os.path.join(ROOT, "assets", "sprites", "painted", "ground_wash.png")
SOFT_W, SOFT_H = 92, 64   # one soft cell (2x size); 11 cells = 1012 px, under 1024
SOFT_GROW = 1.3           # the soft diamond reaches 1.3x the tile; must match world_draw.lua
CELL = 64          # 2x scrabling's 32
TRIM = 0.08        # share of each panel trimmed off every side (borders, gutters)

# cell number in the sheet -> (texture file, how many panels it has, which
# panel, and optionally degrees to turn it for a different-looking copy)
# Cell numbers are the ISO_TILE numbers in src/world_draw.lua.
TILES = {
    # Draw Things repaints of Gemini's panels (2026-12-09, tools/draw_batch.py
    # batch 10_ground), shrunk to 512 px in art_raw/ground/dt/: one square
    # texture per file, so 1 panel, panel 1.
    # (the yard's three grass tiles share one panel, so a field has no seams)
    22: ("dt/ground_short_grass.png", 1, 1),          # short yard grass
    23: ("dt/ground_short_grass.png", 1, 1),
    24: ("dt/ground_short_grass.png", 1, 1),
    35: ("dt/ground_forest_floor.png", 1, 1),          # forest floor
    29: ("dt/ground_forest_floor.png", 1, 1),
    27: ("dt/ground_mowed.png", 1, 1),   # mowed
    # tall wild grass: Claude's code-painted grass (tools/make_grass_tiles.py, Hans
    # picked it 2026-12-08), painted standing up in screen space. "iso" = cut from
    # tall_grass_iso.png by grid position (col % 2, row % 2); world_draw picks
    # fallow, fallow_2, _3, _4 the same way, so neighbours always join.
    33: ("tall_grass_iso.png", "iso", (0, 0)),
    34: ("tall_grass_iso.png", "iso", (1, 0)),
    38: ("tall_grass_iso.png", "iso", (0, 1)),
    39: ("tall_grass_iso.png", "iso", (1, 1)),
    30: ("dt/ground_meadow.png", 1, 1),   # weedy meadow, with clover flowers
    31: ("dt/ground_meadow.png", 1, 1),
    0: ("dt/ground_dirt_path.png", 1, 1),      # dry dirt path
    18: ("dt/ground_dry_field.png", 1, 1),     # a dried-out neighbour's field
    11: ("dt/ground_packed_soil.png", 1, 1),    # packed old field
    17: ("dt/ground_loose_soil.png", 1, 1),    # loosened soil
    25: ("dt/ground_raked_bed.png", 1, 1),    # raked bed, in rows
    61: ("dt/ground_cobbles.png", 1, 1),    # village cobbles
    63: ("dt/ground_slabs.png", 1, 1),    # village square slabs
}


# One painting spread across many tiles (Hans, 2026-12-09: "the ground tiles
# are very tile like"). Each texture below is laid flat on the ground at the
# game's angle and saved as one picture that repeats every TILES tiles each
# way; the game (world_draw.lua) lets each tile show only its own slice of it,
# picked by where the tile is, so a field reads as one painting. TILES must be
# 2 or 4 (pictures stay power-of-two sized, which the browser version needs to
# repeat them). Names and sizes must match data/painted.lua groundWorld.
WORLD = {
    "short_grass": ("dt/ground_short_grass.png", 4),
    "mowed": ("dt/ground_mowed.png", 4),
    "meadow": ("dt/ground_meadow.png", 4),
    "forest_floor": ("dt/ground_forest_floor.png", 4),
    "dirt_path": ("dt/ground_dirt_path.png", 2),
    "dry_field": ("dt/ground_dry_field.png", 4),
    "packed_soil": ("dt/ground_packed_soil.png", 2),
    "loose_soil": ("dt/ground_loose_soil.png", 2),
    "raked_bed": ("dt/ground_raked_bed.png", 2),
    "cobbles": ("dt/ground_cobbles.png", 2),
    "slabs": ("dt/ground_slabs.png", 2),
    # already painted for the game's view, repeating every 2 tiles (4x size): copied as is
    "tall_grass": ("tall_grass_iso.png", 2, "as is"),
}


# Tone changes for paintings that came out too alike (Hans, 2026-12-09: "raked
# and broadforked beds look the same"). Freshly loosened soil is dark, moist
# and crumbly; a raked bed is drier on top, lighter, with clear rows. Per source
# file: (brightness, contrast, colour). 1 = unchanged.
# Hans, 2026-12-14 (the watercolour target look): greens a little paler, softer
# and warmer, and the raked bed's rows much gentler (they read as big dark
# stripes); the loose soil a touch lighter so it isn't a black patch.
TONE = {
    "dt/ground_loose_soil.png": (0.72, 1.1, 0.95),
    "dt/ground_raked_bed.png": (1.08, 1.0, 0.95),
    "dt/ground_short_grass.png": (1.06, 0.88, 0.85),
    "dt/ground_mowed.png": (1.06, 0.88, 0.85),
    "dt/ground_meadow.png": (1.05, 0.9, 0.88),
    "dt/ground_forest_floor.png": (1.06, 0.9, 0.88),
    "dt/ground_dry_field.png": (1.04, 0.9, 0.9),
}


def toned(image, file):
    """The painting with its TONE change (if any), keeping its alpha."""
    if file not in TONE:
        return image
    bright, contrast, colour = TONE[file]
    alpha = image.getchannel("A") if image.mode == "RGBA" else None
    rgb = image.convert("RGB")
    rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
    rgb = ImageEnhance.Brightness(rgb).enhance(bright)
    rgb = ImageEnhance.Color(rgb).enhance(colour)
    if alpha is None:
        return rgb.convert(image.mode)
    rgb.putalpha(alpha)
    return rgb


def tileable_soft(square):
    """Make a square painting repeat without seams, without ghosting: the
    "periodic plus smooth" split (L. Moisan, 2011). The jump in colour
    between opposite edges is spread out as a very smooth, gentle shading
    across the whole square and taken away, so what's left joins itself
    edge to edge while every brushstroke stays where it was painted."""
    u = np.asarray(square.convert("RGB"), np.float64)
    h, w = u.shape[:2]
    v = np.zeros_like(u)
    v[0] += u[-1] - u[0]
    v[-1] += u[0] - u[-1]
    v[:, 0] += u[:, -1] - u[:, 0]
    v[:, -1] += u[:, 0] - u[:, -1]
    q = np.arange(h).reshape(h, 1)
    r = np.arange(w).reshape(1, w)
    den = (2 * np.cos(2 * np.pi * q / h) + 2 * np.cos(2 * np.pi * r / w) - 4)
    den[0, 0] = 1
    smooth = np.zeros_like(u)
    for c in range(3):
        f = np.fft.fft2(v[..., c]) / den
        f[0, 0] = 0
        smooth[..., c] = np.real(np.fft.ifft2(f))
    return Image.fromarray(np.clip(u - smooth + 0.5, 0, 255).astype(np.uint8), "RGB")


def wrap_resize(square, size):
    """Resize a seamless picture and keep it seamless (resize a 3x3 copy, cut out the middle)."""
    w, h = square.size
    big = Image.new("RGB", (w * 3, h * 3))
    for i in range(3):
        for j in range(3):
            big.paste(square, (i * w, j * h))
    big = big.resize((size[0] * 3, size[1] * 3), Image.Resampling.LANCZOS)
    return big.crop((size[0], size[1], size[0] * 2, size[1] * 2))


def world_texture(square, tiles):
    """Lay a seamless square texture flat on the ground for the game's view.

    The square covers tiles x tiles ground tiles and is squashed to half
    height like the ground (64*tiles x 32*tiles here, at 2x). It isn't turned
    45 degrees: the paintings' brushstrokes run across, and turned they became
    diagonal streaks. A tile's diamond is 32x16 on screen, so the picture
    repeats exactly on the tile grid."""
    return wrap_resize(square.convert("RGB"), (64 * tiles, 32 * tiles))


def smooth_noise(size, blobs, seed):
    """Seamless soft noise around 0: random values on a blobs x blobs grid,
    blurred with wrap-around so it repeats without a seam."""
    rng = np.random.default_rng(seed)
    small = Image.fromarray((rng.random((blobs, blobs)) * 255).astype(np.uint8), "L")
    piece = small.resize((size, size), Image.Resampling.BICUBIC)
    tiled = Image.new("L", (size * 3, size * 3))
    for i in range(3):
        for j in range(3):
            tiled.paste(piece, (i * size, j * size))
    tiled = tiled.filter(ImageFilter.GaussianBlur(size / blobs * 0.6))
    a = np.asarray(tiled, dtype=np.float32)[size:2 * size, size:2 * size]
    return (a - a.mean()) / (a.std() + 1e-6) / 2


def wash(size=256):
    """A soft watercolour wash laid over the whole ground (seamless): warm
    ochre pools and cool sage pools a few tiles across, with a faint paper
    grain, so neighbouring tiles of the same ground still differ, the way a
    painted field does. The game multiplies the ground by it, like a glaze of
    see-through paint: white changes nothing, and it only ever deepens and
    tints, never greys the ground over."""
    tone = smooth_noise(size, 5, 1) * 0.8 + smooth_noise(size, 12, 2) * 0.3
    depth = np.clip(np.abs(tone) - 0.08, 0, 1)[..., None] * 1.6
    warm = np.array([1.0, 0.90, 0.74], np.float32)      # an ochre glaze
    cool = np.array([0.84, 0.93, 0.88], np.float32)     # a sage glaze
    glaze = np.where(tone[..., None] > 0, warm, cool)
    out = 1 - (1 - glaze) * np.clip(depth, 0, 1)
    rng = np.random.default_rng(3)
    grain = Image.fromarray((rng.random((size, size)) * 255).astype(np.uint8), "L")
    grain = np.asarray(grain.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
    out = out * (1 - (grain[..., None] - 0.5) * 0.04)
    rgb = np.clip(out * 255 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(rgb, "RGB")


def panel(texture, count, index, size=256):
    """One panel of a texture, trimmed, as the biggest square in its middle."""
    w, h = texture.size
    pw = w / count
    left, right = (index - 1) * pw, index * pw
    left, right = left + pw * TRIM, right - pw * TRIM
    top, bottom = h * TRIM, h * (1 - TRIM)
    side = min(right - left, bottom - top)
    cx, cy = (left + right) / 2, (top + bottom) / 2
    box = tuple(round(v) for v in (cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2))
    return texture.crop(box).resize((size, size), Image.Resampling.LANCZOS)


def tileable(square):
    """Make a square texture seamless when repeated: near its edges, show the
    texture shifted by half (whose middle has no seam), fading to the
    original in the centre."""
    w, h = square.size
    shifted = ImageChops.offset(square, w // 2, h // 2)
    # 0 in the middle, 255 at the edges
    edge = Image.new("L", (w, h))
    px = edge.load()
    for y in range(h):
        for x in range(w):
            d = max(abs(x - w / 2) / (w / 2), abs(y - h / 2) / (h / 2))
            px[x, y] = max(0, min(255, round((d - 0.55) / 0.4 * 255)))
    return Image.composite(shifted, square, edge)


def soft_cell(square):
    """A 92x64 soft cell: the diamond (64x32, middle at 46, 32) painted from a
    tileable square, carried on past its edges and fading out by SOFT_GROW."""
    w = square.width
    big = Image.new("RGBA", (w * 3, w * 3))
    for i in range(3):
        for j in range(3):
            big.paste(square, (i * w, j * w))
    # ground point (x, y) (0..1 across the tile) sits at
    # u = 46 + (x - y) * 32, v = 16 + (x + y) * 16; look back from each pixel
    s = w
    a, b = s / 64, s / 32
    # x*s = a*(u-46) + b*(v-16), y*s = -a*(u-46) + b*(v-16); offset into the 3x3 middle
    data = (a, b, -a * 46 - b * 16 + w, -a, b, a * 46 - b * 16 + w)
    tile = big.transform((SOFT_W, SOFT_H), Image.Transform.AFFINE, data,
                         resample=Image.Resampling.BICUBIC)
    # alpha: solid inside the diamond, fading to clear at SOFT_GROW
    mask = Image.new("L", (SOFT_W, SOFT_H), 0)
    mp = mask.load()
    for v in range(SOFT_H):
        for u in range(SOFT_W):
            # diamond "distance": 1 on the tile's edge
            d = abs(u + 0.5 - 46) / 32 + abs(v + 0.5 - 32) / 16
            t = max(0.0, min(1.0, (SOFT_GROW - d) / (SOFT_GROW - 1)))
            mp[u, v] = max(0, min(255, round(t * t * 255)))
    tile.putalpha(ImageChops.multiply(tile.getchannel("A"), mask))
    return tile


def diamond(square):
    """Lay a square texture into the 64x32 diamond at the top of a 64x64 cell.

    A ground point (x, y) from 0 to 1 sits on screen at
    u = 32 + (x - y) * 32, v = 16 + (x + y) * 16, so each screen pixel looks
    back at x = (u - 32) / 64 + (v - 16) / 32, y = (v - 16) / 32 - (u - 32) / 64."""
    full = square.width
    s = full * 0.94              # stay a little inside the square, so the
    m = full * 0.03              # one-pixel overlap never samples off its edge
    a, b = s / 64, s / 32
    data = (a, b, -s / 2 - b * 16 + m, -a, b, s / 2 - b * 16 + m)
    return square.transform((CELL, CELL), Image.Transform.AFFINE, data,
                            resample=Image.Resampling.BICUBIC)


def iso_cells(texture, part):
    """The diamond cell and the soft cell for one grid part (i, j) of a
    screen-space texture painted at 4x (see make_grass_tiles.py tall_grass_iso):
    it repeats every 256 across, 128 down and (128, 64)."""
    w, h = texture.size
    big = Image.new("RGBA", (w * 3, h * 3))
    for i in range(3):
        for j in range(3):
            big.paste(texture, (i * w, j * h))
    i, j = part
    # the tile's middle: one grid step along col moves (64, 32), along row (-64, 32)
    cx = w + w / 2 + (i - j) * 64
    cy = h + h / 2 + (i + j) * 32
    soft = big.crop((round(cx - 92), round(cy - 64), round(cx + 92), round(cy + 64)))
    soft = soft.resize((SOFT_W, SOFT_H), Image.Resampling.LANCZOS)
    mask = Image.new("L", (SOFT_W, SOFT_H), 0)
    mp = mask.load()
    for v in range(SOFT_H):
        for u in range(SOFT_W):
            d = abs(u + 0.5 - 46) / 32 + abs(v + 0.5 - 32) / 16
            t = max(0.0, min(1.0, (SOFT_GROW - d) / (SOFT_GROW - 1)))
            mp[u, v] = max(0, min(255, round(t * t * 255)))
    soft.putalpha(mask)
    tile = big.crop((round(cx - 64), round(cy - 64), round(cx + 64), round(cy + 64)))
    return tile.resize((CELL, CELL), Image.Resampling.LANCZOS), soft


def main():
    with Image.open(BASE_SHEET) as opened:
        base = opened.convert("RGBA")
    sheet = base.resize((base.width * 2, base.height * 2), Image.Resampling.NEAREST)
    textures = {}
    # the diamond, one pixel bigger all round so neighbours overlap a touch (no seams)
    mask = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(mask).polygon([(32, 15), (65, 32), (32, 50), (-1, 32)], fill=255)
    # above the diamond's sides: cleared, so no pixel-art grass blades poke out
    above = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(above).polygon([(0, 0), (64, 0), (64, 32), (32, 16), (0, 32)], fill=255)
    clear = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    soft = Image.new("RGBA", (11 * SOFT_W, (max(TILES) // 11 + 1) * SOFT_H), (0, 0, 0, 0))
    for cell, entry in sorted(TILES.items()):
        name, count, index = entry[:3]
        turn = entry[3] if len(entry) > 3 else 0
        if name not in textures:
            with Image.open(os.path.join(RAW, name)) as opened:
                textures[name] = toned(opened.convert("RGBA"), name)
        if count == "iso":
            tile, soft_one = iso_cells(textures[name], index)
        else:
            square = tileable(panel(textures[name], count, index).rotate(turn))
            tile, soft_one = diamond(square), soft_cell(square)
        soft.paste(soft_one, ((cell % 11) * SOFT_W, (cell // 11) * SOFT_H))
        x, y = (cell % 11) * CELL, (cell // 11) * CELL
        sheet.paste(clear, (x, y), above)
        sheet.paste(tile, (x, y), mask)
    os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
    sheet.save(OUTPUT)
    soft.save(SOFT_OUTPUT)
    os.makedirs(WORLD_DIR, exist_ok=True)
    for name, entry in sorted(WORLD.items()):
        file, tiles = entry[:2]
        with Image.open(os.path.join(RAW, file)) as opened:
            if len(entry) > 2:
                opened.convert("RGB").save(os.path.join(WORLD_DIR, name + ".png"))
                continue
            square = tileable_soft(panel(toned(opened.convert("RGBA"), file), 1, 1, size=512))
        world_texture(square, tiles).save(os.path.join(WORLD_DIR, name + ".png"))
    wash().save(WASH_OUTPUT)
    print(f"Saved {os.path.relpath(OUTPUT, ROOT)} ({sheet.width}x{sheet.height}, "
          f"{len(TILES)} painted cells)")


if __name__ == "__main__":
    main()
