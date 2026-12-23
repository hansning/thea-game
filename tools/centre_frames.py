#!/usr/bin/env python3
"""Line up the frames of a packed walking sheet, so the character doesn't jump.

Use: python3 tools/centre_frames.py assets/sprites/painted/looks/thea_everyday.png 96x100

Each frame is slid sideways (never up or down: the feet stay on the ground
line) so the middle of the whole figure sits in the middle of the frame. The
packer used to centre the bottom row of paint, which for a stride is one boot,
so Thea jumped up to 15 pixels sideways between steps (Hans, 2026-12-09).
New packs can do this themselves: tools/pack_painted.py --centre body.
The sheet is changed in place. Needs Python 3 and Pillow.
"""
import re
import sys

from PIL import Image

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from pack_painted import bleed_edges, body_x  # noqa: E402


def main():
    if len(sys.argv) != 3 or not re.fullmatch(r"\d+x\d+", sys.argv[2]):
        sys.exit(__doc__)
    path = sys.argv[1]
    fw, fh = (int(n) for n in sys.argv[2].split("x"))
    sheet = Image.open(path).convert("RGBA")
    out = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    for y in range(0, sheet.height, fh):
        for x in range(0, sheet.width, fw):
            frame = sheet.crop((x, y, x + fw, y + fh))
            box = frame.getchannel("A").getbbox()
            if not box:
                continue
            art = frame.crop(box)
            left = round(fw / 2 - body_x(art))
            left = max(0, min(fw - art.width, left))    # keep it inside the frame
            moved = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
            moved.alpha_composite(art, (left, box[1]))
            # (clear pixels take the nearest edge's colour again: no dark rims)
            out.paste(bleed_edges(moved), (x, y))
            print(f"frame at {x},{y}: moved {left - box[0]:+d} px")
    out.save(path, format="PNG")


if __name__ == "__main__":
    main()
