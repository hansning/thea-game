#!/usr/bin/env python3
"""Ask a local Mac image generator to make raw painted-art PNGs."""

import argparse
import base64
import io
import json
import math
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone

from PIL import Image


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STYLE_PATH = os.path.join(ROOT, "tools", "local_art", "style.json")
COMFY_WORKFLOW_PATH = os.path.join(ROOT, "tools", "local_art", "comfy_workflow.json")
RAW_DIR = os.path.join(ROOT, "art_raw")
MAX_BYTES = 3 * 1024 * 1024
DRAWTHINGS_SIZE = (1024, 1024)
DRAWTHINGS_WIDE_SIZE = (1152, 896)
DRAWTHINGS_MIN_STEPS = 25
# Sampling settings copied from Hans's "good fox" Draw Things configuration
# (2026-12-08). Draw Things' copied config says sampler 12, which is the
# "DPM++ 2M AYS" sampler in its list; the API takes the name.
DRAWTHINGS_GUIDANCE = 5.8
DRAWTHINGS_CLIP_SKIP = 2
DRAWTHINGS_SAMPLER = "DPM++ 2M AYS"
MODEL_FILE = "sd_xl_base_1.0_q6p_q8p.ckpt"
GHIBLI_LORA = "ghibli_mk2_style_illustv1_lora_f16.ckpt"
UKIYO_E_LORA = "ukiyo_e_art_lora_f16.ckpt"


def style_preset(ghibli_weight, ukiyo_e_weight):
    return {
        "model": MODEL_FILE,
        "loras": [
            {"file": GHIBLI_LORA, "weight": ghibli_weight},
            {"file": UKIYO_E_LORA, "weight": ukiyo_e_weight},
        ],
    }


STYLE_PRESETS = {
    # Characters lean on the Ghibli LoRA for natural, whimsical proportions
    # (Hans, 2026-12-08: about five heads tall, not chibi).
    # Hans 2026-12-09: thinner lines, a little less cartoony -> 0.8 down to 0.75.
    "character": style_preset(0.75, 0.25),
    # Hans 2026-12-09: "thinner lines, 5% less cartoony" -> Ghibli 0.6 down to 0.55.
    # 2026-12-10: Ukiyo-e LoRA lowered for animals, props and crops: at ~0.3 it
    # paints framed prints with seal stamps and scenery (batch 3 rejects).
    "animal": style_preset(0.55, 0.15),
    "building": style_preset(0.6, 0.3),
    "plant": style_preset(0.6, 0.15),
    "ground": style_preset(0.2, 0.7),
    "tile": style_preset(0.2, 0.7),
    "background": style_preset(0.2, 0.7),
    # Fog-of-war mist bands, painted on dark so the packer can lift them off.
    "mist": style_preset(0.2, 0.7),
    "crop": style_preset(0.6, 0.15),
    "tree": style_preset(0.6, 0.3),
    "prop": style_preset(0.6, 0.15),
}


def loopback_url(port, path):
    return f"http://127.0.0.1:{port}{path}"


def post_json(url, data, timeout=30):
    body = json.dumps(data).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def get_json(url, timeout=30):
    request = urllib.request.Request(url, headers={"Accept": "application/json"})
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def get_bytes(url, timeout=60):
    request = urllib.request.Request(url)
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return response.read()


def not_running(backend, port):
    if backend == "drawthings":
        print(f"Draw Things is not running at 127.0.0.1:{port}. "
              "Start Draw Things and turn on API Server in Settings.", file=sys.stderr)
    else:
        print(f"ComfyUI is not running at 127.0.0.1:{port}. "
              "Start ComfyUI on this Mac, then load the API workflow.", file=sys.stderr)
    raise SystemExit(2)


def shrink_png(raw, max_bytes=MAX_BYTES):
    """Keep raw paintings as PNGs and stay near the repository source-image limit."""
    with Image.open(io.BytesIO(raw)) as image:
        image = image.convert("RGBA")
        quality_sizes = []
        for width in (1024, 896, 768, 640, 512):
            resized = image if width == 1024 else image.resize(
                (width, round(image.height * width / image.width)),
                Image.Resampling.LANCZOS,
            )
            out = io.BytesIO()
            resized.save(out, format="PNG", optimize=True)
            quality_sizes.append(out.getvalue())
            if len(out.getvalue()) <= max_bytes:
                return out.getvalue()
    return quality_sizes[-1]


def save_png(directory, name, number, raw):
    path = os.path.join(directory, f"{name}_{number}.png")
    save_png_path(path, raw)
    return path


def save_png_path(path, raw):
    shrunk = shrink_png(raw)
    with open(path, "wb") as output:
        output.write(shrunk)


def save_full_size_png(path, raw):
    with Image.open(io.BytesIO(raw)) as image:
        image.convert("RGBA").save(path, format="PNG", optimize=True)


def build_drawthings_payload(
    prompt, negative, seed, steps, count, kind, init_images=None, strength=None,
    lora_override=None, wide=False,
):
    preset = STYLE_PRESETS[kind]
    width, height = DRAWTHINGS_WIDE_SIZE if wide else DRAWTHINGS_SIZE
    payload = {
        "prompt": prompt,
        "negative_prompt": negative,
        "zero_negative_prompt": False,
        "width": width,
        "height": height,
        "seed": seed,
        "steps": max(steps, DRAWTHINGS_MIN_STEPS),
        "batch_size": count,
        "guidance_scale": DRAWTHINGS_GUIDANCE,
        "clip_skip": DRAWTHINGS_CLIP_SKIP,
        "model": preset["model"],
        "loras": [
            {"mode": lora.get("mode", "all"), **lora} for lora in
            (lora_override if lora_override is not None else preset["loras"])
        ],
    }
    if DRAWTHINGS_SAMPLER:
        payload["sampler"] = DRAWTHINGS_SAMPLER
    if init_images is not None:
        payload["init_images"] = init_images
        payload["strength"] = strength
    return payload


def drawthings_generate(
    port, prompt, negative, seed, steps, count, kind, init_images=None,
    strength=None, lora_override=None, wide=False,
):
    path = "/sdapi/v1/img2img" if init_images is not None else "/sdapi/v1/txt2img"
    url = loopback_url(port, path)
    payload = build_drawthings_payload(
        prompt, negative, seed, steps, count, kind, init_images, strength,
        lora_override, wide,
    )
    result = post_json(url, payload, timeout=600)
    images = result.get("images")
    if not images:
        raise RuntimeError("Draw Things returned no images")
    model = None
    info = result.get("info")
    if isinstance(info, str):
        try:
            info = json.loads(info)
        except json.JSONDecodeError:
            info = None
    if isinstance(info, dict):
        model = info.get("sd_model_checkpoint") or info.get("model")
    return [base64_decode(image) for image in images], model or payload["model"]


def base64_decode(data):
    if "," in data:
        data = data.split(",", 1)[1]
    return base64.b64decode(data)


def encode_init_image(path, target_size=None):
    with Image.open(path) as image:
        image.load()
        if target_size is not None:
            image = image.resize(target_size, Image.Resampling.LANCZOS)
        width, height = image.size
        converted = io.BytesIO()
        image.save(converted, format="PNG")
    return base64.b64encode(converted.getvalue()).decode("ascii"), width, height


def batch_images(folder):
    paths = []
    for current, _, filenames in os.walk(folder):
        for filename in filenames:
            if os.path.splitext(filename)[1].lower() in (".png", ".webp"):
                paths.append(os.path.join(current, filename))
    return sorted(paths)


def parse_lora_override(value):
    if "=" not in value:
        raise argparse.ArgumentTypeError("use FILE=WEIGHT for --lora-override")
    filename, raw_weight = value.rsplit("=", 1)
    try:
        weight = float(raw_weight)
    except ValueError:
        raise argparse.ArgumentTypeError("LoRA weight must be a number")
    if not filename or not math.isfinite(weight) or not -2 <= weight <= 2:
        raise argparse.ArgumentTypeError(
            "LoRA override needs a file name and a finite weight from -2 to 2"
        )
    return {"file": filename, "weight": weight}


def save_metadata(path, metadata):
    with open(path, "w", encoding="utf-8") as output:
        json.dump(metadata, output, indent=2, ensure_ascii=False)
        output.write("\n")


CHARACTER_PROPORTIONS = ("whimsical storybook proportions, slightly large head, "
                         "about five heads tall, not chibi")


TEXTURE_KINDS = ("ground", "tile", "background")


def make_prompt(subject, preset, style, kind):
    # Ground textures fill the whole picture: no "single subject on cream".
    if kind in TEXTURE_KINDS and style.get("texture_style"):
        return ", ".join(part for part in (subject, preset["prompt"], style["texture_style"]) if part)
    if kind == "character" and "heads tall" not in subject.lower():
        subject = f"{subject}, {CHARACTER_PROPORTIONS}"
    if kind == "animal" and "raccoon" in subject.lower():
        details = ("black eye mask", "ringed striped tail", "grey fur")
        for detail in details:
            if detail not in subject.lower():
                subject = f"{subject}, {detail}"
    return ", ".join(part for part in (
        subject,
        preset["prompt"],
        style["style"],
        preset.get("background", style["background"]),
    ) if part)


def find_comfy_node(workflow, title, class_type):
    for node_id, node in workflow.items():
        if node.get("_meta", {}).get("title") == title:
            return node_id, node
    for node_id, node in workflow.items():
        if node.get("class_type") == class_type:
            return node_id, node
    raise RuntimeError(f"ComfyUI workflow has no {title} ({class_type}) node")


def comfy_generate(port, prompt, negative, width, height, seed, steps, count):
    with open(COMFY_WORKFLOW_PATH, "r", encoding="utf-8") as source:
        workflow = json.load(source)

    prompt_id, prompt_node = find_comfy_node(workflow, "prompt", "CLIPTextEncode")
    negative_id, negative_node = find_comfy_node(workflow, "negative", "CLIPTextEncode")
    size_id, size_node = find_comfy_node(workflow, "size", "EmptyLatentImage")
    seed_id, seed_node = find_comfy_node(workflow, "seed", "KSampler")
    model = None
    for node in workflow.values():
        if node.get("class_type") in ("CheckpointLoaderSimple", "UNETLoader"):
            model = node["inputs"].get("ckpt_name") or node["inputs"].get("unet_name")

    del prompt_id, negative_id
    prompt_node["inputs"]["text"] = prompt
    negative_node["inputs"]["text"] = negative
    size_node["inputs"].update(width=width, height=height, batch_size=count)
    seed_node["inputs"]["seed"] = seed
    seed_node["inputs"]["steps"] = steps

    result = post_json(loopback_url(port, "/prompt"), {"prompt": workflow}, timeout=60)
    prompt_id = result.get("prompt_id")
    if not prompt_id:
        raise RuntimeError("ComfyUI returned no prompt ID")

    history_url = loopback_url(port, f"/history/{urllib.parse.quote(prompt_id, safe='')}")
    deadline = time.monotonic() + 600
    while time.monotonic() < deadline:
        history = get_json(history_url, timeout=30)
        job = history.get(prompt_id)
        if job:
            if job.get("status", {}).get("status_str") == "error":
                raise RuntimeError("ComfyUI reported an error for the workflow")
            outputs = job.get("outputs", {})
            images = []
            for node_output in outputs.values():
                for item in node_output.get("images", []):
                    params = urllib.parse.urlencode({
                        "filename": item["filename"],
                        "subfolder": item.get("subfolder", ""),
                        "type": item.get("type", "output"),
                    })
                    images.append(get_bytes(loopback_url(port, f"/view?{params}"), timeout=60))
            if images:
                return images[:count], model
        time.sleep(1)
    raise RuntimeError("ComfyUI did not finish within 10 minutes")


def parse_size(value):
    match = re.fullmatch(r"(\d+)x(\d+)", value.lower())
    if not match:
        raise argparse.ArgumentTypeError("--size is like 1024x1024")
    width, height = map(int, match.groups())
    if width < 64 or height < 64 or width > 2048 or height > 2048:
        raise argparse.ArgumentTypeError("--size values must be between 64 and 2048")
    return width, height


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("subject", nargs="?", help="what to paint or preserve in the source image")
    parser.add_argument("--name", help="output name, such as red_fox_sit")
    parser.add_argument("--backend", choices=("drawthings", "comfy"), default="drawthings")
    parser.add_argument("--kind", choices=tuple(STYLE_PRESETS),
                        default="prop")
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument(
        "--size", type=parse_size,
        help="ComfyUI output size; Draw Things always renders full-size",
    )
    parser.add_argument(
        "--wide", action="store_true",
        help="use 1152x896 Draw Things output instead of 1024x1024",
    )
    parser.add_argument("--seed", type=int, default=-1)
    parser.add_argument("--steps", type=int, default=20)
    parser.add_argument("--port", type=int)
    repaint_source = parser.add_mutually_exclusive_group()
    repaint_source.add_argument("--init", metavar="PATH", help="starting image for img2img")
    repaint_source.add_argument("--batch", metavar="FOLDER", help="repaint PNG/WEBP images in a folder")
    parser.add_argument("--strength", type=float, help="img2img strength (defaults to 0.35 for repaints)")
    parser.add_argument("--negative", help="negative prompt")
    parser.add_argument(
        "--lora-override", action="append", type=parse_lora_override, metavar="FILE=WEIGHT",
        help="replace this kind's preset LoRAs; may be repeated",
    )
    args = parser.parse_args()

    if args.count < 1 or args.count > 8:
        parser.error("--count must be between 1 and 8")
    if args.port is not None and not (1 <= args.port <= 65535):
        parser.error("--port must be between 1 and 65535")
    if args.steps < 1:
        parser.error("--steps must be at least 1")
    if args.wide and args.backend != "drawthings":
        parser.error("--wide is only supported by Draw Things")
    repaint = args.init is not None or args.batch is not None
    if repaint and args.backend != "drawthings":
        parser.error("--init and --batch require --backend drawthings")
    if repaint and args.count != 1:
        parser.error("--count must be 1 when using --init or --batch")
    if repaint and args.name:
        parser.error("--name cannot be used with repaints; output names follow their source files")
    if args.strength is not None and not 0 <= args.strength <= 1:
        parser.error("--strength must be between 0 and 1")
    if not repaint and args.strength is not None:
        parser.error("--strength is only used with --init or --batch")
    if args.lora_override and args.backend != "drawthings":
        parser.error("--lora-override is only supported by Draw Things")
    if not repaint and not args.subject:
        parser.error("provide a subject unless using --init or --batch")

    with open(STYLE_PATH, "r", encoding="utf-8") as source:
        style = json.load(source)
    if args.negative is None:
        negative = style["negative"]
    else:
        negative = args.negative
    prompt_preset = style["presets"][args.kind]

    port = args.port or (7860 if args.backend == "drawthings" else 8188)
    if repaint:
        if args.init:
            input_paths = [args.init]
        else:
            if not os.path.isdir(args.batch):
                parser.error("--batch must be a folder")
            input_paths = batch_images(args.batch)
            if not input_paths:
                parser.error("--batch found no PNG or WEBP images")
        for path in input_paths:
            if not os.path.isfile(path):
                parser.error(f"image does not exist: {path}")
        names = [os.path.splitext(os.path.basename(path))[0] for path in input_paths]
        if len(set(names)) != len(names):
            parser.error("batch source images must have unique file names")

        strength = args.strength if args.strength is not None else 0.35
        output_dir = os.path.join(RAW_DIR, args.kind)
        os.makedirs(output_dir, exist_ok=True)
        loras = args.lora_override
        width, height = DRAWTHINGS_WIDE_SIZE if args.wide else DRAWTHINGS_SIZE
        steps = max(args.steps, DRAWTHINGS_MIN_STEPS)
        for source_path, name in zip(input_paths, names):
            try:
                init_image, source_width, source_height = encode_init_image(
                    source_path, (width, height)
                )
                subject = args.subject or name.replace("_", " ")
                prompt = make_prompt(subject, prompt_preset, style, args.kind)
                images, model = drawthings_generate(
                    port, prompt, negative, args.seed, steps, 1, args.kind,
                    [init_image], strength, loras, args.wide,
                )
                output_path = os.path.join(output_dir, f"{name}.png")
                metadata_path = os.path.join(output_dir, f"{name}.json")
                save_full_size_png(output_path, images[0])
                save_metadata(metadata_path, {
                    "subject": subject,
                    "source": os.path.basename(source_path),
                    "prompt": prompt,
                    "negative_prompt": negative,
                    "seed": args.seed,
                    "strength": strength,
                    "model": model,
                    "loras": loras if loras is not None else STYLE_PRESETS[args.kind]["loras"],
                    "backend": args.backend,
                    "kind": args.kind,
                    "width": source_width,
                    "height": source_height,
                    "steps": steps,
                    "date": datetime.now(timezone.utc).isoformat(),
                    "file": os.path.basename(output_path),
                })
            except urllib.error.HTTPError as error:
                details = error.read().decode("utf-8", errors="replace")
                print(f"{args.backend} rejected the request (HTTP {error.code}): {details}",
                      file=sys.stderr)
                raise SystemExit(2)
            except urllib.error.URLError as error:
                print(f"Draw Things could not be reached at 127.0.0.1:{port}: {error.reason}",
                      file=sys.stderr)
                not_running("drawthings", port)
            except (RuntimeError, OSError, ValueError, json.JSONDecodeError, KeyError) as error:
                print(str(error), file=sys.stderr)
                raise SystemExit(2)
            print(os.path.relpath(output_path, ROOT))
            print(os.path.relpath(metadata_path, ROOT))
        return

    name = args.name or re.sub(r"[^a-z0-9]+", "_", args.subject.lower()).strip("_")
    if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", name):
        parser.error("--name must use lower-case letters, numbers and underscores")
    if args.backend == "drawthings":
        width, height = DRAWTHINGS_WIDE_SIZE if args.wide else DRAWTHINGS_SIZE
        steps = max(args.steps, DRAWTHINGS_MIN_STEPS)
    else:
        default_width, default_height = parse_size(prompt_preset["size"])
        width, height = args.size if args.size else (default_width, default_height)
        steps = args.steps
    prompt = make_prompt(args.subject, prompt_preset, style, args.kind)
    try:
        if args.backend == "drawthings":
            images, model = drawthings_generate(
                port, prompt, negative, args.seed, steps, args.count, args.kind,
                lora_override=args.lora_override, wide=args.wide,
            )
        else:
            images, model = comfy_generate(
                port, prompt, negative, width, height, args.seed,
                args.steps, args.count,
            )
    except urllib.error.HTTPError as error:
        details = error.read().decode("utf-8", errors="replace")
        print(f"{args.backend} rejected the request (HTTP {error.code}): {details}",
              file=sys.stderr)
        raise SystemExit(2)
    except urllib.error.URLError as error:
        print(f"{args.backend} could not be reached at 127.0.0.1:{port}: {error.reason}",
              file=sys.stderr)
        not_running(args.backend, port)
    except (RuntimeError, OSError, ValueError, json.JSONDecodeError, KeyError) as error:
        print(str(error), file=sys.stderr)
        raise SystemExit(2)

    output_dir = (
        os.path.join(RAW_DIR, args.kind)
        if args.backend == "drawthings" else RAW_DIR
    )
    os.makedirs(output_dir, exist_ok=True)
    if args.backend == "drawthings":
        paths = []
        for number, raw in enumerate(images, 1):
            path = os.path.join(output_dir, f"{name}_{number}.png")
            save_full_size_png(path, raw)
            paths.append(path)
    else:
        paths = [
            save_png(output_dir, name, number, raw)
            for number, raw in enumerate(images, 1)
        ]
    metadata = {
        "subject": args.subject,
        "name": name,
        "prompt": prompt,
        "negative_prompt": negative,
        "seed": args.seed,
        "model": model,
        "loras": (
            args.lora_override or STYLE_PRESETS[args.kind]["loras"]
            if args.backend == "drawthings" else None
        ),
        "backend": args.backend,
        "kind": args.kind,
        "width": width,
        "height": height,
        "steps": steps,
        "count": len(paths),
        "date": datetime.now(timezone.utc).isoformat(),
        "files": [os.path.basename(path) for path in paths],
    }
    metadata_path = os.path.join(output_dir, f"{name}.json")
    save_metadata(metadata_path, metadata)

    for path in paths:
        print(os.path.relpath(path, ROOT))
    print(os.path.relpath(metadata_path, ROOT))


if __name__ == "__main__":
    main()
