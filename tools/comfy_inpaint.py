#!/usr/bin/env python3
"""Paint in the missing parts of cut-outs with ComfyUI (local, on the Mac).

    python3 tools/comfy_inpaint.py [--server http://127.0.0.1:8188] [name ...]

Reads art_raw/fill/<name>_in.png, <name>_mask.png and prompts.txt (made by
tools/fill_prep.py), sends each to a running ComfyUI as an inpaint job
(SDXL base + the Ghibli and Ukiyo-e LoRAs from tools/local_art/comfy_models.json,
VAEEncodeForInpaint, so only the white part of the mask is repainted) and
writes art_raw/fill/<name>_out.png. Then run tools/fill_finish.py.
Uses only the Python standard library, so it runs with any python3.
"""
import argparse
import json
import os
import time
import urllib.parse
import urllib.request
import uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILL = os.path.join(ROOT, "art_raw", "fill")
MODELS = json.load(open(os.path.join(ROOT, "tools", "local_art", "comfy_models.json")))

STYLE = ("storybook watercolour, soft washes, thin brown ink outlines, warm muted colours, "
         "isometric view, game sprite, plain cream background")
NEGATIVE = "photo, 3d render, text, frame, tree in front, blurry, extra buildings, people"


def upload(server, path):
    """Send a picture to ComfyUI's input folder; returns its name there."""
    boundary = uuid.uuid4().hex
    name = os.path.basename(path)
    body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
            "Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
           f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{boundary}--\r\n".encode()
    req = urllib.request.Request(server + "/upload/image", body,
                                 {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    return json.load(urllib.request.urlopen(req))["name"]


def workflow(image, mask, what, seed):
    lora_files = list(MODELS["loras"].values())
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": MODELS["checkpoint"]}},
        "2": {"class_type": "LoraLoader", "inputs": {"model": ["1", 0], "clip": ["1", 1],
              "lora_name": lora_files[0], "strength_model": 0.7, "strength_clip": 0.7}},
        "3": {"class_type": "LoraLoader", "inputs": {"model": ["2", 0], "clip": ["2", 1],
              "lora_name": lora_files[1], "strength_model": 0.3, "strength_clip": 0.3}},
        "4": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": f"{what}, {STYLE}"}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["3", 1], "text": NEGATIVE}},
        "6": {"class_type": "LoadImage", "inputs": {"image": image}},
        "7": {"class_type": "LoadImage", "inputs": {"image": mask}},
        "8": {"class_type": "ImageToMask", "inputs": {"image": ["7", 0], "channel": "red"}},
        "9": {"class_type": "VAEEncodeForInpaint", "inputs": {"pixels": ["6", 0], "vae": ["1", 2],
              "mask": ["8", 0], "grow_mask_by": 8}},
        "10": {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": ["4", 0], "negative": ["5", 0],
               "latent_image": ["9", 0], "seed": seed, "steps": 28, "cfg": 6.0,
               "sampler_name": "dpmpp_2m", "scheduler": "karras", "denoise": 1.0}},
        "11": {"class_type": "VAEDecode", "inputs": {"samples": ["10", 0], "vae": ["1", 2]}},
        "12": {"class_type": "SaveImage", "inputs": {"images": ["11", 0], "filename_prefix": "thea_fill"}},
    }


def run(server, flow):
    req = urllib.request.Request(server + "/prompt", json.dumps({"prompt": flow}).encode(),
                                 {"Content-Type": "application/json"})
    pid = json.load(urllib.request.urlopen(req))["prompt_id"]
    while True:
        time.sleep(3)
        hist = json.load(urllib.request.urlopen(f"{server}/history/{pid}"))
        if pid in hist:
            img = hist[pid]["outputs"]["12"]["images"][0]
            q = urllib.parse.urlencode(img)
            return urllib.request.urlopen(f"{server}/view?{q}").read()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--server", default="http://127.0.0.1:8188")
    ap.add_argument("names", nargs="*")
    args = ap.parse_args()
    prompts = dict(line.rstrip("\n").split("\t") for line in open(os.path.join(FILL, "prompts.txt")))
    for i, name in enumerate(args.names or prompts):
        start = time.time()
        image = upload(args.server, os.path.join(FILL, name + "_in.png"))
        mask = upload(args.server, os.path.join(FILL, name + "_mask.png"))
        png = run(args.server, workflow(image, mask, prompts[name], 1000 + i))
        open(os.path.join(FILL, name + "_out.png"), "wb").write(png)
        print(f"{name}: {time.time() - start:.0f} s")


if __name__ == "__main__":
    main()
