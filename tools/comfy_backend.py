"""ComfyUI as the painter for tools/draw_batch.py (Hans, 2026-12-10: move off
Draw Things to ComfyUI, installed locally on his Mac).

Builds the same request Draw Things got, as a ComfyUI graph:
SDXL base -> Ghibli LoRA -> Ukiyo-e LoRA (weights per kind from
local_art.STYLE_PRESETS) -> clip skip 2 -> prompt / negative -> KSampler
(DPM++ 2M Karras, guidance 5.8) on an empty picture, or on the starting
picture at the row's strength -> the finished PNG.

File names differ from Draw Things' (.safetensors, not .ckpt). They live in
tools/local_art/comfy_models.json, so the Mac's names can change without
touching code. ComfyUI must be running (python main.py --listen 127.0.0.1
--port 8188); draw_batch.py --backend comfy talks to it.
"""
import base64
import json
import os
import time
import urllib.parse
import urllib.request
import uuid

import local_art

MODELS_PATH = os.path.join(local_art.ROOT, "tools", "local_art", "comfy_models.json")
SAMPLER, SCHEDULER = "dpmpp_2m", "karras"   # AYS isn't in ComfyUI's list


TRAINED = None   # draw_batch.py --lora: one of comfy_models.json's "trained" LoRAs


def trained_lora(name):
    found = load_models().get("trained", {}).get(name)
    return dict(found, name=name) if isinstance(found, dict) else None


def trained_prompt(lora, subject, kind):
    """(prompt, negative) in the short form the trained LoRA knows."""
    extra = lora["negative_by_kind"].get(kind)
    return (f"{lora['trigger']}, {subject}, {lora['background']}",
            lora["negative"] + (f", {extra}" if extra else ""))


def load_models():
    with open(MODELS_PATH, encoding="utf-8") as handle:
        return json.load(handle)


def _url(port, path):
    return f"http://127.0.0.1:{port}{path}"


def _upload(port, png_bytes):
    """Send a starting picture to ComfyUI's input folder; returns its name."""
    boundary = uuid.uuid4().hex
    name = f"thea_init_{uuid.uuid4().hex[:10]}.png"
    body = (
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
        "Content-Type: image/png\r\n\r\n"
    ).encode() + png_bytes + (
        f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue"
        f"\r\n--{boundary}--\r\n"
    ).encode()
    request = urllib.request.Request(_url(port, "/upload/image"), data=body, method="POST",
                                     headers={"Content-Type": f"multipart/form-data; boundary={boundary}"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["name"]


REF_PRESET = "PLUS (high strength)"   # IPAdapterUnifiedLoader preset (ComfyUI_IPAdapter_plus)


def build_graph(prompt, negative, seed, steps, kind, size, init_name=None, strength=None,
                ref_name=None, ref_weight=0.6):
    models = load_models()
    preset = local_art.STYLE_PRESETS[kind]
    graph = {
        "ckpt": {"class_type": "CheckpointLoaderSimple",
                 "inputs": {"ckpt_name": models["checkpoint"]}},
    }
    model, clip = ["ckpt", 0], ["ckpt", 1]
    if TRAINED:
        graph["trained"] = {"class_type": "LoraLoaderModelOnly", "inputs": {
            "model": model, "lora_name": TRAINED["file"], "strength_model": TRAINED["weight"]}}
        model = ["trained", 0]
    for i, lora in enumerate([] if TRAINED else preset["loras"]):
        file = models["loras"].get(lora["file"])
        if not file or not lora["weight"]:
            continue
        graph[f"lora{i}"] = {"class_type": "LoraLoader", "inputs": {
            "model": model, "clip": clip, "lora_name": file,
            "strength_model": lora["weight"], "strength_clip": lora["weight"]}}
        model, clip = [f"lora{i}", 0], [f"lora{i}", 1]
    if ref_name:
        # IP-Adapter Plus: steer the look (hair, clothes, skin) toward a reference picture
        graph["ref"] = {"class_type": "LoadImage", "inputs": {"image": ref_name}}
        graph["ipload"] = {"class_type": "IPAdapterUnifiedLoader",
                           "inputs": {"model": model, "preset": REF_PRESET}}
        graph["ipa"] = {"class_type": "IPAdapterAdvanced", "inputs": {
            "model": ["ipload", 0], "ipadapter": ["ipload", 1], "image": ["ref", 0],
            "weight": ref_weight, "weight_type": "linear", "combine_embeds": "concat",
            "start_at": 0.0, "end_at": 1.0, "embeds_scaling": "V only"}}
        model = ["ipa", 0]
    if not TRAINED:   # the trained LoRAs learned without clip skip
        graph["skip"] = {"class_type": "CLIPSetLastLayer",
                         "inputs": {"clip": clip, "stop_at_clip_layer": -local_art.DRAWTHINGS_CLIP_SKIP}}
        clip = ["skip", 0]
    graph["pos"] = {"class_type": "CLIPTextEncode", "inputs": {"clip": clip, "text": prompt}}
    graph["neg"] = {"class_type": "CLIPTextEncode", "inputs": {"clip": clip, "text": negative}}
    if init_name:
        graph["load"] = {"class_type": "LoadImage", "inputs": {"image": init_name}}
        graph["latent"] = {"class_type": "VAEEncode",
                           "inputs": {"pixels": ["load", 0], "vae": ["ckpt", 2]}}
        denoise = strength
    else:
        graph["latent"] = {"class_type": "EmptyLatentImage",
                           "inputs": {"width": size[0], "height": size[1], "batch_size": 1}}
        denoise = 1.0
    graph["sample"] = {"class_type": "KSampler", "inputs": {
        "model": model, "positive": ["pos", 0], "negative": ["neg", 0],
        "latent_image": ["latent", 0], "seed": seed, "steps": max(steps, local_art.DRAWTHINGS_MIN_STEPS),
        "cfg": local_art.DRAWTHINGS_GUIDANCE, "sampler_name": SAMPLER, "scheduler": SCHEDULER,
        "denoise": denoise}}
    if TRAINED:
        graph["sample"]["inputs"].update(cfg=TRAINED["guidance"], sampler_name=TRAINED["sampler"],
                                         scheduler=TRAINED["scheduler"])
    graph["decode"] = {"class_type": "VAEDecode",
                       "inputs": {"samples": ["sample", 0], "vae": ["ckpt", 2]}}
    graph["save"] = {"class_type": "SaveImage", "inputs": {"images": ["decode", 0],
                                                           "filename_prefix": "thea_batch"}}
    return graph, models["checkpoint"]


def generate(port, prompt, negative, seed, steps, kind, size, init_images=None, strength=None,
             ref_path=None, ref_weight=0.6):
    """One painting. Same answer shape as local_art.drawthings_generate:
    ([png bytes], model name). init_images = [base64 PNG] or None."""
    if seed is None or seed < 0:
        seed = int.from_bytes(os.urandom(4), "big")
    init_name = None
    if init_images:
        init_name = _upload(port, base64.b64decode(init_images[0]))
    ref_name = None
    if ref_path:
        with open(ref_path, "rb") as handle:
            ref_name = _upload(port, handle.read())
    graph, model = build_graph(prompt, negative, seed, steps, kind, size, init_name, strength,
                               ref_name, ref_weight)
    queued = local_art.post_json(_url(port, "/prompt"),
                                 {"prompt": graph, "client_id": "thea"}, timeout=60)
    prompt_id = queued["prompt_id"]
    deadline = time.time() + 900
    while time.time() < deadline:
        time.sleep(2)
        with urllib.request.urlopen(_url(port, f"/history/{prompt_id}"), timeout=30) as response:
            history = json.load(response).get(prompt_id)
        if not history:
            continue
        status = history.get("status", {})
        if status.get("status_str") == "error":
            raise RuntimeError(f"ComfyUI failed: {json.dumps(status.get('messages'))[:500]}")
        for output in history.get("outputs", {}).values():
            for image in output.get("images", []):
                query = urllib.parse.urlencode({"filename": image["filename"],
                                                "subfolder": image.get("subfolder", ""),
                                                "type": image.get("type", "output")})
                with urllib.request.urlopen(_url(port, f"/view?{query}"), timeout=60) as response:
                    return [response.read()], model
    raise RuntimeError("ComfyUI took longer than 15 minutes")
