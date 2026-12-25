-- src/ground_dress.lua: loose painted pieces that break up the farm's straight ground edges
-- and big plain patches (Hans, 2026-12-24: "edges and ground detail tiles"): ragged grass where
-- two kinds of ground meet, pebbles and washed-up reeds along the shore, clover, daisies and
-- worn spots on the lawn, wheel ruts and hoof prints on the lane. Weeds grow at the foot of the
-- buildings. Gemini's pieces are on "base.ground_strips" and "base.ground_bits" (data/painted.lua).
--
-- What goes where comes from each tile's position, so it never changes and nothing is saved.
-- They're only for looks: nothing to pick up or walk into. All but the weeds by the walls are
-- painted into the cached ground squares, so they cost nothing per frame.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local farm = require("src.farm")
local day = require("src.day")

local dress = {}
local T = map.TILE

-- What a ground picture counts as (src/world_draw.lua groundName, src/farm.lua tileName)
local KIND = { path = "path", sand = "sand", grass_1 = "lawn", grass_2 = "lawn", grass_flower = "lawn", mowed = "lawn",
               meadow = "tall", meadow_2 = "tall", soil_hard = "soil" }
-- Each tile is asked about by its neighbours too, so the answers are kept while one square is painted
-- (kinds: emptied by dress.add, because the farm changes).
local kinds = {}
local function kindOf(tile, col, row)
  local k = row * 65536 + col
  local kind = kinds[k]
  if kind == nil then
    if tile.wet(col, row) then kind = "wet"
    else
      local name = tile.name(col, row)
      kind = name and (KIND[name] or name:find("^fallow") and "tall") or false
    end
    kinds[k] = kind
  end
  return kind or nil
end

-- Which strip covers the line between two kinds of ground, by season ("wide" = both sides are the same to it)
local EDGE = {
  ["lawn/tall"] = { "meadow", "meadow", "dry" }, ["path/tall"] = { "meadow", "dry", "dry" },
  ["sand/tall"] = { "dry", "meadow", "dry" }, ["soil/tall"] = { "dry", "meadow", "dry" },
  ["lawn/path"] = { "lawn", "clover", "lawn" }, ["lawn/sand"] = { "lawn", "dry", "dry" },
  ["lawn/soil"] = { "lawn", "clover", "lawn" }, ["path/soil"] = { "path", "path", "path" },
}
local SEASON = { spring = 1, summer = 2, autumn = 3 }

local function strip(add, wx, wy, pose, flip, scale, still, sortX, sortY)
  local sx, sy = iso.point(wx, wy)
  sy = sy - iso.liftAt(wx, wy)
  add(sortX or wx, sortY or wy, function()
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.ground_strips", pose, 0, sx, sy, flip, scale)
  end, still)
end
local function bit(add, wx, wy, pose, flip, scale)
  local sx, sy = iso.point(wx, wy)
  sy = sy - iso.liftAt(wx, wy)
  add(wx, wy, function()
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.ground_bits", pose, 0, sx, sy, flip, scale)
  end)
end

-- Nothing growing, standing or lying on this tile
-- The two kinds of ground on either side of a tile's edge (to the next column, or the next row), or nil
local function edgeOf(tile, col, row, east)
  local a, b = kindOf(tile, col, row), kindOf(tile, col + (east and 1 or 0), row + (east and 0 or 1))
  if a and b and a ~= b then return a < b and a .. "/" .. b or b .. "/" .. a, a end
end

local function free(col, row)
  if map.repairAt(col, row) then return false end
  local p = farm.plotAt(col, row)
  return not p or not (p.crop or p.blocked or p.trellis or p.vineOf or farm.underCover(p) or farm.standingOn(p))
end

-- What lies about, one tile in so many: { one in, picture, ... }
local LAWN = { { 9, "clover" }, { 17, "daisies" }, { 83, "worn" }, { 211, "molehill" } }
local LAWN_AUTUMN = { { 7, "thin_leaves" }, { 13, "leaves" }, { 83, "worn" } }

local function hasSheets() return sprites.hasPainted("base.ground_strips") and sprites.hasPainted("base.ground_bits") end

-- add(wx, wy, draw) = put a picture in the ground square being painted; tile = the drawing
-- code's helpers: hash(col, row), wet(col, row), name(col, row); c1, c2, r1, r2 = the tiles in view;
-- x0, y0, size = the square, on the screen's scale; rest() = called between tiles (world_draw pile.pause)
local REACH_X, REACH_Y = 56, 44      -- how far from its tile a piece can reach
function dress.add(add, here, tile, c1, c2, r1, r2, x0, y0, size, rest)
  local season = SEASON[day.season().key]
  if here ~= map.regions.farm or not season or not hasSheets() then return end
  kinds = {}
  for row = math.max(here.first, r1), math.min(here.last, r2) do
    for col = math.max(1, c1), math.min(here.cols, c2) do
      -- the tiles in view are a slanted block with the square in its middle: most of them are too far
      -- off to reach it, and looking at them all took the handheld up to a tenth of a second
      local midX, midY = (col - 0.5) * T, (row - 0.5) * T
      local sx, sy = iso.point(midX, midY)
      local near = sx > x0 - REACH_X and sx < x0 + size + REACH_X and sy > y0 - REACH_Y
      if near then
        sy = sy - iso.liftAt(midX, midY)
        near = sy > y0 - REACH_Y and sy < y0 + size + REACH_Y
        rest()
      end
      local kind = near and kindOf(tile, col, row)
      if kind then
        local x, y, n = (col - 1) * T, (row - 1) * T, tile.hash(col, row)
        for side = 1, 2 do                  -- the edges to the next column (side 1) and the next row (side 2)
          local east = side == 1
          local pair = edgeOf(tile, col, row, east)
          if pair then
            local m = tile.hash(col * 5 + side, row * 3 + side)
            local along, out = 0.5 + (m % 7 - 3) * 0.07, m % 9 - 4
            local wx, wy = x + (east and T + out or along * T), y + (east and along * T or T + out)
            if EDGE[pair] then
              -- a strip is three tiles long: only as big as the straight edge it's on, some
              -- left out and none the same size, or it looks like a clipped hedge
              local a = edgeOf(tile, col - (east and 0 or 1), row - (east and 1 or 0), east) == pair
              local b = edgeOf(tile, col + (east and 0 or 1), row + (east and 1 or 0), east) == pair
              if a and b then
                if m % 5 < 3 then strip(add, wx, wy, EDGE[pair][season], not east, 0.6 + m % 7 * 0.06) end
              elseif a or b then
                strip(add, wx, wy, EDGE[pair][season], not east, 0.42 + m % 4 * 0.05)
              end
            elseif pair == "sand/wet" then
              -- on the sand's side of the water line
              local back = kind == "wet" and 5 or -5
              if east then wx = wx + back else wy = wy + back end
              local pose = ({ "pebbles", "drift", "small_pebbles", "wet_stones", "reeds", "pebbles", "slabs", "drift", "rushes" })[m % 10 + 1]
              if pose then bit(add, wx, wy, pose, not east, 0.75 + m % 5 * 0.07) end
            elseif pair == "tall/wet" and m % 3 == 0 then
              bit(add, wx, wy, m % 2 == 0 and "bank" or "rushes", not east, 0.8)
            end
          end
        end
        if free(col, row) then
          local wx, wy = x + 6 + n % 13, y + 6 + (n * 7) % 13
          if kind == "lawn" then
            for i, l in ipairs(season == 3 and LAWN_AUTUMN or LAWN) do
              if tile.hash(col * 7 + i, row * 11 + i * 3) % l[1] == 0 then
                bit(add, wx, wy, l[2], n % 2 == 0, 0.75 + n % 6 * 0.07)
                break
              end
            end
          elseif kind == "path" then
            local m = tile.hash(col * 3 + 1, row * 7 + 2) % 24
            -- (the prints and ruts run along columns' edges, up to the right: flipped on a lane that runs the other way)
            local across = kindOf(tile, col + 1, row) == "path" and kindOf(tile, col - 1, row) == "path"
            local pose = m == 0 and "hooves" or m == 1 and "ruts" or m <= 4 and "small_pebbles" or m == 5 and season ~= 2 and "mud"
            if pose then bit(add, x + T / 2 + n % 5 - 2, y + T / 2, pose, across, 0.62 + n % 4 * 0.05) end
          elseif kind == "sand" and n % 6 == 0 then
            bit(add, wx, wy, n % 4 == 0 and "small_pebbles" or n % 4 == 2 and "ledge" or "pebbles", n % 5 < 2, 0.6 + n % 4 * 0.06)
          end
        end
      end
    end
  end
end

-- The weeds along the walls that face us. They stand in front of the building, so they're
-- added with the standing things (still = drawn in groups, src/stills.lua).
local WALLS = { { "dandelions", "ferns", "dock", "straw", "mossy", "stones" },
                { "dock", "ferns", "mossy", "dandelions", "straw", "dock" },
                { "stones", "straw", "mossy", "stones", "straw", "ferns" } }
-- The two walls of a building that face us, cut into lengths a strip can cover, with gaps at
-- the doors: { x, y = the middle of the strip, flip = the wall runs down to the right, n = a number to pick by }
local walls
local function addWall(midX, midY, col, row, count, east, skip)
  local run = 0
  for i = 0, count do
    local c, r = col + (east and 0 or i), row + (east and i or 0)
    local outC, outR = c + (east and 1 or 0), r + (east and 0 or 1)
    local gap = i == count or skip and skip(c, r) or map.letter(c, r) == "D"
      or (map.isSolid((outC - 0.5) * T, (outR - 0.5) * T))
    if not gap then run = run + 1 end
    if run == 3 or gap and run == 2 then
      local mid = i + (gap and 0 or 1) - run / 2                 -- (in tiles from the wall's start)
      walls[#walls + 1] = { size = run / 3, flip = not east, n = c * 7 + r * 5,
        sortX = midX + 1, sortY = midY + 1,        -- (just in front of the building)
        x = (col - 1 + (east and 1 or mid)) * T + (east and 2 or 0),
        y = (row - 1 + (east and mid or 1)) * T + (east and 0 or 2) }
      run = 0
    elseif gap then run = 0 end
  end
end
local function findWalls()
  walls = {}
  local h, porch = map.house, require("data.farmhouse").outside.porch
  local c1, r1, w, d = h.x / T + 1, h.y / T + 1, h.w / T, h.h / T
  local midX, midY = h.x + h.w / 2, h.y + h.h / 2
  addWall(midX, midY, c1 + w - 1, r1, d, true)
  addWall(midX, midY, c1, r1 + d - 1, w, false, function(c) return c >= porch.from and c <= porch.to end)
  for _, b in ipairs(map.buildings) do
    if b.region == "farm" and not b.def.open then           -- (the workshop has no walls)
      midX, midY = (b.col1 - 1 + b.col2) / 2 * T, (b.row1 - 1 + b.row2) / 2 * T
      addWall(midX, midY, b.col2, b.row1, b.row2 - b.row1 + 1, true)
      addWall(midX, midY, b.col1, b.row2, b.col2 - b.col1 + 1, false)
    end
  end
end

function dress.addWeeds(add, here)
  local season = SEASON[day.season().key]
  if here ~= map.regions.farm or not season or not hasSheets() then return end
  if not walls then findWalls() end
  for _, wall in ipairs(walls) do
    local n = wall.n
    strip(add, wall.x, wall.y, WALLS[season][n % 6 + 1], wall.flip, wall.size * (1.25 + n % 4 * 0.08), true, wall.sortX, wall.sortY)
  end
end

return dress
