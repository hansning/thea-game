-- src/farm.lua: the state of the farm (just one plot for now) and
-- the ONE function that changes it: farm.apply(action).
--
-- Why one function? Later, for two players on two handhelds, each change
-- (plant, harvest, eaten) is sent over the network as a small message like
-- { type = "plant", plot = 1, crop = "base.carrot" }. If every change already
-- goes through farm.apply, networking just means sending the same message to
-- the other handheld and calling farm.apply there too.

local crops = require("data.crops")
local sprites = require("src.sprites")

local farm = {}

farm.plots = {}      -- list of plots; each is { x, y, crop, growth }
farm.carrots = 0     -- how many carrots have been harvested

function farm.addPlot(x, y)
  table.insert(farm.plots, { x = x, y = y, crop = nil, growth = 0 })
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

-- The one place farm changes happen. Returns true if the action worked.
function farm.apply(action)
  local plot = farm.plots[action.plot]
  if not plot then return false end

  if action.type == "plant" then
    if plot.crop then return false end          -- already planted
    plot.crop = action.crop
    plot.growth = 0
    return true

  elseif action.type == "harvest" then
    if not farm.isReady(plot) then return false end
    plot.crop = nil
    plot.growth = 0
    farm.carrots = farm.carrots + 1
    return true

  elseif action.type == "eaten" then             -- a wild animal ate the crop
    if not plot.crop then return false end
    plot.crop = nil
    plot.growth = 0
    return true
  end

  return false
end

-- Crops grow a little every frame.
function farm.update(dt)
  for _, plot in ipairs(farm.plots) do
    if plot.crop then
      local def = crops[plot.crop]
      plot.growth = math.min(plot.growth + dt, def.growTime)
    end
  end
end

function farm.draw()
  for _, plot in ipairs(farm.plots) do
    local stage = farm.stage(plot)
    if stage then
      -- each crop stage is a 24x24 frame, centred on the plot
      love.graphics.setColor(1, 1, 1)   -- white = draw the sprite in its own colours
      love.graphics.draw(sprites.carrotImage, sprites.carrot[stage],
        math.floor(plot.x - 12), math.floor(plot.y - 12))
    end
  end
end

return farm
