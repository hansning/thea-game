#!/usr/bin/env python3
"""Ask a local Mac image generator to make raw painted-art PNGs."""

import argparse
import io
import json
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
    shrunk = shrink_png(raw)
    with open(path, "wb") as output:
        output.write(shrunk)
    return path


def drawthings_generate(port, prompt, negative, width, height, seed, steps, count):
    url = loopback_url(port, "/sdapi/v1/txt2img")
    payload = {
        "prompt": prompt,
        "negative_prompt": negative,
        "width": width,
        "height": height,
        "seed": seed,
        "steps": steps,
        "batch_size": count,
    }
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
    return [base64_decode(image) for image in images], model


def base64_decode(data):
    import base64
    if "," in data:
        data = data.split(",", 1)[1]
    return base64.b64decode(data)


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
    parser.add_argument("subject", help="what to paint")
    parser.add_argument("--name", help="output name, such as red_fox_sit")
    parser.add_argument("--backend", choices=("drawthings", "comfy"), default="drawthings")
    parser.add_argument("--kind", choices=("animal", "crop", "tree", "prop", "ground"),
                        default="prop")
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument("--size", type=parse_size)
    parser.add_argument("--seed", type=int, default=-1)
    parser.add_argument("--steps", type=int, default=20)
    parser.add_argument("--port", type=int)
    args = parser.parse_args()

    if args.count < 1 or args.count > 8:
        parser.error("--count must be between 1 and 8")
    if args.port is not None and not (1 <= args.port <= 65535):
        parser.error("--port must be between 1 and 65535")

    name = args.name or re.sub(r"[^a-z0-9]+", "_", args.subject.lower()).strip("_")
    if not re.fullmatch(r"[a-z0-9][a-z0-9_]*", name):
        parser.error("--name must use lower-case letters, numbers and underscores")

    with open(STYLE_PATH, "r", encoding="utf-8") as source:
        style = json.load(source)
    preset = style["presets"][args.kind]
    default_width, default_height = parse_size(preset["size"])
    width, height = args.size if args.size else (default_width, default_height)
    prompt = ", ".join(part for part in (
        args.subject,
        preset["prompt"],
        style["style"],
        style["background"],
    ) if part)

    port = args.port or (7860 if args.backend == "drawthings" else 8188)
    model = None
    try:
        if args.backend == "drawthings":
            images, model = drawthings_generate(
                port, prompt, style["negative"], width, height, args.seed,
                args.steps, args.count,
            )
        else:
            images, model = comfy_generate(
                port, prompt, style["negative"], width, height, args.seed,
                args.steps, args.count,
            )
    except urllib.error.URLError as error:
        print(f"{args.backend} could not be reached at 127.0.0.1:{port}: {error.reason}",
              file=sys.stderr)
        not_running(args.backend, port)
    except (RuntimeError, OSError, json.JSONDecodeError, KeyError) as error:
        print(str(error), file=sys.stderr)
        raise SystemExit(2)

    os.makedirs(RAW_DIR, exist_ok=True)
    paths = []
    for number, raw in enumerate(images, 1):
        paths.append(save_png(RAW_DIR, name, number, raw))

    metadata = {
        "subject": args.subject,
        "name": name,
        "prompt": prompt,
        "negative_prompt": style["negative"],
        "seed": args.seed,
        "model": model,
        "backend": args.backend,
        "kind": args.kind,
        "width": width,
        "height": height,
        "steps": args.steps,
        "count": len(paths),
        "date": datetime.now(timezone.utc).isoformat(),
        "files": [os.path.basename(path) for path in paths],
    }
    metadata_path = os.path.join(RAW_DIR, f"{name}.json")
    with open(metadata_path, "w", encoding="utf-8") as output:
        json.dump(metadata, output, indent=2, ensure_ascii=False)
        output.write("\n")

    for path in paths:
        print(os.path.relpath(path, ROOT))
    print(os.path.relpath(metadata_path, ROOT))


if __name__ == "__main__":
    main()
