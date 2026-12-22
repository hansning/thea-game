-- src/catching.lua: the bug net and the crate (data/catching.lua).
--
-- B is the wildlife button: with a bug net, B near a bug nets it for a close
-- look, then it's let go. With a crate, B on a tired, resting animal (or the
-- raccoon while it's busy nibbling) puts it in the crate. Thea then carries
-- the crate: A at the gate lets it go (it stays away a few nights), and A
-- anywhere else on the farm lets it out to live here (still wild: win its
-- trust with food). The raccoon only goes out at the gate: it would raid.
-- Nobody gets hurt.

local data = require("data.catching")
local bag = require("src.bag")
local insects = require("src.insects")
local critters = require("src.critters")
local raccoon = require("src.raccoon")
local animals = require("data.animals")
local map = require("src.map")

local catching = {
  crate = nil,     -- the ID of the animal in the crate, or nil when it's empty
  bugs = {},       -- insect ID -> how many times Thea has netted one (for the journal)
}

local NET_REACH = 34    -- how close a bug must be to Thea's feet

function catching.has(gearId) return bag.built[gearId] == true end

-- The name of what's in the crate ("raccoon", "cottontail")
function catching.crateName()
  return catching.crate and animals[catching.crate].name:lower()
end

-- A bug in front of Thea that the net can reach, or nil
function catching.bugInReach(player)
  if not catching.has("base.bug_net") then return nil end
  local fx, fy = player.facingVector()
  local best, bestDist
  for _, bug in ipairs(insects.list) do
    local dx, dy = bug.x - player.x, bug.y - player.y
    local d = math.sqrt(dx * dx + dy * dy)
    local ahead = dx * fx + dy * fy
    if d <= NET_REACH and ahead > -4 and (not best or d < bestDist) then best, bestDist = bug, d end
  end
  return best
end

-- Net a bug: a close look, then it flies off (a new one turns up later).
-- Returns the message to show.
function catching.netBug(bug)
  for i, b in ipairs(insects.list) do
    if b == bug then table.remove(insects.list, i); break end
  end
  catching.bugs[bug.id] = (catching.bugs[bug.id] or 0) + 1
  local def = bug.def
  return "Got a " .. def.one .. "! Let's have a close look. " .. (def.caught or "") .. " Off you go."
end

-- What B would put in the crate right now: "raccoon", an animal, or nil
function catching.crateTarget(player, animal)
  if catching.crate or not catching.has("base.crate") then return nil end
  if raccoon.inReach(player) and raccoon.canCrate() then return "raccoon" end
  if animal and critters.canCrate(animal) then return animal end
  return nil
end

function catching.crateIt(what)
  if what == "raccoon" then
    raccoon.crate()
    catching.crate = raccoon.id
  else
    critters.crate(what)
    catching.crate = what.id
  end
end

-- Is Thea by the gap in the top fence (where animals come and go)?
function catching.atGate(player)
  return math.abs(player.x - map.doorX) < 2 * map.TILE and player.y < 4 * map.TILE
end

-- Let it go at the gate: it stays away a few nights. today = the day number.
function catching.release(today)
  local id = catching.crate
  local untilDay = today + data.releaseNights
  if id == raccoon.id then
    raccoon.inCrate, raccoon.awayUntil = false, untilDay
  else
    critters.release(id, untilDay)
  end
  catching.crate = nil
end

-- Let it out on the farm at (x, y): it lives here now. Not the raccoon.
function catching.letOut(x, y)
  if catching.crate == raccoon.id then return false end
  critters.letOut(catching.crate, x, y)
  catching.crate = nil
  return true
end

function catching.saveData()
  return { resolved = require("src.wildlife").resolved, crate = catching.crate or false, bugs = catching.bugs, raccoonAway = raccoon.awayUntil or false }
end

-- data = what saveData gave, or nil for older saves (nothing caught yet)
function catching.loadData(data)
  data = data or {}
  require("src.wildlife").restore(data.resolved)
  catching.crate = data.crate or nil
  catching.bugs = data.bugs or {}
  raccoon.inCrate = catching.crate == raccoon.id
  raccoon.awayUntil = data.raccoonAway or nil
end

function catching.reset() catching.loadData(nil) end

return catching
