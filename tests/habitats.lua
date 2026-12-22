-- Exercise daily placements against the real maps without graphics.
love = { graphics = {} }
local map = require("src.map")
local wild = require("src.wildlife")
local data = require("data.wildlife")
local T = map.TILE
local player = {}
local function check(name, day)
  player.x, player.y = map.entryOf(name)
  wild.update(0,name,player,day)
  local homes = {}
  local patches = data.habitats[name]
  assert(#wild.list >= 1 and #wild.list <= #patches)
  for i,a in ipairs(wild.list) do
    local patch = patches[i]
    assert(a.id == patch.id)
    local c,r = map.tileOf(a.x,a.y)
    local terrain = data.terrain[patch.terrain]
    assert(terrain.ground:find(map.letter(c,r),1,true))
    if terrain.water then
      local near = false
      for y=-terrain.water,terrain.water do
        for x=-terrain.water,terrain.water do
          if x*x+y*y <= terrain.water^2 and map.letter(c+x,r+y) == "~" then near=true end
        end
      end
      assert(near)
    end
    assert(not map.isSolid(a.x,a.y) and #a.home.links >= 2)
    assert(a.state == "idle")
    for j=1,i-1 do
      local b = wild.list[j]
      assert((a.x-b.x)^2+(a.y-b.y)^2 >= (4*T)^2)
    end
    homes[i] = a.id .. "@" .. c .. "," .. r
  end
  return table.concat(homes," ")
end
for name,patches in pairs(data.habitats) do
  local unique, full, count = {}, 0, 0
  for day=1,16 do
    local layout = check(name, day)
    if not unique[layout] then unique[layout],count = true,count+1 end
    if #wild.list == #patches then full = full+1 end
    if day == 1 then
      wild.update(0,nil,player,day)
      assert(check(name,day) == layout)
    end
  end
  print(name, count, "layouts", full, "full days")
  assert(count > 1 and full > 0)
  if patches[#patches].chance then assert(full < 16) else assert(full == 16) end
end
wild.update(0,"farm",player,1)
assert(#wild.list == 0)
