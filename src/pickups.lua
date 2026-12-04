-- src/pickups.lua: fallen branches and loose stones lying around the farm.
-- A few new ones turn up every morning. Where they land comes from the day
-- number (not a random roll), so both players in a two-player game agree.

local farm = require("src.farm")
local sprites = require("src.sprites")

local pickups = { list = {} }

-- what each kind gives, and its picture in assets/sprites/items.png
local KINDS = {
  branch = { item = "base.wood", frame = 1, label = "Pick up branch" },
  stone = { item = "base.stone", frame = 2, label = "Pick up stone" },
}
pickups.KINDS = KINDS

-- Scatter today's branches and stones on empty, unworked ground
function pickups.newDay(dayNumber, frozen)
  pickups.list = {}
  local plots = farm.plots
  local wanted = { "branch", "branch", "branch", "stone", "stone" }
  if frozen then wanted = { "branch", "branch" } end   -- winter: windfall branches only
  -- on the very first morning, leave a branch in the yard so it's easy to find
  if dayNumber == 1 then
    local p = farm.plotAt(3, 8)
    if p then table.insert(pickups.list, { kind = "branch", col = 3, row = 8, x = p.x, y = p.y }) end
  end
  for i, kind in ipairs(wanted) do
    for try = 0, 20 do
      local index = (dayNumber * 131 + i * 977 + try * 53) % #plots + 1
      local p = plots[index]
      if not p.crop and not p.blocked and (p.soil == "fallow" or p.soil == "grass")
         and not pickups.at(p.col, p.row) then
        table.insert(pickups.list, { kind = kind, col = p.col, row = p.row, x = p.x, y = p.y })
        break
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
    if p == pickup then table.remove(pickups.list, i); return KINDS[p.kind].item end
  end
end

function pickups.draw()
  love.graphics.setColor(1, 1, 1)
  for _, p in ipairs(pickups.list) do
    love.graphics.draw(sprites.itemsImage, sprites.items[KINDS[p.kind].frame],
      math.floor(p.x - 12), math.floor(p.y - 12))
  end
end

return pickups
