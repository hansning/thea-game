-- data/tree_art.lua: which pictures the trees use.
--
-- art = "native":  ChatGPT's sheet of 20 native Ontario trees
--                  (assets/sprites/native_trees.png, made by
--                  tools/sprites_chatgpt/native_trees.py; one species per row,
--                  spring / summer / autumn / winter across).
-- art = "classic": our first four trees (assets/sprites/trees.png).
-- To switch back, change "native" to "classic". Nothing else changes: the
-- trees still stand in the same places and chop the same way.

return {
  art = "native",
  -- the farm's trees (map letters in data/trees.lua) -> their row in the native sheet
  rows = { M = 1, P = 17, Y = 9, O = 6 },
  -- the woods beyond the fence: a mix of every species, by row. Some rows
  -- appear twice so the common trees of the County (maples, pine, cedar)
  -- show up more often.
  forest = { 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 17, 18, 19, 19, 20 },
  -- Gemini's painted trees (data/painted.lua), used when painted art is on.
  -- Map letter -> which painted tree. Pine (P) uses the cedar for now, bur oak
  -- (O) the red oak. evergreen = keeps its needles (summer picture in autumn,
  -- snowy in winter).
  painted = { M = "maple", O = "oak", Y = "birch", P = "cedar",
              -- stand-ins for data/plants.lua's trees until ComfyUI paints
              -- them (sprite matrix batch 10_shrubs); sizes in plantScale
              ["base.shagbark_hickory"] = "oak", ["base.black_walnut"] = "maple", ["base.pawpaw"] = "oak",
              -- the willow has its own sheet (data/painted.lua "base.willow")
              ["base.black_willow"] = "willow" },
  plantScale = { ["base.shagbark_hickory"] = 0.95, ["base.black_walnut"] = 0.9, ["base.pawpaw"] = 0.55 },
  evergreen = { cedar = true },
  -- the woods: a mix, maples and cedars most often
  paintedForest = { "maple", "maple", "cedar", "cedar", "oak", "birch" },
}
