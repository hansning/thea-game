-- src/house_rooms.lua: the farmhouse's painted rooms (Hans, 2026-12-22).
-- The parts are one tile wide (data/painted.lua "base.house_rooms", made by
-- tools/build_farmhouse_rooms.py from Hans's flat Gemini panels) and are put
-- together here from the house plan (data/farmhouse.lua), so a room can be
-- moved or added without painting anything again. If the pictures aren't
-- loaded, src/world_draw.lua draws its plain boxes instead.

local iso = require("src.iso")
local map = require("src.map")
local sprites = require("src.sprites")
local palette = require("data.palette")

local rooms = {}
local T = map.TILE

-- Which walls show old, cracked plaster until the house is mended: tiles
-- counted from the back corner, along the back wall and down the left one
local CRACKED = {
  house    = { back = { [5] = true }, left = { [2] = true } },
  house_up = { back = { [5] = true }, left = { [4] = true } },
}

-- The floor under a tile: lino in the kitchen and bathroom, boards everywhere
-- else. The floor runs on under the thin walls, so a wall tile takes the
-- floor of the room beside it. nil = not a farmhouse room.
local LINO = { j = true, K = true, u = true, i = true, ["{"] = true, ["}"] = true, ["|"] = true, ['"'] = true }
function rooms.floor(col, row, ch)
  if ch == "E" or ch == "n" then return nil end
  local region = map.regionOfRow(row)
  local r = CRACKED[region] and map.rooms[region]
  if not r then return nil end
  if ch == "W" then
    local left, top = r.x / T + 1, r.y / T + 1
    ch = map.letter(math.max(left + 1, math.min(left + r.w / T - 2, col)),
                    math.max(top + 1, math.min(top + r.h / T - 2, row)))
  end
  return LINO[ch] and "house_lino" or "house_boards"
end

-- Is this one of the farmhouse's storeys?
function rooms.has(region) return CRACKED[region] ~= nil end

-- Draw a part on the tile whose back corner is at world point (x, y);
-- false if the pictures aren't loaded.
function rooms.part(pose, x, y)
  local sx, sy = iso.point(x, y)
  love.graphics.setColor(1, 1, 1)
  return sprites.drawPainted("base.house_rooms", pose, 0, sx, sy)
end

-- One tile of wall. b = its strip (map.wallStrips), windows = the room's
-- windows (world_draw roomWindows), dark = how dark it is outside (0 to 1).
function rooms.wall(region, col, row, b, windows, dark)
  local cracked = CRACKED[region]
  if not cracked or b.inner then return false end
  local x, y = (col - 1) * T, (row - 1) * T
  if b[2] == 18 then return rooms.part("low_front", x, y) end
  if b[1] == 18 then return rooms.part("low_side", x, y) end
  local r = map.rooms[region]
  local side = b[4] == 6 and "back" or "left"
  local n = side == "back" and col - r.x / T or row - r.y / T      -- counted from the corner
  local pose, window = n == 1 and "corner" or cracked[side][n] and "cracked" or "plain", nil
  local along = side == "back" and x + 12 or y + 12
  for _, w in ipairs(windows) do
    if w.side == side and along > w.from and along < w.to then window, pose = w, "window" end
  end
  if not rooms.part(side .. "_" .. pose, x, y) then return false end
  if window and dark > 0.05 then             -- the glass goes dusk blue at night
    local function glass(a, up)
      local sx, sy
      if side == "back" then sx, sy = iso.point(a, window.at) else sx, sy = iso.point(window.at, a) end
      return sx, sy - up
    end
    local ax, ay = glass(along - 4, 10)
    local bx, by = glass(along + 4, 10)
    local cx, cy = glass(along + 4, 27)
    local dx, dy = glass(along - 4, 27)
    love.graphics.setColor(palette.get("lake_dark", 1.5 * dark))
    love.graphics.polygon("fill", ax, ay, bx, by, cx, cy, dx, dy)
  end
  return true
end

-- The fireplace, with a small fire flickering in it. back = it stands
-- against the back wall, not the left one (the same painting, turned round)
function rooms.fireplace(x, y, back)
  if back then y = y - 12 end                 -- right up to the thin wall
  if not rooms.part(back and "fireplace_back" or "fireplace", x, y) then return false end
  local lean = math.floor(love.timer.getTime() * 8) % 2 * 2
  local fx, fy = iso.point(back and x + 24 or x + 13, back and y + 13 or y + 24)
  fx, fy = fx + (back and -2 or 2), fy - 7    -- (the middle of the painted opening)
  love.graphics.setColor(palette.get("pumpkin"))
  love.graphics.polygon("fill", fx - 3, fy - 4, fx + 4, fy - 1, fx + lean, fy - 11)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.polygon("fill", fx - 1, fy - 3, fx + 2, fy - 2, fx + lean / 2, fy - 7)
  return true
end

return rooms
