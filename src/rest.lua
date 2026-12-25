-- src/rest.lua: Thea dozes in Dad's armchair and the afternoon goes by quickly.
--
-- Most days the jobs are done by mid-morning, and the beds don't need water
-- again for hours. Sitting down runs the world's clock at farming.restSpeed
-- until something needs her, or until she presses a button or moves.
-- Nothing is skipped: crops, weather and the raccoon all carry on as usual.
-- player.resting holds what she's waiting on while she sits.
local map = require("src.map")
local day = require("src.day")
local farm = require("src.farm")
local farming = require("data.farming")
local heroes = require("data.heroes")
local painted = require("data.painted")
local furnitureArt = require("data.furniture_art")
local iso = require("src.iso")
local input = require("src.input")
local player = require("src.player")
local raccoon = require("src.raccoon")
local villagers = require("src.villagers")

local rest = {}

-- What Thea can do at this tile (src/find_target.lua): only her own armchair,
-- not one in somebody else's home
function rest.target(col, row)
  if map.letter(col, row) ~= "o" or map.regionOfRow(row) ~= "house" then return nil end
  return { kind = "rest", col = col, row = row, label = player.resting and "Get up" or "Rest a while" }
end

-- Sit down in the chair at this tile. Remembers which plants are watered now, so
-- she can get up when they dry
function rest.start(col, row)
  local wet = {}
  for _, plot in ipairs(farm.plots) do
    if plot.crop and plot.wet > 0 then wet[#wet + 1] = plot end
  end
  player.resting = { t = 0, col = col, row = row, wet = wet, raccoon = raccoon.isActive(),
                     evening = day.hour >= farming.restUntil }
end

-- Up again. Everyone in the village is where they should be by now: they walk
-- in real time, so a quick afternoon would leave them far behind the clock
function rest.stop()
  if not player.resting then return end
  player.resting = nil
  villagers.settle(day.hour)
end

-- Have half of the plants that were wet dried out? (Half, because mulched
-- ones stay wet far longer, and one early one isn't worth getting up for.)
local function thirsty(wet)
  local dry = 0
  for _, plot in ipairs(wet) do
    if plot.crop and plot.wet <= 0 then dry = dry + 1 end
  end
  return #wet > 0 and dry * 2 >= #wet
end

-- Any of these gets her up
local JOBS = { "use", "sweep", "menu", "journal", "pause" }
local function nudged()
  local dx, dy = input.getMove()
  if dx ~= 0 or dy ~= 0 then return true end
  for _, job in ipairs(JOBS) do if input.wasPressed(job) then return true end end
end

-- Once a frame, before the clock moves. dt = real seconds. Returns what Thea
-- says when something gets her up, or nil
function rest.update(dt)
  local r = player.resting
  if not r then return nil end
  if r.leaving then rest.stop(); return nil end   -- (a frame later, so the same press doesn't sit her down again)
  r.t = r.t + dt
  if raccoon.isActive() and not r.raccoon then
    rest.stop()
    return "What's that rustling? Something's out by the beds!"
  elseif thirsty(r.wet) then
    rest.stop()
    return "That was a good rest. The beds will be thirsty again by now."
  elseif not r.evening and day.hour >= farming.restUntil then
    rest.stop()
    return "Evening already. Dad used to doze off here too."
  end
  if r.t > 0.5 and nudged() then r.leaving = true end
end

-- How fast the world's clock runs: the player's own speed, or the quick one
function rest.speed(chosen)
  return player.resting and farming.restSpeed or chosen
end

-- ------------------------------------------------------------ the picture
-- Nobody is painted sitting down. The chair is drawn as always, then the hero's
-- usual standing picture from the chest up, lower down, and then the quilt from
-- the bed over their lap. So every outfit, haircut, hat and skin tone just works.
-- Numbers are pixels in the paintings (two to a world pixel).
local SHOWN = 46             -- how far down the standing picture shows, from 98 at the feet
local FEET = 98
local SIT = { 1.5, -4.8 }    -- where the feet would be, from the chair's anchor

-- Where to sort them among the room's things: just in front of the chair
function rest.seat()
  local r = player.resting
  if not r.col then return player.x, player.y end
  return (r.col - 0.5) * map.TILE, (r.row - 0.5) * map.TILE + 0.5
end

-- Returns false if a picture is missing (then she stands beside the chair)
local quad                   -- one quad, reused
function rest.draw()
  local sprites = require("src.sprites")
  local r = player.resting
  local hero = heroes[player.hero] or heroes.thea
  local sheet = sprites.painted[require("src.wardrobe").sheet() or hero.walk]
  local pose = sheet and sheet.def.poses.stand_front
  if not r.col or not pose or not sprites.hasPainted("base.lap_quilt") then return false end
  local flip = require("src.furniture").armchairFlip(r.col, r.row)
  local side = flip and -1 or 1
  local x, y = iso.point((r.col - 0.5) * map.TILE, (r.row - 0.5) * map.TILE)
  x, y = iso.snap(x), iso.snap(y + furnitureArt.furniture.armchair.sides / 6)
  love.graphics.setColor(1, 1, 1)
  -- the heroes are painted facing the lower right, the chair the lower left
  local ax, ay = sheet.def.anchor[1], sheet.def.anchor[2]
  local qx, qy, qw = sheet.quads[pose.row][pose.frames[1]]:getViewport()
  quad = quad or love.graphics.newQuad(0, 0, 1, 1, sheet.image:getDimensions())
  quad:setViewport(qx, qy, qw, ay - FEET + SHOWN, sheet.image:getDimensions())   -- (hats make the frame taller)
  local s = painted.scale * (hero.size or 1)
  love.graphics.draw(sheet.image, quad, x + side * SIT[1] * painted.scale, y + SIT[2] * painted.scale, 0, -side * s, s, ax, ay)
  sprites.exact = true
  sprites.drawPainted("base.lap_quilt", "lap", 0, x, y, flip)
  sprites.exact = false
  return true
end

return rest
