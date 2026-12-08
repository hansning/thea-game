# Painted crops (assets/sprites/painted/crops.png)

Painted by Gemini (2026-12-07), packed by Claude (2026-12-08). The raw paintings are
art_raw/crops_<crop>.png (shrunk to 512 px tall, see-through background).

- Sheet 144x624: 13 rows x 3 frames, each 48x48 (2x game size; drawn at half size
  until the world moves to the 800x800 canvas).
- Rows follow data/crops.lua (crop.row): carrot, bok choy, cauliflower, gai lan,
  tomato, green beans, snow peas, pepper, onion, green onions, cilantro, corn, squash.
- Frames: 1 sprout, 2 growing, 3 ready. A crop with four stages shows frame 2 for
  its middle two (src/farm.lua drawCrop).
- Anchor (24, 46): the plant's base, 2 px above the bottom edge.
- Poses in data/painted.lua are named "<crop ID>/<frame>", e.g. "base.carrot/3".

Rebuild:

    python3 tools/pack_painted.py art_raw/crops_{carrot,bok_choy,cauliflower,gai_lan,tomato,green_bean,snow_pea,pepper,onion,green_onion,cilantro,corn,squash}.png crops --frames 3 --size 48x48 --solid 2

--solid 2 doubles the see-through amount after shrinking: the paintings have hair-thin
stems and leaf edges that otherwise turn ghostly at 24 game pixels.

Notes: the squash painting has small ink ticks under the stems of frames 1 and 2
(Gemini mentioned them); they barely show at game size.
