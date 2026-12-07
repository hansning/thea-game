-- tools/art_stress/conf.lua: settings for the painterly art stress test.
-- This is a separate little LÖVE program, not part of the game.
function love.conf(t)
  t.identity = "thea_art_stress"   -- its own save folder (results.txt and test pictures go there)
  t.version = "11.4"
  t.window.title = "Thea art stress test"
  t.window.width = 720
  t.window.height = 720
  -- vsync off, so the numbers show how much spare speed there is above 60 fps
  -- (with vsync on, everything fast enough would just say 60).
  t.window.vsync = 0
  t.modules.physics = false
  t.modules.video = false
end
