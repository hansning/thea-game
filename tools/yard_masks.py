"""Run from the repo root after repacking outdoor art."""
from pathlib import Path
from PIL import Image, ImageDraw

root = Path("assets/sprites/painted")
atlas = Image.open(root / "outdoor.png").convert("RGBA")
# Local frame coordinates. Leave the hardware, post, counter and roof alone.
regions = {
    "pump_mended": (1, [(45,106),(45,99),(52,94),(52,84),(57,82),(57,75),
                        (63,71),(68,76),(68,85),(71,91),(66,101),(64,125),
                        (56,125),(56,101)]),
    "mailbox": (2, [(49,96),(49,84),(53,80),(74,73),(79,77),(78,90),(59,100)]),
    "farm_stand": (5, [(38,108),(54,114),(88,100),(88,114),(55,125),(38,119)]),
    # (the garden lean-to's mask is made by tools/build_leanto.py)
}
for name, (frame, points) in regions.items():
    picture = atlas.crop((128*frame, 0, 128*(frame+1), 128))
    mask = Image.new("RGB", picture.size)
    draw = ImageDraw.Draw(mask)
    draw.polygon(points, fill="red")
    for i, (r,g,b,a) in enumerate(picture.getdata()):
        if a < 100 or max(r,g,b) < 48 or (name == "mailbox" and r-g > 35):
            mask.putpixel((i % picture.width, i // picture.width), (0,0,0))
    mask.save(root / (name+"_mask.png"))
