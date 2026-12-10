# Brief 03: local image generator script

> Update (Claude, 2026-12-10): this brief is done (PR 61/71). ComfyUI is now the main
> backend (Hans, 2026-12-09), with Draw Things as the fall-back. Current set-up and
> commands: tools/local_art/README.md.

Branch: `copilot/local-art`. Read `docs/copilot/README.md` (rules), `CLAUDE.md` and
`docs/ART_GUIDE.md` (the painted-world update at the top and section 10) first.

## Goal (smallest version that works)
A Python script, `tools/local_art.py`, that runs on Hans's Mac, asks an image generator
**already running on the same Mac** for a painting, and saves it as a PNG in `art_raw/`
so the existing packer (`tools/pack_painted.py`) can turn it into a game sheet. No cloud
service, no paid API, no keys.

```
python3 tools/local_art.py "red fox sitting, facing bottom-right" --name red_fox_sit \
        --backend drawthings --count 4 --size 1024x1024 --seed 7
```
writes `art_raw/red_fox_sit_1.png` ... `_4.png` plus `art_raw/red_fox_sit.json` (the full
prompt, seed, model, backend and date, so a good result can be made again).

## Backends (support two, both local HTTP)
1. **Draw Things** (Mac app, Apple Silicon). Turn on its "API Server" (HTTP) in settings;
   it speaks the Automatic1111 style API: `POST http://127.0.0.1:<port>/sdapi/v1/txt2img`
   with `prompt`, `negative_prompt`, `width`, `height`, `seed`, `steps`, `batch_size`;
   images come back base64 in `images`. Default port 7860, `--port` to change.
2. **ComfyUI** (`--backend comfy`, default port 8188): load a workflow JSON exported with
   "Save (API format)" from `tools/local_art/comfy_workflow.json`, put the prompt, seed and
   size into it, `POST /prompt`, poll `GET /history/<id>`, fetch with `GET /view`.
   Ship a simple FLUX.1 schnell or SDXL workflow file and say in the comments which nodes
   get filled in.

Check the exact API against the app's current docs before writing it; if a backend isn't
running, print one plain sentence saying how to start it.

## The style, baked in
`tools/local_art/style.json` (data, easy to edit) holds:
- `style`: a short prompt built from ART_GUIDE's painted-world rules, for example
  "ethereal ukiyo-e woodblock style, flat watercolour pigment, fine varied ink contour,
  calm colours, Prince Edward County Ontario, single subject, centred, full body".
- `background`: "plain flat light cream background, nothing else" (the packer removes a
  plain light background; see pack_painted.py's notes).
- `negative`: "photo, 3D render, glossy, text, watermark, frame, border, checkerboard,
  multiple subjects, cropped".
- presets by kind (`--kind animal|crop|tree|prop|ground`) that add a framing line and a
  default size (for example ground = "seamless top-down texture, no objects").
The final prompt = subject + kind line + style + background.

## Rules
- Only standard Python 3 plus Pillow (already used by the packer). Use `urllib` from the
  standard library, not `requests`.
- Save PNG only (ART_GUIDE 10.2). Shrink each saved file so it stays under about 3 MB
  (art_raw/README.md).
- Don't download models in the script. Write a short `tools/local_art/README.md` that says,
  in plain steps, how to install Draw Things or ComfyUI and a model, and which to choose:
  FLUX.1 schnell (Apache 2.0 licence, best results, needs a Mac with about 16 GB memory or
  more and is slow); SDXL (lighter, works on 16 GB, many free style models). Say to check
  each model's licence and record any model used for game art in `CREDITS.md`.
- Never send anything over the internet. Only `127.0.0.1`.
- Original designs only (CLAUDE.md): no prompts naming other games, their characters or artists' names.

## How to test
1. `python3 tools/local_art.py --help` works without any generator running.
2. With Draw Things' API server on: make 2 pictures of "eastern cottontail rabbit sitting,
   facing bottom-right", check the PNGs and the .json appear in `art_raw/`.
3. Run `python3 tools/pack_painted.py art_raw/<file>.png test_rabbit --size 48x48` and look at
   `build/preview/test_rabbit.png`. Don't commit the test pictures.
4. Say in the PR which backend and model you actually tried.

## Not in this job (scope creep)
Picking the best image automatically, training a custom style model (LoRA), batch lists of
every animal, running anything on the handheld, inpainting or editing.
