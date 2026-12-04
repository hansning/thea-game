-- src/farm.lua: the state of every field tile, and the ONE function that
-- changes it: farm.apply(action).
--
-- Each field tile ("plot") goes through these soil stages:
--   hard  -> (broadfork) -> loose -> (rake) -> bed -> (seeds) -> bed with a crop
-- Watering makes a bed wet for a while. Crops only grow while their bed is wet.
-- After picking, the bed stays a bed: no digging again (that's no-till!).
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

-- Make a plot for every field tile ("h") on the map
function farm.setup()
  for _, t in ipairs(map.find("h")) do
    local plot = {
      col = t.col, row = t.row,
      x = (t.col - 0.5) * map.TILE, y = (t.row - 0.5) * map.TILE,  -- centre, in pixels
      soil = "hard", wet = 0, crop = nil, growth = 0,
    }
    table.insert(farm.plots, plot)
    plot.id = #farm.plots
    farm.byTile[t.row] = farm.byTile[t.row] or {}
    farm.byTile[t.row][t.col] = plot
  end
end

function farm.plotAt(col, row)
  return farm.byTile[row] and farm.byTile[row][col]
end

-- Which stage (1, 2 or 3) a plot's crop is at, or nil if empty.
function farm.stage(plot)
  if not plot.crop then return nil end
  local def = crops[plot.crop]
  local s = math.floor(plot.growth / def.growTime * def.stages) + 1
  return math.min(s, def.stages)
end

function farm.isReady(plot)
  return plot.crop ~= nil and plot.growth >= crops[plot.crop].growTime
end

-- Would this action work right now? (Used for the button hints too.)
function farm.canApply(action)
  local plot = farm.plots[action.plot]
  if not plot then return false end
  local t = action.type
  if t == "loosen" then return plot.soil == "hard" end
  if t == "rake" then return plot.soil == "loose" end
  if t == "plant" then return plot.soil == "bed" and not plot.crop end
  if t == "water" then return plot.soil == "bed" end
  if t == "harvest" then return farm.isReady(plot) end
  if t == "eaten" then return plot.crop ~= nil end
  return false
end

-- The one place farm changes happen. Returns true if the action worked.
function farm.apply(action)
  if not farm.canApply(action) then return false end
  local plot = farm.plots[action.plot]
  local t = action.type
  if t == "loosen" then
    plot.soil = "loose"
  elseif t == "rake" then
    plot.soil = "bed"
  elseif t == "plant" then
    plot.crop = action.crop
    plot.growth = 0
  elseif t == "water" then
    plot.wet = farming.wetTime
  elseif t == "harvest" then
    plot.crop = nil
    plot.growth = 0
    farm.carrots = farm.carrots + 1
  elseif t == "eaten" then            -- a wild animal ate the crop
    plot.crop = nil
    plot.growth = 0
  end
  return true
end

-- Every frame: wet beds slowly dry, and crops in wet beds grow.
function farm.update(dt)
  for _, plot in ipairs(farm.plots) do
    if plot.wet > 0 then
      if plot.crop then
        local def = crops[plot.crop]
        plot.growth = math.min(plot.growth + dt, def.growTime)
      end
      plot.wet = math.max(0, plot.wet - dt)
    end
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

-- Which tile sprite a field tile shows right now
function farm.tileName(col, row)
  local plot = farm.plotAt(col, row)
  if not plot or plot.soil == "hard" then return "soil_hard" end
  if plot.soil == "loose" then return "soil_loose" end
  if plot.wet > 0 then return "plot_wet" end
  return "plot"
end

function farm.draw()
  love.graphics.setColor(1, 1, 1)   -- white = draw sprites in their own colours
  for _, plot in ipairs(farm.plots) do
    local stage = farm.stage(plot)
    if stage then
      -- each crop stage is a 24x24 frame, centred on the plot
      love.graphics.draw(sprites.carrotImage, sprites.carrot[stage],
        math.floor(plot.x - 12), math.floor(plot.y - 12))
    end
  end
end

return farm
