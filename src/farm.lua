-- src/farm.lua: the state of every field tile, and the ONE function that
-- changes it: farm.apply(action).
--
-- Every grass or field tile is a "plot". Its soil can be:
--   fallow (tall grass) -> scythe -> grass (mowed)
--   grass left alone grows back: grass -> fallow -> meadow (wildflowers);
--   the scythe cuts a meadow back to grass too (farm.growWild, each morning)
--   grass or hard (packed) -> broadfork -> loose -> rake -> bed
-- The broadfork and rake only work on farmland (plot.field): the old field
-- the farm starts with, and new fields the neighbour ploughs with horses
-- ("plough", hired at the mailbox). The lawn and the wild grass stay safe
-- from a stray fork.
-- Seeds can go into ANY of these, but better soil grows faster and gives more
-- (see soils in data/farming.lua). Watering makes a tile wet for a while, and
-- crops only grow while wet. After picking, the soil stays as it was: a bed
-- stays a bed, no digging again (that's no-till!).
--
-- Why one function? Later, for two players on two handhelds, each change
-- is sent over the network as a small message like
-- { type = "plant", plot = 12, crop = "base.carrot" }. If every change already
-- goes through farm.apply, networking just means sending the same message to
-- the other handheld and calling farm.apply there too.

local neighbours = require("data.good_neighbours")
local stats = require("src.stats")
local crops = require("data.crops")
local farming = require("data.farming")
local sprites = require("src.sprites")
local stills = require("src.stills")     -- (crops are drawn in groups)
local map = require("src.map")
local terrain = require("data.terrain")
local coverDefs = require("data.covers")
local testing = require("data.testing")
local clutter = require("src.clutter")

local paints = require("data.paints")
local pests = require("src.pests")
local pestRules = require("data.pests")
local compost = require("src.compost")
local farm = {}

farm.plots = {}      -- list of plots; each is { col, row, x, y, soil, wet, crop, growth }
farm.byTile = {}     -- find a plot from its tile: farm.byTile[row][col]
farm.carrots = 0     -- how many carrots have been picked

-- Make a plot for every grass and field tile on the map
local START_SOIL = { g = "grass", m = "fallow", h = "hard" }
-- Trees that have been chopped, by "col,row": { chops = 2 } while being
-- chopped, { stump = day it was felled } once it's down
farm.trees = {}
local function treeKey(col, row) return col .. "," .. row end
function farm.treeState(col, row) return farm.trees[treeKey(col, row)] end
function farm.isStump(col, row)
  local t = farm.trees[treeKey(col, row)]
  return t ~= nil and t.stump ~= nil
end

-- Each morning: stumps that have waited long enough sprout into trees again
function farm.regrowTrees(dayNumber)
  for key, t in pairs(farm.trees) do
    if t.stump and dayNumber - t.stump >= farming.tree.regrowDays then farm.trees[key] = nil end
  end
end

local listCovers      -- further down: which plots are under glass or plastic
function farm.setup()
  require("src.decor").clear(farm)
  farm.roomVersion = farm.roomVersion + 1
  farm.version = farm.version + 1   -- replace cached terrain from the previous farm
  farm.worked = nil
  farm.plots, farm.byTile, farm.carrots = {}, {}, 0   -- start clean (also for a new farm)
  farm.chores = {}
  farm.leaves, farm.puddles = {}, {}
  farm.trees = {}
  farm.sawLadybugs, farm.ladybugNews = nil, nil
  farm.toadHouse = nil
  farm.cellar = nil
  farm.finds = {}                 -- the stones and Mum's hidden cellar (src/farm_finds.lua)
  farm.bin = nil
  farm.colours = {}
  farm.edges = {}                  -- tool ID -> the year it was last sharpened (src/workshop.lua)
  -- the barn starts as a ruin. The shed is open from the start (2026-12-25), and
  -- its flag still stands for "Dad's tools are down off the rack" (data/tools.lua
  -- from = "shed") until the opening gives that a flag of its own.
  farm.rebuilt = { ["base.garden_shed"] = true }
  for letter, soil in pairs(START_SOIL) do
    for _, t in ipairs(map.find(letter)) do
     -- (no plot under a tree or shrub from data/plants.lua: it isn't ground to work)
     if not map.plantAt(t.col, t.row) then
      local plot = {
        col = t.col, row = t.row,
        x = (t.col - 0.5) * map.TILE, y = (t.row - 0.5) * map.TILE,  -- centre, in pixels
        soil = soil, wet = 0, crop = nil, growth = 0,
        mowed = false,     -- true once tall grass has been cut (it looks different)
        wild = 0,          -- days since it was last mowed or worked (grass grows back)
        field = letter == "h",   -- farmland: the broadfork and rake work here
      }
      table.insert(farm.plots, plot)
      farm.byTile[t.row] = farm.byTile[t.row] or {}
      farm.byTile[t.row][t.col] = plot
     end
    end
  end
  -- Number the plots in a fixed order (top to bottom, left to right),
  -- so both players' handhelds agree on which plot is which.
  table.sort(farm.plots, function(a, b) return a.row < b.row or (a.row == b.row and a.col < b.col) end)
  for i, plot in ipairs(farm.plots) do
    plot.id = i; plot.height = 0
    -- the old fields have been left a while: some tall grass is nearly a
    -- meadow, and some patches already are (fixed by place, not random)
    if plot.soil == "fallow" then
      local n = (plot.col * 7 + plot.row * 11) % 13
      plot.wild = n
      if n >= farming.wild.meadowAfter then plot.soil = "meadow" end
    end
  end
  -- the pond and the rise the farm starts with (data/terrain.lua)
  for _, t in ipairs(terrain.start) do
    local plot = farm.plotAt(t[1], t[2])
    if plot then plot.height = t[3] end
  end
  -- how each plot starts, so a save can leave out the ones nothing happened to
  for _, plot in ipairs(farm.plots) do
    plot.startSoil, plot.startWild, plot.startHeight, plot.startField = plot.soil, plot.wild, plot.height, plot.field
  end
  farm.grown = 0                           -- mornings the wild grass has grown
  farm.cleared = {}                        -- a new farm: all the junk is still there
  clutter.scatter(farm.plotAt)
  farm.setTiles()
  listCovers()
end

-- ------------------------------------------------------------ the run-down farm
-- Junk (src/clutter.lua) that has been cleared, by ID (saved as "cleared")
farm.cleared = {}
function farm.clutterAt(col, row)
  local c = clutter.startedAt(col, row)
  if c and not farm.cleared[c.id] then return c end
end

-- What the junk and the repairs do to their tiles: rubble and the pump can't
-- be walked through, and a mended cold frame keeps its plot under glass
function farm.setTiles()
  for _, c in ipairs(clutter.list) do
    if c.def.solid then
      map.setPart(c.col, c.row, not farm.cleared[c.id] and { { 4, 4, 20, 20 } } or nil)
    end
  end
  for _, rep in ipairs(map.repairs) do
    local col, row = rep.tiles[1][1], map.regions.farm.first + rep.tiles[1][2] - 1
    if rep.kind == "pump" then map.setPart(col, row, { { 6, 6, 18, 18 } }) end
    if rep.kind == "cold_frame" then
      -- (plot.glass isn't saved: it follows from farm.rebuilt)
      farm.plotAt(col, row).glass = farm.rebuilt[rep.id] == true
    end
  end
  require("src.farm_finds").setTiles(farm)
  require("src.keepsakes").setTiles(farm)
end

-- Cold frames and tunnels Thea has set down (data/covers.lua). Which one is
-- over a plot is saved with it, as plot.cover. farm.covers lists the plots
-- under small ones for the drawing code, so it needn't look through the whole
-- farm. A poly tunnel covers many plots; the one at its back corner (lowest
-- column and row) is also marked, plot.coverCorner, and farm.polyTunnels lists
-- them as { id, col, row, w, h } (src/liftoff.lua lifts the plastic off these).
farm.coverDefs = coverDefs
farm.covers = {}
farm.polyTunnels = {}
local walled = {}      -- tiles that have a poly tunnel's walls on them now
listCovers = function()
  farm.covers, farm.polyTunnels = {}, {}
  for _, t in ipairs(walled) do map.setPart(t[1], t[2], nil) end
  walled = {}
  for _, p in ipairs(farm.plots) do
    local def = p.cover and coverDefs[p.cover]
    if p.coverCorner then
      table.insert(farm.polyTunnels, { id = p.cover, col = p.col, row = p.row, w = def.w, h = def.h })
    elseif def and not def.w then
      table.insert(farm.covers, p)
    end
  end
  -- thin walls all round, with a doorway in the middle of each end
  for _, t in ipairs(farm.polyTunnels) do
    local door = t.row + math.floor(t.h / 2)
    for row = t.row, t.row + t.h - 1 do
      for col = t.col, t.col + t.w - 1 do
        local walls = {}
        if row == t.row then walls[#walls + 1] = { 0, 0, 24, 3 } end
        if row == t.row + t.h - 1 then walls[#walls + 1] = { 0, 21, 24, 24 } end
        if col == t.col and row ~= door then walls[#walls + 1] = { 0, 0, 3, 24 } end
        if col == t.col + t.w - 1 and row ~= door then walls[#walls + 1] = { 21, 0, 24, 24 } end
        if #walls > 0 then
          map.setPart(col, row, walls)
          walled[#walled + 1] = { col, row }
        end
      end
    end
  end
end

-- The poly tunnel over this tile, if any
function farm.polyTunnelAt(col, row)
  for _, t in ipairs(farm.polyTunnels) do
    if col >= t.col and col < t.col + t.w and row >= t.row and row < t.row + t.h then return t end
  end
end

-- Where a poly tunnel would go when Thea, on tile (fromCol, fromRow), faces
-- tile (col, row): it stretches away from her, so she's never inside.
-- Returns its back corner tile.
function farm.polyTunnelSpot(id, fromCol, fromRow, col, row)
  local def = coverDefs[id]
  local function start(from, to, size)
    if to > from then return to elseif to < from then return to - size + 1 end
    return to - math.floor(size / 2)
  end
  return start(fromCol, col, def.w), start(fromRow, row, def.h)
end

-- What's stopping a poly tunnel with its back corner here: nil if nothing is,
-- or what Thea says about it
function farm.polyTunnelProblem(id, col, row)
  local def = coverDefs[id]
  local low, high = 99, -99
  for r = row, row + def.h - 1 do
    for c = col, col + def.w - 1 do
      local p = farm.plotAt(c, r)
      if not p or p.blocked or p.vineOf or farm.standingOn(p) or map.repairAt(c, r) then
        return "Something's in the way. It needs " .. def.w .. " by " .. def.h .. " steps of open ground"
      end
      if farm.underCover(p) then return "Part of this is covered already" end
      if p.height < 0 then return "Not in a pond" end
      local height = map.groundHeight(c, r) + p.height
      low, high = math.min(low, height), math.max(high, height)
    end
  end
  if high - low > 0.5 then return "The ground's too uneven here" end
end

-- One plot covered or uncovered. A frame brings its own bed, and a poly tunnel
-- has its ground dug over; if the plot was never farmland, that goes again
-- when the cover does (plot.frameBed).
local function coverPlot(plot, id)
  local def = coverDefs[id]
  plot.cover = id
  if def.bed or (def.w and not plot.field) then
    plot.frameBed = not plot.field or nil
    plot.field, plot.soil, plot.mowed = true, def.bed and "bed" or "loose", true
  elseif def.w and (plot.soil == "fallow" or plot.soil == "meadow") then
    plot.soil, plot.mowed = "grass", true
  end
  plot.wild = 0
end
local function uncoverPlot(plot)
  plot.cover, plot.coverCorner = nil, nil
  if plot.frameBed then
    plot.field, plot.soil, plot.mowed, plot.mulched, plot.wet, plot.frameBed = false, "grass", true, false, 0, nil
  end
end

-- A net occupies the cover slot but has no effect on temperature.
local function warmCover(p)
  return p.glass or (p.cover and not coverDefs[p.cover].mesh)
end
function farm.underCover(plot)
  return plot.glass or plot.cover ~= nil
end

-- What stands on this tile, so it can't be worked: "clutter", "stones",
-- "brambles", "pump" or "cold_frame" (a broken one). nil if nothing does, or if something is
-- already growing there (a save from before these were on the farm).
function farm.standingOn(plot)
  if plot.crop then return nil end
  if farm.clutterAt(plot.col, plot.row) then return "clutter" end
  local find = require("src.farm_finds").at(farm, plot.col, plot.row)
  if find then return find end
  if require("src.keepsakes").at(farm, plot.col, plot.row) then return "keepsake" end
  local rep = map.repairAt(plot.col, plot.row)
  if rep and rep.kind == "pump" then return "pump" end
  if rep and rep.kind == "cold_frame" and not farm.rebuilt[rep.id] then return "cold_frame" end
end

-- A new field is drawn by two stakes at opposite corners (Hans, 2026-12-09).
-- Given the first stake { col, row } and the tile Thea faces now, the field
-- between them as { col, row, w, h }, each side cut to maxSide tiles.
function farm.fieldBetween(a, col, row, maxSide)
  local c1 = math.max(a.col - maxSide + 1, math.min(a.col + maxSide - 1, col))
  local r1 = math.max(a.row - maxSide + 1, math.min(a.row + maxSide - 1, row))
  return { col = math.min(a.col, c1), row = math.min(a.row, r1),
           w = math.abs(c1 - a.col) + 1, h = math.abs(r1 - a.row) + 1 }
end

-- Is this plot under water (a pond)?
function farm.isWater(plot)
  return plot ~= nil and plot.height < 0 and not plot.dry
end
-- A pond, or a hole dug with the shovel (Hans, 2026-12-25: digging makes a plain
-- hole, not a pond). plot.dry = a hole with no water in it yet.
function farm.isSunk(plot) return plot ~= nil and plot.height < 0 end

-- How high the ground is at a tile (a plot's own height; elsewhere the
-- wild places' hills, src/map.lua groundHeight)
-- On the farm a plot's own height is what digging and piling have done,
-- on top of the rolling ground (data/terrain.lua hills). Below 0 is a pond,
-- which always lies at the water line.
-- Farm buildings that start as ruins (data/places.lua "ruin") and have been
-- rebuilt, by building ID (saved as "rebuilt")
farm.colours = {}
farm.rebuilt = {}
function farm.isRuined(def)
  return def.ruin ~= nil and not farm.rebuilt[def.id]
end
map.isRuined = farm.isRuined       -- so walls and doors (src/map.lua) can ask
-- the fence gaps and the dock (data/repairs.lua) share the "rebuilt" list
function map.isMended(id) return farm.rebuilt[id] == true end

function farm.heightAt(col, row)
  local plot = farm.plotAt(col, row)
  if plot then
    if plot.height < 0 then return plot.height end
    return map.groundHeight(col, row) + plot.height
  end
  return map.groundHeight(col, row)
end
map.heightAt = farm.heightAt   -- so walking (src/player.lua) can ask the map
-- (only the digging and piling count as steps for walking; the hills don't)
map.stepAt = function(col, row)
  local plot = farm.plotAt(col, row)
  return plot and math.max(0, plot.height) or 0
end

-- For saving: everything about each plot that can change, by plot id.
-- (Its place on the map never changes, so that isn't saved.)
local SAVED_FIELDS = { "soil", "wet", "crop", "growth", "mowed", "mulched", "blocked", "gaveStone",
                       "height", "wild", "lastFamily", "tired", "lively", "pest", "trellis", "composted", "helped", "weeds", "ribbon", "picks", "vineOf", "vines", "field",
                       "cover", "frameBed", "coverCorner", "decor", "tint", "dry", "under", "overgrown" }

-- Turned earth out on the grass, not in the garden: a hole, or one filled in
function farm.isBare(plot)
  return plot.soil == "loose" and not plot.field and not plot.crop and not plot.cover and not plot.vineOf and not plot.blocked
end

-- One morning of growing for wild ground: returns its new soil and wild count
local function growGrass(soil, wild)
  if soil ~= "grass" and soil ~= "fallow" then return soil, wild end
  wild = wild + 1
  if soil == "grass" and wild >= farming.wild.tallAfter then soil = "fallow"
  elseif soil == "fallow" and wild >= farming.wild.meadowAfter then soil = "meadow" end
  return soil, wild
end

-- What an untouched plot looks like after farm.grown mornings
local function untouchedNow(plot)
  local soil, wild = plot.startSoil, plot.startWild
  if plot.startHeight < 0 then return soil, wild end       -- (a pond: nothing grows)
  for _ = 1, farm.grown do
    if soil ~= "grass" and soil ~= "fallow" then break end
    soil, wild = growGrass(soil, wild)
  end
  return soil, wild
end

-- Ground Thea works, or has a crop on: the only ground that needs its water watched
local function isWorked(p)
  return p.field or p.crop or p.vineOf or p.soil == "bed" or p.soil == "loose" or p.soil == "hard" or p.wet > 0
end

-- Those plots in one short list, so farm.update needn't look through the whole
-- farm every frame. It's made again after anything changes (farm.worked = nil).
local function workedPlots()
  if not farm.worked then
    farm.worked = {}
    for _, p in ipairs(farm.plots) do if isWorked(p) then farm.worked[#farm.worked + 1] = p end end
  end
  return farm.worked
end

-- Has nothing but the grass changed here since the farm was new?
local OWN = { soil = true, wild = true, height = true, field = true }
local function untouched(plot)
  local soil, wild = untouchedNow(plot)
  if plot.soil ~= soil or plot.wild ~= wild or plot.height ~= plot.startHeight then return false end
  if plot.field then return false end
  for _, f in ipairs(SAVED_FIELDS) do
    local v = plot[f]
    if v and v ~= 0 and not OWN[f] then return false end
  end
  return true
end

function farm.saveData()
  local plots = {}
  for _, plot in ipairs(farm.plots) do
    -- the farm is big and most of it is wild: only save where something was done
    if not untouched(plot) then
      local p = {}
      for _, f in ipairs(SAVED_FIELDS) do p[f] = plot[f] end
      p.col, p.row = plot.col, plot.row      -- where it is: this is its saved ID
      plots[#plots + 1] = p
    end
  end
  local rebuilt = {}
  for id in pairs(farm.rebuilt) do rebuilt[#rebuilt + 1] = id end
  table.sort(rebuilt)
  local cleared = {}
  for id in pairs(farm.cleared) do cleared[#cleared + 1] = id end
  table.sort(cleared)
  return { toadHouse=farm.toadHouse, chores=farm.chores, savedTints=farm.savedTints, leaves=farm.leaves, puddles=farm.puddles, carrots = farm.carrots, plots = plots, grown = farm.grown, trees = farm.trees, rebuilt = rebuilt, cleared = cleared, colours = farm.colours, edges = farm.edges, bin = farm.bin, cellar = farm.cellar, finds = farm.finds, sawLadybugs = farm.sawLadybugs }
end

-- Very old saves (version 1) only remember each plot's place in the list.
-- Before the trees came, tree tiles were plots too, so those saves need the
-- old list: pass treesWerePlots = true for them.
local function oldPlotList(treesWerePlots)
  local list = {}
  local letters = treesWerePlots and { "g", "m", "h", "M", "P" } or { "g", "m", "h" }
  for _, letter in ipairs(letters) do
    for _, t in ipairs(map.find(letter)) do table.insert(list, t) end
  end
  table.sort(list, function(a, b) return a.row < b.row or (a.row == b.row and a.col < b.col) end)
  return list
end

-- the heights data/terrain.lua no longer starts with (by tile)
local retiredHeight = {}
for _, t in ipairs(terrain.retired or {}) do retiredHeight[t[2] * 4096 + t[1]] = t[3] end

function farm.loadData(data, treesWerePlots, version)
  farm.roomVersion = farm.roomVersion + 1
  farm.version = farm.version + 1   -- replace cached terrain from the previous farm
  farm.sawLadybugs, farm.ladybugNews = data.sawLadybugs, nil
  require("src.decor").clear(farm)
  farm.savedTints=data.savedTints or {}
  farm.toadHouse = data.toadHouse
  farm.cellar = data.cellar
  farm.finds = data.finds         -- nil on farms from before 2026-12-24: they stay as they were
  farm.bin = data.bin   -- absent through v14, scraps stay in the bag
  farm.colours = data.colours or {}
  farm.edges = data.edges or {}   -- (absent before the winter sharpening)
  farm.carrots = data.carrots or 0
  farm.chores = data.chores or {}
  farm.leaves, farm.puddles = data.leaves or {}, data.puddles or {}
  farm.trees = data.trees or {}
  farm.rebuilt = {}                       -- (older saves: nothing rebuilt yet)
  for _, id in ipairs(data.rebuilt or {}) do farm.rebuilt[id] = true end
  farm.rebuilt["base.garden_shed"] = true               -- (open from the start: see farm.setup)
  farm.cleared = {}
  for _, id in ipairs(data.cleared or {}) do farm.cleared[id] = true end
  if not data.cleared then                -- (older saves: a tidy farm stays tidy)
    for _, c in ipairs(clutter.list) do farm.cleared[c.id] = true end
  end
  -- the wild ground a save leaves out has grown for this many mornings
  farm.grown = data.grown or 0
  farm.worked = nil
  for _, plot in ipairs(farm.plots) do
    for _, f in ipairs(SAVED_FIELDS) do plot[f] = nil end
    plot.soil, plot.wild = untouchedNow(plot)
    plot.height, plot.field = plot.startHeight, plot.startField
    plot.wet, plot.growth, plot.mowed = 0, 0, false
  end
  farm.setTiles()
  local old
  for i, saved in pairs(data.plots or {}) do
    local plot
    if saved.col then
      plot = farm.plotAt(saved.col, saved.row)
    else
      old = old or oldPlotList(treesWerePlots)
      local t = old[i]
      plot = t and farm.plotAt(t.col, t.row)   -- nil for a tile that's now a tree
    end
    if plot then
      local startHeight = plot.height
      for _, f in ipairs(SAVED_FIELDS) do plot[f] = saved[f] end
      -- v13 and earlier: even a fully ripe crop is still for food.
      if (version and version < 14) or not (crops[plot.crop] and crops[plot.crop].seedNote) then
        plot.ribbon = nil
      end
      plot.wet = plot.wet or 0
      plot.growth = plot.growth or 0
      -- before version 18 crops grew five times faster: keep each as far along as it was
      if version and version < 18 and crops[plot.crop] then
        local was = math.floor(crops[plot.crop].realDays * 24 / 70 + 0.5) * farming.secondsPerHour
        plot.growth = math.min(1, plot.growth / was) * crops[plot.crop].growTime
      end
      plot.wild = plot.wild or 0          -- older saves: the grass starts growing back now
      plot.height = plot.height or startHeight or 0   -- older saves: the starting pond and rise
      -- older saves: the square rise and ridge became round hills (data/terrain.lua)
      if retiredHeight[plot.row * 4096 + plot.col] == plot.height then plot.height = 0 end
      -- older saves have no farmland yet: the old field, and any ground
      -- already worked, counts (so nobody's beds stop working)
      if plot.field == nil then
        plot.field = map.letter(plot.col, plot.row) == "h" or plot.soil == "hard"
          or plot.soil == "loose" or plot.soil == "bed"
      end
      if plot.decor then require("src.decor").register(farm,plot) end
      if not coverDefs[plot.cover or ""] then plot.cover, plot.coverCorner = nil, nil end
    end
  end
  listCovers()
end

-- Tall grass or a meadow: the scythe comes first
function farm.isTall(plot)
  return plot.soil == "fallow" or plot.soil == "meadow"
end

-- Each morning (not in winter): grass nobody looks after grows back.
-- Mowed grass turns tall, and tall grass turns into a wildflower meadow.
-- Worked soil (loosened, raked) and anything with a crop stays as it is.
function farm.growWild(frozen)
  if frozen then return end
  farm.grown = farm.grown + 1
  for _, plot in ipairs(farm.plots) do
    if farm.isBare(plot) and plot.height >= 0 then
      plot.wild = (plot.wild or 0) + 1             -- turned earth: grass creeps back in from the sides
      if plot.wild >= farming.wild.healAfter then plot.soil, plot.wild, plot.mowed = "grass", 0, true end
    elseif not plot.crop and not plot.blocked and not plot.cover and plot.height >= 0 then
      local soil, wild = growGrass(plot.soil, plot.wild or 0)
      if soil ~= plot.soil then plot.soil, plot.mowed = soil, false end
      plot.wild = wild
    end
  end
end

function farm.plotAt(col, row)
  return farm.byTile[row] and farm.byTile[row][col]
end

-- ------------------------------------------------------------ crop habits
-- The season right now ("spring", "summer"...), set by main.lua each frame.
-- nil means "don't care" (the rules check in tests/sim.lua).
farm.season = nil

-- How well a crop suits the season: 1 = full speed (data/farming.lua seasonFit)
-- (plot is optional: under glass, spring and autumn are as good as summer)
local function seasonFit(def, plot)
  if not farm.season then return 1 end
  if plot and (farm.season == "spring" or farm.season == "autumn") and warmCover(plot) then return 1 end
  local fit = farming.seasonFit[def.likes or "cool"]
  return fit and fit[farm.season] or 1
end
-- How fast the crop on a plot grows while its ground is wet. growRate comes
-- from the season and weather: 0 in winter, when only cool-season crops in a
-- poly tunnel keep going, slowly.
local function growSpeed(def, plot, growRate)
  local soilSpeed = farming.soils[plot.soil].growth
  if plot.pest then soilSpeed = soilSpeed * pestRules.growth end
  if plot.tired then soilSpeed = soilSpeed * farming.tiredGrowth end
  if plot.composted then soilSpeed = soilSpeed * farming.compost.growth end
  if plot.weeds and farming.weeds.soils[plot.soil] then soilSpeed = soilSpeed*farming.weeds.growth end
  local winter = farm.season == "winter" and plot.cover and coverDefs[plot.cover].winter
  if winter then
    if def.likes == "warm" then return 0 end
    return soilSpeed * winter * (testing.on and testing.growthSpeed or 1)
  end
  return soilSpeed * growRate * seasonFit(def, plot)
end
-- Is the ground here frozen solid in winter? (not inside a poly tunnel)
function farm.freezes(plot)
  return not (plot.cover and coverDefs[plot.cover].winter)
end
farm.seasonFit = function(cropId) return seasonFit(crops[cropId]) end

-- Squash vines: a spreading crop, once it's half grown, sends vines into
-- empty neighbouring tiles (data/crops.lua habit.spreads = how many). A vine
-- tile can't be planted until the squash is picked. A squash with no room
-- to spread gives less.
local NEIGHBOURS = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
local function plotKey(plot) return plot.col .. "," .. plot.row end

local function freeForVine(p)
  return p and not p.crop and not p.trellis and not p.blocked and not p.vineOf and p.height >= 0 and not farm.standingOn(p)
end

local function spreadVines(plot, def)
  local want = def.habit and def.habit.spreads
  if not want or (plot.vines or 0) >= want then return end
  if plot.growth < def.growTime / 2 then return end
  for _, d in ipairs(NEIGHBOURS) do
    if (plot.vines or 0) >= want then break end
    local n = farm.plotAt(plot.col + d[1], plot.row + d[2])
    if freeForVine(n) then
      n.vineOf = plotKey(plot)
      plot.vines = (plot.vines or 0) + 1
    end
  end
end

-- The crop is gone (picked, eaten or frosted): its vines wither too
-- A game year is short, so count crops instead of years. Only the first
-- picking (food, flowers or seeds) counts. Losing an unpicked crop does not.
local function rememberHarvest(plot)
  if plot.picks then return end
  local family = crops[plot.crop].family
  plot.lively = plot.composted or (plot.lastFamily and plot.lastFamily ~= family) or nil
  plot.lastFamily = family
end

local function repeats(plot, id)
  return not plot.composted and plot.lastFamily and plot.lastFamily == crops[id].family
end

local function clearCrop(plot)
  plot.pest = nil
  plot.composted = nil
  if plot.vines then
    local key = plotKey(plot)
    for _, d in ipairs(NEIGHBOURS) do
      local n = farm.plotAt(plot.col + d[1], plot.row + d[2])
      if n and n.vineOf == key then n.vineOf = nil end
    end
  end
  plot.helped, plot.weeds, plot.ribbon = nil, nil, nil
  plot.crop, plot.growth, plot.picks, plot.vines = nil, 0, nil, nil
end

-- Which stage (1, 2 or 3) a plot's crop is at, or nil if empty.
-- The last stage (orange carrot) shows only when it's truly ready to pick.
function farm.stage(plot)
  if not plot.crop then return nil end
  local def = crops[plot.crop]
  if farm.isReady(plot) then return def.stages end
  local s = math.floor(plot.growth / def.growTime * (def.stages - 1)) + 1
  return math.min(s, def.stages - 1)
end

-- Each relationship is directional. A diagonal never counts.
local sides = {{1,0},{-1,0},{0,1},{0,-1}}
local function beside(plot,id)
  local pair = neighbours.pairs[id]
  if not pair then return end
  for _,d in ipairs(sides) do
    local other = farm.plotAt(plot.col+d[1],plot.row+d[2])
    if other and other.crop==pair.helper then return pair end
  end
end

function farm.plantHint(plot,id)
  if not plot.crop and repeats(plot,id) then
    return "This family just grew here. I'd try something different."
  end
  if plot.trellis and not plot.crop then return "The peas would love this." end
  if plot.crop or not stats.has("base.good_neighbours") then return end
  local pair = beside(plot,id)
  return pair and pair.hint
end

function farm.helped(plot)
  if plot.helped and stats.has("base.good_neighbours") then return neighbours.pairs[plot.crop] end
end

-- Once per morning, after frost. Never use the order of the harvest to decide help.
local function morning(day, rained)
  compost.morning(farm.bin, farm.season)
  local skilled = stats.has("base.good_neighbours")
  local weeds = farming.weeds
  for _,p in ipairs(farm.plots) do
    if farm.season == "winter" and p.lastFamily then
      if p.tired then farm.changes.all = true end
      p.lastFamily, p.tired, p.lively = nil, nil, p.composted
    end
    if p.crop then
      if p.ribbon and p.ribbon > 0 then p.ribbon = p.ribbon - 1 end
      if skilled and not p.helped and beside(p,p.crop) then p.helped = true end
      if not p.pest and weeds.soils[p.soil] and not p.mulched and not farm.isReady(p)
          and farm.season~="winter" and (p.col+2*p.row+day)%weeds.interval==0 then
        p.weeds = true
      end
    end
  end
  pests.morning(farm, day, rained)
end

-- How many this plot will give when it is picked: its soil, a good neighbour,
-- room for vines, and bees
function farm.yield(plot)
  local n = farming.soils[plot.soil].yield
  if farm.helped(plot) then n = n + neighbours.bonus end
  -- a spreading crop (squash) that had no room for its vines gives less
  local def = plot.crop and crops[plot.crop]
  if plot.trellis and def and def.habit and def.habit.trellis then n = n + farming.trellisBonus end
  local spreads = def and def.habit and def.habit.spreads
  if spreads and (plot.vines or 0) < spreads then n = math.max(1, n - 1) end
  -- a crop that needs bees (squash) sets more fruit with bees close by: the
  -- hive's honeybees or the bee hotel's wild bees (src/bees.lua, set by main.lua)
  if def and def.habit and def.habit.needsBees and farm.pollinated and farm.pollinated(plot.col, plot.row) then
    n = n + require("data.bees").pollinated
  end
  return n
end

-- main.lua sets this: function(col, row) -> true when bees reach that tile
farm.pollinated = nil

function farm.isReady(plot)
  return plot.crop ~= nil and plot.growth >= crops[plot.crop].growTime
end

-- Would this action work right now? (Used for the button hints too.)
function farm.paintOf(id)
  if type(id)=="number" then return farm.plots[id] and farm.plots[id].tint end
  local colour = farm.colours[id]
  return paints.tins[colour] and colour or (paints.targets[id] or {}).default
end

function farm.paintTarget(col, row)
  if map.regionOfRow(row) ~= "farm" then return end
  local p=farm.plotAt(col,row)
  if p and p.decor=="base.birdhouse" then return p.id end
  local rep, building = map.repairAt(col,row), map.buildingAt(col,row)
  local letter = map.letter(col,row)
  for id, target in pairs(paints.targets) do
    if (rep and rep.id == id) or (building and building.def and building.def.id == id)
        or (target.letter and target.letter == letter) then return id end
  end
end

function farm.paintProblem(id, tin)
  local target = paints.targets[id]
  local p = farm.plots[id]
  if p and p.decor=="base.birdhouse" then target={} end
  if not target then return "I could paint the mailbox, stand, pump, birdhouse or the shed's posts." end
  if target.clear and not farm.rebuilt[id] then return "I'd better clear the fallen boards first." end
  if target.repair and not map.isMended(id) then return "I'd better mend the pump first." end
  if not paints.tins[tin] or require("src.bag").count(tin)<1 then return "That tin's empty." end
  if farm.paintOf(id)==tin then return "It's already that colour. I'll save the paint." end
end

local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
-- Water fills this hole, and runs on into any dry ones beside it
local function flood(plot)
  plot.dry = nil
  for _, d in ipairs(SIDES) do
    local p = farm.plotAt(plot.col + d[1], plot.row + d[2])
    if p and p.dry then flood(p) end
  end
end

function farm.canApply(action)
  if action.type == "gardenMorning" then return type(action.day) == "number" end
  if action.type == "paint" then return not farm.paintProblem(action.id, action.tin) end
  if action.type == "rain" or action.type == "frost" then return true end   -- the whole farm
  if action.type == "sharpen" then
    local s = require("src.workshop").toSharpen()
    return s ~= nil and s.tool == action.id
  end
  if action.type == "rebuild" then return not farm.rebuilt[action.id] end
  if action.type == "clear" then return clutter.byId[action.id] ~= nil and not farm.cleared[action.id] end
  if require("src.farm_finds").isAction(action.type) then
    return require("src.farm_finds").can(farm, action)
  end
  if action.type == "chop" then                   -- a tree, not a plot
    return map.isTree(action.col, action.row) and not farm.isStump(action.col, action.row)
  end
  local plot = farm.plots[action.plot]
  if not plot then return false end
  local t = action.type
  if t=="setToadHouse" then
    return not farm.toadHouse and require("src.bag").built["base.toad_house"]
      and map.regionAt(plot.col,plot.row)=="farm" and freeForVine(plot)
      and not farm.underCover(plot) and not map.isSolid(plot.x,plot.y)
  end
  if t=="moveToadHouse" then
    local h=farm.toadHouse
    return h and h.col==plot.col and h.row==plot.row
  end
  if t=="setDecor" then return not require("src.decor").problem(farm,plot,action.item) end
  if t=="liftDecor" then return plot.decor~=nil end
  if t=="setCellar" or t=="moveCellar" or t=="store" or t=="withdraw" then
    return require("src.cellar").can(farm, plot, action)
  end
  if t=="setBin" or t=="moveBin" or t=="bin" or t=="spread" then
    return compost.can(farm,plot,t)
  end
  -- The soil can't be worked while something is growing in it
  if plot.blocked or farm.standingOn(plot) then return false end   -- something is built or lying here
  if plot.vineOf and t ~= "water" and t ~= "mulch" then return false end   -- squash vines lie here
  -- (a pond can only be dug where the ground is low: up a hill the water
  -- would just drain away)
  -- a cold frame goes on any open ground; a tunnel goes over anything but
  -- tall grass, crops and all
  if t == "cover" then
    local def = coverDefs[action.cover]
    if def and def.w then return farm.polyTunnelProblem(action.cover, plot.col, plot.row) == nil end
    if def and def.mesh and (plot.trellis or plot.soil~="bed") then return false end
    return def ~= nil and not farm.underCover(plot) and plot.height >= 0
      and (def.bed and not plot.crop or not def.bed and not farm.isTall(plot))
  end
  local poly = t == "uncover" and farm.polyTunnelAt(plot.col, plot.row)
  if poly then                                    -- a poly tunnel has to be empty first
    for r = poly.row, poly.row + poly.h - 1 do
      for c = poly.col, poly.col + poly.w - 1 do
        local p = farm.plotAt(c, r)
        if p.crop or p.vineOf then return false end
      end
    end
    return true
  end
  if t == "uncover" then return plot.cover ~= nil and not (coverDefs[plot.cover].bed and plot.crop) end
  if farm.underCover(plot) and (t == "dig" or t == "pile" or t == "plough") then return false end
  if plot.trellis and (t=="dig" or t=="pile") then return false end
  if t == "dig" then
    return not plot.crop and plot.height > terrain.lowest
      and (plot.height > 0 or map.groundHeight(plot.col, plot.row) < 0.3)
  end
  if t == "pile" then return not plot.crop and plot.height < terrain.highest end
  if t == "pour" then return plot.height < 0 and plot.dry == true end
  if plot.height < 0 then return false end              -- nothing else works in a pond or a hole
  if t == "saveSeed" then
    return farm.isReady(plot) and not plot.weeds and not plot.ribbon
      and crops[plot.crop].seedNote ~= nil and stats.has("base.seed_saver")
  end
  if t == "gatherSeed" then return plot.ribbon == 0 and farm.isReady(plot) end
  if t=="setTrellis" then
    return plot.cover~="base.insect_net" and not plot.trellis and (not plot.crop or farm.stage(plot)==1)
      and require("src.bag").count("base.trellis")>0
  end
  if t=="liftTrellis" then return plot.trellis and not plot.crop end
  if t == "pickPest" then return plot.pest == "caterpillar" or plot.pest == "slug" end
  if t == "weed" then return plot.crop ~= nil and plot.weeds == true end
  if t == "pull" then return plot.overgrown == true and not plot.crop end
  if t == "mow" then return farm.isTall(plot) and not plot.crop end
  if t == "mulch" then return not farm.isTall(plot) and not plot.mulched end
  if t == "loosen" then return plot.field and (plot.soil == "hard" or plot.soil == "grass") and not plot.crop end
  if t == "rake" then return plot.field and plot.soil == "loose" and not plot.crop end
  -- the neighbour's horses turn any open ground into farmland
  if t == "plough" then return not plot.field and not plot.crop end
  if t == "plant" then return not plot.crop and not plot.vineOf end
  if t == "water" then return plot.crop ~= nil or plot.soil == "bed" end
  if t == "harvest" then return plot.ribbon ~= 0 and farm.isReady(plot) end
  if t == "eaten" then return plot.crop ~= nil end
  return false
end

-- Can a push tool (data/tools.lua "row") do its job on this tile? The mower can't
-- cut meadows, and the seeder needs loosened soil or a bed.
function farm.rowTile(action, plot)
  if action == "mow" and plot.soil == "meadow" then return false end
  if action == "plant" and plot.soil ~= "loose" and plot.soil ~= "bed" then return false end
  return farm.canApply({ type = action, plot = plot.id })
end

-- The tiles after this one that a push tool works too, straight ahead along the
-- grid (facing: "up", "down", "left", "right"), length tiles in all. It stops at
-- the first tile it can't do, or where the ground steps up or down.
local AHEAD = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
function farm.rowFrom(plot, action, facing, length)
  local list, step = {}, AHEAD[facing]
  for i = 1, length - 1 do
    local p = farm.plotAt(plot.col + step[1] * i, plot.row + step[2] * i)
    if not p or p.height ~= plot.height or not farm.rowTile(action, p) then break end
    list[#list + 1] = p
  end
  return list
end

-- The one place farm changes happen. Returns true if the action worked.
farm.version = 0   -- goes up with every change, so the drawing code knows to redraw the ground
-- Which tiles changed since the drawing code last looked: { {col, row}, ... },
-- or changes.all = true when the whole farm changed (rain, frost). The ground
-- picture (src/world_draw.lua) repaints only around the tiles listed.
farm.changes = {}
local function noteChange(col, row)
  local c = farm.changes
  if not col or #c >= 64 then c.all = true; return end
  c[#c + 1] = { col, row }
end
function farm.clearChanges() farm.changes = {} end
-- Goes up only when something may look different indoors, so that digging in
-- the yard doesn't repaint the room behind the greenhouse glass (src/glass_rooms.lua).
farm.roomVersion = 0
local function noteRoom(row)
  local yard = map.regions.farm
  if not row or row < yard.first or row > yard.last then farm.roomVersion = farm.roomVersion + 1 end
end

function farm.apply(action)
  if not farm.canApply(action) then return false end
  farm.worked = nil
  noteRoom(action.plot and farm.plots[action.plot] and farm.plots[action.plot].row or action.row)
  -- Both only change the look of a standing crop: a new version redraws it
  -- (src/stills.lua keeps crops as pictures), but no ground needs repainting.
  if action.type == "gardenMorning" then
    morning(action.day, action.rained)
    farm.version = farm.version + 1
    return true
  elseif action.type == "pickPest" then
    farm.plots[action.plot].pest = nil
    farm.version = farm.version + 1
    return true
  elseif action.type == "weed" then
    require("src.bag").add("base.compost")
    farm.plots[action.plot].weeds = nil
    farm.version = farm.version + 1
    return true
  end
  farm.version = farm.version + 1
  local p = action.plot and farm.plots[action.plot]
  noteChange(p and p.col or action.col, p and p.row or action.row)
  if action.type=="setToadHouse" then
    farm.toadHouse={col=p.col,row=p.row}
    p.blocked=true
    return true
  elseif action.type=="moveToadHouse" then
    farm.toadHouse,p.blocked=nil,nil
    return true
  end
  if action.type=="setDecor" or action.type=="liftDecor" then
    require("src.decor").apply(farm,p,action)
    return true
  end
  if action.type=="setCellar" or action.type=="moveCellar" or action.type=="store" or action.type=="withdraw" then
    require("src.cellar").apply(farm, p, action)
    return true
  end
  if action.type=="setBin" or action.type=="moveBin" or action.type=="bin" or action.type=="spread" then
    compost.apply(farm,p,action.type)
    return true
  end
  if action.type == "sharpen" then
    farm.edges[action.id] = require("src.day").year()
    return true
  end
  if action.type == "paint" then
    require("src.bag").take(action.tin)
    if type(action.id)=="number" then farm.plots[action.id].tint=action.tin
    else farm.colours[action.id] = action.tin end
    return true
  end
  if action.type == "rain" then
    for _, p in ipairs(farm.plots) do
      -- (only worked ground and crops: wet wild grass changes nothing and there's a lot of it.
      --  Rain runs off a tunnel.)
      if isWorked(p) and not (p.cover and coverDefs[p.cover].dry) then p.wet = farming.wetTime end
    end
    return true
  end
  if action.type == "frost" then
    -- a frosty night: tender crops (tomato, beans, pepper, corn, squash) die;
    -- hardy ones shrug it off. farm.lastFrosted lists what was lost.
    farm.lastFrosted = {}
    for _, p in ipairs(farm.plots) do
      if p.crop and crops[p.crop].frost == "tender" and not warmCover(p) then
        farm.lastFrosted[p.crop] = (farm.lastFrosted[p.crop] or 0) + 1
        clearCrop(p)
      end
    end
    return true
  end
  if action.type == "rebuild" then          -- a ruined farm building, built again
    farm.rebuilt[action.id] = true
    for _, rep in ipairs(map.repairs) do
      -- a mended cold frame comes with a bed inside, raked and ready
      if rep.id == action.id and rep.kind == "cold_frame" then
        local p = farm.plotAt(rep.tiles[1][1], map.regions.farm.first + rep.tiles[1][2] - 1)
        if not p.crop then p.field, p.soil, p.mowed, p.wild = true, "bed", true, 0 end
      end
    end
    farm.setTiles()
    return true
  end
  if require("src.farm_finds").isAction(action.type) then
    require("src.farm_finds").apply(farm, action)
    return true
  end
  if action.type == "clear" then            -- a piece of junk picked up
    farm.cleared[action.id] = true
    farm.setTiles()
    return true
  end
  if action.type == "chop" then
    local key = treeKey(action.col, action.row)
    local t = farm.trees[key] or { chops = 0 }
    t.chops = t.chops + 1
    farm.lastFelled = t.chops >= farming.tree.chops
    if farm.lastFelled then t = { stump = action.day or 1 } end
    farm.trees[key] = t
    return true
  end
  local plot = farm.plots[action.plot]
  local t = action.type
  plot.wild = 0                     -- any work keeps the wild grass back
  if t=="setTrellis" then
    require("src.bag").take("base.trellis")
    plot.trellis = true
  elseif t=="liftTrellis" then
    require("src.bag").add("base.trellis")
    plot.trellis = nil
  elseif t == "mow" then
    farm.lastMowedMeadow = plot.soil == "meadow"
    plot.soil = "grass"
    plot.mowed = true
  elseif t == "loosen" then
    plot.soil = "loose"
  elseif t == "rake" then
    plot.soil = "bed"
  elseif t == "plough" then            -- the neighbour's horses: new farmland, turned over
    plot.field = true
    plot.soil, plot.mowed, plot.mulched = "loose", true, false
  elseif t == "plant" then
    plot.helped, plot.weeds, plot.ribbon = nil, nil, nil
    plot.tired = repeats(plot, action.crop) or nil
    if plot.tired then plot.lively = nil end
    plot.crop = action.crop
    -- a seedling from the potting bench has a head start on a seed
    plot.growth = action.seedling and crops[action.crop].growTime * require("data.seedlings").headStart or 0
  elseif t == "water" then
    -- The directed stream from the can dislodges aphids. Ordinary rain does not.
    if plot.pest == "aphids" then plot.pest = nil end
    plot.wet = farming.wetTime
  elseif t == "dig" then             -- the shovel: one level down
    plot.height = plot.height - 1
    -- (what the ground was comes back when the hole is filled in; tall grass comes back short)
    if plot.height == -1 then
      plot.under = (plot.soil == "fallow" or plot.soil == "meadow") and "grass"
        or plot.soil == "bed" and "loose" or plot.soil
    end
    plot.soil, plot.mowed, plot.mulched = "loose", true, false
    if plot.height < 0 then
      plot.wet, plot.wild = 0, 0
      -- a dry hole, unless it opens into a pond beside it
      plot.dry = true
      for _, d in ipairs(SIDES) do
        if farm.isWater(farm.plotAt(plot.col + d[1], plot.row + d[2])) then plot.dry = nil end
      end
      if not plot.dry then flood(plot) end
    end
  elseif t == "pull" then            -- years of weeds out of Mum's garden, by hand: loose soil under them
    plot.overgrown, plot.soil, plot.wild, plot.mowed = nil, "loose", 0, true
  elseif t == "pour" then            -- a can of water into a hole: it's a pond now
    flood(plot)
  elseif t == "pile" then            -- earth: one level up (or fill a pond)
    plot.height = plot.height + 1
    plot.soil, plot.mowed, plot.mulched = plot.field and plot.height == 0 and plot.under or "loose", true, false
    plot.dry, plot.under, plot.wild = nil, nil, 0
  elseif t == "cover" then            -- a cold frame or a tunnel section set down
    local def = coverDefs[action.cover]
    if def.w then
      for r = plot.row, plot.row + def.h - 1 do
        for c = plot.col, plot.col + def.w - 1 do
          coverPlot(farm.plotAt(c, r), action.cover)
          noteChange(c, r)
        end
      end
      plot.coverCorner = true
    else
      coverPlot(plot, action.cover)
    end
    listCovers()
  elseif t == "uncover" then
    local poly = farm.polyTunnelAt(plot.col, plot.row)
    if poly then
      for r = poly.row, poly.row + poly.h - 1 do
        for c = poly.col, poly.col + poly.w - 1 do
          uncoverPlot(farm.plotAt(c, r))
          noteChange(c, r)
        end
      end
    else
      uncoverPlot(plot)
    end
    listCovers()
  elseif t == "mulch" then
    plot.mulched = true   -- straw keeps the ground wet longer
  elseif t == "saveSeed" then
    plot.ribbon = farming.seedMornings
  elseif t == "gatherSeed" then
    rememberHarvest(plot)
    require("src.bag").add(require("src.market").seedItem(plot.crop), farming.seedYield)
    clearCrop(plot)
  elseif t == "harvest" then
    rememberHarvest(plot)
    plot.pest = nil
    plot.ribbon = nil  -- even repeat crops lose the ribbon on an early pick
    local def = crops[plot.crop]
    farm.lastPicked = farm.yield(plot) + (action.fork and def.root and farming.forkBonus or 0)   -- so the game can say how many
    farm.lastPickedCrop = plot.crop      -- and what (anything but carrots goes in the bag)
    if plot.crop == "base.carrot" then farm.carrots = farm.carrots + farm.lastPicked end
    -- "repeat" crops (tomatoes, beans...) grow more to pick, a few times over
    plot.picks = (plot.picks or 0) + 1
    farm.picksLeft = 0
    if def.harvest == "repeat" and plot.picks < (def.picks or 1) then
      plot.growth = math.max(0, def.growTime - (def.regrowHours or 1) * farming.secondsPerHour)
      farm.picksLeft = def.picks - plot.picks
    else
      clearCrop(plot)
    end
  elseif t == "eaten" then            -- a wild animal ate the crop
    clearCrop(plot)
  end
  return true
end

-- Every frame: wet ground slowly dries, and crops in wet ground grow,
-- faster in better-prepared soil. dryRate comes from the weather:
-- 1 = normal, 2 = a hot day (dries twice as fast), 0 = rain (stays wet).
-- growRate comes from the season and weather: 1 = normal, 0 = frozen.
-- Mulched ground dries at half speed.
function farm.update(dt, dryRate, growRate)
  dryRate = dryRate or 1
  growRate = growRate or 1
  for _, plot in ipairs(workedPlots()) do
    if plot.wet > 0 then
      if plot.crop then
        local def = crops[plot.crop]
        if plot.growth ~= def.growTime then   -- ripe crops have nothing left to work out
          local speed = growSpeed(def, plot, growRate)
          plot.growth = math.min(plot.growth + dt * speed, def.growTime)
        end
        spreadVines(plot, def)
      end
      local drying = plot.mulched and farming.mulchDrying or 1
      -- (rain keeps the ground wet, dryRate 0, but not inside a tunnel)
      local rate = (dryRate == 0 and plot.cover and coverDefs[plot.cover].dry) and 1 or dryRate
      plot.wet = math.max(0, plot.wet - dt * rate * drying)
    end
  end
end

-- Hours of wet soil until this crop is ready, at today's growRate (nil if
-- it isn't growing at all, like in winter)
function farm.hoursLeft(plot, growRate)
  local def = crops[plot.crop]
  local speed = growSpeed(def, plot, growRate)
  if speed <= 0 then return nil end
  return (def.growTime - plot.growth) / speed / farming.secondsPerHour
end

-- Let a long stretch of time pass at once (while Thea sleeps), in small
-- steps so crops stop growing at the moment their ground dries out.
function farm.passTime(seconds, dryRate, growRate)
  local step = 5
  while seconds > 0 do
    farm.update(math.min(step, seconds), dryRate, growRate)
    seconds = seconds - step
  end
end

-- Plots with a crop in them (the raccoon picks from these; it doesn't care for flowers)
function farm.cropPlots()
  local list = {}
  for _, plot in ipairs(farm.plots) do
    if plot.crop and not crops[plot.crop].flower then table.insert(list, plot) end
  end
  return list
end

-- Tall grass is one painted picture split in four (tools/make_grass_tiles.py):
-- each tile shows the part for its place on the grid, so neighbours join.
local FALLOW = { [0] = { [0] = "fallow", [1] = "fallow_3" }, [1] = { [0] = "fallow_2", [1] = "fallow_4" } }
function farm.fallowName(col, row)
  return FALLOW[col % 2][row % 2]
end

-- Which tile sprite a plot shows right now. grassName is the yard grass
-- picture the map would use there.
function farm.tileName(col, row, grassName)
  local plot = farm.plotAt(col, row)
  if not plot then return grassName end
  local soil = plot.soil
  if soil == "fallow" then return farm.fallowName(col, row) end
  if soil == "meadow" then return (col * 3 + row) % 4 == 0 and "meadow_2" or "meadow" end
  if soil == "grass" then return plot.mowed and "mowed" or grassName end
  if soil == "hard" then return "soil_hard" end
  if soil == "loose" then return "soil_loose" end
  if plot.wet > 0 then return "plot_wet" end
  return "plot"
end

-- Wet ground that isn't a bed gets a dark, damp look drawn over it
function farm.drawWet(palette)
  for _, plot in ipairs(farm.plots) do
    if plot.wet > 0 and plot.soil ~= "bed" then
      love.graphics.setColor(palette.get("lake_dark", 0.3))
      love.graphics.rectangle("fill", plot.x - 12, plot.y - 12, 24, 24)
    end
  end
end

-- Straw mulch lying on one plot (at its flat world position)
function farm.drawMulch(plot)
  love.graphics.setColor(1, 1, 1)
  local straw = sprites.painted["base.straw"]
  if straw then      -- one tile, 64 pixels across
    love.graphics.draw(straw.image, plot.x - 12, plot.y - 12, 0, 24 / 64, 24 / 64)
    return
  end
  love.graphics.draw(sprites.itemsImage, sprites.items[3], plot.x - 12, plot.y - 12)
end

-- One growing crop (each stage is a 24x24 frame, centred on the plot)
-- A squash vine reaching into a neighbouring tile: the painted squash in leaf and
-- flower, a little bigger and mirrored on every second tile (or ChatGPT's old crops_vine.png)
function farm.drawVine(plot)
  love.graphics.setColor(1, 1, 1)
  if sprites.drawPainted("base.crops", "base.squash/2", 0, plot.x, plot.y + 7, (plot.col + plot.row) % 2 == 0, 1.2) then return end
  if stills.listening then stills.refuse(); return end
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.vineImage, math.floor(plot.x - 12), math.floor(plot.y - 12))
end

function farm.drawCrop(plot)
  love.graphics.setColor(1, 1, 1)
  if plot.trellis then sprites.drawPainted("garden.marks","trellis",0,plot.x,plot.y+8) end
  local stage = farm.stage(plot)
  if not stage then return end
  -- The painted crops (data/painted.lua) have three pictures: sprout, growing
  -- and ready. A crop with four stages shows "growing" for its middle two.
  local stages = crops[plot.crop].stages
  local picture = (stage >= stages) and 3 or math.min(stage, 2)
  -- its base stands on the plot's ground point (the same spot iso.standAt uses)
  local flower = crops[plot.crop].flower or crops[plot.crop].looks   -- (looks: a stand-in picture)
  if flower then
    sprites.drawPainted(flower[picture][1], flower[picture][2], 0, plot.x, plot.y + 8)
  elseif not sprites.drawPainted("base.crops", plot.crop .. "/" .. picture, 0, plot.x, plot.y + 8) then
    stills.sprite(sprites.cropsImage, sprites.crops[crops[plot.crop].row][stage],
      math.floor(plot.x - 12), math.floor(plot.y - 12))
  end
  -- weeds and the helpful ladybug go on top (src/garden_marks.lua)
  local helped = farm.helped(plot)
  local mark = helped and "help"
  if plot.ribbon then mark = helped and "seedHelp" or "seed" end
  if plot.pest then sprites.drawPainted(plot.pest=="slug" and "garden.slug" or "garden.marks", plot.pest, 0, plot.x, plot.y + 8) end
  if plot.weeds and not plot.ribbon then sprites.drawPainted("garden.marks", "weeds/" .. picture, 0, plot.x, plot.y + 8) end
  local lower = picture > 1 and require("data.painted").cropLower[plot.crop] or 0
  if mark then sprites.drawPainted("garden.marks", mark .. "/" .. picture, 0, plot.x, plot.y + 8 + lower) end
end

return farm
