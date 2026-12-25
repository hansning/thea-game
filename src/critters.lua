-- src/critters.lua: the animals Thea can tame (the barn cat, a cottontail
-- and a red fox; their numbers are in data/animals.lua).
--
-- Each animal is in one of these moods ("states"):
--   away      - not on the farm right now (wild ones visit during their hours)
--   wander    - strolling about the farm
--   follow    - (a pet) trotting along after Thea, or come to her side
--   startled  - just shooed with a swing (a little hop away), or a shy
--               animal bolting because Thea came too close
--   resting   - tired out: it sits down for a while, and trusts food more
--   leaving   - its hours are over: heading out through the gap in the fence
--
-- Gentle by design: a sweep only tires an animal out. Nobody gets hurt.

local animals = require("data.animals")
local map = require("src.map")
local farm = require("src.farm")
local palette = require("data.palette")
local sprites = require("src.sprites")

local shiny = require("src.shiny")
local bond = require("src.bond")
local skills = require("src.companion_skills")
local stages = require("src.stages")
local looks = require("data.companion_skills").stages
local critters = {}

local T = map.TILE
local REST_TIME = 25        -- seconds a tired animal sits before it perks up
local TIRED_BONUS = 3       -- food offered to a resting animal counts this many times
local RECOVER_TIME = 12     -- seconds to get back one point of stamina
critters.REACH = 40         -- how close Thea's feet must be to offer food, pet or sweep

-- The animals, in a fixed order (saves use their IDs, never positions)
local ORDER = { "base.barn_cat", "base.farm_dog", "base.cottontail", "base.red_fox" }
critters.list = {}

-- The animal waiting at the porch when a game begins: the cat or the dog, picked at New
-- Game (src/pet_page.lua). Only that one lives on the farm. A save knows which by its animals.
critters.STARTERS = { "base.barn_cat", "base.farm_dog" }
critters.starter = "base.barn_cat"
function critters.starterName() return animals[critters.starter].name:lower() end
function critters.isStarter(id) return id == critters.STARTERS[1] or id == critters.STARTERS[2] end

-- Where Thea is, for the pets (data/animals.lua "pet"): "home" on the farm,
-- "outside" on the county map and in other outdoor places.
critters.place = "home"
critters.engaged = 0        -- seconds left of "Thea is busy with a wild animal"

-- Thea swept at a wild animal (the closest thing to combat for now):
-- pets come to her side for a while.
function critters.callPets()
  for _, a in ipairs(critters.list) do
    if a.tame and a.def.pet then critters.engaged = math.max(critters.engaged, a.def.comeTime or 10) end
  end
end

local randomSpot

-- Optional: the game tells us which animals stay near the porch for now
-- (src/quest_hooks.lua sets this for the barn cat until her task is done).
critters.stayNearPorch = function(a) return false end

local function homeSpot(a)
  if (a.def.rescue and not a.tame) or (critters.stayNearPorch and critters.stayNearPorch(a)) then
    return { x = map.startX, y = map.startY }
  end
end

-- Thea arrived somewhere new (the village, or home from the road): pets
-- walking with her arrive at her side. A pet kept near the porch returns
-- there when Thea gets home (unless the bell is keeping it at her side).
function critters.bringPets(x, y)
  local onFarm = map.regionAt(map.tileOf(x, y)) == "farm"
  for _, a in ipairs(critters.list) do
    if a.tame and a.state == "follow" then
      if onFarm and critters.bell ~= a.id and critters.engaged <= 0
          and critters.stayNearPorch and critters.stayNearPorch(a) then
        a.x, a.y = randomSpot(homeSpot(a))
        a.state, a.tx, a.ty, a.sideX, a.route = "wander", nil, nil, nil, nil
      else
        a.x, a.y, a.sideX = x, y, nil
      end
    end
  end
end

-- What a pet wants to do right now: "wander", "follow" or "come" (nil = not a pet)
function critters.petMode(a)
  if critters.bell ~= nil then
    if critters.bell == a.id and a.tame then return "follow" end
    return a.tame and "wander" or nil
  end
  local pet = a.def.pet
  if not (a.tame and pet) then return nil end
  if critters.engaged > 0 then return pet.combat end
  return pet[critters.place]
end

local function newAnimal(id,seed)
  local def = animals[id]
  local capacity = skills.capacity({id=id})
  local a = {
    id = id, def = def,
    profile = capacity and require("src.personality").roll(id,seed),
    fightXP = 0, fightMax = capacity, fightStamina = capacity,
    trust = 0,
    tame = def.startsTame == true,
    skill = 0,
    lessons = 0,
    lastLesson = nil,
    stamina = def.stamina or 1,
    resident = false,          -- a wild one let out of a crate on the farm: it lives here now
    awayUntil = nil,           -- let go at the gate: it stays away until this day
    state = "away",
    x = -100, y = -100,
    tx = nil, ty = nil,        -- where it's walking to
    timer = 0,
    facingRight = false,
    pettedToday = false,
  }
  stages.restore(a)
  -- A farm visitor is already young, so it doesn't shrink the moment it's tamed.
  if capacity and not a.tame and not def.rescue then a.look = "young" end
  return a
end

-- In testing mode, data/testing.lua "creatures" can limit who comes to the farm
local function allowed(id)
  if critters.isStarter(id) and id ~= critters.starter then return false end
  local testing = require("data.testing")
  if not (testing.on and testing.creatures) then return true end
  for _, c in ipairs(testing.creatures) do if c == id then return true end end
  return false
end

function critters.reset(seed)
  critters.bell, critters.engaged = nil, 0
  critters.list = {}
  for _, id in ipairs(ORDER) do
    if allowed(id) then table.insert(critters.list, newAnimal(id,seed)) end
  end
end
critters.reset()

function critters.get(id)
  for _, a in ipairs(critters.list) do if a.id == id then return a end end
end

-- Is this hour inside an animal's visiting hours?
local function visiting(def, hour)
  if not def.hours then return true end
  return hour >= def.hours[1] and hour < def.hours[2]
end

-- A random spot on the open farm to wander to (inside the fence)
function randomSpot(near)
  for _ = 1, 12 do
    local x, y
    if near then
      x = near.x + love.math.random(-60, 60)
      y = near.y + love.math.random(-60, 60)
    else
      -- mostly round the yard, where Thea meets them; now and then far out
      local far = love.math.random(1, 10) <= 3
      x = love.math.random(2 * T, (far and map.farmCols - 1 or 59) * T)
      y = love.math.random(2 * T, (far and map.farmRows - 1 or 44) * T)
    end
    x = math.max(2 * T, math.min((map.farmCols - 1) * T, x))
    y = math.max(2 * T, math.min((map.farmRows - 1) * T, y))
    if not map.isSolid(x, y) and map.heightAt(map.tileOf(x, y)) >= 0 then return x, y end
  end
  if near then return near.x, near.y end
  return 15 * T, 9 * T
end

-- nil keeps the original cat routine, false means an explicit recall.
function critters.ring(a)
  if not a or not a.tame or bond.hearts(a) < 2 then return false end
  local recall = critters.petMode(a) == "follow" or critters.petMode(a) == "come"
  for _, pet in ipairs(critters.list) do
    if pet.state == "follow" then
      pet.x, pet.y = randomSpot(homeSpot(pet))
      pet.state, pet.tx, pet.ty, pet.sideX, pet.lastScene, pet.route = "wander", nil, nil, nil, nil, nil
    end
  end
  critters.bell = false
  if not recall then
    critters.bell = a.id
    a.sideX, a.lastScene = nil, nil
  end
  return true
end

function critters.follower()
  for _, a in ipairs(critters.list) do
    if a.state == "follow" then return a end
  end
end

-- One resident slot. Keep it close to the farmhouse while it settles in.
function critters.adoptRaccoon(rare,profile)
  if critters.get("base.rescue_raccoon") then return false end
  local a = newAnimal("base.rescue_raccoon")
  a.profile = profile or a.profile
  a.shiny = rare or nil
  a.resident, a.state = true, "wander"
  a.x, a.y = randomSpot({x=map.startX,y=map.startY})
  critters.list[#critters.list+1] = a
  return true
end

local route = require("src.animal_route")
-- Wanderers choose another destination if this one is unreachable.
local function moveToward(a, tx, ty, speed, dt)
  if a.state ~= "follow" then
    -- A casual wander can turn aside. Leaving animals need the actual gate.
    return route.step(a, tx, ty, speed, dt, a.state ~= "leaving") ~= false
  end
  local dx, dy = tx - a.x, ty - a.y
  local dist = math.sqrt(dx * dx + dy * dy)
  local step = speed * dt
  if dist <= step then a.x, a.y = tx, ty; return true end
  local nx, ny = a.x + dx / dist * step, a.y + dy / dist * step
  a.facingRight = dx > 0
  a.dirX, a.dirY = dx, dy           -- which way it's heading (for its picture)
  a.moving = true
  a.x, a.y = nx, ny
  return false
end

-- A new day: wild animals come back to visit; everyone may be petted again
-- dayNumber = today's day (for animals let go at the gate)
critters.today = 1
function critters.newDay(dayNumber)
  critters.today = dayNumber or critters.today
  for _, a in ipairs(critters.list) do
    a.pettedToday = a.petDay == critters.today
    a.stamina = a.def.stamina or 1
    if a.tame or a.resident then
      local porch = critters.stayNearPorch and critters.stayNearPorch(a)
      if porch or a.state == "away" or a.x < 0 then
        a.x, a.y = randomSpot(homeSpot(a))
        a.tx, a.ty, a.route = nil, nil, nil
      end
      a.state = "wander"
    else
      a.state = "away"
    end
  end
end

-- How long Thea has been standing still (shy animals watch for this)
critters.stillTime = 0
local lastX, lastY

-- A shy wild animal (data/animals.lua "shy") keeps its distance: if Thea
-- walks close it bolts away; if she stands still a while it creeps up to
-- see what she's got. The more it trusts her, the closer she can get.
-- Returns true if it decided to do something.
local function keepDistance(a, player)
  local shy = a.def.shy
  if not shy or a.tame or not player then return false end
  local dx, dy = a.x - player.x, a.y - player.y
  local dist = math.max(1, math.sqrt(dx * dx + dy * dy))
  local range = shy.flee * (player.running and shy.runFlee or 1) * (1 - 0.6 * a.trust / a.def.trustNeeded)
  if dist < range and critters.stillTime < 0.3 then
    -- off it goes, the other way, out of reach
    a.tx = math.max(2 * T, math.min((map.farmCols - 1) * T, a.x + dx / dist * 90))
    a.ty = math.max(2 * T, math.min((map.farmRows - 1) * T, a.y + dy / dist * 90))
    a.state, a.timer = "startled", 0.9
    return true
  end
  if critters.stillTime >= shy.calm and dist < 130 and dist > 26 then
    -- curious: hop slowly up to her, stopping just out of arm's reach
    moveToward(a, player.x + dx / dist * 22, player.y + dy / dist * 22, a.def.walkSpeed * 0.5, critters.dtNow)
    return true
  end
  return false
end

-- player: Thea (for following). outdoors: is Thea on the farm (not in the house)?
function critters.update(dt, hour, player, outdoors)
  critters.engaged = math.max(0, critters.engaged - dt)
  critters.dtNow = dt
  if player then
    local moved = lastX and (math.abs(player.x - lastX) + math.abs(player.y - lastY)) > 0.01
    critters.stillTime = moved and 0 or critters.stillTime + dt
    lastX, lastY = player.x, player.y
  end
  for _, a in ipairs(critters.list) do
    local def = a.def
    if a.glow then a.glow = a.glow > dt and a.glow - dt or nil end
    a.moving = false                 -- set again by moveToward if it takes a step
    -- wild animals come and go with their hours
    if not a.tame and not a.resident then
      local stayingAway = a.awayUntil and critters.today < a.awayUntil
      if a.state == "away" then
        if visiting(def, hour) and not stayingAway then
          a.state = "wander"
          a.x, a.y = map.doorX - 10, map.doorY      -- in through the gap in the fence
          a.tx, a.ty = map.farmEntryX, map.farmEntryY
        end
      elseif not visiting(def, hour) and a.state ~= "leaving" then
        a.state = "leaving"
      end
    end

    -- getting its breath back
    if a.state ~= "resting" and a.stamina < (def.stamina or 1) then
      a.recover = (a.recover or 0) + dt
      if a.recover >= RECOVER_TIME then a.recover = 0; a.stamina = a.stamina + 1 end
    end

    if a.fightStamina and (not a.combat or a.combat.phase == "approach") then
      a.fightStamina = math.min(a.fightMax,a.fightStamina+dt)
    end
    if a.combat then
      -- Only the encounter moves the companion until it returns to Thea.
    elseif a.state == "follow" and player and (player.soaking or player.perch) then
      -- Thea's in the hot spring (src/hot_spring.lua) or up on a crag (src/climb.lua): it waits
    elseif a.state == "wander" then
      local mode = critters.petMode(a)
      if (mode == "follow" or mode == "come") and outdoors then
        a.state, a.sideX = "follow", nil
        if math.abs(a.x-player.x)+math.abs(a.y-player.y) > 110 then
          a.x, a.y = player.x, player.y
        end
      else
        -- a pet at home roams the whole farm; it doesn't trail after Thea
        if not a.tx then
          a.tx, a.ty = randomSpot(homeSpot(a))
        end
        a.timer = a.timer - dt
        if outdoors and keepDistance(a, player) then
          -- (a shy animal bolting or creeping closer: nothing else this frame)
        elseif a.timer <= 0 and moveToward(a, a.tx, a.ty, def.walkSpeed * 0.6, dt) then
          a.tx, a.ty = nil, nil
          a.timer = love.math.random(2, 6)       -- stop and sniff about for a bit
        end
      end
    elseif a.state == "follow" then
      local mode = critters.petMode(a)
      if not outdoors or mode == "wander" then
        a.state, a.lastScene = "wander", nil
        if map.regionAt(map.tileOf(a.x,a.y)) ~= "farm" then a.x,a.y = randomSpot(homeSpot(a)) end
        a.tx, a.ty, a.sideX = nil, nil, nil
      else
        -- She keeps to Thea's side, never in front of her, so she doesn't get
        -- in the way of the tools. She only picks a new spot once Thea has
        -- walked a little way: a quick tap to turn and face her doesn't count,
        -- so she stays put to be petted.
        local walked = math.abs(player.x - (a.anchorX or player.x)) + math.abs(player.y - (a.anchorY or player.y)) > 24
        if walked or not a.sideX then
          a.anchorX, a.anchorY = player.x, player.y
          local fx, fy = 0, 1
          if player.facingVector then fx, fy = player.facingVector() end
          local side = a.side or 1                     -- 1 = Thea's right, -1 = her left
          a.sideX, a.sideY = -fy * side * 20 - fx * 8, fx * side * 20 - fy * 8   -- beside, a little behind
        end
        local tx, ty = player.x + a.sideX, player.y + a.sideY
        local function open(x,y)
          return not map.isSolid(x,y) and map.heightAt(map.tileOf(x,y)) >= 0
        end
        if not open(tx,ty) then tx,ty = player.x,player.y end
        local dx, dy = tx-a.x, ty-a.y
        local dist = math.sqrt(dx*dx+dy*dy)
        if dist > 110 then
          a.x, a.y = player.x, player.y
        elseif dist > 6 then
          local speed = dist > 36 and def.runSpeed or def.walkSpeed
          local step = math.min(speed*dt/dist,1)
          if critters.place == "home" and map.regionAt(map.tileOf(a.x,a.y)) == "farm" then
            route.step(a, tx, ty, speed, dt)
          elseif open(a.x+dx*step,a.y+dy*step) then
            moveToward(a,tx,ty,speed,dt)
          elseif dist > 48 then
            a.x,a.y = player.x,player.y
          end
        end
      end
    elseif a.state == "startled" then
      a.timer = a.timer - dt
      moveToward(a, a.tx, a.ty, def.runSpeed, dt)
      if a.timer <= 0 then a.state = "wander"; a.tx = nil end
    elseif a.state == "resting" then
      a.timer = a.timer - dt
      if a.timer <= 0 then
        a.state = "wander"
        a.stamina = def.stamina or 1
      end
    elseif a.state == "leaving" then
      if moveToward(a, map.doorX, map.doorY, def.walkSpeed, dt) then a.state = "away" end
    end
  end
end

-- The nearest animal that Thea is looking at, or nil. It has to be within
-- reach and in front of her (not behind or off to the side), so animals
-- nearby don't steal the A button from her tools. A tame one (the cat at
-- her side) has to be right in front of her: she turns to face it to pet it.
function critters.inReach(player)
  local fx, fy = player.facingVector()
  local best, bestScore
  for _, a in ipairs(critters.list) do
    if a.state ~= "away" then
      local dx, dy = a.x - player.x, a.y - player.y
      local d = math.sqrt(dx * dx + dy * dy)
      local ahead = dx * fx + dy * fy            -- how far in front of her
      local aside = math.abs(dx * fy - dy * fx)  -- how far to the side
      local reach = a.tame and 30 or critters.REACH
      local inFront = ahead > 4 and aside <= ahead * (a.tame and 0.8 or 1.2) + 6
      if d <= reach and inFront and (not best or d < bestScore) then best, bestScore = a, d end
    end
  end
  return best
end

-- A gentle sweep: the animal hops away and gets a little more tired.
-- Returns "rest" if it's now tired enough to sit down, or "hop".
function critters.tire(a, fromX, fromY)
  if a.tame or a.def.rescue then return nil end
  a.stamina = math.max(0, a.stamina - 1)
  if a.stamina == 0 then
    a.state = "resting"
    a.timer = REST_TIME
    return "rest"
  end
  -- hop a couple of tiles away from Thea
  local dx, dy = a.x - fromX, a.y - fromY
  local dist = math.max(1, math.sqrt(dx * dx + dy * dy))
  a.tx = math.max(2 * T, math.min((map.farmCols - 1) * T, a.x + dx / dist * 50))
  a.ty = math.max(2 * T, math.min((map.farmRows - 1) * T, a.y + dy / dist * 50))
  a.state = "startled"
  a.timer = 0.4
  return "hop"
end

-- Offer food. Returns "tamed", "closer", "fed" (already fed today) or nil.
function critters.feed(a)
  if a.tame then return nil end
  if a.def.rescue then
    if a.fedDay == critters.today then return "fed" end
    a.fedDay = critters.today
  end
  local gain = a.state == "resting" and TIRED_BONUS or 1
  a.trust = math.min(a.def.trustNeeded, a.trust + gain)
  if a.trust >= a.def.trustNeeded then
    a.tame = true
    stages.restore(a)
    a.state = "wander"
    return "tamed"
  end
  a.timer = 1.5                  -- stays put a moment to eat
  return "closer"
end

-- ---------------------------------------------------------------- saving
-- ------------------------------------------------------------ farm jobs
-- Tame animals help on the farm (data/animals.lua "job"). Jobs follow the
-- day number, never a random roll, so two players' handhelds would agree.

-- true on roughly `chance` of the days (0.5 = about every other day)
local function luckyDay(dayNumber, chance)
  return (dayNumber * 53) % 100 < chance * 100
end

-- Job numbers can rise with skill. Plain numbers still work for add-on
-- animals whose jobs haven't been given a training list.
function critters.jobValue(a, field)
  local value = a and a.def and a.def.job and a.def.job[field]
  if type(value) ~= "table" then return value end
  local skill = math.max(0, math.min(a.skill or 0, #value - 1))
  return value[skill + 1]
end

local function shouldSkip(a, dayNumber)
  local training = a.def.training
  local chance = training and training.skipChance
  return chance and (((dayNumber or 1) * 37 + #a.id * 11) % 100) < chance * 100
end

-- Keep the first chin scratch free, even before the first carrot harvest.
function critters.canOfferLesson(a, dayNumber)
  local t = a.def.training
  return a.def.job and t and (not t.petFirst or a.petDay == dayNumber)
end

-- Give a tame animal one lesson. Returning "level" means the lesson reached
-- a new skill level; "done" means it already practised today.
function critters.practise(a, dayNumber)
  local training = a and a.def and a.def.training
  if not a or not a.tame or not a.def.job or not training then return "noJob" end
  if a.lastLesson == dayNumber then return "done" end
  local maxSkill = training.maxSkill or 0
  if (a.skill or 0) >= maxSkill then return "max" end
  a.lastLesson = dayNumber
  bond.earn(a, 5)
  require("src.growth").care(a,dayNumber)
  a.lessons = (a.lessons or 0) + 1
  local needed = training.lessonsPerLevel or 1
  if a.lessons >= needed then
    a.lessons = 0
    a.skill = math.min(maxSkill, (a.skill or 0) + 1)
    return "level"
  end
  return "lesson"
end

-- The tame animal guarding the crops tonight (the fox), or nil.
-- src/raccoon.lua asks this when it picks a crop.
function critters.nightGuard(night)
  for _, a in ipairs(critters.list) do
    local job = a.def.job
    local chance = critters.jobValue(a, "chance")
    if a.tame and job and job.kind == "guard"
        and not shouldSkip(a, night) and luckyDay(night or 1, chance) then return a end
  end
  return nil
end

local materials = {"stone", "wood", "fibre"}
local function morningFind(a, dayNumber)
  local job = a.def.job
  if a.findDay == dayNumber or shouldSkip(a, dayNumber)
      or not luckyDay(dayNumber + job.offset, critters.jobValue(a, "chance")) then return end
  local name = a.nickname or "My " .. a.def.name:lower()
  local bag = require("src.bag")
  if job.kind == "mouser" then
    -- Pick from planted crops in plot order, stable across save and reload.
    local planted = {}
    for _,p in ipairs(farm.plots) do
      if p.crop and not p.vineOf then planted[#planted+1] = p.crop end
    end
    if #planted == 0 then return end
    local id = planted[dayNumber % #planted + 1]
    bag.add(require("src.market").seedItem(id))
    a.findDay = dayNumber
    return name .. " kept mice away from the seeds. I found one extra " .. require("data.crops")[id].name:lower() .. " seed."
  end
  local item = materials[dayNumber % #materials + 1]
  bag.add("base." .. item)
  a.findDay = dayNumber
  return name .. " brought me some " .. item .. " from the yard."
end

-- Each morning (main.lua wakeUp): grazers nibble the closest tall grass
-- short. Returns a list of news lines for the morning message.
-- frozen = winter (nothing grows, so nothing to nibble)
function critters.morningJobs(frozen, dayNumber)
  local news = {}
  if frozen then return news end
  for _, a in ipairs(critters.list) do
    local job = a.def.job
    if a.tame and job and (job.kind == "mouser" or job.kind == "forager") then
      local line = morningFind(a, dayNumber or critters.today)
      if line then news[#news+1] = line end
    elseif a.tame and job and job.kind == "graze" then
      if shouldSkip(a, dayNumber) then
        table.insert(news, (a.nickname or "My " .. a.def.name:lower()) .. " lazed in the sun all day.")
      else
      local trimmed = 0
      local tiles = critters.jobValue(a, "tiles") or 0
      for _ = 1, tiles do
        -- the closest patch of tall grass (not a wildflower meadow)
        local best, bestDist
        for _, plot in ipairs(farm.plots) do
          if plot.soil == "fallow" and farm.canApply({ type = "mow", plot = plot.id }) then
            local d = (plot.x - a.x) ^ 2 + (plot.y - a.y) ^ 2
            if not best or d < bestDist then best, bestDist = plot, d end
          end
        end
        if not best then break end
        farm.apply({ type = "mow", plot = best.id, by = a.id })
        a.x, a.y = best.x, best.y      -- it's sitting by its breakfast
        trimmed = trimmed + 1
      end
      if trimmed > 0 then
        table.insert(news, (a.nickname or "My " .. a.def.name:lower()) .. " nibbled " .. trimmed
          .. (trimmed == 1 and " patch" or " patches") .. " of tall grass short.")
      end
      end
    end
  end
  return news
end

-- ------------------------------------------------------------ catching
-- (data/catching.lua) Can this animal go in a crate right now? Only a wild
-- one that's tired out and resting, and only if it's small or medium.
function critters.canCrate(a)
  local gear = require("data.catching").gear["base.crate"]
  return a and not a.tame and a.state == "resting" and gear.catches[a.def.size or ""] == true
end

-- Into the crate: it's off the map until Thea lets it out
function critters.crate(a)
  a.state, a.resident = "away", false
  a.x, a.y = -100, -100
end

-- Let it out on the farm at (x, y): it lives here now, still wild
function critters.letOut(id, x, y)
  local a = critters.get(id)
  a.resident, a.awayUntil = true, nil
  a.state, a.x, a.y, a.tx, a.timer = "wander", x, y, nil, 2
  a.stamina = a.def.stamina or 1
end

-- Let it go at the gate: it stays away for a few nights
function critters.release(id, untilDay)
  local a = critters.get(id)
  a.resident, a.awayUntil, a.state = false, untilDay, "away"
end

-- Saved by animal ID: { ["base.cottontail"] = { trust = 2, tame = false }, ... }
function critters.saveData()
  local out = {}
  for _, a in ipairs(critters.list) do
    out[a.id] = {
      stage = a.stage, look = a.look,
      profile = a.profile, shiny = a.shiny, nickname = a.nickname, fedDay = a.fedDay, bond = bond.points(a), petDay = a.petDay, walkDay = a.walkDay, walked = a.walked,
      fightXP = a.fightXP, careDay = a.careDay, bell = critters.bell, fightStamina = a.fightStamina,
      gentleDay = a.gentleDay, trust = a.trust, tame = a.tame, resident = a.resident, awayUntil = a.awayUntil,
      findDay = a.findDay, skill = a.skill, lessons = a.lessons, lastLesson = a.lastLesson,
    }
  end
  return out
end

function critters.loadData(data, dayNumber, noNewDay)
  critters.starter = data and data["base.farm_dog"] and "base.farm_dog" or "base.barn_cat"
  critters.reset()
  if data and data["base.rescue_raccoon"] then critters.adoptRaccoon() end
  for _, a in ipairs(critters.list) do
    local saved = data and data[a.id]
    if saved then
      a.profile = saved.profile or a.profile
      if a.def.rescue then a.shiny = saved.shiny==true or nil end
      a.fedDay = saved.fedDay
      a.gentleDay = saved.gentleDay
      a.trust = saved.trust or 0
      a.tame = saved.tame == true or a.def.startsTame == true
      -- Before version 6, companions used their species name.
      if a.tame then a.nickname = require("src.companion_names").clean(saved.nickname) end
      a.resident = saved.resident == true          -- older saves: nobody lives here yet
      a.awayUntil = saved.awayUntil
      a.bond, a.petDay = saved.bond, saved.petDay
      a.walkDay, a.walked = saved.walkDay, saved.walked or 0
      if saved.bell == false or (saved.bell == a.id and a.tame) then critters.bell = saved.bell end
      a.careDay = saved.careDay
      a.fightXP = saved.fightXP or 0
      stages.restore(a, saved)
      a.fightMax = skills.capacity(a)
      if a.fightMax then a.fightStamina = math.min(saved.fightStamina or a.fightMax, a.fightMax) end
      a.skill = saved.skill or 0
      a.lessons = saved.lessons or 0
      a.lastLesson = saved.lastLesson
      a.findDay = saved.findDay
    end
  end
  if not noNewDay then critters.newDay(dayNumber) end
end

-- ---------------------------------------------------------------- drawing
-- An animal with its own two-way sheet (like ChatGPT's barn cat): it faces
-- toward the viewer or away, and is mirrored when heading left on screen.
local function drawFromSheet(a, x, y, scale)
  local sheet = sprites.sheets[a.def.sheet]
  local dx, dy = a.dirX or 1, a.dirY or 1
  local screenX, screenY = dx - dy, dx + dy        -- the heading, as seen on screen
  local row = screenY >= 0 and 1 or 2              -- 1: toward the viewer, 2: away
  local t = love.timer.getTime()
  local col
  if a.combat and a.combat.phase == "crouch" then col = 7
  elseif a.state == "resting" then col = 8                        -- curled up asleep
  elseif a.moving then col = 3 + math.floor(t * 8) % 4        -- walking, 8 frames a second
  elseif a.state == "follow" then col = 7                     -- sits and waits for Thea
  else col = 1 + math.floor(t * 2) % 2 end                     -- idle, breathing
  local mirror = screenX < 0 and -1 or 1
  love.graphics.setColor(1, 1, 1)
  -- the paws touch the ground at pixel (12, 22) of each frame
  love.graphics.draw(sheet.image, sheet.rows[row][col], x, y, 0, mirror*scale, scale, 12, 22)
end

-- A painted animal (data/animals.lua "painted", data/painted.lua): rows
-- toward the viewer (pictures face left) and away (pictures face right).
-- Hops step between two pictures about twice a second, chunky on purpose;
-- otherwise it sits. Returns false if the painted sheet isn't loaded.
local function drawPainted(a, id, x, y, scale)
  local dx, dy = a.dirX or 1, a.dirY or 1
  local screenX, screenY = dx - dy, dx + dy
  local toward = screenY >= 0
  local art = sprites.painted[id]
  if art and art.def.poses.curl then            -- side views facing right (the fox)
    local pose = "stand"
    if a.combat and a.combat.phase == "crouch" then pose = "sit"
    elseif a.state == "resting" then pose = "curl"
    elseif a.moving or a.state == "startled" then pose = toward and "walk_front" or "walk_back"
    elseif a.state == "follow" then pose = "sit" end
    shiny.tint(a)
    return sprites.drawPainted(id, pose, love.timer.getTime(), x, y + 2, screenX < 0, scale)
  end
  local flip
  if toward then flip = screenX > 0 else flip = screenX < 0 end
  local moving = a.moving or a.state == "startled"
  local pose = (moving and "hop_" or "sit_") .. (toward and "front" or "back")
  shiny.tint(a)
  return sprites.drawPainted(id, pose, love.timer.getTime(), x, y + 2, flip, scale)
end

-- Where the scarf goes on a painted Grand animal: how far forward and how high
local GRAND_NECK = {
  ["base.barn_cat"] = { sit = { 2, 12 }, walk = { 8, 7 }, away = { 7, 17 } },
  ["base.red_fox"]  = { sit = { 8, 15 }, walk = { 9, 13 }, away = { 9, 22 } },
}

-- Drawn standing at its feet (world_draw puts it in the right place)
function critters.drawOne(a)
  local x, y = math.floor(a.x + 0.5), math.floor(a.y + 0.5)
  y = y - (a.jump or 0) + ((a.combat and a.combat.phase=="crouch") and 2 or 0)
  local look = a.look
  local scale = look and looks[look].scale or 1
  local sheet = look and a.id.."_"..look
  local adult = look and look ~= "grown" and a.id.."_grown"
  if not (adult and sprites.painted[adult]) then adult = a.def.painted end
  if a.glow then
    for i=3,1,-1 do
      love.graphics.setColor(palette.get("wheat_light", a.glow * 0.3))
      love.graphics.circle("fill",x,y-10,8+i*5)
    end
  end
  -- Finished sheets already have the right proportions. Scale only stand-ins.
  local painted = sheet and sprites.painted[sheet] and drawPainted(a,sheet,x,y,1)
  if painted then
    -- The scarf and stamina bar follow the finished painting.
  elseif a.def.rescue then
    shiny.tint(a)
    if not sprites.drawPainted("base.raccoon_painted",a.moving and "prowl" or "sit",
        love.timer.getTime(),x,y,not a.facingRight,scale) then
      love.graphics.draw(sprites.raccoonImage,sprites.raccoon[1],x,y,0,a.facingRight and -scale or scale,scale,12,22)
    end
  elseif adult and drawPainted(a,adult,x,y,scale) then
    -- painted: the trust hearts and sleepy "z" below still show
  elseif a.def.sheet and sprites.sheets and sprites.sheets[a.def.sheet] then
    drawFromSheet(a, x, y, scale)
  else
    local frame
    if a.state == "resting" then
      frame = 3
    elseif a.state == "wander" and a.timer > 0 then
      frame = 1                                   -- standing still
    else
      local speed = a.state == "startled" and 0.08 or 0.18
      frame = (love.timer.getTime() % (speed * 2) < speed) and 1 or 2
    end
    local hop = a.state == "startled" and math.floor(math.sin((0.4 - a.timer) / 0.4 * math.pi) * 6) or 0
    local sx = a.facingRight and -1 or 1          -- the pictures face left
    shiny.tint(a)
    love.graphics.draw(sprites.critterImage, sprites.critters[(a.def.frame - 1) * 3 + frame],
      x, y + 2 - hop, 0, sx*scale, scale, 12, 24)
  end

  if a.shiny then shiny.glint(x-17,y-22) end
  if a.combat then
    love.graphics.setColor(palette.get("ink"))
    local bar = y - (look == "grand" and (painted and 53 or 37) or 30)
    love.graphics.rectangle("fill",x-12,bar,24,4)
    love.graphics.setColor(palette.get("lake_light"))
    love.graphics.rectangle("fill",x-11,bar+1,22*a.fightStamina/a.fightMax,2)
  end
  if a.tame and bond.hearts(a) >= 2 and not a.def.collar then
    local dx, dy = a.dirX or 1, a.dirY or 1
    -- the way the picture faces (see drawPainted above)
    local side = (dx > dy or dx == dy and dx + dy < 0) and 1 or -1
    local neck, top, size = x+side*4*scale, y-10*scale, scale
    if painted and look ~= "grand" then
      -- the small painted animals (young ones and the grown cat): a neater scarf
      -- where their necks are, lower and further forward when they walk toward us
      local toward = (a.dirX or 1)+(a.dirY or 1) >= 0
      size = 0.65
      if not toward then neck, top = x+side*4, y-9
      elseif a.moving then neck, top = x+side*5, y-5
      else neck, top = x+side*2.5, y-7 end
    end
    local grand = painted and look == "grand" and GRAND_NECK[a.id]
    if grand then
      local at = dx + dy < 0 and grand.away or (a.moving or a.state == "startled") and grand.walk or grand.sit
      neck, top, size = x+side*at[1], y-at[2], 1
    end
    love.graphics.setColor(palette.get("apple"))
    love.graphics.polygon("fill",neck-4*size,top,neck+4*size,top,neck,top+4*size)
  end
  if a.state == "resting" then
    -- a sleepy "z" drifting up
    local t = love.timer.getTime() % 1.5
    love.graphics.setColor(palette.get("cream", 1 - t / 1.5))
    love.graphics.print("z", x + 4, y - 30 - t * 6, 0, 0.5, 0.5)
  end
  if not a.tame and a.trust > 0 then
    -- trust so far: small hearts filling in
    for i = 1, a.def.trustNeeded do
      local hx = x - a.def.trustNeeded * 3 + (i - 1) * 6
      love.graphics.setColor(palette.get("ink"))
      love.graphics.rectangle("fill", hx - 1, y - 28, 6, 5)
      love.graphics.setColor(palette.get(i <= a.trust and "apple" or "driftwood"))
      love.graphics.rectangle("fill", hx, y - 27, 4, 3)
    end
  end
end

return critters
