-- tests/workshop.lua: the open workshop (Hans, 2026-12-24). Can she walk in under
-- the roof and use the bench and the rack, and do older farms keep what grew there?
-- Run from the repo folder with:  luajit tests/workshop.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
         joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
local map, farm = require("src.map"), require("src.farm")
local player, workshop = require("src.player"), require("src.workshop")
local liftoff = require("src.liftoff")
local T = map.TILE
farm.setup()
local b = assert(workshop.building(), "the farm has a workshop")
assert(b.col2 - b.col1 == 2 and b.row2 - b.row1 == 3)

-- before the boards are cleared: solid all over, and no roof to walk under
for r = b.row1, b.row2 do for c = b.col1, b.col2 do
  assert(map.isSolid((c - 0.5) * T, (r - 0.5) * T), "boarded up")
end end
assert(not workshop.isOpen() and #workshop.roofs() == 0)
assert(farm.apply({ type = "rebuild", id = b.def.id }) and workshop.isOpen())
assert(#workshop.roofs() == 1 and workshop.roofs()[1].open)

-- she walks in from the lane, along each open row of the long side
local function walk(x, y, dx, dy, frames)
  player.x, player.y, player.aim = x, y, nil
  player.facing = dy < 0 and "up" or dx < 0 and "left" or "right"
  for _ = 1, frames do player.update(1 / 60, dx, dy) end
end
for r = b.row1 + 1, b.row2 do
  walk((b.col2 + 0.5) * T, (r - 0.5) * T, -1, 0, 40)
  assert(player.feetTile() <= b.col2, "she can walk in on row " .. r)
end
local c, r = player.feetTile()
for _ = 1, 120 do liftoff.update(1 / 60, "farm", c, r) end
liftoff.roofs = workshop.roofs()
for _ = 1, 120 do liftoff.update(1 / 60, "farm", c, r) end
assert(liftoff.roofAlpha(workshop.roofs()[1]) == 0, "the roof fades while she's under it")

-- walking up to the bench and the rack, that's what she faces
walk((b.col2 - 0.5) * T, (b.row1 + 1.5) * T, 0, -1, 60)
assert(workshop.spotAt(player.facingTile()) == "bench", "facing the bench")
walk((b.col1 + 1.5) * T, (b.row2 - 0.5) * T, -1, 0, 60)
assert(workshop.spotAt(player.facingTile()) == "rack", "facing the rack")
walk((b.col1 - 1.5) * T, (b.row2 - 0.5) * T, 1, 0, 60)
assert(workshop.spotAt(player.facingTile()) == "rack", "and from outside")
assert(workshop.spotAt(b.col2, b.row2) == nil and workshop.spotAt(b.col1 - 1, b.row1) == nil)

-- a farm saved before the workshop (version 30): crops, a scarecrow and a tunnel in the way
farm.setup()
local function bed(col, row, crop)
  return { col = col, row = row, soil = "bed", crop = crop, growth = 3, wet = 1, height = 0 }
end
local plots = { bed(24, 28, "base.garlic"), bed(25, 29, "base.squash"), bed(24, 29), bed(23, 29, "base.carrot"),
  { col = 26, row = 29, soil = "grass", wet = 0, growth = 0, height = 0, vineOf = "25,29" },
  { col = 26, row = 30, soil = "grass", wet = 0, growth = 0, height = 0, vineOf = "25,29" },
  { col = 24, row = 26, soil = "grass", wet = 0, growth = 0, height = 0, blocked = true } }
plots[1].trellis = true
local data = { version = 30, bag = { items = {} }, beeHotel = false, hens = {}, bees = {},
  deterrents = { { id = "base.scarecrow", col = 24, row = 26 } }, pickups = { { col = 25, row = 28 }, { col = 60, row = 28 } },
  farm = { plots = plots, bin = { col = 24, row = 27, scraps = 2, fibre = 0 } } }
assert(require("src.farm_move").update(data))
local seen, crops, squash, vines = {}, {}, nil, 0
for _, p in ipairs(data.farm.plots) do
  local key = p.col .. "," .. p.row
  assert(not seen[key], "one thing to a tile"); seen[key] = p
  assert(farm.plotAt(p.col, p.row), key .. " is ground")
  if p.crop then crops[p.crop] = p end
  if p.crop == "base.squash" then squash = key end
end
assert(crops["base.garlic"].trellis and crops["base.garlic"].growth == 3 and crops["base.squash"], "no crop is lost")
assert(crops["base.carrot"].col == 23 and crops["base.carrot"].row == 29, "what's beside it stays")
for _, p in ipairs(data.farm.plots) do if p.vineOf then vines = vines + 1; assert(p.vineOf == squash) end end
assert(vines == 1, "the squash's own vine still knows it")
local s, bin = data.deterrents[1], data.farm.bin
assert(seen[s.col .. "," .. s.row].blocked and seen[bin.col .. "," .. bin.row].blocked and bin.scraps == 2)
assert(#data.pickups == 1 and data.pickups[1].col == 60)
farm.loadData(data.farm, false, 30)
assert(farm.plotAt(crops["base.garlic"].col, crops["base.garlic"].row).crop == "base.garlic")
-- and once more changes nothing
data.version = 31
assert(not require("src.farm_move").update(data))

-- the winter sharpening: only in winter, once for each tool, good until the next one
local day, sharpen = require("src.day"), require("data.workshop").sharpen
farm.setup(); farm.apply({ type = "rebuild", id = b.def.id }); farm.finds = nil
local axe = { id = "base.axe" }
local function goTo(season) repeat day.number = day.number + 1 until day.season().key == season end
day.number = 1
assert(not workshop.toSharpen() and not farm.apply({ type = "sharpen", id = "base.axe" }), "not in spring")
goTo("winter")
for _, s in ipairs(sharpen) do
  assert(workshop.toSharpen() == s and workshop.swing({ id = s.tool }, "x") == 1)
  assert(farm.apply({ type = "sharpen", id = s.tool }) and workshop.swing({ id = s.tool }, "x") == sharpen.swing)
end
assert(not workshop.toSharpen(), "once a winter")
local kept = farm.saveData(); farm.setup(); assert(workshop.swing(axe, "chop") == 1, "not on a new farm")
farm.loadData(kept, false, 31)
goTo("spring"); assert(workshop.swing(axe, "chop") == sharpen.swing, "still sharp in spring, and after loading")
goTo("autumn"); assert(workshop.swing(axe, "chop") == sharpen.swing)
goTo("winter"); assert(workshop.swing(axe, "chop") == 1 and workshop.toSharpen() == sharpen[1], "and again next winter")
kept.edges = nil; farm.loadData(kept, false, 31); assert(workshop.swing(axe, "chop") == 1, "older saves")

print("All workshop checks passed.")
