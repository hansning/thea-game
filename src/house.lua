-- src/house.lua: the boxes of junk in the farmhouse (the "A" tiles in
-- src/map.lua). Thea sorts them out one at a time (A); each gives what
-- data/house.lua says (keepsakes and odds and ends), and is gone for good.
--
-- Saved as the set of boxes already sorted, by where each box stands in
-- the house (column, and row counted from the house's top row), so it
-- still works if the house moves down the map.

local map = require("src.map")
local data = require("data.house")

local house = {
  sorted = {},     -- "col,row" (row inside the house) -> true
}

local function key(col, row)
  return col .. "," .. (row - map.regions.house.first + 1)
end

function house.isSorted(col, row) return house.sorted[key(col, row)] == true end
map.boxGone = house.isSorted        -- so a sorted box no longer blocks the way

-- Is there an unsorted box at this tile?
function house.boxAt(col, row)
  return map.letter(col, row) == "A" and not house.isSorted(col, row)
end

-- How many boxes have been sorted so far
local function sortedCount()
  local n = 0
  for _ in pairs(house.sorted) do n = n + 1 end
  return n
end

-- What the next box sorted at this tile holds (data/house.lua): every
-- second box a keepsake, in order; otherwise odds and ends picked by place
function house.contentsOf(col, row)
  local n = sortedCount()
  local k = data.keepsakes[math.floor(n / 2) + 1]
  if n % 2 == 1 and k then return k end
  local i = (col * 7 + (row - map.regions.house.first) * 13) % #data.junk
  return data.junk[i + 1]
end

-- Sort a box out: returns what was in it (nil if there's no box)
function house.sort(col, row)
  if not house.boxAt(col, row) then return nil end
  local found = house.contentsOf(col, row)
  house.sorted[key(col, row)] = true
  return found
end

-- How many boxes are left, out of how many
function house.boxesLeft()
  local left, all = 0, 0
  for _, t in ipairs(map.find("A")) do
    all = all + 1
    if not house.isSorted(t.col, t.row) then left = left + 1 end
  end
  return left, all
end

function house.saveData() return house.sorted end
-- older saves: every box still full. Saves from before the house was
-- reshaped (2026-12-15, the roof lift-off) remember boxes that have moved:
-- the same number of boxes, the first ones in the house, count as sorted
-- (so nobody gets keepsakes twice).
function house.loadData(saved)
  house.sorted = {}
  local here, moved = {}, 0
  for _, t in ipairs(map.find("A")) do here[key(t.col, t.row)] = true end
  for k in pairs(saved or {}) do
    if here[k] then house.sorted[k] = true else moved = moved + 1 end
  end
  for _, t in ipairs(map.find("A")) do
    if moved <= 0 then break end
    if not house.sorted[key(t.col, t.row)] then
      house.sorted[key(t.col, t.row)] = true
      moved = moved - 1
    end
  end
end
house.sortedCount = sortedCount
function house.reset() house.sorted = {} end

return house
