# Local painted-art generator

This tool talks only to image generators running on your Mac at `127.0.0.1`.
It makes raw PNG source images in `art_raw/`; the existing painted-art packer turns
one of them into a game-size sprite sheet.

## Draw Things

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

## ComfyUI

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

Output names are `art_raw/<name>_<number>.png` and metadata is
`art_raw/<name>.json`. Keep raw files under about 3 MB each. Test images should not be
committed.
