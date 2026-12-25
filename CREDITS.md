# Credits and licences

Most art in Thea is drawn by `tools/make_sprites.py` and is original to this project.
These third-party packs are also used.

## 32 x 32 Pixel Isometric Tiles (tiles and critters), by scrabling
- Source: https://scrabling.itch.io/pixel-isometric-tiles (downloaded 2026-12-05)
- Files: `assets/thirdparty/scrabling/` (the tile sheet; stag, boar, badger and wolf
  animations)
- Licence: the page says "Creative Commons Attribution v4.0 International", but the
  text on the page reads like a custom licence. It says:
  - The assets may be used in any number of free or commercial projects, including games.
  - They may be modified.
  - "No attribution is required" (we credit the artist anyway).
  - "Do not distribute, re-package or sell the modified and / or unmodified game assets
    on their own", "except if they are content files of your non-commercial or
    commercial project".
- What this means for us: shipping them inside the game is fine. Don't share the
  files on their own (for example as a separate download or art pack). Keep the game
  repository private, or check with the artist before making it public.
- Left out on purpose: the wolf's "death" animation (the game stays gentle), the
  single-frame copies of the boar (the strips hold the same frames), and the
  Aseprite source files.

## Fonts (SIL Open Font License 1.1)
Both came from the Google Fonts repository (https://github.com/google/fonts), downloaded
2026-12-14. The OFL lets us ship them inside the game, changed or not, as long as the
licence travels with them and we don't sell the fonts on their own.
- **Cherry Swash** (Bold) by Natalia Kasatkina: titles and headings.
  `assets/fonts/CherrySwash-Bold.ttf`, licence `assets/fonts/OFL-CherrySwash.txt`.
- **Itim** (Regular) by Cadson Demak: all other text.
  `assets/fonts/Itim-Regular.ttf`, licence `assets/fonts/OFL-Itim.txt`.

## Opening paintings ("Going home")
`assets/scenes/going_home/`: painted 2026-12-24 with ComfyUI on Hans's Mac, using Stable Diffusion XL
base 1.0 (CreativeML Open RAIL++-M licence) alone, in the manner of the Japanese printmaker Kawase Hasui (Hans's
choice). No print of his is copied. Trimmed and shrunk to 768x768 by tools/crop_opening.py. Full-size
pictures: `review/opening-stills-hasui/` on the art-review branch.

## Sounds
Everything in `assets/sounds/` except the music was made for this project on 2026-12-24 by `tools/make_sounds.py`,
from noise and plain tones. Nothing was recorded, sampled or downloaded, so there's no outside licence. That
includes the bird calls, crickets and frogs, which are imitations.
When a file is replaced by a recording, list it here: file, who made it, the page it came from, its licence and the
date. Use only CC0, public domain, CC BY (credit needed) or Hans's own recordings. Never "NonCommercial".

## Music
`assets/sounds/going_home.ogg` and `first_light.ogg`: original pieces written by Claude for Thea (2026-12-24),
played by `tools/make_music.py` on these piano samples:
- **Salamander Grand Piano V3** by Alexander Holm, Creative Commons Attribution 3.0
  (https://creativecommons.org/licenses/by/3.0/). Source: https://archive.org/details/SalamanderGrandPianoV3, by way of the npm
  packages @audio-samples/piano-velocity3 and -velocity5. Changed: softened, retuned by a semitone where
  needed, and mixed with a made-up pad and echo. **This credit must also appear in the game or its store page
  if Thea is released.**
