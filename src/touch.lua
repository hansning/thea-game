-- src/touch.lua: playing with fingers on a phone or tablet.
--
-- Only switches on for phones and tablets (or with F2 on a PC to test it).
-- The R36 Max never turns it on, so nothing here runs there.
--
-- What a finger does:
--   tap a button       = that button (the buttons are in data/touch.lua)
--   tap the ground     = walk next to that spot, turn to it and press A
--   tap an animal or a person = walk up to them and press A
--   touch and hold     = go to where the finger is. Close to Thea she walks; the
--                        further away and the longer it's held, the more she runs
--                        (running costs a little energy)
-- main.lua decides what a tap in the game means (it knows the farm); this
-- file keeps track of fingers, the walk, the buttons and the little glow.

local input = require("src.input")
local screen = require("src.screen")
local palette = require("data.palette")
local buttons = require("data.touch")

local touch = { on = false, test = false, run = 0 }   -- run: 0 = walk, 1 = run flat out
local held          -- the finger that's down on the game picture, if any
local destination   -- where Thea is walking to: { x, y, onArrive }
local previousPosition
local flash         -- the glowing spot: { points = {...} in world pixels, t = time left }

function touch.init()
  local os = love.system.getOS()
  touch.on = os == "Android" or os == "iOS"
end

function touch.enable()
  touch.on = true
end

function touch.enableTest()
  touch.on, touch.test = true, true
end

---------------------------------------------------------------------------
-- Walking to a tapped spot
---------------------------------------------------------------------------

function touch.cancelWalk()
  destination, previousPosition = nil, nil
  touch.walkX, touch.walkY = nil, nil
  touch.run = 0
end

-- Walk to a world point; run = how much of a run (0 to 1). onArrive(), if given, is called once she
-- gets there or can't get any closer.
function touch.walkTo(x, y, run, onArrive)
  destination = { x = x, y = y, onArrive = onArrive }
  previousPosition = nil
  touch.run = run or 0
end

-- How much of a run a held finger asks for. distance = from Thea to the finger
-- on the 720x720 picture, time = seconds held. Far away is a run at once; nearer,
-- it builds up the longer the finger stays; right beside her is always a walk.
function touch.runFor(distance, time)
  local far = (distance - buttons.walkWithin) / (buttons.runBeyond - buttons.walkWithin)
  far = math.max(0, math.min(1, far))
  local long = math.max(0, math.min(1, (time - buttons.holdTime) / buttons.runBuildTime))
  return math.min(1, far * (1 + buttons.runBuild * long))
end

-- Before the game's update: work out which way on the grid leads to the spot.
-- main.lua walks her that way (touch.walkX, touch.walkY; nil = not walking).
function touch.beforeUpdate(x, y, canWalk)
  touch.walkX, touch.walkY = nil, nil
  if not destination then return end
  if not canWalk then touch.cancelWalk(); return end

  local dx, dy = destination.x - x, destination.y - y
  if math.sqrt(dx * dx + dy * dy) <= 5 then touch.arrive(); return end

  previousPosition = { x = x, y = y }
  local wx = dx < -4 and -1 or dx > 4 and 1 or 0
  local wy = dy < -4 and -1 or dy > 4 and 1 or 0
  if wx ~= 0 and wy ~= 0 then wx, wy = wx * math.sqrt(0.5), wy * math.sqrt(0.5) end  -- no faster on a slant
  touch.walkX, touch.walkY = wx, wy
end

-- She's there (or stuck): stop, and do what the tap asked for.
function touch.arrive()
  local onArrive = destination and destination.onArrive
  touch.cancelWalk()
  if onArrive then onArrive() end
end

function touch.afterUpdate(x, y)
  if not destination or not previousPosition then return end
  if x == previousPosition.x and y == previousPosition.y then
    touch.arrive()          -- something's in the way: act from here if it's in reach
  elseif math.sqrt((destination.x - x) ^ 2 + (destination.y - y) ^ 2) <= 5 then
    touch.arrive()
  end
  previousPosition = nil
end

---------------------------------------------------------------------------
-- The glow on a tapped spot
---------------------------------------------------------------------------

-- points: corners of a tile, or one point (an animal's feet), in world pixels
function touch.flashAt(points)
  flash = { points = points, t = buttons.flashTime }
end

---------------------------------------------------------------------------
-- The buttons
---------------------------------------------------------------------------

local function buttonsFor(menuOpen)
  return menuOpen and buttons.menu or buttons.game
end

-- Where each corner group goes: the spare bar beside the game when there is
-- one (a phone held sideways), otherwise the window's own corner, over the game.
local function groupAreas()
  local a = screen.area      -- the safe part of the window (clear of a phone's notch)
  -- the spare room each side of the middle square, where the HUD and menus are
  local squareX, squareW = screen.squareInWindow()
  local leftW = squareX - a.x
  local rightW = a.x + a.w - (squareX + squareW)
  local m = buttons.margin
  local areas = {}
  if leftW >= 40 and rightW >= 40 then
    areas.left = { x = a.x + m, w = leftW - 2 * m }
    areas.right = { x = a.x + a.w - rightW + m, w = rightW - 2 * m }
  else
    areas.left = { x = a.x + m, w = a.w / 2 - 2 * m }
    areas.right = { x = a.x + a.w / 2 + m, w = a.w / 2 - 2 * m }
  end
  areas.top, areas.bottom = a.y + m, a.y + a.h - m
  return areas
end

function touch.layout(menuOpen)
  if not touch.on then return {} end
  local specs = buttonsFor(menuOpen)
  local areas = groupAreas()
  local gap = buttons.gap

  -- Group the buttons by corner, and find each column's width and each row's
  -- height (a big button makes its column and row bigger).
  local groups = {}
  for _, spec in ipairs(specs) do
    local g = groups[spec.corner]
    if not g then g = { specs = {}, colW = {}, rowH = {} }; groups[spec.corner] = g end
    local size = spec.big and buttons.bigSize or buttons.buttonSize
    table.insert(g.specs, spec)
    g.colW[spec.col] = math.max(g.colW[spec.col] or 0, size)
    g.rowH[spec.row] = math.max(g.rowH[spec.row] or 0, size)
  end

  local result = {}
  for corner, g in pairs(groups) do
    local isLeft = corner:sub(1, 4) == "left"
    local isBottom = corner:sub(-6) == "Bottom"
    local area = isLeft and areas.left or areas.right

    -- where each column and row starts, counting from the corner
    local colAt, rowAt, total = {}, {}, 0
    for c = 0, 9 do
      if g.colW[c] then colAt[c] = total; total = total + g.colW[c] + gap end
    end
    local width = total - gap
    total = 0
    for r = 0, 9 do
      if g.rowH[r] then rowAt[r] = total; total = total + g.rowH[r] + gap end
    end
    -- shrink the group if the bar is narrower than it (small phones)
    local s = math.min(1, area.w / width)

    for _, spec in ipairs(g.specs) do
      local size = (spec.big and buttons.bigSize or buttons.buttonSize) * s
      local cellW, cellH = g.colW[spec.col] * s, g.rowH[spec.row] * s
      local fromSide = colAt[spec.col] * s + (cellW - size) / 2
      local fromEdge = rowAt[spec.row] * s + (cellH - size) / 2
      local bx = isLeft and area.x + fromSide or area.x + area.w - fromSide - size
      local by = isBottom and areas.bottom - fromEdge - size or areas.top + fromEdge
      result[#result + 1] = { label = spec.label, job = spec.job, big = spec.big,
                              x = bx, y = by, size = size }
    end
  end
  return result
end

local function buttonAt(x, y, menuOpen)
  for _, button in ipairs(touch.layout(menuOpen)) do
    if x >= button.x and x < button.x + button.size
        and y >= button.y and y < button.y + button.size then
      return button
    end
  end
end

---------------------------------------------------------------------------
-- Fingers
---------------------------------------------------------------------------

-- A finger went down. Buttons act at once. In a menu (or the title) a tap
-- on the picture acts at once too; in the game we wait to see if it's a
-- quick tap or a hold.
function touch.pressed(id, x, y, menuOpen, onTap)
  local button = buttonAt(x, y, menuOpen)
  if button then
    touch.cancelWalk()
    input.press(button.job)
    return true
  end
  local logicalX, logicalY = screen.toLogical(x, y)
  if not logicalX then return false end
  if menuOpen then
    if onTap then onTap(logicalX, logicalY) end
    return false
  end
  held = { id = id, x = x, y = y, t = 0, holding = false }
  return false
end

-- Every frame: a finger held long enough stops being a tap, and Thea heads for
-- wherever it is now. onHold(logicalX, logicalY, first, seconds held) steers her.
function touch.update(dt, onHold)
  if flash then
    flash.t = flash.t - dt
    if flash.t <= 0 then flash = nil end
  end
  if not held then return end
  held.t = held.t + dt
  if held.t >= buttons.holdTime and onHold then
    local logicalX, logicalY = screen.toLogical(held.x, held.y)
    if logicalX then onHold(logicalX, logicalY, not held.holding, held.t) end
    held.holding = true
  end
end

function touch.moved(id, x, y)
  if held and held.id == id then held.x, held.y = x, y end
end

-- A finger came up. If it was quick, it was a tap.
function touch.released(id, onTap)
  if not held or held.id ~= id then return end
  local finger = held
  held = nil
  if finger.holding then return end      -- she carries on to the last spot
  local logicalX, logicalY = screen.toLogical(finger.x, finger.y)
  if logicalX and onTap then onTap(logicalX, logicalY) end
end

-- Testing on a PC (F2): the mouse acts as one finger
function touch.mousepressed(x, y, menuOpen, onTap)
  if touch.test then return touch.pressed("mouse", x, y, menuOpen, onTap) end
end

---------------------------------------------------------------------------
-- Drawing (in real window pixels, after the game picture)
---------------------------------------------------------------------------

-- toLogical(worldX, worldY) -> logical screen point, from main.lua
function touch.drawFlash(toLogical)
  if not flash then return end
  local a = math.min(1, flash.t / buttons.flashTime * 1.5)
  local pts = {}
  for _, p in ipairs(flash.points) do
    local lx, ly = toLogical(p[1], p[2])
    pts[#pts + 1] = screen.x + lx * screen.scale
    pts[#pts + 1] = screen.y + ly * screen.scale
  end
  love.graphics.setLineWidth(math.max(2, 2 * screen.scale))
  if #pts >= 6 then
    love.graphics.setColor(palette.get("wheat_light", 0.35 * a))
    love.graphics.polygon("fill", pts)
    love.graphics.setColor(palette.get("wheat_light", a))
    love.graphics.polygon("line", pts)
  else
    -- an animal or a person: a ring round their feet
    love.graphics.setColor(palette.get("wheat_light", a))
    local r = 14 * screen.scale * (1.4 - 0.4 * a)
    love.graphics.ellipse("line", pts[1], pts[2], r, r / 2)
  end
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1)
end

function touch.draw(menuOpen, font)
  if not touch.on then return end
  local fighting = not menuOpen and require("src.encounter").active
  for _, button in ipairs(touch.layout(menuOpen)) do
    local r = button.size / 2
    local cx, cy = button.x + r, button.y + r
    love.graphics.setColor(palette.get("cream", 0.85))
    love.graphics.circle("fill", cx, cy, r)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.setLineWidth(button.big and 3 or 2)
    love.graphics.circle("line", cx, cy, r)
    love.graphics.setFont(font)
    local label = button.label
    if fighting then
      if button.job=="prevTool" then label="L" elseif button.job=="nextTool" then label="R" end
    end
    love.graphics.printf(label, button.x, cy - font:getHeight() / 2, button.size, "center")
  end
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1)
end

return touch
