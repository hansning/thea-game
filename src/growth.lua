-- Combat and daily care share growth. Hearts and farm lessons keep their own rules.
local data = require("data.companion_skills")
local growth = {}
local profile = require("src.personality")

function growth.level(a)
  for i=#data.levels,2,-1 do
    if (a.fightXP or 0)>=data.levels[i] then return i end
  end
  return 1
end

function growth.capacity(a)
  local d = data.companions[a.id]
  if not d then return end
  local level = growth.level(a)
  local resilience = math.floor(math.max(0,level-5)*profile.stat(a,d,"resilience")/20)
  return d.stamina + (level>=2 and (profile.has(a,"stamina") and 2 or 1) or 0) + (level>=4 and 1 or 0) + resilience
end

function growth.award(a)
  local old = growth.level(a)
  a.fightXP = math.min(data.levels[#data.levels],(a.fightXP or 0)+1)
  a.fightMax = growth.capacity(a)
  local level = growth.level(a)
  if level>old then
    local d = data.companions[a.id]
    local gain = level==3 and (d.move.." improved") or level==5 and d.trait
    return (a.nickname or a.def.name).." reached level "..level.."!"..(gain and " "..gain.."." or "")
  end
end

function growth.care(a,day)
  if not a.tame or not day or a.careDay==day or not data.companions[a.id] then return end
  a.careDay = day
  local note = growth.award(a)
  if note and growth.onCareLevel then growth.onCareLevel(note) end
end

-- Costs depend on the wild animal's home patch, never the year or player level.
-- Familiar ground offsets one level of extra effort, not the base attack cost.
function growth.effort(a,wild)
  local d = data.companions[a.id]
  local home = d.habitat==wild.terrain and 1 or 0
  local level = wild.level or 1
  -- Short beginner fights should still allow a second attempt.
  return math.max(0,math.min(math.floor(level/3),level-growth.level(a)-1)-home)
end

function growth.prepare(s)
  local d = s.moves
  local training = math.max(0,s.level-5)
  s.effort = growth.effort(s.partner,s.wild)
  local a = s.partner
  s.pace = 1+(profile.has(a,"brave") and 0.15 or 0)+(profile.has(a,"fleet") and 0.1 or 0)
  s.evadeBonus = profile.has(a,"gentle") and 0.08 or 0
  s.secondWind = profile.has(a,"wind")
  s.power = 1 + math.floor(training*profile.stat(a,d,"strength")/66)
  s.recovery = d.rest*(1-training*profile.stat(a,d,"agility")/500)
  if profile.has(a,"coat") and require("src.day").seasonOf(s.day or 1).frozen then
    s.recovery = s.recovery*0.85
  end
  s.notice = training*d.awareness/600+(profile.has(a,"cautious") and 0.15 or 0)
  s.commandRest = data.cooldown*(1-training*d.cunning/500)*(profile.has(a,"loyal") and 0.9 or 1)
end

return growth
