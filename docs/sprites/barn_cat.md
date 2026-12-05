# Barn cat sprite sheet

- **File:** `assets/sprites/barn_cat.png`
- **Generator:** `tools/sprites_chatgpt/barn_cat.py`
- **Canvas:** 576×144 RGBA; 8 columns × 2 rows; each frame 72×72 (3× the former 24px cell).
- **Use:** first tameable farm companion; friendly ginger tabby with cream chest/paws, a notched left ear and long tail.
- **Rows:** row 1 faces toward the viewer/lower-right; row 2 faces away/upper-right.
- **Columns:** 1–2 idle; 3–6 walk; 7 sit; 8 curled asleep.
- **Anchor:** intended ground contact at source-space (36,66), equivalent to former (12,22). The standing poses keep the paw line near the same baseline; Claude should verify the anchor with the in-game renderer and adjust if its sprite-origin convention differs.
- **Animation:** idle alternates columns 1–2 at 2 fps; walk loops columns 3–6 at 8 fps; sit and sleep are static poses.
- **Colours:** warm ink `#35251f`, ginger `#d97832`, highlight `#f2a653`, stripe/shadow `#a94d28`, cream `#f5e4c5`, eye `#273f43`. This first concept uses a small custom set to establish the new direction; it is not yet the final expanded game palette.
- **Rendering:** clean outlined illustration with simple cel-shaded forms and transparent background. No ground shadow is baked in.
- **Rebuild:** from repository root, run `python3 tools/sprites_chatgpt/barn_cat.py` (requires Pillow).
- **Limitations:** this is a first-pass style prototype, not a production-approved animation. The walk cycle is intentionally simple; back-facing facial details are omitted. Claude should check silhouette, frame consistency, transparency, source-size performance and anchor alignment in the game before acceptance.
