# Thea style LoRA ("thea_wc")

Training set for our own SDXL style LoRA, trained on Hans's Mac (kohya sd-scripts).

- build.py + crops.json: first 48 crops (from 13 Gemini scenes + ChatGPT targets). The images
  themselves are too big for git; they live in the project files (thea/lora/thea_wc_dataset.zip).
- extra.py: 25 more crops from the second Gemini batch (seasonal overworld, flower farm, meadow,
  house, chibi Thea with hoe). The crops are in extra/ (JPEG + .txt captions) so the Mac can pull them.
- Every caption starts with the trigger word "thea_wc".
- HUD (portrait, hearts, minimap, toolbar) is always cropped out; overworld and house rooms are
  cropped small and scaled up toward game scale; summer crops are nudged toward the paler
  ChatGPT target colours.

Don't merge extra/ into main: it's training material, not game art.
