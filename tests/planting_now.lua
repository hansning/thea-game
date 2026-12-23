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
          local group=notes.group(id)
          seen[group]=true
          if farm.season=="winter" then
            assert(group==4 and text:find("spring"))
          else
            assert(text:find(crops[id].name:lower(),1,true))
          end
          if farm.season=="autumn" and (n==days or crops[id].frost=="tender") then assert(group==3,id) end
          if group==1 or group==2 then
            -- it really does ripen: water once a day, through the seasons, until the frosts
            p.crop,p.growth=id,0
            local first=day.number
            for d=first,first+3*days do
              day.number=d+1
              if day.season().frozen or crops[id].frost=="tender" and day.season().key=="autumn" then break end
              day.number=d
              farm.season=day.season().key
              p.wet=rules.wetTime
              farm.update(rules.wetTime,1,day.season().grow)
              if farm.isReady(p) then break end
            end
            assert(farm.isReady(p),id)
            day.number=first
            farm.season=day.season().key
          end
        end
      end
    end
  end
end
assert(seen[1] and seen[2] and seen[3] and seen[4])
-- the first day of spring is never too late for a summer crop
day.number=1
while day.season().key~="spring" do day.number=day.number+1 end
farm.season="spring"
for _,id in ipairs(notes.ids) do assert(notes.group(id)<3,id) end
-- a cover on one bed doesn't change the notes, which are about open beds
local tomato=notes.group("base.tomato")
p.crop,p.growth,p.cover="base.tomato",0,"base.tunnel"
assert(tomato==notes.group("base.tomato"))
print("PASS what can still be planted")
