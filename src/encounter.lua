-- A single skirmish in the existing world. Each actor keeps its real position.
local map = require("src.map")
local wild = require("src.wildlife")
local pets = require("src.critters")
local rules = require("data.encounter")
local skills = require("src.companion_skills")
local fight = {}

local function distance(a,b)
  return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end

local function clear(a,b)
  local steps = math.max(1,math.ceil(distance(a,b)/3))
  for i=1,steps do
    local x,y = a.x+(b.x-a.x)*i/steps, a.y+(b.y-a.y)*i/steps
    if map.isSolid(x,y) or map.heightAt(map.tileOf(x,y)) < 0 or map.tileAt(x,y) == "~" then return false end
  end
  return true
end

local function step(a,b,length)
  local d = distance(a,b)
  if d == 0 then return true end
  a.dirX,a.dirY = b.x-a.x,b.y-a.y
  a.facingRight,a.moving = a.dirX>a.dirY,true
  if d <= length then a.x,a.y = b.x,b.y; return true end
  a.x,a.y = a.x+a.dirX*length/d,a.y+a.dirY*length/d
  return false
end

local function stop(tired)
  local s = fight.active
  if not s then return end
  local partner, a = s.partner,s.wild
  partner.combat,partner.jump,partner.sideX = nil,nil,nil
  a.combat,a.think = nil,0
  -- Keep any unfinished step so navigation resumes on the same walkable edge.
  a.state,a.timer = "idle",0
  if tired then a.tired,a.settle,a.partner = rules.tired,rules.settle,partner end
  fight.active = nil
end
fight.stop = stop

-- The throw is a short, visible action. Check distance and cover again
-- when the loop lands, so running away or stepping behind a tree misses.
local function afterBattle(a,player,target,input)
  target.outcome = true
  local lasso = rules.lasso
  local close = distance(a,player) <= lasso.reach and clear(player,a)
  local full = pets.get("base.rescue_raccoon")
  target.label,target.bHint,target.note = nil,nil,nil
  -- B was the dodge button a moment ago. Wait until Thea has let go of it
  -- for a while, so a dodge pressed late can't knock the animal out.
  local settling = (a.settle or 0) > 0
  if settling and input.wasPressed("sweep") then a.settle = rules.settle end
  if a.throw then
    target.note = "Steady..."
  elseif not close then
    target.note = full and "No room for another raccoon. Walk away to let it go."
      or "Move closer for a clear throw or walk away."
  else
    target.label = not full and "Lasso" or nil
    target.bHint = not settling and (a.confirm and a.confirm>0 and "Confirm KO" or "Knock out?") or nil
    target.note = full and "One raccoon lives at home. Walk away to spare this one."
      or (a.profile and require("src.personality").name(a.profile).." · " or "").."Walk away to let it go."
    if input.wasPressed("use") and not full then
      a.throw, a.confirm = lasso.flight,nil
    elseif input.wasPressed("sweep") and not settling then
      if a.confirm and a.confirm>0 then
        wild.resolve(a,"nap")
        fight.message = "The raccoon curls up for a nap."
      else
        a.confirm = lasso.confirm
      end
    end
  end
  return true
end

-- Only claim the wildlife button when the partner can see an eligible animal.
function fight.controls(player, target, input)
  if fight.active then
    if input.wasPressed("use") then stop(false); return true end
    if input.wasPressed("prevTool") then skills.request(fight.active,true)
    elseif input.wasPressed("nextTool") then skills.request(fight.active,false) end
    target.label,target.bHint,target.note = "Recall","Dodge",nil
    -- X: a swing with the tool in her hand (or a clap) stops a rush. fight.swing is
    -- filled in by main.lua; it plays the swing and says what it was done with.
    local s = fight.active
    local how = fight.tool and fight.tool.defence or rules.hands
    if fight.swing and (s.swingWait or 0) <= 0 and not player.isBusy() and (s.enemy == "warn" or s.enemy == "rush")
        and distance(s.wild,player) <= how.reach then
      target.note = fight.tool and fight.tool.defence and "Swing the " .. fight.tool.name:lower() .. " (X)" or "Clap (X)"
      if input.wasPressed("menu") then
        player.faceToward(s.wild.x,s.wild.y)
        fight.swing()
        s.enemy,s.mark,s.clock,s.swingWait = "rest",nil,s.rival.rest+how.rest,how.wait
        if how.tire > 0 then s.hp,s.flash = s.hp-how.tire,0.2 end
      end
    end
    return true
  end
  for _,a in ipairs(wild.list) do
    if a.tired then return afterBattle(a,player,target,input) end
  end
  local partner = pets.follower()
  local moves = partner and require("data.companion_skills").companions[partner.id]
  if not moves or target.bHint then return false end
  local choice, best = nil,rules.reach
  for _,a in ipairs(wild.list) do
    local d = distance(a,player)
    if a.id == "base.raccoon" and d <= best and not a.sleeping and not a.escaping and clear(partner,a) then
      choice,best = a,d
    end
  end
  if not choice then return false end
  local effort = require("src.growth").effort(partner,choice)
  local cost = moves.cost+effort
  target.rivalLevel = choice.level
  target.effort = effort
  if cost > partner.fightMax then
    target.note = "Too strong for now. We can come back later."
    return input.wasPressed("sweep") and not input.wasPressed("use")
  end
  if partner.fightStamina < cost then
    target.note = (partner.nickname or partner.def.name).." is catching its breath."
    return input.wasPressed("sweep") and not input.wasPressed("use")
  end
  local rival = rules.patterns[choice.pattern] or rules.raccoon
  target.bHint = "Engage"
  if rival.hint then target.note = rival.hint end
  if not input.wasPressed("sweep") or input.wasPressed("use") then return false end
  local s = { region=wild.region, day=wild.day, partner=partner, wild=choice, rival=rival, hp=rival.stamina, resolve=3,
    phase="approach", enemy="ready", wait=0, cooldown=0, evade=0, blocked=0 }
  skills.begin(s)
  partner.combat,choice.combat,fight.active = s,s,s
  choice.state = "defend"
  return true
end

-- Called before normal walking, using the same collision checks as Thea.
function fight.dodge(dt,player,dx,dy,input)
  local s = fight.active
  if not s then return false end
  s.cooldown = math.max(0,s.cooldown-dt)
  if input.wasPressed("sweep") and s.cooldown == 0 then
    if dx==0 and dy==0 then dx,dy = player.facingVector(); dx,dy = -dx,-dy end
    s.dx,s.dy,s.evade,s.cooldown = dx,dy,rules.dodge.duration+s.evadeBonus,rules.dodge.cooldown
  end
  if s.evade <= 0 then return false end
  local time = math.min(dt,s.evade)
  s.evade = s.evade-time
  -- Small steps prevent a dash skipping a thin obstacle.
  local n = math.ceil(time*rules.dodge.speed/3)
  for _=1,n do player.update(time/n*rules.dodge.speed/player.speed,s.dx,s.dy) end
  return true
end

-- A five-heart cat waives the basic cost, but still works harder against a stronger rival.
local function attackCost(s)
  return s.effort + (s.free and 0 or s.moves.cost)
end

local function pounce(s,dt)
  local partner,a,c = s.partner,s.wild,s.moves
  partner.moving = false
  s.wait = s.wait-dt
  if s.phase == "approach" then
    if not clear(partner,a) then
      s.blocked = s.blocked+dt
      return
    end
    s.blocked = 0
    if distance(partner,a) > c.range then
      step(partner,a,partner.def.runSpeed*s.pace*dt)
    elseif partner.fightStamina >= attackCost(s) then
      s.phase,s.wait = "crouch",c.windup
    end
  elseif s.phase == "crouch" and s.wait <= 0 then
    partner.fightStamina = partner.fightStamina-attackCost(s)
    if s.secondWind and partner.fightStamina<=partner.fightMax/2 then
      partner.fightStamina = math.min(partner.fightMax,partner.fightStamina+2)
      s.secondWind = false
    end
    s.free = nil
    s.phase,s.wait = "dash",c.dash
    s.launch = {x=partner.x,y=partner.y}
    local fraction = math.min(1,c.range/math.max(1,distance(partner,a)))
    s.aim = { x=partner.x+(a.x-partner.x)*fraction, y=partner.y+(a.y-partner.y)*fraction }
    s.speed = distance(partner,s.aim)/c.dash
  elseif s.phase == "dash" then
    local open = clear(partner,s.aim)
    local landed = open and step(partner,s.aim,s.speed*dt)
    partner.jump = 7*math.sin(math.pi*math.max(0,s.wait)/c.dash)
    if landed or not open or s.wait <= 0 then
      local hit = open and distance(partner,a) <= 18 and clear(partner,a)
      if hit then skills.hit(s) end
      local quick = not hit and s.level>=5 and c.effect=="decoy"
      partner.jump,s.aim,s.phase,s.wait = nil,nil,"recover",quick and s.recovery/2 or s.recovery
    end
  elseif s.phase == "recover" then
    -- Spring back along the clear launch path, leaving room for the next rush.
    if distance(partner,s.launch)>1 and distance(partner,a)<32 and clear(partner,s.launch) then
      step(partner,s.launch,partner.def.runSpeed*dt)
    end
    if s.wait <= 0 then s.phase = "approach" end
  end
end

-- Rush along existing habitat links towards the position shown during the warning.
local function defend(s,dt,player)
  local a,r = s.wild,s.rival
  if s.enemy == "ready" then
    if a.goal then
      if step(a,a.goal,a.def.walkSpeed*dt) then a.node,a.goal = a.goal,nil end
      return
    end
    s.warning = r.warning+s.notice
    s.enemy,s.clock,s.mark = "warn",s.warning,{x=player.x,y=player.y}
  elseif s.enemy == "warn" then
    s.clock = s.clock-dt
    if s.clock <= 0 then s.enemy,s.steps,s.hit = "rush",r.steps,false end
  elseif s.enemy == "rush" then
    if not a.goal and s.steps>0 then
      local best = distance(a,s.mark)
      for _,p in ipairs(a.node.links) do
        local d = distance(p,s.mark)
        if d<best then best,a.goal = d,p end
      end
    end
    if a.goal and step(a,a.goal,r.speed*dt) then
      a.node,a.goal,s.steps = a.goal,nil,s.steps-1
    end
    if not s.hit and distance(a,player)<20 and clear(a,player) then
      s.hit = true
      skills.rush(s)
    end
    if not a.goal and (s.steps==0 or distance(a,s.mark)<17 or not a.moving) then
      s.enemy,s.clock,s.mark = "rest",r.rest,nil
    end
  else
    s.clock = s.clock-dt
    if s.clock <= 0 then s.enemy = "ready" end
  end
end

function fight.update(dt,player)
  if fight.message then
    local text = fight.message
    fight.message = nil
    return text
  end
  for _,a in ipairs(wild.list) do
    if a.throw then
      a.throw = a.throw-dt
      if a.throw <= 0 then
        a.throw = nil
        if distance(a,player)<=rules.lasso.reach and clear(player,a) and pets.adoptRaccoon(a.shiny,a.profile) then
          wild.resolve(a,"caught")
          return "Caught! Look near the farmhouse. Bring a carrot each day."
        end
        return "The loop slipped. Get closer and try again."
      end
    end
  end
  local s = fight.active
  if not s then return end
  if s.partner ~= pets.follower() or s.region ~= wild.region or s.day ~= wild.day
    or distance(s.wild,player)>rules.retreat then stop(false); return end
  s.flash = math.max(0,(s.flash or 0)-dt)
  s.swingWait = math.max(0,(s.swingWait or 0)-dt)
  skills.update(s,dt,player)
  pounce(s,dt)
  if s.hp <= 0 then stop(true); return "The raccoon is tired. Move close or let it go." end
  if s.phase == "recover" and s.partner.fightStamina < attackCost(s) then
    stop(false)
    return (s.partner.nickname or s.partner.def.name).." needs a breather."
  end
  if s.blocked > 1 then stop(false); return "Path blocked. Your companion comes back." end
  defend(s,dt,player)
  if s.resolve <= 0 then stop(false); return "Time to catch our breath." end
end

return fight
