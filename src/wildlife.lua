-- Wild visitors are separate individuals from the farm's pets and crop raider.
local map = require("src.map")
local data = require("data.wildlife")
local senses = require("src.wildlife_senses")
local clock = require("src.day")
local shiny = require("src.shiny")
local animals = require("data.animals")
local T = map.TILE
local wild = { list = {}, resolved = {} }

-- One home patch identifies one visitor for the day, even after re-entry.
function wild.restore(history)
  wild.list, wild.region, wild.day = {}, nil, nil
  wild.resolved = history or {}
  wild.reward, wild.discovery = nil,nil
end

function wild.resolve(a, outcome)
  -- The partner that finished the fight earns the same practice for every ending.
  if a.partner and wild.resolved[a.patch] ~= wild.day then
    wild.reward = require("src.companion_skills").finish(a.partner)
    a.partner = nil
  end
  wild.resolved[a.patch] = wild.day
  a.tired, a.throw, a.confirm, a.settle = nil, nil, nil, nil
  if outcome == "caught" then
    for i,visitor in ipairs(wild.list) do
      if visitor == a then table.remove(wild.list,i); break end
    end
  elseif outcome == "nap" then
    a.state, a.sleeping = "rest", true
  else
    a.state, a.escaping, a.think = "flee", 2, 0
  end
end

local function distance(a, b)
  return ((a.x-b.x)^2 + (a.y-b.y)^2)^0.5
end

local function clear(x, y, region)
  local c, r = map.tileOf(x, y)
  local ch = map.letter(c, r)
  return c > 0 and c <= region.cols and r >= region.first and r <= region.last
    and ch ~= "~" and ch ~= "Z" and map.heightAt(c, r) >= 0 and not map.isSolid(x, y)
end

-- Build a small network of walkable steps once on arrival. The first route
-- to each tile also gives it a shortest route home around trunks and water.
local directions = { {1,0}, {0,1}, {-1,0}, {0,-1} }
local function territory(home, radius, region)
  local queue, seen = {home}, { [home.y * map.width + home.x] = home }
  local i = 1
  while i <= #queue do
    local p = queue[i]
    i = i + 1
    p.links = {}
    for _, d in ipairs(directions) do
      local x, y = p.x + d[1]*T, p.y + d[2]*T
      local key = y * map.width + x
      if (x-home.x)^2 + (y-home.y)^2 <= (radius*T)^2 and clear(x,y,region)
        and clear((p.x+x)/2, (p.y+y)/2, region)
        and clear(p.x+d[1]*6, p.y+d[2]*6, region)
        and clear(x-d[1]*6, y-d[2]*6, region) then
        if not seen[key] then
          seen[key] = { x=x, y=y, parent=p }
          queue[#queue+1] = seen[key]
        end
        p.links[#p.links+1] = seen[key]
      end
    end
  end
end

local function suitable(habitat, col, row)
  if not habitat.ground:find(map.letter(col,row), 1, true) then return false end
  local radius = habitat.water
  if not radius then return true end
  for dy=-radius,radius do
    for dx=-radius,radius do
      if dx*dx+dy*dy <= radius*radius and map.letter(col+dx,row+dy) == "~" then
        return true
      end
    end
  end
  return false
end

local function spaced(home, entry, spec)
  if distance(home, entry) < (spec.notice+1)*T then return false end
  for _, other in ipairs(wild.list) do
    if distance(home, other.home) < 4*T then return false end
  end
  return true
end

local function spawn(patch, region, entry, seed)
  -- Independent rolls keep re-entry stable and leave the farm's RNG alone.
  local function roll(limit)
    seed = seed * 16807 % 2147483647
    return math.floor(seed / 2147483647 * limit) + 1
  end
  if roll(100) > (patch.chance or 100) then return end
  local spec, habitat = data.species[patch.id], data.terrain[patch.terrain]
  local bounds, choices = patch.bounds, {}
  for row=region.first+bounds[2]-1,region.first+bounds[4]-1 do
    for col=bounds[1],bounds[3] do
      if suitable(habitat,col,row) then
        local p = { x=(col-0.5)*T, y=(row-0.5)*T }
        if spaced(p,entry,spec) and clear(p.x,p.y,region) then
          choices[#choices+1] = p
        end
      end
    end
  end
  -- Reject isolated pockets. An empty patch is safer than a blocked spawn.
  while #choices > 0 do
    local home = table.remove(choices, roll(#choices))
    territory(home, spec.range, region)
    if #home.links >= 2 then
      wild.list[#wild.list+1] = { id=patch.id, level=patch.level, terrain=patch.terrain, pattern=patch.pattern, trust=0, spec=spec, def=animals[patch.id] or spec,
        x=home.x, y=home.y, home=home, node=home, state="idle", timer=0.8, think=0 }
      return
    end
  end
end

local function enter(name, day)
  wild.region, wild.day, wild.list = name, day, {}
  local patches = data.habitats[name]
  if not patches then return end
  local region, entry = map.regions[name], {}
  entry.x, entry.y = map.entryOf(name)
  wild.season = clock.seasonOf(day)
  wild.weather = require("src.weather").forDay(day)
  local winter = wild.season.frozen
  local flock = winter and name=="sandbar"
  for i=1,#patches+(flock and 1 or 0) do
    local patch = patches[i] or data.winterGoose
    local before = #wild.list
    if not (winter and patch.migrates) then
      spawn(patch, region, entry, day*48271 + region.first*997 + i*7919)
    end
    if #wild.list > before then
      local a = wild.list[#wild.list]
      a.patch = name.."."..i
      if a.id=="base.raccoon" then
        a.profile = require("src.personality").roll(a.patch,day)
      end
      a.shiny = shiny.roll(a.patch,day)
      if patch==data.winterGoose then a.flock=wild.list[1] end
      local visitor = patch.visitor
      if visitor and day % visitor.every == 0 then
        a.level,a.pattern = visitor.level,visitor.pattern
      end
    end
  end
  -- Remove only after placement so the other homes keep their spacing.
  for i=#wild.list,1,-1 do
    if wild.resolved[wild.list[i].patch] == day then table.remove(wild.list,i) end
  end
end

local function face(a, target)
  a.dirX, a.dirY = target.x-a.x, target.y-a.y
  a.facingRight = a.dirX > a.dirY
end

local function food(p)
  local tile = map.tileAt(p.x, p.y)
  return tile == "," or tile == "a" or tile == "r"
end

-- A resting visitor still notices Thea. Alerts, pursuits and escapes take priority.
local function quietTime(a)
  local hour = clock.hour
  if wild.weather.snow or (wild.weather.rain and not a.spec.territorial) then return true end
  if a.id=="base.raccoon" then return hour>=10 and hour<16 end
  if a.id=="base.cottontail" then return wild.weather.id=="base.hot" and hour>=11 and hour<16 end
  return hour<wild.season.sunrise or hour>=wild.season.sunset
end

local function decide(a, player, gap)
  a.dozing = false
  local spec = a.spec
  local near = senses.detect(a, player, gap)
  if near then
    a.lastSeen = a.lastSeen or {}
    a.lastSeen.x, a.lastSeen.y = player.x, player.y
    a.lost = 0
  end
  local inside = distance(player, a.home) <= spec.range*T
  if a.escaping then
    a.state, a.lastSeen = "flee", {x=player.x, y=player.y}
  elseif a.state == "return" then
    if a.node == a.home and not a.goal then a.state, a.timer = "idle", 1 end
  elseif a.state == "chase" then
    if not inside or a.lost >= spec.lostAfter then
      a.state = "return"
      -- Reverse an outward step immediately instead of finishing the chase.
      if a.goal and a.goal.parent == a.node then a.node, a.goal = a.goal, a.node end
    end
  elseif a.state == "flee" then
    if gap > (spec.notice+1.5)*T or a.lost > 0.9 then
      a.state, a.timer = "rest", 2
    end
  elseif near and (not spec.territorial or inside) then
    if a.state ~= "alert" then
      a.state, a.timer = "alert", spec.alert
    elseif a.timer <= 0 then
      a.state = spec.territorial and "chase" or "flee"
      -- Turn around mid-step if the interrupted walk leads into danger.
      if a.goal and (distance(a.goal, player) < distance(a.node, player)) == (a.state == "flee") then
        a.node, a.goal = a.goal, a.node
      end
    end
  elseif a.state == "alert" then
    a.state, a.timer = "idle", 1
  elseif not a.goal and quietTime(a) then
    a.state,a.timer,a.dozing = "idle",0,true
  elseif a.timer <= 0 and not a.goal then
    if a.state == "wander" then
      a.state, a.timer = spec.forage and food(a.node) and "forage" or "idle", wild.season.key=="autumn" and 3 or 1.8
    else
      a.state, a.timer = "wander", 1.5
    end
  end

  if a.state == "alert" then face(a, player); return end
  if a.goal then return end
  if a.state == "return" then
    a.goal = a.node.parent
  elseif a.state == "wander" then
    -- Use a local sequence so wildlife doesn't change farm/weather rolls.
    a.seed = ((a.seed or a.home.y+a.home.x)*16807) % 2147483647
    local links = a.node.links
    if #links > 0 then
      local choice = links[1 + a.seed % #links]
      if a.flock then
        for _,p in ipairs(links) do
          if distance(p,a.flock)<distance(choice,a.flock) then choice=p end
        end
      elseif spec.forage and not food(choice) then
        for _, p in ipairs(links) do
          if food(p) and distance(p,a.home) <= 2*T then choice = p; break end
        end
      end
      if distance(choice, a.home) > 2*T then choice = a.node.parent end
      a.goal = choice
    end
  elseif a.state == "flee" or a.state == "chase" then
    a.goal = senses.step(a.node, a.lastSeen, a.state == "flee")
    if not a.goal then face(a, a.lastSeen) end
  end
end

function wild.update(dt, name, player, day, pet)
  day = day or 1
  if name ~= wild.region or day ~= wild.day then enter(name, day) end
  local sight = pet and require("src.personality").has(pet,"nose") and 6 or 4
  for _, a in ipairs(wild.list) do
    local gap = distance(a, player)
    if a.shiny and not a.seen and gap<=sight*T and senses.visible(a,player,gap) then
      a.seen = true
      local found = shiny.record(a.id)
      if found then wild.discovery = found end
    end
    a.moving = false
    if a.lost then a.lost = a.lost + dt end
    if a.escaping then a.escaping = a.escaping-dt end
    if a.sleeping or a.throw then
      -- Hold still until the throw lands or the area unloads.
    elseif a.tired then
      a.confirm = a.confirm and math.max(0,a.confirm-dt)
      a.settle = a.settle and math.max(0,a.settle-dt)
      a.tired = a.tired-dt
      if a.tired <= 0 or gap > require("data.encounter").retreat then wild.resolve(a,"escape") end
    elseif not a.combat and (gap < 16*T or a.state == "chase" or a.state == "return") then
      a.timer, a.think = a.timer-dt, a.think-dt
      if a.think <= 0 or (gap < 9*T and a.think > 0.1) then
        decide(a, player, gap)
        a.think = gap > 9*T and 0.5 or 0.1
      end
      if a.goal and a.state ~= "alert" then
        face(a, a.goal)
        local fast = a.state == "chase" or a.state == "flee"
        local step = (fast and a.def.runSpeed or a.def.walkSpeed)*dt
        local left = distance(a, a.goal)
        a.moving = true
        if left <= step then
          a.x, a.y, a.node, a.goal, a.think = a.goal.x, a.goal.y, a.goal, nil, 0
        else
          a.x, a.y = a.x+a.dirX*step/left, a.y+a.dirY*step/left
        end
      end
    end
  end
  for i=#wild.list,1,-1 do
    local a = wild.list[i]
    if a.escaping and a.escaping <= 0 then table.remove(wild.list,i) end
  end
end

return wild
