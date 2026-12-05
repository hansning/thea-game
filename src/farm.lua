-- src/farm.lua: the state of every field tile, and the ONE function that
-- changes it: farm.apply(action).
--
-- Every grass or field tile is a "plot". Its soil can be:
--   fallow (tall grass) -> scythe -> grass (mowed)
--   grass or hard (packed) -> broadfork -> loose -> rake -> bed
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

local crops = require("data.crops")
local farming = require("data.farming")
local sprites = require("src.sprites")
local map = require("src.map")

local farm = {}

farm.plots = {}      -- list of plots; each is { col, row, x, y, soil, wet, crop, growth }
farm.byTile = {}     -- find a plot from its tile: farm.byTile[row][col]
farm.carrots = 0     -- how many carrots have been picked

-- Make a plot for every grass and field tile on the map
local START_SOIL = { g = "grass", m = "fallow", h = "hard" }
function farm.setup()
  farm.plots, farm.byTile, farm.carrots = {}, {}, 0   -- start clean (also for a new farm)
  for letter, soil in pairs(START_SOIL) do
    for _, t in ipairs(map.find(letter)) do
      local plot = {
        col = t.col, row = t.row,
        x = (t.col - 0.5) * map.TILE, y = (t.row - 0.5) * map.TILE,  -- centre, in pixels
        soil = soil, wet = 0, crop = nil, growth = 0,
        mowed = false,     -- true once tall grass has been cut (it looks different)
      }
      table.insert(farm.plots, plot)
      farm.byTile[t.row] = farm.byTile[t.row] or {}
      farm.byTile[t.row][t.col] = plot
    end
  end
  -- Number the plots in a fixed order (top to bottom, left to right),
  -- so both players' handhelds agree on which plot is which.
  table.sort(farm.plots, function(a, b) return a.row < b.row or (a.row == b.row and a.col < b.col) end)
  for i, plot in ipairs(farm.plots) do plot.id = i end
end

-- For saving: everything about each plot that can change, by plot id.
-- (Its place on the map never changes, so that isn't saved.)
local SAVED_FIELDS = { "soil", "wet", "crop", "growth", "mowed", "mulched", "blocked", "gaveStone" }

function farm.saveData()
  local plots = {}
  for i, plot in ipairs(farm.plots) do
    local p = {}
    for _, f in ipairs(SAVED_FIELDS) do p[f] = plot[f] end
    p.col, p.row = plot.col, plot.row      -- where it is: this is its saved ID
    plots[i] = p
  end
  return { carrots = farm.carrots, plots = plots }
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

function farm.loadData(data, treesWerePlots)
  farm.carrots = data.carrots or 0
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
      for _, f in ipairs(SAVED_FIELDS) do plot[f] = saved[f] end
      plot.wet = plot.wet or 0
      plot.growth = plot.growth or 0
    end
  end
end

function farm.plotAt(col, row)
  return farm.byTile[row] and farm.byTile[row][col]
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

-- How many carrots this plot will give, from the soil it was planted in
function farm.yield(plot)
  return farming.soils[plot.soil].yield
end

function farm.isReady(plot)
  return plot.crop ~= nil and plot.growth >= crops[plot.crop].growTime
end

-- Would this action work right now? (Used for the button hints too.)
function farm.canApply(action)
  if action.type == "rain" then return true end   -- rain falls on the whole farm
  local plot = farm.plots[action.plot]
  if not plot then return false end
  local t = action.type
  -- The soil can't be worked while something is growing in it
  if plot.blocked then return false end                -- something is built here
  if t == "mow" then return plot.soil == "fallow" and not plot.crop end
  if t == "mulch" then return plot.soil ~= "fallow" and not plot.mulched end
  if t == "loosen" then return (plot.soil == "hard" or plot.soil == "grass") and not plot.crop end
  if t == "rake" then return plot.soil == "loose" and not plot.crop end
  if t == "plant" then return not plot.crop end
  if t == "water" then return plot.crop ~= nil or plot.soil == "bed" end
  if t == "harvest" then return farm.isReady(plot) end
  if t == "eaten" then return plot.crop ~= nil end
  return false
end

-- The one place farm changes happen. Returns true if the action worked.
function farm.apply(action)
  if not farm.canApply(action) then return false end
  if action.type == "rain" then
    for _, p in ipairs(farm.plots) do p.wet = farming.wetTime end
    return true
  end
  local plot = farm.plots[action.plot]
  local t = action.type
  if t == "mow" then
    plot.soil = "grass"
    plot.mowed = true
  elseif t == "loosen" then
    plot.soil = "loose"
  elseif t == "rake" then
    plot.soil = "bed"
  elseif t == "plant" then
    plot.crop = action.crop
    plot.growth = 0
  elseif t == "water" then
    plot.wet = farming.wetTime
  elseif t == "mulch" then
    plot.mulched = true   -- straw keeps the ground wet longer
  elseif t == "harvest" then
    farm.lastPicked = farm.yield(plot)   -- so the game can say how many
    farm.carrots = farm.carrots + farm.lastPicked
    plot.crop = nil
    plot.growth = 0
  elseif t == "eaten" then            -- a wild animal ate the crop
    plot.crop = nil
    plot.growth = 0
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
  for _, plot in ipairs(farm.plots) do
    if plot.wet > 0 then
      if plot.crop then
        local def = crops[plot.crop]
        local speed = farming.soils[plot.soil].growth * growRate
        plot.growth = math.min(plot.growth + dt * speed, def.growTime)
      end
      local drying = plot.mulched and farming.mulchDrying or 1
      plot.wet = math.max(0, plot.wet - dt * dryRate * drying)
    end
  end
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

-- Plots with a crop in them (the raccoon picks from these)
function farm.cropPlots()
  local list = {}
  for _, plot in ipairs(farm.plots) do
    if plot.crop then table.insert(list, plot) end
  end
  return list
end

-- Which tile sprite a plot shows right now. grassName is the yard grass
-- picture the map would use there.
function farm.tileName(col, row, grassName)
  local plot = farm.plotAt(col, row)
  if not plot then return grassName end
  local soil = plot.soil
  if soil == "fallow" then return (col + row) % 3 == 0 and "fallow_2" or "fallow" end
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

-- Flat things on the ground: straw mulch
function farm.drawFlat()
  love.graphics.setColor(1, 1, 1)   -- white = draw sprites in their own colours
  for _, plot in ipairs(farm.plots) do
    if plot.mulched then
      love.graphics.draw(sprites.itemsImage, sprites.items[3], plot.x - 12, plot.y - 12)
    end
  end
end

-- One growing crop (each stage is a 24x24 frame, centred on the plot)
function farm.drawCrop(plot)
  local stage = farm.stage(plot)
  if not stage then return end
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.carrotImage, sprites.carrot[stage],
    math.floor(plot.x - 12), math.floor(plot.y - 12))
end

return farm
