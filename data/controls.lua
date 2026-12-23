-- data/controls.lua: which button does which job.
--
-- The game never asks "was X pressed?". It asks for a job, like "menu", and
-- this table says which buttons do that job. To change the controls (or,
-- one day, let players remap them), change only this table.
--
-- pad  = gamepad buttons, by SDL's names (on the R36 Max these are the
--        built-in controls). "a" is the bottom face button, "back" is Select,
--        "leftshoulder" / "rightshoulder" are L1 / R1.
--        "triggerleft" / "triggerright" are L2 / R2. These only work for
--        single presses (input.wasPressed), not for holding down.
-- keys = keyboard keys, for testing on a PC or in the browser.
--
-- One button can do different jobs in different places: B sweeps on the farm
-- and closes menus. That's fine, because only one place listens at a time.

return {
  -- on the farm
  use      = { pad = { "a" },             keys = { "z", "space", "return" } },
  sweep    = { pad = { "b" },             keys = { "x" } },
  menu     = { pad = { "x" },             keys = { "c" } },   -- the backpack
  sink     = { pad = { "x" },             keys = { "c" } },   -- soaking: hold it to sink to her nose
  run      = { pad = { "y" },             keys = { "lshift", "rshift" } },
  speed    = { pad = { "triggerright" },  keys = { "v" } },   -- world time speed
  prevTool = { pad = { "leftshoulder" },  keys = { "q" } },
  nextTool = { pad = { "rightshoulder" }, keys = { "e" } },
  journal  = { pad = { "start" },         keys = { "m", "j" } },   -- the journal (calendar inside)
  minimap  = { pad = { "rightstick" },    keys = { "n" } },   -- show or hide the little map (click the right stick)
  zoom     = { pad = { "triggerleft" },   keys = { "o" } },   -- step back for a wider view, or come close again (L2)
  fps      = { pad = {},                  keys = { "f1", "tab" } }, -- speed tests are keyboard-only
  pause    = { pad = { "back" },          keys = { "escape" } },
  touchTest = { pad = {},                 keys = { "f2" } },
  sprites  = { pad = { "leftstick" },     keys = { "f3" } },   -- testing mode: the sprite browser (click the left stick)

  -- typing companion names
  nameDone = { pad = {}, keys = { "return", "kpenter" } },
  nameErase = { pad = {}, keys = { "backspace" } },

  -- in menus
  confirm  = { pad = { "a" },             keys = { "z", "space", "return" } },
  back     = { pad = { "b" },             keys = { "x" } },
  prevPage = { pad = { "leftshoulder" },  keys = { "q" } },
  nextPage = { pad = { "rightshoulder" }, keys = { "e" } },
  newFarm  = { pad = { "y" },             keys = { "v" } },   -- on the journal's calendar page

  -- moving (walking, and moving through menus)
  up       = { pad = { "dpup" },          keys = { "up", "w" } },
  down     = { pad = { "dpdown" },        keys = { "down", "s" } },
  left     = { pad = { "dpleft" },        keys = { "left", "a" } },
  right    = { pad = { "dpright" },       keys = { "right", "d" } },
}
