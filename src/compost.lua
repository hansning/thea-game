-- The bin belongs to the farm. A batch starts only when both ingredients are in.
local bag = require("src.bag")
local rules = require("data.farming").compost
local compost = {}

function compost.empty(bin)
  return bin and bin.scraps == 0 and bin.fibre == 0
end

function compost.morning(bin, season)
  if bin and bin.left and bin.left > 0 and season ~= "winter" then bin.left = bin.left - 1 end
end

function compost.at(bin, p)
  return bin and p and bin.col == p.col and bin.row == p.row
end

local function additions(bin)
  return math.min(rules.scraps-bin.scraps, bag.count("base.compost")),
         math.min(rules.fibre-bin.fibre, bag.count("base.fibre"))
end

function compost.target(bin, p)
  local t = {kind="bin", plot=p, col=p.col, row=p.row}
  if bin.left == 0 then t.label = "Take compost"
  elseif bin.left then
    t.note = "Warm mornings left: "..bin.left..". It rests in winter."
  else
    local scraps, fibre = additions(bin)
    if scraps+fibre > 0 then t.label = "Add to bin" end
    if compost.empty(bin) then t.bHint = "Move bin" end
    t.note = "Still needed: "..(rules.scraps-bin.scraps).." scraps, "..(rules.fibre-bin.fibre).." fibre."
  end
  return t
end

function compost.can(farm, p, action)
  if action == "setBin" then
    return bag.built["base.compost_bin"] and not farm.bin and not p.trellis and not p.crop and not p.blocked
      and not p.vineOf and not farm.underCover(p) and not farm.standingOn(p)
      and not farm.isWater(p) and not require("src.map").isSolid(p.x,p.y)
  elseif action == "spread" then
    return not p.crop and not p.composted and not p.blocked and not p.vineOf
      and not farm.standingOn(p) and (p.soil=="bed" or p.soil=="loose")
      and bag.count("base.finished_compost")>0
  end
  if not compost.at(farm.bin,p) then return false end
  if action == "moveBin" then return compost.empty(farm.bin) end
  return compost.target(farm.bin,p).label ~= nil
end

function compost.apply(farm,p,action)
  local bin = farm.bin
  if action=="setBin" then
    farm.bin = {col=p.col,row=p.row,scraps=0,fibre=0}
    p.blocked = true
  elseif action=="moveBin" then
    farm.bin, p.blocked = nil, nil
  elseif action=="spread" then
    bag.take("base.finished_compost")
    p.composted, p.lively, p.tired = true, true, nil
  elseif bin.left==0 then
    bag.add("base.finished_compost",rules.yield)
    bin.scraps,bin.fibre,bin.left = 0,0,nil
  else
    local scraps,fibre = additions(bin)
    if scraps>0 then bag.take("base.compost",scraps) end
    if fibre>0 then bag.take("base.fibre",fibre) end
    bin.scraps,bin.fibre = bin.scraps+scraps,bin.fibre+fibre
    if bin.scraps==rules.scraps and bin.fibre==rules.fibre then bin.left=rules.mornings end
  end
end
return compost
