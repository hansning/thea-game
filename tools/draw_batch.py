#!/usr/bin/env python3
"""Paint a whole batch of sprites with Draw Things, without touching the app.

Reads the sprite matrix (tools/local_art/sprite_matrix.csv), and for each row
asks Draw Things' local API server (127.0.0.1:7860) for one painting. The
results go to art_raw/<kind>/<name>.png with a <name>.json beside it, ready
for tools/pack_painted.py.

    python3 tools/draw_batch.py                  # the first batch that isn't finished
    python3 tools/draw_batch.py --list           # every batch and how far along it is
    python3 tools/draw_batch.py --batch 02_thea  # a named batch (or --batch all)
    python3 tools/draw_batch.py --dry-run        # show what it would ask for, paint nothing

It skips anything already painted, so stopping and running it again just
carries on (--redo paints them again).

Left alone (Hans, 2026-12-09: keep painting while he's away):
    python3 tools/draw_batch.py --batch all --variants 2 --keep-going
paints every row, then a second version of each (name_v2.png) so a bad one
has an alternative, checks each picture as it comes (a plain background, the
figure not cut off by the edge, not empty) and repaints a failed one with a
new seed, waits for Draw Things if it stops answering, and carries on past a
row that fails. tools/draw_overnight.sh starts that in the background on the
Mac, kept awake, so it keeps going after Claude's session ends.

Each matrix row:

    batch     which group it belongs to; batches run in file order
    name      output file name (lower case, numbers, underscores)
    kind      character, animal, crop, tree, prop, plant, building, ground...
              (sets the LoRA weights in tools/local_art.py and the folder)
    wide      "yes" for a 1152x896 landscape picture instead of 1024x1024
    init      an existing picture to repaint (img2img); blank = paint fresh
    crop      which part of init to use: blank = all of it, "first", "last"
              or a number = that piece counting left to right (pieces are
              split by transparent gaps), or x,y,w,h in the picture's pixels
    strength  how much to change init (0.35 to 0.6; blank = 0.45)
    seed      a fixed seed for this row (blank = --seed, normally random);
              Thea's frames share one so she looks the same in each
    prompt    what to paint; the style words are added automatically
    notes     for people only

With --backend comfy, each finished batch is laid on numbered contact sheets
and pushed to the art-review branch for Codex to judge (tools/review_batch.py;
--no-review skips that). --lora thea_wc2 paints with the LoRA trained on
Thea's own art instead of the Ghibli and Ukiyo-e pair.

Draw Things can't take its Moodboard or IP Adapter over this API, so the
style comes only from the model, the LoRAs and the prompt words.
"""

import argparse
import base64
import csv
import io
import json
import os
import re
import sys
import time
import urllib.error
from datetime import datetime, timezone

from PIL import Image, ImageChops

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import local_art  # noqa: E402  (shares the presets and the API call)
import comfy_backend  # noqa: E402  (ComfyUI instead of Draw Things: --backend comfy)
import review_batch  # noqa: E402  (contact sheets for Codex after a ComfyUI batch)

BACKEND = "drawthings"   # set from --backend in main()
NEW_SEEDS = False        # --new-seeds: a repaint must not come out identical
REF = (None, 0.6)        # --ref picture and --ref-weight (ComfyUI IP-Adapter only)

ROOT = local_art.ROOT
MATRIX = os.path.join(ROOT, "tools", "local_art", "sprite_matrix.csv")
DEFAULT_STRENGTH = 0.45
DEFAULT_STEPS = 30          # Hans's "good fox" setting
CREAM = (240, 232, 214)     # init pictures are laid on cream, like the prompt's background
INK = (40, 46, 50)          # ...except mist, which is painted on dark ink-grey


def read_matrix(path):
    with open(path, newline="", encoding="utf-8-sig") as source:
        rows = [row for row in csv.DictReader(source) if (row.get("name") or "").strip()]
    problems = []
    seen = set()
    for number, row in enumerate(rows, 2):   # line 1 is the header
        for key in row:
            row[key] = (row[key] or "").strip() if key else ""
        if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", row["name"]):
            problems.append(f"line {number}: name '{row['name']}' must be lower case, numbers, underscores")
        if row["kind"] not in local_art.STYLE_PRESETS:
            problems.append(f"line {number}: kind '{row['kind']}' isn't one of {', '.join(local_art.STYLE_PRESETS)}")
        if row["name"] in seen:
            problems.append(f"line {number}: name '{row['name']}' is used twice")
        seen.add(row["name"])
        if row.get("seed") and not re.fullmatch(r"\d+", row["seed"]):
            problems.append(f"line {number}: seed must be a whole number")
        if row.get("strength"):
            try:
                if not 0 < float(row["strength"]) <= 1:
                    raise ValueError
            except ValueError:
                problems.append(f"line {number}: strength must be a number from 0 to 1")
    if problems:
        raise SystemExit("The sprite matrix has problems:\n  " + "\n  ".join(problems))
    return rows


def output_path(row, variant=1):
    """Variant 1 is name.png; further versions are name_v2.png, name_v3.png..."""
    suffix = "" if variant == 1 else f"_v{variant}"
    return os.path.join(local_art.RAW_DIR, row["kind"], f"{row['name']}{suffix}.png")


def is_done(row, variant=1):
    return os.path.exists(output_path(row, variant))


TRIES = 3                   # paintings tried per picture before keeping one that failed its check


def check_picture(raw, kind):
    """A quick look at a finished painting, free and on the Mac. Returns None if
    it looks usable, or a short reason. It can't judge style; it catches the
    common misses: a busy or patchy background, the subject cut off by the
    edge, an almost empty picture, or a flat texture."""
    with Image.open(io.BytesIO(raw)) as opened:
        image = opened.convert("RGB").resize((128, 128), Image.Resampling.BILINEAR)
    px = image.load()
    if kind in local_art.TEXTURE_KINDS:
        values = [sum(px[x, y]) / 3 for y in range(0, 128, 4) for x in range(0, 128, 4)]
        mean = sum(values) / len(values)
        spread = (sum((v - mean) ** 2 for v in values) / len(values)) ** 0.5
        return "flat, almost no texture" if spread < 6 else None
    if kind == "mist":
        return None

    def corner(x0, y0):
        cells = [px[x, y] for y in range(y0, y0 + 8) for x in range(x0, x0 + 8)]
        return tuple(sorted(c[i] for c in cells)[len(cells) // 2] for i in range(3))

    def far(a, b):
        return sum(abs(a[i] - b[i]) for i in range(3)) > 60

    corners = [corner(0, 0), corner(120, 0), corner(0, 120), corner(120, 120)]
    background = tuple(sorted(c[i] for c in corners)[1] for i in range(3))
    if sum(far(c, background) for c in corners) >= 2:
        return "background not plain"
    edge = [px[x, y] for x in range(128) for y in (0, 1, 126, 127)] + \
           [px[x, y] for y in range(128) for x in (0, 1, 126, 127)]
    if sum(far(c, background) for c in edge) / len(edge) > 0.12:
        return "touches the edge (cut off?)"
    # A painted scene behind the subject (sky, field, room) shows on most sides
    # of the picture, even when it's cream-ish. A big subject that touches the
    # edge only reaches one or two sides. Tuned on batch 3 (2026-12-10): it
    # with the older checks it caught 51 of 105 rejects
    # and wrongly flagged 5 of 88 keepers (a flagged keeper just gets a retry).
    def tinted(c):
        return sum(abs(c[i] - background[i]) for i in range(3)) > 30

    sides = (
        [px[x, y] for y in range(10) for x in range(128)],
        [px[x, y] for y in range(118, 128) for x in range(128)],
        [px[x, y] for x in range(10) for y in range(128)],
        [px[x, y] for x in range(118, 128) for y in range(128)],
    )
    if sum(sum(map(tinted, side)) / len(side) > 0.3 for side in sides) >= 3:
        return "painted scene behind it"
    filled = sum(far(px[x, y], background) for y in range(0, 128, 2) for x in range(0, 128, 2)) / 4096
    if filled < 0.03:
        return "almost empty"
    if filled > 0.85:
        return "fills the whole picture"
    return None


def batches_in_order(rows):
    order = []
    for row in rows:
        if row["batch"] not in order:
            order.append(row["batch"])
    return order


def pieces(image):
    """Left-to-right pieces of a picture, split by fully transparent columns."""
    alpha = image.getchannel("A")
    width, height = image.size
    small = alpha.resize((width, max(1, height // 4)))   # quicker to scan
    columns = [small.crop((x, 0, x + 1, small.height)).getextrema()[1] > 20 for x in range(width)]
    found, start = [], None
    for x, solid in enumerate(columns + [False]):
        if solid and start is None:
            start = x
        elif not solid and start is not None:
            if x - start > 15:
                found.append((start, x))
            start = None
    boxes = []
    for left, right in found:
        box = alpha.crop((left, 0, right, height)).getbbox()
        if box:
            boxes.append((left, box[1], right, box[3]))
    return boxes


def crop_init(image, crop):
    if not crop:
        return image
    if re.fullmatch(r"\d+,\d+,\d+,\d+", crop):
        x, y, w, h = map(int, crop.split(","))
        return image.crop((x, y, x + w, y + h))
    boxes = pieces(image)
    if not boxes:
        return image
    if crop == "first":
        return image.crop(boxes[0])
    if crop == "last":
        return image.crop(boxes[-1])
    if crop.isdigit() and 1 <= int(crop) <= len(boxes):
        return image.crop(boxes[int(crop) - 1])
    raise ValueError(f"crop '{crop}' doesn't match the picture ({len(boxes)} pieces)")


def prepare_init(path, crop, size, fill=False, background=CREAM):
    """Cut out the piece, lay it on cream and fit it in the middle without
    stretching. fill = cover the whole picture instead (ground textures)."""
    with Image.open(path) as source:
        image = crop_init(source.convert("RGBA"), crop)
    if not fill and background == CREAM and image.getchannel("A").getextrema()[0] == 255:
        # An opaque picture on white (Canva's): let the white become cream,
        # so Draw Things doesn't paint a white box around the figure.
        pale = image.convert("L").point(lambda v: 255 if v > 238 else 0)
        image.putalpha(ImageChops.invert(pale))
    width, height = size
    if fill:
        scale = max(width / image.width, height / image.height)
    else:
        scale = min(width * 0.8 / image.width, height * 0.8 / image.height)
    image = image.resize((max(1, round(image.width * scale)), max(1, round(image.height * scale))),
                         Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, background + (255,))
    canvas.alpha_composite(image, ((width - image.width) // 2, (height - image.height) // 2))
    out = io.BytesIO()
    canvas.convert("RGB").save(out, format="PNG")
    return base64.b64encode(out.getvalue()).decode("ascii")


def reference_for(row, style):
    """ComfyUI IP-Adapter reference for a row: (path, weight) or None. A row's own
    "ref" column wins (path, or path:weight), then style.json "ip_reference" for
    its kind; a file that isn't there is skipped. --ref overrides both."""
    entry = row.get("ref") or ""
    if entry:
        path, _, weight = entry.partition(":")
        weight = float(weight) if weight else 0.5
    else:
        by_kind = style.get("ip_reference", {}).get(row["kind"])
        if not by_kind:
            return None
        path, weight = by_kind["file"], by_kind["weight"]
    path = os.path.join(ROOT, path)
    return (path, weight) if os.path.isfile(path) else None


def plan(row, style, negative):
    """Everything about one request, without sending it."""
    wide = row.get("wide", "").lower() in ("yes", "y", "true", "1")
    size = local_art.DRAWTHINGS_WIDE_SIZE if wide else local_art.DRAWTHINGS_SIZE
    init = row.get("init", "")
    init_path = os.path.join(ROOT, init) if init else ""
    missing_init = bool(init) and not os.path.isfile(init_path)
    use_init = bool(init) and not missing_init
    strength = float(row["strength"]) if row.get("strength") else DEFAULT_STRENGTH
    extra = style["presets"][row["kind"]].get("negative_extra")
    if extra:
        negative = f"{negative}, {extra}"
    prompt = local_art.make_prompt(row["prompt"] or row["name"].replace("_", " "),
                                   style["presets"][row["kind"]], style, row["kind"])
    ref = reference_for(row, style)
    if comfy_backend.TRAINED:
        prompt, negative = comfy_backend.trained_prompt(
            comfy_backend.TRAINED, row["prompt"] or row["name"].replace("_", " "), row["kind"])
        if not row.get("ref"):
            ref = None   # the usual reference pictures are in the old style
    return {
        "row": row, "wide": wide, "size": size, "prompt": prompt, "negative": negative,
        "init_path": init_path if use_init else "", "missing_init": missing_init,
        "strength": strength if use_init else None,
        "ref": ref,
    }


def paint(job, port, seed, steps, variant=1):
    row = job["row"]
    if row.get("seed") and not NEW_SEEDS:
        seed = int(row["seed"])   # a fixed seed keeps a character's frames alike
        seed += (variant - 1) * 7919          # (a second version needs a different one)
    elif seed >= 0:
        seed += (variant - 1) * 7919
    init_images = None
    if job["init_path"]:
        init_images = [prepare_init(job["init_path"], row.get("crop", ""), job["size"],
                                    fill=row["kind"] in local_art.TEXTURE_KINDS,
                                    background=INK if row["kind"] == "mist" else CREAM)]
    problem = None
    for attempt in range(TRIES):
        if attempt:
            # a failed check: same request, new seed (a fixed seed moves on by a step)
            seed = seed + 104729 if seed >= 0 else -1
            print(f"  check failed ({problem}); painting it again", flush=True)
        images, model = _generate(job, port, seed, steps, init_images)
        problem = check_picture(images[0], row["kind"])
        if not problem:
            break
    if problem:
        print(f"  kept the last try anyway ({problem}): look at this one", flush=True)
    path = output_path(row, variant)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    local_art.save_full_size_png(path, images[0])
    preset = local_art.STYLE_PRESETS[row["kind"]]
    trained = comfy_backend.TRAINED
    local_art.save_metadata(path[:-4] + ".json", {
        "name": row["name"], "batch": row["batch"], "kind": row["kind"], "variant": variant,
        "check": problem or "ok",
        "prompt": job["prompt"], "negative_prompt": job["negative"],
        "init": row.get("init") if job["init_path"] else None,
        "crop": row.get("crop") if job["init_path"] else None,
        "strength": job["strength"], "seed": seed, "steps": steps,
        "width": job["size"][0], "height": job["size"][1],
        "model": model,
        "loras": [{"file": trained["file"], "weight": trained["weight"]}] if trained else preset["loras"],
        "guidance_scale": trained["guidance"] if trained else local_art.DRAWTHINGS_GUIDANCE,
        "clip_skip": None if trained else local_art.DRAWTHINGS_CLIP_SKIP,
        "sampler": (f"{trained['sampler']} {trained['scheduler']}" if trained
                    else f"{comfy_backend.SAMPLER} {comfy_backend.SCHEDULER}" if BACKEND == "comfy"
                    else local_art.DRAWTHINGS_SAMPLER),
        "backend": BACKEND,
        "date": datetime.now(timezone.utc).isoformat(),
    })
    return path


def _generate(job, port, seed, steps, init_images):
    """One request to Draw Things (trying once more without the sampler if refused),
    or to ComfyUI with --backend comfy."""
    row = job["row"]
    if BACKEND == "comfy":
        return comfy_backend.generate(port, job["prompt"], job["negative"], seed, steps,
                                      row["kind"], job["size"], init_images, job["strength"],
                                      *(REF if REF[0] else (job["ref"] or (None, 0.6))))
    try:
        return local_art.drawthings_generate(
            port, job["prompt"], job["negative"], seed, steps, 1, row["kind"],
            init_images, job["strength"], None, job["wide"],
        )
    except urllib.error.HTTPError as error:
        # Older Draw Things versions may not know the sampler name: try once without it.
        if local_art.DRAWTHINGS_SAMPLER and error.code in (400, 422, 500):
            print("  Draw Things refused the request; trying again without the sampler setting.")
            saved = local_art.DRAWTHINGS_SAMPLER
            local_art.DRAWTHINGS_SAMPLER = None
            try:
                return local_art.drawthings_generate(
                    port, job["prompt"], job["negative"], seed, steps, 1, row["kind"],
                    init_images, job["strength"], None, job["wide"],
                )
            finally:
                local_art.DRAWTHINGS_SAMPLER = saved
        raise


def main():
    parser = argparse.ArgumentParser(description="Paint sprites from the sprite matrix with Draw Things.")
    parser.add_argument("--batch", help="batch name (or the start of it, like 02), or 'all'; "
                                        "default: the first batch that isn't finished")
    parser.add_argument("--only", help="paint just these names, comma-separated")
    parser.add_argument("--dry-run", action="store_true", help="show the requests, paint nothing")
    parser.add_argument("--list", action="store_true", help="list batches and how many are done")
    parser.add_argument("--redo", action="store_true", help="paint again even if the file exists")
    parser.add_argument("--limit", type=int, help="stop after this many paintings")
    parser.add_argument("--seed", type=int, default=-1, help="-1 = random each time")
    parser.add_argument("--steps", type=int, default=DEFAULT_STEPS)
    parser.add_argument("--backend", choices=("drawthings", "comfy"), default="drawthings",
                        help="the painter: Draw Things (port 7860) or ComfyUI (port 8188, "
                             "model names in tools/local_art/comfy_models.json)")
    parser.add_argument("--port", type=int, default=None)
    parser.add_argument("--ref", help="ComfyUI only: a reference picture for IP-Adapter Plus "
                                      "(keeps a character's hair, clothes and skin the same)")
    parser.add_argument("--ref-weight", type=float, default=0.6)
    parser.add_argument("--variants", type=int, default=1,
                        help="versions of each picture (2 = also name_v2.png), painted after all the firsts")
    parser.add_argument("--keep-going", action="store_true",
                        help="for running unattended: skip a row that fails, and wait for Draw Things "
                             "if it stops answering, instead of stopping")
    parser.add_argument("--lora", help="ComfyUI only: a LoRA trained on Thea's art, e.g. thea_wc2 "
                                       "(listed in tools/local_art/comfy_models.json)")
    parser.add_argument("--new-seeds", action="store_true",
                        help="ignore the matrix's fixed seeds, so a repaint comes out different")
    parser.add_argument("--no-review", action="store_true",
                        help="don't make and push contact sheets after a ComfyUI batch")
    parser.add_argument("--matrix", default=MATRIX,
                        help="another list of sprites (default tools/local_art/sprite_matrix.csv)")
    args = parser.parse_args()
    global BACKEND, REF, NEW_SEEDS
    BACKEND = args.backend
    NEW_SEEDS = args.new_seeds
    if args.lora:
        if args.backend != "comfy":
            parser.error("--lora needs --backend comfy")
        comfy_backend.TRAINED = comfy_backend.trained_lora(args.lora)
        if not comfy_backend.TRAINED:
            parser.error(f"no trained LoRA called '{args.lora}' in tools/local_art/comfy_models.json")
    if args.ref:
        if args.backend != "comfy":
            parser.error("--ref needs --backend comfy")
        REF = (os.path.join(ROOT, args.ref) if not os.path.isabs(args.ref) else args.ref, args.ref_weight)
    if args.port is None:
        args.port = 8188 if args.backend == "comfy" else 7860

    rows = read_matrix(args.matrix)
    order = batches_in_order(rows)

    if args.list:
        for batch in order:
            members = [r for r in rows if r["batch"] == batch]
            done = sum(is_done(r) for r in members)
            extra = "".join(f", v{v}: {sum(is_done(r, v) for r in members)}" for v in range(2, args.variants + 1))
            print(f"{batch:20} {done:3} of {len(members):3} painted{extra}")
        return

    if args.only:
        wanted = {n.strip() for n in args.only.split(",") if n.strip()}
        unknown = wanted - {r["name"] for r in rows}
        if unknown:
            parser.error("not in the matrix: " + ", ".join(sorted(unknown)))
        chosen = [r for r in rows if r["name"] in wanted]
    elif args.batch == "all":
        chosen = rows
    elif args.batch:
        matches = [b for b in order if b == args.batch] or [b for b in order if b.startswith(args.batch)]
        if len(matches) != 1:
            parser.error(f"no single batch called '{args.batch}'. Batches: {', '.join(order)}")
        chosen = [r for r in rows if r["batch"] == matches[0]]
    else:
        unfinished = [b for b in order if any(not is_done(r) for r in rows if r["batch"] == b)]
        if not unfinished:
            print("Every sprite in the matrix is painted.")
            return
        chosen = [r for r in rows if r["batch"] == unfinished[0]]

    # every first version, then every second version, and so on
    todo = [(r, v) for v in range(1, max(1, args.variants) + 1)
            for r in chosen if args.redo or not is_done(r, v)]
    skipped = len(chosen) * max(1, args.variants) - len(todo)
    if args.limit:
        todo = todo[:args.limit]

    with open(local_art.STYLE_PATH, encoding="utf-8") as source:
        style = json.load(source)
    negative = style["negative"]
    steps = max(args.steps, local_art.DRAWTHINGS_MIN_STEPS)
    jobs = []
    for r, v in todo:
        job = plan(r, style, negative)
        job["variant"] = v
        jobs.append(job)

    batches = ", ".join(batches_in_order(chosen)) if chosen else "nothing"
    print(f"{len(jobs)} to paint from {batches}" + (f" ({skipped} already done, skipped)" if skipped else ""))
    if not jobs:
        return

    if args.dry_run:
        for job in jobs:
            row = job["row"]
            how = (f"repaint {row['init']}" + (f" [{row['crop']}]" if row.get("crop") else "")
                   + f" at strength {job['strength']}") if job["init_path"] else "paint fresh"
            if job["missing_init"]:
                how += f" (init {row['init']} not found)"
            preset = local_art.STYLE_PRESETS[row["kind"]]
            loras = (f"{args.lora} {comfy_backend.TRAINED['weight']}" if args.lora else
                     " + ".join(f"{l['file'].split('_')[0]} {l['weight']}" for l in preset["loras"]))
            print(f"\n{os.path.relpath(output_path(row), ROOT)}  {job['size'][0]}x{job['size'][1]}, "
                  f"{steps} steps, {loras}, {how}\n  {job['prompt']}")
        print(f"\nDry run: nothing was sent to Draw Things.")
        return

    painted = []
    try:
        paint_all(jobs, args, steps, painted)
    finally:
        # Even a batch that stopped early gets its finished pictures judged.
        if painted and args.backend == "comfy" and not args.no_review:
            matrix = os.path.relpath(args.matrix, ROOT) if args.matrix != MATRIX else None
            names = batches_in_order(chosen)
            review_batch.after_batch(painted, names[0] if len(names) == 1 else "mixed",
                                     {"matrix": matrix, "lora": args.lora})


def paint_all(jobs, args, steps, painted):
    """Paint every job, adding (path, row name, kind) to painted as each is saved."""
    started = time.monotonic()
    failed = []
    for number, job in enumerate(jobs, 1):
        row = job["row"]
        variant = job["variant"]
        note = " (init picture not found, painting fresh)" if job["missing_init"] else ""
        label = row["name"] + (f" (version {variant})" if variant > 1 else "")
        print(f"[{number}/{len(jobs)}] {label}{note}", flush=True)
        waited = 0
        while True:
            try:
                path = paint(job, args.port, args.seed, steps, variant)
                break
            except urllib.error.HTTPError as error:
                details = error.read().decode("utf-8", errors="replace")[:300]
                print(f"Draw Things refused {row['name']} (HTTP {error.code}): {details}", file=sys.stderr)
                if not args.keep_going:
                    raise SystemExit(2)
                path = None
                break
            except urllib.error.URLError:
                # Unattended: Draw Things may be busy or restarting; wait up to an hour
                if args.keep_going and waited < 60:
                    if waited == 0:
                        print("  Draw Things isn't answering; waiting a minute at a time...", flush=True)
                    time.sleep(60)
                    waited += 1
                    continue
                print(f"\nDraw Things isn't answering at 127.0.0.1:{args.port}. Open Draw Things, "
                      "go to Settings, turn on API Server (HTTP, port 7860), then run this again. "
                      "Finished pictures are kept; it carries on where it stopped.", file=sys.stderr)
                raise SystemExit(2)
            except (RuntimeError, OSError, ValueError) as error:
                print(f"Couldn't paint {row['name']}: {error}", file=sys.stderr)
                if not args.keep_going:
                    raise SystemExit(2)
                path = None
                break
        if not path:
            failed.append(label)
            continue
        painted.append((path, row["name"], row["kind"]))
        minutes = (time.monotonic() - started) / 60
        left = minutes / number * (len(jobs) - number)
        print(f"  saved {os.path.relpath(path, ROOT)}  (about {left:.0f} min left)", flush=True)
    if failed:
        print(f"Couldn't paint {len(failed)}: {', '.join(failed)}")
    print("Done. Tell Claude \"pack the new Draw Things art\" when you're happy with them.")


if __name__ == "__main__":
    main()
