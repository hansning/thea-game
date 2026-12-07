#!/usr/bin/env python3
"""Pack the first painted test sheet into a game-ready PNG.

Use: python3 tools/pack_painted.py big_source.png sugar_maple_summer

The source must have two frames side by side on a plain background. Each
frame is trimmed, scaled down to fit 96x144, and placed with a clear 2 px
margin and its base centred 2 px above the bottom edge. Output goes to
assets/sprites/painted/<name>.png. Requires Python 3 and Pillow.
"""
import argparse
import os
import re
import statistics

from PIL import Image, ImageDraw


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTPUT_DIR = os.path.join(ROOT, "assets", "sprites", "painted")
FRAME_WIDTH, FRAME_HEIGHT = 96, 144
FRAME_COUNT = 2
MARGIN = 2
BACKGROUND_TOLERANCE = 24


def remove_corner_background(frame):
    """Make a plain, opaque background transparent, leaving existing alpha alone."""
    corners = ((0, 0), (frame.width - 1, 0),
               (0, frame.height - 1), (frame.width - 1, frame.height - 1))
    opaque_corners = [
        point for point in corners if frame.getpixel(point)[3] == 255
    ]
    if not opaque_corners:
        return

    colours = [frame.getpixel(point)[:3] for point in opaque_corners]
    if any(max(abs(a - b) for a, b in zip(colours[0], colour)) > BACKGROUND_TOLERANCE
           for colour in colours[1:]):
        raise ValueError(
            "background corners differ; use a plain background or supply a PNG "
            "with transparency already applied"
        )

    background = tuple(
        int(statistics.median(colour[channel] for colour in colours))
        for channel in range(3)
    ) + (0,)
    for point in opaque_corners:
        ImageDraw.floodfill(
            frame, point, background, thresh=BACKGROUND_TOLERANCE
        )


def pack_frame(source_frame):
    remove_corner_background(source_frame)
    bounds = source_frame.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError("a frame is empty after background removal")

    art = source_frame.crop(bounds)
    alpha = art.getchannel("A")
    bottom = art.height - 1
    row_alpha = [alpha.getpixel((x, bottom)) for x in range(art.width)]
    total_alpha = sum(row_alpha)
    anchor_x = sum((x + 0.5) * value for x, value in enumerate(row_alpha)) / total_alpha

    max_width = FRAME_WIDTH - MARGIN * 2
    max_height = FRAME_HEIGHT - MARGIN * 2
    half_width = FRAME_WIDTH / 2 - MARGIN
    scale = min(
        max_width / art.width,
        max_height / art.height,
        half_width / anchor_x,
        half_width / (art.width - anchor_x),
        1,
    )
    width = max(1, round(art.width * scale))
    height = max(1, round(art.height * scale))
    art = art.resize((width, height), Image.Resampling.LANCZOS)

    frame = Image.new("RGBA", (FRAME_WIDTH, FRAME_HEIGHT), (0, 0, 0, 0))
    x = round(FRAME_WIDTH / 2 - anchor_x * scale)
    y = FRAME_HEIGHT - MARGIN - height
    frame.alpha_composite(art, (x, y))
    return frame


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", help="large PNG with two side-by-side frames")
    parser.add_argument("name", help="output sprite name (letters, numbers, _ or -)")
    args = parser.parse_args()

    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]*", args.name):
        parser.error(
            "name must start with a letter or number and contain only "
            "letters, numbers, _ or -"
        )

    try:
        with Image.open(args.source) as image:
            image = image.convert("RGBA")
            if image.width % FRAME_COUNT:
                parser.error("source image width must split evenly into two frames")
            frame_width = image.width // FRAME_COUNT
            frames = []
            for index in range(FRAME_COUNT):
                left = index * frame_width
                frames.append(
                    pack_frame(image.crop((left, 0, left + frame_width, image.height)))
                )
    except ValueError as error:
        parser.error(str(error))

    sheet = Image.new("RGBA", (FRAME_WIDTH * FRAME_COUNT, FRAME_HEIGHT), (0, 0, 0, 0))
    for index, frame in enumerate(frames):
        sheet.alpha_composite(frame, (index * FRAME_WIDTH, 0))

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    output = os.path.join(OUTPUT_DIR, args.name + ".png")
    sheet.save(output, format="PNG")
    print(f"Saved {output} ({sheet.width}x{sheet.height}, {FRAME_COUNT} frames)")


if __name__ == "__main__":
    main()
