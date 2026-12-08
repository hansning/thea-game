-- data/painted.lua: the painted sprites (docs/ART_GUIDE.md section 10), and
-- how each one is cut into frames and animated.
--
-- A painted sheet is a PNG in assets/sprites/painted/, made at 2x the game's
-- size by tools/pack_painted.py. Frames sit in a grid, edge to edge.
-- Until "on" is true, the game ignores all of this and keeps the old pictures.
-- A sheet whose file isn't there yet is skipped, so entries can be written
-- before the art arrives.
--
-- Each sheet (by a stable ID):
--   file   = the PNG's name in assets/sprites/painted/
--   frame  = { width, height } of one frame, in art pixels
--   anchor = { x, y } inside a frame: the point that stands on the ground
--            (bottom centre, 2 px above the bottom edge, unless the guide
--            in docs/sprites/painted_<name>.md says otherwise)
--   poses  = what it can do. Each pose:
--     row    = which row of the sheet (from 1)
--     frames = which frames of that row, in order (from 1). One frame = still.
--     fps    = poses a second (chunky and slow: 1 for a quiet stream, about
--              2 for a walk). Each pose has its own, set here, not in code.
-- The game never blends between frames; things still glide smoothly across
-- the ground while their frames step.

-- Crops: one row per crop, in the order of data/crops.lua (crop.row), and
-- three growth pictures each: sprout, growing, ready. The poses are named
-- "<crop ID>/<picture>", e.g. "base.carrot/3". src/farm.lua drawCrop picks
-- the picture from the crop's stage.
local cropPoses = {}
for id, crop in pairs(require("data.crops")) do
  for picture = 1, 3 do
    cropPoses[id .. "/" .. picture] = { row = crop.row, frames = { picture } }
  end
end

return {
  -- On since 2026-12-08 (Gemini's crop pictures). Sheets whose files aren't
  -- here yet are skipped, so everything else keeps its old picture.
  on = true,

  -- Painted art is twice the game's size. The world is still drawn on the
  -- 400x400 canvas, so for now it's shrunk by half. When the world moves to
  -- the 800x800 canvas this becomes 1.
  scale = 0.5,

  sheets = {
    -- Gemini's 13 crop rows (packed from art_raw/crops_*.png, 2026-12-08)
    ["base.crops"] = {
      file = "crops.png", frame = { 48, 48 }, anchor = { 24, 46 },
      poses = cropPoses,
    },
    -- From painted test batch 1 (docs/AI_HANDOFF.md, 2026-12-07)
    ["base.maple_summer"] = {
      file = "maple_summer.png", frame = { 96, 144 }, anchor = { 48, 142 },
      poses = {
        still = { row = 1, frames = { 1 } },
        windy = { row = 1, frames = { 1, 2 }, fps = 1 },
      },
    },
    ["base.thea_walk"] = {
      file = "thea_walk.png", frame = { 48, 96 }, anchor = { 24, 94 },
      -- rows face bottom-left, top-left, bottom-right, top-right
      poses = {
        stand_bottomleft  = { row = 1, frames = { 1 } },
        walk_bottomleft   = { row = 1, frames = { 1, 2 }, fps = 2 },
        stand_topleft     = { row = 2, frames = { 1 } },
        walk_topleft      = { row = 2, frames = { 1, 2 }, fps = 2 },
        stand_bottomright = { row = 3, frames = { 1 } },
        walk_bottomright  = { row = 3, frames = { 1, 2 }, fps = 2 },
        stand_topright    = { row = 4, frames = { 1 } },
        walk_topright     = { row = 4, frames = { 1, 2 }, fps = 2 },
      },
    },
    ["base.cottontail_painted"] = {
      file = "cottontail.png", frame = { 48, 48 }, anchor = { 24, 46 },
      -- row 1 facing us, row 2 facing away; hop A, hop B, sitting
      poses = {
        hop_front  = { row = 1, frames = { 1, 2 }, fps = 2 },
        sit_front  = { row = 1, frames = { 3 } },
        hop_back   = { row = 2, frames = { 1, 2 }, fps = 2 },
        sit_back   = { row = 2, frames = { 3 } },
      },
    },
  },
}
