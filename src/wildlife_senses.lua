-- Perception and route choices use world coordinates, independent of rendering.
local map = require("src.map")
local T = map.TILE
local senses = {}

function senses.detect(a, player, gap)
  if gap <= a.spec.hearing*T then return true end
  if gap > a.spec.notice*T then return false end
  return senses.visible(a,player,gap)
end

function senses.visible(a,player,gap)
  -- Check intervening tree tiles, not the tiles beneath either animal or Thea.
  -- Water blocks feet but leaves a clear view across a pond.
  local ac, ar = map.tileOf(a.x,a.y)
  local pc, pr = map.tileOf(player.x,player.y)
  local steps = math.ceil(gap / (T/4))
  for i=1,steps-1 do
    local t = i/steps
    local c,r = map.tileOf(a.x+(player.x-a.x)*t, a.y+(player.y-a.y)*t)
    if (c~=ac or r~=ar) and (c~=pc or r~=pr) and map.isTree(c,r) then return false end
  end
  return true
end

-- Pick the best reachable tile within four steps and take just the first
-- step. This allows a sideways detour around a trunk or a bend in the shore.
function senses.step(node, target, fleeing)
  local function gap(p)
    return math.sqrt((p.x-target.x)^2+(p.y-target.y)^2)
  end
  local sign = fleeing and 1 or -1
  local first, queue = { [node]=node }, { node }
  local best, choice = sign*gap(node), nil
  local start = 1
  for depth=1,4 do
    local last = #queue
    for i=start,last do
      local from = queue[i]
      for _,p in ipairs(from.links) do
        if not first[p] then
          local d = gap(p)
          -- Leave Thea room. A cornered animal won't run through her.
          if d >= T*0.65 then
            first[p] = from == node and p or first[from]
            queue[#queue+1] = p
            local score = sign*d - (depth-1)*T*0.22
            if score > best then best, choice = score, first[p] end
          end
        end
      end
    end
    start = last+1
    if start > #queue then break end
  end
  return choice
end

return senses
