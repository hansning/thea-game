-- Run from the repository root with Lua 5.1.
love = { graphics = {} }
local map = require("src.map")
local wild = require("src.wildlife")
local senses = require("src.wildlife_senses")
local T = map.TILE
local player = {}
player.x,player.y = map.entryOf("marsh")
wild.update(0,"marsh",player,1)
local goose = wild.list[1]
local function tick(n)
  for i=1,n do wild.update(0.05,"marsh",player,1) end
end

-- A tree across the approach hides Thea. Stepping out triggers a warning.
local tree = map.isTree
local c,r = map.tileOf(goose.x,goose.y)
local covered = true
map.isTree = function(x,y) return covered and x==c-1 and y==r end
player.x,player.y = goose.x-3*T,goose.y
tick(5)
assert(goose.state=="idle")
covered=false
tick(4)
assert(goose.state=="alert")
covered=true
tick(4)
assert(goose.state=="idle")
covered=false
goose.node.links = {}  -- isolate sight from movement through the simulated tree
tick(29)
assert(goose.state=="chase")
covered=true
local last = goose.lastSeen.x
player.x = player.x-20
tick(5)
assert(goose.lastSeen.x==last and goose.state=="chase")
tick(12)
assert(goose.state=="return" or goose.state=="idle")
map.isTree=tree

-- Close-range hearing still works across a thin strip of cover.
local rabbit = { x=0.9*T, y=0, spec=require("data.wildlife").species["base.cottontail"] }
map.isTree=function() return true end
assert(senses.detect(rabbit, {x=2.1*T,y=0}, 1.2*T))
assert(not senses.detect(rabbit, {x=3.1*T,y=0}, 2.2*T))
map.isTree=tree

-- The direct route is blocked. A detour begins with a sideways step.
local function node(x,y) return {x=x*T,y=y*T,links={}} end
local a,b,c1,d = node(0,0),node(0,1),node(1,1),node(2,1)
a.links,b.links,c1.links,d.links = {b},{a,c1},{b,d},{c1}
assert(senses.step(a,node(3,0),false)==b)
assert(senses.step(a,node(-3,1),true)==b)
assert(not senses.step(a,b,true), "must not flee through Thea")
print("Passed tree cover, hearing, warning cancellation, lost sight and detours")
