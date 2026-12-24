-- tests/stats.lua: Thea's stats, skills and the run-down farm.
-- Run: luajit tests/stats.lua
love = {
  graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false

local data = require("data.stats")
local stats = require("src.stats")
local farm = require("src.farm")
local map = require("src.map")
local bag = require("src.bag")
local repairs = require("src.repairs")
local clutter = require("src.clutter")
local crops = require("data.crops")
local farming = require("data.farming")
local said = {}
stats.say = function(text) said[#said + 1] = text end

-- ------------------------------------------------------------ jobs and stats
for _, job in ipairs(data.jobs) do
  local sum = 0
  stats.newGame(job.id)
  for _, s in ipairs(data.stats) do sum = sum + stats.value(s.id) end
  assert(sum == 5 and stats.points == 3, job.name .. " gives 5 points")
end
for _, s in ipairs(data.skills) do                      -- every skill can be reached
  for id, n in pairs(s.needs) do assert(stats.value(id) and n <= data.max) end
end

stats.newGame("base.engineer")
assert(stats.value("dexterity") == 2 and not stats.has("base.tinkerer"))
assert(stats.add("dexterity") and stats.has("base.tinkerer") and stats.points == 2)
stats.announce(); stats.announce()
assert(#said == 1 and said[1]:find("Tinkerer"), "a new skill is said once")
stats.add("dexterity"); stats.announce(); assert(#said == 1)
stats.add("dexterity"); assert(not stats.add("dexterity"), "no points left")

stats.newGame("base.vet_tech")
stats.add("observation"); stats.add("empathy"); stats.add("empathy"); stats.announce()
assert(said[#said] == "I've learned Keen Eye, Gentle Hands and Scarecrow Whisperer!", said[#said])
stats.newGame(); stats.points = 0

-- levels: 116 + 122 + 128 = 366 experience is level 3
assert(stats.levelOf(365) == 2 and stats.levelOf(366) == 3)
stats.xp, stats.today = 115, 0
stats.event("mow"); assert(stats.level() == 1 and stats.points == 1)
stats.event("look"); assert(stats.xp == 116, "looking around teaches nothing")
-- after a full day's worth, the rest counts half
stats.newGame(); for _ = 1, 170 do stats.event("mow") end
assert(stats.xp == 160); stats.newDay(); stats.event("mow"); assert(stats.xp == 161)
-- the pace: all seven stats full by the end of year 5
local level = stats.levelOf(100 * 200); assert(level >= 60 and level <= 62, "level " .. level)
assert(5 + 3 + data.maxLevel == #data.stats * data.max)

-- everyday effects
stats.newGame()
assert(stats.energyMax() == 100 and stats.energyCost(3) == 3 and stats.shopPrice(5) == 5)
stats.values.endurance, stats.values.strength, stats.values.charisma = 10, 10, 3
assert(stats.energyMax() == 150 and math.abs(stats.energyCost(3) - 1.8) < 1e-9)
assert(stats.shopPrice(5) == 4.5 and stats.shopPrice(3) == 2.75)
assert(stats.wakeHour() == farming.dayStartHour - 1)

-- ------------------------------------------------------------ junk
stats.newGame()
farm.setup()
local count = {}
for _, c in ipairs(clutter.list) do
  count[c.def.kind] = (count[c.def.kind] or 0) + 1
  local p = farm.plotAt(c.col, c.row)
  assert(p and not p.field and p.height >= 0, c.id .. " lies on open grass")
end
assert(count.board == 25 and count.tin == 10 and count.rubble == 12)
local board, rubble = clutter.byId.board_1, clutter.byId.rubble_1
local function free() return 0 end
local function middle(c) return (c.col - 0.5) * map.TILE, (c.row - 0.5) * map.TILE end
assert(repairs.target(board.col, board.row, 100, free).label)
assert(not farm.apply({ type = "mow", plot = farm.plotAt(board.col, board.row).id }), "not under a board")
assert(farm.apply({ type = "clear", id = board.id }) and not farm.clutterAt(board.col, board.row))
assert(not farm.apply({ type = "clear", id = board.id }), "only once")
assert(map.isSolid(middle(rubble)) and repairs.target(rubble.col, rubble.row, 100, free).look, "too heavy: she only looks")
stats.values.strength = 3
assert(repairs.target(rubble.col, rubble.row, 100, free).label and not repairs.target(rubble.col, rubble.row, 100, free).look)
farm.apply({ type = "clear", id = rubble.id }); assert(not map.isSolid(middle(rubble)))

-- ------------------------------------------------------------ mending
local top = map.regions.farm.first - 1
local target = repairs.target(38, top + 19, 100, free)
assert(target.repair.id == "base.old_pump" and not target.ready and not target.note and target.look:find("journal"))
stats.values.dexterity = 3
target = repairs.target(38, top + 19, 100, free)
assert(not target.ready and target.note:find("3 stone"))
bag.add("base.stone", 3); bag.add("base.wood", 2)
target = repairs.target(38, top + 19, 100, free)
assert(target.ready)
farm.apply({ type = "rebuild", id = "base.old_pump" }); repairs.pay(target.repair)
assert(bag.count("base.stone") == 0 and bag.count("base.wood") == 0)
local pump = farm.plotAt(38, top + 19)
assert(farm.standingOn(pump) == "pump" and not farm.canApply({ type = "plant", plot = pump.id }))

-- a cold frame: a bed that shrugs off frost and cool weather
local frame = farm.plotAt(28, top + 20)
assert(not farm.canApply({ type = "plant", plot = frame.id }))
farm.apply({ type = "rebuild", id = "base.cold_frame_1" })
assert(frame.soil == "bed" and farm.apply({ type = "plant", plot = frame.id, crop = "base.tomato" }))
local open = farm.plotAt(30, top + 23)
farm.apply({ type = "loosen", plot = open.id }); farm.apply({ type = "rake", plot = open.id })
farm.apply({ type = "plant", plot = open.id, crop = "base.tomato" })
farm.season = "spring"
assert(math.abs(farm.hoursLeft(open, 1) / farm.hoursLeft(frame, 1) - 2) < 1e-6)
assert(farm.hoursLeft(frame, 0) == nil)
farm.apply({ type = "frost" })
assert(frame.crop and not open.crop, "frost only takes the one outside")

-- the fence: about half the nights once it's whole
local function heldNights() local n = 0; for d = 1, 100 do if repairs.fenceHolds(d) then n = n + 1 end end return n end
assert(heldNights() == 0)
for i = 1, 8 do farm.apply({ type = "rebuild", id = "base.fence_gap_" .. i }) end
assert(heldNights() == 48 and repairs.count("fence_gap") == 8)

-- ------------------------------------------------------------ seeds from a crop
local recipe
for _, r in ipairs(bag.recipes) do if r.id == "base.carrot_saved_seeds" then recipe = r end end
local carrots = 1
bag.carrots = { count = function() return carrots end, take = function(n) carrots = carrots - n end }
assert(not bag.craft(recipe), "it takes the skill")
stats.values.intelligence = 3
assert(bag.craft(recipe) and carrots == 0 and bag.count("base.carrot_seeds") == 2)
assert(not bag.craft(recipe), "and a carrot")

-- pests learn half as fast
local deterrents = require("src.deterrents")
deterrents.reset(); deterrents.endNight("base.raccoon", "sight")
assert(deterrents.used["base.raccoon"].sight == 1)
stats.values.empathy, stats.values.observation = 4, 3
deterrents.reset(); deterrents.endNight("base.raccoon", "sight")
assert(deterrents.used["base.raccoon"].sight == 0.5)

-- ------------------------------------------------------------ saving
stats.job = "base.engineer"
local savedFarm, savedStats = farm.saveData(), stats.saveData()
farm.setup(); stats.newGame()
assert(farm.clutterAt(board.col, board.row) and not farm.plotAt(28, top + 20).glass)
farm.loadData(savedFarm); stats.loadData(savedStats)
assert(not farm.clutterAt(board.col, board.row) and farm.plotAt(28, top + 20).glass)
assert(farm.clutterAt(clutter.byId.tin_1.col, clutter.byId.tin_1.row), "the rest is still there")
assert(stats.value("empathy") == 4 and stats.jobName() == "Engineer")
-- a save from before all this: a tidy farm, and free points
savedFarm.cleared = nil
farm.setup(); farm.loadData(savedFarm); stats.loadData(nil)
for _, c in ipairs(clutter.list) do assert(not farm.clutterAt(c.col, c.row)) end
assert(not map.isSolid(middle(clutter.byId.rubble_2)))
assert(stats.points == 3 and stats.level() == 0 and stats.jobName() == nil)
print("PASS stats, skills, junk, repairs and saves")
