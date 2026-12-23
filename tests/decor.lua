love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
local crops = require("data.crops")
local guide = require("src.field_guide")
local save = require("src.save")
local files = {}
love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
stats.newGame("base.engineer")
farm.setup()
local D,bag,map=require("src.decor"),require("src.bag"),require("src.map")
local stone,edge,bird=unpack(D.order)
local spots={}
for _,p in ipairs(farm.plots) do
  if not (farm.standingOn(p) or p.blocked or p.crop or p.trellis or farm.underCover(p)
    or p.vineOf or map.repairAt(p.col,p.row) or farm.isWater(p) or map.isSolid(p.x,p.y)) then
    spots[#spots+1]=p
  end
end
local p=spots[1]
local function place(p,id) return farm.apply{type="setDecor",plot=p.id,item=id} end
local function lift(p) return farm.apply{type="liftDecor",plot=p.id} end
for _,id in ipairs(D.order) do
  for _,r in ipairs(bag.recipes) do
    if r.id==id then
      bag.add(r.needs[1][1],r.needs[1][2])
      assert(bag.craft(r))
    end
  end
  local n=bag.count(id)
  assert(n==(id==bird and 1 or 2))
  for _,soil in ipairs({"grass","meadow","fallow","hard","loose","bed"}) do
    p.soil=soil
    assert(place(p,id) and not place(p,id))
    assert(map.isSolid(p.x,p.y)==(id==bird))
    assert(lift(p) and not lift(p) and bag.count(id)==n and not map.isSolid(p.x,p.y))
  end
  for _,k in ipairs({"cover","glass","vineOf","trellis","blocked","crop"}) do
    p[k]=true
    assert(not place(p,id))
    p[k]=nil
  end
  p.height=-1
  assert(not place(p,id))
  p.height=0
end
for _,q in ipairs(spots) do
  local column=farm.plotAt(q.col,q.row+1)
  local row=farm.plotAt(q.col+1,q.row)
  if column and row and not D.problem(farm,column,edge) and not D.problem(farm,row,edge) then
    assert(place(q,edge) and place(column,edge) and D.shape(farm,q)=="edgeColumn")
    assert(lift(column) and place(row,edge) and D.shape(farm,q)=="edgeRow")
    assert(lift(q) and lift(row))
    break
  end
end
assert(place(p,bird))
local tin="base.paint_blue"
bag.add(tin,2)
local a={type="paint",id=farm.paintTarget(p.col,p.row),tin=tin,col=p.col,row=p.row}
assert(a.id==p.id and type(a.id)=="number")
assert(farm.apply(a) and not farm.apply(a) and bag.count(tin)==1)
assert(lift(p) and place(p,bird) and p.tint==tin)
bag.add(stone,60)
for i=2,60 do assert(place(spots[i],stone)) end
assert(not place(spots[61],stone))
save.write({day=1,farm=farm.saveData()})
local d=save.load()
farm.setup()
farm.loadData(d.farm,false,d.version)
p=farm.plotAt(p.col,p.row)
assert(#farm.decor==60 and p.tint==tin and map.isSolid(p.x,p.y))
assert(lift(p) and not map.isSolid(p.x,p.y))
farm.setup()
farm.loadData({plots={}},false,21)
assert(#farm.decor==0 and #farm.savedTints==0)

-- Place beside the pond, never in it.
local byWater=false
for _,q in ipairs(farm.plots) do
  if farm.isWater(farm.plotAt(q.col+1,q.row)) and not D.problem(farm,q,stone) then
    assert(place(q,stone) and lift(q))
    byWater=true
    break
  end
end
assert(byWater)
-- A wandering rabbit turns away and the cat can follow around the post.
local pets=require("src.critters")
pets.loadData(nil,1)
pets.newDay(1)
local cat,rabbit=pets.get("base.barn_cat"),pets.get("base.cottontail")
for _,q in ipairs(farm.plots) do
  local ok=true
  for x=-2,2 do for y=-2,2 do
    if D.problem(farm,farm.plotAt(q.col+x,q.row+y),bird) then ok=false end
  end end
  if ok then p=q break end
end
assert(place(p,bird))
local hero={x=p.x+24,y=p.y,facingVector=function() return 0,1 end}
cat.x,cat.y,cat.state=p.x+24,p.y+24,"follow"
cat.side=1
rabbit.resident,rabbit.state,rabbit.timer=true,"wander",0
rabbit.x,rabbit.y,rabbit.tx,rabbit.ty=p.x-12.1,p.y,p.x+24,p.y
pets.update(.05,12,hero,false)
assert(rabbit.x<p.x-12 and not rabbit.tx)
assert(pets.ring(cat))
cat.state="follow"
for _,offset in ipairs({{24,0},{24,36},{-24,36},{-24,0}}) do
  hero.x,hero.y=p.x+offset[1],p.y+offset[2]
  for i=1,60 do
    pets.update(.05,12,hero,true)
    assert(not map.isSolid(cat.x,cat.y))
  end
end
assert(cat.x<p.x-12)
