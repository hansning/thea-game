-- conf.lua: LÖVE reads this before the game starts.
-- It sets up the window and turns off parts of LÖVE we don't use,
-- which saves memory on the R36 Max (only 1 GB of RAM).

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
