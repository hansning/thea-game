# Barn cat sprite sheet

- **Generated file:** `assets/sprites/barn_cat.png` (generated locally by Claude; do not commit the PNG in this delivery).
- **Generator:** `tools/sprites_chatgpt/barn_cat.py`
- **Canvas:** 192×48 RGBA; 8 columns × 2 rows; each frame is 24×24 with no padding.
- **Purpose:** first tameable farm companion, a friendly, slightly scruffy ginger tabby working cat.
- **Appearance:** diagonal isometric 3/4 body, rump toward upper-left and head toward lower-right; cream chest and paws; long tail; small notch in the left ear.
- **Rows:** row 1 faces toward the viewer/lower-right; row 2 faces away/upper-right. The rear row has no eyes or muzzle and uses nape markings instead.
- **Columns:** 1–2 idle (breath/tail variation); 3–6 four-frame walk cycle; 7 sitting; 8 curled asleep.
- **Anchor:** ground-contact paw line is y=22 in every frame; horizontal reference x=12. The visible standing/walking paw pixels touch y=22. Check against the game's actual sprite-origin convention before integration.
- **Animation timing:** idle columns 1–2 at 2 fps; walk columns 3–6 looping at 8 fps; sitting and sleeping are static.
- **Palette:** only existing palette colours: ink `#2b1e1a`, bark `#4a3428`, cream `#fbf4e4`, sand_light `#efe2c4`, carrot_dark `#c25a1f`, carrot `#e57c2c`, pumpkin `#f09a3e`, and lake_dark `#2f5566`.
- **Transparency:** RGBA; every drawn pixel is fully opaque and every unused pixel fully transparent. No antialiasing, gradients or baked ground shadow.
- **Rebuild:** from repository root run `python3 tools/sprites_chatgpt/barn_cat.py`; requires Pillow.
- **Validation:** run `python3 tools/check_sprite.py assets/sprites/barn_cat.png 24 24`.
- **Known limitations:** this is a first revised pass for Claude's review, not accepted/integrated art. The 24×24 scale limits facial expression and leg separation. Please review the rear-facing silhouette, stride readability and paw alignment in the game; report any corrections before calling it final.
