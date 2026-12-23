-- tests/tiled.lua: checks the maps Hans edits in Tiled (docs/tiled.md).
-- Run from the repo folder with:  luajit tests/tiled.lua
-- Claude runs it after every map edit, before the game is rebuilt.
package.path = "./?.lua;" .. package.path
local tiled = require("src.tiled")

local failed = false
local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then failed = true end
end

local farm = tiled.load("data/maps/farm.tmx")
check(farm.width == 120 and farm.height == 96, "the farm is still 120 x 96 tiles (saves need that)")

local count = {}
for _, line in ipairs(farm.rows) do
  for ch in line:gmatch(".") do count[ch] = (count[ch] or 0) + 1 end
end
-- things the game looks for by letter: exactly one of each
for letter, what in pairs({ w = "well", Q = "mailbox", S = "farm stand", R = "tool rack" }) do
  check(count[letter] == 1, "the farm has one " .. what .. " (" .. letter .. "), found " .. (count[letter] or 0))
end
check((count.X or 0) > 0, "the farmhouse (X) is on the map")
-- the farmhouse's front door is set into the bottom of the house
local doorOnHouse = false
for r, line in ipairs(farm.rows) do
  for c = 1, #line do
    if line:sub(c, c) == "D" and (farm.rows[r - 1] or ""):sub(c, c) == "X" then doorOnHouse = true end
  end
end
check(doorOnHouse, "the farmhouse has a front door (D just below an X)")
-- the lane out: a gap of path (d) in the top fence
check(farm.rows[1]:find("dd") ~= nil, "the top fence has the gap for the lane out (two d's)")
-- the broken fence spans and dock (data/repairs.lua) sit on fence and dock tiles,
-- and the pump and cold frames on open grass
for _, rep in ipairs(require("data.repairs")) do
  for _, t in ipairs(rep.tiles) do
    local ch = farm.rows[t[2]]:sub(t[1], t[1])
    local want = ({ dock = "=", fence_gap = "f" })[rep.kind] or "[gm]"
    check(ch:find("^" .. want .. "$") ~= nil, rep.id .. " at column " .. t[1] .. ", row " .. t[2] .. " is on a " .. want .. " tile")
  end
end
check(farm.hills and #farm.hills > 0, "the farm's hills layer has hills")
for i, h in ipairs(farm.hills or {}) do
  check(h[3] > 0 and h[4] > 0 and h[4] <= 7, "hill " .. i .. " has a size and a height up to 7")
end

-- a tile Hans flipped or turned in Tiled still reads as its letter
do
  local path = os.tmpname()
  local text = io.open("data/maps/farm.tmx"):read("*a")
  text = text:gsub('source="thea_tiles.tsx"', 'source="' .. io.popen("pwd"):read("*l") .. '/data/maps/thea_tiles.tsx"')
  -- the first tile of the things layer is a fence (tile 7): flip it sideways
  text = text:gsub('(name="things".-<data encoding="csv">%s*)7,', "%1" .. string.format("%.0f", 7 + 2 ^ 31) .. ",", 1)
  local f = io.open(path, "w"); f:write(text); f:close()
  local ok, flipped = pcall(tiled.load, path)
  check(ok and flipped.rows[1]:sub(1, 1) == "f", "a flipped tile still reads as its letter")
  os.remove(path)
end

if failed then print("Some map checks failed.") os.exit(1) end
print("All map checks passed.")
