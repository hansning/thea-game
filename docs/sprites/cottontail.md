# Eastern cottontail sprite sheet

- Generated asset: `assets/sprites/cottontail.png` (do not commit generated PNG in this delivery).
- Generator: `tools/sprites_chatgpt/cottontail.py` (Python 3 + Pillow).
- Canvas: 192×48 RGBA; 8 columns × 2 rows; each frame 24×24, edge-to-edge.
- Use: eastern cottontail wildlife sprite, matching the barn-cat sheet conventions.
- Rows: front-facing toward the lower-right; back-facing toward the upper-right. The back row has no visible eyes.
- Columns: 1–2 idle; 3–6 walk cycle; 7 resting/sitting; 8 resting variation. The current resting pose is repeated in columns 7–8.
- Anchor: paws touch y=22; horizontal reference x=12. Confirm against the runtime origin before integration.
- Palette: ink, cream, sand_light, soil, soil_light, fur_grey, fur_dark, limestone and lake_dark, all from `data/palette.lua`.
- Pixels: hard-edged opaque palette pixels or fully transparent; no gradients, antialiasing or baked shadow.
- Rebuild: `python3 tools/sprites_chatgpt/cottontail.py`; validate with `python3 tools/check_sprite.py assets/sprites/cottontail.png 24 24`.
- Limitations: compact 24×24 scale; ears and haunches carry most species recognition. This is a proposed art pass, not yet validated or integrated by Claude.
