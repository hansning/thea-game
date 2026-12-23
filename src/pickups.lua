-- src/pickups.lua: fallen branches, loose stones and nuts lying around the farm.
-- A few new ones turn up every morning. Where they land comes from the day
-- number (not a random roll), so both players in a two-player game agree.

local farm = require("src.farm")
local map = require("src.map")
local sprites = require("src.sprites")

local plants = require("src.plants")
local items = require("data.items")

local pickups = { list = {} }

-- the tiles under a nut tree's crown, where its nuts land
local NEAR = { {0,1}, {-1,1}, {1,1}, {-1,0}, {1,0}, {0,-1}, {-1,-1}, {1,-1} }

-- what each kind gives, and its picture in assets/sprites/items.png
local KINDS = {
  branch = { item = "base.wood", frame = 1, label = "Pick up branch" },
  stone = { item = "base.stone", frame = 2, label = "Pick up stone" },
}
pickups.KINDS = KINDS

-- Is this plot a free spot for something to land on?
local function free(p)
  return p and not p.crop and not p.blocked and p.height >= 0 and (p.soil == "fallow" or p.soil == "grass" or p.soil == "meadow")
     and not pickups.at(p.col, p.row) and not farm.standingOn(p)
end

-- How far a tile is from the farmhouse door, squared (nil if there's no door).
-- Whole numbers, so both players' handhelds always agree.
pickups.NEAR_HOME = 30   -- tiles from the door, in a straight line
function pickups.fromHome(col, row)
  for _, d in ipairs(map.doors) do
    if d.region == "house" and not d.stairs and not d.boat then
      return (col - d.col) ^ 2 + (row - d.row) ^ 2
    end
  end
end
function pickups.nearHome(col, row)
  local far = pickups.fromHome(col, row)
  return far ~= nil and far <= pickups.NEAR_HOME ^ 2
end

-- Put today's branches and stones out on empty, unworked ground.
-- Branches fall from the trees: lots on windy days (two under each tree),
-- just one somewhere on calm days (in winter, near the farmhouse, so the
-- "Stack branches" chore isn't a long walk: src/winter_chores.lua).
-- A couple of stones turn up every day (frost pushes them up), except in winter.
function pickups.newDay(dayNumber, frozen, windy)
  pickups.list = {}
  local plots = farm.plots
  local function add(kind, p)
    table.insert(pickups.list, { kind = kind, col = p.col, row = p.row, x = p.x, y = p.y })
  end
  -- on the very first morning, leave a branch in the yard so it's easy to find
  if dayNumber == 1 then
    local p = farm.plotAt(24, 23)
    if free(p) then add("branch", p) end
  end
  do
    -- the tiles around each tree, in a fixed order that changes from day to day
    local around = { {-1,1}, {1,1}, {0,1}, {-1,0}, {1,0}, {-2,1}, {2,1}, {0,2}, {-1,2}, {1,2}, {-2,0}, {2,0} }
    local calmTree = dayNumber % #map.trees + 1     -- the one tree that drops a branch on a calm day
    if frozen and not windy then
      local near = {}
      for t, tree in ipairs(map.trees) do
        if pickups.nearHome(tree.col, tree.row) and not farm.isStump(tree.col, tree.row) then near[#near + 1] = t end
      end
      if #near > 0 then calmTree = near[dayNumber % #near + 1] end
    end
    for t, tree in ipairs(map.trees) do
      local dropped, wanted = 0, windy and 2 or 0
      if farm.isStump(tree.col, tree.row) then wanted = 0 end    -- a stump drops nothing
      if not windy and t == calmTree then wanted = 1 end
      for try = 0, #around - 1 do
        local spot = around[(dayNumber * 7 + t * 5 + try * 5) % #around + 1]
        local p = farm.plotAt(tree.col + spot[1], tree.row + spot[2])
        if dropped >= wanted then break end
        if free(p) then add("branch", p); dropped = dropped + 1 end
      end
    end
  end
  -- nut trees (data/plants.lua "drops") let their nuts fall in season: one
  -- or two under each tree each morning, like the branches
  for t, tree in ipairs(map.trees) do
    local g = tree.plant and tree.plant.def.drops and plants.inSeason(tree.plant, dayNumber)
    if g and not farm.isStump(tree.col, tree.row) then
      local wanted, dropped = 1 + (dayNumber + t) % 2, 0
      for try = 0, #NEAR - 1 do
        if dropped >= wanted then break end
        local spot = NEAR[(dayNumber * 3 + t * 7 + try) % #NEAR + 1]
        local p = farm.plotAt(tree.col + spot[1], tree.row + spot[2])
        if free(p) then
          table.insert(pickups.list, { kind = "nut", item = g.item, col = p.col, row = p.row, x = p.x, y = p.y })
          dropped = dropped + 1
        end
      end
    end
  end
  if not frozen then
    for i = 1, 2 do
      for try = 0, 20 do
        local p = plots[(dayNumber * 131 + i * 977 + try * 53) % #plots + 1]
        if free(p) then add("stone", p); break end
      end
    end
  end
end

function pickups.at(col, row)
  for i, p in ipairs(pickups.list) do
    if p.col == col and p.row == row then return p, i end
  end
end

-- Take it off the ground. Returns the item id it gives.
function pickups.take(pickup)
  for i, p in ipairs(pickups.list) do
    if p == pickup then table.remove(pickups.list, i); return p.item or KINDS[p.kind].item end
  end
end

-- One branch or stone, drawn at its spot
-- What A says for it ("Pick up branch", "Pick up hickory nuts")
function pickups.label(p)
  if p.item then return "Pick up " .. items[p.item].name:lower() end
  return KINDS[p.kind].label
end

function pickups.drawOne(p)
  love.graphics.setColor(1, 1, 1)
  if p.item then        -- fallen nuts: their little icon, lying on the ground
    sprites.drawToolIcon(items[p.item].icon, math.floor(p.x - 8), math.floor(p.y - 10))
    return
  end
  if sprites.drawPainted("base.small_things", p.kind, 0, p.x, p.y + 7) then return end
  love.graphics.draw(sprites.itemsImage, sprites.items[KINDS[p.kind].frame],
    math.floor(p.x - 12), math.floor(p.y - 12))
end

return pickups
