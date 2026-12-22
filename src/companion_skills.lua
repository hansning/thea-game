local data = require("data.companion_skills")
local bond = require("src.bond")
local skills = {}

function skills.level(a)
  for i=#data.levels,1,-1 do
    if (a.fightXP or 0) >= data.levels[i] then return i end
  end
  return 1
end

function skills.capacity(a)
  local def = data.companions[a.id]
  if not def then return end
  local level = skills.level(a)
  return def.stamina + (level >= 2 and 1 or 0) + (level >= 4 and 1 or 0)
end

function skills.finish(a)
  local old = skills.level(a)
  a.fightXP = math.min(data.levels[#data.levels], (a.fightXP or 0)+1)
  a.fightMax = skills.capacity(a)
  local level = skills.level(a)
  if level>old then
    local d = data.companions[a.id]
    local gain = level==3 and (d.move.." improved") or level==5 and d.trait or "+1 stamina"
    return a.def.name.." reached level "..level.."! "..gain.."."
  end
end

function skills.begin(s)
  local a = s.partner
  s.moves, s.level, s.hearts = data.companions[a.id], skills.level(a), bond.hearts(a)
  s.guard = s.level >= 5 and s.moves.effect == "leaves"
  s.commandWait = 0
end

-- Both commands share a cooldown. A declined command costs nothing.
function skills.request(s, guard)
  if s.pending or s.commandWait > 0 then return end
  local action = guard and "guard" or s.moves.effect
  if guard and (s.hearts < 3 or s.guard) then return end
  if (action=="ambush" and s.ambush) or (action=="decoy" and s.decoy) then return end
  if action=="leaves" and s.enemy~="warn" and s.enemy~="rush" then return end
  s.pending = action
  s.delay = s.hearts >= 4 and 0 or data.hesitation
end

local function distract(s, player)
  -- The decoy lands on a reachable neighbour, never through a tree or water.
  local best,score
  for _,p in ipairs(s.wild.node.links) do
    local d = (p.x-player.x)^2 + (p.y-player.y)^2
    if not best or d>score then best,score=p,d end
  end
  if best then
    s.mark = {x=best.x,y=best.y}
    if s.level>=3 then s.clock,s.warning = s.clock+0.4,s.warning+0.4 end
    s.decoy = nil
  end
end

function skills.update(s, dt, player)
  s.commandWait = math.max(0,s.commandWait-dt)
  local action = s.pending
  if action then
    s.delay = s.delay-dt
    if s.delay <= 0 then
      s.pending = nil
      local master = s.hearts>=5
      if action=="guard" then
        s.guard = true
      elseif action=="decoy" then
        s.decoy,s.free = true,master
      elseif action=="rally" then
        s.cooldown,s.resolve = 0,math.min(3,s.resolve+1)
        local a = s.partner
        if s.level>=3 then a.fightStamina = math.min(a.fightMax,a.fightStamina+2) end
        if master then s.guard=true end
      elseif action=="ambush" then
        s.ambush = true
      elseif action=="leaves" then
        if s.enemy~="warn" and s.enemy~="rush" then return end
        s.enemy,s.mark,s.clock = "rest",nil,s.rival.rest + (s.level>=3 and 1 or 0)
        if master then s.resolve=math.min(3,s.resolve+1) end
      end
      s.commandWait = data.cooldown
    end
  end
  if s.decoy and s.enemy=="warn" then distract(s,player) end
end

function skills.hit(s)
  local bonus = s.ambush and (s.enemy=="rest" or s.level>=3 and s.enemy=="warn" or s.hearts>=5)
  s.ambush = nil
  if s.level>=5 and s.moves.effect=="ambush" and s.enemy=="rest" then
    local a = s.partner
    a.fightStamina = math.min(a.fightMax,a.fightStamina+1)
  end
  s.hp,s.flash = math.max(0,s.hp-(bonus and 2 or 1)),0.22
end

function skills.rush(s)
  if s.evade>0 then
    if s.level>=5 and s.moves.effect=="rally" and s.phase=="recover" then s.wait=0 end
  elseif s.guard then
    s.guard = false
  else
    s.resolve = s.resolve-1
  end
end

function skills.hint(s)
  if s.pending then return "Listening..." end
  local status = s.guard and "Guard up" or (s.hearts>=3 and "L Guard" or "Guard at 3 hearts")
  local move = "R "..s.moves.move
  if s.ambush then move="Ambush ready"
  elseif s.decoy then move="Decoy ready"
  elseif s.moves.effect=="leaves" and s.enemy~="warn" and s.enemy~="rush" then move="Wait for rush" end
  if s.commandWait>0 then
    local active = s.guard and "Guard up" or s.ambush and "Ambush ready" or s.decoy and "Decoy ready"
    return (active or "Resting").."   ·   Commands in "..math.ceil(s.commandWait).."s"
  end
  return status.."   ·   "..move
end

return skills
