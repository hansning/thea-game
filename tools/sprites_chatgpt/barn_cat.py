#!/usr/bin/env python3
"""Generate Thea's 24x24 pixel-art barn cat sprite sheet.

Run from the repository root:
    python3 tools/sprites_chatgpt/barn_cat.py

The output is assets/sprites/barn_cat.png: 8 columns x 2 rows of 24x24
RGBA frames. Pixels use only the named colours from data/palette.lua.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path("assets/sprites/barn_cat.png")
W = H = 24
COLS, ROWS = 8, 2
TRANSPARENT = (0, 0, 0, 0)

# Exact colours from docs/chatgpt/WORKFLOW.md / data/palette.lua.
C = {
    "ink": "#2b1e1a",
    "bark": "#4a3428",
    "cream": "#fbf4e4",
    "sand": "#efe2c4",
    "carrot_dark": "#c25a1f",
    "carrot": "#e57c2c",
    "pumpkin": "#f09a3e",
    "eye": "#2f5566",  # lake_dark
}

sheet = Image.new("RGBA", (W * COLS, H * ROWS), TRANSPARENT)


def poly(draw, pts, colour):
    draw.polygon(pts, fill=C[colour])


def line(draw, pts, colour, width=1):
    draw.line(pts, fill=C[colour], width=width, joint="curve")


def rect(draw, box, colour):
    draw.rectangle(box, fill=C[colour])


def ellipse(draw, box, colour):
    draw.ellipse(box, fill=C[colour])


def draw_cat(frame, facing, pose, phase=0):
    """Draw one cat in local 24x24 coordinates; ground contact is y=22."""
    d = ImageDraw.Draw(frame)

    if pose == "sleep":
        # Compact curled body, head tucked at lower-right; paws touch anchor line.
        line(d, [(7, 17), (5, 15), (5, 12), (7, 10), (9, 9)], "ink")
        line(d, [(7, 17), (5, 15), (5, 12), (7, 10), (9, 9)], "carrot_dark")
        ellipse(d, (6, 9, 18, 21), "ink")
        ellipse(d, (7, 10, 17, 20), "carrot")
        ellipse(d, (11, 12, 20, 20), "pumpkin")
        # Tucked head; a closed eye is a short dark line, not an open eye.
        ellipse(d, (13, 8, 21, 16), "ink")
        ellipse(d, (14, 9, 20, 15), "carrot")
        poly(d, [(14, 10), (14, 6), (17, 9)], "carrot")
        poly(d, [(18, 9), (21, 6), (21, 12)], "carrot")
        line(d, [(17, 13), (19, 13)], "bark")
        ellipse(d, (10, 17, 15, 20), "cream")
        # Tail wraps continuously around the rump.
        line(d, [(8, 17), (5, 18), (4, 20), (6, 21), (9, 20)], "ink", 3)
        line(d, [(8, 17), (5, 18), (4, 20), (6, 21), (9, 20)], "carrot")
        rect(d, (5, 20, 5, 20), "carrot_dark")
        return

    if pose == "sit":
        # Sitting rump and folded haunches.
        poly(d, [(7, 13), (10, 10), (15, 11), (18, 15), (18, 21), (8, 21), (6, 18)], "ink")
        poly(d, [(8, 14), (10, 11), (15, 12), (17, 15), (17, 20), (9, 20), (7, 18)], "carrot")
        ellipse(d, (10, 15, 16, 20), "pumpkin")
        # Chest and front paws; both paws share y=22.
        poly(d, [(14, 13), (18, 13), (20, 17), (19, 21), (14, 21), (13, 18)], "cream")
        rect(d, (14, 20, 16, 22), "ink")
        rect(d, (17, 20, 20, 22), "ink")
        rect(d, (15, 21, 16, 22), "cream")
        rect(d, (18, 21, 19, 22), "cream")
        # Head and ears.
        poly(d, [(13, 9), (13, 5), (16, 7), (18, 6), (21, 9), (21, 14), (18, 17), (14, 15), (12, 12)], "ink")
        poly(d, [(14, 9), (14, 6), (16, 8), (18, 7), (20, 10), (20, 13), (18, 16), (14, 14), (13, 12)], "carrot")
        poly(d, [(14, 7), (14, 6), (16, 8)], "sand")
        poly(d, [(18, 7), (20, 8), (20, 11), (18, 9)], "pumpkin")
        if facing == "front":
            rect(d, (16, 11, 16, 12), "eye")
            rect(d, (19, 11, 19, 12), "eye")
            rect(d, (17, 14, 18, 14), "cream")
            rect(d, (18, 14, 18, 14), "bark")
            poly(d, [(7, 15), (5, 17), (5, 20), (7, 21), (10, 20), (9, 18)], "ink")
            poly(d, [(7, 16), (6, 18), (6, 20), (8, 20), (9, 19)], "carrot_dark")
        else:
            # Back view: no eyes or muzzle; show nape stripes and tail.
            line(d, [(15, 10), (17, 9), (19, 10)], "carrot_dark")
            poly(d, [(7, 15), (5, 17), (5, 20), (7, 21), (10, 20), (9, 18)], "ink")
            poly(d, [(7, 16), (6, 18), (6, 20), (8, 20), (9, 19)], "carrot")
        return

    # Standing / walking body silhouette. The diagonal spine runs rump upper-left
    # to head lower-right, giving a clear isometric 3/4 read at native scale.
    poly(d, [(5, 12), (7, 9), (11, 9), (15, 12), (17, 16), (16, 20), (9, 20), (6, 17)], "ink")
    poly(d, [(6, 12), (8, 10), (11, 10), (15, 13), (16, 16), (15, 19), (9, 19), (7, 17)], "carrot")
    poly(d, [(9, 11), (12, 11), (15, 14), (14, 17), (10, 17), (8, 15)], "pumpkin")
    # Tabby saddle stripes, angled across the back.
    line(d, [(8, 12), (10, 14)], "carrot_dark")
    line(d, [(11, 11), (13, 13)], "carrot_dark")
    line(d, [(13, 14), (15, 16)], "carrot_dark")

    # Tail swings through four distinct positions during the walk cycle.
    if pose == "walk":
        tails = [
            [(7, 14), (5, 13), (4, 11), (5, 9), (7, 8)],
            [(7, 14), (5, 15), (4, 17), (5, 19), (7, 20)],
            [(7, 14), (5, 12), (4, 10), (5, 8), (7, 7)],
            [(7, 14), (5, 15), (4, 17), (5, 19), (8, 20)],
        ]
        tail = tails[phase % 4]
    else:
        tail = ([(7, 14), (5, 13), (4, 11), (4, 8), (5, 7)]
                if phase == 0 else
                [(7, 15), (5, 16), (4, 18), (5, 20)])
    line(d, tail, "ink", 3)
    line(d, tail, "carrot", 1)
    tx, ty = tail[-2]
    rect(d, (tx, ty, tx, ty), "carrot_dark")

    # Four legs are drawn as connected limbs, not detached circles. The diagonal
    # fore/hind pairs alternate through the walk frames; every paw ends at y=22.
    if pose == "walk":
        gait = [
            ((10, 17, 8, 21), (14, 17, 16, 21), (12, 18, 12, 21), (16, 17, 14, 21)),
            ((10, 17, 12, 21), (14, 17, 12, 21), (12, 18, 14, 21), (16, 17, 18, 21)),
            ((10, 17, 8, 21), (14, 17, 16, 21), (12, 18, 12, 21), (16, 17, 14, 21)),
            ((10, 17, 12, 21), (14, 17, 12, 21), (12, 18, 14, 21), (16, 17, 18, 21)),
        ][phase % 4]
    else:
        gait = ((10, 17, 10, 21), (14, 17, 15, 21), (12, 18, 12, 21), (16, 17, 17, 21))
    for x1, y1, x2, y2 in gait:
        line(d, [(x1, y1), (x2, y2)], "ink", 3)
        line(d, [(x1, y1), (x2, y2)], "carrot", 1)
        rect(d, (x2 - 1, 21, x2, 22), "ink")
        rect(d, (x2 - 1, 21, x2 - 1, 21), "cream")

    # Cream bib on the lower-right/front edge of the body.
    poly(d, [(13, 13), (16, 14), (17, 17), (15, 19), (12, 17)], "cream")
    # Head is set toward the lower-right, with a small notch in the left ear.
    poly(d, [(13, 8), (14, 5), (16, 7), (19, 6), (22, 9), (22, 13), (19, 16), (15, 15), (12, 12)], "ink")
    poly(d, [(14, 8), (15, 6), (16, 8), (19, 7), (21, 9), (21, 13), (19, 15), (15, 14), (13, 12)], "carrot")
    poly(d, [(14, 7), (14, 3), (17, 7)], "pumpkin")
    rect(d, (15, 5, 15, 5), "ink")  # tiny torn-ear notch
    poly(d, [(19, 7), (21, 6), (22, 10), (20, 9)], "pumpkin")

    if facing == "front":
        # Face points diagonally down-right; the muzzle is visible in profile.
        rect(d, (17, 10, 17, 11), "eye")
        rect(d, (20, 10, 20, 11), "eye")
        rect(d, (18, 13, 20, 14), "cream")
        rect(d, (20, 13, 20, 13), "bark")
        rect(d, (17, 9, 18, 9), "sand")
    else:
        # A genuinely rear-facing head: no eyes/muzzle, with nape markings instead.
        poly(d, [(14, 8), (15, 6), (16, 8), (19, 7), (21, 9), (21, 13), (19, 15), (15, 14), (13, 12)], "carrot")
        line(d, [(16, 9), (18, 10)], "carrot_dark")
        line(d, [(18, 12), (20, 13)], "carrot_dark")


def make_frame(facing, col):
    frame = Image.new("RGBA", (W, H), TRANSPARENT)
    if col in (0, 1):
        draw_cat(frame, facing, "idle", col)
    elif 2 <= col <= 5:
        draw_cat(frame, facing, "walk", col - 2)
    elif col == 6:
        draw_cat(frame, facing, "sit")
    else:
        draw_cat(frame, facing, "sleep")
    return frame


for row, facing in enumerate(("front", "back")):
    for col in range(COLS):
        sheet.alpha_composite(make_frame(facing, col), (col * W, row * H))

OUT.parent.mkdir(parents=True, exist_ok=True)
sheet.save(OUT)
print(f"Wrote {OUT} ({sheet.width}x{sheet.height}, RGBA)")
