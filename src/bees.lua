-- src/bees.lua: the beehive (Hans, 2026-12-11). The numbers are in data/bees.lua.
--
-- One hive, crafted or bought, set down anywhere on the farm (like the bee
-- hotel). A colony of honeybees comes by mail. Each morning the bees add
-- honey for the flowers within reach; Thea takes what's above the bees' own
-- winter share (A on the hive). Bees near a crop that needs them (squash)
-- give it a bigger harvest, and so do the wild bees of the bee hotel.
--
-- Kept out of main.lua so the rules can be tested on their own
-- (tests/bees.lua). main.lua only calls bees.newDay, bees.take and the
-- placing functions, and saves bees.saveData().

local data = require("data.bees")
local calendar = require("data.calendar")

local bees = {}

function bees.reset()
  bees.hive = nil          -- { col, row } once it's set down
  bees.colony = false      -- true once the bees have moved in
  bees.ordered = false     -- a colony ordered today: it comes tomorrow
  bees.honey = 0           -- jars in the hive (a fraction counts too)
  bees.waxLeft = 0         -- jars taken that haven't made a whole block of wax yet
  bees.toldReady = false   -- Thea has already said the hive has honey to spare
end
bees.reset()

-- Is (col,row) within `reach` tiles of (c,r)? A square around it, like the
-- deterrents' guard area: easy to see on the grid.
local function near(col, row, c, r, reach)
  return math.abs(col - c) <= reach and math.abs(row - r) <= reach
end

-- How many flowering tiles the bees can reach from the hive, this season.
-- ctx (from main.lua, so this file doesn't need the map or the farm):
--   plotAt(col, row) -> a farm plot or nil
--   plantAt(col, row) -> a tree or shrub from data/plants.lua (with .def) or nil
--   growth(plot) -> 0 to 1, how far its crop has grown (past half = in flower)
function bees.flowers(ctx, season)
  local h = bees.hive
  if not h then return 0 end
  local n, w = 0, data.flowers
  for r = h.row - data.reach, h.row + data.reach do
    for c = h.col - data.reach, h.col + data.reach do
      local plot = ctx.plotAt(c, r)
      if plot then
        if plot.soil == "meadow" then n = n + w.meadow
        elseif plot.crop and ctx.growth(plot) >= 0.5 then n = n + w.crop end
      end
      local plant = ctx.plantAt(c, r)
      if plant and plant.def.blooms and plant.def.blooms[season] then n = n + w.shrub end
    end
  end
  return n
end

-- Jars of honey the bees bring in on one day
function bees.dayHoney(flowers, season, rainy)
  if rainy then return 0 end                         -- bees stay home in the rain
  local busy = data.season[season] or 0
  return math.min(data.maxPerDay, flowers * data.perFlower) * busy
end

-- Can a colony be ordered at the mailbox today? (a hive set down, no bees
-- yet, none on the way, and the time of year when bees are sold)
function bees.canOrder(season, dayOfSeason)
  if not bees.hive or bees.colony or bees.ordered then return false end
  local w = data.colony.seasons[season]
  if type(w) == "table" then return dayOfSeason >= calendar.partStart(w[1]) and dayOfSeason <= calendar.partEnd(w[2]) end
  return w == true
end

-- Jars Thea can take: everything above the bees' winter share
function bees.ready()
  if not bees.colony then return 0 end
  return math.max(0, math.floor(bees.honey - data.share))
end

-- Each morning. season = "spring"..., rainy = true on a wet day.
-- Returns a line for Thea's morning news, or nil.
function bees.newDay(ctx, season, rainy)
  if bees.ordered then
    bees.ordered, bees.colony, bees.honey = false, true, 0
    return "The bees came in the post! I settled them into the hive. They'll need flowers close by."
  end
  if not bees.colony then return nil end
  if (data.season[season] or 0) == 0 then
    -- winter: the bees huddle in a ball and live on their share (never all of it)
    bees.honey = math.max(1, bees.honey - data.winterEat)
    bees.toldReady = false
    return nil
  end
  bees.honey = math.min(data.holds, bees.honey + bees.dayHoney(bees.flowers(ctx, season), season, rainy))
  if bees.ready() >= 1 and not bees.toldReady then
    bees.toldReady = true
    return "The hive feels heavy. There's honey to spare above the bees' winter share!"
  end
  return nil
end

-- Take the spare honey. Returns jars and blocks of beeswax.
function bees.take()
  local jars = bees.ready()
  if jars < 1 then return 0, 0 end
  bees.honey = bees.honey - jars
  bees.waxLeft = bees.waxLeft + jars
  local wax = math.floor(bees.waxLeft / data.waxEvery)
  bees.waxLeft = bees.waxLeft - wax * data.waxEvery
  bees.toldReady = false
  return jars, wax
end

-- Do bees reach this tile? The hive's honeybees (once they've moved in) or
-- the bee hotel's wild bees (hotel = { col, row } or nil).
function bees.pollinates(col, row, hotel)
  local h = bees.hive
  if h and bees.colony and near(col, row, h.col, h.row, data.reach) then return true end
  if hotel and near(col, row, hotel.col, hotel.row, data.hotelReach) then return true end
  return false
end

function bees.saveData()
  return { hive = bees.hive or false, colony = bees.colony, ordered = bees.ordered,
           honey = bees.honey, waxLeft = bees.waxLeft, toldReady = bees.toldReady }
end

-- data is nil for saves made before beekeeping: no hive yet
function bees.loadData(d)
  bees.reset()
  if not d then return end
  bees.hive = d.hive or nil
  bees.colony, bees.ordered = d.colony == true, d.ordered == true
  bees.honey, bees.waxLeft = d.honey or 0, d.waxLeft or 0
  bees.toldReady = d.toldReady == true
end

return bees
