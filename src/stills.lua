-- src/stills.lua: draws things that stand still in groups (Hans, 2026-12-22).
--
-- The handheld pays for every drawing call, and for the Lua that works out
-- where each thing goes. Crops, fences, trees and shrubs almost never change,
-- so each one's drawing function runs ONCE while we listen in: the pictures
-- it draws go into a SpriteBatch (LÖVE's way to send many copies of one sheet
-- in a single call). After that, a whole run of neighbours is one call.
--
-- How a thing joins in: src/world_draw.lua adds it with still = true, and its
-- drawing function only uses sprites.drawPainted or stills.sprite (below).
-- Anything else (shapes, a swaying tree) must call stills.refuse() while
-- stills.listening is true; then it's drawn the ordinary way, every frame.
local stills = {}

stills.listening = false      -- true while a drawing function is being recorded
local g = love and love.graphics or {}      -- (nothing when the rules are tested without LÖVE)
local refused, count          -- what the function being recorded has done so far
local image                   -- the sheet it draws from (one sheet for each thing)
local parts = {}              -- the pictures it drew
local tall                    -- the see-through box it asked about (world_draw seeThrough)

function stills.refuse() refused = true end
function stills.tall(sx, sy, depth, w, h) tall = { sx, sy, depth, w, h } end

-- The same as love.graphics.draw with a quad, but it can be listened to
function stills.sprite(sheet, quad, x, y, r, sx, sy, ox, oy)
  if not stills.listening then return g.draw(sheet, quad, x, y, r, sx, sy, ox, oy) end
  if image and sheet ~= image then refused = true end
  image, count = sheet, count + 1
  local p = parts[count] or {}
  parts[count] = p
  p.quad, p.r, p.sx, p.sy, p.ox, p.oy = quad, r or 0, sx or 1, sy or sx or 1, ox or 0, oy or 0
  p.x, p.y = g.transformPoint(x, y)                 -- (counts any push and translate)
  p.cr, p.cg, p.cb, p.ca = g.getColor()
end

-- Run each still thing's drawing function once and keep what it drew.
-- list = things { depth, draw, still } already sorted back to front. Doing
-- them all at once could make a frame late on the handheld, so this does up
-- to "most" of them (nil = all) and returns true when the list is finished;
-- until then the caller keeps drawing the list it had.
local spare                   -- batches of a list no longer drawn, to use again
function stills.build(list, most)
  if not list.batches then
    list.batches, list.done = spare or {}, 0
    spare = nil
    for _, batch in pairs(list.batches) do batch:clear() end
  end
  local batches = list.batches
  local last = math.min(#list, list.done + (most or #list))
  g.push("all")
  g.origin()
  stills.listening = true
  for n = list.done + 1, last do
    local thing = list[n]
    if thing.still then
      refused, count, image, tall = false, 0, nil, nil
      thing.draw()
      if count > 0 and not refused then
        local batch = batches[image]
        if not batch then
          batch = g.newSpriteBatch(image, 512, "dynamic")
          batches[image] = batch
        end
        thing.batch, thing.first, thing.count, thing.box = batch, batch:getCount() + 1, count, tall
        for i = 1, count do
          local p = parts[i]
          batch:setColor(p.cr, p.cg, p.cb, p.ca)
          batch:add(p.quad, p.x, p.y, p.r, p.sx, p.sy, p.ox, p.oy)
        end
      elseif not refused then
        thing.nothing = true
      end
    end
  end
  stills.listening = false
  g.pop()
  list.done = last
  if last < #list then return false end
  -- a sheet nothing uses any more (last season's trees): let its batch go
  for sheet, batch in pairs(batches) do
    if batch:getCount() == 0 then batch:release(); batches[sheet] = nil end
  end
  return true
end

-- The same for a list whose things are kept for a long time and shown in many
-- lists (the area map's trees: src/overworld.lua). What each thing draws is
-- noted down once (thing.kept) and only copied into the batches after that.
-- batches = sheet -> batch, kept by the caller and used again each time.
function stills.group(list, batches)
  for _, batch in pairs(batches) do batch:clear() end
  g.push("all")
  g.origin()
  for _, thing in ipairs(list) do
    if thing.still and thing.kept == nil then
      stills.listening = true
      refused, count, image, tall = false, 0, nil, nil
      thing.draw()
      stills.listening = false
      thing.kept = false
      if count > 0 and not refused then
        thing.kept, thing.sheet = parts, image
        for i = #parts, count + 1, -1 do parts[i] = nil end
        parts = {}                          -- (the thing keeps this one)
      end
    end
    if thing.kept then
      local batch = batches[thing.sheet]
      if not batch then
        batch = g.newSpriteBatch(thing.sheet, 512, "dynamic")
        batches[thing.sheet] = batch
      end
      thing.batch, thing.first, thing.count = batch, batch:getCount() + 1, #thing.kept
      for _, p in ipairs(thing.kept) do
        batch:setColor(p.cr, p.cg, p.cb, p.ca)
        batch:add(p.quad, p.x, p.y, p.r, p.sx, p.sy, p.ox, p.oy)
      end
    end
  end
  g.pop()
end

-- This list won't be drawn again: keep its batches for the next one
function stills.retire(list)
  if list and list.batches then spare, list.batches = list.batches, nil end
end

-- Draw things from..to of a built list. near(box) says whether something
-- tall has to be drawn see-through (Thea is behind it); after() tidies up
-- after each thing drawn the ordinary way.
function stills.draw(list, from, to, near, after)
  local i = from
  while i <= to do
    local thing = list[i]
    local batch = thing.batch
    if batch and not (thing.box and near(thing.box)) then
      -- as many neighbours from the same sheet as we can
      local first, n = thing.first, thing.count
      i = i + 1
      while i <= to do
        local nextThing = list[i]
        if nextThing.batch ~= batch or (nextThing.box and near(nextThing.box)) then
          if not nextThing.nothing then break end
        else
          n = n + nextThing.count
        end
        i = i + 1
      end
      g.setColor(1, 1, 1)
      batch:setDrawRange(first, n)
      g.draw(batch)
    else
      if not thing.nothing then thing.draw(); if after then after() end end
      i = i + 1
    end
  end
end

return stills
