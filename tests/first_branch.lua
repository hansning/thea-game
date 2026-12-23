love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
stats.newGame("base.engineer")
farm.setup()
farm.season = "spring"
local pickups=require("src.pickups")
local map=require("src.map")
local c,r=map.tileOf(map.startX,map.startY)
pickups.newDay(1,false,false)
local b=pickups.list[1]
assert(b.kind=="branch" and math.abs(c-b.col)+math.abs(r-b.row)<=4)
local p=farm.plotAt(b.col,b.row)
assert(p and not p.blocked and not farm.standingOn(p) and p.soil=="grass")
p.blocked=true
pickups.newDay(1,false,false)
assert(not pickups.at(b.col,b.row))
