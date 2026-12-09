"""tools/test_guided.py: one-off test of shape-guided painting in Draw Things.

Question (2026-12-09): can a script hand Draw Things our own shape guide
(tools/make_guides.py) so a ControlNet keeps its exact shape? Draw Things'
API lists a "controls" setting (file, weight, inputOverride...). In the app a
ControlNet reads the canvas, and over the API the canvas is init_images, so
this tries that: img2img from the guide, with and without a ControlNet.

Run on the Mac with Draw Things' HTTP API on (port 7860):
    python3 tools/test_guided.py [--control FILE] [--input depth|canny|lineart|scribble]
Without --control it looks for an SDXL ControlNet in Draw Things' models folder.
Writes art_raw/guided_test/<guide>_<case>.png and a contact sheet _sheet.png.
"""

import argparse
import base64
import glob
import io
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import local_art  # noqa: E402

ROOT = local_art.ROOT
OUT = os.path.join(ROOT, "art_raw", "guided_test")
GUIDES = os.path.join(ROOT, "art_raw", "guides")
MODELS = os.path.expanduser(
    "~/Library/Containers/com.liuliu.draw-things/Data/Documents/Models")

PROMPT = ("a small weathered wooden garden shed, long neglected, grey plank walls, sagging shingle roof "
          "with moss, boards fallen across the door, game sprite, isometric view, soft watercolour washes, "
          "fine ink outlines, muted sage ochre and cream, plain white background")
NEGATIVE = "ground, grass, shadow on the ground, text, border, frame, photo, 3d render, blurry"


def find_control():
    """An SDXL ControlNet in Draw Things' models folder: depth, then lineart or canny."""
    names = [os.path.basename(p) for p in glob.glob(os.path.join(MODELS, "*.ckpt"))]
    print("ControlNet-like files:", [n for n in names if "control" in n.lower()])
    for want in ("depth", "lineart", "canny", "scribble"):
        for n in names:
            low = n.lower()
            if "control" in low and want in low and ("sdxl" in low or "xl" in low):
                return n, want
    return None, None


def run(guide, case, strength, control, inputs):
    payload = local_art.build_drawthings_payload(
        PROMPT, NEGATIVE, 3751122295, 30, 1, "building",
        init_images=[local_art.encode_init_image(guide, local_art.DRAWTHINGS_SIZE)[0]],
        strength=strength)
    # replace the app's own controls (an IP-Adapter) with ours, or none
    payload["controls"] = ([{"file": control, "weight": 0.9, "inputOverride": inputs,
                             "controlImportance": "balanced", "guidanceStart": 0, "guidanceEnd": 1,
                             "noPrompt": False, "globalAveragePooling": False, "targetBlocks": [],
                             "downSamplingRate": 1}] if control else [])
    try:
        result = local_art.post_json(local_art.loopback_url(7860, "/sdapi/v1/img2img"), payload, timeout=900)
    except Exception as err:   # print the error and go on to the next case
        print(case, "FAILED:", err)
        return None
    raw = base64.b64decode(result["images"][0])
    path = os.path.join(OUT, "%s_%s.png" % (os.path.splitext(os.path.basename(guide))[0], case))
    with open(path, "wb") as f:
        f.write(raw)
    print("saved", path)
    return path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--control")
    ap.add_argument("--input")
    args = ap.parse_args()
    control, inputs = args.control, args.input
    if not control:
        control, inputs = find_control()
    print("using control:", control, inputs)
    os.makedirs(OUT, exist_ok=True)
    guide = os.path.join(GUIDES, "shed_broken.png")
    cases = [("plain_s055", 0.55, None), ("plain_s085", 0.85, None)]
    if control:
        cases += [("control_s085", 0.85, control), ("control_s100", 1.0, control)]
    made = [p for p in (run(guide, c, s, ctl, inputs or "depth") for c, s, ctl in cases) if p]
    if made:
        tiles = [Image.open(guide).resize((384, 384))] + [Image.open(p).resize((384, 384)) for p in made]
        sheet = Image.new("RGB", (394 * len(tiles), 384), "white")
        for i, t in enumerate(tiles):
            sheet.paste(t.convert("RGB"), (i * 394, 0))
        sheet.save(os.path.join(OUT, "_sheet.png"))
        print("sheet:", os.path.join(OUT, "_sheet.png"))


if __name__ == "__main__":
    main()
