local data=require("data.personalities")
local profile={}

-- Keep farm and weather rolls untouched. A visitor keeps its profile all day.
function profile.roll(id,seed)
  if not seed and data.legacy[id] then
    local old=data.legacy[id]
    return {mood=old.mood,talent=old.talent}
  end
  seed=seed or 1
  for i=1,#id do seed=(seed*131+id:byte(i))%2147483647 end
  local function pick(n)
    seed=(seed*48271)%2147483647
    return 1+seed%n
  end
  local mood=data.moods[pick(#data.moods)]
  local talent=data.talents[pick(#data.talents)]
  local gift=pick(data.giftOdds)==1 and data.gifts[pick(#data.gifts)] or nil
  return {mood=mood,talent=talent,gift=gift}
end

function profile.has(a,key)
  local p=a.profile
  return p and (p.mood==key or p.talent==key or p.gift==key)
end

function profile.stat(a,base,key)
  return base[key]+(profile.has(a,key) and 1 or 0)
end

function profile.name(p)
  return p.mood:sub(1,1):upper()..p.mood:sub(2)
end

function profile.summary(p)
  local text=data.descriptions[p.mood].."  ·  +1 "..data.descriptions[p.talent]
  if p.gift then text=text.."\n"..data.descriptions[p.gift] end
  return text
end

return profile
