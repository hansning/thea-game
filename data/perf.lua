-- data/perf.lua: speed tests (Hans, 2026-12-08: 7 fps on the R36).
-- F1 or Tab on a keyboard, the "Test" button on a phone in testing mode, or
-- pause -> Options -> Speed test. The frame rate shows, with how long the
-- game's own work takes each frame (update and drawing, in milliseconds; if
-- these are small but the frame rate is low, the graphics chip is the slow
-- part). Each press switches ONE thing off (and the one before it back on),
-- so if the frame rate jumps, that thing is the costly one. The last mode
-- switches everything off at once; one more press turns all back on.
-- Other code can add its own test here: one mode with one flag, read as
-- perf.off.<flag>.
local perf = {
  -- what is switched off right now (world_draw.lua reads these)
  off = {},
  modes = {
    { name = "all on" },
    { name = "test: no forest", forest = true },
    { name = "test: no grass or flowers", plants = true },
    { name = "test: hard ground edges", softGround = true },
    { name = "test: no shadows", shadows = true },
    { name = "test: no see-through", fade = true },
    -- the shrubs and the newer trees (pawpaws, nut trees: data/plants.lua)
    { name = "test: no shrubs", shrubs = true },
    -- the whole world drawn at half sharpness: if this mode is much faster,
    -- the graphics chip (filling pixels), not the game's code, is the limit
    { name = "test: half sharpness", halfRes = true },
    -- the watercolour paper over the world (src/paper.lua, data/look.lua)
    { name = "test: no paper look", paper = true },
    { name = "test: all of these off", forest = true, plants = true, softGround = true,
      shadows = true, fade = true, halfRes = true, shrubs = true, paper = true },
  },
}

function perf.apply(mode)
  local m = perf.modes[mode] or {}
  perf.off = m
  perf.name = m.name
end

return perf
