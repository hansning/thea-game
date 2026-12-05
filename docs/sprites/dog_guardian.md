# Large livestock guardian dog sprite sheet

- **Generated asset:** `assets/sprites/dog_guardian.png` (generated locally; do not commit the PNG in this delivery).
- **Generator:** `tools/sprites_chatgpt/farm_animals.py` (Python 3 + Pillow; generates all nine farm-animal sheets).
- **Canvas:** 192×48 RGBA; 8 columns × 2 rows; 24×24 frames, edge-to-edge.
- **Design:** A broad, sturdy cream-coated guardian with a distinct head, hanging shaded ears, short pale muzzle, four visible legs and a plumed tail. Intended role: calm livestock guardian.
- **Orientation:** row 1 faces toward the viewer/lower-right; row 2 faces away/upper-right. The rear row has no forward-facing eyes.
- **Columns:** 1–2 idle; 3–6 four-frame walk cycle; 7–8 resting pose. The resting pose is currently repeated in both final columns.
- **Anchor:** ground-contact line y=22; horizontal reference x=12. Confirm the runtime's origin convention before integration.
- **Palette:** cream, sand_light, ink, lake_dark, all drawn from the fixed project palette in `data/palette.lua`.
- **Rendering:** hard-edged pixels only; opaque palette colours or fully transparent background; no antialiasing, gradients or baked shadows.
- **Rebuild:** from the repository root run `python3 tools/sprites_chatgpt/farm_animals.py`. The script writes this sheet and the other domestic animal sheets.
- **Validation:** `python3 tools/check_sprite.py assets/sprites/dog_guardian.png 24 24`.
- **Known limits:** Not a real-breed portrait; silhouette suggests a large mountain guardian type. These are proposed standalone assets, not yet validated or integrated by Claude.
