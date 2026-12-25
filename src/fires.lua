-- src/fires.lua: fires that move and warm the room (Hans, 2026-12-22).
--
-- Every fireplace (@) and wood stove (K) indoors gets three things:
--   * flames licking up inside it, drawn with the furniture (fires.hearth,
--     fires.stove), so Thea walks in front of them properly;
--   * a few embers floating up;
--   * a pool of warm light on the floor round it, soft by day and bright at
--     night (fires.glow, drawn last, over the evening's blue wash).
-- It's only a look: nothing in the rules changes.
--
-- Kept cheap for the handheld: one small picture (256 x 128), painted once
-- by the code below, holds every flame frame and the light. After that a fire
-- is a handful of small pictures a frame, all from that one sheet.

local iso = require("src.iso")
local map = require("src.map")
local palette = require("data.palette")

local fires = {}
local T = map.TILE

local FRAMES, FRAME_W, FRAME_H = 8, 32, 40      -- the flame's pictures, in a row
local SPEED = 9                                 -- pictures a second
local LIGHT = 80                                -- the light's picture is this wide and tall
local POOL = 78                                 -- how far the light reaches over the floor (world pixels)

local WALL = 36                                 -- how high it climbs the walls

local sheet, flames, lightQuad, plainQuad

-- How far inside the flame this spot is: 0 = outside, 1 = its bright heart.
-- Three tongues sway round each other; turn = how far round the loop (0 to 1),
-- so the last frame runs smoothly into the first.
local TONGUES = {      -- where it stands, how wide, how tall, its own beat
  { x = 0.50, w = 0.27, h = 0.80, beat = 0.00 },
  { x = 0.29, w = 0.17, h = 0.50, beat = 0.35 },
  { x = 0.72, w = 0.17, h = 0.58, beat = 0.70 },
}
local function heat(u, up, turn)
  local most = 0
  for _, t in ipairs(TONGUES) do
    local round = (turn + t.beat) * math.pi * 2
    local tall = t.h * (1 + 0.20 * math.sin(round))
    local v = up / tall
    if v < 1 then
      local middle = t.x + 0.13 * v * math.sin(round + v * 3)
      local half = t.w * math.min(1, 0.65 + v * 1.6) * (1 - v) ^ 0.7     -- a teardrop
      local d = 1 - math.abs(u - middle) / half
      most = math.max(most, d * (1 - 0.45 * v))
    end
  end
  return most
end

-- Paint the sheet (once, the first time a fire is seen)
local function load()
  if sheet then return end
  local data = love.image.newImageData(256, 128)
  local shades = {}
  for i, name in ipairs({ "pumpkin", "carrot", "wheat", "wheat_light" }) do shades[i] = { palette.get(name) } end
  for f = 0, FRAMES - 1 do
    for y = 0, FRAME_H - 1 do
      for x = 0, FRAME_W - 1 do
        local h = heat((x + 0.5) / FRAME_W, (FRAME_H - y - 0.5) / FRAME_H, f / FRAMES)
        if h > 0 then
          -- outside to heart: pumpkin, carrot, wheat, pale wheat, blended softly
          local s = math.min(2.999, h * 4)
          local a, b, k = shades[math.floor(s) + 1], shades[math.floor(s) + 2], s % 1
          data:setPixel(f * FRAME_W + x, y, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k,
            a[3] + (b[3] - a[3]) * k, math.min(1, h * 5))
        end
      end
    end
  end
  for y = 0, LIGHT - 1 do                       -- the light: white, fading to nothing at its rim
    for x = 0, LIGHT - 1 do
      local dx, dy = (x + 0.5) / LIGHT * 2 - 1, (y + 0.5) / LIGHT * 2 - 1
      local near = math.max(0, 1 - math.sqrt(dx * dx + dy * dy))
      data:setPixel(x, FRAME_H + 4 + y, 1, 1, 1, near * near * (3 - 2 * near))
    end
  end
  for y = 0, 7 do for x = 0, 7 do data:setPixel(100 + x, 60 + y, 1, 1, 1, 1) end end      -- plain white
  sheet = love.graphics.newImage(data)
  sheet:setFilter("linear", "linear")
  flames = {}
  for f = 0, FRAMES - 1 do
    flames[f + 1] = love.graphics.newQuad(f * FRAME_W, 0, FRAME_W, FRAME_H, 256, 128)
  end
  lightQuad = love.graphics.newQuad(0, FRAME_H + 4, LIGHT, LIGHT, 256, 128)
  plainQuad = love.graphics.newQuad(102, 62, 4, 4, 256, 128)
end

-- One flame: the middle of its foot at screen point (x, y), w by h screen
-- units. lean = the slope of the wall it burns against (0.5 = a back wall,
-- -0.5 = a left one). own = any number, so two fires don't flicker in step.
local function flame(x, y, w, h, lean, own)
  local n = math.floor(love.timer.getTime() * SPEED + own) % FRAMES + 1
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sheet, flames[n], x, y, 0, w / FRAME_W, h / FRAME_H, FRAME_W / 2, FRAME_H, 0, lean * w / FRAME_W * FRAME_H / h)
end

-- A fireplace's fire: (x, y) = the middle of the painted opening's floor
function fires.hearth(x, y, back)
  load()
  local lean, own = back and 0.5 or -0.5, x * 0.37 + y * 0.11
  flame(x, y, 10, 11, lean, own)
  -- embers: each floats up from the flames and fades, over and over
  local now = love.timer.getTime()
  for i = 1, 3 do
    local age = (now * 0.45 + i / 3 + own) % 1
    local r, g, b = palette.get("carrot")
    love.graphics.setColor(r, g, b, (1 - age) * 0.9)
    love.graphics.draw(sheet, plainQuad, x + math.sin(now * 2 + i * 2.1) * 2.5, y - 4 - age * 9, 0, 0.2, 0.2, 2, 2)
  end
  love.graphics.setColor(1, 1, 1)
end

-- The wood stove's fire, seen through the little door of its firebox:
-- (x, y) = the stove picture's anchor (its lowest point); flip = it's mirrored
function fires.stove(x, y, flip)
  load()
  local side = flip and -1 or 1
  -- the foot of the door: at the stone-hearth end of the front, away from the
  -- wooden cabinets beside it (Hans 2026-12-23: "it'd burn down the cabinet")
  local dx, dy = x - 2.6 * side, y - 12.6
  love.graphics.setColor(palette.get("barn_dark"))
  love.graphics.draw(sheet, plainQuad, dx, dy, 0, 3.4 / 4, 4 / 4, 2, 4, 0, 0.5 * side * 3.4 / 4)
  flame(dx, dy, 4, 4.6, 0.5 * side, x * 0.37)
end

-- Every fire in a room: { x, y } = the world point its light spreads from
local found = {}
local function firesIn(region)
  if found[region] then return found[region] end
  local list, r = {}, map.regions[region]
  for row = r.first, r.last do
    for col = 1, r.cols do
      local ch = map.letter(col, row)
      if ch == "@" or ch == "K" then
        local x, y = (col - 1) * T, (row - 1) * T
        local left = map.backTo(col, row) == "left"
        list[#list + 1] = { x = x + (left and 20 or 12), y = y + (left and 12 or 20),
                            strength = ch == "@" and 1 or 0.55 }
      end
    end
  end
  found[region] = list
  return list
end

-- One piece of a fire's light: the part between these floor points
-- (nothing if the light doesn't reach that far)
local function piece(f, left, top, right, bottom)
  left, top = math.max(left, f.x - POOL), math.max(top, f.y - POOL)
  right, bottom = math.min(right, f.x + POOL), math.min(bottom, f.y + POOL)
  if left >= right or top >= bottom then return end
  local s = POOL * 2 / LIGHT
  lightQuad:setViewport((left - f.x + POOL) / s, FRAME_H + 4 + (top - f.y + POOL) / s,
    (right - left) / s, (bottom - top) / s, 256, 128)
  love.graphics.draw(sheet, lightQuad, left, top, 0, s, s)
end

-- The warm light on a room's floor, cut off at its walls. It carries on up the
-- two tall walls as if they were floor folded upright, so no edge shows where
-- they meet. dark = how dark it is indoors now (0 to about 0.35). "add"
-- blending brightens what's already there.
local upBack, upLeft                 -- the folds, as transforms (made once, set for each room)
function fires.glow(region, dark)
  local list = firesIn(region)
  if #list == 0 then return end
  load()
  local now = love.timer.getTime()
  local x0, y0, x1, y1 = map.floorOf(region)
  if not upBack then upBack, upLeft = love.math.newTransform(), love.math.newTransform() end
  -- how one step along x or y moves on screen
  local ox, oy = iso.point(0, 0)
  local ax, ay = iso.point(1, 0)
  local bx, by = iso.point(0, 1)
  ax, ay, bx, by = ax - ox, ay - oy, bx - ox, by - oy
  -- back wall: x runs along it, and every step beyond y0 goes one unit up
  upBack:setMatrix(ax, 0, 0, bx * y0, ay, 1, 0, by * y0 - y0, 0, 0, 1, 0, 0, 0, 0, 1)
  -- left wall: y runs along it, and every step beyond x0 goes one unit up
  upLeft:setMatrix(0, bx, 0, ax * x0, 1, by, 0, ay * x0 - x0, 0, 0, 1, 0, 0, 0, 0, 1)
  love.graphics.setBlendMode("add")
  local red, green, blue = palette.get("pumpkin")
  for i, f in ipairs(list) do
    -- a slow breath and a quick flicker
    local flicker = 1 + 0.06 * math.sin(now * 2.3 + i * 2) + 0.05 * math.sin(now * 9 + i) + 0.03 * math.sin(now * 23)
    love.graphics.setColor(red, green, blue, (0.15 + dark * 0.7) * f.strength * flicker)
    iso.flat(function() piece(f, x0, y0, x1, y1) end)
    love.graphics.push()
    love.graphics.applyTransform(upBack)
    piece(f, x0, y0 - WALL, x1 + 6, y0)
    love.graphics.pop()
    love.graphics.push()
    love.graphics.applyTransform(upLeft)
    piece(f, x0 - WALL, y0, x0, y1 + 6)
    love.graphics.pop()
  end
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
end

return fires
