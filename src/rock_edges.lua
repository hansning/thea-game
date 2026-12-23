-- src/rock_edges.lua: the edges of bare limestone ground (Hans, 2026-12-23:
-- "where the ground turns to rock" should have some height, and the rock should
-- meet the water in a believable way). Low broken ledges stand along the edges
-- that face us, small stones and ferns along the far ones, and foam laps at the
-- shore. Places with rocky, fossils or a spring in data/places.lua have them.
-- The stones are painted into the cached ground squares, so they cost nothing
-- per frame; only the foam moves.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local day = require("src.day")
local painting = require("src.shore_painting")

local edges = {}
local T = map.TILE

local function has(here) return (here.rocky or here.spring) and sprites.hasPainted("base.rocks") end

-- What lies at a tile, for this job: "rock", "wet", "soft" (grass, sand, earth) or
-- nil (a path, or something standing there that hides the edge)
local function kind(tile, col, row)
  if tile.wet(col, row) then return "wet" end
  local ch = map.letter(col, row)
  if not ch or ch == "d" or ch == "X" or ch == "E" or ch == "Z" or ch == "G" then return nil end
  local name = tile.name(col, row)
  return name == "limestone" and "rock" or name and "soft" or nil
end

-- One picture, standing at world point wx, wy. down = pushed down the screen a little.
local function stand(add, wx, wy, pose, scale, flip, down)
  local sx, sy = iso.point(wx, wy)
  sy = sy - iso.liftAt(wx, wy) + (down or 0)
  add(wx, wy, function()
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.rocks", pose, 0, sx, sy, flip, scale)
  end)
end

-- add(wx, wy, draw) = put a picture in the ground square being painted; tile = the
-- drawing code's own helpers: hash(col, row), wet(col, row), name(col, row);
-- c1, c2, r1, r2 = the tiles in view
function edges.add(add, here, tile, c1, c2, r1, r2)
  if not has(here) or painting.has(here) then return end     -- (a painted shore has its own edges)
  for row = math.max(here.first, r1), math.min(here.last, r2) do
    for col = math.max(1, c1), math.min(here.cols, c2) do
      if kind(tile, col, row) == "rock" then
        local x, y = (col - 1) * T, (row - 1) * T
        local n = tile.hash(col, row)
        -- the two edges that face us: row + 1 (lower left) and col + 1 (lower right)
        for side = 1, 2 do
          local east = side == 2
          local next = kind(tile, col + (east and 1 or 0), row + (east and 0 or 1))
          local m = tile.hash(col * 3 + side, row * 7 + side)
          if next == "wet" or next == "soft" then
            -- a point along that edge (0 to 1), a bit past it (out)
            local function at(along, out)
              if east then return x + T + out, y + along * T end
              return x + along * T, y + T + out
            end
            local wx, wy = at(0.5 + (m % 5 - 2) * 0.07, next == "wet" and 1 + m % 4 or -1 + m % 3)
            -- a long ledge along every second tile's edge; between them, now and then, a rock
            local ledge = (east and row or col) % 2 == 0
            local pose = ledge and "ledge" .. (m % 2 + (east and 1 or 3)) or ({ "pale", "mossy", "ferny", "loose" })[m % 12 + 1]
            if next == "soft" then                           -- its shade on the grass below
              local sx, sy = iso.point(wx, wy)
              sy = sy - iso.liftAt(wx, wy)
              add(wx - 12, wy - 12, function()
                love.graphics.setColor(palette.get("ink", 0.16))
                love.graphics.ellipse("fill", sx + (east and 3 or -3), sy + 4, 15, 6)
              end)
            end
            if pose then stand(add, wx, wy, pose, ledge and 0.8 + m % 4 * 0.03 or 0.42 + m % 4 * 0.05, not ledge and m % 2 == 0, ledge and 7 or 5) end
            if next == "wet" and m % 6 == 2 then             -- a rock or two further out
              wx, wy = at(0.5, 13 + m % 7)
              stand(add, wx, wy, m % 4 == 0 and "splash" or "stone", 0.4 + m % 5 * 0.05, m % 3 == 0, 3)
            elseif next == "soft" and m % 7 == 3 then        -- a stone that rolled off, or a fern
              wx, wy = at(0.3, 10)
              stand(add, wx, wy, m % 2 == 0 and "fern" or "pale", 0.28 + m % 3 * 0.05, m % 4 < 2, 3)
            end
          end
        end
        -- the far edges: the stone only peters out, with a few loose bits
        if n % 3 == 0 then
          local up, left = kind(tile, col, row - 1), kind(tile, col - 1, row)
          local far = (up == "soft" or up == "wet") and up or (left == "soft" or left == "wet") and left
          if far then
            local top = far == up
            local wx, wy = x + (top and n % 17 + 3 or 2), y + (top and 2 or n % 17 + 3)
            local pose = n % 4 == 0 and far == "soft" and "fern" or ({ "loose", "mossy", "pale" })[n % 3 + 1]
            stand(add, wx, wy, pose, 0.3 + n % 5 * 0.04, n % 2 == 0, 2)
          end
        end
      end
    end
  end
end

-- The shore's foam: soft white strokes that creep in, brighten and slide back.
-- The spots along a place's shore are worked out once.
local spots, spotsFor = {}, nil
local function findSpots(here, tile)
  spots, spotsFor = {}, here
  if painting.has(here) then             -- (along the painted edge, which isn't quite the tiles')
    local ox, oy = iso.point(0, (here.first - 1) * T)
    for i, f in ipairs(painting.foam()) do
      spots[i] = { x = ox + f.x, y = oy + f.y, dx = f.dx, dy = f.dy, at = i * 2.4, east = f.east }
    end
    return
  end
  for row = here.first, here.last do
    for col = 1, here.cols do
      if kind(tile, col, row) == "rock" then
        for side = 1, 2 do
          local east = side == 2
          if tile.wet(col + (east and 1 or 0), row + (east and 0 or 1)) then
            local wx, wy = (col - 0.5) * T, (row - 0.5) * T
            local x1, y1 = iso.point(wx + (east and T * 0.62 or 0), wy + (east and 0 or T * 0.62))
            local x2, y2 = iso.point(wx + (east and T or 0), wy + (east and 0 or T))
            spots[#spots + 1] = { x = x1, y = y1 - iso.liftAt(wx, wy) + 4, dx = x2 - x1, dy = y2 - y1,
                                  at = tile.hash(col, row) * 0.0063, east = east }
          end
        end
      end
    end
  end
end

function edges.drawFoam(here, tile, ctx)
  if not has(here) or (day.season().key == "winter" and not here.cave) then return end
  if spotsFor ~= here then findSpots(here, tile) end
  local x0, y0 = ctx.camX - 20, ctx.camY - 20
  local x1, y1 = ctx.camX + (ctx.viewW or ctx.view) + 20, ctx.camY + ctx.view + 20
  local t = love.timer.getTime()
  for _, s in ipairs(spots) do
    if s.x > x0 and s.x < x1 and s.y > y0 and s.y < y1 then
      local wave = 0.5 + 0.5 * math.sin(t * (here.cave and 0.6 or 1.1) + s.at)       -- 0 = far out, 1 = up against the rock
      love.graphics.setColor(1, 1, 1, (here.cave and 0.25 or 0.35) + 0.5 * wave)
      sprites.drawPainted("base.rocks", "foam", 0, s.x + s.dx * (1.3 - wave), s.y + s.dy * (1.3 - wave) + 4, s.east, 0.75 + 0.2 * wave)
    end
  end
  love.graphics.setColor(1, 1, 1)
end

return edges
