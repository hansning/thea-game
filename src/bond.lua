-- The first two hearts come from existing farm trust. Old saves keep that progress.
local growth = require("src.growth")
local bond = {}
function bond.points(a)
  if not a.tame then return math.floor(40*a.trust/a.def.trustNeeded) end
  return math.max(40, math.min(100, a.bond or 40))
end

function bond.hearts(a)
  return math.floor(bond.points(a)/20)
end

function bond.earn(a, amount)
  if a.tame then a.bond = math.min(100, bond.points(a)+amount+(require("src.personality").has(a,"playful") and 1 or 0)) end
end

function bond.pet(a, day)
  if a.petDay == day then return false end
  a.petDay, a.pettedToday = day, true
  bond.earn(a, 5)
  growth.care(a,day)
  return true
end

-- Count actual steps once per day. A doorway or test-scene jump earns nothing.
function bond.walk(a, x, y, scene, day)
  if a.walkDay ~= day then
    a.walkDay, a.walked, a.lastScene = day, 0, nil
  end
  if a.lastScene == scene and a.walked < 480 then
    local d = math.sqrt((x-a.lastX)^2+(y-a.lastY)^2)
    if d < 24 then
      a.walked = a.walked+d
      if a.walked >= 480 then
        bond.earn(a,5)
        growth.care(a,day)
        return require("src.personality").has(a,"curious")
      end
    end
  end
  a.lastX, a.lastY, a.lastScene = x, y, scene
end
return bond
