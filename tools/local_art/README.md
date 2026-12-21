# Local painted-art generator

This tool talks only to image generators running on your Mac at `127.0.0.1`.
It makes raw PNG source images in `art_raw/`; the existing painted-art packer turns
one of them into a game-size sprite sheet.

## ComfyUI: the main painter (Hans, 2026-12-09)

ComfyUI runs locally on Hans's Mac, in `~/ComfyUI` (installed with comfy-cli; no Comfy
Cloud, no paid credits). Claude starts it and runs the batches through the Mac, so Hans
doesn't need to type anything. What it uses:

- **Model:** SDXL base 1.0 in `~/ComfyUI/models/checkpoints/`.
- **LoRAs:** Ghibli and Ukiyo-e in `~/ComfyUI/models/loras/`, with the same weights per
  `--kind` as Draw Things had (tools/local_art.py STYLE_PRESETS).
- **IP-Adapter Plus (SDXL):** a reference picture (`--ref`, weight `--ref-weight`, 0.6 by
  default) keeps a character's hair, clothes and skin the same from frame to frame. This
  is what the Draw Things Moodboard did, but here it can be set per run.
- The Mac's file names for these live in `tools/local_art/comfy_models.json`; change them
  there, not in code.

Start ComfyUI on port 8188 (`comfy launch -- --listen 127.0.0.1 --port 8188`), then:

```sh
python3 tools/draw_batch.py --backend comfy --list
python3 tools/draw_batch.py --backend comfy --batch 02 --ref path/to/reference.png
```

Everything in "Whole batches" below works the same with `--backend comfy`. Record any
model used for final art in `CREDITS.md`.

### Thea's own LoRA

`--lora thea_wc2` paints with the LoRA trained on Thea's own art, in place of the Ghibli and
Ukiyo-e pair. Its strength, trigger word and settings are in `comfy_models.json` ("trained").

### Codex judges the pictures (Hans, 2026-12-21)

To save Claude's usage, Claude doesn't open the paintings. After every `--backend comfy`
batch, `draw_batch.py` puts them on numbered contact sheets (`tools/review_batch.py`) and
pushes `review/<batch-id>/` to the `art-review` branch, never to main. No branch is switched
and no working file changes. `--no-review` skips it.

1. Hans tells Codex: "Judge the newest art batch on the art-review branch." Its rules are in
   `AGENTS.md`. It sends `review/<batch-id>/verdicts.csv` back in a pull request.
2. `python3 tools/pack_painted.py --verdicts <batch-id>` fetches the verdicts (merged or not),
   packs the keepers into `build/packed/<batch-id>/`, lists the redos and prints the command
   that paints them again. `--to-game` packs into `assets/sprites/painted/` instead.

Use `/usr/bin/python3` on Hans's Mac: it's the one with Pillow.

Other routes, kept but not the default:

- **Draw Things** (below): the fall-back, `--backend drawthings`.
- **Gemini, by hand:** optional, for one-off paintings (for example a structure painted
  from a shape guide). Its finished images go in `art_raw/<kind>/` like the others;
  `tools/clear_checker.py` clears painted-in checkerboards.

## Draw Things (fall-back)

1. Install Draw Things from the Mac App Store.
2. Open Settings, turn on **API Server**, and leave it on port `7860`.
3. Download a model inside Draw Things:
   - **SDXL** is the smaller choice and can run on 16 GB Macs.
   - **FLUX.1 schnell** usually gives better results, but needs about 16 GB or more
     and may be slow. It is Apache 2.0 licensed.
4. Check the model licence before use, and add any model used for final game art to
   `CREDITS.md`.
5. Start the API server, then run:

```sh
python3 tools/local_art.py "eastern cottontail rabbit sitting, facing bottom-right" \
  --name red_fox_sit --backend drawthings --kind animal --count 4 --seed 7
```

Draw Things can use a different port:

```sh
python3 tools/local_art.py "red maple tree" --backend drawthings --port 7861
```

Draw Things requests use the SDXL Base 1.0 (8-bit) model and the LoRAs set for
`--kind`. Character, building and plant use Ghibli `0.6` plus Ukiyo-e `0.3`; animal
uses Ghibli `0.55` plus Ukiyo-e `0.29` (Hans asked for 5% less cartoony, 2026-12-09); characters Ghibli `0.75` plus Ukiyo-e `0.25`. Ground,
tile and background use Ghibli `0.2` plus Ukiyo-e `0.7`. `--lora-override FILE=WEIGHT`
(repeat it for more than one) replaces that request's preset. `--negative` replaces
the default negative prompt (realistic fur, detailed, photo, 3d, scenery, background,
text and watermark).

To repaint an image, pass a PNG, WEBP, or another Pillow-readable image with `--init`.
Repaints default to strength `0.35`; use `--strength` to change it. For a folder, use
`--batch`; PNG and WEBP files are found recursively and written to
`art_raw/<kind>/<source-name>.png` with per-image JSON metadata:

```sh
python3 tools/local_art.py --init assets/sprites/painted/raccoon.png --kind animal
python3 tools/local_art.py --batch path/to/images --kind animal --strength 0.4
python3 tools/local_art.py --init assets/sprites/painted/raccoon.png --kind animal \
  --lora-override ghibli_mk2_style_illustv1_lora_f16.ckpt=0.5
```

Draw Things always renders at 1024x1024 with at least 25 steps. Use `--wide` for
1152x896 landscape images. The starting image is resized to that render size for
img2img; the full-size result is kept for `tools/pack_painted.py` to crop and shrink.
`--size` applies to ComfyUI only and never changes Draw Things' render size.

An optional subject before `--init` or `--batch` supplies the prompt subject; otherwise,
the source filename is used. Animal prompts containing "raccoon" automatically add
"black eye mask, ringed striped tail, grey fur". Each batch image retains its own
source filename in the output. Repainting is Draw Things only.

### ComfyUI with tools/local_art.py (single pictures, workflow file)

1. Install ComfyUI on your Mac using the official ComfyUI desktop app or repository.
2. Put a compatible SDXL or FLUX.1 checkpoint model in ComfyUI's `models/checkpoints`
   directory. Do not use this script to download it.
3. Start ComfyUI at `http://127.0.0.1:8188`.
4. Load `tools/local_art/comfy_workflow.json` in the ComfyUI API workflow editor.
   Its `prompt`, `negative`, `seed`, `size` and `model` nodes are identified by titles.
   Choose a checkpoint and save the workflow in API format back to the same file.
5. Check the model licence and record used models in `CREDITS.md`.

```sh
python3 tools/local_art.py "red fox sitting, facing bottom-right" \
  --name red_fox_sit --backend comfy --kind animal --count 2
```

## Raw files

Draw Things text-to-image output is `art_raw/<kind>/<name>_<number>.png`; repaint
output is `art_raw/<kind>/<source-name>.png`. Metadata is alongside each set. Both
stay full-size for the packer. ComfyUI continues to write shrunk images to
`art_raw/<name>_<number>.png` and metadata to `art_raw/<name>.json`. Check committed
raw images against the repository's 3 MB limit. Test images should not be committed.

## Whole batches without opening Draw Things (tools/draw_batch.py)

`tools/local_art/sprite_matrix.csv` lists every sprite the game still needs or should
repaint, one row each, in numbered batches (open it in Numbers or Excel to edit; keep
the column names). `tools/draw_batch.py` sends each row to the painter (ComfyUI with
`--backend comfy`, the main route; Draw Things otherwise) and saves
`art_raw/<kind>/<name>.png`. The notes below on ports and settings are for Draw Things;
ComfyUI's are in the section above. Draw Things only has to be open with **API Server**
on (HTTP, port 7860); the model, LoRAs, steps (30), guidance (5.8), clip skip (2) and
sampler (DPM++ 2M AYS) are sent with every request.

```sh
python3 tools/draw_batch.py --list       # batches and how many are painted
python3 tools/draw_batch.py --dry-run    # what the next batch would ask for
python3 tools/draw_batch.py              # paint the next unfinished batch
python3 tools/draw_batch.py --batch 02   # a chosen batch (or --batch all)
python3 tools/draw_batch.py --only fence_gate,tool_axe --redo
```

Finished files are skipped, so stopping (Ctrl+C) and running again carries on. Rows
with an `init` picture are repainted (img2img, strength 0.45 unless the row says
otherwise); `crop` picks one piece of a multi-frame picture. The Moodboard and IP
Adapter can't be set over the API, so the look comes from the model, LoRAs and prompt.
