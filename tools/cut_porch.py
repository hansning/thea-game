#!/usr/bin/env python3
"""Cut the farmhouse painting's porch out on its own (Hans, 2026-12-25: the
porch vanished when the roof lifted off). The game keeps drawing this piece
while the rest of the house fades, so the porch floor, its railings and the
steps stay in front of the room (src/world_draw.lua world.drawHousePorch).

Writes assets/sprites/painted/farmhouse_porch.png, the same size as
farmhouse.png, empty except for the porch: everything below the railings'
top, in front of the house's front wall. Run: python3 tools/cut_porch.py
"""
from PIL import Image, ImageDraw

SRC = "assets/sprites/painted/farmhouse.png"
OUT = "assets/sprites/painted/farmhouse_porch.png"
# the porch in the painting's pixels: along the railings' tops from the left
# (dipping to the deck at the steps, so the door and wall stay out of it)
# end to the corner by the steps, then down round the deck's front edge
PORCH = [(24, 350), (128, 394), (130, 410), (196, 436), (198, 428), (250, 452), (252, 490), (220, 490), (20, 400)]


def main():
    img = Image.open(SRC).convert("RGBA")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(PORCH, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    out.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
