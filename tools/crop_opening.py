#!/usr/bin/env python3
"""Get the five opening paintings (in the manner of Kawase Hasui, painted by ComfyUI on
Hans's Mac, 2026-12-24) ready for the game: trim their paper edges, and save 768 x 768.

Use: python3 tools/crop_opening.py <folder with the paintings>
They're on the art-review branch, in review/opening-stills-hasui/. Needs Pillow.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "scenes", "going_home")
DARK, FADE, EDGE = (38, 28, 26), 120, 985      # EDGE: above the lane's paper border
# the game's name, the painting's, and the part to keep (left, top, right, bottom).
# A bottom past the painting's edge fades into the dark, so what matters (the letters,
# the lane) sits higher up, clear of the storyteller's words.
PAINTINGS = [
    ("1_city", "1_city_H1b_dark", (12, 12, 1012, 1012)),
    ("2_letters", "2_letters_Hd55_paper", (0, 210, 1024, 1234)),
    ("3_last_letter", "3_last_letter_Hd62", (0, 0, 1000, 1000)),
    ("4_road", "4_road_Hd62", (30, 0, 1000, 970)),
    ("5_lane", "5_lane_H1", (30, 180, 980, 1130)),
]


def city_outside(im):
    """Thea is in the city when she reads the letters: turn the green fields
    outside the window into a misty blue shore."""
    r, g, b = im.split()
    green = ImageChops.subtract(g, b).point(lambda v: min(255, v * 30))
    window = Image.new("L", im.size, 0)
    ImageDraw.Draw(window).rectangle((284, 270, 772, 562), fill=255)
    not_wood = ImageChops.subtract(r, g).point(lambda v: 0 if v > 8 else 255)
    mask = ImageChops.multiply(ImageChops.multiply(green, window), not_wood)
    mask = mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
    light = im.convert("L").filter(ImageFilter.GaussianBlur(3))
    blue = Image.merge("RGB", [light.point(lambda v, a=a, k=k: int(a + v * k)) for a, k in ((34, .3), (48, .36), (66, .42))])
    return Image.composite(blue, im, mask)


def fade_out(im, bottom):
    """Make the painting taller, its last part sinking into the dark."""
    tall = Image.new("RGB", (im.width, bottom), DARK)
    shade = Image.new("L", (1, im.height), 255)
    for y in range(FADE):
        shade.putpixel((0, EDGE - 1 - y), int(255 * y / FADE))
    for y in range(EDGE, im.height):
        shade.putpixel((0, y), 0)
    tall.paste(im, (0, 0), shade.resize(im.size))
    return tall


for name, painting, keep in PAINTINGS:
    im = Image.open(os.path.join(sys.argv[1], painting + ".jpg")).convert("RGB")
    if name == "2_letters":
        im = city_outside(im)
    if keep[3] > im.height:
        im = fade_out(im, keep[3])
    im.crop(keep).resize((768, 768), Image.LANCZOS).save(os.path.join(OUT, name + ".jpg"), quality=88, optimize=True)
