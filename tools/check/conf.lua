-- Turns LÖVE into a plain Lua runner for the files in tests/ (no window, no sound).
function love.conf(t)
  t.window = nil
  t.modules.window, t.modules.graphics, t.modules.audio, t.modules.sound = false, false, false, false
  t.modules.joystick, t.modules.physics, t.modules.video, t.modules.touch = false, false, false, false
end
