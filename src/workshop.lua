-- src/workshop.lua: draws the open workshop (data/workshop.lua), the garden shed
-- once it's cleared: a roof on posts, with the tool rack and the workbench under
-- it. She walks straight in; the roof fades while she's there (src/liftoff.lua).
--
-- Every layer is one picture the same size, with the shed's back corner at the
-- same point (data/structure_art.lua workshop_*). The posts and roof are cut into
-- upright strips, a tile wide, so she's sorted behind a post or in front of it.

local farm = require("src.farm")
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local day = require("src.day")
local T = map.TILE

local workshop = {}
-- workshop.owned(tool): does she have this tool? (set by src/held_tools_context.lua)

local building                 -- found once
local roof                     -- the rectangle its roof covers, for src/liftoff.lua
function workshop.building()
  if not building then
    for _, b in ipairs(map.buildings) do
      if b.region == "farm" and b.def and b.def.open then building = b; break end
    end
    if building then
      roof = { col = building.col1, row = building.row1, w = building.col2 - building.col1 + 1,
               h = building.row2 - building.row1 + 1, open = true }
    end
  end
  return building
end

-- Is it open for use (its boards cleared)?
function workshop.isOpen()
  local b = workshop.building()
  return b ~= nil and not farm.isRuined(b.def)
end

-- What's at this tile: "bench", "rack" or nil (open floor, or not the workshop)
function workshop.spotAt(col, row)
  local b = map.buildingAt(col, row)
  local open = b and b.def and b.def.open
  return open and open.spots[(col - b.col1) .. "," .. (row - b.row1)] or nil
end

-- The roofs that lift off on the farm: the poly tunnels', and this one
local roofs, roofsOf, wasOpen = {}, nil, nil
function workshop.roofs()
  local open = workshop.isOpen()
  if roofsOf ~= farm.polyTunnels or wasOpen ~= open or #roofs ~= #farm.polyTunnels + (open and 1 or 0) then
    roofs, roofsOf, wasOpen = {}, farm.polyTunnels, open
    for _, t in ipairs(farm.polyTunnels) do roofs[#roofs + 1] = t end
    if open then roofs[#roofs + 1] = roof end
  end
  return roofs
end

-- The next tool to sharpen today, or nil: only in winter, once each, and only what
-- she owns. farm.edges remembers the year each was last done (a year starts in winter).
local sharpen = require("data.workshop").sharpen
function workshop.toSharpen()
  if not workshop.isOpen() or day.seasonOf(day.number).key ~= sharpen.season then return nil end
  for _, s in ipairs(sharpen) do
    if farm.edges[s.tool] ~= day.year() then
      for _, t in ipairs(require("data.tools")) do
        if t.id == s.tool and (not workshop.owned or workshop.owned(t)) then return s end
      end
    end
  end
end

-- How long a swing with this tool takes: 1 = as usual, more while it's still rusty,
-- less when it was sharpened this year
function workshop.swing(tool, action)
  local time = require("src.farm_finds").rustSlow(farm, action, tool and tool.id)
  if tool and farm.edges[tool.id] == day.year() then time = time * sharpen.swing end
  return time
end

local quad
-- One layer, or only the part of it from x1 to x2 (screen units from the anchor)
local function layer(name, sx, sy, alpha, x1, x2)
  local all = sprites.structures or {}
  local winter = day.season().key == "winter" and all[name .. "_winter"] and name .. "_winter"
  local art = all[winter or name]
  if not art or alpha <= 0 then return end
  local image = sprites.yardPaint(name, winter or nil) or art.image
  local ax, ay = art.def.anchor[1], art.def.anchor[2]
  love.graphics.setColor(1, 1, 1, alpha)
  if not x1 then
    love.graphics.draw(image, sx, sy, 0, 0.5, 0.5, ax, ay)
  else
    local w, h = image:getDimensions()
    local from, to = math.max(0, ax + x1 * 2), math.min(w, ax + x2 * 2)
    quad = quad or love.graphics.newQuad(0, 0, 1, 1, w, h)
    quad:setViewport(from, 0, to - from, h, w, h)
    love.graphics.draw(image, quad, sx + from / 2, sy, 0, 0.5, 0.5, ax, ay)
  end
  love.graphics.setColor(1, 1, 1)
end

-- The big tools hanging on the rack: all she owns but the ones she's carrying,
-- spread along the rail
local MOST = 7                  -- (more than that wouldn't show)
local hanging = {}
local function drawTools(ctx, x, y)
  local n = 0
  for _, t in ipairs(ctx.tools or {}) do
    local here = t.size == "big" and (t.from == "shed" or not workshop.owned or workshop.owned(t))
    for _, id in ipairs(ctx.state.carried) do if id == t.id then here = false end end
    if here and n < MOST then n = n + 1; hanging[n] = t end
  end
  local hang = building.def.open.hang
  local gap = math.min(12, 36 / math.max(1, n - 1))
  for i = 1, n do
    local px, py = iso.point(x + 6, y + 72 + (i - (n + 1) / 2) * -gap)
    sprites.drawToolIcon(hanging[i].icon, math.floor(px), math.floor(py) - 13, hang[hanging[i].id] or 0, 1.1, 1.1, 8, 8)
  end
end

-- add(x, y, draw) = src/world_draw.lua's list of standing things; seeThrough
-- draws a hole round Thea when she's behind the roof
function workshop.draw(add, ctx, vis, lift, seeThrough)
  if not workshop.isOpen() then return end
  local b = building
  local x, y = (b.col1 - 1) * T, (b.row1 - 1) * T
  local w, d = roof.w * T, roof.h * T
  local sx, sy = iso.point(x, y)
  sx, sy = math.floor(sx + 0.5), math.floor(sy - lift + 0.5)
  local left, right, bottom = -d * 2 / 3, w * 2 / 3, (w + d) / 3
  if sx + right < vis.x0 - 20 or sx + left > vis.x1 + 20 or sy + bottom < vis.y0 - 20 or sy - 70 > vis.y1 + 20 then return end

  add(x, y, function() layer("workshop_floor", sx, sy, 1) end)
  -- the back post and the two beams on it, in strips a tile wide: along the left, then the back
  for i = 0, roof.h - 1 do
    add(x - 1, y + (i + 0.5) * T, function() layer("workshop_back", sx, sy, 1, i == roof.h - 1 and -200 or -(i + 1) * 16, -i * 16) end)
  end
  for i = 0, roof.w - 1 do
    add(x + (i + 0.5) * T, y - 1, function() layer("workshop_back", sx, sy, 1, i * 16, i == roof.w - 1 and 200 or (i + 1) * 16) end)
  end
  add(x + 44, y + 16, function() layer("workshop_bench", sx, sy, 1) end)
  add(x + 5, y + 72, function()
    layer("workshop_rack", sx, sy, 1)
    drawTools(ctx, x, y)
  end)

  local up = require("src.liftoff").roofAlpha(roof)       -- 1 = roof on, 0 = faded away
  local front = left + w * 2 / 3                          -- the front corner, across the screen
  local player = require("src.player")
  local inFront = player.x > x + w or player.y > y + d    -- she's out on one of the open sides
  local function strip(x1, x2, wx, wy)
    add(wx, wy, function()
      local alpha = up == 1 and not inFront and seeThrough(sx + (left + right) / 2, sy + bottom, wx + wy, right - left, 120) or 1
      -- the near post and its beams lift away with the roof (Hans); the side posts and the back stay
      layer("workshop_sides", sx, sy, alpha, x1, x2)
      layer("workshop_posts", sx, sy, alpha * up, x1, x2)
      layer("workshop_roof", sx, sy, alpha * up, x1, x2)
    end)
  end
  -- along the end that faces lower left, then the long side that faces lower right
  for i = 0, roof.w - 1 do
    strip(i == 0 and -200 or left + i * 16, left + (i + 1) * 16, x + (i + 0.5) * T, y + d - 1)
  end
  for i = 0, roof.h - 1 do
    strip(front + i * 16, i == roof.h - 1 and 200 or front + (i + 1) * 16, x + w - 1, y + d - (i + 0.5) * T)
  end
end

return workshop
