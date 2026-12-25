-- data/sounds.lua: which sound plays when, and how loud.
-- The files are in assets/sounds/ (made by tools/make_sounds.py; sources in CREDITS.md).
-- To swap one for a real recording, save it as a mono .ogg with the same name.
-- loud runs from 0 to 1, before the player's own Music and Sound settings (Options).

return {
  -- What Thea does (the names player.startAction uses). at = how far into the job, in
  -- seconds, so the sound lands with the tool.
  actions = {
    mow    = { file = "scythe", loud = 0.6, at = 0.05 },
    loosen = { file = "dig", loud = 0.6, at = 0.3 },
    dig    = { file = "dig", loud = 0.7, at = 0.25 },
    fork   = { file = "dig", loud = 0.6, at = 0.25 },
    pile   = { file = "dig", loud = 0.6, at = 0.2 },
    rake   = { file = "scythe", loud = 0.35, at = 0.1 },
    mulch  = { file = "scythe", loud = 0.35, at = 0.1 },
    plant  = { file = "plant", loud = 0.6, at = 0.05 },
    water  = { file = "water", loud = 0.22, at = 0.1 },
    fill   = { file = "water", loud = 0.26, at = 0 },
    chop   = { file = "chop", loud = 0.7, at = 0.3 },
    pick   = { file = "pick", loud = 0.45, at = 0.05 },
  },

  -- Footsteps, kept soft (Hans, 2026-12-25): a few of each, so they don't sound like a machine.
  -- every = seconds between them, walking and running. That's slower than her feet on
  -- purpose: one sound for each picture of the walk was a constant shuffle.
  steps = { every = { walk = 0.4, run = 0.32 }, loud = { grass = 0.12, dirt = 0.16, wood = 0.2 }, kinds = 3 },

  -- The air outdoors: a breath of wind on most days, gusts on windy ones (Hans, 2026-12-24; "wind" in
  -- data/weather.lua)
  wind = { calm = { file = "wind", loud = 0.22 }, windy = { file = "gusts", loud = 0.55 } },

  -- Birdsong in the early morning and crickets in the evening (Hans, 2026-12-24). from = the hour it's
  -- measured from (each season has its own sunrise and sunset, data/calendar.lua); when = hours from it:
  -- starts, full, begins to fade, gone. seasons = how full, 0 to 1. wet = how much is left in rain.
  -- lastPart = the last tenth of a season it's heard in (crickets stop with the cold). The day ends at 10 PM, so crickets start well before the summer sunset.
  choruses = {
    { file = "dawn", loud = 0.3, from = "sunrise", when = { -1.25, -0.5, 0.75, 2 }, wet = 0.35,
      seasons = { spring = 1, summer = 0.7, autumn = 0.15 } },
    { file = "crickets", loud = 0.28, from = "sunset", when = { -2, -0.5, 7, 9 }, wet = 0.2,
      seasons = { summer = 1, autumn = 0.6 }, lastPart = { autumn = 5 } },
    -- Spring peepers, tiny frogs, before there are any crickets. They like a wet evening.
    { file = "peepers", loud = 0.22, from = "sunset", when = { -2, -0.75, 7, 9 }, wet = 1,
      seasons = { spring = 1 }, lastPart = { spring = 8 } },
  },

  -- Rain on the roof, indoors on a rainy morning, "just for a little bit" (Hans, 2026-12-25). until = the
  -- hour it stops being morning; lasts = seconds heard each day before it fades (it waits while she's outside).
  roofRain = { file = "roof_rain", loud = 0.3, ["until"] = 10, lasts = 40 },

  -- One bird calling now and then. Birds are for the morning only (Hans, 2026-12-25), so this is just the
  -- chickadee on winter mornings, when there's no dawn chorus. hours = when; gap = seconds between
  -- calls (shortest, longest).
  birds = {
    { file = "bird_chickadee", loud = 0.25, gap = { 25, 60 }, hours = { 7, 9.5 }, seasons = { winter = true } },
  },

  menu = { file = "tick", loud = 0.35 },

  -- Music: slow, soft piano with long silences (Hans, 2026-12-24). A scene names its own piece (the
  -- "music" step in data/cutscenes.lua). On the farm, one plays now and then: first = seconds of quiet
  -- before the first one, gap = between plays (shortest, longest).
  music = { loud = 0.6, farm = { file = "first_light", first = { 60, 120 }, gap = { 240, 480 } } },
}
