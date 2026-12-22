-- tests/covers.lua: cold frames and caterpillar tunnels Thea sets down.
-- Run: luajit tests/covers.lua
love = {
  graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false

local farm = require("src.farm")
local map = require("src.map")
local bag = require("src.bag")
local stats = require("src.stats")
local farming = require("data.farming")
local yard = require("src.yard_draw")
stats.newGame(); farm.setup()

-- three free tiles in a row, on grass that was never ploughed
local a
for _, p in ipairs(farm.plots) do
  local free = true
  for i = 0, 3 do
    local q = farm.plotAt(p.col + i, p.row)
    if not q or q.field or q.crop or q.height ~= 0 or farm.standingOn(q) or map.repairAt(q.col, q.row) then free = false end
  end
  if free then a = p break end
end
local b, c, d = farm.plotAt(a.col + 1, a.row), farm.plotAt(a.col + 2, a.row), farm.plotAt(a.col + 3, a.row)
local function act(type, plot, extra)
  local action = { type = type, plot = plot.id }
  for k, v in pairs(extra or {}) do action[k] = v end
  return farm.apply(action)
end
local FRAME, TUNNEL = { cover = "base.cold_frame" }, { cover = "base.tunnel" }

-- crafting: a frame takes the Tinkerer skill, tunnels come three at a time
local byId = {}
for _, r in ipairs(bag.recipes) do byId[r.id] = r end
bag.items = { ["base.wood"] = 5, ["base.fibre"] = 7 }
assert(not bag.craft(byId["base.cold_frame"]))
assert(bag.craft(byId["base.tunnel"]) and bag.count("base.tunnel") == 3)
stats.values.dexterity = 3
assert(bag.craft(byId["base.cold_frame"]) and bag.count("base.wood") == 0)

-- a cold frame brings a bed; it stays put while something grows in it
a.soil, b.soil = "fallow", "fallow"
assert(act("cover", a, FRAME) and a.soil == "bed" and a.field and #farm.covers == 1)
assert(not act("cover", a, TUNNEL), "one cover to a tile")
assert(not act("dig", a) and not act("pile", a) and not act("plough", a))
assert(act("plant", a, { crop = "base.tomato" }) and not act("uncover", a))

-- a tunnel goes over mown ground or a crop, not tall grass
assert(not act("cover", b, TUNNEL))
for _, p in ipairs({ b, c, d }) do
  if farm.isTall(p) then act("mow", p) end
  act("plough", p); act("rake", p); act("plant", p, { crop = "base.tomato" })
end
assert(act("cover", b, TUNNEL) and act("cover", c, TUNNEL) and b.crop)
assert(yard.tunnelShape(b.col, b.row) == "tunnel_row")
assert(yard.tunnelShape(d.col, d.row) == "tunnel_row")
assert(not act("cover", b, FRAME))

-- rain reaches the frame and the open bed, but not inside the tunnel
farm.apply({ type = "rain" })
assert(a.wet == farming.wetTime and d.wet == farming.wetTime and b.wet == 0)
act("water", b); farm.season = "summer"
farm.update(1, 0, 1)
assert(b.wet == farming.wetTime - 1 and d.wet == farming.wetTime)

-- spring is as good as summer under both; frost takes only the open one
farm.season = "spring"
d.growth = c.growth
assert(math.abs(farm.hoursLeft(d, 1) / farm.hoursLeft(c, 1) - 2) < 1e-6)
farm.apply({ type = "frost" })
assert(a.crop and b.crop and c.crop and not d.crop)

-- they're saved
local saved = farm.saveData()
farm.setup()
assert(#farm.covers == 0 and not farm.plotAt(a.col, a.row).cover)
farm.loadData(saved)
a, b = farm.plotAt(a.col, a.row), farm.plotAt(b.col, b.row)
assert(#farm.covers == 3 and a.cover == "base.cold_frame" and b.cover == "base.tunnel")

-- off again: the tunnel leaves the crop, the frame takes its bed with it
assert(act("uncover", b) and b.crop and b.soil == "bed" and #farm.covers == 2)
a.crop = nil
assert(act("uncover", a) and not a.field and a.soil == "grass" and #farm.covers == 1)

-- sections one above the other run down the column
farm.covers = {}
farm.setup()
local up = farm.plotAt(a.col, a.row); up.cover = "base.tunnel"
local down = farm.plotAt(a.col, a.row + 1)
if down then
  down.cover = "base.tunnel"
  assert(yard.tunnelShape(a.col, a.row) == "tunnel_col")
end
print("PASS cold frames and tunnels")
