-- tests/sim.lua: a quick check of the game rules without opening a window.
-- Run from the repo folder with:  luajit tests/sim.lua
-- It fakes the few LÖVE functions the rules use, then plays scenarios.

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
-- The rules are checked with the real play values, not testing mode
require("data.testing").on = false

require("src.sprites").wear = function() end      -- (no pictures here)
local map = require("src.map")
local farm = require("src.farm")
local raccoon = require("src.raccoon")
local player = require("src.player")
local animals = require("data.animals")
local farming = require("data.farming")

farm.setup()

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

do
  local input = require("src.input")
  input.press("confirm")
  check(input.wasPressed("confirm") and input.isDown("confirm"),
    "virtual input presses a job for one update")
  input.endFrame()
  check(not input.wasPressed("confirm") and not input.isDown("confirm"),
    "virtual input clears at the end of the update")

  local screen = require("src.screen")
  screen.fit(720, 720)
  local logicalX, logicalY = screen.toLogical(360, 360)
  check(logicalX == 360 and logicalY == 360 and #screen.bars == 0,
    "square screen keeps its original fit")
  screen.fit(400, 800, { x = 10, y = 20, w = 380, h = 760 })
  logicalX, logicalY = screen.toLogical(screen.x + 190, screen.y + 190)
  check(logicalX == 360 and logicalY == 360 and #screen.bars == 2,
    "safe-area fit maps the game square and keeps portrait bars")
  check(screen.toLogical(200, 30) == nil, "screen bars are outside the logical picture")
  local touch = require("src.touch")
  touch.enableTest()
  check(#touch.layout(false) == #require("data.touch").game,
    "every touch button shows on a phone held upright")
  -- a phone held sideways: the game in the middle, A in the bottom-right bar
  screen.fit(844, 390)
  local buttonA, inBars = nil, true
  for _, b in ipairs(touch.layout(false)) do
    if b.job == "use" then buttonA = b end
    if b.x + b.size > screen.x and b.x < screen.x + screen.W * screen.scale then inBars = false end
  end
  check(inBars and buttonA and buttonA.x > 844 - 160 and buttonA.y > 390 - 120
    and buttonA.size >= 44,
    "sideways phone: buttons sit beside the game, A under the right thumb")
  local dpadFits = true
  for _, b in ipairs(touch.layout(true)) do
    if b.x < 0 or b.x + b.size > screen.x and b.x < screen.x + 100 then dpadFits = false end
  end
  check(dpadFits, "sideways phone: the menu arrows fit in the left bar")
  -- the same phone with the wide world: the picture fills the width, and the
  -- buttons stay beside the middle square where the HUD and menus are
  screen.fit(844, 390, nil, true)
  check(screen.W > screen.H and screen.x == 0 and #screen.bars == 0,
    "wide phone: the world fills the whole width")
  local squareX, squareW = screen.squareInWindow()
  local besideSquare = true
  for _, b in ipairs(touch.layout(false)) do
    if b.x + b.size > squareX and b.x < squareX + squareW then besideSquare = false end
  end
  check(besideSquare, "wide phone: buttons stay clear of the HUD square")
  -- handhelds that aren't square (no touch): the world fills the whole screen
  for _, size in ipairs({ { 640, 480 }, { 720, 480 }, { 960, 544 }, { 1280, 720 } }) do
    screen.fit(size[1], size[2], nil, true)
    check(#screen.bars == 0 and screen.W > screen.H, size[1] .. "x" .. size[2] .. " handheld: no bars")
  end
  screen.fit(3440, 1440, nil, true)
  check(#screen.bars == 2 and screen.W == 1600, "an extra-wide window stops at 20:9, with thin bars")
  screen.fit(720, 720, nil, true)
  check(screen.W == 720 and screen.scale == 1 and #screen.bars == 0,
    "back on a square screen the picture is square again")
  touch.on, touch.test = false, false
  screen.fit(720, 720)
end

local function act(t, plot, crop)
  return farm.apply({ type = t, plot = plot.id, crop = crop })
end

-- keepWet: water any planted bed that has dried out (like a careful player)
-- hour: the time of day the raccoon sees (it only comes at night)
local hour = 12
local function run(seconds, keepWet, dryRate)
  local dt = 1 / 60
  for _ = 1, math.floor(seconds / dt) do
    if keepWet then
      for _, p in ipairs(farm.plots) do if p.crop and p.wet <= 0 then act("water", p) end end
    end
    farm.update(dt, dryRate)
    raccoon.update(dt, hour)
  end
end

-- 0. The farm: mostly tall fallow grass, with an old packed field in the middle
local counts = {}
for _, p in ipairs(farm.plots) do counts[p.soil] = (counts[p.soil] or 0) + 1 end
check(counts.fallow > #farm.plots / 2, "most of the farm is fallow (" .. counts.fallow .. " of " .. #farm.plots .. ")")
check(counts.hard == 94, "the beds have 94 tiles of packed soil")
local function firstWith(soil)
  for _, p in ipairs(farm.plots) do if p.soil == soil and not p.crop then return p end end
end

-- 1. Soil stages: fallow -> mowed -> loose -> bed
local f = firstWith("fallow")
check(not act("loosen", f), "can't broadfork tall grass")
check(act("mow", f) and f.soil == "grass", "the scythe mows it")
check(not act("mow", f), "can't mow twice")
check(not act("loosen", f), "mowed grass outside a field can't be broadforked (not farmland)")
check(act("plough", f) and f.field and f.soil == "loose", "the neighbour's horses plough it into farmland")
check(not act("plough", f), "can't plough a field twice")
-- the garden shed starts broken (its door blocked); clearing it is a rebuild
do
  local shed
  for _, t in ipairs(map.find("3")) do
    local b = map.buildingAt(t.col, t.row)
    if b and b.region == "farm" then shed = b end
  end
  check(shed and shed.def.id == "base.garden_shed", "the farm has a garden shed")
  check(shed and farm.isRuined(shed.def) and #map.shapeOf(shed.col1, shed.row1) > 0, "it starts broken, and solid")
  check(farm.apply({ type = "rebuild", id = "base.garden_shed" }) and not farm.isRuined(shed.def), "clearing the door opens it")
  farm.rebuilt["base.garden_shed"] = nil
end
-- a new field is drawn between two corner stakes, any way round, sides capped
do
  local fb = farm.fieldBetween({ col = 10, row = 10 }, 6, 13, 12)
  check(fb.col == 6 and fb.row == 10 and fb.w == 5 and fb.h == 4, "two corner stakes make a 5 x 4 field")
  fb = farm.fieldBetween({ col = 10, row = 10 }, 40, 10, 12)
  check(fb.col == 10 and fb.w == 12 and fb.h == 1, "a field's side is capped at 12 tiles")
  check(farming.ploughCost(16) == 24 and farming.ploughCost(1) == farming.plough.minCost, "ploughing is priced per tile")
end
f.soil = "grass"   -- pretend it grew back short, to try the broadfork on farmland
check(act("loosen", f) and f.soil == "loose", "on farmland the broadfork loosens it")
check(act("rake", f) and f.soil == "bed", "and the rake makes a bed")

local plot = firstWith("hard")
check(not act("rake", plot), "can't rake hard ground")
check(act("loosen", plot) and plot.soil == "loose", "broadfork loosens packed soil")
check(act("rake", plot) and plot.soil == "bed", "rake makes a bed")
check(act("plant", plot, "base.carrot"), "plant a carrot in the bed")
check(not act("plant", plot, "base.carrot"), "cannot plant twice")

-- 1b. Plant anywhere: worse ground grows slower and gives fewer carrots
local wild = firstWith("fallow")
check(act("plant", wild, "base.carrot"), "you can plant straight into tall grass")
check(farm.yield(wild) < farm.yield(plot), "tall grass gives fewer carrots than a bed")
check(farming.soils.fallow.growth < farming.soils.bed.growth, "and grows slower")
farm.apply({ type = "eaten", plot = wild.id })   -- clear it again for the tests below

-- 2. Crops only grow while wet; watering lasts about half a day
local H = farming.secondsPerHour
run(20)
check(plot.growth == 0, "a dry bed doesn't grow")
check(act("water", plot) and plot.wet == farming.wetTime, "watering makes the bed wet")
local before = plot.growth
farm.update(1)
check(plot.growth > before, "a wet bed grows")
farm.update(7 * H - 1)
check(plot.wet > 0, "still wet 7 hours later on a mild day")
farm.update(1.5 * H)
check(plot.wet == 0, "dry after 8 hours: water about twice a day")
act("water", plot)
farm.update(4.5 * H, 2)
check(plot.wet == 0, "on a hot day it's dry in about 4 hours")
act("water", plot)
farm.passTime(8 * H, farming.nightDrying)
check(plot.wet > 0, "watered in the evening, it stays wet all night")
farm.apply({ type = "eaten", plot = plot.id })
for _, p in ipairs(farm.plots) do p.wet = 0 end
farm.apply({ type = "rain" })
check(plot.wet == farming.wetTime and farm.plots[1].wet == 0, "rain waters the beds (wild grass needs none)")
farm.update(10 * H, 0)
check(plot.wet == farming.wetTime, "on a rainy day nothing dries")

-- 2b. Weather is picked from the day number, so both players agree
local weather = require("src.weather")
check(weather.forDay(1).id == "base.mild", "day 1 is always mild")
local seen = {}
for n = 1, 30 do seen[weather.forDay(n).id] = true end
check(seen["base.hot"] and seen["base.rain"] and seen["base.cloudy"], "a month has hot, rainy and cloudy days")

-- 3. The raccoon only comes at night, once a night
local coon = require("data.animals")["base.raccoon"]
coon.comesEvery = 3
local nights = {}
for n = 1, 7 do raccoon.newDay(n); nights[n] = raccoon.visitedTonight and "-" or "x" end
check(table.concat(nights) == "---x--x", "it can be set to come one night in three, but never on the first")
coon.comesEvery = 1       -- every night, for the checks below
act("plant", plot, "base.carrot")
raccoon.newDay(4)      -- (the first night is always quiet)
hour = 14
run(30, true)
check(raccoon.state == "away", "no raccoon in the daytime")
hour = 21.6
run(0.1, true)
check(raccoon.state == "sneaking", "it sets out at night")
local t = 0
while raccoon.state ~= "eating" and t < 90 do run(0.1, true); t = t + 0.1 end
check(raccoon.state == "eating", "raccoon reaches the crop")
player.x, player.y = raccoon.x, raccoon.y + 20
check(raccoon.inReach(player), "raccoon is in reach from almost a tile away")
raccoon.startle("shoo", player.x)
-- (the farm is 60 tiles wide now: the run to the gate takes a while)
t = 0
while raccoon.state ~= "away" and t < 30 do run(0.5, true); t = t + 0.5 end
check(plot.crop ~= nil, "carrot survives after shooing")
check(raccoon.state == "away", "raccoon ran off the map")
run(60, true)
check(raccoon.state == "away", "and doesn't come back the same night")
check(not raccoon.raidWhileAsleep(), "or while Thea sleeps")

-- 4. If Thea sleeps before it comes, it eats one crop overnight
raccoon.newDay(2)
hour = 15
check(raccoon.raidWhileAsleep() and plot.crop == nil, "an early night means one crop eaten")

-- 5. A carrot left alone at night gets eaten, but the bed stays a bed (no-till)
raccoon.newDay(3)
act("plant", plot, "base.carrot")
hour = 22
run(60, true)   -- (a longer walk in from the gate on the bigger farm)
check(plot.crop == nil and plot.soil == "bed", "unguarded carrot eaten, bed is still a bed")

-- 6. Grow to the end in the daytime, then pick
raccoon.newDay(4)
hour = 12
act("plant", plot, "base.carrot")
plot.growth = require("data.crops")["base.carrot"].growTime * 0.8    -- (the last day of its five)
local guard = 0
while not farm.isReady(plot) and guard < 2000 do run(1, true); guard = guard + 1 end
check(farm.stage(plot) == 3, "carrot reaches stage 3")
check(act("harvest", plot), "pick the ready carrot")
check(farm.carrots == 3 and plot.crop == nil, "a raked bed gives 3 carrots, bed is empty")

-- 6b. The orange (last) stage only shows once it can be picked
act("plant", plot, "base.carrot")
plot.growth = require("data.crops")["base.carrot"].growTime * 0.9
check(farm.stage(plot) < 3 and not farm.isReady(plot), "almost-grown carrot isn't shown as ready")
farm.apply({ type = "eaten", plot = plot.id })

-- 7. The facing tile: standing below a field tile and facing up targets it
player.x, player.y = plot.x, plot.y + 24
player.facing = "up"
local fc, fr = player.facingTile()
check(fc == plot.col and fr == plot.row, "facing up from just below points at the tile")
player.facing = "down"
fc, fr = player.facingTile()
check(not (fc == plot.col and fr == plot.row), "facing away does not")

-- 8. The well blocks walking
local well = map.find("w")[1]
check(map.isSolid((well.col - 0.5) * map.TILE, (well.row - 0.5) * map.TILE), "the well is solid")

-- 9. The house: inside tiles, and the bed is solid
check(map.isInside(player.feetTile()) == false, "standing in the field is outdoors")
local bc, br = math.floor(map.bedsideX / map.TILE) + 1, math.floor(map.bedsideY / map.TILE) + 1
check(map.isInside(bc, br), "beside the bed is indoors")
local bed = map.find("B")[1]
check(map.isSolid((bed.col - 1) * map.TILE, (bed.row - 0.5) * map.TILE), "the bed is solid")
-- things fill only part of their tile: walls are thin, trees block at the trunk
local wallCol, wallRow = map.room.x / map.TILE + 1, map.room.y / map.TILE + 2
check(map.letter(wallCol, wallRow) == "W" and map.isSolid((wallCol - 1) * map.TILE + 2, (wallRow - 0.5) * map.TILE)
  and not map.isSolid((wallCol - 1) * map.TILE + 12, (wallRow - 0.5) * map.TILE), "walls are a thin strip, not a whole tile")
check(map.thingAt((bed.col - 1) * map.TILE - 10, (bed.row - 0.5) * map.TILE) == bed.col, "the bed can reach past its own tile")

-- 9b. The front door leads to the rooms, which are the same size as the house
-- outside, so its roof can lift off and show them in place (src/liftoff.lua)
local frontDoor
for _, d in ipairs(map.doors) do if d.region == "house" then frontDoor = d end end
check(frontDoor and map.letter(frontDoor.col, frontDoor.row) == "D"
  and not map.isSolid((frontDoor.col - 0.5) * map.TILE, (frontDoor.row - 0.5) * map.TILE), "the front door can be walked onto")
check(not map.isSolid(map.entryX, map.entryY) and map.isInside(map.tileOf(map.entryX, map.entryY)), "Thea lands inside the room")
local houseRows = map.regions.house.last - map.regions.house.first + 1
check(map.house.w == map.regions.house.cols * map.TILE and map.house.h == houseRows * map.TILE,
  "the rooms are the same size as the house outside (so the roof can lift off)")
do
  local liftoff = require("src.liftoff")
  local ox, oy = liftoff.offset("house")
  check(ox == map.house.x and oy == map.house.y - (map.regions.house.first - 1) * map.TILE,
    "the rooms line up with the house on the farm")
  check(liftoff.doorFor("house_up") ~= nil, "the attic shows in place too")
end
-- the barn, the greenhouse and the town's shops (data/interiors.lua): each
-- has a door, and its room sits right on its building's footprint
do
  local liftoff = require("src.liftoff")
  local ok, bad = true, nil
  for name, r in pairs(map.regions) do
   if r.liftoff then
    local entry = { region = name }
    local d = liftoff.doorFor(entry.region)
    if not (d and d.building) then ok, bad = false, entry.region
    else
      local b = d.building
      local ox, oy = liftoff.offset(entry.region)
      -- the room's first floor tile (column 2, its second row) lands on the building's top-left tile
      local fx, fy = map.TILE + ox, r.first * map.TILE + oy
      if fx ~= (b.col1 - 1) * map.TILE or fy ~= (b.row1 - 1) * map.TILE then ok, bad = false, entry.region end
      -- and Thea can stand in front of its door
      if map.isSolid(d.outX, d.outY) then ok, bad = false, entry.region .. "'s door is blocked" end
    end
   end
  end
  check(ok, "every walk-in building's room sits on its footprint" .. (bad and (" (not " .. bad .. ")") or ""))
  -- the lighthouse's spiral stairs go up to the lamp room, and the
  -- boathouse slip lets the rowboat out onto the bay (src/boat.lua)
  local stairs, slip
  for _, d in ipairs(map.doors) do
    if d.region == "in_lighthouse_up" and d.stairs then stairs = d end
    if d.region == "in_boathouse" and d.boat then slip = d end
  end
  check(stairs ~= nil, "the lighthouse has spiral stairs up to the lamp")
  local boat = require("src.boat")
  check(slip ~= nil and boat.water(map.tileOf(slip.outX, slip.outY)) and boat.water(map.tileOf(slip.inX, slip.inY))
    and boat.water(map.tileOf(boat.x, boat.y)), "the rowboat waits in the boathouse slip, which opens onto the bay")
end
check(#map.find("K") == 1, "there's a stove to cook on")
local meals = require("data.meals")
for _, m in ipairs(meals) do
  if not m.raw and (m.carrots or 0) > 0 and not m.needs then check(m.energy / m.carrots > 6, m.name .. " gives more energy per carrot than eating carrots raw") end
end

-- 10. The clock
local day = require("src.day")
check(day.clockText() == "6:00 AM" and day.daylightLeft() == 1, "the day starts at 6:00 AM with full daylight")
local bedtime = false
for _ = 1, 16 * farming.secondsPerHour * 10 do bedtime = day.update(0.1) or bedtime end
check(bedtime, "by 10 PM it's bedtime")
check(day.daylightLeft() == 0 and day.darkness() > 0.4, "it's dark at night")
day.nextMorning()
check(day.number == 2 and day.hour == farming.dayStartHour, "sleeping starts day 2 at 6 AM")

-- 11. Seasons
local S = require("data.calendar").daysPerSeason
check(day.seasonOf(1).key == "spring" and day.seasonOf(S + 1).key == "summer"
  and day.seasonOf(3 * S + 1).key == "winter" and day.seasonOf(4 * S + 1).key == "spring", "spring, summer, autumn, winter, then spring again")
check(day.seasonOf(3 * S + 1).grow == 0 and day.seasonOf(3 * S + 1).frozen, "winter ground is frozen")
check(day.seasonOf(S + 1).sunset > day.seasonOf(3 * S + 1).sunset, "summer evenings are longer than winter ones")
for n = 3 * S + 1, 4 * S do check(weather.forDay(n).id ~= "base.hot" and not weather.forDay(n).rain, "no heat waves or rain in winter") end
raccoon.newDay(36, 17, "base.snow")
hour = 21
run(1)
check(raccoon.state == "away" and not raccoon.raidWhileAsleep(), "the raccoon stays in its den on a snowy night")

-- 12. Crafting and mulch
local bag = require("src.bag")
local recipes = require("data.recipes")
check(not bag.craft(recipes[1]), "can't make mulch without fibre")
bag.add("base.fibre", 3)
check(bag.craft(recipes[1]) and bag.count("base.mulch") == 2 and bag.count("base.fibre") == 0, "3 fibre makes 2 mulch")
bag.add("base.wood", 2); bag.add("base.stone", 3)
check(bag.craft(recipes[2]) and not bag.craft(recipes[2]), "the bigger can is built once")
local a, b = firstWith("bed"), nil
for _, p in ipairs(farm.plots) do if p.soil == "bed" and p ~= a then b = p end end
check(act("mulch", a) and not act("mulch", a), "mulch a bed once")
act("water", a); act("water", b)
farm.update(6 * H)
farm.update(6 * H)
check(a.wet > 0 and b.wet == 0, "mulched ground stays wet longer")

-- 13. Insects follow their seasons and hours
local insects = require("src.insects")
local kinds = require("data.insects")
day.number, day.hour = 2, 12
weather.setDay(2)
check(insects.isOut(kinds["base.bumblebee"]) or weather.today.id ~= "base.mild", "bees are out on a spring day")
day.hour = 21
check(not insects.isOut(kinds["base.firefly"]), "no fireflies in early spring")
day.number, day.hour = require("data.calendar").partStart(8), 21
weather.setDay(day.number)
check(insects.isOut(kinds["base.firefly"]) or weather.today.rain, "fireflies glow from late spring")
day.number, day.hour = S + 5, 21
weather.setDay(S + 5)
check(insects.isOut(kinds["base.firefly"]), "fireflies glow on a summer evening")
day.hour = 12
check(not insects.isOut(kinds["base.firefly"]), "but not at noon")
day.number = 3 * S + 5
check(not insects.isOut(kinds["base.bumblebee"]) and not insects.isOut(kinds["base.monarch"]), "no insects in winter")

-- 14. Saving: a fake file system in memory stands in for the SD card
local files = {}
love.filesystem = {
  getInfo = function(n) return files[n] and {} or nil end,
  read = function(n) return files[n] end,
  write = function(n, text) files[n] = text; return true end,
  remove = function(n) files[n] = nil end,
}
-- 13. Trees: their trunks are solid, and windy days bring branches under them
local pickups = require("src.pickups")
check(#map.trees >= 4, "there are trees on the farm")
local tree = map.trees[1]
check(map.isSolid((tree.col - 0.5) * map.TILE, (tree.row - 0.5) * map.TILE), "a tree trunk can't be walked through")
check(not map.isSolid((tree.col - 1) * map.TILE + 2, (tree.row - 1) * map.TILE + 2), "the corner of a tree's tile is open")
check(farm.plotAt(tree.col, tree.row) == nil, "nothing gets planted in a tree trunk")
local function branchesNearTrees()
  local n, far = 0, 0
  for _, p in ipairs(pickups.list) do
    if p.kind == "branch" then
      local near = false
      for _, t in ipairs(map.trees) do
        if math.abs(p.col - t.col) <= 2 and p.row >= t.row and p.row - t.row <= 2 then near = true end
      end
      if near then n = n + 1 else far = far + 1 end
    end
  end
  return n, far
end
pickups.newDay(5, false, true)
local windyNear, windyFar = branchesNearTrees()
local farmTrees = 0      -- (trees in the test scenes have no farm ground to drop on)
for _, t in ipairs(map.trees) do if map.regionOfRow(t.row) == "farm" then farmTrees = farmTrees + 1 end end
check(windyNear >= farmTrees and windyFar == 0, "windy day: branches fall under the trees (" .. windyNear .. ")")
pickups.newDay(5, false, false)
local calmNear = branchesNearTrees()
check(calmNear <= 1, "calm day: at most one branch")
local hasWindy = false
for _, w in ipairs(require("data.weather")) do if w.wind then hasWindy = true end end
check(hasWindy, "there is windy weather")

local save = require("src.save")
check(save.load() == nil, "no save at first")
local wet = firstWith("bed")
check(save.write({ day = 3, farm = farm.saveData() }), "save day 3")
check(save.write({ day = 4, farm = farm.saveData() }), "save day 4")
local loaded = save.load()
check(loaded and loaded.day == 4, "loading picks the newest save")
check((function()
  for _, p in ipairs(loaded.farm.plots) do if p.col == wet.col and p.row == wet.row then return p.soil == "bed" end end
end)(), "plot soil comes back")
-- the power cuts out while writing day 5: that file is cut short
local before = {}
for k, v in pairs(files) do before[k] = v end
save.write({ day = 5, farm = farm.saveData() })
for k, v in pairs(files) do
  if v ~= before[k] then files[k] = v:sub(1, math.floor(#v / 2)) end
end
check(save.load().day == 4, "a half-written save is ignored; day 4 is still there")
-- loading puts the farm back the way it was
farm.plots[wet.id].soil = "fallow"
farm.loadData(save.load().farm)
check(farm.plots[wet.id].soil == "bed", "farm.loadData restores the plots")
save.clear()
check(save.load() == nil, "clearing removes the saves")
local defaultOptions = save.loadOptions()
check(defaultOptions.music == 7 and defaultOptions.sound == 7 and defaultOptions.showHints,
  "options start at their safe defaults")
check(save.writeOptions({ music = 3, sound = 9, showHints = false }), "options write and read back")
save.clear()
local loadedOptions = save.loadOptions()
check(loadedOptions.music == 3 and loadedOptions.sound == 9 and not loadedOptions.showHints,
  "options persist separately from the farm")
check(not save.writeOptions({ music = 11, sound = 9, showHints = false }), "invalid volume is rejected")

local title = require("src.title")
local function pressed(action)
  return { wasPressed = function(name) return name == action end }
end
-- The start screen: Play leads to three save spots; an empty one goes straight to
-- choosing who comes home (Thea is first) and her old job, then starts there
do
  local did
  local function context(first, showQuit)
    local spots = { first or { status = "empty" }, { status = "empty" }, { status = "empty" }, testing = { status = "empty" } }
    return { spots = spots, readSpots = function() end, options = defaultOptions, showQuit = showQuit,
      onQuit = function() did = "quit" end, onContinue = function(spot) did = "continue " .. spot end,
      onNewGame = function(spot, choices) did = "new " .. spot .. " " .. (choices and choices.hero .. " " .. choices.pet or "") end }
  end
  local function play(ctx, ...)
    local menu = {}
    did = nil
    for _, job in ipairs({ ... }) do title.update(menu, pressed(job), ctx) end
    return menu
  end
  local menu = play(context(), "confirm", "confirm", "confirm", "confirm")
  check(menu.titlePage == "pet" and menu.petIndex == 1 and not did, "cat person or dog person comes last")
  play(context(), "confirm", "confirm", "confirm", "confirm", "confirm")
  check(did == "new 1 thea base.barn_cat", "an empty spot starts a new game there")
  check(play(context(), "confirm", "confirm", "confirm").jobIndex == 1,
    "a job is chosen as soon as the job page shows (it's drawn before its first update)")
  play(context(), "confirm", "down", "down", "confirm", "confirm", "confirm", "down", "confirm")
  check(did == "new 3 thea base.farm_dog", "the third spot starts in the third spot")
  local farmThere = { status = "saved", summary = {} }
  play(context(farmThere), "confirm", "confirm", "confirm")
  check(did == "continue 1", "a spot with a farm carries on")
  menu = play(context(farmThere), "confirm", "confirm", "down", "confirm")
  check(menu.titlePage == "confirm" and not did, "starting over asks first")
  play(context(farmThere), "confirm", "confirm", "down", "confirm", "confirm")
  check(not did, "and No is the answer it offers")
  play(context(farmThere), "confirm", "confirm", "down", "confirm", "up", "confirm", "confirm", "confirm", "confirm")
  check(did == "new 1 thea base.barn_cat", "Yes starts over, after the hero, the job and the pet")
  menu = play(context({ status = "newer" }), "confirm", "confirm")
  check(menu.titlePage == "spots" and not did, "a farm from a newer game is left alone")
  play(context(), "down", "confirm")
  check(did == "new testing ", "testing mode starts a testing farm")
  play(context(nil, true), "up", "confirm")
  check(did == "quit", "the desktop title menu can quit")
  menu = play(context(), "up", "confirm")
  check(menu.titlePage == "options", "the web title menu hides Quit")
end
-- Each spot has its own files
do
  for i = 1, save.SPOTS do
    save.use(i)
    check(save.peek(i).status == "empty", "spot " .. i .. " starts empty")
    save.write({ day = i, summary = { name = "N" .. i } })
  end
  save.use(2)
  save.clear()
  check(save.peek(2).status == "empty" and save.peek("testing").status == "empty", "starting over clears its own spot")
  save.use(3)
  check(save.load().day == 3 and save.peek(1).summary.name == "N1", "and leaves the other farms alone")
  files["thea-game1-a.sav"], files["thea-game1-b.sav"] = "return {", nil
  check(save.peek(1).status == "broken", "a farm that can't be read says so")
  for i = 1, save.SPOTS do save.use(i); save.clear() end
  save.use("testing")
end
local optionState = { optionsIndex = 1 }
local adjustable = { music = 10, sound = 0, showHints = true }
title.updateOptions(optionState, pressed("right"), { options = adjustable })
optionState.optionsIndex = 3
title.updateOptions(optionState, pressed("left"), { options = adjustable })
check(adjustable.music == 10 and not adjustable.showHints,
  "option adjustments stay in range and toggle button hints")
local pause = require("src.pause")
local pauseState = { menu = "pause", menuIndex = 1 }
pause.update(pauseState, pressed("confirm"), {})
check(pauseState.menu == nil, "Resume closes the pause menu")
local quitSelected = false
pauseState = { menu = "pause", menuIndex = 4 }  -- (after "Watch the intro")
pause.update(pauseState, pressed("confirm"), {
  onSaveQuit = function() quitSelected = true end,
})
check(quitSelected, "Save and quit calls the save-and-title hook")
pauseState = { menu = "options", optionsIndex = 1 }
pause.update(pauseState, pressed("back"), { options = adjustable })
check(pauseState.menu == "pause", "options return to the pause menu")
local controls = require("data.controls")
check(#controls.fps.pad == 0 and controls.fps.keys[1] == "f1"
  and controls.pause.pad[1] == "back" and controls.pause.keys[1] == "escape",
  "pause uses Select/Escape and speed tests stay keyboard-only")

-- 14. Old saves (version 1) kept plots in list order, and back then the tree
-- tiles were plots too. They must still land on the right tiles.
farm.setup()
local oldOrder = {}
for _, letter in ipairs({ "g", "m", "h", "M", "P" }) do
  -- (only the farm's own tiles: the village and the wild places use these letters too)
  for _, t in ipairs(map.find(letter)) do if t.row <= map.farmRows then table.insert(oldOrder, t) end end
end
table.sort(oldOrder, function(a, b) return a.row < b.row or (a.row == b.row and a.col < b.col) end)
local lastIndex = #oldOrder                     -- the bottom-right plot, after every tree
local last = oldOrder[lastIndex]
local v1plots = {}
for i = 1, #oldOrder do v1plots[i] = { soil = "fallow", wet = 0, growth = 0 } end
v1plots[lastIndex].soil = "bed"
files["thea-slot1.sav"] = 'return { version = 1, count = 1, day = 2, farm = { carrots = 0, plots = '
  .. "{" .. string.rep('{ soil = "fallow" },', lastIndex - 1) .. '{ soil = "bed" } } } }\n-- end of save\n'
local v1 = save.load()
check(v1 and v1.version == 1, "a version 1 save still loads")
check(files["thea-backup-v1.sav"] ~= nil, "an old save is backed up before it's changed")
farm.loadData(v1.farm, v1.version == 1 and v1.beeHotel == nil)
check(farm.plotAt(last.col, last.row).soil == "bed", "old plot data lands on the right tile")
check(farm.plotAt(last.col, last.row).field, "an old save's worked beds count as farmland")
check(not farm.plotAt(oldOrder[1].col, oldOrder[1].row).field, "an old save's grass isn't farmland")
-- new saves remember each plot by column and row
check(save.write({ day = 3, farm = farm.saveData() }), "save after loading an old one")
local v2 = save.load()
check(v2.version == save.VERSION and v2.farm.plots[1].col ~= nil, "plots are saved with their place")
save.clear()

-- 15. Terrain: the shovel digs a pond, earth fills it and builds up; the
-- axe fells a tree that grows back. All through farm.apply, and saved.
farm.setup()
local spot = farm.plotAt(20, 5)
check(spot.height == 0, "ground starts level")
check(farm.apply({ type = "dig", plot = spot.id }) and farm.isSunk(spot) and not farm.isWater(spot), "digging makes a hole, not a pond")
check(not farm.apply({ type = "plant", plot = spot.id, crop = "base.carrot" }), "can't plant in a hole")
check(farm.apply({ type = "pile", plot = spot.id }) and spot.height == 0 and spot.soil == "loose" and not spot.dry and not spot.under,
  "the earth goes back in")
for _ = 1, 3 do farm.growWild(false) end
check(spot.soil == "grass", "and three mornings later it's grass again")
farm.apply({ type = "dig", plot = spot.id })
check(farm.apply({ type = "pour", plot = spot.id }) and farm.isWater(spot), "a can of water makes the hole a pond")
local beside = farm.plotAt(21, 5)
check(farm.apply({ type = "dig", plot = beside.id }) and farm.isWater(beside), "a hole beside a pond fills by itself")
farm.apply({ type = "pile", plot = beside.id })
check(not farm.apply({ type = "dig", plot = spot.id }), "a pond can't go deeper")
farm.apply({ type = "pile", plot = spot.id }); farm.apply({ type = "pile", plot = spot.id })
check(spot.height == 1, "earth fills the pond and makes a mound")
check(farm.heightAt(3, 18) == -1, "the farm starts with a pond")
local tree = map.trees[1]
for i = 1, 3 do farm.apply({ type = "chop", col = tree.col, row = tree.row, day = 4 }) end
check(farm.isStump(tree.col, tree.row) and farm.lastFelled, "three chops fell a tree")
check(not farm.apply({ type = "chop", col = tree.col, row = tree.row, day = 4 }), "a stump can't be chopped")
local data = farm.saveData()
do
  local raised = farm.version
  farm.setup()
  check(farm.version ~= raised, "a new farm invalidates cached heights")
  local fresh = farm.version
  farm.loadData(data)
  check(farm.version ~= fresh, "loading raised ground invalidates cached heights")
end
check(farm.plotAt(20, 5).height == 1 and farm.isStump(tree.col, tree.row), "heights and stumps are saved")
farm.regrowTrees(4 + farming.tree.regrowDays)
check(not farm.isStump(tree.col, tree.row), "the stump grows back into a tree")

-- 16. Taming: the barn cat starts tame; a cottontail visits by day, tires
-- out after a couple of sweeps, and a tired one trusts food much more
love.math = love.math or { random = function(a, b) return math.random(a, b) end }
local critters = require("src.critters")
critters.reset(); critters.newDay()
local cat, bunny, fox = critters.get("base.barn_cat"), critters.get("base.cottontail"), critters.get("base.red_fox")
check(cat.tame and cat.state ~= "away", "the barn cat starts tame and on the farm")
critters.update(0.1, 12, { x = 100, y = 100 }, true)
check(bunny.state ~= "away" and fox.state == "away", "at noon the cottontail visits, the fox doesn't")
check(cat.state == "wander", "at home, the cat wanders the farm on her own")
critters.callPets()
critters.update(0.1, 12, { x = 100, y = 100 }, true)
check(cat.state == "follow", "when Thea sweeps at a wild animal, the cat comes to her side")
critters.update(cat.def.comeTime + 1, 12, { x = 100, y = 100 }, true)
critters.update(0.1, 12, { x = 100, y = 100 }, true)
check(cat.state == "wander", "a little later she goes back to pottering about")
critters.place = "outside"
critters.update(0.1, 12, { x = 100, y = 100 }, true)
check(cat.state == "follow", "in the open world (later), she follows Thea")
critters.place = "home"
for i = 1, bunny.def.stamina do critters.tire(bunny, bunny.x - 10, bunny.y) end
check(bunny.state == "resting", "enough gentle sweeps and it sits down to rest")
check(critters.feed(bunny) == "tamed", "one carrot while it rests wins it over")
check(critters.feed(fox) == "closer" and fox.trust == 1, "a carrot to a lively animal counts once")
local saved = critters.saveData()
critters.loadData(saved)
check(critters.get("base.cottontail").tame and critters.get("base.red_fox").trust == 1, "trust and tame animals are saved")
critters.loadData(nil)
check(critters.get("base.barn_cat").tame and not critters.get("base.cottontail").tame, "an older save starts with just the cat")
critters.update(0.1, 23.5, { x = 100, y = 100 }, true)
-- The cat keeps to Thea's side, and only counts as "in reach" when she faces it
local thea = { x = 200, y = 200, facingVector = function() return 1, 0 end }
thea.distanceTo = function(x, y) return math.sqrt((thea.x - x) ^ 2 + (thea.y - y) ^ 2) end
critters.newDay(); cat = critters.get("base.barn_cat"); critters.update(0.1, 12, thea, true)
for _ = 1, 200 do critters.update(0.05, 12, thea, true) end
check(math.abs(cat.y - thea.y) > 12, "the cat sits beside Thea, not in front of her")
check(critters.inReach(thea) ~= cat, "the cat at her side doesn't take the A button")
cat.x, cat.y = thea.x + 18, thea.y
check(critters.inReach(thea) == cat, "facing the cat, she can pet it")

-- 17. Grass grows back: mowed grass turns tall, then into a wildflower meadow
farm.setup()
local g
for _, p in ipairs(farm.plots) do if p.soil == "fallow" and not p.crop and p.height >= 0 then g = p; break end end
local meadows = 0
for _, p in ipairs(farm.plots) do if p.soil == "meadow" then meadows = meadows + 1 end end
check(meadows > 0, "some old fields start out as meadow")
farm.apply({ type = "mow", plot = g.id })
check(g.soil == "grass" and g.wild == 0, "mowing cuts it short")
for _ = 1, farming.wild.tallAfter do farm.growWild(false) end
check(g.soil == "fallow", "left alone, mowed grass grows tall again")
farm.growWild(true)
check(g.soil == "fallow" and g.wild == farming.wild.tallAfter, "nothing grows in winter")
for _ = farming.wild.tallAfter + 1, farming.wild.meadowAfter do farm.growWild(false) end
check(g.soil == "meadow", "tall grass left long enough becomes a wildflower meadow")
check(farm.apply({ type = "mow", plot = g.id }) and farm.lastMowedMeadow and g.soil == "grass",
  "the scythe cuts a meadow back to grass")
local bedPlot = farm.plots[1]
bedPlot.soil = "bed"
for _ = 1, 20 do farm.growWild(false) end
check(bedPlot.soil == "bed", "worked soil doesn't turn back to grass")
local saved2 = farm.saveData(); farm.setup(); farm.loadData(saved2)
check(farm.plots[g.id].wild == g.wild and farm.plots[g.id].soil == g.soil, "how wild the grass is gets saved")

-- 18. Any crop can be planted; picked ones that aren't carrots are named, not counted as carrots
farm.setup()
local tp
for _, p in ipairs(farm.plots) do if p.soil == "hard" then tp = p; break end end
check(farm.apply({ type = "plant", plot = tp.id, crop = "base.tomato" }), "a tomato can be planted")
tp.growth = require("data.crops")["base.tomato"].growTime
local carrotsBefore = farm.carrots
check(farm.apply({ type = "harvest", plot = tp.id }) and farm.lastPickedCrop == "base.tomato"
  and farm.carrots == carrotsBefore, "picking tomatoes doesn't count them as carrots")
for id, c in pairs(require("data.crops")) do
  check(c.row and c.growTime > 0, id .. " has a picture row and a growing time")
end

-- 19. Selling and buying: the stand sells overnight; seeds come by mail and run out
local market = require("src.market")
bag.items = {}
market.reset()
check(market.money == 20 and market.seeds("base.carrot") == 10, "a new farm starts with $20 and 10 carrot seeds")
check(not market.order("base.squash") or market.money == 16, "a packet costs money")
check(market.orderedCount("base.squash") == 1 and market.seeds("base.squash") == 0, "ordered seeds don't come straight away")
-- Cheap crops sell bunched at $5 (Hans): a quart holds several tomatoes
local per = market.price("base.tomato").per
market.putOut("base.tomato", 2 * per + 1)
local n, value = market.standTotal()
check(per > 1 and n == 2 and value == 10, "two quarts of tomatoes on the stand fetch $10")
check(market.overnight() == 10 and market.money == 26, "overnight they sell and the money goes in the box")
check(market.stand["base.tomato"] == 1, "the odd tomato stays on the stand for next time")
market.stand = {}
-- The price formula (data/market.lua): anything under $5 is bunched to $5,
-- the rest sells one at a time in whole dollars; a squash is $10 to $20
local prices = require("data.market")
for id, p in pairs(prices.crops) do
  check(p.sell >= 5 and p.sell == math.floor(p.sell) and (p.per == 1 or p.sell == 5),
    id .. " sells for whole dollars, $5 or more")
end
local sq = prices.crops["base.squash"].sell
check(sq >= 10 and sq <= 20 and prices.crops["base.green_bean"].per > 1, "a squash is $10 to $20; beans go by the quart")
check(market.dollars(12) == "$12" and market.dollars(2.5) == "$2.50", "money shows as $12 or $2.50")
check(market.hasMail() and market.collectMail() == 1 and market.seeds("base.squash") == 6,
  "next morning the squash seeds are in the mailbox")
for _ = 1, 20 do market.order("base.carrot") end
check(market.money >= 0, "you can't spend more than you have")
local saved3 = market.saveData(); market.money = 0; market.loadData(saved3)
check(market.money == saved3.money, "money is saved")
market.loadData(nil)
check(market.money == 20, "an older save gets the starting money")

-- 20. Scarecrows keep the raccoon off nearby crops, until it gets used to them
local deterrents = require("src.deterrents")
local ddefs = require("data.deterrents")
farm.setup(); deterrents.reset()
local cp
for _, p in ipairs(farm.plots) do if p.soil == "hard" and not p.blocked then cp = p; break end end
local function plantHere() cp.crop, cp.growth = nil, 0; check(act("plant", cp, "base.carrot"), "a carrot to guard") end
plantHere()
local sc = deterrents.place("base.scarecrow", cp.col + 1, cp.row, 10)
check(deterrents.strength(sc, 10) == 1 and deterrents.strength(sc, 12) == 1, "a new scarecrow works fully for a few nights")
check(deterrents.strength(sc, 14) < 1 and deterrents.strength(sc, 14) > 0, "then it starts to wear off")
check(deterrents.strength(sc, 10 + ddefs["base.scarecrow"].freshNights + ddefs["base.scarecrow"].fadeNights) == 0,
  "after about a week the raccoon ignores it")
raccoon.newDay(10)
check(not raccoon.raidWhileAsleep() and cp.crop and raccoon.lastNight == "scared",
  "on its first night the scarecrow scares the raccoon off")
-- awake: the raccoon heads for the guarded crop and gets a fright on the way
raccoon.newDay(11); hour = 22
local frightened
for _ = 1, 600 do run(0.1, true); if raccoon.state == "startled" then frightened = true end; if raccoon.state == "away" and frightened then break end end
check(frightened and raccoon.scare == "scarecrow" and cp.crop, "watching at night: the raccoon jumps and runs, the crop is fine")
-- a week later it walks right past
raccoon.newDay(20)
check(raccoon.raidWhileAsleep() and raccoon.passedBy == sc, "a week on, it walks right past the old scarecrow")
-- moving it makes it new again
plantHere()
deterrents.remove(sc)
sc = deterrents.place("base.scarecrow", cp.col, cp.row + 1, 20)
raccoon.newDay(20)
check(not raccoon.raidWhileAsleep() and cp.crop, "moved to a new spot, it works again")
-- a crop outside its reach is still fair game: the raccoon goes for that one instead
local far
for _, p in ipairs(farm.plots) do
  if p.soil == "hard" and not p.blocked and math.abs(p.col - sc.col) > 4 then far = p; break end
end
check(act("plant", far, "base.carrot"), "a carrot far from the scarecrow")
raccoon.newDay(21)
check(raccoon.raidWhileAsleep() and far.crop == nil and cp.crop, "it eats the unguarded carrot and leaves the guarded one")
local savedD = deterrents.saveData(); deterrents.reset(); deterrents.loadData(savedD)
check(#deterrents.list == 1 and deterrents.list[1].placedDay == 20, "scarecrows are saved with the day they were set down")
deterrents.loadData(nil)
check(#deterrents.list == 0, "an older save has no scarecrows")

-- 20b. The raccoon gets used to a whole kind of deterrent; swapping kinds helps
local weatherMod = require("src.weather")
local realToday = weatherMod.today
weatherMod.today = { id = "base.sunny" }
deterrents.reset()
local fresh = deterrents.place("base.scarecrow", cp.col + 1, cp.row, 30)
local chime = deterrents.place("base.wind_chime", cp.col - 1, cp.row, 30)
check(deterrents.wariness("base.raccoon", "sight") == 1, "at first the raccoon is wary of scarecrows")
check(deterrents.wariness("base.cottontail", "sight") == 0, "an animal with no pest entry ignores deterrents")
check(deterrents.strength(chime, 35) == 0 and deterrents.strength(fresh, 35) > 0, "a wind chime wears off in its spot sooner than a scarecrow")
weatherMod.today = { id = "base.windy", wind = true }
check(deterrents.strength(chime, 35) == 1, "but on a windy day it clatters like new")
weatherMod.today = { id = "base.sunny" }
for _ = 1, 6 do deterrents.endNight("base.raccoon", "sight") end
check(deterrents.wariness("base.raccoon", "sight") == 1, "six nights of scarecrows: still wary")
for _ = 1, 6 do deterrents.endNight("base.raccoon", "sight") end
check(deterrents.wariness("base.raccoon", "sight") == 0 and deterrents.strength(fresh, 30) == 0,
  "twelve nights of scarecrows: even a freshly moved one doesn't bother it")
check(deterrents.strength(chime, 30) == 1, "a wind chime is a different kind, so it still works")
local savedU = deterrents.saveUsed(); deterrents.loadUsed(nil)
check(deterrents.wariness("base.raccoon", "sight") == 1, "an older save: the raccoon isn't used to anything")
deterrents.loadUsed(savedU)
check(deterrents.wariness("base.raccoon", "sight") == 0, "what it's used to is saved")
for _ = 1, 6 do deterrents.endNight("base.raccoon", "sound") end
check(deterrents.wariness("base.raccoon", "sight") == 1, "a week of wind chimes and it's forgotten about scarecrows")
check(deterrents.wariness("base.raccoon", "sound") == 1 - (6 - 4) / 4, "and it's half used to chimes")
-- a real night: scared off by the scarecrow, it gets a little more used to scarecrows
deterrents.reset(); deterrents.place("base.scarecrow", cp.col + 1, cp.row, 40)
plantHere()
raccoon.newDay(40)
check(not raccoon.raidWhileAsleep() and raccoon.lastNight == "scared", "a scarecrow scares it off on night 40")
raccoon.newDay(41, nil, nil, true)
check(deterrents.used["base.raccoon"].sight == 1, "next morning, it's one night more used to scarecrows")
raccoon.newDay(41)
check(deterrents.used["base.raccoon"].sight == 1, "loading a game doesn't count as a night")
weatherMod.today = realToday
deterrents.reset()

-- 22. Crop habits: frost, picking again, squash vines, seasons
farm.setup()
local crops22 = require("data.crops")
local function freshPlot(skip)
  for _, p in ipairs(farm.plots) do
    if p.soil == "hard" and not p.crop and not p.vineOf and not p.blocked and p ~= skip then return p end
  end
end
local tom, car = freshPlot(), nil
act("plant", tom, "base.tomato"); car = freshPlot(); act("plant", car, "base.carrot")
check(farm.apply({ type = "frost" }) and tom.crop == nil and car.crop == "base.carrot",
  "frost kills the tender tomato; the hardy carrot lives")
check(farm.lastFrosted["base.tomato"] == 1, "the game knows what the frost took")
-- repeat picking: green beans give 5 pickings, then they're done
local bean = freshPlot()
act("plant", bean, "base.green_bean")
local bdef = crops22["base.green_bean"]
for i = 1, bdef.picks do
  bean.growth = bdef.growTime
  check(act("harvest", bean), "beans picked, time " .. i)
end
check(bean.crop == nil, "after " .. bdef.picks .. " pickings the beans are finished")
local tom2 = freshPlot(); act("plant", tom2, "base.tomato"); tom2.growth = crops22["base.tomato"].growTime
act("harvest", tom2)
check(tom2.crop == "base.tomato" and not farm.isReady(tom2) and farm.picksLeft > 0, "after a picking, the tomato grows more")
-- squash: past half grown, a vine reaches into an empty neighbour
farm.setup()
local sq
for _, p in ipairs(farm.plots) do
  local r = farm.plotAt(p.col + 1, p.row)
  if p.soil == "hard" and r and r.soil == "hard" then sq = p; break end
end
act("plant", sq, "base.squash")
local sdef = crops22["base.squash"]
sq.wet = 999
farm.update(sdef.growTime * 1.5)
local vine = farm.plotAt(sq.col + 1, sq.row)
check(sq.vines == 1 and vine.vineOf ~= nil, "a half-grown squash sends a vine into the next tile")
check(not farm.canApply({ type = "plant", plot = vine.id, crop = "base.carrot" }), "you can't plant on the vine")
sq.growth = sdef.growTime
local full = farm.yield(sq)
act("harvest", sq)
check(vine.vineOf == nil, "picking the squash clears its vine")

-- seasons: a warm crop crawls in spring, a cool one slows in summer
farm.season = "spring"
check(farm.seasonFit("base.tomato") == 0.5 and farm.seasonFit("base.carrot") == 1, "spring: tomatoes slow, carrots happy")
farm.season = "summer"
check(farm.seasonFit("base.tomato") == 1 and farm.seasonFit("base.carrot") < 1, "summer: tomatoes happy, carrots slow")
farm.season = nil

-- 21. Testing mode (data/testing.lua) tops up money; switched off, the real values are back
local testing = require("data.testing")
testing.on = true
market.reset()
check(market.money >= testing.money, "testing mode: lots of money")
testing.on = false
market.money = 0; market.reset()
check(market.money == 20, "testing mode off: the real starting money")

-- 23. Friends help on the farm (data/animals.lua "job")
farm.setup(); critters.reset(); critters.newDay()
local bun23, fox23 = critters.get("base.cottontail"), critters.get("base.red_fox")
local function tallCount()
  local n = 0
  for _, p in ipairs(farm.plots) do if p.soil == "fallow" then n = n + 1 end end
  return n
end
local before = tallCount()
check(#critters.morningJobs(false) == 0 and tallCount() == before, "a wild cottontail doesn't help")
bun23.tame = true; bun23.x, bun23.y = 300, 200
local news = critters.morningJobs(false, 3)
check(#news == 1 and tallCount() == before - 2, "a tame cottontail nibbles 2 patches of tall grass each morning")
check(#critters.morningJobs(true) == 0, "in winter there's nothing to nibble")
-- Training is saved separately from trust, and one lesson per day raises skill.
farm.setup()
critters.reset(); critters.newDay()
bun23 = critters.get("base.cottontail")
bun23.tame = true; bun23.x, bun23.y = 300, 200
for day = 1, 3 do
  check(critters.practise(bun23, day) == (day == 3 and "level" or "lesson"),
    "cottontail lesson " .. day .. " counts toward skill")
end
check(bun23.skill == 1 and bun23.lessons == 0, "three lessons on three days raise cottontail to skill 1")
check(critters.practise(bun23, 3) == "done", "a second lesson on the same day is refused")
local savedTraining = critters.saveData()
critters.loadData(savedTraining, 3)
bun23 = critters.get("base.cottontail")
check(bun23.skill == 1 and bun23.lessons == 0 and bun23.lastLesson == 3,
  "training skill, lesson progress and last lesson survive save round-trips")
local trainedBefore = tallCount()
local trainedNews = critters.morningJobs(false, 3)
check(#trainedNews == 1 and tallCount() == trainedBefore - 3,
  "skill 1 makes the cottontail mow 3 patches next morning")
local guarded, nights = 0, 20
check(critters.nightGuard(2) == nil, "a wild fox guards nothing")
fox23 = critters.get("base.red_fox")
fox23.tame = true
check(critters.nightGuard(36) == fox23,
  "fox skip days use a separate deterministic pattern from guard nights")
for n = 1, nights do if critters.nightGuard(n) then guarded = guarded + 1 end end
check(guarded >= 7 and guarded <= 13, "a tame fox guards about half the nights (" .. guarded .. " of " .. nights .. ")")
local night
for n = 1, nights do if critters.nightGuard(n) then night = n; break end end
local p23
for _, p in ipairs(farm.plots) do if p.soil == "hard" and not p.blocked then p23 = p; break end end
act("plant", p23, "base.carrot")
raccoon.newDay(night, 20, "base.clear")
check(raccoon.raidWhileAsleep() == false and raccoon.lastNight == "scared" and raccoon.scaredBy.animal,
  "on a fox night, the raccoon turns back")
local off
for n = 2, nights do if not critters.nightGuard(n) then off = n; break end end
raccoon.newDay(off, 20, "base.clear")
check(raccoon.raidWhileAsleep() == true, "on other nights the raccoon still comes")
critters.reset()

-- 24. Catching (data/catching.lua): the bug net and the crate
local catching = require("src.catching")
local insects24 = require("src.insects")
catching.reset(); critters.reset(); critters.newDay(10)
bag.built = {}
local me = { x = 200, y = 200, facingVector = function() return 1, 0 end,
  distanceTo = function(x, y) return math.sqrt((x - 200) ^ 2 + (y - 200) ^ 2) end }
local bee = { id = "base.bumblebee", def = require("data.insects")["base.bumblebee"], x = 215, y = 200 }
insects24.list = { bee }
check(catching.bugInReach(me) == nil, "no bug net, no catching bugs")
bag.built["base.bug_net"] = true
check(catching.bugInReach(me) == bee, "with a net, a bug in front can be caught")
catching.netBug(bee)
check(#insects24.list == 0 and catching.bugs["base.bumblebee"] == 1, "a netted bug is counted and let go")
local bun24 = critters.get("base.cottontail")
bun24.state, bun24.x, bun24.y, bun24.stamina = "resting", 220, 200, 0
check(catching.crateTarget(me, bun24) == nil, "no crate yet")
bag.built["base.crate"] = true
bun24.state = "wander"
check(catching.crateTarget(me, bun24) == nil, "a lively cottontail won't go in a crate")
bun24.state = "resting"
check(catching.crateTarget(me, bun24) == bun24, "a tired one will")
catching.crateIt(bun24)
check(catching.crate == "base.cottontail" and bun24.state == "away", "the cottontail is in the crate")
check(catching.crateTarget(me, bun24) == nil, "one animal per crate")
catching.release(10)
check(catching.crate == nil and bun24.awayUntil == 13, "let go at the gate, it stays away 3 nights")
critters.update(0.1, 12, me, true)
check(bun24.state == "away", "it doesn't visit while it's staying away")
critters.newDay(13); critters.update(0.1, 12, me, true)
check(bun24.state ~= "away", "after 3 nights it's back")
-- let out on the farm: it lives here, still wild, and the save remembers
bun24.state = "resting"; catching.crateIt(bun24)
catching.letOut(300, 200)
check(bun24.resident and not bun24.tame and bun24.state == "wander", "let out on the farm, it lives here (still wild)")
critters.update(0.1, 23, me, true)
check(bun24.state ~= "leaving", "a resident doesn't leave at night")
local saved24 = critters.saveData()
critters.loadData(saved24, 13)
check(critters.get("base.cottontail").resident, "residents are saved")
-- the raccoon: crate it while it nibbles; it can't live on the farm
raccoon.state = "eating"; raccoon.x, raccoon.y = 215, 200
check(catching.crateTarget(me, nil) == "raccoon", "the raccoon can be crated while it nibbles")
catching.crateIt("raccoon")
check(not catching.letOut(300, 200) and catching.crate == "base.raccoon", "the raccoon only goes out at the gate")
local cs = catching.saveData(); catching.loadData(cs)
check(catching.crate == "base.raccoon" and raccoon.inCrate, "a crated raccoon is saved")
raccoon.newDay(10, 20, "base.clear")
check(raccoon.visitedTonight, "a crated raccoon doesn't raid")
catching.release(10)
raccoon.newDay(12, 20, "base.clear")
check(raccoon.visitedTonight, "let go at the gate, it stays away")
raccoon.newDay(13, 20, "base.clear")
check(not raccoon.visitedTonight, "and comes back after 3 nights")
catching.loadData(nil)
check(catching.crate == nil and raccoon.awayUntil == nil, "older saves: nothing caught")
catching.reset(); critters.reset(); bag.built = {}

-- 25. The outside world: places on one grid, and the area map
-- (rows counted from each place's own top row: the places move down the map
-- when one above them grows)
local h0, v0 = map.regions.house.first - 1, map.regions.village.first - 1
check(map.regionAt(5, 5) == "farm" and map.regionAt(59, 47) == "farm" and map.isInside(3, h0 + 2)
  and map.regionAt(3, v0 + 6) == "village", "the farm, the house and the village are separate places")
check(not map.isInside(3, v0 + 6), "the village isn't indoors")
check(map.buildingAt(72, v0 + 25) ~= nil and map.buildingAt(72, v0 + 25).number == 2, "the village has its buildings")
check(map.isSolid(59.5 * map.TILE, (v0 + 25.5) * map.TILE), "buildings are solid")   -- (the bookbinder's, clear of its door)
check(farm.plotAt(5, v0 + 11) == nil, "village lawns can't be farmed")
check(map.farmCols == 120 and map.farmRows == 96, "the farm is 120 x 96 tiles (four times the last one)")
check(farm.plotAt(45, 30) and farm.isTall(farm.plotAt(45, 30)), "the new land is tall grass")
local ow = require("src.overworld")
local owData = require("data.overworld")
local placesData = require("data.places")
local chunks = require("src.chunks")
local W = owData.world

-- Follow the roads on the area map from one place to another: a simple
-- search over road squares (like a player following the road with the D-pad)
local function roadPath(fromId, toId)
  local fc, fr = ow.doorstep(fromId)
  local tc, tr = ow.doorstep(toId)
  local seen, queue, head = { [fr * 4096 + fc] = true }, { { fc, fr } }, 1
  while queue[head] do
    local c, r = queue[head][1], queue[head][2]; head = head + 1
    if c == tc and r == tr then return true end
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nc, nr = c + d[1], r + d[2]
      local k = nr * 4096 + nc
      if not seen[k] and ow.letter(nc, nr) == "=" then seen[k] = true; queue[#queue + 1] = { nc, nr } end
    end
  end
  return false
end

-- Walk Thea on the map from her doorstep straight onto a place's block
local function walkOnto(id)
  local b = owData.places[id].block
  local tx, ty = (b.col + b.w / 2 - 0.5) * 24, (b.row + b.h / 2 - 0.5) * 24
  for _ = 1, 400 do
    local dx, dy = tx - ow.x, ty - ow.y
    local d = math.sqrt(dx * dx + dy * dy)
    if ow.arrived or d < 1 then break end
    ow.update(1 / 30, dx / d, dy / d)
  end
  return ow.arrived
end

-- 25b. Every place: its own rows, a safe way in and out, and on the area map
for id, def in pairs(placesData.places) do
  -- (the test scenes, data/places.lua test = true, have no road in or out)
  -- (nor has a cave: tests/cave.lua walks through its mouth)
  if not def.test and not def.cave then
  local r = map.regions[def.region]
  check(r and r.outdoors and r.place == id and r.last - r.first + 1 == #def.ground, def.name .. " has its own rows")
  local ex, ey = map.entryOf(def.region)
  local ec, er = map.tileOf(ex, ey)
  check(ex and not map.isSolid(ex, ey) and map.regionAt(ec, er) == def.region,
    def.name .. ": Thea arrives on open ground inside it")
  local reached = false
  for x = ex, 0, -4 do
    if map.isSolid(x, ey) then break end
    if map.tileAt(x, ey) == "Z" then reached = true; break end
  end
  check(reached, def.name .. ": the road out is straight west of the way in")
  for row = r.first, r.last do
    for col = 1, map.cols do
      if farm.plotAt(col, row) then check(false, def.name .. " can't be farmed") end
    end
  end
  end
end

-- 25b2. The North Woods: hills Thea can climb, a creek she can't walk into,
-- and stepping stones across it
do
  local r = map.regions.north_woods
  local top, steep = 0, 0
  for row = r.first, r.last do
    for col = 1, r.cols do
      local h = map.heightAt(col, row)
      top = math.max(top, h)
      if math.abs(h - map.heightAt(col + 1, row)) > 1 then steep = steep + 1 end
    end
  end
  check(top >= 4, "the North Woods have real hills (highest " .. top .. ")")
  check(steep > 0, "and somewhere a bluff too steep to climb straight up")
  local creek, stones
  for row = r.first, r.last do
    for col = 1, r.cols do
      if map.letter(col, row) == "~" then creek = creek or { col, row } end
      if map.letter(col, row) == "+" then stones = stones or { col, row } end
    end
  end
  check(creek and map.isSolid((creek[1] - 0.5) * map.TILE, (creek[2] - 0.5) * map.TILE), "the creek can't be walked into")
  check(stones and not map.isSolid((stones[1] - 0.5) * map.TILE, (stones[2] - 0.5) * map.TILE), "but the stepping stones can")
  check(map.heightAt(creek[1], creek[2]) == 0, "the creek lies at the bottom of its valley")
  -- every tile next to the trail from the farm to the lookout can be walked
  -- in one-level steps: walk it tile by tile from the way in
  local seen, queue = {}, {}
  local ec, er = map.tileOf(map.entryOf("north_woods"))
  local function key(c, rr) return rr * 4096 + c end
  seen[key(ec, er)] = true; queue[1] = { ec, er }
  local i = 1
  while queue[i] do
    local c, rr = queue[i][1], queue[i][2]; i = i + 1
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nc, nr = c + d[1], rr + d[2]
      if not seen[key(nc, nr)] and map.regionAt(nc, nr) == "north_woods"
          and not map.isSolid((nc - 0.5) * map.TILE, (nr - 0.5) * map.TILE)
          and math.abs(map.heightAt(nc, nr) - map.heightAt(c, rr)) <= 1 then
        seen[key(nc, nr)] = true; queue[#queue + 1] = { nc, nr }
      end
    end
  end
  local spots = 0
  for row = r.first, r.last do
    for col = 1, r.cols do
      if seen[key(col, row)] and map.letter(col, row) == "a" and map.heightAt(col, row) >= 3 then spots = spots + 1 end
    end
  end
  check(spots > 0, "the lookout's sunny top can be reached on foot")
  check(owData.places["base.north_woods"], "the North Woods are on the area map")
  for _, letter in ipairs({ "I", "F", "V", "p", "e" }) do
    check(placesData.looks[letter] and placesData.looks[letter].any, "wildlife spot " .. letter .. " has something to see")
  end
end

for id, p in pairs(owData.places) do
  ow.enter(id)
  local c, r = ow.doorstep(id)
  check(ow.letter(c, r) == "=", p.name .. ": a road reaches its door on the area map")
  ow.enter(id)
  for _ = 1, 20 do ow.update(1 / 30, 0, 0) end
  check(ow.arrived == nil, p.name .. ": coming out, Thea stands beside it, not in it")
  check(walkOnto(id) == id, "walking onto " .. p.name .. " goes there")
  if id ~= "base.farm" then check(roadPath("base.farm", id), "a road leads from home to " .. p.name) end
end
check(map.isSolid(15.5 * map.TILE, (map.regions.marsh.first + 6.5) * map.TILE), "the marsh's water can't be walked on")
-- (found by looking, not by a typed spot, so resizing the village can't break it)
local village, hall = map.regions.village, false
for row = village.first, village.last do
  for col = 1, village.cols do
    local b = map.buildingAt(col, row)
    if b and b.def.id == "base.community_hall" then hall = true end
  end
end
check(hall, "the village's buildings are its own")
local gh = map.regions.gull_harbour
check(map.buildingAt(15, gh.first + 6).def.id == "base.harbour_store", "and another town's building 1 is its own")

-- 25c. The big area map: shaped like the County, loaded in chunks, with fog
local function at(name) local b = owData.places[name].block; return b.col, b.row end
local fcol, frow = at("base.farm")
local vcol, vrow = at("base.village")
check(fcol < W.cols / 2 and vcol > fcol and vcol - fcol < 60 and math.abs(vrow - frow) < 10,
  "home is west of the middle, the main town a short way east along the bay")
check(ow.letter(20, 190) == "~" and ow.letter(260, 200) ~= "~", "lake to the west, land in the middle")
-- the mountains and gorges from Hans's topographical picture (2026-12-21)
check(chunks.height(177, 171) > 11 and chunks.height(376, 249) > 11, "two white-topped mountains stand high")
check(ow.letter(209, 164) == "~" and chunks.height(209, 164) == 0 and chunks.height(212, 164) >= 3,
  "a gorge drops from high rock straight to the river")
do
  local over = 0          -- bridges over the gorges, and how high they are
  for row = 125, 210 do
    for col = 190, 280 do
      if chunks.overWater(col, row) and ow.letter(col, row) == "=" then
        over = over + 1
        check(chunks.deck(col, row) >= 3, "a road crosses a gorge up on its bridge, not down at the river")
      end
    end
  end
  check(over >= 4, "roads bridge the gorges (" .. over .. " squares)")
end
local hs = {}
for row = 150, 350, 5 do for col = 150, 350, 5 do local h = chunks.height(col, row); hs[h] = true end end
local kinds = 0
for _ in pairs(hs) do kinds = kinds + 1 end
check(kinds > 12, "the land has different heights")
chunks.loadData(nil)
check(chunks.isSeen(fcol + 5, frow + 5) and not chunks.isSeen(450, 120), "she knows home, not the far dunes")
ow.enter("base.village")
-- walk a road bend by bend, like a player holding the stick
local function walkRoad(points)
  for _, p in ipairs(points) do
    for _ = 1, 30 * 60 do
      local dx, dy = (p[1] - 0.5) * 24 - ow.x, (p[2] - 0.5) * 24 - ow.y
      local d = math.sqrt(dx * dx + dy * dy)
      if d < 6 then break end
      ow.update(1 / 30, dx / d, dy / d)
    end
  end
end
-- home to town, over the bridge at the bottom of the gorge
ow.enter("base.farm")
walkRoad({ { 177, 213 }, { 182, 209 }, { 195, 196 }, { 198, 196 }, { 204, 202 }, { 206, 209 }, { 206, 210 } })
check(ow.arrived == "base.village", "she can walk from home to town over the gorge bridge")
ow.enter("base.village")
-- the highway south-east from town to Cedar Crossing
local cc, cr = at("base.cedar_crossing")
walkRoad({ { 211, 209 }, { 211, 215 }, { 218, 221 }, { 228, 227 }, { 290, 226 }, { 324, 258 }, { 342, 281 }, { 348, 281 },
           { 348, 289 }, { 352, 289 } })
local col, row = math.floor(ow.x / 24) + 1, math.floor(ow.y / 24) + 1
check(math.abs(col - cc) < 4 and math.abs(row - cr) < 6, "the highway leads on to Cedar Crossing (" .. col .. "," .. row .. ")")
check(chunks.count <= (2 * W.keep + 3) ^ 2, "only the chunks around her stay loaded (" .. chunks.count .. ")")
check(chunks.made > chunks.count, "chunks behind her are let go")
check(chunks.isSeen(col, row) and chunks.isSeen(290, 226) and not chunks.isSeen(col, row - 40),
  "the fog lifted along her way, and only near it")
-- the map is the peninsula only: the bridge to the mainland is broken, and
-- however she walks, she can't get past the end of it
do
  local bb = owData.brokenBridge
  walkRoad({ { 350, 289 }, { 350, 296 }, { 353, 300 }, { bb.at[1], bb.at[2] } })
  check(ow.placeName() == bb.note, "the broken bridge says it's broken")
  for _, d in ipairs({ { 0, 1 }, { 0.7, 0.7 }, { -0.7, 0.7 } }) do
    for _ = 1, 30 * 5 do ow.update(1 / 30, d[1], d[2]) end
  end
  check(math.floor(ow.y / 24) + 1 <= bb.at[2], "and nobody can cross it")
  local far = false
  for row = 335, W.rows do for c = 1, W.cols do if chunks.letter(c, row) ~= "~" then far = true end end end
-- roads keep to dry land: water right beside one only at a bridge
do
  local wet = 0
  for _, road in ipairs(owData.roads) do
    for k = 1, #road - 1 do
      local a, b = road[k], road[k + 1]
      local n = math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2]), 1)
      for i = 0, n do
        local c, r = math.floor(a[1] + (b[1] - a[1]) * i / n + 0.5), math.floor(a[2] + (b[2] - a[2]) * i / n + 0.5)
        local bridge = false          -- (a river under it, or within three squares)
        for dr = -3, 3 do for dc = -3, 3 do bridge = bridge or chunks.overWater(c + dc, r + dr) end end
        local bb = owData.brokenBridge.at
        if not bridge and math.max(math.abs(c - bb[1]), math.abs(r - bb[2])) > 3 then
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            if chunks.letter(c + d[1], r + d[2]) == "~" then wet = wet + 1 end
          end
        end
      end
    end
  end
  check(wet == 0, "no road runs through the water (" .. wet .. " wet squares)")
end
-- running on the map: the same controls and speed-up as on the farm
do
  local p = require("src.player")
  local function go(run)
    ow.enter("base.farm")
    local x, y = ow.x, ow.y
    for _ = 1, 15 do ow.update(1 / 30, 0.7, 0.7, run) end
    return math.sqrt((ow.x - x) ^ 2 + (ow.y - y) ^ 2)
  end
  local energy = p.energy
  p.energy = 80
  local walked, ran = go(0), go(1)
  check(walked > 0 and ran > walked * 1.3, "she can run on the map (" .. math.floor(walked) .. " then " .. math.floor(ran) .. ")")
  check(p.energy == 80, "and it's free, as on the farm")
  p.energy = energy
end
-- the cloud clears bit by bit, once the land under it is drawn
do
  local fog = require("src.fog")
  love.image = love.image or { newImageData = function() return { setPixel = function() end } end }   -- (nothing is drawn here)
  local seen = false
  fog.reset()
  fog.follow(100, 100, 10, function() return seen end)
  seen = true
  fog.lift(100, 100, 5)
  fog.update(0.5, 4)
  check(fog.thickness(100, 100, function() return seen end) == 1, "the cloud waits for the land under it")
  fog.update(0.5, 5)
  local half = fog.thickness(100, 100, function() return seen end)
  check(half > 0.2 and half < 0.9, "then thins out")
  fog.update(2, 5)
  check(fog.thickness(100, 100, function() return seen end) == 0, "until it's gone")
  fog.reset()
end
  check(not far, "there is only lake where the mainland was")
  chunks.loaded, chunks.count = {}, 0
  ow.update(0, 0, 0)
end
col, row = cc, cr - 1
local before, hBefore = chunks.letter(col + 40, row - 30), chunks.height(col + 40, row - 30)
chunks.loaded, chunks.count = {}, 0
check(chunks.letter(col + 40, row - 30) == before and chunks.height(col + 40, row - 30) == hBefore,
  "a chunk made again is exactly the same")
local seenBefore = chunks.seenCount()
chunks.loadData(chunks.saveData())
check(chunks.seenCount() == seenBefore and chunks.isSeen(col, row), "the explored map is saved and loaded")
-- (Hans, 2026-12-07) the farm's way out is in its top fence, its south edge
-- is on the lake, and the town sits by the water
check(map.farmExit.c1 and map.letter(map.farmExit.c1, 1) == "d" and map.doorY < 0,
  "the farm's way out is the gap in its top fence")
check(map.letter(30, map.regions.farm.last) == "~" and map.regions.farm.shore, "the farm's south edge is the lake")
do
  local fb = owData.places["base.farm"].block
  local tb = owData.places["base.village"].block
  local farmWet, townWet = false, false
  for col = fb.col, fb.col + fb.w - 1 do
    for r = 1, 2 do if chunks.letter(col, fb.row + fb.h - 1 + r) == "~" then farmWet = true end end
  end
  for row = tb.row, tb.row + tb.h - 1 do                -- (the bay is on its west side)
    for c = 1, 3 do if chunks.letter(tb.col - c, row) == "~" then townWet = true end end
  end
  check(farmWet, "on the area map, water lies along the farm's south side")
  check(townWet, "and Bramblewick is on the water")
  local dc, dr = ow.doorstep("base.farm")
  check(dr < fb.row, "coming out of the farm, Thea stands on its north side")
end
check(chunks.letter(2, 2) == "~" and chunks.letter(W.cols + 5, 10) == "~", "the edge of the world is water")
chunks.loadData(nil); chunks.loaded, chunks.count = {}, 0

-- 26. Villagers: routines, talking, friendship, the store
local villagers = require("src.villagers")
local vdata = require("data.villagers")
villagers.reset()
local mag = villagers.get("base.marguerite")
check(villagers.spotAt(mag.def, 10) == "work" and villagers.spotAt(mag.def, 22) == "home", "Marguerite works by day and goes home at night")
for _ = 1, 600 do villagers.update(1 / 30, 10) end
check(mag.present and villagers.atWork(mag), "by mid-morning she's outside the general store")
local line1 = villagers.talk(mag, 1)
check(mag.friendship == 1 and line1 == vdata.people["base.marguerite"].lines[1][1], "the first chat of the day makes a friend point")
villagers.talk(mag, 1)
check(mag.friendship == 1, "talking again the same day doesn't add more")
local closer
for d = 2, 3 do _, closer = villagers.talk(mag, d) end
check(closer and villagers.levelName(mag) == "friendly", "after 3 days of chats she's friendly")
for _ = 1, 900 do villagers.update(1 / 30, 22) end
check(not mag.present, "at night she's gone home")
-- The bigger Bramblewick (2026-12-08): everyone can walk to all their spots
-- along the streets, and every building can be reached on foot from the road in
do
  local vreg = map.regions.village
  local ok, bad = true, ""
  for _, v in ipairs(villagers.list) do
    for name, spot in pairs(v.def.spots) do
      local col, row = math.floor(spot[1]) + 1, math.floor(spot[2] + vreg.first - 1) + 1
      local field = villagers.fieldTo(col, row)
      local z = map.find("Z")[1]
      if not field[(z.row - vreg.first) * vreg.cols + z.col] then ok, bad = false, v.id .. " " .. name end
      if #map.shapeOf(col, row) > 0 then ok, bad = false, v.id .. " " .. name .. " (stands in something)" end
    end
  end
  check(ok, "every villager can walk from the road to each of their spots " .. bad)
  -- walking for real: the fisherman gets from the road to the end of the dock
  local fisher = villagers.get("base.townsfolk_fisher")
  fisher.x, fisher.y = (map.find("Z")[1].col - 0.5) * map.TILE, (map.find("Z")[1].row - 0.5) * map.TILE
  fisher.present = true
  for _ = 1, 30 * 120 do villagers.update(1 / 30, 8) end
  local dock = fisher.def.spots.dock -- read from data/villagers.lua, so moving the dock can't break this
  local dx, dy = (dock[1] * map.TILE) - fisher.x, ((dock[2] + vreg.first - 1) * map.TILE) - fisher.y
  check(math.abs(dx) < 30 and math.abs(dy) < 30, "the fisherman walks the streets down to the end of the dock")
  -- Thea's own rule: one level up or down a step. Every building has a
  -- tile beside it she can reach from the road.
  local seen, todo = {}, { { map.find("Z")[1].col, map.find("Z")[1].row } }
  seen[todo[1][2] * 4096 + todo[1][1]] = true
  while #todo > 0 do
    local c, r = todo[#todo][1], todo[#todo][2]; todo[#todo] = nil
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nc, nr = c + d[1], r + d[2]
      if nc >= 1 and nc <= vreg.cols and nr >= vreg.first and nr <= vreg.last and not seen[nr * 4096 + nc]
          and #map.shapeOf(nc, nr) == 0 and math.abs(map.heightAt(nc, nr) - map.heightAt(c, r)) <= 1 then
        seen[nr * 4096 + nc] = true; todo[#todo + 1] = { nc, nr }
      end
    end
  end
  local unreached = ""
  for _, b in ipairs(map.buildings) do
    if b.region == "village" then
      local near = false
      for c = b.col1 - 1, b.col2 + 1 do
        for r = b.row1 - 1, b.row2 + 1 do near = near or seen[r * 4096 + c] end
      end
      if not near then unreached = unreached .. " " .. (b.def and b.def.name or "?") end
    end
  end
  check(unreached == "", "Thea can walk up to every building in town" .. unreached)
  local top = 0
  for row = vreg.first, vreg.last do for col = 1, vreg.cols do top = math.max(top, map.heightAt(col, row)) end end
  check(top >= 3, "the town has real hills (highest ground " .. top .. " levels)")
end
villagers.reset()
mag = villagers.get("base.marguerite")
for _ = 1, 600 do villagers.update(1 / 30, 10) end
for d = 1, 3 do villagers.talk(mag, d) end
local vs = villagers.saveData(); villagers.loadData(vs)
check(villagers.get("base.marguerite").friendship == 3, "friendships are saved")
villagers.loadData(nil)
check(villagers.get("base.marguerite").friendship == 0, "older saves: nobody met yet")
market.money = 10
local seedsBefore = market.seeds("base.carrot")
check(market.buy("base.carrot") and market.seeds("base.carrot") == seedsBefore + 10 and market.money == 7,
  "the general store sells a packet straight into the bag")

-- (sections 30 to 32 in a function of their own: Lua's 200-local limit)
;(function()
-- 30. The farmhouse: rooms, walls between them, and boxes of junk to sort
local house = require("src.house")
local houseData = require("data.house")
-- The compact two-storey house has one upstairs bed and an open great room.
local floors = require("data.farmhouse").floors
local beds = map.find("B")
check(#beds == 2 and beds[1].col == beds[2].col and beds[1].row+1 == beds[2].row
  and map.regionOfRow(beds[1].row) == floors.upstairs.region,
  "Thea's two-tile bed is upstairs")
local ground = floors.ground
local first = map.regions[ground.region].first
-- Outer walls occupy a thin strip at the outside edge of each tile.
local function blocked(col, row)
  return map.isSolid((col-0.5)*map.TILE, (first+row-1)*map.TILE-1)
end
local door = ground.exit
check(blocked(door[1]-1, door[2]) and blocked(door[1]+1, door[2]),
  "the front wall blocks both sides of the door")
check(map.letter(door[1],first+door[2]-1) == "E" and not blocked(door[1],door[2])
  and not blocked(door[1],door[2]-1), "the doorway opens into the great room")
house.reset()
local left0, all = house.boxesLeft()
local expected = 0
for _, floor in pairs(floors) do
  for _, xy in ipairs(floor.things.A or {}) do
    expected = expected + 1
    check(house.boxAt(xy[1], map.regions[floor.region].first+xy[2]-1),
      "a fresh box is at its planned spot in " .. floor.region)
  end
end
check(all >= require("data.quests")[1].steps[1].count, "Home again has enough real boxes to sort")
check(expected >= 2 and all == expected and left0 == all, "all planned boxes start unsorted")
local boxTile = map.find("A")[1]
check(map.isSolid((boxTile.col - 0.5) * map.TILE, (boxTile.row - 0.5) * map.TILE), "a box blocks the way")
local woodBefore = bag.count("base.wood")
local found = house.sort(boxTile.col, boxTile.row)
check(found and found.text, "sorting a box finds something")
check(not map.isSolid((boxTile.col - 0.5) * map.TILE, (boxTile.row - 0.5) * map.TILE) and not house.boxAt(boxTile.col, boxTile.row),
  "a sorted box is gone for good")
check(house.sort(boxTile.col, boxTile.row) == nil, "it can't be sorted twice")
local second = map.find("A")[2]
check(house.sort(second.col, second.row) == houseData.keepsakes[1], "every second box holds a keepsake")
local savedBoxes = house.saveData()
house.loadData(nil)
check(house.boxesLeft() == all, "older saves: every box is still full")
house.loadData(savedBoxes)
check(house.boxesLeft() == all - 2, "sorted boxes are saved")
house.reset()

-- 31. The hardware store: buy materials and ready-made things, dearly
local hardware = require("data.hardware")
local hw = nil
for _, b in ipairs(map.buildings) do if b.region == "village" and b.def.shop == "hardware" then hw = b end end
check(hw ~= nil and hw.number == 0, "the village has a hardware store (building 0)")
local recipesById = {}
for _, r in ipairs(require("data.recipes")) do recipesById[r.id] = r end
local shelf = {}
for _, row in ipairs(hardware.stock) do shelf[row.item or row.recipe.id] = row end
check(shelf["base.wood"] and shelf["base.stone"] and shelf["base.fibre"], "it sells wood, stone and fibre")
for id, row in pairs(shelf) do
  if row.recipe then
    local parts = 0
    for _, need in ipairs(row.recipe.needs) do parts = parts + shelf[need[1]].price * need[2] end
    check(row.price >= 2 * parts, id .. " ready-made ($" .. row.price .. ") costs at least twice its materials ($" .. parts .. ")")
  end
end
market.money = 100
bag.built["base.big_can"] = nil
local canRow = shelf["base.big_can"]
check(market.buyStock(canRow) and bag.built["base.big_can"] and market.money == 100 - canRow.price, "buying the bigger can pays for it and gives it")
local ok, why = market.buyStock(canRow)
check(not ok and why == "have", "a one-off can't be bought twice")
local wood0 = bag.count("base.wood")
check(market.buyStock(shelf["base.wood"]) and bag.count("base.wood") == wood0 + 1, "wood goes in the bag")
market.money = 0
ok, why = market.buyStock(shelf["base.scarecrow"])
check(not ok and why == "money", "no money, no scarecrow")
bag.built["base.big_can"] = nil

-- 32. Renamed villager: an old save's friendship with "Mei" carries to Paloma
villagers.loadData({ ["base.mei"] = { friendship = 5, talkedDay = 3, chats = 5 } })
check(villagers.get("base.paloma").friendship == 5, "Paloma keeps Mei's friendship from older saves")
villagers.reset()

end)()

-- 33. The barn starts burnt down (only its foundation: no way in, and Thea
-- can walk inside the walls); rebuilt, its door leads into the barn, and
-- the save remembers it. The greenhouse can be walked into from the start.
-- (in a function of its own: this file is near Lua's 200-local limit)
;(function()
farm.setup()
local barnDoor, ghDoor
for _, d in ipairs(map.doors) do
  if d.region == "barn" then barnDoor = d elseif d.region == "greenhouse" then ghDoor = d end
end
check(barnDoor and ghDoor, "the barn and the greenhouse have doors")
check(map.doorAt(barnDoor.col, barnDoor.row) == nil, "a burnt barn can't be walked into")
check(map.doorAt(ghDoor.col, ghDoor.row) == ghDoor, "the greenhouse can be walked into")
local mid = map.buildingAt(barnDoor.col, barnDoor.row - 2)
check(mid and #map.shapeOf(barnDoor.col, barnDoor.row - 2) == 0, "inside the burnt barn's foundation is open ground")
check(farm.apply({ type = "rebuild", id = "base.farm_barn" }), "the barn can be rebuilt")
check(map.doorAt(barnDoor.col, barnDoor.row) == barnDoor and map.isInside(barnDoor.exit.col, barnDoor.exit.row),
  "the rebuilt barn's door leads inside")
local savedBarn = farm.saveData(); farm.setup()
check(map.isRuined(mid.def), "a new farm starts with the barn burnt")
farm.loadData(savedBarn)
check(not map.isRuined(mid.def), "the save remembers the barn was rebuilt")
farm.setup()

-- 34. The farm's hills: never too steep to walk, and ponds stay at the water line
local steepest = 0
for row = 1, map.farmRows - 1 do
  for col = 1, map.farmCols - 1 do
    local a, b, c = map.heightAt(col, row), map.heightAt(col + 1, row), map.heightAt(col, row + 1)
    if a >= 0 and b >= 0 then steepest = math.max(steepest, math.abs(a - b)) end
    if a >= 0 and c >= 0 then steepest = math.max(steepest, math.abs(a - c)) end
  end
end
check(steepest <= 1, "the farm's hills can all be walked up (steepest step " .. steepest .. ")")
check(map.heightAt(4, 19) < 0, "the old pond is still water")
end)()

-- Painted sprites: each pose steps through its frames at its own speed
local spritesMod = require("src.sprites")
local walk = { row = 1, frames = { 1, 2 }, fps = 2 }
check(spritesMod.poseFrame(walk, 0) == 1 and spritesMod.poseFrame(walk, 0.6) == 2
  and spritesMod.poseFrame(walk, 1.1) == 1, "a 2-pose walk at 2 a second: step A, step B, step A")
check(spritesMod.poseFrame({ row = 1, frames = { 3 } }, 5) == 3, "a one-frame pose stays still")
for id, def in pairs(require("data.painted").sheets) do
  for name, pose in pairs(def.poses) do
    check(pose.row >= 1 and #pose.frames >= 1 and (pose.fps == nil or pose.fps > 0)
      and (#pose.frames == 1 or pose.fps), id .. " " .. name .. " is a sensible pose")
  end
end

-- Town doors keep hours, and homes open to friends (src/town_doors.lua)
do
  local doorsMod = require("src.town_doors")
  local dayMod = require("src.day")
  local vill = require("src.villagers")
  vill.reset()
  local saved = dayMod.hour
  dayMod.hour = 6
  check(doorsMod.lockedWhy("in_general_store") ~= nil, "the general store is shut at 6 AM")
  dayMod.hour = 12
  check(doorsMod.lockedWhy("in_general_store") == nil, "and open at noon")
  check(doorsMod.lockedWhy("in_fire_hall") == nil, "the fire hall is always open")
  check(doorsMod.lockedWhy("home_6_4") == nil, "the old Pell farmhouse is never locked")
  check(doorsMod.lockedWhy("home_3_23") ~= nil, "a stranger's home is locked")
  check(doorsMod.lockedWhy("home_20_21") ~= nil, "Marguerite's home is locked before we're friendly")
  vill.get("base.marguerite").friendship = 10
  check(doorsMod.lockedWhy("home_20_21") == nil, "and open once we're friends")
  for name in pairs(require("data.doors").homes) do check(map.regions[name] ~= nil, name .. " is a real home") end
  for name in pairs(require("data.doors").hours) do check(map.regions[name] ~= nil, name .. " is a real room") end
  local d
  for _, x in ipairs(map.doors) do if x.region == "home_3_23" then d = x end end
  check(map.isSolid((d.col - 0.5) * map.TILE, (d.row - 0.5) * map.TILE), "a locked door can't be walked through")
  require("data.testing").on = true
  check(doorsMod.lockedWhy("home_3_23") == nil, "testing mode leaves every door open")
  require("data.testing").on = false
  dayMod.hour = saved
  vill.reset()
end


-- the garden fork lifts one more carrot, but does nothing for tomatoes
do
  for crop, more in pairs({ ["base.carrot"] = 1, ["base.tomato"] = 0 }) do
    local p
    for _, q in ipairs(farm.plots) do if farm.isReady(q) == false and not q.blocked and not q.vineOf and q.height >= 0 and not q.crop then p = q; break end end
    p.soil, p.crop, p.growth, p.picks = "bed", crop, 1e9, 0
    local usual = farm.yield(p)
    check(farm.apply({ type = "harvest", plot = p.id, fork = true }) and farm.lastPicked == usual + more, "fork on " .. crop)
    p.crop = nil
  end
end

-- push tools: a row straight ahead, stopping at the first tile they can't do
do
  local row
  for _, p in ipairs(farm.plots) do
    local a, b = farm.plotAt(p.col + 1, p.row), farm.plotAt(p.col + 2, p.row)
    if a and b and p.height == a.height and a.height == b.height and not (p.blocked or a.blocked or b.blocked)
      and not (p.vineOf or a.vineOf or b.vineOf) and p.height >= 0 then row = { p, a, b }; break end
  end
  for _, p in ipairs(row) do p.crop, p.soil = nil, "fallow" end
  check(#farm.rowFrom(row[1], "mow", "right", 3) == 2, "the push mower reaches two tiles past the first")
  row[3].soil = "meadow"
  check(#farm.rowFrom(row[1], "mow", "right", 3) == 1, "and stops at a meadow")
  row[2].crop = "base.carrot"
  check(#farm.rowFrom(row[1], "mow", "right", 3) == 0, "and never runs over a crop")
  for _, p in ipairs(row) do p.crop, p.soil = nil, "bed" end
  check(#farm.rowFrom(row[1], "plant", "right", 3) == 2, "the seeder sows beds in a row")
  row[2].soil = "grass"
  check(#farm.rowFrom(row[1], "plant", "right", 3) == 0, "but not grass")
end
-- A second of real movement on a clear strip, regardless of world time.
do
  require("data.testing").on = false
  require("src.stats").newGame()
  map.isSolid = function() return false end
  map.heightAt = function() return 0 end
  map.stepAt = function() return 0 end
  local function stride(run, energy, inside, speed)
    player.x, player.y, player.energy = 300,300,energy
    map.isInside = function() return inside end
    local hours = 0
    for i=1,30 do
      hours = hours + speed/30
      player.update(1/30,1,0,run and 1 or 0)
    end
    check(math.abs(hours-speed)<0.001, "world time advances separately")
    return math.floor(player.x-300+0.5)
  end
  check(stride(false,5,false,1)==90 and player.energy==5, "walk")
  check(stride(true,5,false,1)==144 and player.energy==5, "run, for free")
  check(stride(true,0,false,1)==144, "even when tired")
  check(stride(true,5,true,1)==90, "indoors")
  check(stride(true,5,false,3)==144, "run at triple world speed")
  critters.reset()
  local rabbit = critters.get("base.cottontail")
  rabbit.state,rabbit.x,rabbit.y,rabbit.timer="wander",player.x+100,player.y,2
  player.running=false
  critters.update(0.02,12,player,true)
  check(rabbit.state=="wander","walking past at 100 pixels")
  player.x,player.running=player.x+1,true
  critters.update(0.02,12,player,true)
  check(rabbit.state=="startled","running past alerts the rabbit")
end
print("All checks passed")
