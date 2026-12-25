-- tests/farm_move.lua: the farm laid out like the painting (2026-12-22).
-- Can Thea walk everywhere she needs to, and do older saves come across?
-- Run from the repo folder with:  luajit tests/farm_move.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
         joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
local map, farm, clutter = require("src.map"), require("src.farm"), require("src.clutter")
local farmMove, scenes = require("src.farm_move"), require("data.cutscenes")
local T = map.TILE
farm.setup()

-- ------------------------------------------------ walking the new farm
-- Flood the farm from the porch in steps of 6 pixels, with room for her feet
local STEP, seen = 6, {}
local function free(x, y)
  if x < 0 or y < 0 or x >= map.farmWidth or y >= map.farmHeight then return false end
  local l = map.tileAt(x, y)
  if l == "~" or farm.isWater(farm.plotAt(map.tileOf(x, y))) then return false end
  for _, d in ipairs({ -5, 5 }) do if map.isSolid(x + d, y) or map.isSolid(x + d, y - 4) then return false end end
  return true
end
local cols = math.floor(map.farmWidth / STEP) + 1
local queue = { { math.floor(map.startX / STEP), math.floor(map.startY / STEP) } }
assert(free(queue[1][1] * STEP, queue[1][2] * STEP), "she can stand on the porch")
seen[queue[1][2] * cols + queue[1][1]] = true
local head = 1
while queue[head] do
  local q = queue[head]; head = head + 1
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
    local x, y = q[1] + d[1], q[2] + d[2]
    if not seen[y * cols + x] and free(x * STEP, y * STEP) then
      seen[y * cols + x] = true; queue[#queue + 1] = { x, y }
    end
  end
end
local function near(col, row, reach)          -- did she get within reach tiles of here?
  for y = math.floor((row - 0.5 - reach) * T / STEP), math.floor((row - 0.5 + reach) * T / STEP) do
    for x = math.floor((col - 0.5 - reach) * T / STEP), math.floor((col - 0.5 + reach) * T / STEP) do
      if seen[y * cols + x] then return true end
    end
  end
end
for letter, what in pairs({ w = "well", Q = "mailbox", S = "farm stand", D = "doors",
                            h = "beds", ["3"] = "shed", ["1"] = "barn" }) do
  local any = false
  for _, t in ipairs(map.find(letter)) do
    if t.row <= map.farmRows then
      any = true
      if letter ~= "1" and letter ~= "3" then
        assert(near(t.col, t.row, letter == "h" and 0.4 or 1.1), what .. " at " .. t.col .. "," .. t.row .. " can be reached")
      end
    end
  end
  assert(any, what .. " is on the farm")
end
assert(near(map.farmExit.c1, 1, 0.5), "the lane out can be reached")
for _, rep in ipairs(map.repairs) do
  assert(near(rep.tiles[1][1], rep.tiles[1][2], 1.1), rep.id .. " can be reached")
end
for _, c in ipairs(clutter.list) do assert(near(c.col, c.row, 1.1), c.id .. " can be reached") end

-- the intro walks in straight lines and never bumps into things, so its
-- path has to be clear
local at
for _, s in ipairs(scenes.intro) do
  if s[1] == "place" then at = s end
  if s[1] == "walk" then
    for i = 0, 100 do
      local c, r = at[2] + (s[2] - at[2]) * i / 100, at[3] + (s[3] - at[3]) * i / 100
      if r > 0.5 then assert(not map.isSolid((c - 0.5) * T, (r - 0.5) * T), "the intro's path is clear at " .. c .. "," .. r) end
    end
    at = s
  end
end

-- ------------------------------------------------ an older save
local function oldSave()
  local plots = {}
  for c = 11, 18 do for r = 12, 16 do plots[#plots + 1] = { col = c, row = r, soil = "hard", field = true, wet = 0, growth = 0 } end end
  for i = 1, 10 do plots[i].soil = "bed"; plots[i].crop = "base.tomato"; plots[i].growth = i; plots[i].picks = 1 end
  plots[11].soil = "bed"
  plots[#plots + 1] = { col = 30, row = 20, soil = "grass", wet = 0, growth = 5, crop = "base.squash", vines = 2, height = 1 }
  plots[#plots + 1] = { col = 31, row = 20, soil = "grass", vineOf = "30,20", growth = 0, wet = 0 }
  plots[#plots + 1] = { col = 44, row = 30, soil = "fallow", height = -1, growth = 0, wet = 0 }
  return { version = 6, day = 9, farm = { carrots = 2, plots = plots, trees = { ["5,5"] = { stump = 3 } }, rebuilt = { "base.old_pump" }, cleared = { "board_1" } },
           bag = { items = {}, built = {} }, deterrents = { { id = "base.scarecrow", col = 14, row = 11, placedDay = 4 } },
           beeHotel = { col = 10, row = 7 }, bees = { hive = { col = 20, row = 13 } },
           plants = { picked = {}, taps = { ["7,14"] = { tree = "base.sugar_maple", sap = 6 } } },
           market = { money = 10 }, plough = { col = 30, row = 30, w = 4, h = 4 } }
end
local data = oldSave()
assert(farmMove.update(data))
farm.loadData(data.farm)
local crops, beds, spots = {}, 0, {}
for _, p in ipairs(farm.plots) do
  if p.crop then crops[p.crop] = (crops[p.crop] or 0) + 1; assert(p.field and p.height == 0 and not farm.standingOn(p)) end
  if p.crop == "base.tomato" then assert(p.picks == 1 and p.growth >= 1) end
  if p.soil == "bed" then beds = beds + 1 end
  assert(not p.vineOf and not p.vines)
end
assert(crops["base.tomato"] == 10 and crops["base.squash"] == 1 and beds == 11, "every crop and bed came across")
assert(farm.plotAt(44, 30).height == 0 and next(farm.trees) == nil and farm.carrots == 2)
assert(farm.rebuilt["base.old_pump"] and farm.cleared["board_1"], "mended and cleared things stay that way")
for _, t in ipairs({ data.deterrents[1], data.beeHotel, data.bees.hive }) do
  local p = farm.plotAt(t.col, t.row)
  assert(p and not p.crop and not p.field and p.height >= 0 and not spots[p], "each has its own free spot")
  spots[p] = true
end
assert(data.bag.items["base.sap_tap"] == 1 and data.bag.items["base.maple_sap"] == 6)
assert(data.market.money == 34 and data.plough == false, "the booked field is paid back")
-- a very full old farm: more crops than there are beds
data = oldSave()
for r = 18, 32 do for c = 8, 36 do table.insert(data.farm.plots, { col = c, row = r, soil = "bed", crop = "base.carrot", growth = 1, wet = 0 }) end end
assert(farmMove.update(data)); farm.loadData(data.farm)
local n = 0
for _, p in ipairs(farm.plots) do if p.crop then n = n + 1 end end
assert(n == 11 + 435, "no crop is lost from a full farm")
-- and a save that's already on the new layout isn't touched
data = oldSave(); data.version = 32
assert(not farmMove.update(data) and #data.farm.plots == 43)

-- version 7: the fenced bed moves west with its crops, off the building line
farm.setup()
local tiles = {}
for _, p in ipairs(farm.saveData().plots) do                  -- a real save lists every tile
  p.soil, p.crop, p.field = "grass", nil, nil
  tiles[p.col .. "," .. p.row] = p
end
data = { version = 7, farm = { plots = {} }, bag = { items = {} }, beeHotel = false,
         deterrents = { { id = "base.scarecrow", col = 23, row = 29 } }, bees = { hive = { col = 24, row = 36 } } }
local function set(c, r, crop)
  local p = { col = c, row = r, soil = "bed", crop = crop, growth = 2, wet = 0, height = 0 }
  tiles[c .. "," .. r] = p
  return p
end
for c = 21, 25 do for r = 27, 31 do set(c, r, "base.carrot").field = true end end
set(21, 27, "base.squash"); set(22, 27).vineOf = "21,27"      -- a squash and its vine: 24 crops in the bed
for c = 16, 19 do set(c, 32, "base.garlic") end               -- 4 crops where the bed's fence goes
set(23, 36, "base.garlic")                                    -- 1 where the greenhouse goes
set(25, 26, "base.garlic")                                    -- and 1 where the lean-to goes
for c = 44, 50 do for r = 10, 14 do                           -- a poly tunnel clear of it stays...
  local p = set(c, r); p.cover = "base.poly_tunnel"; p.coverCorner = c == 44 and r == 10 or nil
end end
for c = 8, 14 do for r = 30, 34 do                            -- ...one reaching onto it comes down
  local p = set(c, r); p.cover = "base.poly_tunnel"; p.coverCorner = c == 8 and r == 30 or nil
end end
for _, p in pairs(tiles) do table.insert(data.farm.plots, p) end
assert(farmMove.update(data))
local seen = {}
for _, p in ipairs(data.farm.plots) do
  local key = p.col .. "," .. p.row
  assert(not seen[key], "two things on tile " .. key); seen[key] = true
end
farm.loadData(data.farm)
local carrots, garlic = 0, 0
for _, p in ipairs(farm.plots) do
  if p.crop == "base.carrot" then carrots = carrots + 1; assert(p.col >= 30 and p.col <= 34 and p.row >= 26 and p.row <= 30) end
  if p.crop == "base.garlic" then garlic = garlic + 1; assert(not p.blocked) end
end
assert(carrots == 23 and garlic == 6, "no crop is lost")
assert(farm.plotAt(30, 26).crop == "base.squash" and farm.plotAt(31, 26).vineOf == "30,26")
assert(data.deterrents[1].col == 32 and data.deterrents[1].row == 28)
local hive = data.bees.hive
assert(farm.plotAt(hive.col, hive.row) and not farm.plotAt(hive.col, hive.row).crop and not farm.plotAt(hive.col, hive.row).field)
assert(data.bag.items["base.poly_tunnel"] == 1 and farm.plotAt(46, 12).cover and not farm.plotAt(12, 34).cover)

-- versions 8 to 20: the bed stood past the old greenhouse, and she had more to carry over
farm.setup()
tiles = {}
for _, p in ipairs(farm.saveData().plots) do p.soil, p.crop, p.field = "grass", nil, nil; tiles[p.col .. "," .. p.row] = p end
data = { version = 20, bag = { items = {} }, beeHotel = false,
         farm = { plots = {}, bin = { col = 26, row = 27, scraps = 3, fibre = 0 }, cellar = { col = 24, row = 34 } },
         hens = { coop = { col = 32, row = 8 } }, deterrents = { { id = "base.scarecrow", col = 23, row = 37 } }, bees = { hive = false } }
for c = 21, 25 do for r = 35, 39 do set(c, r, "base.carrot").field = true end end
set(23, 28, "base.squash"); set(22, 28).vineOf = "23,28"       -- where the tool rack goes
set(25, 26, "base.garlic").trellis = true                      -- where the lean-to goes
for _, t in ipairs({ { 26, 27 }, { 24, 34 }, { 32, 8 } }) do set(t[1], t[2]).blocked = true; tiles[t[1] .. "," .. t[2]].soil = "grass" end
tiles["23,37"].blocked, tiles["23,37"].tired, tiles["23,37"].lastFamily = true, true, "carrot"
for _, p in pairs(tiles) do table.insert(data.farm.plots, p) end
assert(farmMove.update(data))
local used = {}
local function clear(t)
  local key = t.col .. "," .. t.row
  assert(not used[key] and farm.plotAt(t.col, t.row), "nothing else on " .. key); used[key] = true
end
clear(data.farm.bin); clear(data.farm.cellar); clear(data.hens.coop)
assert(data.deterrents[1].col == 32 and data.deterrents[1].row == 28, "the scarecrow stays in its bed")
local squash, trellis, vine
carrots = 0
for _, p in ipairs(data.farm.plots) do
  if p.crop then clear(p) end
  if p.crop == "base.carrot" then
    carrots = carrots + 1
    assert(p.col >= 30 and p.col <= 34 and p.row >= 26 and p.row <= 30)
  end
  if p.crop == "base.squash" then squash = p.col .. "," .. p.row end
  if p.crop == "base.garlic" then trellis = p.trellis end
  if p.vineOf then vine = p.vineOf end
end
local blocked = 0
for _, p in ipairs(data.farm.plots) do
  if p.blocked then blocked = blocked + 1 end
  if p.col == 32 and p.row == 28 then assert(p.blocked and p.tired and p.lastFamily == "carrot", "the soil remembers") end
  if p.col == data.farm.bin.col and p.row == data.farm.bin.row then assert(p.blocked, "nothing can be planted in the bin") end
  if p.col == data.farm.cellar.col and p.row == data.farm.cellar.row then assert(p.blocked, "or on the cellar") end
end
assert(blocked == 4, "and the tiles they left are free")
assert(carrots == 25 and squash and trellis and vine == squash, "crops, trellis and vine come along")
farm.loadData(data.farm)

-- Mum's cellar, found before 2026-12-25 on the mound behind the house, moves
-- to its spot between her garden and the house (save version 32)
do
  local first = map.regions.farm.first
  local old = {}
  for _, t in ipairs({ { 31, 17 }, { 30, 17 }, { 30, 16 }, { 31, 16 } }) do
    old[#old + 1] = { col = t[1], row = first + t[2] - 1, soil = "grass", wet = 0, height = 0, blocked = true }
  end
  local d = { version = 31, farm = { plots = old, cellar = { col = 31, row = first + 16, stock = {}, family = true } } }
  assert(farmMove.update(d))
  local spot = require("data.farm_finds").cellar.spot
  assert(d.farm.cellar.col == spot[1] and d.farm.cellar.row == first + spot[2] - 1, "Mum's cellar moves")
  local blockedAt = {}
  for _, p in ipairs(d.farm.plots) do if p.blocked then blockedAt[p.col .. "," .. p.row] = true end end
  assert(blockedAt[spot[1] .. "," .. (first + spot[2] - 1)] and not blockedAt["31," .. (first + 16)], "its tiles go with it")
end

print("All farm move checks passed.")
