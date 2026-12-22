-- src/frame.lua: parchment frames for the menus and the on-screen display
-- (Hans: parchment frames only, no portrait and no hearts).
--
-- One small picture holds both frames (tools/make_frames.py). Each is cut in
-- nine: the four corners keep their size, the edges and middle stretch. So a
-- box of any size is one drawing call.
--   frame.page(x, y, w, h)          a menu or a page
--   frame.chip(x, y, w, h, alpha)   a small label or a tool slot
--   frame.slots(...)                the tool bar's row of slots
--   frame.bubble(x, y, w, h, alpha) the one-oval message bubble

local palette = require("data.palette")

local frame = {}

-- where each frame sits in the picture, and how big its corners are
local KINDS = {
  page = { x = 0, y = 0, size = 160, corner = 32 },
  chip = { x = 176, y = 0, size = 64, corner = 16 },
}
local image

local function load()
  image = love.graphics.newImage("assets/sprites/frames.png")
  image:setFilter("linear", "linear")
  for _, k in pairs(KINDS) do
    local at, len = { 0, k.corner, k.size - k.corner }, { k.corner, k.size - 2 * k.corner, k.corner }
    k.quads = {}
    for row = 1, 3 do
      for col = 1, 3 do
        k.quads[#k.quads + 1] = love.graphics.newQuad(k.x + at[col], k.y + at[row], len[col], len[row], image:getDimensions())
      end
    end
  end
end

-- Add one frame's nine pieces to a batch
local function add(batch, kind, x, y, w, h)
  local k = KINDS[kind]
  local c = math.min(k.corner, w / 2, h / 2)       -- a very small box gets smaller corners
  local s, middle = c / k.corner, k.size - 2 * k.corner
  local across = { { x, s }, { x + c, (w - 2 * c) / middle }, { x + w - c, s } }   -- where, and how stretched
  local down = { { y, s }, { y + c, (h - 2 * c) / middle }, { y + h - c, s } }
  for row = 1, 3 do
    for col = 1, 3 do
      batch:add(k.quads[(row - 1) * 3 + col], across[col][1], down[row][1], 0, across[col][2], down[row][2])
    end
  end
end

-- Finished batches are kept by size, so drawing a frame again is one drawing
-- call. Labels change width with their words: after 40 sizes, start afresh.
local kept, count = {}, 0
local function batchFor(key, frames, build)
  if not image then load() end
  if not kept[key] then
    if count >= 40 then kept, count = {}, 0 end
    kept[key], count = love.graphics.newSpriteBatch(image, frames * 9, "static"), count + 1
    build(kept[key])
  end
  return kept[key]
end

local function draw(kind, x, y, w, h, alpha)
  local batch = batchFor(kind .. w .. "x" .. h, 1, function(b) add(b, kind, 0, 0, w, h) end)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(batch, x, y)
end

function frame.page(x, y, w, h, alpha) draw("page", x, y, w, h, alpha) end
function frame.chip(x, y, w, h, alpha) draw("chip", x, y, w, h, alpha) end

-- The tool bar: a row of n square slots, `step` apart, the chosen one raised
-- by `lift`. All in one drawing call.
function frame.slots(x, y, n, size, step, chosen, lift, alpha)
  local key = table.concat({ "slots", n, size, step, chosen, lift }, " ")
  local batch = batchFor(key, n, function(b)
    for i = 1, n do add(b, "chip", (i - 1) * step, i == chosen and -lift or 0, size, size) end
  end)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(batch, x, y)
end

-- Hans, 2026-12-15: a message is one plain oval, no box inside it
function frame.bubble(x, y, w, h, alpha)
  alpha = alpha or 1
  love.graphics.setColor(palette.get("bark", alpha))
  love.graphics.rectangle("fill", x, y, w, h, h / 2)
  love.graphics.setColor(palette.get("cream", alpha))
  love.graphics.rectangle("fill", x + 2.5, y + 2.5, w - 5, h - 5, h / 2 - 2.5)
end

return frame
