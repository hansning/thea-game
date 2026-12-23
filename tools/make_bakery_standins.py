#!/usr/bin/env python3
"""Stand-in art for the bakery (2026-12-22), until real paintings replace it.

  bakery_icons.png  butter tart, rye loaf, onion pie: 64x64 each

Run from the repo folder. Needs Pillow. Poses: data/painted.lua base.bakery_icons.
"""
import os

from PIL import Image, ImageDraw

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sprites", "painted")
INK = (58, 44, 36, 255)


def tart(d):
    d.polygon([(28, 124), (228, 124), (196, 208), (60, 208)], fill=(206, 150, 84, 255), outline=INK, width=8)
    for x in range(64, 210, 32):
        d.line((x, 132, x + (128 - x) // 6, 200), fill=(168, 112, 60, 255), width=6)
    d.ellipse((20, 72, 236, 164), fill=(222, 172, 102, 255), outline=INK, width=8)
    d.ellipse((48, 88, 208, 148), fill=(166, 92, 36, 255))
    d.ellipse((72, 96, 140, 118), fill=(206, 134, 60, 255))


def loaf(d):
    d.rounded_rectangle((20, 80, 236, 200), 56, fill=(140, 88, 50, 255), outline=INK, width=8)
    d.rounded_rectangle((40, 92, 216, 140), 24, fill=(172, 114, 68, 255))
    for x in (76, 120, 164):
        d.line((x, 104, x + 24, 144), fill=(232, 206, 164, 255), width=12)


def pie(d):
    d.ellipse((16, 84, 240, 216), fill=(196, 138, 76, 255), outline=INK, width=8)
    d.ellipse((40, 96, 216, 192), fill=(240, 214, 142, 255))
    for x, y in ((80, 128), (128, 116), (172, 136), (104, 160), (150, 164)):
        d.ellipse((x - 20, y - 12, x + 20, y + 12), outline=(196, 150, 100, 255), width=6)
        d.ellipse((x + 14, y + 6, x + 24, y + 14), fill=(112, 140, 74, 255))


def icons():
    sheet = Image.new("RGBA", (64 * 3, 64), (0, 0, 0, 0))
    for i, fn in enumerate((tart, loaf, pie)):
        big = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        fn(ImageDraw.Draw(big))
        sheet.paste(big.resize((64, 64), Image.LANCZOS), (i * 64, 0))
    sheet.save(os.path.join(ART, "bakery_icons.png"))


icons()
print("Saved bakery_icons.png")
