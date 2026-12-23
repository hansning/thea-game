-- src/input.lua: one place that reads buttons.
--
-- The rest of the game asks for jobs ("use", "menu", "back"), never for
-- buttons. data/controls.lua says which gamepad buttons and keyboard keys do
-- each job. The handheld uses its gamepad; the keyboard is only for testing
-- on a PC or in a browser. Keeping buttons out of the game code means other
-- controls (remapping, touch buttons) only need changes here.

local controls = require("data.controls")

local input = {}

local DEADZONE = 0.3      -- ignore small stick wobbles
-- How far the stick is pushed sets how fast she goes (1 = all the way over):
local STICK_WALK = 0.65   -- from here on she walks at her full walking speed
local STICK_RUN = 0.92    -- from here on she runs flat out (many sticks never quite reach 1)
local padDown = {}        -- gamepad buttons pressed this frame, e.g. padDown.a = true
local keyDown = {}        -- keyboard keys pressed this frame
local virtualDown

-- Look up a job, and complain loudly about a typo instead of ignoring it
local function job(action)
  local c = controls[action]
  if not c then error("input: no control called '" .. tostring(action) .. "' in data/controls.lua") end
  return c
end

-- Is a job's button being held down right now?
local function isDown(action)
  local c = job(action)
  if love.keyboard.isDown(unpack(c.keys)) then return true end
  if #c.pad > 0 then
    for _, pad in ipairs(love.joystick.getJoysticks()) do
      if pad:isGamepad() and pad:isGamepadDown(unpack(c.pad)) then return true end
    end
  end
  return false
end

-- The left stick pushed furthest over, on any gamepad: its x and y, and how
-- far it's pushed (0 to 1)
local function readStick()
  local bestX, bestY, bestPush = 0, 0, 0
  for _, pad in ipairs(love.joystick.getJoysticks()) do
    if pad:isGamepad() then
      local sx, sy = pad:getGamepadAxis("leftx"), pad:getGamepadAxis("lefty")
      if math.abs(sx) <= DEADZONE then sx = 0 end
      if math.abs(sy) <= DEADZONE then sy = 0 end
      local push = math.min(1, math.sqrt(sx * sx + sy * sy))
      if push > bestPush then bestX, bestY, bestPush = sx, sy, push end
    end
  end
  return bestX, bestY, bestPush
end

-- Which way the D-pad or stick points on SCREEN, as dx, dy between -1 and 1
-- (up is -y). iso.walkDirection turns it into a direction on the grid.
-- A length of 1 is full walking speed; input.getRun says how much faster to go.
function input.getMove()
  local dx, dy = 0, 0
  if input.isDown("left") then dx = dx - 1 end
  if input.isDown("right") then dx = dx + 1 end
  if input.isDown("up") then dy = dy - 1 end
  if input.isDown("down") then dy = dy + 1 end

  local sx, sy = readStick()
  dx, dy = dx + sx / STICK_WALK, dy + sy / STICK_WALK

  -- Keep diagonal movement from being faster than straight movement
  local len = math.sqrt(dx * dx + dy * dy)
  if len > 1 then dx, dy = dx / len, dy / len end
  return dx, dy
end

-- How much of a run is asked for: 0 = walk, 1 = run flat out. The stick does it
-- by how far it's pushed. The D-pad and keyboard can't, so they have a run button.
function input.getRun()
  if input.isDown("run") then return 1 end
  local _, _, push = readStick()
  return math.max(0, math.min(1, (push - STICK_WALK) / (STICK_RUN - STICK_WALK)))
end

-- True only on the frame a job's button was first pressed.
local function wasPressed(action)
  local c = job(action)
  for _, b in ipairs(c.pad) do if padDown[b] then return true end end
  for _, k in ipairs(c.keys) do if keyDown[k] then return true end end
  return false
end

input.isDown, input.wasPressed = isDown, wasPressed

local function isDownWithVirtual(action)
  if virtualDown[action] then return true end
  return isDown(action)
end

local function wasPressedWithVirtual(action)
  if virtualDown[action] then return true end
  return wasPressed(action)
end

-- Press a job for the next update, as if its control had been tapped.
function input.press(action)
  job(action)
  virtualDown = virtualDown or {}
  virtualDown[action] = true
  input.isDown, input.wasPressed = isDownWithVirtual, wasPressedWithVirtual
end

-- Call once at the end of every update so presses only count once.
function input.endFrame()
  padDown, keyDown = {}, {}
  if virtualDown then
    virtualDown = nil
    input.isDown, input.wasPressed = isDown, wasPressed
  end
end

-- These are called from main.lua when LÖVE reports a press.
function input.keypressed(key, typing)
  -- The text event owns printable keys while naming, including WASD, X and Z.
  if typing and (#key==1 or key=="space") then return end
  keyDown[key] = true
end

function input.gamepadpressed(button)
  padDown[button] = true
end

-- L2 and R2 report how far they're squeezed (0 to 1), not presses. Past
-- halfway counts as one press; they must be let go before the next one.
local squeezed = {}
function input.gamepadaxis(axis, value)
  if axis ~= "triggerleft" and axis ~= "triggerright" then return end
  if value > 0.5 and not squeezed[axis] then
    squeezed[axis], padDown[axis] = true, true
  elseif value < 0.3 then
    squeezed[axis] = nil
  end
end

return input
