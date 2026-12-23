love={graphics={},math={random=math.random}}
require("data.testing").on=false
local notes=require("src.planting_now")
local farm=require("src.farm")
local day=require("src.day")
local crops=require("data.crops")
local rules=require("data.farming")
local days=require("data.calendar").daysPerSeason
local menus=require("src.menus")
require("src.stats").newGame("base.engineer")
farm.setup()
local p=farm.plotAt(28,26)
p.soil="bed"
farm.worked={p}
local seen={}
for _,hero in ipairs{"thea","leo"} do
  for season=0,3 do
    for _,n in ipairs{1,math.floor(days/2),days} do
      day.number=season*days+n
      farm.season=day.season().key
      local text=table.concat(notes.lines()," ")
      for _,row in ipairs(menus.rows({menu="shop"},{hero=hero})) do
        if row.kind=="buy" then
          local id=row.crop
          assert(require("src.market").seeds(id)==0)
          assert(text:find(crops[id].name:lower(),1,true))
          local group=notes.group(id)
          seen[group]=true
          if n==days or farm.season=="winter" then assert(group==3) end
          if group==1 then
            p.crop,p.growth=id,0
            for i=n,days-1 do
              p.wet=rules.wetTime
              farm.update(rules.wetTime,1,day.season().grow)
              if farm.isReady(p) then break end
            end
            assert(farm.isReady(p),id)
          end
        end
      end
    end
  end
end
assert(seen[1] and seen[2] and seen[3])
day.number=1
farm.season="spring"
p.crop,p.growth,p.cover="base.tomato",0,"base.tunnel"
local hours=farm.hoursLeft(p,1)
p.cover=nil
assert(hours<farm.hoursLeft(p,1))
-- Equal base hours, but spring slows the tomato. A cover on an existing
-- crop must not change the estimate for a fresh sowing outdoors.
local tomato=notes.group("base.tomato")
p.cover="base.tunnel"
assert(tomato==notes.group("base.tomato"))
assert(tomato>notes.group("base.carrot"))
