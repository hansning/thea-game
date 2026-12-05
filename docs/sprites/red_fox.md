# Red fox sprite sheet

- Generated asset: `assets/sprites/red_fox.png` (do not commit generated PNG in this delivery).
- Generator: `tools/sprites_chatgpt/red_fox.py` (Python 3 + Pillow).
- Canvas: 192×48 RGBA; 8 columns × 2 rows; each frame 24×24, edge-to-edge.
- Use: red fox wildlife sprite, matching the barn-cat sheet conventions.
- Appearance: lean orange body, dark legs, pale underside and brush tail with a cream tip.
- Rows: front-facing toward the lower-right; back-facing toward the upper-right. The back row has no eyes or muzzle.
- Columns: 1–2 idle; 3–6 walk cycle; 7 resting; 8 resting variation. Current resting pose is repeated in columns 7–8.
- Anchor: paw contact at y=22; horizontal reference x=12. Confirm against runtime origin before integration.
- Palette: ink, cream, sand_light, carrot_dark, maple, pumpkin, fur_dark and lake_dark, all from `data/palette.lua`.
- Pixels: hard-edged opaque palette pixels or fully transparent; no gradients, antialiasing or baked shadow.
- Rebuild: `python3 tools/sprites_chatgpt/red_fox.py`; validate with `python3 tools/check_sprite.py assets/sprites/red_fox.png 24 24`.
- Limitations: compact 24×24 scale; tail and narrow muzzle are key recognition cues. Proposed art, not yet validated or integrated.
