-- tests/farm_finds.lua: the townsfolk's stones and Mum's hidden cellar
-- (src/farm_finds.lua). Run from the repo folder with: luajit tests/farm_finds.lua
package.path = "./?.lua;" .. package.path
love = { graphics = {}, math = { random = math.random } }
local farm, finds, data = require("src.farm"), require("src.farm_finds"), require("data.farm_finds")
local map, day, bag = require("src.map"), require("src.day"), require("src.bag")
local crops, items = require("data.crops"), require("data.items")
local function check(ok, msg) print((ok and "PASS " or "FAIL ") .. msg) if not ok then os.exit(1) end end

farm.setup()
local top = map.regions.farm.first - 1
local stone, dug = data.stones.spots[1], data.cellar.spot
local sc, sr, cc, cr = stone[1], top + stone[2], dug[1], top + dug[2]
local function centre(c, r) return (c - 0.5) * map.TILE, (r - 0.5) * map.TILE end
local hasScythe, energy = false, 50
local function target(c, r) return finds.target(farm, c, r, function() return hasScythe end, energy, function() return 3 end) end

-- nothing else starts on their tiles
for _, s in ipairs({ data.stones.spots[1], data.stones.spots[2], dug }) do
  local p = farm.plotAt(s[1], top + s[2])
  check(p and p.soil == "grass" and not farm.clutterAt(p.col, p.row) and not map.repairAt(p.col, p.row), "open grass at " .. s[1] .. "," .. s[2])
  check(map.isSolid(centre(p.col, p.row)) and farm.standingOn(p), "she can't walk through it or dig there")
end
for _, g in ipairs(data.cellar.gives) do check(items[g[1]], g[1] .. " is a real thing") end

-- the stones: read, then flowers once a day, which stay a few days
check(target(sc, sr).label == "Look", "first she looks")
check(farm.apply({ type = "readStones" }) and target(sc, sr).label == data.stones.leave, "then she can leave flowers")
check(farm.apply({ type = "leaveFlowers" }) and finds.flowers(farm), "flowers by the stones")
check(not farm.apply({ type = "leaveFlowers" }) and not target(sc, sr).label, "once a day")
local today = day.number
day.number = today + data.stones.lastDays
check(not finds.flowers(farm) and target(sc, sr).label, "they fade, and she can bring more")
day.number = today

-- the brambles: Dad's scythe, then the cellar
check(target(cc, cr).look, "without the scythe she only looks")
hasScythe = true; energy = 1
check(not target(cc, cr).label, "not when she's worn out")
energy = 50
check(target(cc, cr).label == data.cellar.label and farm.apply({ type = "cutBrambles" }), "the scythe gets through")
check(farm.cellar and farm.cellar.col == cc and farm.cellar.row == cr and bag.built["base.cellar"], "it's her cellar now")
local plot = farm.plotAt(cc, cr)
check(not farm.apply({ type = "moveCellar", plot = plot.id }), "it can't be moved")
farm.carrots = 1
check(farm.apply({ type = "store", plot = plot.id, crop = "base.carrot" }), "it keeps vegetables")
check(not target(cc, cr) and not farm.apply({ type = "cutBrambles" }), "the brambles are gone for good")
check(map.isSolid(centre(cc, cr)) and not map.isSolid(centre(cc, cr + 1)), "the cellar is solid, and there's room at its door")
for _, a in ipairs(data.cellar.also) do
  local p = farm.plotAt(a[1], top + a[2])
  check(p.blocked and finds.onCellar(p.col, p.row) and map.isSolid(centre(p.col, p.row)), "nothing grows on the rest of it")
end

-- saved and loaded
local saved = farm.saveData()
farm.setup()
check(farm.finds and not farm.finds.open and not farm.cellar, "a new farm starts overgrown")
farm.loadData(saved, false, 30)
check(farm.finds.open and farm.cellar.family and finds.flowers(farm), "a saved farm remembers")

-- a cellar of her own already: only Mum's shelf is left
farm.setup()
farm.cellar = { col = 40, row = cr, stock = {} }
farm.apply({ type = "cutBrambles" })
check(farm.cellar.col == 40 and not farm.plotAt(cc, cr).blocked, "her own cellar stays")

-- an older farm has neither
farm.setup()
saved = farm.saveData(); saved.finds = nil
farm.loadData(saved, false, 30)
check(not target(sc, sr) and not target(cc, cr) and not map.isSolid(centre(sc, sr)) and not map.isSolid(centre(cc, cr))
  and not finds.memory(farm, sc, sr, 99, true), "an older farm is left alone")

-- the memories round the farm: every one can be reached, and comes once
farm.setup()
local list, ids = require("data.farm_memories").list, {}
for _, m in ipairs(list) do
  local a, spots = m.area, 0
  for r = a[2], a[4] do for c = a[1], a[3] do
    if not map.isSolid(centre(c, top + r)) and map.heightAt(c, top + r) >= 0 then spots = spots + 1 end
  end end
  check(not ids[m.id] and spots > 8 and #m.say < 125, m.id .. ": a place she can walk to, and not too many words")
  ids[m.id] = true
end
check(not finds.memory(farm, sc, sr, 99, false), "never over other words")
check(finds.memory(farm, sc, sr, 0, true) == list[1].say, "a memory by the stones")
check(not finds.memory(farm, sc, sr, 99, true), "once")
check(finds.memory(farm, cc, cr, 0, true) == list[2].say, "one by the brambles")
check(not finds.memory(farm, 50, top + 10, 1, true), "not straight after another")
-- the first day's extras: rusty tools, seed tins, Mum's onions
farm.setup(); finds.newFarm(farm)
check(finds.onions(farm) == 3 and #farm.cropPlots() == 7, "three walking onions came back, and four sunchokes")
for _, s in ipairs(data.onions.spots) do
  local p = farm.plotAt(s[1], top + s[2])
  check(p.field and farm.isReady(p), "ready to pick")
end
for _, t in ipairs(data.tins) do
  local c, r = t.spot[1], top + t.spot[2]
  local p = farm.plotAt(c, r)
  check(p and not farm.clutterAt(c, r) and p.height >= 0 and not map.isSolid(centre(c, r)) and items[t.seeds .. "_seeds"]
    and crops[t.seeds].frost == "hardy" and crops[t.seeds].likes == "cool", t.id .. ": a tin on open ground, seeds for early spring")
  check(target(c, r).tin == t and farm.apply({ type = "openTin", id = t.id }) and not target(c, r), "opened once")
end
check(finds.rustSlow(farm, "mow") == data.rust.slow and finds.rustSlow(farm, "water") == 1, "a rusty scythe is slower")
for _ = 1, 3 do farm.apply({ type = "cleanTool", id = finds.rusty(farm).tool }) end
check(not finds.rusty(farm) and finds.rustSlow(farm, "mow") == 1, "three scrubs and they're good")
saved = farm.saveData(); farm.setup(); farm.loadData(saved, false, 30)
check(not finds.rusty(farm) and not next(farm.finds.tins) and finds.onions(farm) == 3, "and it's all remembered")

-- Mum's garden: weeds first, then the rake, the seeds and the can. No broadfork.
farm.setup(); finds.newFarm(farm)
local weeds = {}
for _, p in ipairs(farm.plots) do if p.overgrown then weeds[#weeds + 1] = p end end
check(#weeds >= 12, "at least a dozen weedy spots in Mum's garden (" .. #weeds .. ")")
local w = weeds[1]
check(farm.isTall(w) and not farm.canApply({ type = "rake", plot = w.id }) and not farm.canApply({ type = "loosen", plot = w.id }), "too weedy to rake or fork")
saved = farm.saveData(); farm.setup(); farm.loadData(saved, false, 30)
w = farm.plots[w.id]
check(w.overgrown and farm.apply({ type = "pull", plot = w.id }) and w.soil == "loose" and not w.overgrown, "weeds are saved, and pulled they leave loose soil")
check(not farm.apply({ type = "pull", plot = w.id }) and farm.apply({ type = "rake", plot = w.id }) and w.soil == "bed", "then it rakes into a bed")
finds.overgrow(farm)
check(not w.overgrown, "and the garden is only overgrown once")
print("farm finds: all good")
