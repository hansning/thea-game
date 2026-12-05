#!/usr/bin/env python3
"""Generate Thea's first 3x adventure-anime barn-cat sprite sheet.

Run from the repository root:
    python3 tools/sprites_chatgpt/barn_cat.py

Frames are 72x72 (3x the former 24px cell), arranged 8 columns x 2 rows.
The world anchor remains at the scaled equivalent of (12, 22): (36, 66).
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path("assets/sprites/barn_cat.png")
CELL = 72
SHEET = Image.new("RGBA", (CELL * 8, CELL * 2), (0, 0, 0, 0))
D = ImageDraw.Draw(SHEET)
INK, GINGER, SUN = "#35251f", "#d97832", "#f2a653"
SHADE, CREAM, EYE = "#a94d28", "#f5e4c5", "#273f43"

def oval(x, y, w, h, fill, outline=INK, width=3):
    D.ellipse((x, y, x+w, y+h), fill=fill, outline=outline, width=width)

def path(points, fill, width=4):
    D.line(points, fill=fill, width=width, joint="curve")

def triangle(points, fill, outline=INK):
    D.polygon(points, fill=fill)
    if outline:
        D.line(points + [points[0]], fill=outline, width=3, joint="curve")

for row in range(2):
    for col in range(8):
        x, y = col * CELL, row * CELL
        bob = 1 if col in (3, 5) else 0
        if col == 7:  # curled asleep
            oval(x+12,y+31,45,27,GINGER)
            oval(x+39,y+23,25,24,SUN)
            triangle([(x+43,y+29),(x+45,y+15),(x+54,y+26)],GINGER)
            triangle([(x+55,y+27),(x+64,y+16),(x+65,y+33)],GINGER)
            oval(x+50,y+36,3,3,EYE,None,0)
            path([(x+15,y+48),(x+7,y+43),(x+9,y+34),(x+18,y+31)],SHADE,7)
            path([(x+27,y+33),(x+34,y+29)],SHADE,3)
            continue
        if col == 6:  # sitting
            oval(x+18,y+29,35,35,GINGER)
            oval(x+29,y+14,29,29,SUN)
            triangle([(x+31,y+21),(x+32,y+7),(x+42,y+18)],GINGER)
            triangle([(x+47,y+18),(x+57,y+7),(x+57,y+24)],GINGER)
            oval(x+36,y+27,4,5,EYE,None,0)
            oval(x+49,y+27,4,5,EYE,None,0)
            path([(x+42,y+35),(x+46,y+36)],INK,2)
            oval(x+23,y+55,14,12,CREAM)
            path([(x+43,y+58),(x+56,y+58),(x+63,y+51)],GINGER,6)
            path([(x+9,y+48),(x+5,y+39),(x+12,y+32)],SHADE,6)
            continue
        oval(x+17,y+28+bob,37,26,GINGER)
        if row == 0:  # front / toward lower right
            oval(x+38,y+17+bob,26,27,SUN)
            triangle([(x+41,y+23+bob),(x+40,y+8+bob),(x+51,y+18+bob)],GINGER)
            triangle([(x+53,y+19+bob),(x+64,y+9+bob),(x+63,y+27+bob)],GINGER)
            triangle([(x+40,y+10+bob),(x+44,y+16+bob),(x+42,y+14+bob)],SHADE,None)
            oval(x+47,y+28+bob,4,5,EYE,None,0)
            oval(x+58,y+27+bob,3,4,EYE,None,0)
            oval(x+54,y+35+bob,6,5,CREAM,None,0)
            oval(x+34,y+38+bob,13,13,CREAM,None,0)
        else:  # back / toward upper right
            oval(x+38,y+16+bob,24,26,GINGER)
            triangle([(x+40,y+22+bob),(x+39,y+8+bob),(x+49,y+18+bob)],GINGER)
            triangle([(x+52,y+18+bob),(x+63,y+8+bob),(x+61,y+25+bob)],GINGER)
            oval(x+39,y+33+bob,15,15,SHADE,None,0)
        for sx in (25,34,43):
            path([(x+sx,y+31+bob),(x+sx-3,y+38+bob)],SHADE,3)
        path([(x+27,y+30+bob),(x+33,y+27+bob),(x+39,y+29+bob)],SUN,3)
        if col in (2,4):
            legs = [(23,46,20,62),(43,46,46,62),(34,48,31,62),(51,46,54,62)]
        elif col in (3,5):
            legs = [(23,46,26,62),(43,46,40,62),(34,48,37,62),(51,46,48,62)]
        else:
            legs = [(23,46,22,62),(43,46,44,62),(34,48,34,62),(51,46,52,62)]
        for x1,y1,x2,y2 in legs:
            path([(x+x1,y+y1+bob),(x+x2,y+y2)],GINGER,7)
            oval(x+x2-4,y+59,9,8,CREAM,width=2)
        if col % 2 == 0:
            path([(x+19,y+42),(x+10,y+39),(x+7,y+30),(x+12,y+24)],GINGER,8)
        else:
            path([(x+19,y+43),(x+9,y+47),(x+6,y+57)],GINGER,8)
        path([(x+24,y+31+bob),(x+30,y+29+bob)],SUN,3)

OUT.parent.mkdir(parents=True, exist_ok=True)
SHEET.save(OUT)
print(f"Wrote {OUT} ({SHEET.width}x{SHEET.height})")
