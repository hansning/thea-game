-- src/cave.lua: draws the caves (data/places.lua "cave = true"): their rock
-- walls, their mouth seen from outside, and the dark with its pools of light.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local places = require("data.places")
local day = require("src.day")
local player = require("src.player")
local spring = require("src.hot_spring")

local cave = {}
local T = map.TILE

-- Is this tile of the cave open (not rock)?
local function open(here, col, row)
  return col >= 1 and col <= here.cols and row >= here.first and row <= here.last and map.letter(col, row) ~= "X"
end

-- One tile of rock ("X"), added to the list of standing things.
-- Outside, only the mouth is drawn, once, for all the X tiles round it.
-- Inside: tall rock behind the floor, and low boulders in front of it, so the
-- front walls never hide Thea.
function cave.rock(here, col, row, add)
  local wx, wy = (col - 0.5) * T, (row - 0.5) * T
  if not here.cave then
    local mouth = places.places[here.place].mouth
    local byMouth = mouth and math.abs(col - mouth[1]) <= 1 and math.abs(row - here.first - mouth[2] + 1) <= 2
    if not byMouth then                   -- the hot spring's rim, or a crag
      if spring.covers(col, row) then spring.draw(here, col, row, add); return end
      local n = (col * 73856093 + row * 19349663) % 1000
      local sx, sy = iso.point(wx, wy)
      sy = sy - iso.liftAt(wx, wy)
      -- (neighbours a few tiles apart never get the same one)
      local shape = (math.floor(col / 3) + 2 * math.floor((row - here.first) / 3)) % 4 + 1
      add(wx, wy, function()
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted("base.cave", "crag" .. shape, 0, sx, sy + 7, n % 2 == 0, 0.72 + n % 5 * 0.06)
      end)
      return
    end
    if col == mouth[1] and row == here.first + mouth[2] - 2 then      -- (the X just behind it)
      local sx, sy = iso.point(wx, wy + T)
      sy = sy - iso.liftAt(wx, wy + T)
      add(wx, wy, function()
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted("base.cave", "mouth", 0, sx, sy + 6)
      end)
    end
    return
  end
  local n = (col * 73856093 + row * 19349663) % 1000
  local sx, sy = iso.point(wx, wy)
  local behind = open(here, col + 1, row) or open(here, col, row + 1) or open(here, col + 1, row + 1)
  local front = open(here, col - 1, row) or open(here, col, row - 1) or open(here, col - 1, row - 1)
  -- (nothing in front of the way out, so it looks open)
  if front and (map.letter(col, row - 1) == "E" or map.letter(col - 1, row - 1) == "E") then return end
  if front then
    add(wx, wy, function()
      love.graphics.setColor(0.55, 0.55, 0.6)
      local pose = ({ "ledge", "mossy", "pale", "ledge", "boulder" })[(col * 2 + row * 3) % 5 + 1]
      sprites.drawPainted("base.rocks", pose, 0, sx + n % 5 - 2, sy + 8, n % 2 == 0, 0.86 + n % 4 * 0.08)
    end)
  elseif behind then
    add(wx, wy, function()
      love.graphics.setColor(1, 1, 1)
      sprites.drawPainted("base.cave", "wall" .. (col + row * 2) % 4 + 1, 0, sx, sy + 7, n % 2 == 0, 0.56 + n % 5 * 0.04)
    end)
  end
end

-- The dark over the whole view, then the lights on top: daylight fades with
-- the evening, and the pools glow a little all the time.
function cave.draw(here, ctx)
  local w, h = ctx.viewW or ctx.view, ctx.view
  love.graphics.setColor(palette.get("ink", 0.5))
  love.graphics.rectangle("fill", ctx.camX, ctx.camY, w, h)
  local daylight = 1 - math.min(1, day.darkness() * 1.6)
  local pulse = 0.9 + 0.1 * math.sin(love.timer.getTime() * 1.3)
  love.graphics.setBlendMode("add")
  for _, l in ipairs(places.places[here.place].lights or {}) do
    local x, y = iso.point((l[1] - 0.5) * T, (here.first + l[2] - 1.5) * T)
    local size = l[3] / 64                       -- (the picture is 64 wide at normal size)
    if x + l[3] > ctx.camX and x - l[3] < ctx.camX + w and y + l[3] > ctx.camY and y - l[3] < ctx.camY + h then
      love.graphics.setColor(palette.get(l[4], l[5] * (l.day and daylight or pulse)))
      sprites.drawPainted("base.cave_light", "glow", 0, x, y, false, size)
    end
  end
  -- a little light goes with Thea, so she can always see her feet
  local px, py = iso.point(player.x, player.y)
  love.graphics.setColor(palette.get("wheat_light", 0.16))
  sprites.drawPainted("base.cave_light", "glow", 0, px, py - 12, false, 2.2)
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
end

return cave
