-- data/look.lua: the "watercolour on paper" finish over the world (Hans,
-- 2026-12-14: the target look is a storybook watercolour, see
-- docs/ART_GUIDE.md and /mnt/project-files/thea/gemini-art/handoff/
-- style_reference_from_hans.png). src/paper.lua draws it after the world and
-- before the HUD. Every number here is a "how strong", 0 = off.
-- The pictures come from tools/make_paper.py.
return {
  on = true,
  -- 1. a thin cream veil: lifts the darks and softens strong colours, like
  --    paint sinking into paper (0.12 to 0.2 looks right)
  wash = 0.15,
  washColour = "cream",
  -- 2. warm tint, multiplied over everything (1 = no change): the target
  --    pictures are a touch golden, never blue-black
  tint = { 1.0, 0.975, 0.92 },
  -- 3. paper grain and soft blotches (assets/sprites/paper.png, tiled):
  --    how big one paper tile is on screen, in logical pixels
  paperSize = 360,
  -- 4. the view's edges fade into misty paper (assets/sprites/paper_edge.png)
  edge = 0.42,   -- (Hans 2026-12-14: half as strong as the first try)
  edgeColour = "cream",
}
