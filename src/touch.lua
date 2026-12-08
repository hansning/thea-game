local input = require("src.input")
local screen = require("src.screen")
local palette = require("data.palette")
local buttons = require("data.touch")

local touch = { on = false, test = false }
local active = {}
local destination
local previousPosition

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

function touch.cancelWalk()
  destination, previousPosition = nil, nil
end

function touch.walkTo(x, y)
  destination = { x = x, y = y }
  previousPosition = nil
end

function touch.beforeUpdate(x, y, canWalk)
  if not destination then return end
  if not canWalk then touch.cancelWalk(); return end

  local dx, dy = destination.x - x, destination.y - y
  if math.sqrt(dx * dx + dy * dy) <= 5 then touch.cancelWalk(); return end

  previousPosition = { x = x, y = y }
  if dx < -4 then input.press("left") elseif dx > 4 then input.press("right") end
  if dy < -4 then input.press("up") elseif dy > 4 then input.press("down") end
end

function touch.afterUpdate(x, y)
  if not destination or not previousPosition then return end
  if x == previousPosition.x and y == previousPosition.y then
    touch.cancelWalk()
  elseif math.sqrt((destination.x - x) ^ 2 + (destination.y - y) ^ 2) <= 5 then
    touch.cancelWalk()
  end
  previousPosition = nil
end

local function buttonsFor(menuOpen, paused)
  if paused then return buttons.paused end
  return menuOpen and buttons.menu or buttons.game
end

function touch.layout(menuOpen, paused)
  if not touch.on then return {} end
  local specs, result = buttonsFor(menuOpen, paused), {}
  local size, nextIndex = buttons.buttonSize, 1
  for _, bar in ipairs(screen.bars) do
    if bar.w >= size and bar.h >= size and nextIndex <= #specs then
      local cols = math.floor(bar.w / size)
      local rows = math.floor(bar.h / size)
      local count = math.min(cols * rows, #specs - nextIndex + 1)
      local usedCols = math.min(cols, count)
      local usedRows = math.ceil(count / usedCols)
      local left = bar.x + (bar.w - usedCols * size) / 2
      local top = bar.y + (bar.h - usedRows * size) / 2
      for i = 0, count - 1 do
        local col, row = i % usedCols, math.floor(i / usedCols)
        result[#result + 1] = {
          label = specs[nextIndex].label,
          job = specs[nextIndex].job,
          x = left + col * size,
          y = top + row * size,
          size = size,
        }
        nextIndex = nextIndex + 1
      end
    end
  end
  return result
end

local function tap(id, x, y, menuOpen, paused, onTap)
  active[id] = { x = x, y = y }
  for _, button in ipairs(touch.layout(menuOpen, paused)) do
    if x >= button.x and x < button.x + button.size
        and y >= button.y and y < button.y + button.size then
      touch.cancelWalk()
      input.press(button.job)
      return true
    end
  end

  touch.cancelWalk()
  local logicalX, logicalY = screen.toLogical(x, y)
  if logicalX and onTap then onTap(logicalX, logicalY) end
  return false
end

function touch.pressed(id, x, y, menuOpen, paused, onTap)
  return tap(id, x, y, menuOpen, paused, onTap)
end

function touch.mousepressed(x, y, menuOpen, paused, onTap)
  if touch.test then return tap("mouse", x, y, menuOpen, paused, onTap) end
end

function touch.moved(id, x, y)
  if active[id] then active[id] = { x = x, y = y } end
end

function touch.released(id)
  active[id] = nil
end

function touch.draw(menuOpen, paused, font)
  if not touch.on then return end
  for _, button in ipairs(touch.layout(menuOpen, paused)) do
    love.graphics.setColor(palette.get("ink", 0.9))
    love.graphics.rectangle("fill", button.x, button.y, button.size, button.size, 10)
    love.graphics.setColor(palette.get("wheat_light"))
    love.graphics.rectangle("line", button.x, button.y, button.size, button.size, 10)
    love.graphics.setFont(font)
    love.graphics.printf(button.label, button.x + 4,
      button.y + (button.size - font:getHeight()) / 2, button.size - 8, "center")
  end
  love.graphics.setColor(1, 1, 1)
end

return touch
