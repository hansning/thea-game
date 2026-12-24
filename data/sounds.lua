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
    water  = { file = "water", loud = 0.5, at = 0.05 },
    fill   = { file = "water", loud = 0.6, at = 0 },
    chop   = { file = "chop", loud = 0.7, at = 0.3 },
    pick   = { file = "pick", loud = 0.45, at = 0.05 },
  },

  -- Footsteps: a few of each, so they don't sound like a machine. every = seconds of walking
  -- between steps (two frames of the walk in src/player.lua).
  steps = { every = 0.28, loud = 0.3, kinds = 3 },

  -- The air outdoors
  wind = { file = "wind", loud = 0.45 },

  -- Birds heard now and then outdoors. seasons and hours say when; gap = seconds between
  -- calls (shortest, longest). Both sing in Prince Edward County in early spring.
  birds = {
    { file = "bird_chickadee", loud = 0.28, gap = { 14, 40 }, hours = { 6, 18 }, seasons = { winter = true, spring = true } },
    { file = "bird_dove", loud = 0.25, gap = { 25, 70 }, hours = { 5, 20 }, seasons = { spring = true, summer = true } },
  },

  menu = { file = "tick", loud = 0.35 },

  -- Music: slow, soft piano with long silences (Hans, 2026-12-24). A scene names its own piece (the
  -- "music" step in data/cutscenes.lua). On the farm, one plays now and then: first = seconds of quiet
  -- before the first one, gap = between plays (shortest, longest).
  music = { loud = 0.6, farm = { file = "first_light", first = { 60, 120 }, gap = { 240, 480 } } },
}
