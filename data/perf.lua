-- data/perf.lua: speed tests for the handheld (Hans, 2026-12-08: 7 fps on
-- the R36). Press F1 or Tab on a keyboard: the frame rate shows, with how long
-- the game's own work takes each frame (update and drawing, in milliseconds;
-- if these are small but the frame rate is low, the graphics chip is the
-- slow part). Each further press switches one more thing off, so the number
-- that jumps shows what costs the most. One more press after the last mode
-- turns everything back on and hides the numbers.
local perf = {
  -- what is switched off right now (world_draw.lua reads these)
  off = {},
  modes = {
    { name = "all on" },
    -- the shrubs and the newer trees (pawpaws, nut trees: data/plants.lua)
    { name = "no shrubs", shrubs = true },
    { name = "no forest", forest = true, shrubs = true },
    { name = "no forest, grass", forest = true, plants = true, shrubs = true },
    { name = "+ hard ground", forest = true, plants = true, softGround = true, shrubs = true },
    { name = "+ no shadows", forest = true, plants = true, softGround = true, shadows = true, fade = true, shrubs = true },
    -- the whole world drawn at half sharpness: if this mode is much faster,
    -- the graphics chip (filling pixels), not the game's code, is the limit
    { name = "+ half sharpness", shrubs = true, forest = true, plants = true, softGround = true, shadows = true, fade = true, halfRes = true },
  },
}

function perf.apply(mode)
  local m = perf.modes[mode] or {}
  perf.off = m
  perf.name = m.name
end

return perf
