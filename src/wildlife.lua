-- Wild visitors are separate individuals from the farm's pets and crop raider.
local map = require("src.map")
local data = require("data.wildlife")
local animals = require("data.animals")
local T = map.TILE
local wild = { list = {} }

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

local function enter(name)
  wild.region, wild.list = name, {}
  local region = map.regions[name]
  for _, spot in ipairs(data.habitats[name] or {}) do
    local id = spot[1]
    local home = { x=(spot[2]-0.5)*T, y=(region.first+spot[3]-1.5)*T }
    if clear(home.x, home.y, region) then
      local spec = data.species[id]
      territory(home, spec.range, region)
      wild.list[#wild.list+1] = { id=id, trust=0, spec=spec, def=animals[id] or spec,
        x=home.x, y=home.y, home=home, node=home, state="idle", timer=0.8, think=0 }
    end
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

local function decide(a, player, gap)
  local spec = a.spec
  local near = gap <= spec.notice*T
  local inside = distance(player, a.home) <= spec.range*T
  if a.state == "return" then
    if a.node == a.home and not a.goal then a.state, a.timer = "idle", 1 end
  elseif a.state == "chase" then
    if not inside or gap > (spec.notice+1)*T then a.state = "return" end
  elseif a.state == "flee" then
    if gap > (spec.notice+1.5)*T then a.state, a.timer = "rest", 2 end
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
  elseif a.timer <= 0 and not a.goal then
    if a.state == "wander" then
      a.state, a.timer = spec.forage and food(a.node) and "forage" or "idle", 1.8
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
      if spec.forage and not food(choice) then
        for _, p in ipairs(links) do
          if food(p) and distance(p,a.home) <= 2*T then choice = p; break end
        end
      end
      if distance(choice, a.home) > 2*T then choice = a.node.parent end
      a.goal = choice
    end
  elseif a.state == "flee" or a.state == "chase" then
    local sign = a.state == "flee" and 1 or -1
    local best = sign * gap
    for _, p in ipairs(a.node.links) do
      local score = sign * distance(p, player)
      if score > best and (sign == 1 or -score >= T/2) then a.goal, best = p, score end
    end
    if not a.goal then face(a, player) end
  end
end

function wild.update(dt, name, player)
  if name ~= wild.region then enter(name) end
  for _, a in ipairs(wild.list) do
    local gap = distance(a, player)
    a.moving = false
    if gap < 16*T then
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
end

return wild
