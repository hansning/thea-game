#!/usr/bin/env python3
"""tools/shrink_art.py: used by make-web.sh. Makes the browser version quicker to load.

Use: python3 tools/shrink_art.py <copy of the game> <folder to remember finished pictures in>

Every big painting (over 100 KB) in the COPY is saved with its best 256 colours, which makes
it about a third of the size and looks the same in the game. The real pictures in assets/
are never touched, and the handheld still gets those. Masks keep their exact colours.
Finished pictures are remembered, so the next build only does the new ones.
Needs Pillow and imagequant (make-web.sh fetches them); without them the art stays as it is.
"""
import hashlib
import io
import os
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor

BIG = 100 * 1024


def shrink(job):
    """Shrinks one picture in place; gives back its size before and after."""
    path, done = job
    with open(path, "rb") as f:
        before = f.read()
    kept = os.path.join(done, hashlib.sha1(before).hexdigest() + ".png")
    if not os.path.exists(kept):
        import imagequant
        from PIL import Image
        with Image.open(io.BytesIO(before)) as im:
            small = imagequant.quantize_pil_image(im.convert("RGBA"), dithering_level=1.0, max_colors=256)
        out = io.BytesIO()
        small.save(out, "PNG", optimize=True)
        with open(kept + ".part", "wb") as f:
            f.write(min(out.getvalue(), before, key=len))
        os.replace(kept + ".part", kept)
    shutil.copyfile(kept, path)
    return len(before), os.path.getsize(path)


def main(game, done):
    try:
        import imagequant  # noqa: F401
        import PIL  # noqa: F401
    except ImportError:
        print("No imagequant or Pillow here: the art goes in at full size.")
        return
    os.makedirs(done, exist_ok=True)
    jobs = []
    for folder, _, files in os.walk(os.path.join(game, "assets", "sprites", "painted")):
        for name in files:
            path = os.path.join(folder, name)
            if name.endswith(".png") and "mask" not in name and os.path.getsize(path) > BIG:
                jobs.append((path, done))
    with ProcessPoolExecutor(3) as pool:
        sizes = list(pool.map(shrink, jobs))
    print("Shrank %d paintings: %.1f MB to %.1f MB" % (len(sizes), sum(s[0] for s in sizes) / 1e6, sum(s[1] for s in sizes) / 1e6))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(*sys.argv[1:])
