-- conf.lua: LÖVE reads this before the game starts.
-- It sets up the window and turns off parts of LÖVE we don't use,
-- which saves memory on the R36 Max (only 1 GB of RAM).

function love.conf(t)
  t.identity = "thea"          -- name of the save folder (not used yet)
  t.version = "11.5"           -- the LÖVE version this game is written for

  t.window.title = "Thea"
  t.window.width = 720         -- the R36 Max screen is 720x720
  t.window.height = 720
  t.window.vsync = 1           -- cap at the screen's refresh rate (about 60 fps)

  -- Modules we don't need yet. Turning them off makes start-up lighter.
  t.modules.physics = false
  t.modules.video = false
  t.modules.audio = false
  t.modules.sound = false
end
