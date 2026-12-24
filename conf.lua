-- conf.lua: LÖVE reads this before the game starts.
-- It sets up the window and turns off parts of LÖVE we don't use,
-- which saves memory on the R36 Max (only 1 GB of RAM).

-- LuaJIT turns the parts of the game that run often into fast machine code,
-- and keeps them in a store. The usual store is too small for a game this
-- big: it kept filling up, was thrown away whole and made again, which cost
-- the handheld time all the way through (Hans, 2026-12-24). So: a bigger one,
-- up to about 16 MB. (The browser version has no LuaJIT and skips this.)
if type(jit) == "table" then
  pcall(function() require("jit.opt").start("maxtrace=8000", "maxmcode=16384") end)
end

function love.conf(t)
  t.identity = "thea"          -- name of the save folder (not used yet)
  t.version = "11.4"           -- works in LÖVE 11.4 and 11.5 (the browser version uses 11.4)

  t.window.title = "Thea"
  t.window.width = 720         -- the R36 Max screen is 720x720
  t.window.height = 720
  t.window.vsync = 1           -- cap at the screen's refresh rate (about 60 fps)
  t.window.resizable = true    -- on a PC the window can be resized; src/screen.lua fits the picture

  -- Modules we don't need yet. Turning them off makes start-up lighter.
  -- (Keep audio and sound on: the browser version crashes without them,
  -- and we'll want sound effects soon anyway.)
  t.modules.physics = false
  t.modules.video = false
end
