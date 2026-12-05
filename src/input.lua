-- src/input.lua: one place that reads buttons.
-- The handheld uses a gamepad (D-pad, left stick, A, Select).
-- The keyboard is only for testing on a PC or in a browser:
--   arrow keys (or WASD) = move, Z or Space = A, X = B, C = X, V = Y,
--   Q and E = L and R, M = Start, F1 or Tab = Select.

local input = {}

local DEADZONE = 0.3      -- ignore small stick wobbles
local pressed = {}        -- buttons pressed this frame, e.g. pressed.a = true

-- Returns the direction Thea should move, as dx, dy between -1 and 1.
function input.getMove()
  local dx, dy = 0, 0

  -- PC keyboard
  if love.keyboard.isDown("left", "a") then dx = dx - 1 end
  if love.keyboard.isDown("right", "d") then dx = dx + 1 end
  if love.keyboard.isDown("up", "w") then dy = dy - 1 end
  if love.keyboard.isDown("down", "s") then dy = dy + 1 end

  -- Every connected gamepad (on the R36 Max this is the built-in controls)
  for _, pad in ipairs(love.joystick.getJoysticks()) do
    if pad:isGamepad() then
      if pad:isGamepadDown("dpleft") then dx = dx - 1 end
      if pad:isGamepadDown("dpright") then dx = dx + 1 end
      if pad:isGamepadDown("dpup") then dy = dy - 1 end
      if pad:isGamepadDown("dpdown") then dy = dy + 1 end
      local sx = pad:getGamepadAxis("leftx")
      local sy = pad:getGamepadAxis("lefty")
      if math.abs(sx) > DEADZONE then dx = dx + sx end
      if math.abs(sy) > DEADZONE then dy = dy + sy end
    end
  end

  -- Keep diagonal movement from being faster than straight movement
  local len = math.sqrt(dx * dx + dy * dy)
  if len > 1 then dx, dy = dx / len, dy / len end
  return dx, dy
end

-- True only on the frame the button was first pressed.
function input.wasPressed(button)
  return pressed[button] == true
end

-- Call once at the end of every update so presses only count once.
function input.endFrame()
  pressed = {}
end

-- These are called from main.lua when LÖVE reports a press.
function input.keypressed(key)
  if key == "z" or key == "space" or key == "return" then pressed.a = true end
  if key == "x" then pressed.b = true end
  if key == "q" then pressed.l = true end
  if key == "e" then pressed.r = true end
  if key == "c" then pressed.x = true end
  if key == "v" then pressed.y = true end
  if key == "m" then pressed.start = true end
  if key == "f1" or key == "tab" then pressed.select = true end
  -- up and down also count as presses, for moving through menus
  if key == "up" or key == "w" then pressed.up = true end
  if key == "down" or key == "s" then pressed.down = true end
  if key == "left" or key == "a" then pressed.left = true end
  if key == "right" or key == "d" then pressed.right = true end
end

function input.gamepadpressed(button)
  if button == "a" then pressed.a = true end
  if button == "b" then pressed.b = true end
  if button == "leftshoulder" then pressed.l = true end
  if button == "rightshoulder" then pressed.r = true end
  if button == "x" then pressed.x = true end
  if button == "y" then pressed.y = true end
  if button == "start" then pressed.start = true end
  if button == "back" then pressed.select = true end   -- "back" is the Select button
  if button == "dpup" then pressed.up = true end
  if button == "dpdown" then pressed.down = true end
  if button == "dpleft" then pressed.left = true end
  if button == "dpright" then pressed.right = true end
end

return input
